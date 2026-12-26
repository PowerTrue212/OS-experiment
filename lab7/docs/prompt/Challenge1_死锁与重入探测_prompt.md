# Challenge1_死锁与重入探测

[PROMPT]

在 kern/sync 下给单实例互斥锁增加等待环检测，给命名临界区增加独立占用检查。张博翔 2511440 负责检测，宋昕睿 2511794 负责测试。 直接修改本实验代码，保留课程注入脚本和必做测试。列出实现文件、失败路径和实际运行结果。

[RELY]

当前单核环境下可用 local_intr_save/restore 保护所有权和等待关系。沿用 semaphore_t 的 down/up 阻塞与唤醒，使用 current、MAX_PID、kernel_thread、do_wait 和 kmonitor。

[GUARANTEE]

实现 checked_init、checked_acquire、checked_release 以及 region_enter、region_leave。在 check_extra.c 里用 LAB7_CASE 分离正常和故障构建。

[SPECIFICATION]

- 单个线程最多等待一把锁，每把锁最多有一个持有者。登记请求后沿持有者和等待锁追踪，不允许把普通竞争报告为死锁。
- 区分同一线程二次申请、两个线程形成等待环、绕过锁进入已占用区域。输出 PID、对象名、持有者和可用的等待链，进入真正的内核监视器。
- 正常获得锁后撤销等待边，释放前验证所有者。禁止将计数信号量统一视作单所有者锁。
- 通过同步事件固定测试先后次序，分别启动三个异常构建，检查 K> 提示符。正常构建必须继续执行原有同步测试。
