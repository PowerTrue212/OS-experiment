# lab5 分支任务 GDB 调试：问题、原因与处理

> 记录本次三窗口调试（QEMU + RISC-V gdb + 宿主 gdb）中实际遇到并解决的问题，按类别归纳，供报告"抓马细节"和"与大模型交互"部分取用。

## 一、环境与工具

### 1. `sudo gdb: command not found`

- **现象**：第三个窗口执行 `sudo gdb -q` 提示 command not found。
- **原因**：WSL 里只装了 `riscv64-unknown-elf-gdb`（交叉调试器，只能调 RISC-V 程序），没有宿主 gdb；交叉 gdb 无法调试 x86_64 的 QEMU。
- **处理**：`sudo apt install -y gdb`；遇到 dpkg 被 `unattended-upgrades` 占用时，用 `sudo apt -o DPkg::Lock::Timeout=600 install -y gdb` 等锁。

### 2. `objdump: can't disassemble for architecture UNKNOWN` / `/opt/riscv/bin` 不存在

- **现象**：用 `/opt/riscv/bin/riscv64-unknown-elf-objdump` 或直接 `objdump` 都报错。
- **原因**：`/opt/riscv/bin` 在这台机器上不存在；直接敲 `objdump` 用的是 x86 版 binutils，不认 RISC-V 文件。
- **处理**：用工具链里的 `riscv64-unknown-elf-objdump`（`nm` 同理），完整路径在
  `/mnt/e/OS/RISCV/riscv64-unknown-elf-toolchain-10.2.0-2020.12.8-x86_64-linux-ubuntu14/bin/`。

### 3. `Function "riscv_cpu_do_interrupt" not defined`

- **现象**：窗口 3 下断点失败。
- **原因**：attach 的是 `/usr/local/bin/qemu-system-riscv64`，该二进制是 **stripped** 的，没有调试符号。
- **处理**：改用 `/opt/build-qemu-4.1.1-dbg/riscv64-softmmu/qemu-system-riscv64`（`file` 显示 `with debug_info, not stripped`）。
- **教训**：attach 前先 `file`/`nm` 确认符号；不要只看 `/opt/riscv`，调试版在 `/opt/build-qemu-4.1.1-dbg`。

### 4. `attach $(pgrep -f qemu-system-riscv64)` 报 `Illegal process-id`

- **原因**：`$(...)` 是 shell 语法，gdb 不解析；`$` 在 gdb 里是寄存器/便利变量前缀。
- **处理**：先在 shell 里 `pgrep -fa qemu-system-riscv64` 拿到 PID，再 `attach <PID>`；或 `sudo gdb -q -p $(pgrep -f qemu-system-riscv64 | head -1)`。

### 5. 窗口 3 反复停下、刷屏

- **原因**：QEMU 往串口/管道写数据会触发 SIGPIPE，gdb 默认把它当作停止信号。
- **处理**：`handle SIGPIPE nostop noprint`。

### 6. `ptrace: Operation not permitted`

- **原因**：内核 Yama 的 `ptrace_scope` 限制了非子进程 attach。
- **处理**：用 `sudo` 启动 gdb，或 `sudo sysctl kernel.yama.ptrace_scope=0`。

### 7. `QEMU: Terminated via GDBstub`

- **原因**：在 gdb 里直接 `quit`（尤其 `set confirm off` 之后）会给远程目标发 kill 包。
- **处理**：结束一律先 `detach` 再 `quit`。

## 二、断点与地址

### 8. `break *<ECALL>` 报语法错误

- **原因**：把占位符 `<ECALL>` 原样敲进去了。
- **处理**：先查真实地址再下断点，例如 `break *0x800104`。

### 9. `break syscall` 变成 `<MULTIPLE>`，随后 `si` 报 `Cannot insert breakpoint ... 0xffffffffc0205134`

- **现象**：`info breakpoints` 显示一个断点挂了两个位置：`0x8000d8`（用户态 syscall）和 `0xffffffffc0205134`（内核 syscall）。
- **原因**：内核和用户程序各有一个同名 `syscall`；`add-symbol-file` 后 gdb 把用户态那个也挂到同一断点。在 U 态 `si` 时，gdb 要临时撤掉再重插所有断点，重插内核地址需要写内核页，U 态做不到，于是失败。
- **处理**：进入用户态前 `delete` 内核断点；用户态断点用地址 `break *0x800104`；并 `set breakpoint always-inserted on`。

### 10. 按旧地址 `break *0xffffffffc0200f5a` 不命中

- **原因**：那是另一次构建里 `sret` 的地址；代码一变，`__trapret` 和 `sret` 的位置都变（本次 `__trapret=0x...0f24`、`sret=0x...0f7a`）。
- **处理**：`disassemble __trapret` 现场找 `sret`；内核符号用 `riscv64-unknown-elf-nm` 现查。

### 11. `riscv_cpu_do_interrupt` 被反复命中

- **原因**：该函数处理**所有**异常和中断，1 秒一次的定时器也会命中。
- **处理**：条件断点 `condition ... cs->exception_index == 8`；或只在 guest 停在目标指令时临时开断点，观察完 `disable`。

