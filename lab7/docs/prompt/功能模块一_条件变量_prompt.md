# Lab7 · 条件变量

[PROMPT]

在 Lab7 的 kern/sync/monitor.c 中完成条件变量。采用 Hoare 管程的直接交接语义。保留原有的测试入口和接口，在本模块的实验标记处填写 2511440。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

monitor_t 的 mutex 控制入口，next 保存通知者，next_count 记录等待交还的通知者数量。condvar_t 有自己的 sem、count 和 owner。使用 sem.c 的 down 与 up。

[GUARANTEE]

实现 `void cond_wait(condvar_t *cv)`、`void cond_signal(condvar_t *cv)`，提取 `void monitor_leave(monitor_t *mt)` 统一处理退出。

[SPECIFICATION]

- wait 先登记，再释放管程并阻塞，恢复时撤销登记。
- signal 遇到空队列直接返回。有等待者时先登记通知者，再唤醒一个线程并在 next 等待。
- 退出优先把执行权交给 next 的等待者，否则开放 mutex。不能忙等。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
