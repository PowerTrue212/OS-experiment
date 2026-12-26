# Lab7 · 哲学家就餐

[PROMPT]

在 Lab7 的 kern/sync/check_sync.c 中完成哲学家就餐。复用课程的线程创建与回收代码。保留原有的测试入口和接口，在本模块的实验标记处填写 2512075。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

使用 state_condvar、mtp、LEFT、RIGHT、THINKING、HUNGRY、EATING 和模块一的条件变量。五人围成一圈，编号 0 的左邻是 4。

[GUARANTEE]

实现 `void phi_test_condvar(int i)`、`void phi_take_forks_condvar(int i)`、`void phi_put_forks_condvar(int i)`。

[SPECIFICATION]

- 仅当本人饥饿且左右均未进餐时授予进餐资格。
- 取叉失败在自己的条件变量上阻塞，醒来后复核状态。
- 放叉先更新本人状态，再依次检查左右邻居。所有状态修改均在管程内完成。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
