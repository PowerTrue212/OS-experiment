#ifndef UCORE_CHECKED_LOCK_H
#define UCORE_CHECKED_LOCK_H
#include <sem.h>

struct checked_lock {
    const char *name;
    semaphore_t available;
    struct proc_struct *owner;
};

struct region {
    const char *name;
    struct proc_struct *inside;
};

void checked_init(struct checked_lock *, const char *);
void checked_acquire(struct checked_lock *);
void checked_release(struct checked_lock *);
void region_enter(struct region *);
void region_leave(struct region *);
#endif
