#include <proc.h>
#include <kmalloc.h>
#include <string.h>
#include <sync.h>
#include <pmm.h>
#include <error.h>
#include <sched.h>
#include <elf.h>
#include <vmm.h>
#include <trap.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <unistd.h>

/* ------------- process/thread mechanism design&implementation -------------
(an simplified Linux process/thread mechanism )
introduction:
  ucore implements a simple process/thread mechanism. process contains the independent memory sapce, at least one threads
for execution, the kernel data(for management), processor state (for context switch), files(in lab6), etc. ucore needs to
manage all these details efficiently. In ucore, a thread is just a special kind of process(share process's memory).
------------------------------
process state       :     meaning               -- reason
    PROC_UNINIT     :   uninitialized           -- alloc_proc
    PROC_SLEEPING   :   sleeping                -- try_free_pages, do_wait, do_sleep
    PROC_RUNNABLE   :   runnable(maybe running) -- proc_init, wakeup_proc,
    PROC_ZOMBIE     :   almost dead             -- do_exit

-----------------------------
process state changing:

  alloc_proc                                 RUNNING
      +                                   +--<----<--+
      +                                   + proc_run +
      V                                   +-->---->--+
PROC_UNINIT -- proc_init/wakeup_proc --> PROC_RUNNABLE -- try_free_pages/do_wait/do_sleep --> PROC_SLEEPING --
                                           A      +                                                           +
                                           |      +--- do_exit --> PROC_ZOMBIE                                +
                                           +                                                                  +
                                           -----------------------wakeup_proc----------------------------------
-----------------------------
process relations
parent:           proc->parent  (proc is children)
children:         proc->cptr    (proc is parent)
older sibling:    proc->optr    (proc is younger sibling)
younger sibling:  proc->yptr    (proc is older sibling)
-----------------------------
related syscall for process:
SYS_exit        : process exit,                           -->do_exit
SYS_fork        : create child process, dup mm            -->do_fork-->wakeup_proc
SYS_wait        : wait process                            -->do_wait
SYS_exec        : after fork, process execute a program   -->load a program and refresh the mm
SYS_clone       : create child thread                     -->do_fork-->wakeup_proc
SYS_yield       : process flag itself need resecheduling, -- proc->need_sched=1, then scheduler will rescheule this process
SYS_sleep       : process sleep                           -->do_sleep
SYS_kill        : kill process                            -->do_kill-->proc->flags |= PF_EXITING
                                                                 -->wakeup_proc-->do_wait-->do_exit
SYS_getpid      : get the process's pid

*/

// the process set's list
list_entry_t proc_list;

#define HASH_SHIFT 10
#define HASH_LIST_SIZE (1 << HASH_SHIFT)
#define pid_hashfn(x) (hash32(x, HASH_SHIFT))

// has list for process set based on pid
static list_entry_t hash_list[HASH_LIST_SIZE];

// idle proc
struct proc_struct *idleproc = NULL;
// init proc
struct proc_struct *initproc = NULL;
// current proc
struct proc_struct *current = NULL;

static int nr_process = 0;

void kernel_thread_entry(void);
void forkrets(struct trapframe *tf);
void switch_to(struct context *from, struct context *to);

static struct proc_struct *
alloc_proc(void)
{
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));
    if (proc != NULL)
    {
        proc->state = PROC_UNINIT;
        proc->pid = -1;
        proc->runs = 0;
        proc->kstack = 0;
        proc->need_resched = 0;
        proc->parent = NULL;
        proc->mm = NULL;
        memset(&(proc->context), 0, sizeof(struct context));
        proc->tf = NULL;
        proc->pgdir = boot_pgdir_pa;
        proc->flags = 0;
        memset(proc->name, 0, PROC_NAME_LEN + 1);
        proc->exit_code = 0;
        proc->wait_state = 0;
        proc->cptr = proc->yptr = proc->optr = NULL;
        list_init(&(proc->list_link));
        list_init(&(proc->hash_link));
        proc->rq = NULL;
        list_init(&(proc->run_link));
        proc->time_slice = 0;
        skew_heap_init(&(proc->lab6_run_pool));
        proc->lab6_stride = 0;
        proc->lab6_priority = 0;
    }
    return proc;
}

