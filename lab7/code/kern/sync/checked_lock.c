// lab7 challenge1 2511440
#include <proc.h>
#include <sync.h>
#include <stdio.h>
#include <kmonitor.h>
#include <checked_lock.h>

// Each blocked thread can wait on only one mutex. Edges live until down returns.
static struct checked_lock *waiting[MAX_PID];

static void report(const char *reason, const char *name, struct proc_struct *owner)
{
    cprintf("[lock] %s: pid=%d object=%s owner=%d\n",
            reason, current->pid, name, owner->pid);
    struct proc_struct *p = current;
    do {
        struct checked_lock *lock = waiting[p->pid];
        if (!lock || !lock->owner) break;
        cprintf("  pid %d waits for %s held by %d\n",
                p->pid, lock->name, lock->owner->pid);
        p = lock->owner;
    } while (p != current);
    kmonitor(NULL);
    panic("unsafe critical section");
}

void checked_init(struct checked_lock *lock, const char *name)
{
    lock->name = name;
    lock->owner = NULL;
    sem_init(&lock->available, 1);
}

void checked_acquire(struct checked_lock *lock)
{
    bool intr;
    local_intr_save(intr);
    assert(!waiting[current->pid]);
    waiting[current->pid] = lock;
    struct proc_struct *p = lock->owner;
    if (p == current) report("recursive acquire", lock->name, p);
    while (p) {
        if (p == current) report("wait cycle", lock->name, lock->owner);
        struct checked_lock *edge = waiting[p->pid];
        p = edge ? edge->owner : NULL;
    }
    down(&lock->available);
    waiting[current->pid] = NULL;
    assert(!lock->owner);
    lock->owner = current;
    local_intr_restore(intr);
}

void checked_release(struct checked_lock *lock)
{
    bool intr;
    local_intr_save(intr);
    assert(current == lock->owner);
    lock->owner = NULL;
    up(&lock->available);
    local_intr_restore(intr);
}

// Independent of the mutex, so an accidentally unlocked entrance is observable.
void region_enter(struct region *r)
{
    bool intr;
    local_intr_save(intr);
    if (r->inside)
        report(r->inside == current ? "recursive entry" : "concurrent entry",
               r->name, r->inside);
    r->inside = current;
    local_intr_restore(intr);
}

void region_leave(struct region *r)
{
    bool intr;
    local_intr_save(intr);
    assert(current == r->inside);
    r->inside = NULL;
    local_intr_restore(intr);
}
