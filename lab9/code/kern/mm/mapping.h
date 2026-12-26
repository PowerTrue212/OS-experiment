#ifndef UCORE_MAPPING_H
#define UCORE_MAPPING_H
#include <vmm.h>

void mapping_init(void);
int mapping_attach(struct vma_struct *v);
void mapping_inherit(struct vma_struct *to, struct vma_struct *from);
int mapping_fault(struct vma_struct *v, uintptr_t addr, uint32_t perm);
int mapping_flush(struct vma_struct *v);
void mapping_put(struct vma_struct *v);
#endif
