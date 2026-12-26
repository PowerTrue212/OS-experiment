#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

static uint32_t
prio_value(struct proc_struct *proc)
{
    return (proc->lab6_priority == 0) ? 1 : proc->lab6_priority;
}

static void
prio_init_common(struct run_queue *rq)
{
    list_init(&(rq->run_list));
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;
    rq->lab6_run_pool = NULL;
}

static void
prio_enqueue_common(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    assert(list_empty(&(proc->run_link)));
    list_add_before(&(rq->run_list), &(proc->run_link));
    if (proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice)
    {
        proc->time_slice = rq->max_time_slice;
    }
    proc->rq = rq;
    rq->proc_num++;
}

static void
prio_dequeue_common(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    assert(rq->proc_num > 0);
    assert(!list_empty(&(proc->run_link)));
    list_del_init(&(proc->run_link));
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *
prio_pick_next_common(struct run_queue *rq)
{
    list_entry_t *list = &(rq->run_list), *le = list;
    struct proc_struct *best = NULL;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *proc = le2proc(le, run_link);
        if (best == NULL || prio_value(proc) > prio_value(best))
        {
            best = proc;
        }
    }
    return best;
}

static void
prio_preempt_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    prio_enqueue_common(rq, proc);
    if (current != NULL && proc != current &&
        prio_value(proc) > prio_value(current))
    {
        current->need_resched = 1;
    }
}

static void
prio_preempt_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
    {
        proc->time_slice--;
    }
    if (proc->time_slice <= 0)
    {
        proc->need_resched = 1;
    }

    /* A higher-priority process may have become runnable while the current
     * process was executing.  In ucore user-mode execution is preempted at
     * the next trap return. */
    list_entry_t *list = &(rq->run_list), *le = list;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *p = le2proc(le, run_link);
        if (prio_value(p) > prio_value(proc))
        {
            proc->need_resched = 1;
            break;
        }
    }
}

static void
prio_nonpreempt_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    /* Non-preemptive priority: only select a new process when the current
     * process yields, blocks, or exits. */
    (void)rq;
    (void)proc;
}

struct sched_class priority_preempt_sched_class = {
    .name = "priority_preempt_scheduler",
    .init = prio_init_common,
    .enqueue = prio_preempt_enqueue,
    .dequeue = prio_dequeue_common,
    .pick_next = prio_pick_next_common,
    .proc_tick = prio_preempt_proc_tick,
};

struct sched_class priority_nonpreempt_sched_class = {
    .name = "priority_nonpreempt_scheduler",
    .init = prio_init_common,
    .enqueue = prio_enqueue_common,
    .dequeue = prio_dequeue_common,
    .pick_next = prio_pick_next_common,
    .proc_tick = prio_nonpreempt_proc_tick,
};
