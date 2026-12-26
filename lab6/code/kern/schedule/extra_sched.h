#ifndef __KERN_SCHEDULE_EXTRA_SCHED_H__
#define __KERN_SCHEDULE_EXTRA_SCHED_H__

#include <sched.h>

/* Values accepted by the compile-time SCHED_ALGO selector in sched.c. */
#define SCHED_ALGO_RR 1
#define SCHED_ALGO_STRIDE 2
#define SCHED_ALGO_FIFO 3
#define SCHED_ALGO_PRIO_PREEMPT 4
#define SCHED_ALGO_PRIO_NONPREEMPT 5
#define SCHED_ALGO_PRIO_AGING 6
#define SCHED_ALGO_LOTTERY 7
#define SCHED_ALGO_WRR 8

extern struct sched_class fifo_sched_class;
extern struct sched_class priority_preempt_sched_class;
extern struct sched_class priority_nonpreempt_sched_class;
extern struct sched_class priority_aging_sched_class;
extern struct sched_class lottery_sched_class;
extern struct sched_class wrr_sched_class;

#endif /* !__KERN_SCHEDULE_EXTRA_SCHED_H__ */