// set_proc_name - set the name of proc
char *
set_proc_name(struct proc_struct *proc, const char *name)
{
    memset(proc->name, 0, sizeof(proc->name));
    return memcpy(proc->name, name, PROC_NAME_LEN);
}

// get_proc_name - get the name of proc
char *
get_proc_name(struct proc_struct *proc)
{
    static char name[PROC_NAME_LEN + 1];
    memset(name, 0, sizeof(name));
    return memcpy(name, proc->name, PROC_NAME_LEN);
}

// set_links - set the relation links of process
static void
set_links(struct proc_struct *proc)
{
    list_add(&proc_list, &(proc->list_link));
    proc->yptr = NULL;
    if ((proc->optr = proc->parent->cptr) != NULL)
    {
        proc->optr->yptr = proc;
    }
    proc->parent->cptr = proc;
    nr_process++;
}

// remove_links - clean the relation links of process
static void
remove_links(struct proc_struct *proc)
{
    list_del(&(proc->list_link));
    if (proc->optr != NULL)
    {
        proc->optr->yptr = proc->yptr;
    }
    if (proc->yptr != NULL)
    {
        proc->yptr->optr = proc->optr;
    }
    else
    {
        proc->parent->cptr = proc->optr;
    }
    nr_process--;
}

// get_pid - alloc a unique pid for process
static int
get_pid(void)
{
    static_assert(MAX_PID > MAX_PROCESS);
    struct proc_struct *proc;
    list_entry_t *list = &proc_list, *le;
    static int next_safe = MAX_PID, last_pid = MAX_PID;
    if (++last_pid >= MAX_PID)
    {
        last_pid = 1;
        goto inside;
    }
    if (last_pid >= next_safe)
    {
    inside:
        next_safe = MAX_PID;
    repeat:
        le = list;
        while ((le = list_next(le)) != list)
        {
            proc = le2proc(le, list_link);
            if (proc->pid == last_pid)
            {
                if (++last_pid >= next_safe)
                {
                    if (last_pid >= MAX_PID)
                    {
                        last_pid = 1;
                    }
                    next_safe = MAX_PID;
                    goto repeat;
                }
            }
            else if (proc->pid > last_pid && next_safe > proc->pid)
            {
                next_safe = proc->pid;
            }
        }
    }
    return last_pid;
}






// forkret -- the first kernel entry point of a new thread/process
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
}

// hash_proc - add proc into proc hash_list
static void
hash_proc(struct proc_struct *proc)
{
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
}

// unhash_proc - delete proc from proc hash_list
static void
unhash_proc(struct proc_struct *proc)
{
    list_del(&(proc->hash_link));
}

// find_proc - find proc frome proc hash_list according to pid
struct proc_struct *
find_proc(int pid)
{
    if (0 < pid && pid < MAX_PID)
    {
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
        while ((le = list_next(le)) != list)
        {
            struct proc_struct *proc = le2proc(le, hash_link);
            if (proc->pid == pid)
            {
                return proc;
            }
        }
    }
    return NULL;
}

int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags)
{
    struct trapframe tf;
    memset(&tf, 0, sizeof(tf));
    tf.gpr.s0 = (uintptr_t)fn;
    tf.gpr.s1 = (uintptr_t)arg;
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
    tf.epc = (uintptr_t)kernel_thread_entry;
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
}


// setup_kstack - alloc pages with size KSTACKPAGE as process kernel stack
static int
setup_kstack(struct proc_struct *proc)
{
    struct Page *page = alloc_pages(KSTACKPAGE);
    if (page != NULL)
    {
        proc->kstack = (uintptr_t)page2kva(page);
        return 0;
    }
    return -E_NO_MEM;
}

