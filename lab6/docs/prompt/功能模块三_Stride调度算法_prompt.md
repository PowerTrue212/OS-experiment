# 功能模块三：Stride Scheduling 调度算法

[PROMPT]

**任务**  
在 `lab6/code/kern/schedule/default_sched_stride.c` 中标有 `//lab6 function3 YOUR CODE` 的位置实现完整的 Stride Scheduling 调度模块（使用斜堆 `skew_heap` 作为优先队列），定义 `stride_sched_class` 将其接入 ucore 统一调度器框架；随后在 `lab6/code/kern/schedule/sched.c` 的 `sched_init()` 中将当前调度类从 `default_sched_class` 切换为 `stride_sched_class`。

**操作要求**  
- 在 `kern/schedule/default_sched_stride.c` 中保留 `//lab6 function3` 标记，并将 `YOUR CODE` 替换为分工负责人学号 `2512075`。
- 遵循 `kern/schedule/sched.h` 中 `struct sched_class` 和 `struct run_queue` 的定义，仅在 `kern/schedule/sched.c` 的 `sched_init()` 中切换 `sched_class = &stride_sched_class;`。
- 定义 `BIG_STRIDE` 为 `0x7FFFFFFF`，在比较函数中通过 32 位有符号差值正确处理 `uint32_t` 类型的 `lab6_stride` 溢出回绕问题。
- 正确处理 `lab6_priority == 0`（防除零）、运行队列为空、时间片耗尽与状态同步等边界情况。

**输出要求**  
直接修改目标文件；完成后执行 `make`、`make run-nox-priority`（及 RR/Stride 对比）与 `make grade` 整体验收，确保通过 `RR Scheduler`、`Stride Scheduler` 单元测试与 `priority` 进程调度比例验证。

[RELY]

- `struct sched_class`、`struct run_queue`、`MAX_TIME_SLICE`（`kern/schedule/sched.h`）。
- `struct proc_struct` 字段：`lab6_run_pool`、`lab6_stride`、`lab6_priority`、`rq`、`time_slice`、`need_resched`（`kern/process/proc.h`）。
- 斜堆优先队列与宏：`skew_heap_entry_t`、`skew_heap_init()`、`skew_heap_insert()`、`skew_heap_remove()`、`list_init()`、`le2proc()`、`assert()`（`libs/skew_heap.h`、`libs/list.h`、`kern/debug/assert.h`）。
- 对外声明：`extern struct sched_class stride_sched_class;`（`kern/schedule/default_sched.h`）。

[GUARANTEE]

```c
#define BIG_STRIDE 0x7FFFFFFF

static int proc_stride_comp_f(void *a, void *b);
static void stride_init(struct run_queue *rq);
static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *stride_pick_next(struct run_queue *rq);
static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc);
struct sched_class stride_sched_class;
```

其中 `stride_sched_class.name` 必须为 `"stride_scheduler"`，其余 5 个函数指针分别绑定上述 `stride_*` 函数；`proc_stride_comp_f` 严格返回 `1`、`0`、`-1` 以满足 `skew_heap_merge` 对 `comp(a, b) == -1` 的约定。

[SPECIFICATION]

## proc_stride_comp_f

**Pre-Condition**　`a`、`b` 分别指向两个进程的 `lab6_run_pool` 字段。  
**Post-Condition**　通过 `le2proc(a, lab6_run_pool)` 和 `le2proc(b, lab6_run_pool)` 获取进程指针 `p`、`q`，计算有符号 32 位差值 `int32_t c = (int32_t)(p->lab6_stride - q->lab6_stride)`；若 `c > 0` 返回 `1`，`c == 0` 返回 `0`，`c < 0` 返回 `-1`。

## stride_init

**Post-Condition**　调用 `list_init(&(rq->run_list))`，置 `rq->lab6_run_pool = NULL`、`rq->proc_num = 0`、`rq->max_time_slice = MAX_TIME_SLICE`。

## stride_enqueue

**Pre-Condition**　`proc` 当前不在任何运行队列中（`proc->rq == NULL`）。  
**Post-Condition**　调用 `skew_heap_insert(rq->lab6_run_pool, &(proc->lab6_run_pool), proc_stride_comp_f)` 更新 `rq->lab6_run_pool`；若 `proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice`，将其重置为 `rq->max_time_slice`；设置 `proc->rq = rq` 并令 `rq->proc_num++`。

## stride_dequeue

**Pre-Condition**　`proc->rq == rq` 且 `rq->proc_num > 0`。  
**Post-Condition**　调用 `skew_heap_remove(rq->lab6_run_pool, &(proc->lab6_run_pool), proc_stride_comp_f)` 更新 `rq->lab6_run_pool`，重新初始化 `proc->lab6_run_pool` 节点，置 `proc->rq = NULL` 并令 `rq->proc_num--`。

## stride_pick_next

**Post-Condition**　若 `rq->lab6_run_pool == NULL` 返回 `NULL`；否则通过 `le2proc(rq->lab6_run_pool, lab6_run_pool)` 取出当前 `lab6_stride` 最小的进程 `p`（不出队，由框架 `schedule()` 负责调用 `dequeue`）；若 `p->lab6_priority == 0` 则令 `p->lab6_stride += BIG_STRIDE`，否则令 `p->lab6_stride += BIG_STRIDE / p->lab6_priority`；返回 `p`。

## stride_proc_tick

**Pre-Condition**　每次时钟中断由 `sched_class_proc_tick(current)` 对非 `idleproc` 进程调用。  
**Post-Condition**　若 `proc->time_slice > 0`，递减 1；当 `proc->time_slice <= 0` 时设置 `proc->need_resched = 1`，触发后续重新调度。
