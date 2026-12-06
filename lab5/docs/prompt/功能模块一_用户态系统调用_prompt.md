# 功能模块一：用户态系统调用

[PROMPT]

**任务**：打通“用户态 `ecall` → 内核异常入口 → 系统调用分发 → 结果写回用户寄存器”的链路。补全 `kern/trap/trap.c` 中 `exception_handler()` 的 `CAUSE_USER_ECALL` 分支，以及 `kern/syscall/syscall.c` 中的 `syscall()` 和全部 `sys_*` 处理函数。

**前提**：`//lab2`、`//lab3`、`//lab4` 标记处的物理内存管理、中断入口/时钟和调度代码已按前序实验接入；本任务只处理 `//lab5 function1` 对应部分。

**操作要求**：
- 只能在 `lab5` 目录下修改实际文件，不能只展示代码。
- 保留 `trap()`、`trapentry.S`、`struct trapframe`、用户库封装和 lab3 已实现的其它异常/中断分支。
- 只增加或修正用户态系统调用相关逻辑；保留 `//lab5 function1` 标记，按分工填写学号。

**输出要求**：直接修改文件；使用下面 [RELY]、[GUARANTEE]、[SPECIFICATION] 的信息；以工程真实代码为准；保证编译通过，并通过 `make grade` 中与系统调用相关的检查。


[RELY]

- `struct trapframe`（`kern/trap/trap.h`）：`gpr.a0`～`gpr.a5`、`status`、`epc`、`tval`、`cause`；`current->tf` 指向当前进程的 trapframe。
- `CAUSE_USER_ECALL`（`libs/riscv.h`，0x8）；`SSTATUS_SPP`、`SSTATUS_SPIE`、`SSTATUS_SIE`。
- 系统调用号 `SYS_exit`、`SYS_fork`、`SYS_wait`、`SYS_exec`、`SYS_yield`、`SYS_kill`、`SYS_getpid`、`SYS_putc`、`SYS_pgdir`（`libs/unistd.h`）。
- 用户态封装 `user/libs/syscall.c`：编号放 `a0`，参数放 `a1`～`a5`，`ecall` 后从 `a0` 取返回值。
- 可调用：`do_exit`、`do_fork`、`do_wait`、`do_execve`、`do_yield`、`do_kill`、`cputchar`、`print_pgdir`、`print_trapframe`、`trap_in_kernel`、`user_mem_check`。
- `current`、`PF_EXITING`、`E_INVAL`；`syscalls[]` 现有表项与 `NUM_SYSCALLS`。


[GUARANTEE]

必须实现或修改的接口：

```c
void exception_handler(struct trapframe *tf);
void syscall(void);
static int sys_exit(uint64_t arg[]);
static int sys_fork(uint64_t arg[]);
static int sys_wait(uint64_t arg[]);
static int sys_exec(uint64_t arg[]);
static int sys_yield(uint64_t arg[]);
static int sys_kill(uint64_t arg[]);
static int sys_getpid(uint64_t arg[]);
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);
```

保持 `syscalls[]` 的编号与 `libs/unistd.h` 一致；可增加模块内部 static 辅助函数，不改公共接口。


[SPECIFICATION]

## exception_handler

**Pre-Condition**：`tf` 指向已保存的 trapframe，`cause` 有效。

**Post-Condition**：用户态 `ecall` 被转交给 `syscall()`，返回值写回 `tf->gpr.a0`，`sepc` 指向 `ecall` 的下一条指令；其它异常保持原有处理语义。

**Case 1**：`cause == CAUSE_USER_ECALL`。先把 `tf->epc` 增加 4（`ecall` 指令长度），再调用 `syscall()`，然后直接返回；不得打印 trapframe 或 panic。
**Case 2**：其它用户态异常。打印 trapframe，将 `current->flags` 置 `PF_EXITING`，返回后由 `trap()` 在回到用户态前调用 `do_exit`；不得让内核 panic。
**Case 3**：内核态异常。保持原有诊断与 panic 行为。

**Requirements**：`epc` 的 +4 必须在 `syscall()` 之前完成，否则 `sret` 会重复执行同一条 `ecall`，且 `fork` 复制出的子进程也会带着旧 `epc`。

## syscall

**Pre-Condition**：`current->tf` 有效；`a0` 为系统调用号，`a1`～`a5` 为参数。

**Post-Condition**：合法编号调用对应 `sys_*`，返回值写入 `tf->gpr.a0`；非法编号或空表项写入 `-E_INVAL`；其它寄存器不被修改。

**Requirements**：分发前检查 `num < NUM_SYSCALLS` 且 `syscalls[num] != NULL`；`syscall()` 本身不解引用用户指针，参数合法性由具体 `do_*` 用 `user_mem_check`/`copy_to_user` 检查。

## sys_* 处理函数

- `sys_exit`：`do_exit((int)arg[0])`，不返回。
- `sys_fork`：以 `current->tf` 和 `tf->gpr.sp` 为子进程用户栈，调用 `do_fork(0, stack, tf)`，返回子进程 pid。
- `sys_wait`：`do_wait((int)arg[0], (int *)arg[1])`。
- `sys_exec`：`do_execve((const char *)arg[0], (size_t)arg[1], (unsigned char *)arg[2], (size_t)arg[3])`。
- `sys_yield`：`do_yield()`。
- `sys_kill`：`do_kill((int)arg[0])`。
- `sys_getpid`：返回 `current->pid`。
- `sys_putc`：`cputchar((int)arg[0])`，返回 0。
- `sys_pgdir`：`print_pgdir()`，返回 0。

**验证**：`[Test Syscall] PASS`；`epc` 从 `0x1000` 变为 `0x1004`；`SYS_getpid` 返回当前 pid；非法编号返回 `-E_INVAL`；`hello`/`exit`/`forktest` 等用户程序能正常输出并退出。