// put_kstack - free the memory space of process kernel stack
static void
put_kstack(struct proc_struct *proc)
{
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
}

// setup_pgdir - alloc one page as PDT
static int
setup_pgdir(struct mm_struct *mm)
{
    struct Page *page;
    if ((page = alloc_page()) == NULL)
    {
        return -E_NO_MEM;
    }
    pde_t *pgdir = page2kva(page);
    memcpy(pgdir, boot_pgdir_va, PGSIZE);

    mm->pgdir = pgdir;
    return 0;
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
    free_page(kva2page(mm->pgdir));
}

static void
destroy_mm(struct mm_struct *mm)
{
    if (mm->pgdir != NULL)
    {
        list_entry_t *list = &mm->mmap_list;
        for (list_entry_t *le = list_next(list); le != list; le = list_next(le))
        {
            struct vma_struct *vma = le2vma(le, list_link);
            unmap_range(mm->pgdir, vma->vm_start, vma->vm_end);
        }

        // VMAs can share an upper-level table. Free the lower tables across
        // the entire user range before freeing any remaining upper tables.
        exit_range(mm->pgdir, USERBASE, USERTOP);
        for (size_t i = PDX1(USERBASE); i <= PDX1(USERTOP - 1); i++)
        {
            if (mm->pgdir[i] & PTE_V)
            {
                free_page(pde2page(mm->pgdir[i]));
            }
        }
        put_pgdir(mm);
    }
    mm_destroy(mm);
}

static void
release_mm(struct mm_struct *mm)
{
    if (mm != NULL && mm_count_dec(mm) == 0)
    {
        destroy_mm(mm);
    }
}

static int
copy_mm(uint32_t clone_flags, struct proc_struct *proc)
{
    struct mm_struct *mm, *oldmm = current->mm;

    // 当前是内核线程，没有用户地址空间，子进程也不需要
    if (oldmm == NULL)
    {
        proc->mm = NULL;
        proc->pgdir = boot_pgdir_pa;
        return 0;
    }
    // 共享地址空间（CLONE_VM），只需增加引用计数
    if (clone_flags & CLONE_VM)
    {
        mm_count_inc(oldmm);
        proc->mm = oldmm;
        proc->pgdir = current->pgdir;
        return 0;
    }

    // 普通 fork：为子进程新建一套独立的地址空间
    mm = mm_create();
    if (mm == NULL)
    {
        return -E_NO_MEM;
    }
    if (setup_pgdir(mm) != 0)
    {
        mm_destroy(mm);
        return -E_NO_MEM;
    }

    lock_mm(oldmm);
    int ret = dup_mmap(mm, oldmm);
    unlock_mm(oldmm);
    if (ret != 0)
    {
        destroy_mm(mm);
        return ret;
    }

    mm_count_inc(mm);
    proc->mm = mm;
    proc->pgdir = PADDR(mm->pgdir);
    return 0;
}

static void
copy_thread(struct proc_struct *proc, uintptr_t stack, struct trapframe *tf)
{
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
    *(proc->tf) = *tf;
    proc->tf->gpr.a0 = 0;
    proc->tf->gpr.sp = (stack == 0) ? proc->kstack + KSTACKSIZE : stack;
    proc->context.ra = (uintptr_t)forkret;
    proc->context.sp = (uintptr_t)(proc->tf);
}

static int load_icode(unsigned char *binary, size_t size);

// do_execve - replace the image of current process with the program in binary
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    struct mm_struct *mm = current->mm;
    char local_name[PROC_NAME_LEN + 1] = {0};
    if (mm != NULL &&
        ((len != 0 && !user_mem_check(mm, (uintptr_t)name, len, 0)) ||
         !user_mem_check(mm, (uintptr_t)binary, size, 0)))
    {
        return -E_INVAL;
    }
    if (len > PROC_NAME_LEN)
    {
        len = PROC_NAME_LEN;
    }
    if (len != 0)
    {
        memcpy(local_name, name, len);
    }

    int ret = load_icode(binary, size);
    if (ret == 0)
    {
        set_proc_name(current, local_name);
    }
    return ret;
}

