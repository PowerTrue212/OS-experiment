# Lab 5 实验报告：用户程序

## 实验基本信息

| 项目 | 内容 |
| --- | --- |
| 实验名称 | Lab 5：用户程序 |
| 小组成员 | 2512075-詹力臻、2511440-张博翔、2511794-宋昕睿 |
| 完成日期 | 2026-12-06 |

### 小组分工

| 成员          | 必做练习与修复                                                                                     |
| ----------- | ------------------------------------------ |
| 2511440-张博翔 | **模块 3：复制用户进程**。**Challenge 2。**           |
| 2512075-詹力臻 | **模块 2：创建并加载第一个用户进程**。**Challenge 1 COW。** |
| 2511794-宋昕睿 | **模块 1 和模块 4：系统调用与进程控制**。**GDB 和整体验收**。    |

---

## 一、实验目的

1. 了解第一个用户进程的创建、ELF 装载及首次从内核态切换到用户态的完整过程。
2. 理解用户态与内核态特权级隔离及系统调用框架（`ecall` / `sret`）的实现机制。
3. 掌握 `sys_fork`、`sys_exec`、`sys_exit`、`sys_wait`、`sys_yield`、`sys_kill` 等核心进程管理系统调用的内核实现与协作闭环。
4. 掌握写时复制（COW）机制的设计、状态转换及 Dirty COW 权限边界，理解 ucore 用户程序预加载机制。

---

## 二、实验环境

- **操作系统**：Linux（x86_64）
- **交叉编译工具链**：SiFive RISC-V GCC / GDB（`riscv64-unknown-elf-toolchain-10.2.0-2020.12.8`）
- **模拟器与固件**：QEMU 8.2.2（`qemu-system-riscv64 -machine virt -nographic -bios default -kernel bin/ucore.img`），OpenSBI 默认固件
- **源码目录**：`lab5/code`

| 成员          | AI 编程工具                               |
| ----------- | ------------------------------------- |
| 2511440-张博翔 | Codex GPT 6.2 sol                     |
| 2512075-詹力臻 | Codex GPT 6.2 sol                     |
| 2511794-宋昕睿 | Deepseek Harness, deepseek V4.1 flash |

---

## 三、实验整体逻辑线分析

Lab 4 实现了内核线程的创建与调度，但所有执行流都停留在 S 态。Lab 5 在此基础上引入用户态地址空间与系统调用，按“异常与双栈切换 → 系统调用入口 → 首个用户进程启动 → 进程复制（含 COW）→ 进程退出与回收”的顺序形成完整闭环：

```text
kern_init → pmm_init / idt_init / vmm_init → proc_init（idleproc + initproc）
  → init_main（创建 user_main，循环 do_wait 回收子进程）
      └─ user_main → kernel_execve → do_execve / load_icode（装载 ELF、切 satp）
           → 构造用户 trapframe → forkrets → __trapret → sret（首次进入 U 态）
                ├─ ecall → __alltraps → exception_handler → syscall → sys_* → do_*
                ├─ fork（COW 共享映射）→ 写入触发缺页 → resolve_cow_fault
                └─ exit（释放 mm、置 ZOMBIE、唤醒父进程/托孤）→ 父进程 do_wait 回收 PCB 与内核栈
```

---

## 四、实验内容与实现

### 4.1 前序实验代码接入与 `RESTORE_ALL` 改造

**涉及文件**：`kern/mm/default_pmm.c`、`kern/mm/pmm.c`、`kern/process/switch.S`、`kern/schedule/sched.c`、`kern/trap/trap.c`、`kern/trap/trapentry.S`。  
**提示词与规格**：[前序实验代码接入_prompt.md](prompt/前序实验代码接入_prompt.md)。

按前序实验接入物理内存分配、页表操作、时钟中断与进程调度框架。针对 Lab 5 引入用户栈带来的双栈切换需求，将 `trapentry.S` 中的 `RESTORE_ALL` 扩充为 U 态 / S 态双向返回：恢复现场前读取 `sstatus` 的 `SSTATUS_SPP` 位，若返回 U 态（`SPP == 0`），先把弹出 trapframe 后的内核栈顶（`sp + 36 * REGBYTES`）存回 `sscratch`，再恢复寄存器与用户栈指针并 `sret`；若返回 S 态（`SPP == 1`），则保持 `sscratch == 0` 不变，确保下次陷入时 `SAVE_ALL` 能正确区分来源。

---

