# Lab 6 实验报告：进程调度

## 实验基本信息

| 项目 | 内容 |
| --- | --- |
| 实验名称 | Lab 6：进程调度 |
| 小组成员 | 2512075-詹力臻、2511440-张博翔、2511794-宋昕睿 |
| 完成日期 | 2026-12-22 |

### 小组分工（不含 Challenge 2）

| 成员 | 必做模块 | Challenge 1（共同完成） |
| --- | --- | --- |
| 2511440-张博翔 | **模块一**：`alloc_proc` / `interrupt_handler` 更新 + 调度器框架 6 项理解分析与流程图 | Challenge 1（算法实现侧）：基于 `sched_class` 实现其他基本调度算法（如 FIFO、SJF / 静态优先级等） |
| 2511794-宋昕睿 | **模块二**：Round Robin 调度算法实现 + 报告对比、优缺点与拓展思考 | Challenge 1（测试与定量分析侧）：设计用户态定量测试用例，对比各算法（RR / Stride / FIFO / SJF 等）的周转时间、等待时间、响应时间及适用场景 |
| 2512075-詹力臻 | **模块三**：Stride Scheduling 调度算法实现（斜堆 + 溢出处理 + `priority.c` 验证）+ 溢出与比例证明 + `sched_init` 切换与整体验收 | 整体验收与报告汇总（待 Challenge 1 完成后并入） |

---

## 一、实验目的

1. 理解操作系统的进程状态转换与主动/被动进程调度机制。
2. 熟悉 ucore“机制与策略分离”的调度器框架（`struct sched_class` 与 `struct run_queue`），掌握通过函数指针解耦调度框架与具体算法的工程方法。
3. 基于调度器框架实现缺省的 Round-Robin（RR）时间片轮转调度算法，理解时间片消耗与抢占式调度闭环。
4. 基于斜堆优先队列实现 Stride Scheduling 步幅调度算法，掌握 32 位无符号整数溢出处理方法及按优先级比例分配 CPU 时间的数学原理。

---

## 二、实验环境

- **操作系统**：Linux（x86_64）
- **交叉编译工具链**：SiFive RISC-V GCC / GDB（`riscv64-unknown-elf-toolchain-10.2.0-2020.12.8`）
- **模拟器与固件**：QEMU 8.2.2（`qemu-system-riscv64 -machine virt -nographic -bios default -kernel bin/ucore.img`），OpenSBI v1.3 默认固件
- **源码目录**：`lab6/code`

| 成员 | AI 编程工具 |
| --- | --- |
| 2511440-张博翔 | *(待成员确认/填写)* |
| 2511794-宋昕睿 | *(待成员确认/填写)* |
| 2512075-詹力臻 | Antigravity |

---

## 三、实验整体逻辑线分析

前序实验（Lab 2～Lab 5）已经完成了物理内存管理、虚拟内存与页表、中断异常处理以及用户进程生命周期管理，但在 Lab 5 中进程调度逻辑仍直接写死在 `schedule()` 内，以简单扫描全局进程链表 `proc_list` 的方式实现 FIFO 轮询。

Lab 6 按照 **“前序迁移 → 框架接入与字段更新 → 经典公平调度（RR） → 优先级比例调度（Stride） → 切换与整体验收”** 的递进逻辑展开：

```text
前序实验代码迁移（PMM / VMM / Trap / Process / Syscall）
  └─ 模块一：在 alloc_proc() 初始化 6 个调度字段；在 interrupt_handler() 将时钟节拍转交 sched_class_proc_tick()
       └─ 调度器框架（sched.h / sched.c）：通过 struct sched_class 5 个接口指针 + struct run_queue 解耦机制与策略
            ├─ 模块二：实现 default_sched_class（RR_scheduler，双向循环链表，时间片均分）
            └─ 模块三：实现 stride_sched_class（stride_scheduler，斜堆优先队列 + 32 位溢出比较，按优先级比例分配 CPU）
                 └─ 在 sched_init() 中将 sched_class 切换为 &stride_sched_class，运行 priority / yield / exit 与 make grade 整体验收
```

---

## 四、实验内容与实现

### 4.1 前序实验代码迁移与环境适配

**涉及文件**：`kern/mm/default_pmm.c`、`kern/mm/pmm.c`、`kern/mm/vmm.c`、`kern/init/entry.S`、`kern/process/proc.c`、`kern/process/switch.S`、`kern/trap/trap.c`、`kern/trap/trapentry.S`、`Makefile`、`tools/grade.sh`。  
**提示词与规格**：[前代码迁移.md](prompt/前代码迁移.md)。

将 Lab 2～Lab 5 的内存管理、中断处理与进程管理代码迁入 `lab6/code`，并针对本地 RISC-V 工具链与 QEMU 8.2.2 环境统一了 `Makefile` 中的 `GCCPREFIX`、`QEMUOPTS` 与 `grade.sh` 调用方式，同时在 `entry.S` / `pmm.c` 中补齐 Sv39 启用瞬间的恒等映射及非叶子页表项权限（`ptd_create`），确保内核在开启物理内存与虚拟内存自检后稳定启动至调度阶段。

---