static void
set_user_trapframe(struct trapframe *tf, uintptr_t entry)
{
    memset(tf, 0, sizeof(*tf));
    tf->gpr.sp = USTACKTOP;
    tf->epc = entry;
    tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~(SSTATUS_SPP | SSTATUS_SIE);
}

static int
load_segment(struct mm_struct *mm, const struct proghdr *ph, const unsigned char *binary)
{
    uintptr_t start = ROUNDDOWN(ph->p_va, PGSIZE);
    uintptr_t end = ROUNDUP(ph->p_va + ph->p_memsz, PGSIZE);
    list_entry_t *list = &mm->mmap_list;
    for (list_entry_t *le = list_next(list); le != list; le = list_next(le))
    {
        struct vma_struct *vma = le2vma(le, list_link);
        if (start < vma->vm_end && vma->vm_start < end)
        {
            return -E_INVAL_ELF;
        }
    }

    uint32_t vm_flags = 0, perm = PTE_U;
    if (ph->p_flags & (ELF_PF_R | ELF_PF_W))
    {
        vm_flags |= VM_READ;
        perm |= PTE_R;
    }
    if (ph->p_flags & ELF_PF_W)
    {
        vm_flags |= VM_WRITE;
        perm |= PTE_W;
    }
    if (ph->p_flags & ELF_PF_X)
    {
        vm_flags |= VM_EXEC;
        perm |= PTE_X;
    }

    int ret = mm_map(mm, start, end - start, vm_flags, NULL);
    if (ret != 0)
    {
        return ret;
    }
    uintptr_t file_end = ph->p_va + ph->p_filesz;
    for (uintptr_t la = start; la < end; la += PGSIZE)
    {
        struct Page *page = pgdir_alloc_page(mm->pgdir, la, perm);
        if (page == NULL)
        {
            return -E_NO_MEM;
        }
        unsigned char *dst = page2kva(page);
        memset(dst, 0, PGSIZE);
        uintptr_t from = (la < ph->p_va) ? ph->p_va : la;
        uintptr_t to = (file_end < la + PGSIZE) ? file_end : la + PGSIZE;
        if (from < to)
        {
            memcpy(dst + (from - la), binary + ph->p_offset + (from - ph->p_va), to - from);
        }
    }
    return 0;
}

