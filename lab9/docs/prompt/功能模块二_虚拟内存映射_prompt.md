# Lab9 · 虚拟内存映射

[PROMPT]

在 Lab9 的 kern/mm/vmm.c 中完成虚拟内存映射。按指导书的 Best-Fit 要求选择地址，保留用户态接口。保留原有的测试入口和接口，在本模块的实验标记处填写 2512075。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

使用按 vm_start 排序的 mmap_list、vma_create、insert_vma_struct、USERBASE、USERTOP、PGSIZE 和 fopen_count_inc。偏移以字节传入，VMA 内保存页号。

[GUARANTEE]

实现 `uintptr_t do_mmap(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags, struct file *file, off_t offset)`。

[SPECIFICATION]

- 拒绝零长度、非法权限位、越界地址和负数或非整页的文件偏移。先判长度再相加。
- 显式地址向下对齐起点，向上对齐原始终点。自动选址遍历首部、相邻区域之间及尾部空洞。同样大小优先低地址。
- 先查重叠再建 VMA，成功后持有文件引用并插入链表。此时不预分配全部物理页。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
