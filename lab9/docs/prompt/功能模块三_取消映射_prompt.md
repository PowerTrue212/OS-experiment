# Lab9 · 取消映射

[PROMPT]

在 Lab9 的 kern/mm/vmm.c 中完成取消映射。按本实验的完整 VMA 语义解除映射。保留原有的测试入口和接口，在本模块的实验标记处填写 2511794。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

使用 find_vma、unmap_range、mmap_cache、map_count、fd_array_release 和 kfree。保留邻接 VMA 及其页表。

[GUARANTEE]

实现 `int do_munmap(struct mm_struct *mm, uintptr_t addr, size_t len)`。处理成功返回 0，非法范围返回 -E_INVAL。

[SPECIFICATION]

- 检查溢出并按页对齐两端。只有与一个完整 VMA 两端都一致时才允许删除。
- 先解除页表映射，再清缓存、摘链并维护计数。文件映射归还引用，最后释放结构。
- 验证部分删除、找不到 VMA、零长度和越界请求不会破坏原有映射。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
