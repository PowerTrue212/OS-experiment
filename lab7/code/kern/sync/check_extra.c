// lab7 challenge tests 2511794
#include <proc.h>
#include <assert.h>
#include <stdio.h>
#include <checked_lock.h>
#include <rcu.h>
#include <kmalloc.h>

static struct checked_lock a, b;
static struct region account = {"account", NULL};
static semaphore_t ready, resume;
static struct rcu_slot slot;
static int reclaimed;

static int contender(void *unused)
{
#if LAB7_CASE == 1
    checked_acquire(&b);
    up(&ready);
    checked_acquire(&a);
#elif LAB7_CASE == 3
    region_enter(&account);
#else
    up(&ready);
    checked_acquire(&a);
    region_enter(&account);
    region_leave(&account);
    checked_release(&a);
#endif
    return 0;
}

static int delayed_reader(void *unused)
{
    struct rcu_view v = rcu_read_lock(&slot);
    up(&ready);
    down(&resume);
    assert(!reclaimed && *(const int *)v.value == 10);
    rcu_read_unlock(&v);
    return 0;
}

static int updater(void *unused)
{
    int *next = kmalloc(sizeof(int));
    assert(next);
    *next = 20;
    int *old = rcu_replace(&slot, next);
    assert(*old == 10);
    kfree(old);
    reclaimed++;
    return 0;
}

static void join(int pid)
{
    int status;
    assert(pid > 0 && do_wait(pid, &status) == 0 && status == 0);
}

void check_extra(void)
{
    checked_init(&a, "A");
    checked_init(&b, "B");
    sem_init(&ready, 0);
    sem_init(&resume, 0);
    checked_acquire(&a);
    region_enter(&account);
#if LAB7_CASE == 2
    checked_acquire(&a);
#endif
    int child = kernel_thread(contender, NULL, 0);
    assert(child > 0);
#if LAB7_CASE == 3
    join(child);
#else
    down(&ready);
#if LAB7_CASE == 1
    checked_acquire(&b);
#endif
    region_leave(&account);
    checked_release(&a);
    join(child);
    cprintf("[lock] contention and handoff OK\n");

    int *first = kmalloc(sizeof(int));
    assert(first);
    *first = 10;
    rcu_init(&slot, first);
    int r1 = kernel_thread(delayed_reader, NULL, 0);
    int r2 = kernel_thread(delayed_reader, NULL, 0);
    assert(r1 > 0 && r2 > 0);
    down(&ready);
    down(&ready);
    int writer = kernel_thread(updater, NULL, 0);
    assert(writer > 0);
    while (!slot.epoch) do_sleep(1);
    struct rcu_view newer = rcu_read_lock(&slot);
    assert(*(const int *)newer.value == 20 && !reclaimed);
    cprintf("[rcu] old readers=2, new value=20, reclaimed=0\n");
    up(&resume);
    while (slot.readers[0] == 2) do_sleep(1);
    assert(slot.readers[0] == 1 && !reclaimed);
    cprintf("[rcu] old readers=1, reclaimed=0\n");
    up(&resume);
    join(r1);
    join(r2);
    join(writer);
    assert(reclaimed == 1 && *(const int *)newer.value == 20);
    rcu_read_unlock(&newer);
    kfree(rcu_replace(&slot, NULL));
    cprintf("[rcu] old readers=0, reclaimed=1, epoch reuse OK\n");
#endif
}