### 4.2 功能模块一：调度器框架准备、代码更新与理解

**负责人**：2511440-张博翔。  
**涉及函数**：`alloc_proc()`（`kern/process/proc.c`）、`interrupt_handler()`（`kern/trap/trap.c`）。  
**提示词与规格**：[功能模块一_调度器框架准备与更新_prompt.md](prompt/功能模块一_调度器框架准备与更新_prompt.md)。

#### 1. 代码更新摘要
- **`alloc_proc()`（`kern/process/proc.c`）**：在保留前序 PCB 初始化的基础上，对 Lab 6 新增的 6 个调度字段完成确定性初始化：`proc->rq = NULL`、`list_init(&(proc->run_link))`、`proc->time_slice = 0`、`skew_heap_init(&(proc->lab6_run_pool))`、`proc->lab6_stride = 0`、`proc->lab6_priority = 0`，避免未定义指针破坏链表/斜堆操作，同时不提前将 `PROC_UNINIT` 进程放入运行队列。
- **`interrupt_handler()`（`kern/trap/trap.c`）**：在 `IRQ_S_TIMER` 分支中保留 `clock_set_next_event()`、`ticks++` 及 `TICK_NUM` 打印与 `DEBUG_GRADE` 退出检测，移除了 Lab 5 中按固定 tick 硬编码设置 `need_resched` 的旧逻辑；改为在 `current != NULL` 时每次时钟中断调用统一接口 `sched_class_proc_tick(current)`，将时间片扣减与重调度决策完全交给当前绑定的调度类。

#### 2. 调度器框架 6 项理解分析

1. **调度类结构体（`struct sched_class`）分析**  
   `kern/schedule/sched.h` 中的 `struct sched_class` 定义了 1 个名称字段和 5 个函数指针：
   | 成员 | 作用 | 调用时机 |
   | --- | --- | --- |
   | `name` | 标识当前调度算法名称（如 `"RR_scheduler"`、`"stride_scheduler"`） | `sched_init()` 打印当前调度类、单元测试校验 |
   | `init(rq)` | 初始化运行队列内部数据结构与计数器 | 内核启动阶段 `sched_init()` 调用一次 |
   | `enqueue(rq, proc)` | 将就绪进程放入运行队列并维护时间片/`rq`/`proc_num` | `wakeup_proc()` 唤醒非当前进程，以及 `schedule()` 将仍为 `PROC_RUNNABLE` 的当前进程放回队列时（`idleproc` 除外） |
   | `dequeue(rq, proc)` | 将指定进程从运行队列移除并同步状态 | `schedule()` 选出 `next != NULL` 准备投入运行时 |
   | `pick_next(rq)` | 按策略挑选下一个可运行进程（不出队，空队列返回 `NULL`） | `schedule()` 决定下一执行流时 |
   | `proc_tick(rq, proc)` | 处理一次时钟节拍，消耗时间片并在耗尽时置位 `need_resched` | 时钟中断 `IRQ_S_TIMER` 通过 `sched_class_proc_tick(current)` 触发（非 `idleproc` 时） |

   **为何使用函数指针组织接口**：这是 C 语言中经典的面向对象“多态/策略模式”实现。通用调度流程（关中断保护、状态判断、`proc_run` 上下文切换等）被固定在 `sched.c` 中，不同算法只需提供各自的函数指针表即可热替换，避免在框架中写大量 `if/else` 或 `switch` 分支，降低了模块耦合度并便于扩展新策略。

2. **运行队列结构体（`struct run_queue`）分析**  
   - Lab 5 中没有独立的 `struct run_queue`，`schedule()` 直接遍历全局所有进程的 `proc_list`（混杂了 `SLEEPING`、`ZOMBIE` 与 `RUNNABLE` 进程）。
   - Lab 6 引入了专用的 `struct run_queue`，只保存可运行进程，并包含：`run_list`（双向循环链表头）、`proc_num`（就绪进程数）、`max_time_slice`（最大时间片上限）以及 `lab6_run_pool`（斜堆优先队列根指针）。
   - **同时支持链表和斜堆的原因**：不同调度算法对“取下一个进程”的复杂度要求不同。RR/FIFO 只需按队首/队尾存取，双向链表即可做到 $O(1)$ 入队与选取；而 Stride 每次都需选出 `stride` 最小的进程，若用链表扫描需要 $O(N)$，引入斜堆（优先队列）可将选取最小值降为 $O(1)$、插入和删除降为摊还 $O(\log N)$。在同一 `run_queue` 结构中预留两种入口，使两种算法可共用同一套框架接口。

3. **调度器框架函数（`sched_init` / `wakeup_proc` / `schedule`）变化与解耦**  
   - `sched_init()`：Lab 5 无此函数；Lab 6 新增该函数用于绑定全局指针 `sched_class`、关联全局运行队列 `rq = &__rq`、设定 `rq->max_time_slice = MAX_TIME_SLICE` 并调用 `sched_class->init(rq)`。
   - `wakeup_proc(proc)`：Lab 5 仅将进程状态置为 `PROC_RUNNABLE`；Lab 6 在此基础上增加了 `if (proc != current) sched_class_enqueue(proc);`，将唤醒的进程交由当前调度类纳入运行队列。
   - `schedule()`：Lab 5 直接在函数内循环扫描 `proc_list`；Lab 6 彻底移除了算法细节，固定为“清零 `current->need_resched` → 若当前进程仍就绪则 `sched_class_enqueue(current)` → `next = sched_class_pick_next()` → 若非空则 `sched_class_dequeue(next)` → 若为空则回退 `idleproc` → `proc_run(next)`”，调度逻辑与具体策略完全解耦。

