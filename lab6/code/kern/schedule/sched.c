#include <list.h>
#include <sync.h>
#include <proc.h>
#include <sched.h>
#include <stdio.h>
#include <assert.h>
#include <default_sched.h>
#include <extra_sched.h>

#ifndef SCHED_ALGO
#define SCHED_ALGO SCHED_ALGO_STRIDE
#endif

// the list of timer
static list_entry_t timer_list;

static struct sched_class *sched_class;

static struct run_queue *rq;

static inline void
sched_class_enqueue(struct proc_struct *proc)
{
    if (proc != idleproc)
    {
        sched_class->enqueue(rq, proc);
    }
}

static inline void
sched_class_dequeue(struct proc_struct *proc)
{
    sched_class->dequeue(rq, proc);
}

static inline struct proc_struct *
sched_class_pick_next(void)
{
    return sched_class->pick_next(rq);
}

void sched_class_proc_tick(struct proc_struct *proc)
{
    if (proc != idleproc)
    {
        sched_class->proc_tick(rq, proc);
    }
    else
    {
        proc->need_resched = 1;
    }
}

static struct run_queue __rq;

static struct sched_class *
sched_class_for_algo(void)
{
#if SCHED_ALGO == SCHED_ALGO_RR
    return &default_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_STRIDE
    return &stride_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_FIFO
    return &fifo_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_PRIO_PREEMPT
    return &priority_preempt_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_PRIO_NONPREEMPT
    return &priority_nonpreempt_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_PRIO_AGING
    return &priority_aging_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_LOTTERY
    return &lottery_sched_class;
#elif SCHED_ALGO == SCHED_ALGO_WRR
    return &wrr_sched_class;
#else
    return &stride_sched_class;
#endif
}

void sched_init(void)
{
    list_init(&timer_list);

    sched_class = sched_class_for_algo();

    rq = &__rq;
    rq->max_time_slice = MAX_TIME_SLICE;
    sched_class->init(rq);

    cprintf("sched class: %s\n", sched_class->name);
}

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
        {
            proc->state = PROC_RUNNABLE;
            proc->wait_state = 0;
            if (proc != current)
            {
                sched_class_enqueue(proc);
            }
        }
        else
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}

//lab4: schedule
void schedule(void)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        struct proc_struct *next = NULL;
        current->need_resched = 0;
        if (current->state == PROC_RUNNABLE)
        {
            sched_class_enqueue(current);
        }
        if ((next = sched_class_pick_next()) != NULL)
        {
            sched_class_dequeue(next);
        }
        if (next == NULL)
        {
            next = idleproc;
        }
        next->runs++;
        if (next != current)
        {
            proc_run(next);
        }
    }
    local_intr_restore(intr_flag);
}
