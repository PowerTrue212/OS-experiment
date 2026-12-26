# Lab8 · ELF加载与执行

[PROMPT]

在 Lab8 的 kern/process/proc.c 中完成ELF加载与执行。从 SFS 文件加载程序，接通内核首次启动 sh 和用户态 exec 两条路径。保留原有的测试入口和接口，在本模块的实验标记处填写 2511794。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

使用给定的 load_icode_read、copy_kargv、put_kargv 及 elfhdr、proghdr。按 mm_create、setup_pgdir、mm_map、pgdir_alloc_page、lsatp 的依赖顺序建图。

[GUARANTEE]

实现 `static int load_icode(int fd, int argc, char **kargv)`，配套 do_execve 和 kernel_execve。成功返回 0，失败返回错误并释放新地址空间。

[SPECIFICATION]

- 验证文件头、程序头表范围、段长及可执行入口。只加载 PT_LOAD，按段标志设置权限，区分 p_filesz 和 p_memsz。
- 先清零页，再读取页与文件段交集，确保 BSS 为零。
- 建立用户栈和 16 字节对齐的 sp，布置字符串、指针表与 NULL 结尾。a0 保存 argc，a1 保存 argv，epc 指向入口。
- 切换成功才释放旧地址空间，错误时清理新映射、页表和参数副本。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
