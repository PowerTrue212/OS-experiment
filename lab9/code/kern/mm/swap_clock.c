#include <defs.h>
#include <riscv.h>
#include <stdio.h>
#include <string.h>
#include <swap.h>
#include <swap_clock.h>
#include <list.h>

//lab9 function1 2511440
static int _clock_init_mm(struct mm_struct *mm)
{
    list_init(&mm->clock_head);
    mm->sm_priv = &mm->clock_head;
    return 0;
}

static int _clock_map_swappable(struct mm_struct *mm, uintptr_t addr,
                                struct Page *page, int swap_in)
{
    list_entry_t *head = mm->sm_priv;
    if (!head || !page) return -1;
    page->visited = 1;
    page->pra_vaddr = addr;
    for (list_entry_t *p = list_next(head); p != head; p = list_next(p))
        if (p == &page->pra_page_link) return 0;
    list_add_before(head, &page->pra_page_link);
    return 0;
}

// 队首就是表针。访问过的页移到尾部，未访问的页直接摘除。
static int _clock_swap_out_victim(struct mm_struct *mm, struct Page **victim, int in_tick)
{
    list_entry_t *head = mm->sm_priv;
    if (!head || !victim || in_tick || list_empty(head)) return -1;
    for (;;) {
        list_entry_t *entry = list_next(head);
        struct Page *page = le2page(entry, pra_page_link);
        list_del_init(entry);
        pte_t *pte = mm->pgdir ? get_pte(mm->pgdir, page->pra_vaddr, 0) : NULL;
        if (pte && (*pte & PTE_V) && pte2page(*pte) == page && (*pte & PTE_A)) {
            page->visited = 1;
            *pte &= ~PTE_A;
            tlb_invalidate(mm->pgdir, page->pra_vaddr);
        }
        if (!page->visited) {
            *victim = page;
            return 0;
        }
        page->visited = 0;
        list_add_before(head, entry);
    }
}

static int
_clock_check_swap(void) {
#ifdef ucore_test
    int score = 0, totalscore = 5;
    cprintf("%d\n", &score);
    ++ score; cprintf("grading %d/%d points", score, totalscore);
    *(unsigned char *)0x3000 = 0x0c;
    assert(pgfault_num==4);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==4);
    *(unsigned char *)0x4000 = 0x0d;
    assert(pgfault_num==4);
    *(unsigned char *)0x2000 = 0x0b;
    ++ score; cprintf("grading %d/%d points", score, totalscore);
    assert(pgfault_num==4);
    *(unsigned char *)0x5000 = 0x0e;
    assert(pgfault_num==5);
    *(unsigned char *)0x2000 = 0x0b;
    assert(pgfault_num==5);
    ++ score; cprintf("grading %d/%d points", score, totalscore);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==5);
    *(unsigned char *)0x2000 = 0x0b;
    assert(pgfault_num==5);
    *(unsigned char *)0x3000 = 0x0c;
    assert(pgfault_num==5);
    ++ score; cprintf("grading %d/%d points", score, totalscore);
    *(unsigned char *)0x4000 = 0x0d;
    assert(pgfault_num==5);
    *(unsigned char *)0x5000 = 0x0e;
    assert(pgfault_num==5);
    assert(*(unsigned char *)0x1000 == 0x0a);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==6);
    ++ score; cprintf("grading %d/%d points", score, totalscore);
#else 
    *(unsigned char *)0x3000 = 0x0c;
    assert(pgfault_num==4);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==4);
    *(unsigned char *)0x4000 = 0x0d;
    assert(pgfault_num==4);
    *(unsigned char *)0x2000 = 0x0b;
    assert(pgfault_num==4);
    *(unsigned char *)0x5000 = 0x0e;
    assert(pgfault_num==5);
    *(unsigned char *)0x2000 = 0x0b;
    assert(pgfault_num==5);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==5);
    *(unsigned char *)0x2000 = 0x0b;
    assert(pgfault_num==5);
    *(unsigned char *)0x3000 = 0x0c;
    assert(pgfault_num==5);
    *(unsigned char *)0x4000 = 0x0d;
    assert(pgfault_num==5);
    *(unsigned char *)0x5000 = 0x0e;
    assert(pgfault_num==5);
    assert(*(unsigned char *)0x1000 == 0x0a);
    *(unsigned char *)0x1000 = 0x0a;
    assert(pgfault_num==6);
#endif
    return 0;
}


static int
_clock_init(void)
{
    return 0;
}

static int
_clock_set_unswappable(struct mm_struct *mm, uintptr_t addr)
{
    list_entry_t *head = mm->sm_priv;
    if (!head) return -1;
    for (list_entry_t *p = list_next(head); p != head; p = list_next(p)) {
        if (le2page(p, pra_page_link)->pra_vaddr == addr) {
            list_del_init(p);
            return 0;
        }
    }
    return -1;
}

static int
_clock_tick_event(struct mm_struct *mm)
{ return 0; }


struct swap_manager swap_manager_clock =
{
     .name            = "clock swap manager",
     .init            = &_clock_init,
     .init_mm         = &_clock_init_mm,
     .tick_event      = &_clock_tick_event,
     .map_swappable   = &_clock_map_swappable,
     .set_unswappable = &_clock_set_unswappable,
     .swap_out_victim = &_clock_swap_out_victim,
     .check_swap      = &_clock_check_swap,
};
