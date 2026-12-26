# Lab8 · 文件表与地址空间

[PROMPT]

在 Lab8 的 kern/process/proc.c 中完成文件表与地址空间。按 function1-1、1-2、1-3 分别更新进程初始化、切换和派生。保留原有的测试入口和接口，在本模块的实验标记处填写 2511440。直接修改工程文件，说明关键状态变化和失败路径，给出可复现的验证命令。

[RELY]

保留 copy_files、put_files 和 copy_mm。files_count_inc 管理共享文件表，dup_files 复制工作目录和打开的文件。切换使用 local_intr_save、lsatp、flush_tlb、switch_to 和 local_intr_restore。

[GUARANTEE]

补全 `static struct proc_struct *alloc_proc(void)`、`void proc_run(struct proc_struct *proc)`、`int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)`。

[SPECIFICATION]

- alloc_proc 将 filesp 置空，idle 进程另行创建首张文件表并持有引用。
- proc_run 对相同进程直接返回。切换时关中断，先改 current，再加载页表根并清 TLB，最后切换上下文并恢复中断。
- do_fork 建栈后先复制文件表，再复制地址空间。失败时逆序释放，不发布半成品。成功后再注册 PID 并唤醒。
- 在独立副本中运行 `make grade`，核对每个子项。不能修改评分程序、判断条件或期望输出。
