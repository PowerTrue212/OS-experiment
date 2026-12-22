# 功能模块二：Round Robin 调度算法

[PROMPT]

**任务**  
在 `lab6/code/kern/schedule/default_sched.c` 中标有 `//lab6 function2 YOUR CODE` 的位置实现完整的时间片轮转（Round Robin，RR）调度模块，并定义 `default_sched_class` 将其接入 ucore 统一调度器框架。

**操作要求**  
- 只修改 `kern/schedule/default_sched.c`，保留 `//lab6 function2` 标记并将 `YOUR CODE` 替换为分工负责人学号 `2511794`。
- 严格遵循 `kern/schedule/sched.h` 中 `struct sched_class` 和 `struct run_queue` 的定义，不修改通用调度框架 `sched.c`。
- 使用已有链表操作宏和断言接口，保证边界情况安全。

**输出要求**  
直接修改文件；完成后验证内核可完整编译链接，在 QEMU 中使用 `RR_scheduler` 正常运行 `exit`、`yield`、`priority` 等用户程序，并通过 RR 调度器检查逻辑。

[RELY]

- `struct sched_class`、`struct run_queue`、`MAX_TIME_SLICE`（`kern/schedule/sched.h`）。
- `struct proc_struct` 字段：`run_link`、`rq`、`time_slice`、`need_resched`（`kern/process/proc.h`）。
- 双向循环链表与宏：`list_init()`、`list_add_before()`、`list_del_init()`、`list_next()`、`list_empty()`、`le2proc()`、`assert()`（`libs/list.h`、`kern/debug/assert.h`）。
- 对外声明：`extern struct sched_class default_sched_class;`（`kern/schedule/default_sched.h`）。

[GUARANTEE]

```c
static void RR_init(struct run_queue *rq);
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *RR_pick_next(struct run_queue *rq);
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc);
struct sched_class default_sched_class;
```

其中 `default_sched_class.name` 必须为 `"RR_scheduler"`，其余 5 个函数指针分别绑定上述 `RR_*` 函数。

[SPECIFICATION]

## RR_init

**Post-Condition**　初始化 `rq->run_list` 为空链表，置 `rq->proc_num = 0`、`rq->max_time_slice = MAX_TIME_SLICE`、`rq->lab6_run_pool = NULL`。

## RR_enqueue

**Pre-Condition**　`proc` 不在任何运行队列中（`list_empty(&(proc->run_link))`）。  
**Post-Condition**　将 `proc->run_link` 插入队尾（`list_add_before(&(rq->run_list), &(proc->run_link))`）；若 `proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice`，重置为 `rq->max_time_slice`；设置 `proc->rq = rq` 并令 `rq->proc_num++`。

## RR_dequeue

**Pre-Condition**　`proc` 在队列 `rq` 中（`!list_empty(&(proc->run_link)) && proc->rq == rq`）且 `rq->proc_num > 0`。  
**Post-Condition**　调用 `list_del_init(&(proc->run_link))` 移出队列并重置节点，置 `proc->rq = NULL`，令 `rq->proc_num--`。

## RR_pick_next

**Post-Condition**　队列非空时取出队首节点（`list_next(&(rq->run_list))`）并通过 `le2proc(le, run_link)` 返回对应进程（不在此处出队，由框架 `schedule()` 负责调用 `dequeue`）；队列为空时返回 `NULL`。

## RR_proc_tick

**Pre-Condition**　每次时钟中断由 `sched_class_proc_tick(current)` 对非 `idleproc` 进程调用。  
**Post-Condition**　若 `proc->time_slice > 0`，递减 1；当 `proc->time_slice <= 0` 时设置 `proc->need_resched = 1`，触发后续重新调度。
