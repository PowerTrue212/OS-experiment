# Challenge2_共享映射与写时复制

[PROMPT]

詹力臻 2512075 负责共享对象与缺页，宋昕睿 2511794 负责 COW、解除映射、退出回写和用户测试。补全 MAP_SHARED、MAP_PRIVATE 在系统调用到页表之间的处理。 直接修改本实验代码，保留课程注入脚本和必做测试。列出实现文件、失败路径和实际运行结果。

[RELY]

复用 sysfile_mmap、do_mmap、dup_mmap、do_pgfault、resolve_cow_fault、do_munmap、destroy_mm。使用 inode、iobuf、vop_read/write、Page.ref、PTE_COW 和 PTE_D，保留 Best-Fit 选址。

[GUARANTEE]

提供 mapping_attach、mapping_inherit、mapping_fault、mapping_flush 和 mapping_put。VM_SHARED、VM_PRIVATE、VM_COW 使用独立于权限的位。沿用现有用户库和 do_mmap 参数列表。

[SPECIFICATION]

- 检查共享与私有标志互斥。只读文件允许可写私有映射，拒绝可写共享映射。
- 以 inode 和绝对文件页号标识文件页。匿名共享对象仅通过同一映射的 fork 继承。按需分配，每个页表映射和缓存分别持有引用。
- 私有可写文件页首先只读映射并标记 COW，处理先读后写和首次访问即写两条路径。共享页不能被普通 fork 的写保护逻辑改成私有页。
- 共享脏页在 munmap 和进程退出时写回，文件尾部不越过原文件长度。显式回写失败保留 VMA。最后一个 VMA 释放缓存引用。
- 验证非零偏移、独立打开、关闭描述符、父子进程双向可见、私有隔离、匿名共享、重复映射和文件长度。