4. **调度类初始化流程**  
   内核启动路径为：`kern_entry`（`entry.S`）→ `kern_init()`（`kern/init/init.c`）→ 依次完成 `cons_init`、`dtb_init`、`pmm_init`、`pic_init`、`idt_init`、`vmm_init` → **调用 `sched_init()`**（在 `proc_init()` 与 `clock_init()` 之前）。  
   在 `sched_init()` 中，先初始化 `timer_list`，再令全局静态指针 `sched_class = &default_sched_class`（切换后为 `&stride_sched_class`），接着设置 `rq = &__rq` 与 `rq->max_time_slice = MAX_TIME_SLICE`，最后通过 `sched_class->init(rq)` 调用具体调度类的初始化函数并打印 `sched class: <name>`。自此 `default_sched_class`（或 `stride_sched_class`）便与框架中的 `sched_class_*` 包装函数建立起绑定关系。

5. **完整进程调度流程图与 `need_resched` 作用**

```mermaid
flowchart TD
    A["用户态进程正常执行"] --> B["硬件时钟中断 IRQ_S_TIMER"]
    B --> C["__alltraps 保存现场 -> trap() -> interrupt_handler()"]
    C --> D["clock_set_next_event() & ticks++"]
    D --> E{"current != NULL?"}
    E -- 是 --> F["sched_class_proc_tick(current)"]
    F --> G{"current == idleproc?"}
    G -- 是 --> H["idleproc->need_resched = 1"]
    G -- 否 --> I["sched_class->proc_tick(rq, current)<br/>time_slice--"]
    I --> J{"time_slice <= 0?"}
    J -- 是 --> K["current->need_resched = 1"]
    J -- 否 --> L["保持 need_resched = 0"]
    E -- 否 --> M["回到 trap()"]
    H --> M
    K --> M
    L --> M
    M --> N{"!in_kernel && current->need_resched?"}
    N -- 否 --> O["__trapret / sret 返回原执行流"]
    N -- 是 --> P["调用 schedule()"]
    P --> Q["关中断，置 current->need_resched = 0"]
    Q --> R{"current->state == PROC_RUNNABLE?"}
    R -- 是 --> S["sched_class_enqueue(current)<br/>(非 idleproc 入队并补时间片)"]
    R -- 否 --> T["不入队（如 SLEEPING/ZOMBIE）"]
    S --> U["next = sched_class_pick_next()"]
    T --> U
    U --> V{"next != NULL?"}
    V -- 是 --> W["sched_class_dequeue(next)"]
    V -- 否 --> X["next = idleproc"]
    W --> Y["next->runs++，若 next != current 则 proc_run(next)"]
    X --> Y
    Y --> Z["恢复中断并返回新进程执行"]
```

   **`need_resched` 的作用**：它是中断/系统调用处理与实际进程切换之间的**延迟重调度信号灯**。在时钟中断处理中途（或内核态临界区中）不宜直接执行上下文切换，因此 `proc_tick` 或 `do_yield` 仅置位 `current->need_resched = 1`；等 trap 收尾、即将返回用户态（`!in_kernel`）或内核 `cpu_idle()` 主动检查时，再统一调用 `schedule()` 执行切换，并在 `schedule()` 入口立即将其清零，防止重复触发。

6. **调度算法切换机制**  
   添加新调度算法（如 Stride）只需：
   1. 在新源文件（如 `kern/schedule/default_sched_stride.c`）中实现 `init`/`enqueue`/`dequeue`/`pick_next`/`proc_tick` 五个静态函数，并导出一个 `struct sched_class` 实例（如 `stride_sched_class`）；
   2. 在 `kern/schedule/default_sched.h` 中添加 `extern struct sched_class stride_sched_class;` 声明；
   3. 在 `kern/schedule/sched.c` 的 `sched_init()` 中将 `sched_class = &default_sched_class;` 修改为 `sched_class = &stride_sched_class;`。  
   整个通用调度流程、`trap.c`、`proc.c` 均无需改动，充分体现了框架的高可扩展性。

---

### 4.3 功能模块二：Round Robin 调度算法

**负责人**：2511794-宋昕睿。  
**涉及函数**：`RR_init`、`RR_enqueue`、`RR_dequeue`、`RR_pick_next`、`RR_proc_tick` 与 `default_sched_class`（`kern/schedule/default_sched.c`）。  
**完整 Prompt 与规格**：[功能模块二_RR调度算法_prompt.md](prompt/功能模块二_RR调度算法_prompt.md)。