### 4.2 功能模块一：用户态系统调用

**负责人**：2511794-宋昕睿。  
**涉及函数**：`exception_handler`（`kern/trap/trap.c`）；`syscall` 及 `sys_exit`、`sys_fork`、`sys_wait`、`sys_exec`、`sys_yield`、`sys_kill`、`sys_getpid`、`sys_putc`、`sys_pgdir`（`kern/syscall/syscall.c`）。  
**提示词与规格**：[功能模块一_用户态系统调用_prompt.md](prompt/功能模块一_用户态系统调用_prompt.md)。

#### 实现理解与过程
1. **异常识别与 `epc` 前移**：用户库将系统调用号放入 `a0`、参数放入 `a1`～`a5` 后执行 `ecall`。`exception_handler` 识别 `CAUSE_USER_ECALL` 后先执行 `tf->epc += 4` 再调用 `syscall()`，既避免 `sret` 返回后重复执行 `ecall`，也保证 `fork` 复制出的子进程上下文指向 `ecall` 下一条指令。
2. **统一分发与参数转发**：`syscall()` 检查 `num < NUM_SYSCALLS && syscalls[num] != NULL` 后分发至对应 `sys_*` 并将返回值写回 `tf->gpr.a0`；非法编号统一写回 `-E_INVAL`。各 `sys_*` 将寄存器参数转发至 `do_*` 或内核接口，用户指针合法性由各 `do_*` 通过 `user_mem_check` / `copy_to_user` 校验。
3. **用户异常隔离**：除 `CAUSE_USER_ECALL`（及 COW 写缺页）外，其他用户态异常不再引发内核 panic，而是打印 trapframe 后置位 `PF_EXITING`，由 `trap()` 返回前调用 `do_exit(-E_KILLED)` 终止出错进程。

---

### 4.3 功能模块二：创建并加载第一个用户进程

**负责人**：2512075-詹力臻（`alloc_proc`、`kernel_thread`、`copy_thread`、`user_main`、`kernel_execve`、`do_execve`、`load_icode`）；2511794-宋昕睿（`init_main`、`do_wait`）。  
**涉及函数**：`alloc_proc`、`kernel_thread`、`copy_thread`、`init_main`、`user_main`、`kernel_execve`、`do_execve`、`load_icode`、`do_wait`（`kern/process/proc.c`）。  
**提示词与规格**：[功能模块二_创建加载第一个用户进程_prompt.md](prompt/功能模块二_创建加载第一个用户进程_prompt.md)。

#### 实现理解与过程
1. **内核线程与过渡启动**：`alloc_proc` 补齐 `exit_code`、`wait_state` 与进程树指针 `cptr/yptr/optr` 的初始化；`kernel_thread` 构造 S 态 trapframe（`SPP=1, SPIE=1`、`epc=kernel_thread_entry`）并调用 `do_fork`；`copy_thread` 在内核栈顶下方布置 trapframe、设子进程返回值 `a0=0`，并令 `context.ra = forkret` 以复用中断返回路径。`init_main` 创建 `user_main` 后循环调用 `do_wait(0, NULL)` 回收子进程，全部退出后打印结束信息并进入 `WT_CHILD` 睡眠，避免 `initproc` 退出触发 panic。
2. **ELF 装载与原子切换**：`do_execve` 先校验并把进程名拷贝到内核栈缓冲区，再调用 `load_icode`。`load_icode` 校验 ELF 头、程序头表边界与 `PT_LOAD` 段的合法性（防溢出、不重叠、入口落在可执行段且 2 字节对齐），在新建的 `mm` 中装载各段、清零 `.bss` 尾区并预分配用户栈；全部完成后再切换 `current->mm`/`satp`/TLB，最后释放旧 `mm`。任一步失败则销毁新 `mm`，确保旧进程地址空间完好。
3. **首次进入 U 态与子进程回收**：`kernel_execve` 调用 `do_execve` 后不能直接返回（否则仍停留在 S 态），而是在栈上构造用户态 trapframe（`SPP=0, SPIE=1, sp=USTACKTOP, epc=e_entry`），调用 `forkrets(&tf)` 经 `__trapret` 与 `sret` 首次切入 U 态。`do_wait` 在临界区内查找僵尸子进程，先通过 `copy_to_user` 写回退出码，再摘除链表并释放内核栈与 PCB；子进程未退出则睡眠等待，无匹配子进程返回 `-E_BAD_PROC`。

---

### 4.4 功能模块三：复制用户进程

