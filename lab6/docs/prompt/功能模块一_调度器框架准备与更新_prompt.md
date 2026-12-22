# 功能模块一：调度器框架准备与更新

[PROMPT]

**任务**  
在 `lab6/code/kern/process/proc.c` 与 `lab6/code/kern/trap/trap.c` 中完成 Lab 6 功能模块一的代码更新：
1. 在 `alloc_proc()` 的 `//lab6 function1-1 YOUR CODE update alloc_proc` 标记处补全调度器新增字段初始化。
2. 在 `interrupt_handler()` 的 `//lab6 function1-2 YOUR CODE update interrupt_handler` 标记处将时钟中断节拍转发给统一调度框架接口 `sched_class_proc_tick(current)`。

**操作要求**  
- 只修改上述两处目标函数，保留前序实验对其他 PCB 字段、中断分支和 `DEBUG_GRADE` 退出检测的既有逻辑。
- 保留 `//lab6 function1-1` 与 `//lab6 function1-2` 标记，并将 `YOUR CODE` 替换为分工负责人学号 `2511440`。
- 不在中断处理函数中硬编码任何具体调度算法（如 RR 或 Stride）。

**输出要求**  
直接修改实际文件，确保 `proc.c` 与 `trap.c` 单独编译无错误、无新增警告。

[RELY]

- `struct proc_struct`（`kern/process/proc.h`）新增字段：`rq`、`run_link`、`time_slice`、`lab6_run_pool`、`lab6_stride`、`lab6_priority`。
- 链表与斜堆初始化接口：`list_init()`、`skew_heap_init()`（`libs/list.h`、`libs/skew_heap.h`）。
- 调度框架时钟节拍接口：`void sched_class_proc_tick(struct proc_struct *proc)`（`kern/schedule/sched.h`）。
- 时钟接口与全局状态：`clock_set_next_event()`、`ticks`、`TICK_NUM`、`print_ticks()`、`current`。

[GUARANTEE]

```c
static struct proc_struct *alloc_proc(void);   // kern/process/proc.c
void interrupt_handler(struct trapframe *tf);  // kern/trap/trap.c
```

保持函数签名不变，不修改调度器框架头文件和其他无关模块。

[SPECIFICATION]

## alloc_proc

**Pre-Condition**　内核堆分配器 `kmalloc` 可用，前序实验字段初始化保持不变。  
**Post-Condition**　分配成功后，在保留既有字段初始化基础上，完成以下 6 个 Lab 6 字段初始化：
- `proc->rq = NULL;`
- `list_init(&(proc->run_link));`
- `proc->time_slice = 0;`
- `skew_heap_init(&(proc->lab6_run_pool));`
- `proc->lab6_stride = 0;`
- `proc->lab6_priority = 0;`

**Requirements**　不得在 `alloc_proc()` 中提前把进程加入运行队列；分配失败返回 `NULL`。

## interrupt_handler (`IRQ_S_TIMER`)

**Pre-Condition**　收到 S 态时钟中断 `IRQ_S_TIMER`。  
**Post-Condition**　重新设置下一次时钟事件 `clock_set_next_event()`，递增 `ticks`；每满 `TICK_NUM` 次调用 `print_ticks()`；若 `current != NULL`，每次时钟中断均调用 `sched_class_proc_tick(current)`，由当前调度类更新剩余时间片和 `need_resched`。  
**Requirements**　移除 Lab 5 中按 `ticks % TICK_NUM == 0` 直接硬编码 `current->need_resched = 1` 的旧逻辑；保留其他中断类型分支及 `print_ticks()` 中的 `DEBUG_GRADE` 结束检测。
