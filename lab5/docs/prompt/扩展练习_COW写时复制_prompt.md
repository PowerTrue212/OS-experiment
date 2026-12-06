# 扩展练习 Challenge：Copy-on-Write (COW)

[PROMPT]

**任务**  
在 `lab5/code` 中实现用户进程的写时复制（Copy-on-Write，COW）机制，覆盖 `fork` 阶段建立只读共享映射、写缺页时按引用计数拆分或原地恢复写权限、以及内核 `copy_to_user` 写回用户 COW 页时的安全处理；并新增用户态测试程序 `user/cow.c` 验证隔离性、多代派生、`waitpid` 写回及只读页权限保护。

**操作要求**  
修改 `kern/mm/mmu.h`、`kern/mm/pmm.c`、`kern/mm/vmm.h`、`kern/mm/vmm.c`、`kern/trap/trap.c`，并新增 `user/cow.c`。保留既有 `make grade` 接口与前序实验正确逻辑，不破坏 `CLONE_VM` 语义。

**输出要求**  
以仓库实际接口为准。完成后验证课程 `make grade`、`make run-nox-cow` 以及物理页回收计数全部通过，并给出 COW 状态转换说明和 Dirty COW 权限边界分析。

[RELY]

- Sv39 页表项软件保留位 `PTE_SOFT`（bits 8..9），使用其中一位定义 `PTE_COW`（`0x100`）。
- 已有页表与引用计数接口：`get_pte`、`get_page`、`page_insert`、`page_remove`、`page_ref`、`alloc_page`、`free_page`、`tlb_invalidate`、`flush_tlb`。
- 已有地址空间与异常接口：`dup_mmap`、`copy_range`、`user_mem_check`、`copy_to_user`、`exception_handler`、`trap_in_kernel`、`CAUSE_STORE_PAGE_FAULT`。

[GUARANTEE]

```c
#define PTE_COW 0x100                                                               // kern/mm/mmu.h
int dup_mmap(struct mm_struct *to, struct mm_struct *from);                         // kern/mm/vmm.c
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share); // kern/mm/pmm.c
int resolve_cow_fault(struct mm_struct *mm, uintptr_t addr);                        // kern/mm/vmm.c
bool copy_to_user(struct mm_struct *mm, void *dst, const void *src, size_t len);    // kern/mm/vmm.c
void exception_handler(struct trapframe *tf);                                       // kern/trap/trap.c
```

[SPECIFICATION]

## fork 共享与两阶段提交（`dup_mmap` / `copy_range`）

**Pre-Condition**　普通 `fork` 路径下调用 `dup_mmap(to, from)`，源地址空间已加锁。  
**Post-Condition**　子进程与父进程共享原有物理页；原本可写（或已带 `PTE_COW`）的用户页在父子两边均变为 `W=0, COW=1`；原本只读的用户页保持 `W=0, COW=0` 共享；所有共享页的物理页引用计数正确递增。  
**Requirements**  
- 采用两阶段提交：先复制全部 VMA 并通过 `copy_range(..., share=1)` 安装全部子页表项，此时不修改父页表；确认子映射全部成功后再统一将父页表中可写用户页改为 `W=0, COW=1` 并 `flush_tlb()`。
- 若中途内存不足失败，直接返回错误并由调用方销毁子 `mm`，父页表和引用计数必须保持原样，不留半写保护状态。
- `CLONE_VM` 继续在 `copy_mm` 中复用同一 `mm`，不走 `dup_mmap`。

## 写缺页解析（`resolve_cow_fault` / `exception_handler`）

**Pre-Condition**　用户态写操作触发 `CAUSE_STORE_PAGE_FAULT`（`!trap_in_kernel(tf)`），错误地址在 `tf->tval`。  
**Post-Condition**　若为合法 COW 写缺页，当前进程对应页表项恢复为可写且清除 `PTE_COW`，刷新该地址 TLB 后直接返回（不推进 `epc`），由 CPU 重试原存储指令；若为非法写入或普通只读页写入，返回 `-E_INVAL`，交由原有异常路径终止当前用户进程。  
**Case 1（多引用，`page_ref(page) > 1`）**　分配新物理页、拷贝 4 KiB 原页内容，通过 `page_insert` 安装带 `PTE_W` 且无 `PTE_COW` 的新映射（旧页引用自动减 1）。内存不足时返回 `-E_NO_MEM`，原映射和引用保持不变。  
**Case 2（单引用，`page_ref(page) == 1`）**　无需复制，直接通过 `page_insert` 在原地恢复 `PTE_W` 并清除 `PTE_COW`，刷新 TLB。  
**Case 3（非 COW 页或非法地址）**　`user_mem_check(mm, addr, 1, 1)` 失败，或页表项不满足 `(PTE_V | PTE_U | PTE_COW)` 且 `PTE_W == 0` 时，拒绝解除写保护并返回 `-E_INVAL`。

## 内核写回用户 COW 页（`copy_to_user`）

**Pre-Condition**　内核代表用户进程向用户虚拟地址写入数据（例如 `do_wait` 写回 `code_store`）。  
**Post-Condition**　先通过 `user_mem_check` 检查目标区可写，再逐页检查页表项：对有效用户页中尚未可写的页调用 `resolve_cow_fault` 完成拆分或恢复写权限，全部就绪后再 `memcpy`。任意一页不可写（如 `.rodata`）或拆分失败时返回 `0`，不修改共享页也不触发内核态异常。

## 测试与权限验证（`user/cow.c`）

- 验证父、子、孙三代进程对共享数据页的写入相互隔离。
- 验证 `waitpid` 向父进程 COW 页写回退出码不会污染观察者子进程看到的值。
- 验证用户态直接写 `.rodata` 只读页触发存储页错误并被内核杀死（`-E_KILLED`），且 `waitpid` 将只读地址作为 `code_store` 时返回 `-E_INVAL`、子进程状态保留可重试。
- 验证进程退出后所有物理页与页表页完整回收。