// load_icode - load an ELF program into the address space of current process
static int
load_icode(unsigned char *binary, size_t size)
{
    struct elfhdr elf;
    if (size < sizeof(elf))
    {
        return -E_INVAL_ELF;
    }
    memcpy(&elf, binary, sizeof(elf));
    // e_elf starts with class, byte order and identification version.
    if (elf.e_magic != ELF_MAGIC || elf.e_elf[0] != 2 || elf.e_elf[1] != 1 ||
        elf.e_elf[2] != 1 || elf.e_type != 2 || elf.e_machine != 243 ||
        elf.e_version != 1 || elf.e_ehsize != sizeof(elf) ||
        elf.e_phentsize != sizeof(struct proghdr) || elf.e_phnum == 0 ||
        elf.e_phoff < sizeof(elf) || elf.e_phoff > size ||
        elf.e_phnum > (size - elf.e_phoff) / sizeof(struct proghdr))
    {
        return -E_INVAL_ELF;
    }

    struct mm_struct *mm = mm_create();
    if (mm == NULL)
    {
        return -E_NO_MEM;
    }
    int ret = setup_pgdir(mm);
    if (ret != 0)
    {
        goto failed;
    }

    const uintptr_t stack_base = USTACKTOP - USTACKSIZE;
    bool entry_mapped = 0;
    for (size_t i = 0; i < elf.e_phnum; i++)
    {
        struct proghdr ph;
        memcpy(&ph, binary + elf.e_phoff + i * sizeof(ph), sizeof(ph));
        if (ph.p_type != ELF_PT_LOAD)
        {
            continue;
        }
        if (ph.p_filesz > ph.p_memsz || ph.p_offset > size || ph.p_filesz > size - ph.p_offset)
        {
            ret = -E_INVAL_ELF;
            goto failed;
        }
        if (ph.p_memsz == 0)
        {
            continue;
        }
        if (ph.p_va < USERBASE || ph.p_va >= stack_base || ph.p_memsz > stack_base - ph.p_va ||
            !(ph.p_flags & (ELF_PF_R | ELF_PF_W | ELF_PF_X)))
        {
            ret = -E_INVAL_ELF;
            goto failed;
        }
        if ((ret = load_segment(mm, &ph, binary)) != 0)
        {
            goto failed;
        }
        if ((ph.p_flags & ELF_PF_X) && ph.p_va <= elf.e_entry && elf.e_entry < ph.p_va + ph.p_memsz)
        {
            entry_mapped = 1;
        }
    }
    if (!entry_mapped || (elf.e_entry & 1))
    {
        ret = -E_INVAL_ELF;
        goto failed;
    }

    ret = mm_map(mm, stack_base, USTACKSIZE, VM_READ | VM_WRITE | VM_STACK, NULL);
    if (ret != 0)
    {
        goto failed;
    }
    for (uintptr_t la = stack_base; la < USTACKTOP; la += PGSIZE)
    {
        struct Page *page = pgdir_alloc_page(mm->pgdir, la, PTE_U | PTE_R | PTE_W);
        if (page == NULL)
        {
            ret = -E_NO_MEM;
            goto failed;
        }
        memset(page2kva(page), 0, PGSIZE);
    }

    // The ELF and the process name may reside in the old user image.
    struct mm_struct *oldmm = current->mm;
    mm_count_inc(mm);
    current->mm = mm;
    current->pgdir = PADDR(mm->pgdir);
    lsatp(current->pgdir);
    flush_tlb();
    if (oldmm != NULL && current->tf != NULL && !trap_in_kernel(current->tf))
    {
        set_user_trapframe(current->tf, elf.e_entry);
    }
    release_mm(oldmm);
    return 0;

failed:
    destroy_mm(mm);
    return ret;
}

// kernel_execve - build a trapframe and jump to the common exception return
//                 path, so that the CPU finally enters U mode
static int
kernel_execve(const char *name, unsigned char *binary, size_t size)
{
    int ret = do_execve(name, strlen(name), binary, size);
    if (ret != 0)
    {
        return ret;
    }

    struct elfhdr elf;
    struct trapframe tf;
    memcpy(&elf, binary, sizeof(elf));
    set_user_trapframe(&tf, elf.e_entry);
    current->tf = &tf;
    forkrets(&tf);
    __builtin_unreachable();
}

// do_wait - wait for a child process (pid) to become a zombie, reclaim it
int do_wait(int pid, int *code_store)
{
    if (code_store != NULL && !user_mem_check(current->mm, (uintptr_t)code_store, sizeof(int), 1))
    {
        return -E_INVAL;
    }

    bool intr_flag;
    local_intr_save(intr_flag);
    for (;;)
    {
        struct proc_struct *child;
        if (pid == 0)
        {
            child = current->cptr;
            while (child != NULL && child->state != PROC_ZOMBIE)
            {
                child = child->optr;
            }
            if (child == NULL && current->cptr == NULL)
            {
                break;
            }
        }
        else
        {
            child = find_proc(pid);
            if (child == NULL || child->parent != current)
            {
                break;
            }
        }

        if (child != NULL && child->state == PROC_ZOMBIE)
        {
            if (code_store != NULL &&
                !copy_to_user(current->mm, code_store, &child->exit_code, sizeof(int)))
            {
                local_intr_restore(intr_flag);
                return -E_INVAL;
            }
            unhash_proc(child);
            remove_links(child);
            local_intr_restore(intr_flag);
            put_kstack(child);
            kfree(child);
            return 0;
        }

        current->state = PROC_SLEEPING;
        current->wait_state = WT_CHILD;
        schedule();
        if (current->flags & PF_EXITING)
        {
            local_intr_restore(intr_flag);
            do_exit(-E_KILLED);
        }
    }
    local_intr_restore(intr_flag);
    return -E_BAD_PROC;
}

