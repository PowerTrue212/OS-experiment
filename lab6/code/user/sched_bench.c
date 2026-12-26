#include <ulib.h>
#include <stdio.h>

#define SHARE_CHILDREN 4
#define SHARE_WINDOW_MS 2000
#define PREEMPT_PARENT_MS 500
#define PREEMPT_CHILD_MS 200
#define WORK_CHILDREN 4
#define WORK_CALIBRATE_MS 100
#define WORK_TARGET_MS 300

static void
spin_delay(void)
{
    int i;
    volatile int j;
    for (i = 0; i != 200; ++i)
    {
        j = !j;
    }
}

static unsigned int
spin_until(unsigned int end_time)
{
    unsigned int acc = 0;
    if (gettime_msec() >= end_time)
    {
        return 0;
    }
    while (1)
    {
        spin_delay();
        ++acc;
        if ((acc & 1023) == 0 && gettime_msec() >= end_time)
        {
            break;
        }
    }
    return acc;
}

static unsigned int
calibrate_work(void)
{
    unsigned int start = gettime_msec();
    unsigned int count = 0;
    while (gettime_msec() - start < WORK_CALIBRATE_MS)
    {
        spin_delay();
        ++count;
    }
    if (count == 0)
    {
        count = 1;
    }
    return (unsigned int)(((uint64_t)count * WORK_TARGET_MS) /
                          WORK_CALIBRATE_MS);
}

/* Phase 1: all children share one fixed CPU window.  The parent sets each
 * child's weight/ticket/priority before blocking in waitpid(), so the
 * selected scheduler can compare the four runnable children. */
static void
run_share_case(void)
{
    int pids[SHARE_CHILDREN];
    int i;

    lab6_setpriority(10000);
    yield();
    unsigned int share_end = gettime_msec() + SHARE_WINDOW_MS;
    cprintf("bench share begin time=%d end=%d\n",
            (int)gettime_msec(), (int)share_end);

    for (i = 0; i < SHARE_CHILDREN; i++)
    {
        int pid = fork();
        if (pid == 0)
        {
            unsigned int acc = spin_until(share_end);
            cprintf("bench share child pid=%d weight=%d acc=%d time=%d\n",
                    getpid(), i + 1, (int)acc, (int)gettime_msec());
            exit((int)acc);
        }
        if (pid < 0)
        {
            panic("share fork failed");
        }
        pids[i] = pid;
        lab6_setpriority_pid(pid, (uint32_t)(i + 1));
    }

    for (i = 0; i < SHARE_CHILDREN; i++)
    {
        int status = -1;
        waitpid(pids[i], &status);
        cprintf("bench share wait pid=%d status=%d time=%d\n",
                pids[i], status, (int)gettime_msec());
    }
    cprintf("bench share done time=%d\n", (int)gettime_msec());
}

/* Phase 2: the parent sets a child to a higher priority than itself and then
 * spins.  A preemptive scheduler lets the child start before the parent's
 * spin ends; a non-preemptive scheduler does not let it start until yield. */
static void
run_preempt_case(void)
{
    lab6_setpriority(1);
    yield();
    int pid = fork();
    if (pid == 0)
    {
        unsigned int start = gettime_msec();
        unsigned int acc = spin_until(start + PREEMPT_CHILD_MS);
        cprintf("bench preempt child pid=%d weight=4 start=%d end=%d acc=%d\n",
                getpid(), (int)start, (int)gettime_msec(), (int)acc);
        exit(0);
    }
    if (pid < 0)
    {
        panic("preempt fork failed");
    }

    lab6_setpriority_pid(pid, 4);
    unsigned int p_start = gettime_msec();
    unsigned int p_end = p_start + PREEMPT_PARENT_MS;
    unsigned int pacc = spin_until(p_end);
    cprintf("bench preempt parent pid=%d weight=1 start=%d end=%d acc=%d\n",
            getpid(), (int)p_start, (int)gettime_msec(), (int)pacc);

    yield();
    int status = -1;
    waitpid(pid, &status);
    cprintf("bench preempt wait pid=%d status=%d time=%d\n",
            pid, status, (int)gettime_msec());
}

/* Phase 3: each child performs the same fixed amount of CPU work.  The
 * completion times show average turnaround/waiting differences between
 * non-preemptive and preemptive, priority-based and fair schedulers. */
static void
run_work_case(void)
{
    int pids[WORK_CHILDREN];
    int i;

    lab6_setpriority(10000);
    yield();
    unsigned int work = calibrate_work();
    cprintf("bench work begin loops=%d time=%d\n", (int)work, (int)gettime_msec());

    for (i = 0; i < WORK_CHILDREN; i++)
    {
        int pid = fork();
        if (pid == 0)
        {
            unsigned int start = gettime_msec();
            for (unsigned int j = 0; j < work; j++)
            {
                spin_delay();
            }
            cprintf("bench work child pid=%d weight=%d start=%d end=%d\n",
                    getpid(), i + 1, (int)start, (int)gettime_msec());
            exit(0);
        }
        if (pid < 0)
        {
            panic("work fork failed");
        }
        pids[i] = pid;
        lab6_setpriority_pid(pid, (uint32_t)(i + 1));
    }

    for (i = 0; i < WORK_CHILDREN; i++)
    {
        int status = -1;
        waitpid(pids[i], &status);
        cprintf("bench work wait pid=%d status=%d time=%d\n",
                pids[i], status, (int)gettime_msec());
    }
    cprintf("bench work done time=%d\n", (int)gettime_msec());
}

int
main(void)
{
    cprintf("bench start time=%d\n", (int)gettime_msec());
    run_share_case();
    run_preempt_case();
    run_work_case();
    cprintf("bench done time=%d\n", (int)gettime_msec());
    return 0;
}