## 三、状态读取

### 12. `p/x ((RISCVCPU *)cs)->env.sstatus` 报 `no member named 'sstatus'`

- **原因**：QEMU 内部只保存 `mstatus`，`sstatus` 是读 CSR 时按位拼出来的"视图"。
- **处理**：读 `env.mstatus`，其中 `SPP=bit8`、`SPIE=bit5`、`SIE=bit1`。

### 13. `p/x env->sepc` 报 `Cannot access memory at address 0x...`

- **原因**：断点停在函数第一行（`cpu_helper.c:507`），局部变量 `env` 要到第 508 行才赋值，此时是随机值。
- **处理**：用 `((RISCVCPU *)cs)->env`，或先 `next` 到 508 行。

### 14. 读到的 `sepc/scause` 像"不对"

- **现象**：入口处读到 `sepc=0x800108`、`scause=0x8000000000000005`。
- **原因**：这些是**上一次 trap 的残留值**；本函数里真正的写入在 `cpu_helper.c:561/562`（`scause=cause`、`sepc=pc`）。
- **处理**：单步到 561/562 行再读；看到异常值先问"是不是旧值"。

### 15. `env->priv` 读到 0，但明明在 S 态处理

- **原因**：断点在函数入口，还没执行到 `riscv_cpu_set_mode(env, PRV_S)`（第 566 行）。
- **处理**：单步到 566 行之后再读。

### 16. `Could not fetch register "scause"`（窗口 2）

- **原因**：QEMU 4.1.1 的 gdbstub 不暴露 CSR 寄存器。
- **处理**：从内核栈上的 trapframe 读：`((struct trapframe*)$sp)->status/epc/tval/cause`。

## 四、双 gdb 时序

### 17. 窗口 2 `continue` 后卡死，窗口 3 没动静

- **原因**：窗口 3 停在某个断点上（多半是定时器触发的 `riscv_cpu_do_interrupt`），ptrace 把整个 QEMU 进程冻住，窗口 2 的远程请求永远等不到回包。
- **处理**：切到窗口 3，`disable` 对应断点后 `continue`；纪律是**窗口 3 的断点只在窗口 2 已停在目标指令时打开**；窗口 2 设 `set remotetimeout unlimited` 避免超时报错（但防不了冻结）。

### 18. 窗口 2 的 `si` 长时间无响应

- **原因**：同 17，QEMU 被窗口 3 冻住，不是死机。
- **处理**：先处理窗口 3，再回窗口 2。

### 19. `make debug` 后看到内核输出、反复打印 `100 ticks`

- **原因**：`-S` 实际是生效的；看到的输出是窗口 2 `continue` 之后 guest 在跑。`100 ticks` 是 `print_ticks()` 每 100 tick 打一行，未定义 `DEBUG_GRADE` 时不会退出，内核空闲时就一直打。
- **处理**：属正常现象；调试时窗口 2 停在断点上输出自然停止；窗口 1 `Ctrl-C` 结束。

## 五、构建与评分

### 20. `make grade` 报 `tools/grade.sh: 154: Syntax error: ")" unexpected`

- **原因**：`grade.sh` 等文件是 Windows 换行（CRLF），`/bin/sh`（dash）把行尾 `\r` 当成命令的一部分，`if ...; then` 解析失败。
- **处理**：把这些文件转成 LF。根治办法是在仓库加 `.gitattributes`（`* text=auto eol=lf`）或本地 `git config core.autocrlf input`；临时处理：
  `grep -rlU $'\r' --exclude-dir=bin --exclude-dir=obj . | xargs -r sed -i 's/\r$//'`

### 21. `make grade` 报 `riscv64-unknown-elf-gcc: not found`

- **原因**：当前 shell 的 `PATH` 没有 RISC-V 工具链（常见于非交互 shell）。
- **处理**：`export PATH=/mnt/e/OS/RISCV/riscv64-unknown-elf-toolchain-.../bin:$PATH`。

### 22. `make grade` 报 `cc1: fatal error: kern/process/proc.c: No such file` / `gmake: getcwd: No such file`

- **原因**：`/tmp/lab5_grade` 被并发的另一次 `make grade`（或残留进程）删除，编译时目录已经消失。
- **处理**：先 `pkill` 残留、`rm -rf /tmp/lab5_grade`，再重新 `make grade`。

## 六、经验总结

1. **先确认符号再下断点**：`file` / `nm` / `readelf` 看二进制有没有调试信息、函数名对不对。
2. **地址永远现算**：`0x800104`、`0x...0f5a` 都是某次构建的产物，代码一变就失效。
3. **断点属于哪一层，就在哪个窗口下**：guest 指令在窗口 2，QEMU 的 C 函数在窗口 3。
4. **看到异常值先问"是不是旧值"**：CSR 往往在函数体里才被写。
5. **卡住先查"谁冻住了 QEMU"**：窗口 3 停在断点 → 整个进程被 ptrace 冻住。
6. **环境类问题优先排查**：换行（CRLF）、PATH、二进制的符号、端口占用，往往比代码本身更容易让人卡住。
