#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

static uint32_t
wrr_weight(struct proc_struct *proc)
{
    return (proc->lab6_priority == 0) ? 1 : proc->lab6_priority;
}

static void
wrr_init(struct run_queue *rq)
{
    list_init(&(rq->run_list));
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;
    rq->lab6_run_pool = NULL;
}

static void
wrr_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    assert(list_empty(&(proc->run_link)));
    list_add_before(&(rq->run_list), &(proc->run_link));

    uint64_t slice = (uint64_t)rq->max_time_slice * wrr_weight(proc);
    if (slice == 0)
    {
        slice = rq->max_time_slice;
    }
    if (slice > 0x7FFFFFFFULL)
    {
        slice = 0x7FFFFFFFULL;
    }
    proc->time_slice = (int)slice;
    proc->rq = rq;
    rq->proc_num++;
}

static void
wrr_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    assert(rq->proc_num > 0);
    assert(!list_empty(&(proc->run_link)));
    list_del_init(&(proc->run_link));
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *
wrr_pick_next(struct run_queue *rq)
{
    list_entry_t *le = list_next(&(rq->run_list));
    if (le != &(rq->run_list))
    {
        return le2proc(le, run_link);
    }
    return NULL;
}

static void
wrr_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
    {
        proc->time_slice--;
    }
    if (proc->time_slice <= 0)
    {
        proc->need_resched = 1;
    }
}

struct sched_class wrr_sched_class = {
    .name = "WRR_scheduler",
    .init = wrr_init,
    .enqueue = wrr_enqueue,
    .dequeue = wrr_dequeue,
    .pick_next = wrr_pick_next,
    .proc_tick = wrr_proc_tick,
};