#### 1. Lab 5 与 Lab 6 同名函数实现对比（以 `schedule()` 为例）
- **Lab 5 实现**：`schedule()` 直接以 `current->list_link` 为起点循环遍历全局进程表 `proc_list`，找到第一个 `state == PROC_RUNNABLE` 的进程并执行 `proc_run(next)`。
- **Lab 6 实现**：`schedule()` 不再访问 `proc_list`，而是依次调用 `sched_class_enqueue(current)`、`sched_class_pick_next()` 和 `sched_class_dequeue(next)`，并在 `next != current` 时才调用 `proc_run(next)`。
- **修改原因与不修改的后果**：Lab 5 的实现将调度策略写死为按进程表顺序扫描，且会重复扫描大量 `PROC_SLEEPING`/`PROC_ZOMBIE` 进程；若 Lab 6 不修改 `schedule()`，则 `run_queue` 与 `sched_class` 接口形同虚设，RR 的时间片轮转和 Stride 的优先级调度都无法生效，同时无法通过切换 `sched_class` 灵活替换调度算法。

#### 2. RR 各接口实现、链表操作与边界处理
- **`RR_init(rq)`**：通过 `list_init(&(rq->run_list))` 初始化带哨兵头结点的双向循环链表，将 `rq->proc_num` 置 0、`rq->max_time_slice` 置为 `MAX_TIME_SLICE`（保证独立单元测试中零初始化的 `test_rq` 也能通过断言）、`rq->lab6_run_pool` 置 `NULL`。
- **`RR_enqueue(rq, proc)`**：先用 `assert(list_empty(&(proc->run_link)))` 防止同一进程重复入队；调用 `list_add_before(&(rq->run_list), &(proc->run_link))` 插入队尾（在双向循环链表中，头结点的前驱即队尾）；当 `proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice` 时将其重置为 `rq->max_time_slice`（处理新建进程初始时间片为 0、时间片耗尽及非法超限值）；同步 `proc->rq = rq` 与 `rq->proc_num++`。
- **`RR_dequeue(rq, proc)`**：通过 `assert(!list_empty(&(proc->run_link)) && proc->rq == rq)` 与 `assert(rq->proc_num > 0)` 防护空队列或跨队列出队；调用 `list_del_init(&(proc->run_link))` 摘除节点并重置其指针，置 `proc->rq = NULL` 并递减 `rq->proc_num`。
- **`RR_pick_next(rq)`**：取 `le = list_next(&(rq->run_list))`；若 `le != &(rq->run_list)` 则通过 `le2proc(le, run_link)` 返回队首进程（不在此处出队，交由框架 `schedule()` 调用 `dequeue`），空队列返回 `NULL`。
- **`RR_proc_tick(rq, proc)`**：仅对非 `idleproc` 调用（`idleproc` 已在 `sched_class_proc_tick` 中直接设 `need_resched = 1`）。当 `proc->time_slice > 0` 时减 1；若减后 `proc->time_slice <= 0`，置 `proc->need_resched = 1`。

#### 3. QEMU 调度现象与 `make grade` 表现
在 `sched_init()` 使用 `default_sched_class`（`"RR_scheduler"`）运行时，`RR Scheduler` 单元测试输出 `[Test RR Scheduler] PASS`；运行 `yield` 时父子进程按先进先出顺序交替让权并完成输出；运行 `priority` 时尽管 5 个子进程分别设置了 1～5 的优先级，但由于 RR 忽略优先级、为所有进程分配相同 `MAX_TIME_SLICE`，各子进程最终累计工作量 `acc` 基本接近（接近 `1 : 1 : 1 : 1 : 1`）。

#### 4. Round-Robin 优缺点与时间片大小影响
- **优点**：实现简单（所有队列操作均为 $O(1)$）；绝对公平，不会出现低优先级进程饥饿；交互式短任务的平均响应时间有明确上界 $(N - 1) \cdot q$。
- **缺点**：无法区分任务优先级与紧迫程度；对 CPU 密集型长任务而言，频繁时间片切换增加了额外的上下文切换与缓存/TLB 失效开销；所有进程长度相近时平均周转时间不如 SJF。
- **时间片大小 $q$ 的权衡**：
  - **$q$ 过小**：上下文切换次数剧增，CPU 有效利用率下降，吞吐量受损；
  - **$q$ 过大**：进程长时间占用 CPU，其他交互式进程等待响应变慢，极端情况下 RR 退化为 FIFO（FCFS）。

#### 5. 拓展思考：优先级 RR 与多核（SMP）支持
- **支持优先级的 RR 调度器（Prompt 改造方向）**：
  1. 将 `run_queue` 的单一 `run_list` 扩展为按优先级分桶的多级队列数组 `run_list[MAX_PRIO]` 及非空位图 `bitmap`（或为不同优先级按权重映射不同初始 `time_slice`）；
  2. `enqueue` 按 `proc->lab6_priority` 挂入对应优先级队列尾部并置位位图，`pick_next` 优先从最高非空优先级队列取队首；
  3. 增加防饥饿机制（如老化 Aging 或每轮动态降级的多级反馈队列 MLFQ），防止低优先级队列永久得不到调度。
