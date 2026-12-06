# 功能模块三：复制用户进程

[PROMPT]

**任务**：完成 `fork` 的进程复制链：`do_fork` 创建并挂接子进程，`copy_mm` 决定共享还是复制地址空间，`dup_mmap` 按 VMA 复制区间，`copy_range` 按页建立子进程页表。普通 `fork` 后父子进程的用户内存内容相同，但后续写入互不影响；`CLONE_VM` 的内核线程共享父进程地址空间。

**前提**：`//lab2`、`//lab3`、`//lab4` 标记处的物理内存管理、中断入口/时钟和调度代码已按前序实验接入；本任务只处理 `//lab5 function3` 对应部分。

**操作要求**：
- 修改 `kern/process/proc.c`、`kern/mm/vmm.c`、`kern/mm/pmm.c`。
- 保留 `page_insert`/`page_remove`/`get_pte` 等 lab4 接口和 `struct mm_struct`/`vma_struct` 定义；不重写调度器和 trap。
- 保留 `//lab5 function3` 标记，按分工填写学号。

**输出要求**：直接修改文件；保证编译通过；`exit`、`forktest`、`forktree` 等 fork 测试通过。


[RELY]

- `struct proc_struct`、`struct mm_struct`、`struct vma_struct`（`kern/process/proc.h`、`kern/mm/vmm.h`）。
- `CLONE_VM`（`libs/unistd.h`）；`MAX_PROCESS`；`E_NO_MEM`、`E_NO_FREE_PROC`。
- `alloc_proc`、`setup_kstack`、`put_kstack`、`copy_thread`、`get_pid`、`hash_proc`、`set_links`、`wakeup_proc`、`mm_create`、`mm_destroy`、`setup_pgdir`、`put_pgdir`、`lock_mm`/`unlock_mm`、`dup_mmap`、`exit_mmap`、`find_vma`、`get_pte`、`page_insert`、`page2kva`、`pte2page`、`alloc_page`、`free_page`、`PADDR`、`USER_ACCESS`。
- `PTE_V`、`PTE_U`、`PTE_W`、`PTE_R`、`PTE_X`、`PTE_COW`、`PTE_USER`；`PGSIZE`、`PTSIZE`。


[GUARANTEE]

必须实现或修改的接口：

```c
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
```

保持接口签名；可增加 static 辅助函数。


[SPECIFICATION]

## do_fork

**Pre-Condition**：`current` 有效；`tf` 是父进程的 trapframe（`sys_fork` 传入）；`stack` 为子进程用户栈顶或 0。

**Post-Condition**：成功时返回子进程 pid；子进程已分配 PCB、内核栈和地址空间，已加入 `proc_list`/哈希表/父进程子链表，状态为 `PROC_RUNNABLE`，其 trapframe 的 `gpr.a0=0`，第一次调度时从 `forkret` 返回用户态。

**Case 1（成功）**：`alloc_proc` → `setup_kstack` → `copy_mm` → `copy_thread`；在 `local_intr_save` 临界区内取 `pid`、`hash_proc`、`set_links`、`wakeup_proc`；返回 pid。
**Case 2（进程数或内存不足）**：`nr_process >= MAX_PROCESS` 返回 `-E_NO_FREE_PROC`；PCB/内核栈/地址空间分配失败返回对应错误码，并逆序释放已分配资源。
**Case 3（copy_mm 失败）**：释放内核栈和 PCB，不把半初始化的进程挂入任何链表。

**Requirements**：子进程必须在返回前对调度器可见；父进程返回 pid，子进程通过 `copy_thread` 的 `a0=0` 返回 0；所有共享资源按失败路径正确回滚。

## copy_mm

**Case 1（内核线程 fork）**：`current->mm == NULL` → `proc->mm=NULL`、`proc->pgdir=boot_pgdir_pa`，返回 0。
**Case 2（CLONE_VM）**：`mm_count_inc(oldmm)`，`proc->mm=oldmm`、`proc->pgdir=current->pgdir`，返回 0。
**Case 3（普通 fork）**：`mm_create()`；`setup_pgdir(mm)` 复制内核页目录项；`lock_mm(oldmm)` 后 `dup_mmap(mm, oldmm)`，再 `unlock_mm`；失败时销毁新 `mm` 并返回错误；成功时 `mm_count_inc(mm)`、`proc->mm=mm`、`proc->pgdir=PADDR(mm->pgdir)`。

**Requirements**：普通 fork 不能与 `CLONE_VM` 混用；失败时不能泄漏 `mm`、页目录或已复制页面；`proc->pgdir` 是物理地址（satp 用），`mm->pgdir` 是内核虚拟地址。

## dup_mmap

**Post-Condition**：`from` 的每个 VMA 在 `to` 中都有对应的新 VMA（`vm_start`、`vm_end`、`vm_flags` 一致，按地址有序）；对应页映射已建立；普通 fork 下父子写入互不影响。

**Case 1（普通 fork，整页复制）**：对每个 VMA 调 `copy_range(to->pgdir, from->pgdir, start, end, 0)`，子进程得到新页。
**Case 2（普通 fork，COW 扩展）**：可调 `copy_range(..., 1)` 共享页面；必须在所有子映射建立成功后，再清除父进程可写页的 `PTE_W`、置 `PTE_COW` 并 `flush_tlb()`；缺页时按引用计数复用或复制页面。

**Requirements**：`CLONE_VM` 在 `copy_mm` 中直接共享 `mm`，不会走到 `dup_mmap`；`dup_mmap` 只负责普通 fork 的地址空间复制。复制 VMA 时保持区间顺序和权限；任何一步失败都要返回错误，由调用者销毁 `to`，且不能留下“父页已被写保护、子映射却不完整”的中间状态；不得复制非用户页或内核映射。

## copy_range

**Pre-Condition**：`start`、`end` 按页对齐且在 `USER_ACCESS` 范围内；`to`/`from` 页目录有效。

**Post-Condition**：`[start, end)` 内父进程有效的用户页在子进程页表中都有映射；无映射的页保持无映射。

**Case 1（share=true，COW fork）**：对每个有效用户 PTE，取 `pte2page`，按原权限插入子页表；若页面可写（或已带 `PTE_COW`），插入权限去掉 `PTE_W` 并置 `PTE_COW`，引用计数由 `page_insert` 增加。
**Case 2（share=false）**：分配新页，复制 `PGSIZE` 字节，按原权限插入子页表；失败时释放新页并返回 `-E_NO_MEM`。
**Case 3（无页表或非用户页）**：`get_pte(..., 0)` 返回 `NULL` 或 PTE 不是 `PTE_V|PTE_U` 时跳过，不复制内核映射。

**Requirements**：只处理用户页；分配失败不能留下部分映射；`page_insert` 负责引用计数和替换旧映射；批量修改后刷新 TLB。COW 是可选扩展；若采用，缺页复制在 `exception_handler` 的 `CAUSE_STORE_PAGE_FAULT` 分支中完成，不属于本模块的强制交付。

**验证**：`fork` 在父进程返回子 pid、在子进程返回 0；`exit` 程序 `waitpid` 得到约定的退出码；`forktest`、`forktree` 通过；父子进程写同一虚拟地址互不影响（普通 fork），或按 COW 语义隔离（COW 扩展）。
