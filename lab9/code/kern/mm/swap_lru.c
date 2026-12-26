// lab9 challenge1 2511440
#include <swap.h>
#include <stdio.h>
#include <assert.h>

static int lru_init(void) { return 0; }
static int lru_tick(struct mm_struct *mm) { return 0; }

static int lru_init_mm(struct mm_struct *mm)
{
    list_init(&mm->lru);
    mm->sm_priv = &mm->lru;
    mm->tracking = 0;
    return 0;
}

// In the lab's isolated replacement pool only the MRU page stays accessible.
// Retain the PFN and permission bits while temporarily hiding other residents.
static void visible(struct mm_struct *mm, struct Page *page, bool on)
{
    uintptr_t va = page->pra_vaddr;
    pte_t *pte = get_pte(mm->pgdir, va, 0);
    assert(pte && PTE_ADDR(*pte) == page2pa(page));
    if (on) *pte |= PTE_V;
    else *pte &= ~PTE_V;
    tlb_invalidate(mm->pgdir, va);
}

static struct Page *lookup(struct mm_struct *mm, uintptr_t addr)
{
    list_entry_t *h = &mm->lru;
    for (list_entry_t *e = list_next(h); e != h; e = list_next(e)) {
        struct Page *p = le2page(e, pra_page_link);
        if (p->pra_vaddr == addr) return p;
    }
    return NULL;
}

static int lru_map(struct mm_struct *mm, uintptr_t addr, struct Page *p, int in)
{
    list_entry_t *h = &mm->lru;
    struct Page *prev = lookup(mm, addr);
    if (prev) list_del_init(&prev->pra_page_link);
    if (mm->tracking && !list_empty(h))
        visible(mm, le2page(list_prev(h), pra_page_link), 0);
    p->pra_vaddr = addr;
    list_add_before(h, &p->pra_page_link);
    if (mm->tracking) visible(mm, p, 1);
    return 0;
}

bool lru_resident_fault(struct mm_struct *mm, uintptr_t addr)
{
    if (!mm || mm->sm_priv != &mm->lru || !mm->tracking) return 0;
    struct Page *p = lookup(mm, addr);
    if (!p) return 0;
    pte_t *pte = get_pte(mm->pgdir, addr, 0);
    if (!pte || (*pte & PTE_V) || PTE_ADDR(*pte) != page2pa(p)) return 0;
    lru_map(mm, addr, p, 0);
    return 1;
}

static int lru_remove(struct mm_struct *mm, uintptr_t addr)
{
    struct Page *p = lookup(mm, addr);
    if (!p) return -1;
    if (mm->tracking) visible(mm, p, 1);
    list_del_init(&p->pra_page_link);
    return 0;
}

static int lru_victim(struct mm_struct *mm, struct Page **out, int tick)
{
    if (tick || !out || list_empty(&mm->lru)) return -1;
    struct Page *p = le2page(list_next(&mm->lru), pra_page_link);
    lru_remove(mm, p->pra_vaddr);
    *out = p;
    cprintf("[lru] victim=%d\n", (int)(p->pra_vaddr / PGSIZE));
    return 0;
}

static int lru_check(void)
{
    extern struct mm_struct *check_mm_struct;
    struct mm_struct *mm = check_mm_struct;
    // The framework has finished checking all four initial translations.
    list_entry_t *h = &mm->lru;
    assert(!list_empty(h));
    for (list_entry_t *e = list_next(h); e != list_prev(h); e = list_next(e))
        visible(mm, le2page(e, pra_page_link), 0);
    mm->tracking = 1;
    volatile unsigned char *a = (void *)0x1000, *b = (void *)0x2000;
    volatile unsigned char *c = (void *)0x3000, *d = (void *)0x4000;
    volatile unsigned char *e = (void *)0x5000;
    assert(*a == 10 && *a == 10 && *c == 12 && *d == 13);
    assert(pgfault_num == 4);
    *e = 14;
    assert(pgfault_num == 5 && !lookup(mm, 0x2000) && lookup(mm, 0x1000));
    assert(*b == 11 && pgfault_num == 6 && !lookup(mm, 0x1000));
    assert(*e == 14 && *a == 10 && pgfault_num == 7 && !lookup(mm, 0x3000));
    while (!list_empty(h))
        lru_remove(mm, le2page(list_next(h), pra_page_link)->pra_vaddr);
    struct Page *none = NULL;
    assert(lru_victim(mm, &none, 0) != 0 && !none);
    mm->tracking = 0;
    cprintf("[lru] victims 2,1,3; page-ins preserved data; empty queue OK\n");
    return 0;
}

struct swap_manager swap_manager_lru = {
    .name = "LRU", .init = lru_init, .init_mm = lru_init_mm,
    .tick_event = lru_tick, .map_swappable = lru_map,
    .set_unswappable = lru_remove, .swap_out_victim = lru_victim,
    .check_swap = lru_check,
};