- **多核（SMP）支持分析**：当前实现**不支持多核调度**——整个内核仅有一个全局 `static struct run_queue __rq` 和全局指针 `current`，且临界区仅靠 `local_intr_save` 开关本核中断保护，无法阻止其他 CPU 核心并发修改队列。若要支持 SMP，Prompt 中需增加：
  1. Per-CPU 运行队列（`rq[NCPU]`）与 Per-CPU `current` 变量；
  2. 为每个 `run_queue` 引入自旋锁（`spinlock_t rq_lock`）替代单纯的本地关中断，并规范多队列加锁顺序防死锁；
  3. 实现 `sched_class` 中已预留注释的 `load_balance` / `get_proc` 负载均衡接口，以及核间中断（IPI）触发远程核重调度与进程 CPU 亲和性（affinity）约束。

---

### 4.4 功能模块三：Stride Scheduling 调度算法

**负责人**：2512075-詹力臻。  
**涉及文件与函数**：`proc_stride_comp_f`、`stride_init`、`stride_enqueue`、`stride_dequeue`、`stride_pick_next`、`stride_proc_tick`、`stride_sched_class`（`kern/schedule/default_sched_stride.c`）；调度类切换 `sched_init()`（`kern/schedule/sched.c`）。

#### 1. 完整 Prompt 与 Spec
本模块完整 Prompt 归档于 [功能模块三_Stride调度算法_prompt.md](prompt/功能模块三_Stride调度算法_prompt.md)，全文如下：

> **任务**：在 `lab6/code/kern/schedule/default_sched_stride.c` 中标有 `//lab6 function3 YOUR CODE` 的位置实现完整的 Stride Scheduling 调度模块（使用斜堆 `skew_heap` 作为优先队列），定义 `stride_sched_class` 将其接入 ucore 统一调度器框架；随后在 `lab6/code/kern/schedule/sched.c` 的 `sched_init()` 中将当前调度类从 `default_sched_class` 切换为 `stride_sched_class`。
>
> **操作要求**：保留 `//lab6 function3` 标记并将 `YOUR CODE` 替换为 `2512075`；定义 `BIG_STRIDE = 0x7FFFFFFF` 并用 32 位有符号差值处理 `uint32_t` 溢出；妥善处理 `lab6_priority == 0`、空队列、时间片耗尽及状态同步；`proc_stride_comp_f` 严格返回 `1 / 0 / -1`；`stride_sched_class.name` 必须为 `"stride_scheduler"`。
>
> **关键 Spec 约束**：
> - `proc_stride_comp_f(a, b)`：通过 `le2proc(..., lab6_run_pool)` 取进程，计算 `int32_t c = (int32_t)(p->lab6_stride - q->lab6_stride)`，按 `c > 0 / == 0 / < 0` 返回 `1 / 0 / -1`；
> - `stride_init(rq)`：初始化 `run_list`，置 `lab6_run_pool = NULL`、`proc_num = 0`、`max_time_slice = MAX_TIME_SLICE`；
> - `stride_enqueue(rq, proc)`：断言 `proc->rq == NULL`，调用 `skew_heap_insert` 插入斜堆，重置无效时间片，更新 `proc->rq` 和 `rq->proc_num++`；
> - `stride_dequeue(rq, proc)`：断言 `proc->rq == rq && rq->proc_num > 0`，调用 `skew_heap_remove` 移出斜堆并 `skew_heap_init` 重置节点，置 `proc->rq = NULL`、`rq->proc_num--`；
> - `stride_pick_next(rq)`：空堆返回 `NULL`；否则取堆顶进程 `p`，按 `p->lab6_priority == 0 ? BIG_STRIDE : BIG_STRIDE / p->lab6_priority` 累加 `p->lab6_stride` 并返回 `p`；
> - `stride_proc_tick(rq, proc)`：`time_slice > 0` 则递减，`time_slice <= 0` 则置 `need_resched = 1`。

#### 2. Prompt 设计要点与 AI 生成结果核验

| 设计维度 | Prompt 中的描述方式 | AI 生成代码核验结果 |
| --- | --- | --- |
| **Stride 调度规则** | 每次选择 `lab6_stride` 最小的进程，步长 `pass = BIG_STRIDE / priority`，`priority == 0` 时兜底按 1 处理（加 `BIG_STRIDE`） | `stride_pick_next` 直接取堆顶 `rq->lab6_run_pool` 对应进程，显式分支处理 `p->lab6_priority == 0`，避免初始未设优先级时触发除零异常，满足要求 |
| **优先队列数据结构** | 使用 `libs/skew_heap.h` 提供的斜堆接口，同步维护 `rq->lab6_run_pool`、`proc->rq` 与 `rq->proc_num` | `stride_enqueue` / `stride_dequeue` 分别调用 `skew_heap_insert` / `skew_heap_remove` 并写回新的堆根指针；且未误加 `assert(list_empty(&proc->run_link))`，与 `test_lab6.c` 单元测试完全兼容 |
| **溢出比较机制** | 明确 `BIG_STRIDE = 0x7FFFFFFF`，比较函数使用 `(int32_t)(p->lab6_stride - q->lab6_stride)` 并严格返回 `1 / 0 / -1` | 核对 `libs/skew_heap.h` 第 37 行 `if (comp(a, b) == -1)`，生成代码严格返回 `-1` / `0` / `1`，不会因直接返回 `c` 导致斜堆合并逻辑失效 |
| **框架接口与切换** | 导出名为 `"stride_scheduler"` 的 `stride_sched_class`，仅在 `sched_init()` 中切换指针 | 5 个函数指针绑定完整，`stride_init` 同步设置 `rq->max_time_slice = MAX_TIME_SLICE`；`sched.c` 仅改一行即完成切换，通过 `make grade` 60/60 验证 |

