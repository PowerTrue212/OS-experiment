# 功能模块二：创建加载第一个用户进程

[PROMPT]

**任务**：在 `kern/process/proc.c` 中完成从内核线程启动到第一个用户程序运行的链路：`alloc_proc` 初始化 PCB，`kernel_thread`/`copy_thread` 建立内核线程，`user_main` 选择用户程序，`kernel_execve`/`do_execve`/`load_icode` 完成地址空间替换和首次 U 态返回，`do_wait` 回收子进程。`proc_init` 的既有骨架保留。

**前提**：`//lab2`、`//lab3`、`//lab4` 标记处的物理内存管理、中断入口/时钟和调度代码已按前序实验接入；本任务只处理 `//lab5 function2` 对应部分。

**操作要求**：
- 只能修改 `kern/process/proc.c`，可增加本文件 static 辅助函数。
- 保留 `proc_init`、`struct proc_struct`、trap 入口、调度器和 `do_fork` 的既有接口；不重写无关模块。
- 保留 `//lab5 function2` 标记，按分工填写学号。

**输出要求**：直接修改文件；使用下面提供的信息；以工程真实代码为准；保证编译通过，能启动第一个用户程序并进入 `init_main` 的回收流程。


[RELY]

- `struct proc_struct`（`kern/process/proc.h`）：`state`、`pid`、`runs`、`kstack`、`need_resched`、`parent`、`mm`、`context`、`tf`、`pgdir`、`flags`、`name`、`list_link`、`hash_link`、`exit_code`、`wait_state`、`cptr/yptr/optr`；`struct context` 含 `ra`、`sp`、`s0`～`s11`。
- `struct trapframe`（`kern/trap/trap.h`）；`SSTATUS_SPP`、`SSTATUS_SPIE`、`SSTATUS_SIE`。
- `KSTACKPAGE`、`KSTACKSIZE`、`USTACKTOP`、`USTACKSIZE`、`USERBASE`、`USERTOP`、`PGSIZE`；`PROC_UNINIT`、`PROC_RUNNABLE`、`PROC_SLEEPING`、`PROC_ZOMBIE`、`WT_CHILD`、`PF_EXITING`、`PROC_NAME_LEN`。
- `struct elfhdr`、`struct proghdr`、`ELF_MAGIC`、`ELF_PT_LOAD`、`ELF_PF_R/W/X`（`libs/elf.h`）。
- 可调用：`setup_kstack`、`put_kstack`、`setup_pgdir`、`put_pgdir`、`mm_create`、`mm_destroy`、`mm_map`、`exit_mmap`、`page_insert`、`pgdir_alloc_page`、`page2kva`、`lsatp`、`flush_tlb`、`user_mem_check`、`copy_to_user`、`set_proc_name`、`get_pid`、`hash_proc`、`unhash_proc`、`set_links`、`remove_links`、`wakeup_proc`、`schedule`、`do_exit`、`do_fork`、`forkret`、`forkrets`、`kernel_thread_entry`、`trap_in_kernel`、`boot_pgdir_pa`、`PADDR`。
- `KERNEL_EXECVE`/`KERNEL_EXECVE2` 宏与 `kern/process/entry.S`。


[GUARANTEE]

必须实现或修改的接口：

```c
static struct proc_struct *alloc_proc(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
static void copy_thread(struct proc_struct *proc, uintptr_t stack, struct trapframe *tf);
static int user_main(void *arg);
static int init_main(void *arg);
static int kernel_execve(const char *name, unsigned char *binary, size_t size);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
static int load_icode(unsigned char *binary, size_t size);
int do_wait(int pid, int *code_store);
```

保持公共函数签名；可增加 static 辅助函数。


[SPECIFICATION]

## alloc_proc

**Post-Condition**：`kmalloc(sizeof(struct proc_struct))` 成功后，`state=PROC_UNINIT`、`pid=-1`、`runs=0`、`kstack=0`、`need_resched=0`、`parent=NULL`、`mm=NULL`、`context` 全 0、`tf=NULL`、`pgdir=boot_pgdir_pa`、`flags=0`、`name` 全 0、`exit_code=0`、`wait_state=0`、`cptr=yptr=optr=NULL`，`list_link` 与 `hash_link` 已初始化；分配失败返回 `NULL`。

## kernel_thread / copy_thread

**kernel_thread**：构造全 0 的 trapframe，令 `gpr.s0=fn`、`gpr.s1=arg`，`status=(read_csr(sstatus)|SSTATUS_SPP|SSTATUS_SPIE)&~SSTATUS_SIE`，`epc=kernel_thread_entry`，调用 `do_fork(clone_flags | CLONE_VM, 0, &tf)` 并返回 pid/错误码。

**copy_thread**：把 `proc->tf` 放在 `proc->kstack + KSTACKSIZE` 之下，复制调用者的 trapframe，令 `gpr.a0=0`、`gpr.sp=(stack != 0 ? stack : proc->kstack + KSTACKSIZE)`，`context.ra=forkret`、`context.sp=(uintptr_t)proc->tf`。新线程第一次被调度时经 `forkret` → `forkrets` → `__trapret` 进入 `kernel_thread_entry`。

## user_main / init_main

**user_main**：通过 `KERNEL_EXECVE(exit)`（`TEST` 构建下用 `KERNEL_EXECVE2`）调用 `kernel_execve`，把当前内核线程转换成用户进程；失败时打印错误码并返回。