**负责人**：2511440-张博翔。  
**涉及函数**：`do_fork`、`copy_mm`（`kern/process/proc.c`）；`dup_mmap`（`kern/mm/vmm.c`）；`copy_range`（`kern/mm/pmm.c`）。  
**提示词与规格**：[功能模块三_复制用户进程_prompt.md](prompt/功能模块三_复制用户进程_prompt.md)。

#### 实现理解与过程
1. **进程创建与原子挂接**：`do_fork` 检查进程数上限后依次执行 `alloc_proc → setup_kstack → copy_mm → copy_thread`，任一步失败逆序释放已分配资源；最后在 `local_intr_save` 临界区内分配 PID、加入哈希表与进程树并 `wakeup_proc`，避免半初始化状态暴露给调度器。
2. **地址空间分流**：`copy_mm` 区分三类场景——内核线程（`oldmm == NULL`）沿用 `boot_pgdir_pa`；`CLONE_VM` 递增 `oldmm` 引用计数共享同一页表；普通 `fork` 则新建 `mm` 与页目录，加锁源 `mm` 后调用 `dup_mmap` 复制映射，成功后递增 `mm_count` 并更新 `proc->pgdir = PADDR(mm->pgdir)`。
3. **VMA 复制与页表完整回收**：`dup_mmap` 按序复制全部 VMA 并经 `copy_range` 建立子页表映射（扩展为 COW 共享，见 4.6 节）。同时引入 `destroy_mm` 在进程退出或 `fork`/`exec` 失败回滚时按整个 `[USERBASE, USERTOP)` 清理共享上级页表，解决 `testbss` 退出后少回收两张页表页的问题。

---

### 4.5 功能模块四：其余系统调用

**负责人**：2511794-宋昕睿。  
**涉及函数**：`do_exit`、`do_yield`、`do_kill`（`kern/process/proc.c`）。  
**提示词与规格**：[功能模块四_其余系统调用_prompt.md](prompt/功能模块四_其余系统调用_prompt.md)。

#### 实现理解与过程
1. **进程退出与托孤（`do_exit`）**：禁止 `idleproc` 和 `initproc` 退出。先切换 `satp` 到 `boot_pgdir_pa` 并刷新 TLB，再释放用户 `mm`，随后标记为 `PROC_ZOMBIE` 并记录 `exit_code`。在中断临界区内唤醒处于 `WT_CHILD` 的父进程，并将所有子进程改挂到 `initproc` 名下；最后调用 `schedule()` 永不返回，PCB 与内核栈留待父进程 `do_wait` 释放。
2. **主动让出（`do_yield`）**：将 `current->need_resched` 置 1 并返回 0，由 `trap()` 返回用户态前的检查点触发调度切换。
3. **终止目标进程（`do_kill`）**：按 PID 查找目标进程并设置 `PF_EXITING`，若目标处于 `PROC_SLEEPING` 则立即唤醒，使其在唤醒后或下次返回用户态前统一走 `do_exit(-E_KILLED)`；找不到目标时返回 `-E_INVAL`。

---

### 4.6 扩展练习 Challenge 1：Copy-on-Write (COW) 机制

**负责人**：2512075-詹力臻。  
**提示词与规格**：[扩展练习_COW写时复制_prompt.md](prompt/扩展练习_COW写时复制_prompt.md)。  
**详细验证记录**：[COW 设计与验证.md](COW%20设计与验证.md)。

