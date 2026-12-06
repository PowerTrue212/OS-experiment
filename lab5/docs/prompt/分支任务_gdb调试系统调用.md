# 分支任务：gdb 调试系统调用以及返回
**任务**：用"三窗口 / 双重 gdb"观察一次完整的系统调用往返：用户态 `ecall` 触发异常 → 内核在 S 态处理 → `sret` 返回用户态。要求记录关键寄存器与 CSR、QEMU 中对应的源码流程，并说明 TCG 指令翻译在其中的作用。

**前提**：
- `lab5` 已能编译运行（默认镜像运行 `exit` 用户程序）。
- 使用调试版 QEMU：`/opt/build-qemu-4.1.1-dbg/riscv64-softmmu/qemu-system-riscv64`，源码在 `/opt/src/qemu-4.1.1`。
- 用户程序是 "link-in-kernel"（`tools/user.ld` 链接到 `0x800020`），内核 gdb 必须 `add-symbol-file` 才能看到用户符号。

**输出要求**：给出三窗口的操作序列、每一步的预期现象、实测数据表，以及 QEMU 源码中 `ecall`/`sret` 的关键流程说明。

- 窗口 1：`make debug` 启动的 QEMU（`-s -S`，gdbstub 端口 `1234`）。
- 窗口 2：`riscv64-unknown-elf-gdb`，经 gdbstub 控制客机（ucore + 用户程序）。
- 窗口 3：`sudo gdb`，通过 ptrace attach 到 QEMU 进程，观察 QEMU 内部实现。
- QEMU 源码：`target/riscv/cpu_helper.c`（`riscv_cpu_do_interrupt`）、`target/riscv/op_helper.c`（`helper_sret`）、`accel/tcg/cpu-exec.c`（`cpu_handle_exception` / `cpu_tb_exec`）。
- 地址必须现查（代码一变地址就变）：`KSYS`、`TRET`、`SRET`、`ECALL`。

[GUARANTEE]

**第 0 步：查地址（任意 shell）**

```bash
pkill -f qemu-system-riscv64
cd /mnt/e/OS/RISCV/labcode/lab5

riscv64-unknown-elf-nm bin/kernel | awk '$3=="syscall"{print "KSYS  = 0x"$1}'
riscv64-unknown-elf-nm bin/kernel | awk '$3=="__trapret"{print "TRET  = 0x"$1}'
riscv64-unknown-elf-objdump -d bin/kernel | awk '/<__trapret>:/{f=1} f&&/sret/{print "SRET  = 0x"$1; exit}'
riscv64-unknown-elf-objdump -d obj/__user_exit.out | grep -A30 '<syscall>:' | grep -w ecall
```

**窗口 1：启动 QEMU**

```bash
cd /mnt/e/OS/RISCV/labcode/lab5
make debug QEMU="/opt/build-qemu-4.1.1-dbg/riscv64-softmmu/qemu-system-riscv64 -L /opt/build-qemu-4.1.1-dbg/pc-bios"
```

**窗口 2：客机 gdb，停在用户态 ecall**

```gdb
set pagination off
set confirm off
set remotetimeout unlimited
set breakpoint always-inserted on
file bin/kernel
target remote :1234
break *<KSYS>
continue
add-symbol-file obj/__user_exit.out
break *<ECALL>
delete 1
continue
x/3i $pc
info registers pc sp a0 a1
```

**窗口 3：宿主 gdb，观察 ecall 处理**

```bash
pgrep -fa qemu-system-riscv64
sudo gdb -q
```
```gdb
set pagination off
set confirm off
set auto-load safe-path /
handle SIGPIPE nostop noprint
attach <qemu 子进程 PID>
break riscv_cpu_do_interrupt
continue
```

**联合操作 A（ecall）**

1. 窗口 2 敲 `si`
2. 窗口 3 命中 `riscv_cpu_do_interrupt`（`cpu_helper.c:507`）
3. 窗口 3 观察：

```gdb
bt
next
p cs->exception_index
p/x ((RISCVCPU *)cs)->env.pc
p/x ((RISCVCPU *)cs)->env.sepc
p/x ((RISCVCPU *)cs)->env.scause
p/x ((RISCVCPU *)cs)->env.mstatus
p ((RISCVCPU *)cs)->env.priv
```

4. 窗口 3 `disable 1` 后 `continue`，窗口 2 的 `si` 返回，PC 落在 `__alltraps`

**联合操作 B（sret）**

窗口 2：

```gdb
break *<TRET>
condition $bpnum (((struct trapframe*)$sp)->status & 0x100) == 0
continue
printf "tf.status=%#lx tf.epc=%#lx tf.cause=%#lx\n", ((struct trapframe*)$sp)->status, ((struct trapframe*)$sp)->epc, ((struct trapframe*)$sp)->cause
disassemble __trapret
break *<SRET>
continue
```

窗口 3（此时才开 sret 断点）：

```gdb
break helper_sret
continue
```

窗口 2 敲 `si`，窗口 3 命中后：

```gdb
bt
p/x env->mstatus
p ((env->mstatus >> 8) & 1)
p ((env->mstatus >> 5) & 1)
p ((env->mstatus >> 1) & 1)
p env->priv
p/x env->sepc
next
next
next
next
p/x env->mstatus
p env->priv
```

窗口 3 `disable 2` 后 `continue`；窗口 2 `info registers pc sp`。

**收尾**

窗口 3、窗口 2 依次 `detach` + `quit`；窗口 1 `Ctrl-C`；最后 `pkill -f qemu-system-riscv64`。


验收标准：

1. 窗口 2 能停在用户态 `ecall`，`a0` 为系统调用号（`SYS_putc`=30）。
2. 窗口 3 在 `riscv_cpu_do_interrupt` 中读到 `exception_index=8`、`env->pc`=ecall 地址、`env->priv=0`。
3. 窗口 3 在 `helper_sret` 中读到 `mstatus` 的 `SPP=0`、`priv=1`、`sepc`=ecall+4。
4. 窗口 2 在 `sret` 之后 `pc` 等于 ecall 的下一条指令。
5. 能说明 `sepc/scause` 在函数入口是旧值、真正写入发生在 `cpu_helper.c:561/562`。
6. 能说明 `sret` 由 TCG 生成代码调用 helper 完成（`bt` 中出现 `code_gen_buffer`）。

关键坑：

- `break syscall` 不能在 `add-symbol-file` 之后用（会变成 `<MULTIPLE>`），进用户态前要删掉内核断点。
- QEMU 4.1.1 的 gdbstub 不暴露 `sstatus/sepc/scause`，只能读 `mstatus` 或 trapframe 内存。
- 窗口 3 的断点只在窗口 2 已停在目标指令上时开启，否则定时器/其它进程会命中并冻住 QEMU。
- `0x800104`、`0xc0200f5a` 等是某次构建的地址，必须按第 0 步现查。