// do_fork - create a new process/thread, and return its pid
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
    if (nr_process >= MAX_PROCESS)
    {
        return -E_NO_FREE_PROC;
    }

    struct proc_struct *proc = alloc_proc();
    if (proc == NULL)
    {
        return -E_NO_MEM;
    }
    proc->parent = current;

    int ret = setup_kstack(proc);
    if (ret != 0)
    {
        kfree(proc);
        return ret;
    }
    if ((ret = copy_mm(clone_flags, proc)) != 0)
    {
        put_kstack(proc);
        kfree(proc);
        return ret;
    }
    copy_thread(proc, stack, tf);

    bool intr_flag;
    local_intr_save(intr_flag);
    {
        proc->pid = get_pid();
        hash_proc(proc);
        set_links(proc);
        wakeup_proc(proc);
    }
    local_intr_restore(intr_flag);

    return proc->pid;
}

// do_exit - called by sys_exit: release the address space, turn into a zombie
//           and let the scheduler switch to another process
int do_exit(int error_code)
{
    if (current == idleproc)
    {
        panic("idleproc exit.\n");
    }
    if (current == initproc)
    {
        panic("initproc exit.\n");
    }

    struct mm_struct *mm = current->mm;
    if (mm != NULL)
    {
        lsatp(boot_pgdir_pa);
        flush_tlb();
        current->mm = NULL;
        current->pgdir = boot_pgdir_pa;
        release_mm(mm);
    }
    current->state = PROC_ZOMBIE;
    current->exit_code = error_code;

    bool intr_flag;
    struct proc_struct *proc;
    local_intr_save(intr_flag);
    {
        // wake up the parent if it is waiting for a child
        proc = current->parent;
        if (proc != NULL && proc->wait_state == WT_CHILD)
        {
            wakeup_proc(proc);
        }
        // reparent all children of current to initproc
        while (current->cptr != NULL)
        {
            proc = current->cptr;
            current->cptr = proc->optr;
            proc->yptr = NULL;
            if ((proc->optr = initproc->cptr) != NULL)
            {
                initproc->cptr->yptr = proc;
            }
            proc->parent = initproc;
            initproc->cptr = proc;
            if (proc->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
            {
                wakeup_proc(initproc);
            }
        }
    }
    local_intr_restore(intr_flag);

    schedule();

    panic("do_exit will not return!!\n");
}


// do_kill - set PF_EXITING on the target process, it will exit at the next
//           return to user mode
int do_kill(int pid)
{
    struct proc_struct *proc;
    if ((proc = find_proc(pid)) != NULL)
    {
        if (!(proc->flags & PF_EXITING))
        {
            proc->flags |= PF_EXITING;
            if (proc->state == PROC_SLEEPING)
            {
                wakeup_proc(proc);
            }
        }
        return 0;
    }
    return -E_INVAL;
}

// do_yield - ask the scheduler to reschedule current process
int do_yield(void)
{
    current->need_resched = 1;
    return 0;
}

#define __KERNEL_EXECVE(name, binary, size) ({           \
    cprintf("kernel_execve: pid = %d, name = \"%s\".\n", \
            current->pid, name);                         \
    kernel_execve(name, binary, (size_t)(size));         \
})