**init_main**：调用 `kernel_thread(user_main, arg, 0)`；失败则 panic。循环调用 `do_wait(0, NULL)` 回收所有子进程；全部退出后只打印一次 `all user-mode processes have quit.` 和 `init check memory pass.`；没有子进程时以 `WT_CHILD` 睡眠并 `schedule()`，不得忙等，也不得退出。

## kernel_execve / do_execve

**kernel_execve**：先调用 `do_execve(name, strlen(name), binary, size)`；失败直接返回。成功后从 ELF 头取 `e_entry`，构造用户 trapframe：`gpr.sp=USTACKTOP`、`epc=e_entry`、`status=(read_csr(sstatus)|SSTATUS_SPIE)&~(SSTATUS_SPP|SSTATUS_SIE)`；令 `current->tf=&tf`，调用 `forkrets(&tf)` 进入异常返回路径，由 `sret` 首次进入 U 态。不能只调用 `do_execve` 后返回内核调用者。

**do_execve**：当前进程有用户地址空间时，先用 `user_mem_check` 校验 `name`（`len` 字节）和 `binary`（`size` 字节）可读；把 `name` 截断到 `PROC_NAME_LEN` 并复制到内核缓冲区（旧地址空间随后会被替换）；调用 `load_icode`，成功后 `set_proc_name`；失败返回错误码。

## load_icode

**Pre-Condition**：`binary` 指向完整 ELF 镜像；调用者可能是内核线程（`current->mm == NULL`、`current->tf == NULL`），也可能是用户进程（`sys_exec`，`current->tf` 对应用户态）。

**Post-Condition**：当前进程换成新的用户地址空间；代码/数据段和用户栈已建立；返回 0 时 `current->mm`、`current->pgdir`、`satp` 均已切换到新地址空间；若调用来自用户态，`current->tf` 已设置为从 ELF 入口执行。

**Case 1（内核线程首次执行）**：新建 `mm` 和页目录；按 `PT_LOAD` 建立 VMA、分配页面、清零并复制文件内容；建立 `[USTACKTOP-USTACKSIZE, USTACKTOP)` 用户栈并清零；`mm_count_inc` 后切换 `current->mm`/`pgdir`，执行 `lsatp` 和 `flush_tlb`；`current->tf == NULL` 时不改 trapframe；释放旧 `mm`。

**Case 2（用户进程 exec）**：同上建立新映像并切换地址空间；因 `current->tf` 存在且来自用户态，设置 `gpr.sp=USTACKTOP`、`epc=e_entry`、`status` 去掉 `SPP`、置 `SPIE`，使系统调用返回时直接进入新程序。

**Case 3（失败）**：ELF 头/程序头/段范围/入口非法、内存不足或建立映射失败时，销毁新 `mm` 并返回 `-E_INVAL_ELF`/`-E_NO_MEM`；当前进程仍使用旧地址空间，不得留下半切换状态。

**Requirements**：
- 校验 ELF 魔数、64 位小端、可执行类型、RISC-V 机器号、版本、`e_ehsize`/`e_phentsize`/`e_phnum`/`e_phoff` 边界。
- 每个 `PT_LOAD` 要求 `p_filesz <= p_memsz`、`p_offset + p_filesz <= size`、`p_va` 位于用户区且不与栈区重叠；`p_memsz == 0` 可跳过。
- 入口必须落在可执行段内且按 2 字节对齐；用户栈必须是 `VM_STACK`、可读写，并实际分配页面。
- 先完整建立新映像，再切换 `satp`/`current->mm`；切换后不能再解引用旧用户地址空间中的 `binary`/`name`。
- 旧 `mm` 通过引用计数释放；`mm_count` 为 0 时才销毁页表和 VMA。

## do_wait

**Pre-Condition**：`pid == 0` 表示等待任一子进程，`pid > 0` 表示等待指定子进程；`code_store` 可为 `NULL`，否则必须是当前用户地址空间中可写的 `int`。

**Post-Condition**：找到僵尸子进程时，把 `exit_code` 写回 `code_store`，从哈希表和进程链表摘除，释放内核栈和 PCB，返回 0；没有符合条件的子进程时返回 `-E_BAD_PROC`。

**Case 1**：存在僵尸子进程。取退出码、`unhash_proc`、`remove_links`，在临界区外 `put_kstack`、`kfree`，返回 0。
**Case 2**：子进程存在但未退出。当前进程置 `PROC_SLEEPING`、`wait_state=WT_CHILD`，`schedule()`；被唤醒后重新检查；若 `PF_EXITING` 已置位，调用 `do_exit(-E_KILLED)`。
**Case 3**：没有符合条件的子进程（`pid` 非法、不是当前进程的子进程、或已无子进程）。返回 `-E_BAD_PROC`。

**Requirements**：遍历进程树和修改状态时用 `local_intr_save/restore` 保护；释放 `kstack`/PCB 前先恢复中断并摘除链表；`code_store` 的写回必须在摘除子进程之前完成，失败时返回 `-E_INVAL` 且不回收子进程。

**验证**：启动日志出现 `kernel_execve: pid = 2, name = "exit".`；`exit` 程序输出 `exit pass.`；`init_main` 输出 `all user-mode processes have quit.` 和 `init check memory pass.`；`[Test Process Create] PASS`（`idleproc` pid 0、mm/tf 为 NULL；`initproc` pid 1、parent 为 idleproc、context 非空）。
