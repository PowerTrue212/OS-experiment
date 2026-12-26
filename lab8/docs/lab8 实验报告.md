# Lab8　文件系统

## 实验基本信息

[实验任务](http://oslab.mobisys.top/lab2026/_book/lab8/lab8_2_1_exercises.html)　｜　[原始代码](http://oslab.mobisys.top/lab2026/lab8.zip)　｜　[报告要求](http://oslab.mobisys.top/lab2026/_book/lab8/lab8_4_lab_requirement.html)

| 小组成员 | 负责模块及报告内容 |
|---|---|
| 2511440 张博翔 | 进程文件表、页表切换与 fork |
| 2512075 詹力臻 | SFS 读写、边界测试和管道设计 |
| 2511794 宋昕睿 | ELF 装载、链接设计与整合验证 |

## 一、实验目的

让内核从磁盘文件启动用户程序，并验证同一个文件经进程、文件表、VFS 和 SFS 各层时，字节位置和地址空间始终一致。

## 二、实验环境

ReductWSL（Debian）、RISC-V GCC 10.2.0、QEMU 4.1.1，使用 virt 机器和默认 OpenSBI。实验代码在 [code](../code/) 中。小组共同使用 Codex，按模块写明依赖、接口与行为约束，再用编译结果、内核输出和课程测试核对实现。

## 三、实验整体逻辑线分析

执行 hello 涉及三类对象。sh 先 fork，子进程取得文件表和地址空间。exec 将路径解析为文件并读取 ELF，SFS 将文件偏移转换为块号。装载完成后，CPU 从新的入口开始执行，父进程通过 wait 回收子进程。

## 四、实验内容与实现

各模块的提示词按最终实现整理，链接中保留完整的四段式规格。

### 前序实验接入

保留 Lab8 的 switch_kernel_memorylayout、磁盘驱动和文件系统初始化。接回 Lab7 的定时器、条件变量及调度器，并把 SBI 串口读到的字符交给 dev_stdin_write。补回用户库 sys_exec，使 sh 能调用新接口。

[前序实验接入提示词](prompt/前序实验接入.md)

### 功能模块一　文件表与地址空间

负责人　2511440 张博翔　｜　[源码](../code/kern/process/proc.c)　｜　[完整提示词](prompt/功能模块一_文件表与地址空间_prompt.md)

Lab4 的子进程先有内核栈和上下文，Lab5 又多了用户地址空间。到本次实验，子进程还必须能解释父进程传下来的文件描述符。以 sh 打开的 0、1 号描述符为例，一个整数只表示当前文件表的槽位。如果换了 current 却还使用原来的页表，读写时即使找对了文件，也可能把数据送到错误的用户缓冲区。

copy_files 根据 CLONE_FS 决定共享还是复制。两种路径最终都让新进程拥有一个有效引用。copy_mm 失败时必须先 put_files 再释放内核栈。退出时同样归还引用，只有计数到 0 的表才会被销毁。调度切换只更新 current 和地址空间，访问文件时再从 current 取 filesp。

**接口与验收条件**

补全 `static struct proc_struct *alloc_proc(void)`、`void proc_run(struct proc_struct *proc)`、`int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)`。

- alloc_proc 将 filesp 置空，idle 进程另行创建首张文件表并持有引用。
- proc_run 对相同进程直接返回。切换时关中断，先改 current，再加载页表根并清 TLB，最后切换上下文并恢复中断。
- do_fork 建栈后先复制文件表，再复制地址空间。失败时逆序释放，不发布半成品。成功后再注册 PID 并唤醒。

### 功能模块二　SFS文件读写

负责人　2512075 詹力臻　｜　[源码](../code/kern/fs/sfs/sfs_inode.c)　｜　[完整提示词](prompt/功能模块二_SFS文件读写_prompt.md)

从 sysfile_read 进入 file_read，经 vop_read 分派到 sfs_read，再进入 sfs_io。读写两条路径的块号、块内偏移和剩余长度计算相同，区别在于传输方向和结束位置，因此共用一次循环。每轮用当前位置除以 4096 得到逻辑块号，取余得到块内偏移，实际长度取本块剩余容量和请求剩余量的较小值。

| 请求 | 块内范围（左闭右开） | 操作 |
|---|---|---|
| 从 0 写入 9000 字节 | 两个完整块及第三块 [0, 808) | 前两块用 wblock，尾部用 wbuf |
| 从 4093 覆盖 6 字节 | 第 0 块 [4093,4096)，第 1 块 [0,3) | 两次 wbuf，原文件长度不变 |
| 从 9000 再读 1 字节 | 到达文件末尾 | 实际读出 0 字节 |

例如第二次覆盖的后半段失败，调用者应得到错误码和已写入的 3 字节。只有成功完成一段操作才推进实际长度，能让上层准确更新位置。

**接口与验收条件**

实现 `static int sfs_io_nolock(struct sfs_fs *sfs, struct sfs_inode *sin, void *buf, off_t offset, size_t *alenp, bool write)`。

- 先保存请求长度并清零实际长度。拒绝负偏移和越界起点，读不超过 EOF，写不超过 SFS_MAX_FILE_SIZE。
- 对每个逻辑块单独查块号，分清非对齐首块、中间整块和尾块。
- 失败时返回底层错误，保留已传输的字节数。写入扩展文件时才更新长度和 dirty。

### 功能模块三　ELF加载与执行

负责人　2511794 宋昕睿　｜　[源码](../code/kern/process/proc.c)　｜　[完整提示词](prompt/功能模块三_ELF加载与执行_prompt.md)

内核先创建 idle 和 init，文件系统挂载后，init 选择 disk0:，再创建执行 sh 的内核线程。do_execve 先复制参数，避免换页表后访问旧用户指针。打开文件后，load_icode_read 通过定位和定长读取获取 ELF 头与程序头。遇到不可执行入口、段越界或文件内容短于段声明时，返回失败。

假设一个段从某页偏移 100 处开始，文件数据长 4200 字节，内存长度为 5000 字节。首张页只读 3996 字节，第二张页读剩余 204 字节，后续 800 字节属于 BSS。逐页清零再读交集能同时处理这种非对齐情况和纯 BSS 段。

新页表就绪后切换 satp、刷新 TLB，在有效的用户栈内写参数，再设置 trapframe。内核首次进入用户态走 forkrets，用户执行 exec 则走原来的异常返回路径。成功的 exec 需要保留 a0 中的参数个数，普通系统调用的返回值写回逻辑必须避开这条路径。

**接口与验收条件**

实现 `static int load_icode(int fd, int argc, char **kargv)`，配套 do_execve 和 kernel_execve。成功返回 0，失败返回错误并释放新地址空间。

- 验证文件头、程序头表范围、段长及可执行入口。只加载 PT_LOAD，按段标志设置权限，区分 p_filesz 和 p_memsz。
- 先清零页，再读取页与文件段交集，确保 BSS 为零。
- 建立用户栈和 16 字节对齐的 sp，布置字符串、指针表与 NULL 结尾。a0 保存 argc，a1 保存 argv，epc 指向入口。
- 切换成功才释放旧地址空间，错误时清理新映射、页表和参数副本。

### 扩展练习一　管道设计

参考 [Linux pipe(7)](https://man7.org/linux/man-pages/man7/pipe.7.html) 和 [Linux fs/pipe.c](https://github.com/torvalds/linux/blob/master/fs/pipe.c)，在 uCore 文件接口下设计单向字节流。以下为接口设计。

```c
struct pipe_state {
    semaphore_t lock;
    wait_queue_t can_read, can_write;
    size_t head, used;
    unsigned readers, writers;
    unsigned char buf[4096];
};
struct pipe_end {
    struct pipe_state *pipe;
    bool writable;
};
```

pipe(fd) 一次分配两个端点，任一分配失败就撤销前一步。read 在缓冲区为空且仍有写端时睡眠，最后一个写端关闭后读完余量再返回 EOF。write 在没有读端时返回管道断开错误。对不超过约定原子长度的小写入，先等到空间足够再一次复制，以免不同写者的内容交错。入队与释放锁之间要防止丢失唤醒，醒来后重新加锁检查条件。dup 和 fork 增加端点引用，最后一次 close 唤醒对端，两个端点均无人持有时释放缓冲区。

### 扩展练习二　软链接和硬链接设计

参考 [Linux symlink(7)](https://man7.org/linux/man-pages/man7/symlink.7.html) 和 [Linux 目录锁规则](https://docs.kernel.org/filesystems/directory-locking.html)。SFS 已有目录项和 inode 链接计数，硬链接可以直接复用。软链接要增加文件类型，内容保存目标路径。

```c
struct link_entry {
    uint32_t ino;
    char name[256];
};
struct symlink_body {
    uint16_t len;
    char target[1024];
};
```

link(old,new) 检查同一文件系统、目标名空闲及源对象类型，禁止给目录建立硬链接。建立新目录项并增加 nlinks，写盘失败要回滚。unlink 删目录项、减计数，计数为零且没有打开引用时才能回收。symlink 保存路径并允许目标暂不存在，readlink 读取内容而不跟随。路径解析遇到相对目标时以链接所在目录为基准，限制跟随深度来截断环。修改目录时先锁父目录，再锁目标 inode，同层多个对象按稳定编号排序，避免交叉加锁。两项扩展均为设计题，未加入内核执行路径。

## 五、AI 协作开发中遇到的问题与解决过程

接入时发现 Lab6 的 exec 参数是二进制地址和大小，而 Lab8 用户库传递程序名、argc 和 argv。沿旧接口转发会误读参数，因而同时核对了用户封装、系统调用分派和加载器。课程测试会注入控制台脚本，无法单独验证串口输入；普通启动时另行执行命令，确认输入能唤醒等待的 sh。

## 六、测试与验证

在 WSL 中从本实验目录执行以下命令。临时副本用于隔离编译产物和评分脚本的清理操作。

```bash
work=$(mktemp -d)
cp -r code/. "$work/"
cd "$work"
make grade GRADE_TMP="$work-grade"
```

课程评分 **100/100**。sh 启动 10 分、用户 Shell 10 分、SFS 读 25 分、装载 hello 15 分、fork 与文件表 20 分、yield 10 分、无内核故障 10 分。[首次通过时的串口记录](tests/serial.txt)保留了注入的命令和结果。课程的 SFS 检查读取 canary 的前 208 字节，逐字节核对。评分脚本在时限到达后结束驻留的 Shell，以各检查结果判分。
### 普通 QEMU 验证

从本实验目录重新建一个副本，加入[补充测试程序](tests/fdcheck.c)，不运行课程注入脚本。

```bash
work=$(mktemp -d)
cp -r code/. "$work/"
cp docs/tests/fdcheck.c "$work/user/"
cd "$work"
mkdir -p disk0 && touch disk0/rwcase
make -j6
make qemu
```

进入 sh 后依次执行 hello、exit、sfscheck、fdcheck。输出见 [QEMU 串口记录](tests/qemu.txt)，最后的 Terminated 是完成检查后退出模拟器。

hello 打印 hello pass，exit 完成 waitpid。补充的 [sfscheck](../code/user/sfscheck.c) 先写满 9000 字节，再从偏移 4093 改写 6 字节，读回逐字节核对，同时检查 fstat 和 EOF。fdcheck 让子进程通过父进程已打开的描述符读取 ELF 头，父进程检查子进程退出码。这两项补测均通过。

[评分原始输出](tests/build.txt)　｜　[源码校验清单](tests/SHA256SUMS)

## 七、重要知识点与 OS 原理对照

文件描述符是进程内索引，inode 标识文件对象。VFS 通过操作表屏蔽具体磁盘布局，而 SFS 必须处理块分配与局部更新。ELF 段和 VMA 的对应说明可执行文件格式如何决定进程地址空间。本实验由内存盘承载镜像，没有验证断电恢复、日志事务和物理磁盘写回顺序。