#### 1. 核心设计
- **标志位**：利用 Sv39 页表项软件保留位定义 `PTE_COW = 0x100`（`kern/mm/mmu.h`），用以区分“因 `fork` 临时写保护的可写页（`W=0, COW=1`）”和“普通只读页（`W=0, COW=0`）”。
- **两阶段共享与 OOM 回滚（`dup_mmap` / `copy_range`）**：第一阶段只复制 VMA 并通过 `copy_range(..., share=1)` 安装子页表项（原可写/COW 页在子页表中置 `W=0, COW=1`，`page_insert` 自动递增引用计数），此阶段不改父页表；全部成功后再进入第二阶段，将父页表中所有用户可写页改为 `W=0, COW=1` 并 `flush_tlb()`。若第一阶段中途 OOM，直接 `destroy_mm(to)` 回收即可，父页表保持完整可写。
- **用户态写缺页解析（`exception_handler` → `resolve_cow_fault`）**：用户态写入 COW 页触发 `CAUSE_STORE_PAGE_FAULT`。`resolve_cow_fault` 先做双重检查——`user_mem_check(mm, addr, 1, 1)` 确认 VMA 可写，且 PTE 满足 `PTE_V | PTE_U | PTE_COW` 且 `PTE_W == 0`（普通只读页直接返回 `-E_INVAL` 走异常杀进程）。校验通过后：若 `page_ref(page) == 1`，直接原地恢复 `PTE_W` 并清除 `PTE_COW`；若 `page_ref(page) > 1`，则分配新页拷贝 4 KiB 并通过 `page_insert` 替换映射（旧页引用减 1）。完成后直接返回（不推进 `epc`），由 CPU 重试原存储指令。
- **内核写回 COW 页（`copy_to_user`）**：`waitpid(pid, &code)` 等系统调用需在内核态写入用户变量，若目标页处于 COW 只读态直接 `memcpy` 会触发内核写缺页。`copy_to_user` 先校验目标区间可写，再逐页检查并在 `!(*pte & PTE_W)` 时调用 `resolve_cow_fault` 完成拆分，全部就绪后再拷贝。

#### 2. COW 页表项状态转换（有限状态自动机）

```mermaid
stateDiagram-v2
    [*] --> Invalid
    Invalid --> RW : load_icode 装载可写段/栈 (W=1, COW=0)
    Invalid --> RO : load_icode 装载只读段 (W=0, COW=0)
    RW --> COW : 普通 fork 两阶段提交 (父子 W=0, COW=1, ref++)
    COW --> COW : 再次 fork (ref++) / 读操作 / 拆分 OOM
    COW --> RW : 写入且 ref > 1 (拷贝新页, 旧页 ref--, 新页 W=1, COW=0)
    COW --> RW : 写入且 ref == 1 (原地恢复 W=1, COW=0)
    RO --> RO : fork 共享 (ref++) / 写入被拒绝 (-E_INVAL)
    RW --> Invalid : exit/exec 解除映射 (ref--, 归零释放)
    COW --> Invalid : exit/exec 解除映射 (ref--, 归零释放)
    RO --> Invalid : exit/exec 解除映射 (ref--, 归零释放)
```

| 当前状态 | 事件与条件 | 下一状态与动作 |
| --- | --- | --- |
| 可写（`W=1, COW=0`） | 普通 `fork` 提交 | 父子共享物理页，均转为 `COW`（`W=0, COW=1`），`ref++`，刷新 TLB |
| `COW`（`W=0, COW=1`） | 再次 `fork` | 子进程继承 `COW`，`ref++` |
| `COW`（`W=0, COW=1`） | 写入且 `ref > 1` | 写方分配私有页并拷贝，转为可写；旧页 `ref--`，其余进程维持 `COW` |
| `COW`（`W=0, COW=1`） | 写入且 `ref == 1` | 原地恢复 `W=1, COW=0`，刷新 TLB |
| `COW`（`W=0, COW=1`） | 拆分时分配新页失败 | 维持 `COW` 与原引用；用户缺页走异常退出，内核写回返回失败 |
| 普通只读（`W=0, COW=0`） | `fork` 或写入 | `fork` 共享维持只读；写入被 `resolve_cow_fault` 拒绝 |
| 任意有效状态 | `exit` / `exec` | 解除映射并 `ref--`，归零时释放物理页 |

#### 3. Dirty COW（CVE-2016-5195）分析与受控回归
- **漏洞成因**：Linux 在处理私有只读映射的 COW 重试路径中存在 TOCTOU 竞态——线程 A 触发 COW 准备写入，线程 B 并发执行 `madvise(MADV_DONTNEED)` 清除页表项，线程 A 重试查找时重新映射回原始只读页却跳过了写权限检查，导致只读文件页被篡改。
- **ucore 下的分析与回归验证**：ucore Lab 5 为单核模型且无并发 `madvise`，`resolve_cow_fault` 与 `copy_to_user` 在检查到更新期间不发生抢占调度；若省略 `PTE_COW` 检查或允许内核绕过 COW 写回，则会复现“只读页被提权改写 / 共享页被污染”的同类问题。本实验在 `user/cow.c` 中构造受控回归：验证父/子/孙三代写入隔离、`waitpid` 写回不污染持续观察的 `observer` 进程、写 `.rodata` 触发 `CAUSE_STORE_PAGE_FAULT` 被杀（`-E_KILLED`），以及 `waitpid(writer, &read_only)` 返回 `-E_INVAL` 且不破坏只读数据。

