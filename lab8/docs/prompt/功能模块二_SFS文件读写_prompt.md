# Lab8 · SFS文件读写

[PROMPT]

在 Lab8 的 kern/fs/sfs/sfs_inode.c 中完成SFS文件读写。在已持有 inode 锁的前提下实现读写共用的块遍历。保留原有的测试入口和接口，在本模块的实验标记处填写 2512075。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

由 sfs_io 负责加锁并按实际传输长度推进 iobuf。使用 sfs_bmap_load_nolock 查块号，sfs_rbuf、sfs_wbuf 处理局部块，sfs_rblock、sfs_wblock 处理整块。

[GUARANTEE]

实现 `static int sfs_io_nolock(struct sfs_fs *sfs, struct sfs_inode *sin, void *buf, off_t offset, size_t *alenp, bool write)`。

[SPECIFICATION]

- 先保存请求长度并清零实际长度。拒绝负偏移和越界起点，读不超过 EOF，写不超过 SFS_MAX_FILE_SIZE。
- 对每个逻辑块单独查块号，分清非对齐首块、中间整块和尾块。
- 失败时返回底层错误，保留已传输的字节数。写入扩展文件时才更新长度和 dirty。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
