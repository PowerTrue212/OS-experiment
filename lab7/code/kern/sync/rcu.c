// lab7 challenge2 2512075
#include <sync.h>
#include <rcu.h>

void rcu_init(struct rcu_slot *s, void *initial)
{
    s->value = initial;
    s->epoch = s->readers[0] = s->readers[1] = 0;
    sem_init(&s->writers, 1);
    sem_init(&s->drained, 0);
}

struct rcu_view rcu_read_lock(struct rcu_slot *s)
{
    bool intr;
    local_intr_save(intr);
    struct rcu_view v = {s, s->epoch, s->value};
    s->readers[v.epoch]++;
    local_intr_restore(intr);
    return v;
}

void rcu_read_unlock(struct rcu_view *v)
{
    bool intr;
    local_intr_save(intr);
    struct rcu_slot *s = v->slot;
    assert(s && s->readers[v->epoch]);
    if (--s->readers[v->epoch] == 0 && v->epoch != s->epoch)
        up(&s->drained);
    v->slot = NULL;
    v->value = NULL;
    local_intr_restore(intr);
}

// Publish a fully initialized replacement. Only the returned object may be freed.
void *rcu_replace(struct rcu_slot *s, void *replacement)
{
    down(&s->writers);
    bool intr;
    local_intr_save(intr);
    unsigned old = s->epoch;
    void *retired = s->value;
    assert(retired != replacement && s->readers[1 - old] == 0);
    s->value = replacement;
    s->epoch = 1 - old;
    bool pending = s->readers[old] != 0;
    local_intr_restore(intr);
    if (pending) down(&s->drained);
    up(&s->writers);
    return retired;
}