#### 3. 溢出边界证明（回答文档提问 1 & 提问 2）

##### （1）证明：任意调度步骤中均有 $\text{STRIDE\_MAX} - \text{STRIDE\_MIN} \le \text{PASS\_MAX}$
采用**数学归纳法**（记运行队列中所有进程步长的最大值为 $\text{PASS\_MAX} = \max_i \text{pass}_i$）：
- **归纳基础**：初始时刻所有进程 `lab6_stride` 均为 0，此时 $\text{STRIDE\_MAX} - \text{STRIDE\_MIN} = 0 \le \text{PASS\_MAX}$，结论成立。
- **归纳假设**：假设第 $k$ 次调度前成立 $\text{STRIDE\_MAX}_k - \text{STRIDE\_MIN}_k \le \text{PASS\_MAX}$。
- **归纳递推**：第 $k$ 次调度必然选中当前具有最小步幅 $\text{STRIDE\_MIN}_k$ 的进程 $P$，将其步幅更新为：
  $$S'_P = \text{STRIDE\_MIN}_k + \text{pass}_P \le \text{STRIDE\_MIN}_k + \text{PASS\_MAX}$$
  而其余进程步幅不变，因此更新后的最小值满足 $\text{STRIDE\_MIN}_{k+1} \ge \text{STRIDE\_MIN}_k$。分两种情况：
  1. 若 $S'_P \le \text{STRIDE\_MAX}_k$：最大值未增大（$\text{STRIDE\_MAX}_{k+1} = \text{STRIDE\_MAX}_k$），最小值不减，故极差不增，仍满足 $\le \text{PASS\_MAX}$；
  2. 若 $S'_P > \text{STRIDE\_MAX}_k$：新的最大值 $\text{STRIDE\_MAX}_{k+1} = S'_P$，于是
     $$\text{STRIDE\_MAX}_{k+1} - \text{STRIDE\_MIN}_{k+1} \le (\text{STRIDE\_MIN}_k + \text{PASS\_MAX}) - \text{STRIDE\_MIN}_k = \text{PASS\_MAX}$$

由数学归纳法得证：在任意时刻，运行队列中任意两个进程的真实 `stride` 差值绝不超过 $\text{PASS\_MAX}$。

##### （2）32 位无符号 `stride` 下 `BIG_STRIDE` 的取值
由于所有有效进程优先级均满足 $\text{priority} \ge 1$（`priority == 0` 按 1 处理），有：
$$|S_p - S_q| \le \text{STRIDE\_MAX} - \text{STRIDE\_MIN} \le \text{PASS\_MAX} = \max_i \left\lfloor \frac{\text{BIG\_STRIDE}}{\text{priority}_i} \right\rfloor \le \text{BIG\_STRIDE}$$

在 32 位补码机器上，将两个 `uint32_t` 类型的 `stride` 做无符号减法再强转为有符号 32 位整数 `int32_t c = (int32_t)(p->lab6_stride - q->lab6_stride)`，其可精确表示的非溢出对称正负范围是 $[-2^{31}+1,\; 2^{31}-1]$，即 `[-0x7FFFFFFF, +0x7FFFFFFF]`。只要保证：
$$\text{BIG\_STRIDE} \le 2^{31} - 1 = \text{0x7FFFFFFF}$$
则即使其中一方刚发生 32 位无符号溢出回绕，模 $2^{32}$ 减法后转 `int32_t` 的结果依然精确等于两者的数学真实差值，从而保证比较结果恒正确。为了使整数除法 $\lfloor \text{BIG\_STRIDE} / \text{priority} \rfloor$ 的舍入误差最小，取最大安全值 **`BIG_STRIDE = 0x7FFFFFFF`**。

#### 4. 比例公平性证明：为何时间片数与优先级成正比

设系统中有 $m$ 个持续处于就绪态（CPU 密集型）的进程 $P_1, P_2, \dots, P_m$，优先级分别为 $p_1, p_2, \dots, p_m$（$p_i \ge 1$），对应步长为 $\text{pass}_i = \frac{\text{BIG\_STRIDE}}{p_i}$（忽略 $\text{BIG\_STRIDE}$ 极大时的微小取整误差）。

假设所有进程从 `stride = 0` 出发，经过总共 $N$ 个时间片的调度后，进程 $P_i$ 累计获得的时间片次数为 $n_i$（$\sum_{i=1}^m n_i = N$），则此时各进程的累计步幅为：
$$S_i = n_i \cdot \text{pass}_i = n_i \cdot \frac{\text{BIG\_STRIDE}}{p_i}$$

