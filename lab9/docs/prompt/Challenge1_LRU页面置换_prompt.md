# Challenge1_LRU页面置换

[PROMPT]

张博翔 2511440 在 kern/mm/swap_lru.c 增加可选的精确 LRU。保持默认 FIFO、已有 Clock 和原有检查逻辑。 直接修改本实验代码，保留课程注入脚本和必做测试。列出实现文件、失败路径和实际运行结果。

[RELY]

swap_manager 的 init_mm、map_swappable、set_unswappable、swap_out_victim、check_swap；Page.pra_page_link、pra_vaddr、get_pte、PTE_V、PTE_ADDR、tlb_invalidate 以及 do_pgfault。

[GUARANTEE]

提供 swap_manager_lru 和 lru_resident_fault，使用 LAB9_LRU 控制启动选择。检查程序使用课程的四页框与五虚页环境，必须走真实 swap_out 和 swap_in。

[SPECIFICATION]

- 每个 mm 独立维护从最久未用到最近使用的顺序。首次换入放到尾部，命中也要更新，空队列不能返回有效 victim。
- 允许以额外异常为代价辨认驻留页的访问。暂时取消可访问性时保留物理页号和权限，每次改变有效位都刷新 TLB。
- 只有确认在驻留队列且物理页号相符的记录才能走命中路径，不把交换槽解释成物理页。
- 给出能区分 FIFO 和 LRU 的序列。逐次断言受害页、实际缺页数和换回的字节值，结束时恢复临时映射。