---

### 4.7 扩展练习 Challenge 2：用户程序预加载时机、与常用操作系统的区别及原因

**负责人**：2511440-张博翔。

1. **何时被预先加载到内存**：
   - **编译链接期**：`user/*.c` 经 `tools/user.ld` 静态链接为起始地址 `0x800020` 的 ELF 文件 `obj/__user_<name>.out`；随后 `Makefile` 通过 `ld ... --format=binary $(USER_BINS) --format=default` 将所有用户 ELF 字节流直接嵌入内核镜像 `bin/kernel`（生成 `_binary_obj___user_<name>_out_start/_size` 符号），再由 `objcopy` 生成 `bin/ucore.img`。
   - **引导加载期**：QEMU 启动时由 OpenSBI 固件在内核入口 `kern_entry` 执行**之前**，将整个 `bin/ucore.img`（含内嵌的全部用户 ELF）一次性载入物理内存 `0x80200000` 起始处。因此 `user_main` 调用 `load_icode` 时，只是从内核内存中读取并拷贝 ELF 各段到新进程的用户空间。
2. **与常用操作系统（如 Linux）的区别**：
   - **存储与加载时机**：ucore 将用户程序打包进内核随启动一次性载入内存；Linux 将可执行文件存在磁盘文件系统，仅在 `execve` 时建立文件映射，物理页通过缺页中断**按需调页（Demand Paging）**读入。
   - **链接与共享**：ucore 为静态链接且每次装载整份复制；Linux 支持动态链接（`.so`）与页缓存共享，多个进程运行同一程序可共享只读代码页。
   - **解耦程度**：ucore 增改用户程序必须重新链接内核镜像；Linux 内核与用户程序完全解耦。
3. **原因**：
   - Lab 5 聚焦于用户态切换、系统调用与进程管理，尚未实现块设备驱动与文件系统，无法从磁盘读取可执行文件；同时为降低教学复杂度，暂未引入按需调页与页缓存子系统，采用 Link-in-Kernel 预加载作为过渡方案。

---

### 4.8 分支任务：双重 GDB 调试系统调用与返回

**负责人**：2511794-宋昕睿。

> （预留位置：待宋昕睿合并双重 GDB 观测 `ecall` / `sret` 的流程记录、QEMU TCG 翻译源码分析与调试截图。）

---

## 五、AI 协作开发中遇到的 Bug 与解决过程

1. **`testbss` 退出后少回收 2 张页表页**
   - **现象**：在验证物理页完整回收时，运行 `testbss` 前后统计空闲物理页，发现进程退出后始终少回收 2 页。
   - **原因**：原 `exit_mmap` 按单个 VMA 分别调用 `exit_range(pgdir, vma->vm_start, vma->vm_end)`；但多个 VMA 会共享同一个一级/二级页目录页，且 `exit_range` 遇到空 `pde0` 时会把 `free_pd0` 置 0，导致所有叶子页解除映射后上级页表页残留。
   - **解决**：新增 `destroy_mm`，先逐 VMA 执行 `unmap_range`，再对整个用户区 `[USERBASE, USERTOP)` 调用 `exit_range`，随后释放 `PDX1(USERBASE)..PDX1(USERTOP - 1)` 残留的一级页目录页，最后调用 `put_pgdir` 与 `mm_destroy`。复测 `cow` 和 `testbss` 运行前后空闲页均为 31,555 页。

2. **`waitpid` 写回 COW 页导致内核写缺页 / 污染共享页**
   - **现象**：引入 COW 后，父进程 `fork` 完调用 `waitpid(child, &code)`，由于 `code` 所在栈页或数据页仍处于 COW 只读态（`W=0, COW=1`），内核在 `do_wait` 中直接向用户地址写回退出码会触发内核态 `CAUSE_STORE_PAGE_FAULT` 导致 panic（若绕过写保护则会污染共享同一物理页的子进程）。
   - **解决**：完善 `copy_to_user`，先用 `user_mem_check` 校验目标区间可写，再逐页检查并在 `!(*pte & PTE_W)` 时主动调用 `resolve_cow_fault` 完成拆分或原地恢复写权限，全部就绪后再 `memcpy`；同时在 `do_wait` 中将 `copy_to_user` 放在 `unhash_proc`/`remove_links` 之前，失败时返回 `-E_INVAL` 并保留僵尸子进程供重试。

---

## 六、测试与验证