根据上节已证明的不变式，任意两个进程 $P_i$、$P_j$ 在任意时刻均满足：
$$|S_i - S_j| \le \text{PASS\_MAX} \le \text{BIG\_STRIDE}$$

将 $S_i$、$S_j$ 代入上式，两边同时除以 $\text{BIG\_STRIDE}$，立得：
$$\left| \frac{n_i}{p_i} - \frac{n_j}{p_j} \right| \le \frac{\text{PASS\_MAX}}{\text{BIG\_STRIDE}} \le 1$$

这意味着：无论总调度次数 $N$ 增长到多大，任意两进程“人均每单位优先级获得的时间片数” $\frac{n_i}{p_i}$ 与 $\frac{n_j}{p_j}$ 之差始终被一个**不超过 1 的常数**锁死！  
进一步地，记 $\frac{n_i}{p_i} = K + \epsilon_i$（其中 $|\epsilon_i| \le 1$），对所有进程求和得 $N = \sum n_i = K \sum p_i + \sum p_i \epsilon_i$，从而当经过足够多的时间片（$N \gg \sum p_i$，即 $K \to \infty$）时，偏差项 $\epsilon_i / K \to 0$，于是对任意 $i, j$ 有：
$$\lim_{N \to \infty} \frac{n_i}{n_j} = \lim_{K \to \infty} \frac{p_i (K + \epsilon_i)}{p_j (K + \epsilon_j)} = \frac{p_i}{p_j}$$

因此，经过足够多的时间片之后，每个进程分配到的时间片数目严格与自身优先级成正比。

#### 5. `priority.c` 实测数据与现象分析
在 `sched_init()` 切换为 `&stride_sched_class` 后，运行 `user/priority.c`（父进程优先级 6，派生 5 个子进程优先级依次设为 1、2、3、4、5，运行至 2000ms 后统计各自 `acc` 计数），实测输出如下：

| 子进程 PID | 设定优先级 | 累计工作量 `acc` | 相邻优先级增量 $\Delta \text{acc}$ | `priority.c` 归一化比值 |
| --- | --- | --- | --- | --- |
| pid 3 | 1 | 664,000 | — | 1 |
| pid 4 | 2 | 996,000 | +332,000 | 2 |
| pid 5 | 3 | 1,344,000 | +348,000 | 2 |
| pid 6 | 4 | 1,704,000 | +360,000 | 3 |
| pid 7 | 5 | 2,028,000 | +324,000 | 3 |

可以看到：
1. 随着优先级从 1 线性增至 5，各子进程获得的 CPU 计算量严格单调递增，且相邻优先级之间的增量高度稳定（均约 **+33 万～+36 万**），与 Stride 的线性比例规律高度一致；
2. `sched result: 1 2 2 3 3`（与实验指导书示例 `1 1 2 2 3` 高度吻合）相对于理想 `1 2 3 4 5` 存在一定常数偏置，原因是 `fork` 期间新建子进程初始 `lab6_stride = 0`、`lab6_priority = 0`，先创建的低优先级子进程 `pid 3` 在其他子进程创建并调整优先级之前已先抢跑了一部分时间，且 `priority.c` 以 `status[0]` 为分母做四舍五入取整，放大了分母偏置的影响。

---

### 4.5 扩展练习 Challenge 1：实现其他基本调度算法

> *(本节待小组成员完成 Challenge 1 算法实现与定量测试分析后补充。)*

---

## 五、AI 协作开发中遇到的 Bug 与解决过程

1. **斜堆比较函数返回值约定与单元测试字段假设**
   - **问题**：检查 `libs/skew_heap.h` 第 37 行发现，斜堆合并逻辑写的是严格相等判断 `if (comp(a, b) == -1)`，而非通用的 `< 0`；此外，自动评测的 `tools/test_lab6.c` 在测试 `stride_sched_class` 时用 `memset(&test_rq, 0, ...)` 清空运行队列且未初始化 `mock_proc.run_link` 和 `test_rq.max_time_slice`。如果直接把 `c = p->lab6_stride - q->lab6_stride` 当作返回值，或盲目沿用 RR 的 `assert(list_empty(&proc->run_link))`，都会导致斜堆顺序错乱或断言失败。
   - **解决**：在 Prompt 规格中显式约束 `proc_stride_comp_f` 严格返回 `1 / 0 / -1`；在 `stride_init` 中同步初始化 `rq->max_time_slice = MAX_TIME_SLICE`；在 `stride_enqueue` 中使用 `assert(proc->rq == NULL)` 替代链表判空断言，最终一次通过 `Stride Scheduler` 单元测试。

2. **前序代码迁移至 QEMU 8.2.2 后的启动与页表权限适配**
   - **问题**：Lab 6 骨架 `entry.S` 默认未建低地址恒等映射，且 `pmm.c` 中 `get_pte` 为非叶子页目录项设置了 `PTE_U`，在较新 RISC-V Sv39 规范（QEMU 8.2.2）下会触发页表项格式违规或切换页表后取指异常。
   - **解决**：在 `entry.S` 中为 `0x80000000` 补充临时恒等映射并在 `pmm_init()` 中及时清除刷 TLB；将 `get_pte()` 中非叶子节点创建改为 `ptd_create(page2ppn(page))`，并相应更新 `check_pgdir()` 断言，确保内存管理与调度自检稳定通过。

