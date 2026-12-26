# Lab9 · Clock页面置换

[PROMPT]

在 Lab9 的 kern/mm/swap_clock.c 中完成Clock页面置换。沿用 swap_manager 接口，保留原 FIFO。保留原有的测试入口和接口，在本模块的实验标记处填写 2511440。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

使用 mm_struct、sm_priv、Page.pra_page_link、pra_vaddr、visited、list_del_init、list_add_before、get_pte 和 PTE_A。检查现有头文件是否定义了需要的字段。

[GUARANTEE]

实现 `static int _clock_init_mm(struct mm_struct *mm)`、`static int _clock_map_swappable(struct mm_struct *mm, uintptr_t addr, struct Page *page, int swap_in)` 和 `static int _clock_swap_out_victim(struct mm_struct *mm, struct Page **victim, int in_tick)`。

[SPECIFICATION]

- 每个地址空间维护独立队列。新页或换入页标为已访问，同一页不能重复挂链。
- 扫描时清访问标志，给近期访问过的页第二次机会；清硬件访问位后刷新 TLB。
- 成功只移出一页，空队列返回失败且不修改输出指针。支持按虚拟地址撤销候选项。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
