#include <defs.h>
#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>
#include <stdlib.h>

static uint32_t
lottery_tickets(struct proc_struct *proc)
{
    return (proc->lab6_priority == 0) ? 1 : proc->lab6_priority;
}

static void
lottery_init(struct run_queue *rq)
{
    list_init(&(rq->run_list));
    rq->proc_num = 0;
    rq->max_time_slice = MAX_TIME_SLICE;
    rq->lab6_run_pool = NULL;
}

static void
lottery_enqueue(struct run_queue *rq, struct proc_struct *proc)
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
lottery_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq);
    assert(rq->proc_num > 0);
    assert(!list_empty(&(proc->run_link)));
    list_del_init(&(proc->run_link));
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *
lottery_pick_next(struct run_queue *rq)
{
    list_entry_t *list = &(rq->run_list), *le = list;
    if (list_empty(list))
    {
        return NULL;
    }

    uint64_t total = 0;
    while ((le = list_next(le)) != list)
    {
        total += lottery_tickets(le2proc(le, run_link));
    }

    uint64_t ticket = ((uint64_t)(uint32_t)rand() * total) /
                      ((uint64_t)RAND_MAX + 1);
    le = list;
    while ((le = list_next(le)) != list)
    {
        struct proc_struct *proc = le2proc(le, run_link);
        uint32_t tickets = lottery_tickets(proc);
        if (ticket < tickets)
        {
            return proc;
        }
        ticket -= tickets;
    }

    return le2proc(list_next(list), run_link);
}

static void
lottery_proc_tick(struct run_queue *rq, struct proc_struct *proc)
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

struct sched_class lottery_sched_class = {
    .name = "lottery_scheduler",
    .init = lottery_init,
    .enqueue = lottery_enqueue,
    .dequeue = lottery_dequeue,
    .pick_next = lottery_pick_next,
    .proc_tick = lottery_proc_tick,
};