#define KERNEL_EXECVE(x) ({                                    \
    extern unsigned char _binary_obj___user_##x##_out_start[], \
        _binary_obj___user_##x##_out_size[];                   \
    __KERNEL_EXECVE(#x, _binary_obj___user_##x##_out_start,    \
                    _binary_obj___user_##x##_out_size);        \
})

#define __KERNEL_EXECVE2(x, xstart, xsize) ({   \
    extern unsigned char xstart[], xsize[];     \
    __KERNEL_EXECVE(#x, xstart, (size_t)xsize); \
})

#define KERNEL_EXECVE2(x, xstart, xsize) __KERNEL_EXECVE2(x, xstart, xsize)

// user_main - the kernel thread that turns itself into the first user process
static int
user_main(void *arg)
{
#ifdef TEST
    int ret = KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    int ret = KERNEL_EXECVE(exit);
#endif
    cprintf("user_main execve failed: %d.\n", ret);
    return ret;
}

// init_main - the second kernel thread, it creates user_main and waits for it
static int
init_main(void *arg)
{
    extern void check_extra(void);
    check_extra();
    extern void check_sync(void);
    check_sync();
    int pid = kernel_thread(user_main, arg, 0);
    if (pid <= 0)
    {
        panic("create user_main failed.\n");
    }

    bool reported = 0;
    for (;;)
    {
        while (do_wait(0, NULL) == 0)
        {
        }
        if (!reported)
        {
            cprintf("all user-mode processes have quit.\n");
            reported = 1;
        }

        bool intr_flag;
        local_intr_save(intr_flag);
        if (current->cptr == NULL)
        {
            current->state = PROC_SLEEPING;
            current->wait_state = WT_CHILD;
            schedule();
        }
        local_intr_restore(intr_flag);
    }
}

void proc_init(void)
{
    int i;
    list_init(&proc_list);
    for (i = 0; i < HASH_LIST_SIZE; i++)
    {
        list_init(hash_list + i);
    }

    if ((idleproc = alloc_proc()) == NULL)
    {
        panic("cannot alloc idleproc.\n");
    }
    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->need_resched = 1;
    set_proc_name(idleproc, "idle");
    current = idleproc;

    int pid = kernel_thread(init_main, "Hello world!!", 0);
    if (pid <= 0)
    {
        panic("create init_main failed.\n");
    }
    initproc = find_proc(pid);
    if (initproc == NULL)
    {
        panic("cannot find initproc.\n");
    }
    set_proc_name(initproc, "init");
}

void cpu_idle(void)
{
    while (1)
    {
        if (current->need_resched)
        {
            schedule();
        }
    }
}

void proc_run(struct proc_struct *proc)
{
    if (proc != current)
    {
        bool intr_flag;
        local_intr_save(intr_flag);
        struct proc_struct *prev = current;
        current = proc;
        write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
                            (proc->pgdir >> RISCV_PGSHIFT));
        flush_tlb();
        switch_to(&prev->context, &proc->context);
        local_intr_restore(intr_flag);
    }
}

// For lab6, set the process's priority (bigger value will get more CPU time)
void lab6_set_priority(uint32_t priority)
{
    cprintf("set priority to %d\n", priority);
    if (priority == 0)
        current->lab6_priority = 1;
    else
        current->lab6_priority = priority;
}
// do_sleep - set current process state to sleep and add timer with "time"
//          - then call scheduler. if process run again, delete timer first.
int do_sleep(unsigned int time)
{
    if (time == 0)
    {
        return 0;
    }
    bool intr_flag;
    local_intr_save(intr_flag);
    timer_t __timer, *timer = timer_init(&__timer, current, time);
    current->state = PROC_SLEEPING;
    current->wait_state = WT_TIMER;
    add_timer(timer);
    local_intr_restore(intr_flag);

    schedule();

    del_timer(timer);
    return 0;
}
