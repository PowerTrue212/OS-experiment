#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>
#include <clock.h>

/* Waiting time is measured in clock ticks.  Every AGING_INTERVAL ticks a
 * waiting process gains one effective priority level. */
#define AGING_INTERVAL 10

static uint32_t
aging_base_priority(struct proc_struct *proc)
{
    return (proc->lab6_priority == 0) ? 1 : proc->lab6_priority;
}

static uint32_t
aging_effective_priority(struct proc_struct *proc)
{
    uint32_t now = (uint32_t)ticks;
    uint32_t wait_ticks = now - proc->enq_tick;
    uint64_t effective = (uint64_t)aging_base_priority(proc) +
                         wait_ticks / AGING_INTERVAL;
    if (effective > 0xFFFFFFFFULL)
    {
        return 0xFFFFFFFFU;
    }
    return (uint32_t)effective;
}

static void
aging_init(struct run_queue *rq)
{
    list_init(&(rq->run_list));
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;
    rq->lab6_run_pool = NULL;
}

static void
aging_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    assert(list_empty(&(proc->run_link)));
    list_add_before(&(rq->run_list), &(proc->run_link));
    if (proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice)
    {
        proc->time_slice = rq->max_time_slice;
    }
    proc->enq_tick = (uint32_t)ticks;
    proc->rq = rq;
    rq->proc_num++;

    if (current != NULL && proc != current &&
        aging_base_priority(proc) > aging_base_priority(current))
    {
        current->need_resched = 1;
    }
}

static void
aging_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    assert(rq->proc_num > 0);
    assert(!list_empty(&(proc->run_link)));
    list_del_init(&(proc->run_link));
    proc->enq_tick = 0;
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *
aging_pick_next(struct run_queue *rq)
{
    list_entry_t *list = &(rq->run_list), *le = list;
    struct proc_struct *best = NULL;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *proc = le2proc(le, run_link);
        if (best == NULL ||
            aging_effective_priority(proc) > aging_effective_priority(best))
        {
            best = proc;
        }
    }
    return best;
}

static void
aging_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
    {
        proc->time_slice--;
    }
    if (proc->time_slice <= 0)
    {
        proc->need_resched = 1;
    }

    uint32_t current_priority = aging_base_priority(proc);
    list_entry_t *list = &(rq->run_list), *le = list;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *p = le2proc(le, run_link);
        if (aging_effective_priority(p) > current_priority)
        {
            proc->need_resched = 1;
            break;
        }
    }
}

struct sched_class priority_aging_sched_class = {
    .name = "priority_aging_scheduler",
    .init = aging_init,
    .enqueue = aging_enqueue,
    .dequeue = aging_dequeue,
    .pick_next = aging_pick_next,
    .proc_tick = aging_proc_tick,
};