3. **`make grade` 运行时 GDB 端口占用导致 `no $qemu_out`**
   - **问题**：整体验收首次执行 `make grade` 时出现 `priority: (13.4s) -check result: no $qemu_out`。通过开启 `sh tools/grade.sh -v` 排查日志，定位到报错 `qemu-system-riscv64: -gdb tcp::1234: Failed to find an available port: Address already in use`——`grade.sh` 默认通过 TCP 1234 端口挂载 GDB 断点 `readline` 来结束 QEMU，端口短暂冲突导致 QEMU 启动即退出、串口输出文件为空。
   - **解决**：确认无残留调试进程占用 1234 端口后重新执行 `make grade`，4.1s 内顺利通过全部检查并获得满分 `60/60`。

---

## 六、测试与验证

在 `lab6/code` 目录下执行 `make grade` 及各用户程序实测，结果汇总如下：

### 1. `make grade` 整体验收输出

```text
lab6 injection complete
priority:                (4.1s)
  -check result:                               -RR Scheduler:                             OK
  -Stride Scheduler:                         OK
OK
  -check output:                             OK
Total Score: 60/60
```

> *(如需在最终提交版中附带终端截图，可在此处补充 `![make grade结果显示](make_grade.png)`。)*

### 2. 用户程序专项验证（`stride_scheduler`）

| 测试项 | 核心实测输出 | 结果 |
| --- | --- | --- |
| `make grade` | `RR Scheduler: OK`、`Stride Scheduler: OK`、`priority` 校验 `OK`、`check output: OK`，**Total Score: 60/60** | 通过 |
| `priority` | `sched class: stride_scheduler`，5 个子进程 `acc` 依次为 `664000 / 996000 / 1344000 / 1704000 / 2028000`，`sched result: 1 2 2 3 3`，`init check memory pass.` | 通过 |
| `yield` | `sched class: stride_scheduler`，`yield pass.`，`all user-mode processes have quit.`，`init check memory pass.` | 通过 |
| `exit` | `sched class: stride_scheduler`，`I am parent, fork a child pid 3`，`exit pass.`，`init check memory pass.` | 通过 |

---

## 七、重要知识点与 OS 原理对照

### 7.1 本实验重要知识点与 OS 原理的对应、关系与差异

| 实验实现 | 对应 OS 原理知识点 | 含义、关系与差异 |
| --- | --- | --- |
| `struct sched_class` 与 `struct run_queue` | 调度机制与调度策略分离（Linux 调度类思想） | 原理强调内核调度框架应与具体策略解耦；本实验用 C 语言函数指针表模拟面向对象多态，与 Linux `sched_class` 思想一致，但省去了调度实体层次结构与调度域。 |
| `IRQ_S_TIMER` → `sched_class_proc_tick` → `need_resched` → `trap()` 抢占检查 | 抢占式调度与时钟驱动时间片管理 | 原理中抢占调度保证用户进程无法独占 CPU；本实验仅在 `!in_kernel` 返回用户态前抢占，内核线程仍采用协作式主动让权，简化了内核同步复杂度。 |
| `default_sched_class`（双向链表 RR） | 时间片轮转调度（Round-Robin） | 与教科书 RR 完全一致，通过固定 `MAX_TIME_SLICE` 轮转实现均等公平，但未区分 I/O 密集型与 CPU 密集型任务。 |
| `stride_sched_class`（`BIG_STRIDE`、斜堆优先队列、补码差值比较） | 按比例份额调度（Proportional Share / Stride Scheduling） | 原理上的 Stride 是确定性版本的彩票调度（Lottery Scheduling）；本实验进一步落地了 $O(\log N)$ 斜堆优先队列，并解决了真实机器有限字长下的 `uint32_t` 溢出比较难题。 |

### 7.2 OS 原理中重要但本实验未对应上的知识点

1. **多核调度（SMP）与负载均衡**：真实系统需要 Per-CPU 运行队列、自旋锁保护、核间迁移（Load Balancing）、CPU 亲和性（Affinity）及 NUMA 感知调度；本实验仅针对单核。
2. **内核态可抢占（Preemptible Kernel）**：现代操作系统（如开启 `CONFIG_PREEMPT` 的 Linux）支持内核态抢占以降低实时延迟，需配合抢占计数器与细粒度锁；ucore 为不可抢占内核。
3. **动态优先级调整与 I/O 交互优化（MLFQ / CFS 睡眠补偿）**：本实验进程优先级需显式调用系统调用设定且运行期不变，缺乏对刚从 I/O 阻塞唤醒的交互式进程给予响应优先或睡眠虚拟时间补偿的机制。
4. **实时调度（EDF / Rate-Monotonic）与组调度（cgroup）**：缺少硬/软实时截止时间保障，以及面向容器/用户组的分层 CPU 配额控制。
5. **优先级反转与优先级继承（Priority Inheritance）**：在锁竞争场景下，高优先级进程等待低优先级持锁者可能引发优先级反转，本实验尚未结合同步互斥机制处理该问题。
