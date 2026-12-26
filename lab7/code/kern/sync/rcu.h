#ifndef UCORE_RCU_H
#define UCORE_RCU_H
#include <sem.h>

struct rcu_slot {
    void *value;
    unsigned epoch, readers[2];
    semaphore_t writers, drained;
};

struct rcu_view {
    struct rcu_slot *slot;
    unsigned epoch;
    const void *value;
};

void rcu_init(struct rcu_slot *, void *);
struct rcu_view rcu_read_lock(struct rcu_slot *);
void rcu_read_unlock(struct rcu_view *);
void *rcu_replace(struct rcu_slot *, void *);
#endif
