// lab9 challenge2 2512075
#include <mapping.h>
#include <inode.h>
#include <file.h>
#include <iobuf.h>
#include <error.h>
#include <stat.h>
#include <pmm.h>
#include <kmalloc.h>
#include <string.h>

struct cached_page {
    size_t index;
    struct Page *page;
    struct cached_page *next;
};

// An anonymous object is shared only by descendants of the same mapping.
// Each VMA with a file already holds an inode reference through vm_file.
struct backing {
    struct inode *node;
    unsigned refs;
    struct cached_page *pages;
    struct backing *next;
};

static struct backing *objects;
static semaphore_t guard;

void mapping_init(void)
{
    sem_init(&guard, 1);
}

int mapping_attach(struct vma_struct *v)
{
    if (!v->vm_file && !(v->vm_flags & VM_SHARED)) return 0;
    struct inode *node = v->vm_file ? v->vm_file->node : NULL;
    down(&guard);
    struct backing *obj = objects;
    while (obj && (!node || obj->node != node)) obj = obj->next;
    if (!obj) {
        obj = kmalloc(sizeof(*obj));
        if (!obj) {
            up(&guard);
            return -E_NO_MEM;
        }
        *obj = (struct backing){.node = node, .next = objects};
        objects = obj;
    }
    obj->refs++;
    v->backing = obj;
    up(&guard);
    return 0;
}

void mapping_inherit(struct vma_struct *to, struct vma_struct *from)
{
    if (!from->backing) return;
    down(&guard);
    to->backing = from->backing;
    to->backing->refs++;
    up(&guard);
}

static size_t index_of(struct vma_struct *v, uintptr_t addr)
{
    return (size_t)v->vm_pgoff + (addr - v->vm_start) / PGSIZE;
}

int mapping_fault(struct vma_struct *v, uintptr_t addr, uint32_t perm)
{
    struct backing *obj = v->backing;
    size_t index = index_of(v, addr);
    int ret = -E_NO_MEM;
    down(&guard);
    struct cached_page *entry = obj->pages;
    while (entry && entry->index != index) entry = entry->next;
    if (!entry) {
        entry = kmalloc(sizeof(*entry));
        if (!entry) goto done;
        struct Page *p = alloc_page();
        if (!p) {
            kfree(entry);
            goto done;
        }
        void *buf = page2kva(p);
        memset(buf, 0, PGSIZE);
        if (obj->node) {
            struct iobuf io;
            iobuf_init(&io, buf, PGSIZE, index * PGSIZE);
            ret = vop_read(obj->node, &io);
            if ((ret && ret != -E_EOF) || !iobuf_used(&io)) {
                if (!ret) ret = -E_INVAL;
                free_page(p);
                kfree(entry);
                goto done;
            }
        }
        // One cache pin plus one reference per installed PTE.
        set_page_ref(p, 1);
        *entry = (struct cached_page){index, p, obj->pages};
        obj->pages = entry;
    }
    if (v->vm_flags & VM_COW) perm = (perm & ~PTE_W) | PTE_COW;
    ret = page_insert(v->vm_mm->pgdir, entry->page, addr, perm);
done:
    up(&guard);
    return ret;
}

// lab9 challenge2 2511794
// Flush before dropping translations. A failed explicit unmap can be retried.
int mapping_flush(struct vma_struct *v)
{
    if (!v->backing || !v->vm_file || !(v->vm_flags & VM_SHARED) ||
        !(v->vm_flags & VM_WRITE) || !v->vm_mm->pgdir) return 0;
    struct inode *node = v->backing->node;
    struct stat st;
    down(&guard);
    int ret = vop_fstat(node, &st);
    for (uintptr_t va = v->vm_start; !ret && va < v->vm_end; va += PGSIZE) {
        pte_t *pte = get_pte(v->vm_mm->pgdir, va, 0);
        if (!pte || (*pte & (PTE_V | PTE_D)) != (PTE_V | PTE_D)) continue;
        size_t pos = index_of(v, va) * PGSIZE;
        if (pos >= st.st_size) continue;
        size_t bytes = st.st_size - pos;
        if (bytes > PGSIZE) bytes = PGSIZE;
        struct iobuf io;
        iobuf_init(&io, page2kva(pte2page(*pte)), bytes, pos);
        ret = vop_write(node, &io);
        if (!ret && io.io_resid) ret = -E_INVAL;
    }
    up(&guard);
    return ret;
}

void mapping_put(struct vma_struct *v)
{
    struct backing *obj = v->backing;
    if (!obj) return;
    down(&guard);
    v->backing = NULL;
    assert(obj->refs);
    if (--obj->refs == 0) {
        struct backing **link = &objects;
        while (*link != obj) link = &(*link)->next;
        *link = obj->next;
        while (obj->pages) {
            struct cached_page *p = obj->pages;
            obj->pages = p->next;
            if (page_ref_dec(p->page) == 0) free_page(p->page);
            kfree(p);
        }
        kfree(obj);
    }
    up(&guard);
}
