# 功能模块二：创建加载第一个用户进程

[PROMPT]

**任务**  
修改 `lab5/code/kern/process/proc.c`，完成模块二。从创建内核线程开始，启动第一个用户程序，并在它退出后完成回收。

**操作要求**  
必须修改项目中的实际文件。保留已有正确逻辑、实验标记和分工学号，可添加本文件内的 `static` 辅助函数。

**输出要求**  
以仓库实际接口为准。完成后验证默认 `exit` 用例能进入 U 态、输出 `exit pass.`，且 `initproc` 回收子进程后能继续运行。报告实际结果。

[RELY]

- 进程创建和调度沿用 `proc_struct`、`current`、`initproc`、`do_fork`、`schedule` 和 `wakeup_proc`。
- 程序装载使用 `KERNEL_EXECVE`、`elfhdr`、`proghdr`、`ELF_PT_LOAD`，复用已有的页表创建、映射及回收接口。
- 返回用户态沿用 `trapframe` 的 `epc`、`gpr.sp`、`status`，以及 `__trapret` 和 `sret`。

[GUARANTEE]

```c
static int init_main(void *arg);
static struct proc_struct *alloc_proc(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
int do_wait(int pid, int *code_store);
static int user_main(void *arg);
static int kernel_execve(const char *name, unsigned char *binary, size_t size);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
static int load_icode(unsigned char *binary, size_t size);
```

[SPECIFICATION]

## alloc_proc

**Pre-Condition**　内核分配器可用。  
**Post-Condition**　返回初始化好的 PCB，初始状态为 `PROC_UNINIT`，PID 待分配。分配失败返回 `NULL`。

## kernel_thread

**Pre-Condition**　`fn` 是新内核线程的入口，`arg` 是它的参数。  
**Post-Condition**　创建可调度的线程，使它首次运行时在内核态执行 `fn(arg)`。成功返回 PID，失败返回负错误码。

## init_main

**Pre-Condition**　`initproc` 已被调度运行。  
**Post-Condition**　创建以 `user_main` 为入口的子线程，等待并回收退出的子进程。收尾后保持 `initproc` 可继续承担等待职责。

## do_wait

**Pre-Condition**　`pid == 0` 表示等待任一子进程，`code_store` 可为空。  
**Post-Condition**　成功回收一个已退出的子进程，按需写回退出码并返回 `0`。  
**Case 1**　存在匹配的子进程且仍在运行时，父进程睡眠，被唤醒后重新检查。  
**Case 2**　没有匹配的子进程时，返回错误。

## user_main

**Pre-Condition**　子线程首次在内核态运行，用户 ELF 已随镜像进入内存。  
**Post-Condition**　默认选择 `exit`，测试构建沿用指定用例。将程序名、ELF 地址和长度交给 `kernel_execve`，明确处理启动失败。

## load_icode

**Pre-Condition**　已取得内核可读的 ELF 缓冲区及长度。  
**Post-Condition**　按 ELF 指定的虚拟地址和权限装载各段，清零段内剩余空间，建好用户栈并提供入口信息。失败时回收本次分配的资源。  
**Requirements**　读取前校验 ELF 头、程序头表和段数据的范围，检查地址与长度溢出，并保证 `p_filesz <= p_memsz`。

## do_execve

**Pre-Condition**　当前进程请求装载新程序，用户态传入的地址须校验。  
**Post-Condition**　成功后，同一个 PID 使用新程序的地址空间。由系统调用进入时，返回现场指向新入口。  
**Case 1**　首次启动时直接装载并安装新的用户地址空间。  
**Case 2**　已有用户程序时处理旧地址空间的替换和回收。若失败后返回旧程序，须保证旧程序仍可继续执行。

## kernel_execve

**Pre-Condition**　当前子线程在内核态，已取得内嵌 ELF。  
**Post-Condition**　装载成功后准备用户入口、用户栈顶和 U 态返回状态，进入 `__trapret`，通过 `sret` 开始执行用户程序。装载失败返回错误。
