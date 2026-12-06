# 功能模块四：其余系统调用

[PROMPT]

**任务**：完成用户进程生命周期的收尾：`do_exit` 释放地址空间、进入僵尸态并唤醒父进程，`do_yield` 请求重新调度，`do_kill` 标记目标进程退出。三者与 `do_wait`、`schedule`、进程树共同构成退出/等待/终止闭环。

**前提**：`//lab2`、`//lab3`、`//lab4` 标记处的物理内存管理、中断入口/时钟和调度代码已按前序实验接入；本任务只处理 `//lab5 function4` 对应部分。

**操作要求**：
- 只能修改 `kern/process/proc.c`。
- 保留 `do_wait`、`schedule`、`wakeup_proc`、`trap` 的既有接口；不重写调度器和地址空间管理器。
- 保留 `//lab5 function4` 标记，按分工填写学号。

**输出要求**：直接修改文件；保证编译通过；`exit`、`spin`、`waitkill` 等测试通过，不产生僵尸泄漏或父进程永久睡眠。


[RELY]

- `current`、`idleproc`、`initproc`；`struct proc_struct` 的 `state`、`parent`、`mm`、`pgdir`、`exit_code`、`wait_state`、`cptr/yptr/optr`、`flags`。
- `PROC_ZOMBIE`、`PROC_SLEEPING`、`WT_CHILD`、`PF_EXITING`、`E_INVAL`、`E_KILLED`。
- `schedule`、`wakeup_proc`、`find_proc`、`release_mm`/`destroy_mm`（或 `exit_mmap`、`put_pgdir`、`mm_destroy`）、`lsatp`、`flush_tlb`、`boot_pgdir_pa`。
- `local_intr_save`/`local_intr_restore`。


[GUARANTEE]

必须实现或修改的接口：

```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

保持接口签名；可增加 static 辅助函数。


[SPECIFICATION]

## do_exit

**Pre-Condition**：`current` 是当前运行进程；`current != idleproc` 且 `current != initproc`。

**Post-Condition**：当前进程的用户地址空间已释放，状态为 `PROC_ZOMBIE`，`exit_code` 已记录；父进程被唤醒；子进程已重新挂到 `initproc` 名下；CPU 已切换到其它进程，`do_exit` 不再返回。

**Case 1（有用户地址空间）**：先把 `satp` 切到 `boot_pgdir_pa` 并 `flush_tlb()`，令 `current->mm=NULL`、`current->pgdir=boot_pgdir_pa`，再释放旧 `mm`（引用计数为 0 时解除映射、释放页表和页目录）。
**Case 2（内核线程，`mm == NULL`）**：跳过地址空间释放，直接进入僵尸态和进程树处理。
**Case 3（有子进程）**：在中断临界区内把 `current->cptr` 及其兄弟链逐个改挂到 `initproc->cptr`，更新 `parent`、`cptr`、`optr`、`yptr`；若 `initproc` 正在 `WT_CHILD` 等待且子进程已是僵尸，唤醒 `initproc`。
**Case 4（父进程在等待）**：若 `current->parent` 的 `wait_state == WT_CHILD`，`wakeup_proc(parent)`。

**Requirements**：`idleproc`/`initproc` 退出必须 panic；必须先切到内核页目录再释放用户页表，否则释放过程会访问已失效映射；PCB 和内核栈不能由自己释放，留给父进程 `do_wait`；进程树和状态更新必须在同一临界区内完成；`schedule()` 后若返回则 panic。

## do_yield

**Post-Condition**：`current->need_resched=1`，返回 0；不立即切换，由 `trap()` 在返回用户态前或 `cpu_idle` 中调用 `schedule()`。

## do_kill

**Pre-Condition**：`pid` 为目标进程号。

**Post-Condition**：找到目标进程时，若未置 `PF_EXITING` 则置位；若目标处于 `PROC_SLEEPING` 则 `wakeup_proc`；返回 0。找不到返回 `-E_INVAL`。不立即杀死目标，目标在下次返回用户态或从等待中醒来时进入退出路径。

**Requirements**：重复 kill 已标记的进程应返回 0 且不破坏状态；不得对 `idleproc`/`initproc` 造成非法状态；唤醒与置位应在中断保护下完成。

**验证**：`[Test Process Control] PASS`（`do_yield()` 返回 0 且 `need_resched=1`；`do_kill(-1) == -E_INVAL`；`do_wait(-1,NULL) == -E_BAD_PROC`）；`spin` 中父进程 kill 子进程后 `kill returns 0`、`wait returns 0`；`exit` 中父进程能等到子进程退出码；无僵尸进程残留。