在 `lab5/code` 目录下执行 `make grade`、`make run-nox-cow`、`make run-nox-testbss` 验证结果如下：

| 检查项 | QEMU 8.2.2 实测结果 |
| --- | --- |
| 课程 `make grade` | **130 / 130**（13 个用户态评分项及内嵌内核自检 `Process Create` / `Syscall` / `Process Control` 全部 `OK`） |
| 默认 `exit` | 输出 `exit pass.`、`all user-mode processes have quit.`、`init check memory pass.`，`initproc` 睡眠不 panic |
| `make run-nox-cow` | 输出 `cow isolation pass.`、`cow read-only and wait writeback pass.`、`cow pass.`，只读写入触发 `cause 0x0000000f` 被杀 |
| 物理页回收 | `cow` 与 `testbss` 运行前和完全回收后空闲物理页一致（31,555 → 31,555） |
| COW 路径与 OOM 回滚 | 实测观测到多引用拷贝与单引用原地恢复；临时注入 `-E_NO_MEM` 验证父页保持可写、二次 `fork` 成功（31,544 → 31,544） |

make grade结果显示
![make grade结果显示](make_grade.png)

gdb调试结果
用"三窗口 / 双重 gdb"观察一次完整的系统调用往返：用户态 `ecall` 触发异常 → 内核在 S 态处理 → `sret` 返回用户态。

make debug窗口：
![make debug窗口](prompt/make_debug.png)

gdb调试窗口2：
![gdb调试窗口2-1](prompt/窗口2%20(1).png)
![gdb调试窗口2-2](prompt/窗口2%20(2).png)
![gdb调试窗口2-3](prompt/窗口2%20(3).png)

gdb调试窗口3：
![gdb调试窗口3-1](prompt/窗口3%20(1).png)
![gdb调试窗口3-2](prompt/窗口3%20(2).png)

---

## 七、重要知识点与 OS 原理对照

### 7.1 本实验重要知识点与 OS 原理的对应、关系与差异

| 实验实现 | 对应 OS 原理知识点 | 含义、关系与差异 |
| --- | --- | --- |
| `ecall`/`sret`、`SAVE_ALL`/`RESTORE_ALL`、`sscratch` 双栈切换 | 特权级隔离、陷入机制与系统调用 | 原理强调用户态通过受控入口请求内核服务；本实验落到 RISC-V U/S 态切换、`sstatus`/`sepc`/`sscratch` 维护及 `a0`～`a5` 寄存器传参。 |
| `proc_struct`、`mm_struct`、`vma_struct` 与 Sv39 页表 | 进程控制块与虚拟地址空间隔离 | 每个用户进程通过独立页表隔离低地址用户空间，同时共享高地址内核映射。 |
| `load_icode`、`do_execve`、`kernel_execve` | 程序装载与初始用户进程启动 | 原理中 `exec` 通常从文件系统按需加载；本实验从预嵌入内核的 ELF 一次性装载，并由 `kernel_execve` 借 `forkrets` 首次切入 U 态。 |
| `do_fork`、`PTE_COW`、`resolve_cow_fault`、`copy_to_user` | 进程派生与写时复制（COW） | 延迟复制页面以降低 `fork` 开销；本实验用 Sv39 软件保留位与引用计数实现，并补齐了内核写回 COW 页与两阶段回滚。 |
| `do_exit`、`do_wait`、僵尸态、孤儿进程托孤 `initproc` | 进程生命周期与资源回收 | 与 POSIX 模型一致：进程退出时不能自我释放内核栈与 PCB，需经僵尸态由父进程回收，孤儿进程由 `initproc` 兜底。 |

### 7.2 OS 原理中重要但本实验未对应上的知识点

1. **抢占式多级调度算法**：目前仅实现简单轮询调度，尚未涉及优先级、多级反馈队列（MLFQ）或 CFS/Stride 等调度策略。
2. **动态内存映射与按需调页 / Swap**：用户堆扩展（`brk`/`mmap`）、缺页按需分配物理页以及磁盘页面置换尚未实现。
3. **文件系统加载与动态链接**：缺少块设备驱动、文件系统、页缓存和 `.so` 动态链接器。
4. **多核并发（SMP）与跨核同步**：当前运行在单核下仅用开关本地中断保护临界区，未实现多核锁与跨核 TLB Shootdown。
5. **完整 IPC、信号机制与 `argv`/`envp` 传参**：管道、共享内存、异步信号处理及命令行参数压栈尚未实现。
