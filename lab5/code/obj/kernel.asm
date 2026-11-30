
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	0000b297          	auipc	t0,0xb
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc020b000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	0000b297          	auipc	t0,0xb
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc020b008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)
    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c020a2b7          	lui	t0,0xc020a
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c020a137          	lui	sp,0xc020a

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	04a28293          	addi	t0,t0,74 # ffffffffc020004a <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <kern_init>:
void grade_backtrace(void);

int kern_init(void)
{
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc020004a:	000a6517          	auipc	a0,0xa6
ffffffffc020004e:	27e50513          	addi	a0,a0,638 # ffffffffc02a62c8 <buf>
ffffffffc0200052:	000aa617          	auipc	a2,0xaa
ffffffffc0200056:	72260613          	addi	a2,a2,1826 # ffffffffc02aa774 <end>
{
ffffffffc020005a:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc020005c:	8e09                	sub	a2,a2,a0
ffffffffc020005e:	4581                	li	a1,0
{
ffffffffc0200060:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc0200062:	5d0050ef          	jal	ra,ffffffffc0205632 <memset>
    dtb_init();
ffffffffc0200066:	558000ef          	jal	ra,ffffffffc02005be <dtb_init>
    cons_init(); // init the console
ffffffffc020006a:	4e2000ef          	jal	ra,ffffffffc020054c <cons_init>

    const char *message = "(THU.CST) os is loading ...";
    cprintf("%s\n\n", message);
ffffffffc020006e:	00005597          	auipc	a1,0x5
ffffffffc0200072:	5f258593          	addi	a1,a1,1522 # ffffffffc0205660 <etext+0x4>
ffffffffc0200076:	00005517          	auipc	a0,0x5
ffffffffc020007a:	60a50513          	addi	a0,a0,1546 # ffffffffc0205680 <etext+0x24>
ffffffffc020007e:	116000ef          	jal	ra,ffffffffc0200194 <cprintf>

    print_kerninfo();
ffffffffc0200082:	15a000ef          	jal	ra,ffffffffc02001dc <print_kerninfo>

    // grade_backtrace();

    pmm_init(); // init physical memory management
ffffffffc0200086:	654020ef          	jal	ra,ffffffffc02026da <pmm_init>

    pic_init(); // init interrupt controller
ffffffffc020008a:	0f1000ef          	jal	ra,ffffffffc020097a <pic_init>
    idt_init(); // init interrupt descriptor table
ffffffffc020008e:	0ef000ef          	jal	ra,ffffffffc020097c <idt_init>

    vmm_init();  // init virtual memory management
ffffffffc0200092:	2e9030ef          	jal	ra,ffffffffc0203b7a <vmm_init>
    proc_init(); // init process table
ffffffffc0200096:	4f5040ef          	jal	ra,ffffffffc0204d8a <proc_init>

    clock_init();  // init clock interrupt
ffffffffc020009a:	460000ef          	jal	ra,ffffffffc02004fa <clock_init>
    intr_enable(); // enable irq interrupt
ffffffffc020009e:	0d1000ef          	jal	ra,ffffffffc020096e <intr_enable>

    cpu_idle(); // run idle process
ffffffffc02000a2:	637040ef          	jal	ra,ffffffffc0204ed8 <cpu_idle>

ffffffffc02000a6 <readline>:
 * The readline() function returns the text of the line read. If some errors
 * are happened, NULL is returned. The return value is a global variable,
 * thus it should be copied before it is used.
 * */
char *
readline(const char *prompt) {
ffffffffc02000a6:	715d                	addi	sp,sp,-80
ffffffffc02000a8:	e486                	sd	ra,72(sp)
ffffffffc02000aa:	e0a6                	sd	s1,64(sp)
ffffffffc02000ac:	fc4a                	sd	s2,56(sp)
ffffffffc02000ae:	f84e                	sd	s3,48(sp)
ffffffffc02000b0:	f452                	sd	s4,40(sp)
ffffffffc02000b2:	f056                	sd	s5,32(sp)
ffffffffc02000b4:	ec5a                	sd	s6,24(sp)
ffffffffc02000b6:	e85e                	sd	s7,16(sp)
    if (prompt != NULL) {
ffffffffc02000b8:	c901                	beqz	a0,ffffffffc02000c8 <readline+0x22>
ffffffffc02000ba:	85aa                	mv	a1,a0
        cprintf("%s", prompt);
ffffffffc02000bc:	00005517          	auipc	a0,0x5
ffffffffc02000c0:	5cc50513          	addi	a0,a0,1484 # ffffffffc0205688 <etext+0x2c>
ffffffffc02000c4:	0d0000ef          	jal	ra,ffffffffc0200194 <cprintf>
readline(const char *prompt) {
ffffffffc02000c8:	4481                	li	s1,0
    while (1) {
        c = getchar();
        if (c < 0) {
            return NULL;
        }
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ca:	497d                	li	s2,31
            cputchar(c);
            buf[i ++] = c;
        }
        else if (c == '\b' && i > 0) {
ffffffffc02000cc:	49a1                	li	s3,8
            cputchar(c);
            i --;
        }
        else if (c == '\n' || c == '\r') {
ffffffffc02000ce:	4aa9                	li	s5,10
ffffffffc02000d0:	4b35                	li	s6,13
            buf[i ++] = c;
ffffffffc02000d2:	000a6b97          	auipc	s7,0xa6
ffffffffc02000d6:	1f6b8b93          	addi	s7,s7,502 # ffffffffc02a62c8 <buf>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000da:	3fe00a13          	li	s4,1022
        c = getchar();
ffffffffc02000de:	0ee000ef          	jal	ra,ffffffffc02001cc <getchar>
        if (c < 0) {
ffffffffc02000e2:	00054a63          	bltz	a0,ffffffffc02000f6 <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000e6:	00a95a63          	bge	s2,a0,ffffffffc02000fa <readline+0x54>
ffffffffc02000ea:	029a5263          	bge	s4,s1,ffffffffc020010e <readline+0x68>
        c = getchar();
ffffffffc02000ee:	0de000ef          	jal	ra,ffffffffc02001cc <getchar>
        if (c < 0) {
ffffffffc02000f2:	fe055ae3          	bgez	a0,ffffffffc02000e6 <readline+0x40>
            return NULL;
ffffffffc02000f6:	4501                	li	a0,0
ffffffffc02000f8:	a091                	j	ffffffffc020013c <readline+0x96>
        else if (c == '\b' && i > 0) {
ffffffffc02000fa:	03351463          	bne	a0,s3,ffffffffc0200122 <readline+0x7c>
ffffffffc02000fe:	e8a9                	bnez	s1,ffffffffc0200150 <readline+0xaa>
        c = getchar();
ffffffffc0200100:	0cc000ef          	jal	ra,ffffffffc02001cc <getchar>
        if (c < 0) {
ffffffffc0200104:	fe0549e3          	bltz	a0,ffffffffc02000f6 <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc0200108:	fea959e3          	bge	s2,a0,ffffffffc02000fa <readline+0x54>
ffffffffc020010c:	4481                	li	s1,0
            cputchar(c);
ffffffffc020010e:	e42a                	sd	a0,8(sp)
ffffffffc0200110:	0ba000ef          	jal	ra,ffffffffc02001ca <cputchar>
            buf[i ++] = c;
ffffffffc0200114:	6522                	ld	a0,8(sp)
ffffffffc0200116:	009b87b3          	add	a5,s7,s1
ffffffffc020011a:	2485                	addiw	s1,s1,1
ffffffffc020011c:	00a78023          	sb	a0,0(a5)
ffffffffc0200120:	bf7d                	j	ffffffffc02000de <readline+0x38>
        else if (c == '\n' || c == '\r') {
ffffffffc0200122:	01550463          	beq	a0,s5,ffffffffc020012a <readline+0x84>
ffffffffc0200126:	fb651ce3          	bne	a0,s6,ffffffffc02000de <readline+0x38>
            cputchar(c);
ffffffffc020012a:	0a0000ef          	jal	ra,ffffffffc02001ca <cputchar>
            buf[i] = '\0';
ffffffffc020012e:	000a6517          	auipc	a0,0xa6
ffffffffc0200132:	19a50513          	addi	a0,a0,410 # ffffffffc02a62c8 <buf>
ffffffffc0200136:	94aa                	add	s1,s1,a0
ffffffffc0200138:	00048023          	sb	zero,0(s1)
            return buf;
        }
    }
}
ffffffffc020013c:	60a6                	ld	ra,72(sp)
ffffffffc020013e:	6486                	ld	s1,64(sp)
ffffffffc0200140:	7962                	ld	s2,56(sp)
ffffffffc0200142:	79c2                	ld	s3,48(sp)
ffffffffc0200144:	7a22                	ld	s4,40(sp)
ffffffffc0200146:	7a82                	ld	s5,32(sp)
ffffffffc0200148:	6b62                	ld	s6,24(sp)
ffffffffc020014a:	6bc2                	ld	s7,16(sp)
ffffffffc020014c:	6161                	addi	sp,sp,80
ffffffffc020014e:	8082                	ret
            cputchar(c);
ffffffffc0200150:	4521                	li	a0,8
ffffffffc0200152:	078000ef          	jal	ra,ffffffffc02001ca <cputchar>
            i --;
ffffffffc0200156:	34fd                	addiw	s1,s1,-1
ffffffffc0200158:	b759                	j	ffffffffc02000de <readline+0x38>

ffffffffc020015a <cputch>:
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt)
{
ffffffffc020015a:	1141                	addi	sp,sp,-16
ffffffffc020015c:	e022                	sd	s0,0(sp)
ffffffffc020015e:	e406                	sd	ra,8(sp)
ffffffffc0200160:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc0200162:	3ec000ef          	jal	ra,ffffffffc020054e <cons_putc>
    (*cnt)++;
ffffffffc0200166:	401c                	lw	a5,0(s0)
}
ffffffffc0200168:	60a2                	ld	ra,8(sp)
    (*cnt)++;
ffffffffc020016a:	2785                	addiw	a5,a5,1
ffffffffc020016c:	c01c                	sw	a5,0(s0)
}
ffffffffc020016e:	6402                	ld	s0,0(sp)
ffffffffc0200170:	0141                	addi	sp,sp,16
ffffffffc0200172:	8082                	ret

ffffffffc0200174 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int vcprintf(const char *fmt, va_list ap)
{
ffffffffc0200174:	1101                	addi	sp,sp,-32
ffffffffc0200176:	862a                	mv	a2,a0
ffffffffc0200178:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020017a:	00000517          	auipc	a0,0x0
ffffffffc020017e:	fe050513          	addi	a0,a0,-32 # ffffffffc020015a <cputch>
ffffffffc0200182:	006c                	addi	a1,sp,12
{
ffffffffc0200184:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc0200186:	c602                	sw	zero,12(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc0200188:	086050ef          	jal	ra,ffffffffc020520e <vprintfmt>
    return cnt;
}
ffffffffc020018c:	60e2                	ld	ra,24(sp)
ffffffffc020018e:	4532                	lw	a0,12(sp)
ffffffffc0200190:	6105                	addi	sp,sp,32
ffffffffc0200192:	8082                	ret

ffffffffc0200194 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int cprintf(const char *fmt, ...)
{
ffffffffc0200194:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc0200196:	02810313          	addi	t1,sp,40 # ffffffffc020a028 <boot_page_table_sv39+0x28>
{
ffffffffc020019a:	8e2a                	mv	t3,a0
ffffffffc020019c:	f42e                	sd	a1,40(sp)
ffffffffc020019e:	f832                	sd	a2,48(sp)
ffffffffc02001a0:	fc36                	sd	a3,56(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001a2:	00000517          	auipc	a0,0x0
ffffffffc02001a6:	fb850513          	addi	a0,a0,-72 # ffffffffc020015a <cputch>
ffffffffc02001aa:	004c                	addi	a1,sp,4
ffffffffc02001ac:	869a                	mv	a3,t1
ffffffffc02001ae:	8672                	mv	a2,t3
{
ffffffffc02001b0:	ec06                	sd	ra,24(sp)
ffffffffc02001b2:	e0ba                	sd	a4,64(sp)
ffffffffc02001b4:	e4be                	sd	a5,72(sp)
ffffffffc02001b6:	e8c2                	sd	a6,80(sp)
ffffffffc02001b8:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc02001ba:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc02001bc:	c202                	sw	zero,4(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001be:	050050ef          	jal	ra,ffffffffc020520e <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc02001c2:	60e2                	ld	ra,24(sp)
ffffffffc02001c4:	4512                	lw	a0,4(sp)
ffffffffc02001c6:	6125                	addi	sp,sp,96
ffffffffc02001c8:	8082                	ret

ffffffffc02001ca <cputchar>:

/* cputchar - writes a single character to stdout */
void cputchar(int c)
{
    cons_putc(c);
ffffffffc02001ca:	a651                	j	ffffffffc020054e <cons_putc>

ffffffffc02001cc <getchar>:
    return cnt;
}

/* getchar - reads a single non-zero character from stdin */
int getchar(void)
{
ffffffffc02001cc:	1141                	addi	sp,sp,-16
ffffffffc02001ce:	e406                	sd	ra,8(sp)
    int c;
    while ((c = cons_getc()) == 0)
ffffffffc02001d0:	3b2000ef          	jal	ra,ffffffffc0200582 <cons_getc>
ffffffffc02001d4:	dd75                	beqz	a0,ffffffffc02001d0 <getchar+0x4>
        /* do nothing */;
    return c;
}
ffffffffc02001d6:	60a2                	ld	ra,8(sp)
ffffffffc02001d8:	0141                	addi	sp,sp,16
ffffffffc02001da:	8082                	ret

ffffffffc02001dc <print_kerninfo>:
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void)
{
ffffffffc02001dc:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[], kern_init[];
    cprintf("Special kernel symbols:\n");
ffffffffc02001de:	00005517          	auipc	a0,0x5
ffffffffc02001e2:	4b250513          	addi	a0,a0,1202 # ffffffffc0205690 <etext+0x34>
{
ffffffffc02001e6:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc02001e8:	fadff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  entry  0x%08x (virtual)\n", kern_init);
ffffffffc02001ec:	00000597          	auipc	a1,0x0
ffffffffc02001f0:	e5e58593          	addi	a1,a1,-418 # ffffffffc020004a <kern_init>
ffffffffc02001f4:	00005517          	auipc	a0,0x5
ffffffffc02001f8:	4bc50513          	addi	a0,a0,1212 # ffffffffc02056b0 <etext+0x54>
ffffffffc02001fc:	f99ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  etext  0x%08x (virtual)\n", etext);
ffffffffc0200200:	00005597          	auipc	a1,0x5
ffffffffc0200204:	45c58593          	addi	a1,a1,1116 # ffffffffc020565c <etext>
ffffffffc0200208:	00005517          	auipc	a0,0x5
ffffffffc020020c:	4c850513          	addi	a0,a0,1224 # ffffffffc02056d0 <etext+0x74>
ffffffffc0200210:	f85ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  edata  0x%08x (virtual)\n", edata);
ffffffffc0200214:	000a6597          	auipc	a1,0xa6
ffffffffc0200218:	0b458593          	addi	a1,a1,180 # ffffffffc02a62c8 <buf>
ffffffffc020021c:	00005517          	auipc	a0,0x5
ffffffffc0200220:	4d450513          	addi	a0,a0,1236 # ffffffffc02056f0 <etext+0x94>
ffffffffc0200224:	f71ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  end    0x%08x (virtual)\n", end);
ffffffffc0200228:	000aa597          	auipc	a1,0xaa
ffffffffc020022c:	54c58593          	addi	a1,a1,1356 # ffffffffc02aa774 <end>
ffffffffc0200230:	00005517          	auipc	a0,0x5
ffffffffc0200234:	4e050513          	addi	a0,a0,1248 # ffffffffc0205710 <etext+0xb4>
ffffffffc0200238:	f5dff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - kern_init + 1023) / 1024);
ffffffffc020023c:	000ab597          	auipc	a1,0xab
ffffffffc0200240:	93758593          	addi	a1,a1,-1737 # ffffffffc02aab73 <end+0x3ff>
ffffffffc0200244:	00000797          	auipc	a5,0x0
ffffffffc0200248:	e0678793          	addi	a5,a5,-506 # ffffffffc020004a <kern_init>
ffffffffc020024c:	40f587b3          	sub	a5,a1,a5
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200250:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc0200254:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200256:	3ff5f593          	andi	a1,a1,1023
ffffffffc020025a:	95be                	add	a1,a1,a5
ffffffffc020025c:	85a9                	srai	a1,a1,0xa
ffffffffc020025e:	00005517          	auipc	a0,0x5
ffffffffc0200262:	4d250513          	addi	a0,a0,1234 # ffffffffc0205730 <etext+0xd4>
}
ffffffffc0200266:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200268:	b735                	j	ffffffffc0200194 <cprintf>

ffffffffc020026a <print_stackframe>:
 * jumping
 * to the kernel entry, the value of ebp has been set to zero, that's the
 * boundary.
 * */
void print_stackframe(void)
{
ffffffffc020026a:	1141                	addi	sp,sp,-16
    panic("Not Implemented!");
ffffffffc020026c:	00005617          	auipc	a2,0x5
ffffffffc0200270:	4f460613          	addi	a2,a2,1268 # ffffffffc0205760 <etext+0x104>
ffffffffc0200274:	04f00593          	li	a1,79
ffffffffc0200278:	00005517          	auipc	a0,0x5
ffffffffc020027c:	50050513          	addi	a0,a0,1280 # ffffffffc0205778 <etext+0x11c>
{
ffffffffc0200280:	e406                	sd	ra,8(sp)
    panic("Not Implemented!");
ffffffffc0200282:	1cc000ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0200286 <mon_help>:
    }
}

/* mon_help - print the information about mon_* functions */
int mon_help(int argc, char **argv, struct trapframe *tf)
{
ffffffffc0200286:	1141                	addi	sp,sp,-16
    int i;
    for (i = 0; i < NCOMMANDS; i++)
    {
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc0200288:	00005617          	auipc	a2,0x5
ffffffffc020028c:	50860613          	addi	a2,a2,1288 # ffffffffc0205790 <etext+0x134>
ffffffffc0200290:	00005597          	auipc	a1,0x5
ffffffffc0200294:	52058593          	addi	a1,a1,1312 # ffffffffc02057b0 <etext+0x154>
ffffffffc0200298:	00005517          	auipc	a0,0x5
ffffffffc020029c:	52050513          	addi	a0,a0,1312 # ffffffffc02057b8 <etext+0x15c>
{
ffffffffc02002a0:	e406                	sd	ra,8(sp)
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc02002a2:	ef3ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc02002a6:	00005617          	auipc	a2,0x5
ffffffffc02002aa:	52260613          	addi	a2,a2,1314 # ffffffffc02057c8 <etext+0x16c>
ffffffffc02002ae:	00005597          	auipc	a1,0x5
ffffffffc02002b2:	54258593          	addi	a1,a1,1346 # ffffffffc02057f0 <etext+0x194>
ffffffffc02002b6:	00005517          	auipc	a0,0x5
ffffffffc02002ba:	50250513          	addi	a0,a0,1282 # ffffffffc02057b8 <etext+0x15c>
ffffffffc02002be:	ed7ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc02002c2:	00005617          	auipc	a2,0x5
ffffffffc02002c6:	53e60613          	addi	a2,a2,1342 # ffffffffc0205800 <etext+0x1a4>
ffffffffc02002ca:	00005597          	auipc	a1,0x5
ffffffffc02002ce:	55658593          	addi	a1,a1,1366 # ffffffffc0205820 <etext+0x1c4>
ffffffffc02002d2:	00005517          	auipc	a0,0x5
ffffffffc02002d6:	4e650513          	addi	a0,a0,1254 # ffffffffc02057b8 <etext+0x15c>
ffffffffc02002da:	ebbff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    }
    return 0;
}
ffffffffc02002de:	60a2                	ld	ra,8(sp)
ffffffffc02002e0:	4501                	li	a0,0
ffffffffc02002e2:	0141                	addi	sp,sp,16
ffffffffc02002e4:	8082                	ret

ffffffffc02002e6 <mon_kerninfo>:
/* *
 * mon_kerninfo - call print_kerninfo in kern/debug/kdebug.c to
 * print the memory occupancy in kernel.
 * */
int mon_kerninfo(int argc, char **argv, struct trapframe *tf)
{
ffffffffc02002e6:	1141                	addi	sp,sp,-16
ffffffffc02002e8:	e406                	sd	ra,8(sp)
    print_kerninfo();
ffffffffc02002ea:	ef3ff0ef          	jal	ra,ffffffffc02001dc <print_kerninfo>
    return 0;
}
ffffffffc02002ee:	60a2                	ld	ra,8(sp)
ffffffffc02002f0:	4501                	li	a0,0
ffffffffc02002f2:	0141                	addi	sp,sp,16
ffffffffc02002f4:	8082                	ret

ffffffffc02002f6 <mon_backtrace>:
/* *
 * mon_backtrace - call print_stackframe in kern/debug/kdebug.c to
 * print a backtrace of the stack.
 * */
int mon_backtrace(int argc, char **argv, struct trapframe *tf)
{
ffffffffc02002f6:	1141                	addi	sp,sp,-16
ffffffffc02002f8:	e406                	sd	ra,8(sp)
    print_stackframe();
ffffffffc02002fa:	f71ff0ef          	jal	ra,ffffffffc020026a <print_stackframe>
    return 0;
}
ffffffffc02002fe:	60a2                	ld	ra,8(sp)
ffffffffc0200300:	4501                	li	a0,0
ffffffffc0200302:	0141                	addi	sp,sp,16
ffffffffc0200304:	8082                	ret

ffffffffc0200306 <kmonitor>:
{
ffffffffc0200306:	7115                	addi	sp,sp,-224
ffffffffc0200308:	ed5e                	sd	s7,152(sp)
ffffffffc020030a:	8baa                	mv	s7,a0
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc020030c:	00005517          	auipc	a0,0x5
ffffffffc0200310:	52450513          	addi	a0,a0,1316 # ffffffffc0205830 <etext+0x1d4>
{
ffffffffc0200314:	ed86                	sd	ra,216(sp)
ffffffffc0200316:	e9a2                	sd	s0,208(sp)
ffffffffc0200318:	e5a6                	sd	s1,200(sp)
ffffffffc020031a:	e1ca                	sd	s2,192(sp)
ffffffffc020031c:	fd4e                	sd	s3,184(sp)
ffffffffc020031e:	f952                	sd	s4,176(sp)
ffffffffc0200320:	f556                	sd	s5,168(sp)
ffffffffc0200322:	f15a                	sd	s6,160(sp)
ffffffffc0200324:	e962                	sd	s8,144(sp)
ffffffffc0200326:	e566                	sd	s9,136(sp)
ffffffffc0200328:	e16a                	sd	s10,128(sp)
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc020032a:	e6bff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("Type 'help' for a list of commands.\n");
ffffffffc020032e:	00005517          	auipc	a0,0x5
ffffffffc0200332:	52a50513          	addi	a0,a0,1322 # ffffffffc0205858 <etext+0x1fc>
ffffffffc0200336:	e5fff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    if (tf != NULL)
ffffffffc020033a:	000b8563          	beqz	s7,ffffffffc0200344 <kmonitor+0x3e>
        print_trapframe(tf);
ffffffffc020033e:	855e                	mv	a0,s7
ffffffffc0200340:	02f000ef          	jal	ra,ffffffffc0200b6e <print_trapframe>
ffffffffc0200344:	00005c17          	auipc	s8,0x5
ffffffffc0200348:	584c0c13          	addi	s8,s8,1412 # ffffffffc02058c8 <commands>
        if ((buf = readline("K> ")) != NULL)
ffffffffc020034c:	00005917          	auipc	s2,0x5
ffffffffc0200350:	53490913          	addi	s2,s2,1332 # ffffffffc0205880 <etext+0x224>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc0200354:	00005497          	auipc	s1,0x5
ffffffffc0200358:	53448493          	addi	s1,s1,1332 # ffffffffc0205888 <etext+0x22c>
        if (argc == MAXARGS - 1)
ffffffffc020035c:	49bd                	li	s3,15
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc020035e:	00005b17          	auipc	s6,0x5
ffffffffc0200362:	532b0b13          	addi	s6,s6,1330 # ffffffffc0205890 <etext+0x234>
        argv[argc++] = buf;
ffffffffc0200366:	00005a17          	auipc	s4,0x5
ffffffffc020036a:	44aa0a13          	addi	s4,s4,1098 # ffffffffc02057b0 <etext+0x154>
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc020036e:	4a8d                	li	s5,3
        if ((buf = readline("K> ")) != NULL)
ffffffffc0200370:	854a                	mv	a0,s2
ffffffffc0200372:	d35ff0ef          	jal	ra,ffffffffc02000a6 <readline>
ffffffffc0200376:	842a                	mv	s0,a0
ffffffffc0200378:	dd65                	beqz	a0,ffffffffc0200370 <kmonitor+0x6a>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc020037a:	00054583          	lbu	a1,0(a0)
    int argc = 0;
ffffffffc020037e:	4c81                	li	s9,0
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc0200380:	e1bd                	bnez	a1,ffffffffc02003e6 <kmonitor+0xe0>
    if (argc == 0)
ffffffffc0200382:	fe0c87e3          	beqz	s9,ffffffffc0200370 <kmonitor+0x6a>
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc0200386:	6582                	ld	a1,0(sp)
ffffffffc0200388:	00005d17          	auipc	s10,0x5
ffffffffc020038c:	540d0d13          	addi	s10,s10,1344 # ffffffffc02058c8 <commands>
        argv[argc++] = buf;
ffffffffc0200390:	8552                	mv	a0,s4
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc0200392:	4401                	li	s0,0
ffffffffc0200394:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc0200396:	242050ef          	jal	ra,ffffffffc02055d8 <strcmp>
ffffffffc020039a:	c919                	beqz	a0,ffffffffc02003b0 <kmonitor+0xaa>
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc020039c:	2405                	addiw	s0,s0,1
ffffffffc020039e:	0b540063          	beq	s0,s5,ffffffffc020043e <kmonitor+0x138>
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc02003a2:	000d3503          	ld	a0,0(s10)
ffffffffc02003a6:	6582                	ld	a1,0(sp)
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc02003a8:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc02003aa:	22e050ef          	jal	ra,ffffffffc02055d8 <strcmp>
ffffffffc02003ae:	f57d                	bnez	a0,ffffffffc020039c <kmonitor+0x96>
            return commands[i].func(argc - 1, argv + 1, tf);
ffffffffc02003b0:	00141793          	slli	a5,s0,0x1
ffffffffc02003b4:	97a2                	add	a5,a5,s0
ffffffffc02003b6:	078e                	slli	a5,a5,0x3
ffffffffc02003b8:	97e2                	add	a5,a5,s8
ffffffffc02003ba:	6b9c                	ld	a5,16(a5)
ffffffffc02003bc:	865e                	mv	a2,s7
ffffffffc02003be:	002c                	addi	a1,sp,8
ffffffffc02003c0:	fffc851b          	addiw	a0,s9,-1
ffffffffc02003c4:	9782                	jalr	a5
            if (runcmd(buf, tf) < 0)
ffffffffc02003c6:	fa0555e3          	bgez	a0,ffffffffc0200370 <kmonitor+0x6a>
}
ffffffffc02003ca:	60ee                	ld	ra,216(sp)
ffffffffc02003cc:	644e                	ld	s0,208(sp)
ffffffffc02003ce:	64ae                	ld	s1,200(sp)
ffffffffc02003d0:	690e                	ld	s2,192(sp)
ffffffffc02003d2:	79ea                	ld	s3,184(sp)
ffffffffc02003d4:	7a4a                	ld	s4,176(sp)
ffffffffc02003d6:	7aaa                	ld	s5,168(sp)
ffffffffc02003d8:	7b0a                	ld	s6,160(sp)
ffffffffc02003da:	6bea                	ld	s7,152(sp)
ffffffffc02003dc:	6c4a                	ld	s8,144(sp)
ffffffffc02003de:	6caa                	ld	s9,136(sp)
ffffffffc02003e0:	6d0a                	ld	s10,128(sp)
ffffffffc02003e2:	612d                	addi	sp,sp,224
ffffffffc02003e4:	8082                	ret
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc02003e6:	8526                	mv	a0,s1
ffffffffc02003e8:	234050ef          	jal	ra,ffffffffc020561c <strchr>
ffffffffc02003ec:	c901                	beqz	a0,ffffffffc02003fc <kmonitor+0xf6>
ffffffffc02003ee:	00144583          	lbu	a1,1(s0)
            *buf++ = '\0';
ffffffffc02003f2:	00040023          	sb	zero,0(s0)
ffffffffc02003f6:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc02003f8:	d5c9                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc02003fa:	b7f5                	j	ffffffffc02003e6 <kmonitor+0xe0>
        if (*buf == '\0')
ffffffffc02003fc:	00044783          	lbu	a5,0(s0)
ffffffffc0200400:	d3c9                	beqz	a5,ffffffffc0200382 <kmonitor+0x7c>
        if (argc == MAXARGS - 1)
ffffffffc0200402:	033c8963          	beq	s9,s3,ffffffffc0200434 <kmonitor+0x12e>
        argv[argc++] = buf;
ffffffffc0200406:	003c9793          	slli	a5,s9,0x3
ffffffffc020040a:	0118                	addi	a4,sp,128
ffffffffc020040c:	97ba                	add	a5,a5,a4
ffffffffc020040e:	f887b023          	sd	s0,-128(a5)
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc0200412:	00044583          	lbu	a1,0(s0)
        argv[argc++] = buf;
ffffffffc0200416:	2c85                	addiw	s9,s9,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc0200418:	e591                	bnez	a1,ffffffffc0200424 <kmonitor+0x11e>
ffffffffc020041a:	b7b5                	j	ffffffffc0200386 <kmonitor+0x80>
ffffffffc020041c:	00144583          	lbu	a1,1(s0)
            buf++;
ffffffffc0200420:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc0200422:	d1a5                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc0200424:	8526                	mv	a0,s1
ffffffffc0200426:	1f6050ef          	jal	ra,ffffffffc020561c <strchr>
ffffffffc020042a:	d96d                	beqz	a0,ffffffffc020041c <kmonitor+0x116>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc020042c:	00044583          	lbu	a1,0(s0)
ffffffffc0200430:	d9a9                	beqz	a1,ffffffffc0200382 <kmonitor+0x7c>
ffffffffc0200432:	bf55                	j	ffffffffc02003e6 <kmonitor+0xe0>
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc0200434:	45c1                	li	a1,16
ffffffffc0200436:	855a                	mv	a0,s6
ffffffffc0200438:	d5dff0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc020043c:	b7e9                	j	ffffffffc0200406 <kmonitor+0x100>
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc020043e:	6582                	ld	a1,0(sp)
ffffffffc0200440:	00005517          	auipc	a0,0x5
ffffffffc0200444:	47050513          	addi	a0,a0,1136 # ffffffffc02058b0 <etext+0x254>
ffffffffc0200448:	d4dff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    return 0;
ffffffffc020044c:	b715                	j	ffffffffc0200370 <kmonitor+0x6a>

ffffffffc020044e <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void __panic(const char *file, int line, const char *fmt, ...)
{
    if (is_panic)
ffffffffc020044e:	000aa317          	auipc	t1,0xaa
ffffffffc0200452:	2a230313          	addi	t1,t1,674 # ffffffffc02aa6f0 <is_panic>
ffffffffc0200456:	00033e03          	ld	t3,0(t1)
{
ffffffffc020045a:	715d                	addi	sp,sp,-80
ffffffffc020045c:	ec06                	sd	ra,24(sp)
ffffffffc020045e:	e822                	sd	s0,16(sp)
ffffffffc0200460:	f436                	sd	a3,40(sp)
ffffffffc0200462:	f83a                	sd	a4,48(sp)
ffffffffc0200464:	fc3e                	sd	a5,56(sp)
ffffffffc0200466:	e0c2                	sd	a6,64(sp)
ffffffffc0200468:	e4c6                	sd	a7,72(sp)
    if (is_panic)
ffffffffc020046a:	020e1a63          	bnez	t3,ffffffffc020049e <__panic+0x50>
    {
        goto panic_dead;
    }
    is_panic = 1;
ffffffffc020046e:	4785                	li	a5,1
ffffffffc0200470:	00f33023          	sd	a5,0(t1)

    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
ffffffffc0200474:	8432                	mv	s0,a2
ffffffffc0200476:	103c                	addi	a5,sp,40
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200478:	862e                	mv	a2,a1
ffffffffc020047a:	85aa                	mv	a1,a0
ffffffffc020047c:	00005517          	auipc	a0,0x5
ffffffffc0200480:	49450513          	addi	a0,a0,1172 # ffffffffc0205910 <commands+0x48>
    va_start(ap, fmt);
ffffffffc0200484:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200486:	d0fff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    vcprintf(fmt, ap);
ffffffffc020048a:	65a2                	ld	a1,8(sp)
ffffffffc020048c:	8522                	mv	a0,s0
ffffffffc020048e:	ce7ff0ef          	jal	ra,ffffffffc0200174 <vcprintf>
    cprintf("\n");
ffffffffc0200492:	00006517          	auipc	a0,0x6
ffffffffc0200496:	6e650513          	addi	a0,a0,1766 # ffffffffc0206b78 <default_pmm_manager+0x608>
ffffffffc020049a:	cfbff0ef          	jal	ra,ffffffffc0200194 <cprintf>
#endif
}

static inline void sbi_shutdown(void)
{
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc020049e:	4501                	li	a0,0
ffffffffc02004a0:	4581                	li	a1,0
ffffffffc02004a2:	4601                	li	a2,0
ffffffffc02004a4:	48a1                	li	a7,8
ffffffffc02004a6:	00000073          	ecall
    va_end(ap);

panic_dead:
    // No debug monitor here
    sbi_shutdown();
    intr_disable();
ffffffffc02004aa:	4ca000ef          	jal	ra,ffffffffc0200974 <intr_disable>
    while (1)
    {
        kmonitor(NULL);
ffffffffc02004ae:	4501                	li	a0,0
ffffffffc02004b0:	e57ff0ef          	jal	ra,ffffffffc0200306 <kmonitor>
    while (1)
ffffffffc02004b4:	bfed                	j	ffffffffc02004ae <__panic+0x60>

ffffffffc02004b6 <__warn>:
    }
}

/* __warn - like panic, but don't */
void __warn(const char *file, int line, const char *fmt, ...)
{
ffffffffc02004b6:	715d                	addi	sp,sp,-80
ffffffffc02004b8:	832e                	mv	t1,a1
ffffffffc02004ba:	e822                	sd	s0,16(sp)
    va_list ap;
    va_start(ap, fmt);
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004bc:	85aa                	mv	a1,a0
{
ffffffffc02004be:	8432                	mv	s0,a2
ffffffffc02004c0:	fc3e                	sd	a5,56(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004c2:	861a                	mv	a2,t1
    va_start(ap, fmt);
ffffffffc02004c4:	103c                	addi	a5,sp,40
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004c6:	00005517          	auipc	a0,0x5
ffffffffc02004ca:	46a50513          	addi	a0,a0,1130 # ffffffffc0205930 <commands+0x68>
{
ffffffffc02004ce:	ec06                	sd	ra,24(sp)
ffffffffc02004d0:	f436                	sd	a3,40(sp)
ffffffffc02004d2:	f83a                	sd	a4,48(sp)
ffffffffc02004d4:	e0c2                	sd	a6,64(sp)
ffffffffc02004d6:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02004d8:	e43e                	sd	a5,8(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004da:	cbbff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    vcprintf(fmt, ap);
ffffffffc02004de:	65a2                	ld	a1,8(sp)
ffffffffc02004e0:	8522                	mv	a0,s0
ffffffffc02004e2:	c93ff0ef          	jal	ra,ffffffffc0200174 <vcprintf>
    cprintf("\n");
ffffffffc02004e6:	00006517          	auipc	a0,0x6
ffffffffc02004ea:	69250513          	addi	a0,a0,1682 # ffffffffc0206b78 <default_pmm_manager+0x608>
ffffffffc02004ee:	ca7ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    va_end(ap);
}
ffffffffc02004f2:	60e2                	ld	ra,24(sp)
ffffffffc02004f4:	6442                	ld	s0,16(sp)
ffffffffc02004f6:	6161                	addi	sp,sp,80
ffffffffc02004f8:	8082                	ret

ffffffffc02004fa <clock_init>:
 * and then enable IRQ_TIMER.
 * */
void clock_init(void) {
    // divided by 500 when using Spike(2MHz)
    // divided by 100 when using QEMU(10MHz)
    timebase = 1e7 / 100;
ffffffffc02004fa:	67e1                	lui	a5,0x18
ffffffffc02004fc:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_exit_out_size+0xd580>
ffffffffc0200500:	000aa717          	auipc	a4,0xaa
ffffffffc0200504:	20f73023          	sd	a5,512(a4) # ffffffffc02aa700 <timebase>
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200508:	c0102573          	rdtime	a0
	SBI_CALL_1(SBI_SET_TIMER, stime_value);
ffffffffc020050c:	4581                	li	a1,0
    ticks = 0;

    cprintf("++ setup timer interrupts\n");
}

void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc020050e:	953e                	add	a0,a0,a5
ffffffffc0200510:	4601                	li	a2,0
ffffffffc0200512:	4881                	li	a7,0
ffffffffc0200514:	00000073          	ecall
    set_csr(sie, MIP_STIP);
ffffffffc0200518:	02000793          	li	a5,32
ffffffffc020051c:	1047a7f3          	csrrs	a5,sie,a5
    cprintf("++ setup timer interrupts\n");
ffffffffc0200520:	00005517          	auipc	a0,0x5
ffffffffc0200524:	43050513          	addi	a0,a0,1072 # ffffffffc0205950 <commands+0x88>
    ticks = 0;
ffffffffc0200528:	000aa797          	auipc	a5,0xaa
ffffffffc020052c:	1c07b823          	sd	zero,464(a5) # ffffffffc02aa6f8 <ticks>
    cprintf("++ setup timer interrupts\n");
ffffffffc0200530:	b195                	j	ffffffffc0200194 <cprintf>

ffffffffc0200532 <clock_set_next_event>:
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200532:	c0102573          	rdtime	a0
void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc0200536:	000aa797          	auipc	a5,0xaa
ffffffffc020053a:	1ca7b783          	ld	a5,458(a5) # ffffffffc02aa700 <timebase>
ffffffffc020053e:	953e                	add	a0,a0,a5
ffffffffc0200540:	4581                	li	a1,0
ffffffffc0200542:	4601                	li	a2,0
ffffffffc0200544:	4881                	li	a7,0
ffffffffc0200546:	00000073          	ecall
ffffffffc020054a:	8082                	ret

ffffffffc020054c <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc020054c:	8082                	ret

ffffffffc020054e <cons_putc>:
#include <riscv.h>
#include <assert.h>

static inline bool __intr_save(void)
{
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020054e:	100027f3          	csrr	a5,sstatus
ffffffffc0200552:	8b89                	andi	a5,a5,2
	SBI_CALL_1(SBI_CONSOLE_PUTCHAR, ch);
ffffffffc0200554:	0ff57513          	zext.b	a0,a0
ffffffffc0200558:	e799                	bnez	a5,ffffffffc0200566 <cons_putc+0x18>
ffffffffc020055a:	4581                	li	a1,0
ffffffffc020055c:	4601                	li	a2,0
ffffffffc020055e:	4885                	li	a7,1
ffffffffc0200560:	00000073          	ecall
    return 0;
}

static inline void __intr_restore(bool flag)
{
    if (flag)
ffffffffc0200564:	8082                	ret

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) {
ffffffffc0200566:	1101                	addi	sp,sp,-32
ffffffffc0200568:	ec06                	sd	ra,24(sp)
ffffffffc020056a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc020056c:	408000ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0200570:	6522                	ld	a0,8(sp)
ffffffffc0200572:	4581                	li	a1,0
ffffffffc0200574:	4601                	li	a2,0
ffffffffc0200576:	4885                	li	a7,1
ffffffffc0200578:	00000073          	ecall
    local_intr_save(intr_flag);
    {
        sbi_console_putchar((unsigned char)c);
    }
    local_intr_restore(intr_flag);
}
ffffffffc020057c:	60e2                	ld	ra,24(sp)
ffffffffc020057e:	6105                	addi	sp,sp,32
    {
        intr_enable();
ffffffffc0200580:	a6fd                	j	ffffffffc020096e <intr_enable>

ffffffffc0200582 <cons_getc>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200582:	100027f3          	csrr	a5,sstatus
ffffffffc0200586:	8b89                	andi	a5,a5,2
ffffffffc0200588:	eb89                	bnez	a5,ffffffffc020059a <cons_getc+0x18>
	return SBI_CALL_0(SBI_CONSOLE_GETCHAR);
ffffffffc020058a:	4501                	li	a0,0
ffffffffc020058c:	4581                	li	a1,0
ffffffffc020058e:	4601                	li	a2,0
ffffffffc0200590:	4889                	li	a7,2
ffffffffc0200592:	00000073          	ecall
ffffffffc0200596:	2501                	sext.w	a0,a0
    {
        c = sbi_console_getchar();
    }
    local_intr_restore(intr_flag);
    return c;
}
ffffffffc0200598:	8082                	ret
int cons_getc(void) {
ffffffffc020059a:	1101                	addi	sp,sp,-32
ffffffffc020059c:	ec06                	sd	ra,24(sp)
        intr_disable();
ffffffffc020059e:	3d6000ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc02005a2:	4501                	li	a0,0
ffffffffc02005a4:	4581                	li	a1,0
ffffffffc02005a6:	4601                	li	a2,0
ffffffffc02005a8:	4889                	li	a7,2
ffffffffc02005aa:	00000073          	ecall
ffffffffc02005ae:	2501                	sext.w	a0,a0
ffffffffc02005b0:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc02005b2:	3bc000ef          	jal	ra,ffffffffc020096e <intr_enable>
}
ffffffffc02005b6:	60e2                	ld	ra,24(sp)
ffffffffc02005b8:	6522                	ld	a0,8(sp)
ffffffffc02005ba:	6105                	addi	sp,sp,32
ffffffffc02005bc:	8082                	ret

ffffffffc02005be <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc02005be:	7119                	addi	sp,sp,-128
    cprintf("DTB Init\n");
ffffffffc02005c0:	00005517          	auipc	a0,0x5
ffffffffc02005c4:	3b050513          	addi	a0,a0,944 # ffffffffc0205970 <commands+0xa8>
void dtb_init(void) {
ffffffffc02005c8:	fc86                	sd	ra,120(sp)
ffffffffc02005ca:	f8a2                	sd	s0,112(sp)
ffffffffc02005cc:	e8d2                	sd	s4,80(sp)
ffffffffc02005ce:	f4a6                	sd	s1,104(sp)
ffffffffc02005d0:	f0ca                	sd	s2,96(sp)
ffffffffc02005d2:	ecce                	sd	s3,88(sp)
ffffffffc02005d4:	e4d6                	sd	s5,72(sp)
ffffffffc02005d6:	e0da                	sd	s6,64(sp)
ffffffffc02005d8:	fc5e                	sd	s7,56(sp)
ffffffffc02005da:	f862                	sd	s8,48(sp)
ffffffffc02005dc:	f466                	sd	s9,40(sp)
ffffffffc02005de:	f06a                	sd	s10,32(sp)
ffffffffc02005e0:	ec6e                	sd	s11,24(sp)
    cprintf("DTB Init\n");
ffffffffc02005e2:	bb3ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc02005e6:	0000b597          	auipc	a1,0xb
ffffffffc02005ea:	a1a5b583          	ld	a1,-1510(a1) # ffffffffc020b000 <boot_hartid>
ffffffffc02005ee:	00005517          	auipc	a0,0x5
ffffffffc02005f2:	39250513          	addi	a0,a0,914 # ffffffffc0205980 <commands+0xb8>
ffffffffc02005f6:	b9fff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc02005fa:	0000b417          	auipc	s0,0xb
ffffffffc02005fe:	a0e40413          	addi	s0,s0,-1522 # ffffffffc020b008 <boot_dtb>
ffffffffc0200602:	600c                	ld	a1,0(s0)
ffffffffc0200604:	00005517          	auipc	a0,0x5
ffffffffc0200608:	38c50513          	addi	a0,a0,908 # ffffffffc0205990 <commands+0xc8>
ffffffffc020060c:	b89ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc0200610:	00043a03          	ld	s4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc0200614:	00005517          	auipc	a0,0x5
ffffffffc0200618:	39450513          	addi	a0,a0,916 # ffffffffc02059a8 <commands+0xe0>
    if (boot_dtb == 0) {
ffffffffc020061c:	120a0463          	beqz	s4,ffffffffc0200744 <dtb_init+0x186>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc0200620:	57f5                	li	a5,-3
ffffffffc0200622:	07fa                	slli	a5,a5,0x1e
ffffffffc0200624:	00fa0733          	add	a4,s4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc0200628:	431c                	lw	a5,0(a4)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020062a:	00ff0637          	lui	a2,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020062e:	6b41                	lui	s6,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200630:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200634:	0187969b          	slliw	a3,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200638:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020063c:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200640:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200644:	8df1                	and	a1,a1,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200646:	8ec9                	or	a3,a3,a0
ffffffffc0200648:	0087979b          	slliw	a5,a5,0x8
ffffffffc020064c:	1b7d                	addi	s6,s6,-1
ffffffffc020064e:	0167f7b3          	and	a5,a5,s6
ffffffffc0200652:	8dd5                	or	a1,a1,a3
ffffffffc0200654:	8ddd                	or	a1,a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc0200656:	d00e07b7          	lui	a5,0xd00e0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020065a:	2581                	sext.w	a1,a1
    if (magic != 0xd00dfeed) {
ffffffffc020065c:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfe35779>
ffffffffc0200660:	10f59163          	bne	a1,a5,ffffffffc0200762 <dtb_init+0x1a4>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc0200664:	471c                	lw	a5,8(a4)
ffffffffc0200666:	4754                	lw	a3,12(a4)
    int in_memory_node = 0;
ffffffffc0200668:	4c81                	li	s9,0
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020066a:	0087d59b          	srliw	a1,a5,0x8
ffffffffc020066e:	0086d51b          	srliw	a0,a3,0x8
ffffffffc0200672:	0186941b          	slliw	s0,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200676:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020067a:	01879a1b          	slliw	s4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020067e:	0187d81b          	srliw	a6,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200682:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200686:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020068a:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020068e:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200692:	8d71                	and	a0,a0,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200694:	01146433          	or	s0,s0,a7
ffffffffc0200698:	0086969b          	slliw	a3,a3,0x8
ffffffffc020069c:	010a6a33          	or	s4,s4,a6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006a0:	8e6d                	and	a2,a2,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006a2:	0087979b          	slliw	a5,a5,0x8
ffffffffc02006a6:	8c49                	or	s0,s0,a0
ffffffffc02006a8:	0166f6b3          	and	a3,a3,s6
ffffffffc02006ac:	00ca6a33          	or	s4,s4,a2
ffffffffc02006b0:	0167f7b3          	and	a5,a5,s6
ffffffffc02006b4:	8c55                	or	s0,s0,a3
ffffffffc02006b6:	00fa6a33          	or	s4,s4,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006ba:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006bc:	1a02                	slli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006be:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006c0:	020a5a13          	srli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006c4:	943a                	add	s0,s0,a4
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006c6:	9a3a                	add	s4,s4,a4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006c8:	00ff0c37          	lui	s8,0xff0
        switch (token) {
ffffffffc02006cc:	4b8d                	li	s7,3
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02006ce:	00005917          	auipc	s2,0x5
ffffffffc02006d2:	32a90913          	addi	s2,s2,810 # ffffffffc02059f8 <commands+0x130>
ffffffffc02006d6:	49bd                	li	s3,15
        switch (token) {
ffffffffc02006d8:	4d91                	li	s11,4
ffffffffc02006da:	4d05                	li	s10,1
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02006dc:	00005497          	auipc	s1,0x5
ffffffffc02006e0:	31448493          	addi	s1,s1,788 # ffffffffc02059f0 <commands+0x128>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc02006e4:	000a2703          	lw	a4,0(s4)
ffffffffc02006e8:	004a0a93          	addi	s5,s4,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006ec:	0087569b          	srliw	a3,a4,0x8
ffffffffc02006f0:	0187179b          	slliw	a5,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006f4:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006f8:	0106969b          	slliw	a3,a3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006fc:	0107571b          	srliw	a4,a4,0x10
ffffffffc0200700:	8fd1                	or	a5,a5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200702:	0186f6b3          	and	a3,a3,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200706:	0087171b          	slliw	a4,a4,0x8
ffffffffc020070a:	8fd5                	or	a5,a5,a3
ffffffffc020070c:	00eb7733          	and	a4,s6,a4
ffffffffc0200710:	8fd9                	or	a5,a5,a4
ffffffffc0200712:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc0200714:	09778c63          	beq	a5,s7,ffffffffc02007ac <dtb_init+0x1ee>
ffffffffc0200718:	00fbea63          	bltu	s7,a5,ffffffffc020072c <dtb_init+0x16e>
ffffffffc020071c:	07a78663          	beq	a5,s10,ffffffffc0200788 <dtb_init+0x1ca>
ffffffffc0200720:	4709                	li	a4,2
ffffffffc0200722:	00e79763          	bne	a5,a4,ffffffffc0200730 <dtb_init+0x172>
ffffffffc0200726:	4c81                	li	s9,0
ffffffffc0200728:	8a56                	mv	s4,s5
ffffffffc020072a:	bf6d                	j	ffffffffc02006e4 <dtb_init+0x126>
ffffffffc020072c:	ffb78ee3          	beq	a5,s11,ffffffffc0200728 <dtb_init+0x16a>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc0200730:	00005517          	auipc	a0,0x5
ffffffffc0200734:	34050513          	addi	a0,a0,832 # ffffffffc0205a70 <commands+0x1a8>
ffffffffc0200738:	a5dff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc020073c:	00005517          	auipc	a0,0x5
ffffffffc0200740:	36c50513          	addi	a0,a0,876 # ffffffffc0205aa8 <commands+0x1e0>
}
ffffffffc0200744:	7446                	ld	s0,112(sp)
ffffffffc0200746:	70e6                	ld	ra,120(sp)
ffffffffc0200748:	74a6                	ld	s1,104(sp)
ffffffffc020074a:	7906                	ld	s2,96(sp)
ffffffffc020074c:	69e6                	ld	s3,88(sp)
ffffffffc020074e:	6a46                	ld	s4,80(sp)
ffffffffc0200750:	6aa6                	ld	s5,72(sp)
ffffffffc0200752:	6b06                	ld	s6,64(sp)
ffffffffc0200754:	7be2                	ld	s7,56(sp)
ffffffffc0200756:	7c42                	ld	s8,48(sp)
ffffffffc0200758:	7ca2                	ld	s9,40(sp)
ffffffffc020075a:	7d02                	ld	s10,32(sp)
ffffffffc020075c:	6de2                	ld	s11,24(sp)
ffffffffc020075e:	6109                	addi	sp,sp,128
    cprintf("DTB init completed\n");
ffffffffc0200760:	bc15                	j	ffffffffc0200194 <cprintf>
}
ffffffffc0200762:	7446                	ld	s0,112(sp)
ffffffffc0200764:	70e6                	ld	ra,120(sp)
ffffffffc0200766:	74a6                	ld	s1,104(sp)
ffffffffc0200768:	7906                	ld	s2,96(sp)
ffffffffc020076a:	69e6                	ld	s3,88(sp)
ffffffffc020076c:	6a46                	ld	s4,80(sp)
ffffffffc020076e:	6aa6                	ld	s5,72(sp)
ffffffffc0200770:	6b06                	ld	s6,64(sp)
ffffffffc0200772:	7be2                	ld	s7,56(sp)
ffffffffc0200774:	7c42                	ld	s8,48(sp)
ffffffffc0200776:	7ca2                	ld	s9,40(sp)
ffffffffc0200778:	7d02                	ld	s10,32(sp)
ffffffffc020077a:	6de2                	ld	s11,24(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020077c:	00005517          	auipc	a0,0x5
ffffffffc0200780:	24c50513          	addi	a0,a0,588 # ffffffffc02059c8 <commands+0x100>
}
ffffffffc0200784:	6109                	addi	sp,sp,128
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200786:	b439                	j	ffffffffc0200194 <cprintf>
                int name_len = strlen(name);
ffffffffc0200788:	8556                	mv	a0,s5
ffffffffc020078a:	607040ef          	jal	ra,ffffffffc0205590 <strlen>
ffffffffc020078e:	8a2a                	mv	s4,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200790:	4619                	li	a2,6
ffffffffc0200792:	85a6                	mv	a1,s1
ffffffffc0200794:	8556                	mv	a0,s5
                int name_len = strlen(name);
ffffffffc0200796:	2a01                	sext.w	s4,s4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200798:	65f040ef          	jal	ra,ffffffffc02055f6 <strncmp>
ffffffffc020079c:	e111                	bnez	a0,ffffffffc02007a0 <dtb_init+0x1e2>
                    in_memory_node = 1;
ffffffffc020079e:	4c85                	li	s9,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc02007a0:	0a91                	addi	s5,s5,4
ffffffffc02007a2:	9ad2                	add	s5,s5,s4
ffffffffc02007a4:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007a8:	8a56                	mv	s4,s5
ffffffffc02007aa:	bf2d                	j	ffffffffc02006e4 <dtb_init+0x126>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007ac:	004a2783          	lw	a5,4(s4)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007b0:	00ca0693          	addi	a3,s4,12
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007b4:	0087d71b          	srliw	a4,a5,0x8
ffffffffc02007b8:	01879a9b          	slliw	s5,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007bc:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007c0:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007c4:	0107d79b          	srliw	a5,a5,0x10
ffffffffc02007c8:	00caeab3          	or	s5,s5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007cc:	01877733          	and	a4,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007d0:	0087979b          	slliw	a5,a5,0x8
ffffffffc02007d4:	00eaeab3          	or	s5,s5,a4
ffffffffc02007d8:	00fb77b3          	and	a5,s6,a5
ffffffffc02007dc:	00faeab3          	or	s5,s5,a5
ffffffffc02007e0:	2a81                	sext.w	s5,s5
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007e2:	000c9c63          	bnez	s9,ffffffffc02007fa <dtb_init+0x23c>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc02007e6:	1a82                	slli	s5,s5,0x20
ffffffffc02007e8:	00368793          	addi	a5,a3,3
ffffffffc02007ec:	020ada93          	srli	s5,s5,0x20
ffffffffc02007f0:	9abe                	add	s5,s5,a5
ffffffffc02007f2:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007f6:	8a56                	mv	s4,s5
ffffffffc02007f8:	b5f5                	j	ffffffffc02006e4 <dtb_init+0x126>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007fa:	008a2783          	lw	a5,8(s4)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007fe:	85ca                	mv	a1,s2
ffffffffc0200800:	e436                	sd	a3,8(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200802:	0087d51b          	srliw	a0,a5,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200806:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020080a:	0187971b          	slliw	a4,a5,0x18
ffffffffc020080e:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200812:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200816:	8f51                	or	a4,a4,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200818:	01857533          	and	a0,a0,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020081c:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200820:	8d59                	or	a0,a0,a4
ffffffffc0200822:	00fb77b3          	and	a5,s6,a5
ffffffffc0200826:	8d5d                	or	a0,a0,a5
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc0200828:	1502                	slli	a0,a0,0x20
ffffffffc020082a:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc020082c:	9522                	add	a0,a0,s0
ffffffffc020082e:	5ab040ef          	jal	ra,ffffffffc02055d8 <strcmp>
ffffffffc0200832:	66a2                	ld	a3,8(sp)
ffffffffc0200834:	f94d                	bnez	a0,ffffffffc02007e6 <dtb_init+0x228>
ffffffffc0200836:	fb59f8e3          	bgeu	s3,s5,ffffffffc02007e6 <dtb_init+0x228>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc020083a:	00ca3783          	ld	a5,12(s4)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc020083e:	014a3703          	ld	a4,20(s4)
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200842:	00005517          	auipc	a0,0x5
ffffffffc0200846:	1be50513          	addi	a0,a0,446 # ffffffffc0205a00 <commands+0x138>
           fdt32_to_cpu(x >> 32);
ffffffffc020084a:	4207d613          	srai	a2,a5,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020084e:	0087d31b          	srliw	t1,a5,0x8
           fdt32_to_cpu(x >> 32);
ffffffffc0200852:	42075593          	srai	a1,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200856:	0187de1b          	srliw	t3,a5,0x18
ffffffffc020085a:	0186581b          	srliw	a6,a2,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020085e:	0187941b          	slliw	s0,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200862:	0107d89b          	srliw	a7,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200866:	0187d693          	srli	a3,a5,0x18
ffffffffc020086a:	01861f1b          	slliw	t5,a2,0x18
ffffffffc020086e:	0087579b          	srliw	a5,a4,0x8
ffffffffc0200872:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200876:	0106561b          	srliw	a2,a2,0x10
ffffffffc020087a:	010f6f33          	or	t5,t5,a6
ffffffffc020087e:	0187529b          	srliw	t0,a4,0x18
ffffffffc0200882:	0185df9b          	srliw	t6,a1,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200886:	01837333          	and	t1,t1,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020088a:	01c46433          	or	s0,s0,t3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020088e:	0186f6b3          	and	a3,a3,s8
ffffffffc0200892:	01859e1b          	slliw	t3,a1,0x18
ffffffffc0200896:	01871e9b          	slliw	t4,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020089a:	0107581b          	srliw	a6,a4,0x10
ffffffffc020089e:	0086161b          	slliw	a2,a2,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008a2:	8361                	srli	a4,a4,0x18
ffffffffc02008a4:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008a8:	0105d59b          	srliw	a1,a1,0x10
ffffffffc02008ac:	01e6e6b3          	or	a3,a3,t5
ffffffffc02008b0:	00cb7633          	and	a2,s6,a2
ffffffffc02008b4:	0088181b          	slliw	a6,a6,0x8
ffffffffc02008b8:	0085959b          	slliw	a1,a1,0x8
ffffffffc02008bc:	00646433          	or	s0,s0,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008c0:	0187f7b3          	and	a5,a5,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008c4:	01fe6333          	or	t1,t3,t6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008c8:	01877c33          	and	s8,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008cc:	0088989b          	slliw	a7,a7,0x8
ffffffffc02008d0:	011b78b3          	and	a7,s6,a7
ffffffffc02008d4:	005eeeb3          	or	t4,t4,t0
ffffffffc02008d8:	00c6e733          	or	a4,a3,a2
ffffffffc02008dc:	006c6c33          	or	s8,s8,t1
ffffffffc02008e0:	010b76b3          	and	a3,s6,a6
ffffffffc02008e4:	00bb7b33          	and	s6,s6,a1
ffffffffc02008e8:	01d7e7b3          	or	a5,a5,t4
ffffffffc02008ec:	016c6b33          	or	s6,s8,s6
ffffffffc02008f0:	01146433          	or	s0,s0,a7
ffffffffc02008f4:	8fd5                	or	a5,a5,a3
           fdt32_to_cpu(x >> 32);
ffffffffc02008f6:	1702                	slli	a4,a4,0x20
ffffffffc02008f8:	1b02                	slli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008fa:	1782                	slli	a5,a5,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc02008fc:	9301                	srli	a4,a4,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008fe:	1402                	slli	s0,s0,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc0200900:	020b5b13          	srli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc0200904:	0167eb33          	or	s6,a5,s6
ffffffffc0200908:	8c59                	or	s0,s0,a4
        cprintf("Physical Memory from DTB:\n");
ffffffffc020090a:	88bff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc020090e:	85a2                	mv	a1,s0
ffffffffc0200910:	00005517          	auipc	a0,0x5
ffffffffc0200914:	11050513          	addi	a0,a0,272 # ffffffffc0205a20 <commands+0x158>
ffffffffc0200918:	87dff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc020091c:	014b5613          	srli	a2,s6,0x14
ffffffffc0200920:	85da                	mv	a1,s6
ffffffffc0200922:	00005517          	auipc	a0,0x5
ffffffffc0200926:	11650513          	addi	a0,a0,278 # ffffffffc0205a38 <commands+0x170>
ffffffffc020092a:	86bff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc020092e:	008b05b3          	add	a1,s6,s0
ffffffffc0200932:	15fd                	addi	a1,a1,-1
ffffffffc0200934:	00005517          	auipc	a0,0x5
ffffffffc0200938:	12450513          	addi	a0,a0,292 # ffffffffc0205a58 <commands+0x190>
ffffffffc020093c:	859ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("DTB init completed\n");
ffffffffc0200940:	00005517          	auipc	a0,0x5
ffffffffc0200944:	16850513          	addi	a0,a0,360 # ffffffffc0205aa8 <commands+0x1e0>
        memory_base = mem_base;
ffffffffc0200948:	000aa797          	auipc	a5,0xaa
ffffffffc020094c:	dc87b023          	sd	s0,-576(a5) # ffffffffc02aa708 <memory_base>
        memory_size = mem_size;
ffffffffc0200950:	000aa797          	auipc	a5,0xaa
ffffffffc0200954:	dd67b023          	sd	s6,-576(a5) # ffffffffc02aa710 <memory_size>
    cprintf("DTB init completed\n");
ffffffffc0200958:	b3f5                	j	ffffffffc0200744 <dtb_init+0x186>

ffffffffc020095a <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc020095a:	000aa517          	auipc	a0,0xaa
ffffffffc020095e:	dae53503          	ld	a0,-594(a0) # ffffffffc02aa708 <memory_base>
ffffffffc0200962:	8082                	ret

ffffffffc0200964 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
}
ffffffffc0200964:	000aa517          	auipc	a0,0xaa
ffffffffc0200968:	dac53503          	ld	a0,-596(a0) # ffffffffc02aa710 <memory_size>
ffffffffc020096c:	8082                	ret

ffffffffc020096e <intr_enable>:
#include <intr.h>
#include <riscv.h>

/* intr_enable - enable irq interrupt */
void intr_enable(void) { set_csr(sstatus, SSTATUS_SIE); }
ffffffffc020096e:	100167f3          	csrrsi	a5,sstatus,2
ffffffffc0200972:	8082                	ret

ffffffffc0200974 <intr_disable>:

/* intr_disable - disable irq interrupt */
void intr_disable(void) { clear_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200974:	100177f3          	csrrci	a5,sstatus,2
ffffffffc0200978:	8082                	ret

ffffffffc020097a <pic_init>:
#include <picirq.h>

void pic_enable(unsigned int irq) {}

/* pic_init - initialize the 8259A interrupt controllers */
void pic_init(void) {}
ffffffffc020097a:	8082                	ret

ffffffffc020097c <idt_init>:
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);
ffffffffc020097c:	14005073          	csrwi	sscratch,0
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);
ffffffffc0200980:	00000797          	auipc	a5,0x0
ffffffffc0200984:	51478793          	addi	a5,a5,1300 # ffffffffc0200e94 <__alltraps>
ffffffffc0200988:	10579073          	csrw	stvec,a5
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);
ffffffffc020098c:	000407b7          	lui	a5,0x40
ffffffffc0200990:	1007a7f3          	csrrs	a5,sstatus,a5
}
ffffffffc0200994:	8082                	ret

ffffffffc0200996 <trap_in_kernel>:

/* trap_in_kernel - test if trap happened in kernel */
bool trap_in_kernel(struct trapframe *tf)
{
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200996:	10053503          	ld	a0,256(a0)
ffffffffc020099a:	8121                	srli	a0,a0,0x8
}
ffffffffc020099c:	8905                	andi	a0,a0,1
ffffffffc020099e:	8082                	ret

ffffffffc02009a0 <print_regs>:
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc02009a0:	610c                	ld	a1,0(a0)
{
ffffffffc02009a2:	1141                	addi	sp,sp,-16
ffffffffc02009a4:	e022                	sd	s0,0(sp)
ffffffffc02009a6:	842a                	mv	s0,a0
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc02009a8:	00005517          	auipc	a0,0x5
ffffffffc02009ac:	11850513          	addi	a0,a0,280 # ffffffffc0205ac0 <commands+0x1f8>
{
ffffffffc02009b0:	e406                	sd	ra,8(sp)
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc02009b2:	fe2ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  ra       0x%08x\n", gpr->ra);
ffffffffc02009b6:	640c                	ld	a1,8(s0)
ffffffffc02009b8:	00005517          	auipc	a0,0x5
ffffffffc02009bc:	12050513          	addi	a0,a0,288 # ffffffffc0205ad8 <commands+0x210>
ffffffffc02009c0:	fd4ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  sp       0x%08x\n", gpr->sp);
ffffffffc02009c4:	680c                	ld	a1,16(s0)
ffffffffc02009c6:	00005517          	auipc	a0,0x5
ffffffffc02009ca:	12a50513          	addi	a0,a0,298 # ffffffffc0205af0 <commands+0x228>
ffffffffc02009ce:	fc6ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  gp       0x%08x\n", gpr->gp);
ffffffffc02009d2:	6c0c                	ld	a1,24(s0)
ffffffffc02009d4:	00005517          	auipc	a0,0x5
ffffffffc02009d8:	13450513          	addi	a0,a0,308 # ffffffffc0205b08 <commands+0x240>
ffffffffc02009dc:	fb8ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  tp       0x%08x\n", gpr->tp);
ffffffffc02009e0:	700c                	ld	a1,32(s0)
ffffffffc02009e2:	00005517          	auipc	a0,0x5
ffffffffc02009e6:	13e50513          	addi	a0,a0,318 # ffffffffc0205b20 <commands+0x258>
ffffffffc02009ea:	faaff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t0       0x%08x\n", gpr->t0);
ffffffffc02009ee:	740c                	ld	a1,40(s0)
ffffffffc02009f0:	00005517          	auipc	a0,0x5
ffffffffc02009f4:	14850513          	addi	a0,a0,328 # ffffffffc0205b38 <commands+0x270>
ffffffffc02009f8:	f9cff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t1       0x%08x\n", gpr->t1);
ffffffffc02009fc:	780c                	ld	a1,48(s0)
ffffffffc02009fe:	00005517          	auipc	a0,0x5
ffffffffc0200a02:	15250513          	addi	a0,a0,338 # ffffffffc0205b50 <commands+0x288>
ffffffffc0200a06:	f8eff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t2       0x%08x\n", gpr->t2);
ffffffffc0200a0a:	7c0c                	ld	a1,56(s0)
ffffffffc0200a0c:	00005517          	auipc	a0,0x5
ffffffffc0200a10:	15c50513          	addi	a0,a0,348 # ffffffffc0205b68 <commands+0x2a0>
ffffffffc0200a14:	f80ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s0       0x%08x\n", gpr->s0);
ffffffffc0200a18:	602c                	ld	a1,64(s0)
ffffffffc0200a1a:	00005517          	auipc	a0,0x5
ffffffffc0200a1e:	16650513          	addi	a0,a0,358 # ffffffffc0205b80 <commands+0x2b8>
ffffffffc0200a22:	f72ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s1       0x%08x\n", gpr->s1);
ffffffffc0200a26:	642c                	ld	a1,72(s0)
ffffffffc0200a28:	00005517          	auipc	a0,0x5
ffffffffc0200a2c:	17050513          	addi	a0,a0,368 # ffffffffc0205b98 <commands+0x2d0>
ffffffffc0200a30:	f64ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a0       0x%08x\n", gpr->a0);
ffffffffc0200a34:	682c                	ld	a1,80(s0)
ffffffffc0200a36:	00005517          	auipc	a0,0x5
ffffffffc0200a3a:	17a50513          	addi	a0,a0,378 # ffffffffc0205bb0 <commands+0x2e8>
ffffffffc0200a3e:	f56ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a1       0x%08x\n", gpr->a1);
ffffffffc0200a42:	6c2c                	ld	a1,88(s0)
ffffffffc0200a44:	00005517          	auipc	a0,0x5
ffffffffc0200a48:	18450513          	addi	a0,a0,388 # ffffffffc0205bc8 <commands+0x300>
ffffffffc0200a4c:	f48ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a2       0x%08x\n", gpr->a2);
ffffffffc0200a50:	702c                	ld	a1,96(s0)
ffffffffc0200a52:	00005517          	auipc	a0,0x5
ffffffffc0200a56:	18e50513          	addi	a0,a0,398 # ffffffffc0205be0 <commands+0x318>
ffffffffc0200a5a:	f3aff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a3       0x%08x\n", gpr->a3);
ffffffffc0200a5e:	742c                	ld	a1,104(s0)
ffffffffc0200a60:	00005517          	auipc	a0,0x5
ffffffffc0200a64:	19850513          	addi	a0,a0,408 # ffffffffc0205bf8 <commands+0x330>
ffffffffc0200a68:	f2cff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a4       0x%08x\n", gpr->a4);
ffffffffc0200a6c:	782c                	ld	a1,112(s0)
ffffffffc0200a6e:	00005517          	auipc	a0,0x5
ffffffffc0200a72:	1a250513          	addi	a0,a0,418 # ffffffffc0205c10 <commands+0x348>
ffffffffc0200a76:	f1eff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a5       0x%08x\n", gpr->a5);
ffffffffc0200a7a:	7c2c                	ld	a1,120(s0)
ffffffffc0200a7c:	00005517          	auipc	a0,0x5
ffffffffc0200a80:	1ac50513          	addi	a0,a0,428 # ffffffffc0205c28 <commands+0x360>
ffffffffc0200a84:	f10ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a6       0x%08x\n", gpr->a6);
ffffffffc0200a88:	604c                	ld	a1,128(s0)
ffffffffc0200a8a:	00005517          	auipc	a0,0x5
ffffffffc0200a8e:	1b650513          	addi	a0,a0,438 # ffffffffc0205c40 <commands+0x378>
ffffffffc0200a92:	f02ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  a7       0x%08x\n", gpr->a7);
ffffffffc0200a96:	644c                	ld	a1,136(s0)
ffffffffc0200a98:	00005517          	auipc	a0,0x5
ffffffffc0200a9c:	1c050513          	addi	a0,a0,448 # ffffffffc0205c58 <commands+0x390>
ffffffffc0200aa0:	ef4ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s2       0x%08x\n", gpr->s2);
ffffffffc0200aa4:	684c                	ld	a1,144(s0)
ffffffffc0200aa6:	00005517          	auipc	a0,0x5
ffffffffc0200aaa:	1ca50513          	addi	a0,a0,458 # ffffffffc0205c70 <commands+0x3a8>
ffffffffc0200aae:	ee6ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s3       0x%08x\n", gpr->s3);
ffffffffc0200ab2:	6c4c                	ld	a1,152(s0)
ffffffffc0200ab4:	00005517          	auipc	a0,0x5
ffffffffc0200ab8:	1d450513          	addi	a0,a0,468 # ffffffffc0205c88 <commands+0x3c0>
ffffffffc0200abc:	ed8ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s4       0x%08x\n", gpr->s4);
ffffffffc0200ac0:	704c                	ld	a1,160(s0)
ffffffffc0200ac2:	00005517          	auipc	a0,0x5
ffffffffc0200ac6:	1de50513          	addi	a0,a0,478 # ffffffffc0205ca0 <commands+0x3d8>
ffffffffc0200aca:	ecaff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s5       0x%08x\n", gpr->s5);
ffffffffc0200ace:	744c                	ld	a1,168(s0)
ffffffffc0200ad0:	00005517          	auipc	a0,0x5
ffffffffc0200ad4:	1e850513          	addi	a0,a0,488 # ffffffffc0205cb8 <commands+0x3f0>
ffffffffc0200ad8:	ebcff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s6       0x%08x\n", gpr->s6);
ffffffffc0200adc:	784c                	ld	a1,176(s0)
ffffffffc0200ade:	00005517          	auipc	a0,0x5
ffffffffc0200ae2:	1f250513          	addi	a0,a0,498 # ffffffffc0205cd0 <commands+0x408>
ffffffffc0200ae6:	eaeff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s7       0x%08x\n", gpr->s7);
ffffffffc0200aea:	7c4c                	ld	a1,184(s0)
ffffffffc0200aec:	00005517          	auipc	a0,0x5
ffffffffc0200af0:	1fc50513          	addi	a0,a0,508 # ffffffffc0205ce8 <commands+0x420>
ffffffffc0200af4:	ea0ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s8       0x%08x\n", gpr->s8);
ffffffffc0200af8:	606c                	ld	a1,192(s0)
ffffffffc0200afa:	00005517          	auipc	a0,0x5
ffffffffc0200afe:	20650513          	addi	a0,a0,518 # ffffffffc0205d00 <commands+0x438>
ffffffffc0200b02:	e92ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s9       0x%08x\n", gpr->s9);
ffffffffc0200b06:	646c                	ld	a1,200(s0)
ffffffffc0200b08:	00005517          	auipc	a0,0x5
ffffffffc0200b0c:	21050513          	addi	a0,a0,528 # ffffffffc0205d18 <commands+0x450>
ffffffffc0200b10:	e84ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s10      0x%08x\n", gpr->s10);
ffffffffc0200b14:	686c                	ld	a1,208(s0)
ffffffffc0200b16:	00005517          	auipc	a0,0x5
ffffffffc0200b1a:	21a50513          	addi	a0,a0,538 # ffffffffc0205d30 <commands+0x468>
ffffffffc0200b1e:	e76ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  s11      0x%08x\n", gpr->s11);
ffffffffc0200b22:	6c6c                	ld	a1,216(s0)
ffffffffc0200b24:	00005517          	auipc	a0,0x5
ffffffffc0200b28:	22450513          	addi	a0,a0,548 # ffffffffc0205d48 <commands+0x480>
ffffffffc0200b2c:	e68ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t3       0x%08x\n", gpr->t3);
ffffffffc0200b30:	706c                	ld	a1,224(s0)
ffffffffc0200b32:	00005517          	auipc	a0,0x5
ffffffffc0200b36:	22e50513          	addi	a0,a0,558 # ffffffffc0205d60 <commands+0x498>
ffffffffc0200b3a:	e5aff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t4       0x%08x\n", gpr->t4);
ffffffffc0200b3e:	746c                	ld	a1,232(s0)
ffffffffc0200b40:	00005517          	auipc	a0,0x5
ffffffffc0200b44:	23850513          	addi	a0,a0,568 # ffffffffc0205d78 <commands+0x4b0>
ffffffffc0200b48:	e4cff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t5       0x%08x\n", gpr->t5);
ffffffffc0200b4c:	786c                	ld	a1,240(s0)
ffffffffc0200b4e:	00005517          	auipc	a0,0x5
ffffffffc0200b52:	24250513          	addi	a0,a0,578 # ffffffffc0205d90 <commands+0x4c8>
ffffffffc0200b56:	e3eff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b5a:	7c6c                	ld	a1,248(s0)
}
ffffffffc0200b5c:	6402                	ld	s0,0(sp)
ffffffffc0200b5e:	60a2                	ld	ra,8(sp)
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b60:	00005517          	auipc	a0,0x5
ffffffffc0200b64:	24850513          	addi	a0,a0,584 # ffffffffc0205da8 <commands+0x4e0>
}
ffffffffc0200b68:	0141                	addi	sp,sp,16
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b6a:	e2aff06f          	j	ffffffffc0200194 <cprintf>

ffffffffc0200b6e <print_trapframe>:
{
ffffffffc0200b6e:	1141                	addi	sp,sp,-16
ffffffffc0200b70:	e022                	sd	s0,0(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b72:	85aa                	mv	a1,a0
{
ffffffffc0200b74:	842a                	mv	s0,a0
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b76:	00005517          	auipc	a0,0x5
ffffffffc0200b7a:	24a50513          	addi	a0,a0,586 # ffffffffc0205dc0 <commands+0x4f8>
{
ffffffffc0200b7e:	e406                	sd	ra,8(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b80:	e14ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    print_regs(&tf->gpr);
ffffffffc0200b84:	8522                	mv	a0,s0
ffffffffc0200b86:	e1bff0ef          	jal	ra,ffffffffc02009a0 <print_regs>
    cprintf("  status   0x%08x\n", tf->status);
ffffffffc0200b8a:	10043583          	ld	a1,256(s0)
ffffffffc0200b8e:	00005517          	auipc	a0,0x5
ffffffffc0200b92:	24a50513          	addi	a0,a0,586 # ffffffffc0205dd8 <commands+0x510>
ffffffffc0200b96:	dfeff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  epc      0x%08x\n", tf->epc);
ffffffffc0200b9a:	10843583          	ld	a1,264(s0)
ffffffffc0200b9e:	00005517          	auipc	a0,0x5
ffffffffc0200ba2:	25250513          	addi	a0,a0,594 # ffffffffc0205df0 <commands+0x528>
ffffffffc0200ba6:	deeff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  tval 0x%08x\n", tf->tval);
ffffffffc0200baa:	11043583          	ld	a1,272(s0)
ffffffffc0200bae:	00005517          	auipc	a0,0x5
ffffffffc0200bb2:	25a50513          	addi	a0,a0,602 # ffffffffc0205e08 <commands+0x540>
ffffffffc0200bb6:	ddeff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bba:	11843583          	ld	a1,280(s0)
}
ffffffffc0200bbe:	6402                	ld	s0,0(sp)
ffffffffc0200bc0:	60a2                	ld	ra,8(sp)
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bc2:	00005517          	auipc	a0,0x5
ffffffffc0200bc6:	25650513          	addi	a0,a0,598 # ffffffffc0205e18 <commands+0x550>
}
ffffffffc0200bca:	0141                	addi	sp,sp,16
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bcc:	dc8ff06f          	j	ffffffffc0200194 <cprintf>

ffffffffc0200bd0 <interrupt_handler>:

//lab3 请补充你在lab3中的代码
//lab3 function2 2511440
void interrupt_handler(struct trapframe *tf)
{
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << (sizeof(uintptr_t) * 8 - 1));
ffffffffc0200bd0:	11853583          	ld	a1,280(a0)
{
ffffffffc0200bd4:	1141                	addi	sp,sp,-16
ffffffffc0200bd6:	e406                	sd	ra,8(sp)
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << (sizeof(uintptr_t) * 8 - 1));
ffffffffc0200bd8:	0586                	slli	a1,a1,0x1
{
ffffffffc0200bda:	e022                	sd	s0,0(sp)
ffffffffc0200bdc:	47ad                	li	a5,11
    uintptr_t cause = tf->cause & ~((uintptr_t)1 << (sizeof(uintptr_t) * 8 - 1));
ffffffffc0200bde:	8185                	srli	a1,a1,0x1

    switch (cause)
ffffffffc0200be0:	0ab7e963          	bltu	a5,a1,ffffffffc0200c92 <interrupt_handler+0xc2>
ffffffffc0200be4:	00005717          	auipc	a4,0x5
ffffffffc0200be8:	3d470713          	addi	a4,a4,980 # ffffffffc0205fb8 <commands+0x6f0>
ffffffffc0200bec:	058a                	slli	a1,a1,0x2
ffffffffc0200bee:	95ba                	add	a1,a1,a4
ffffffffc0200bf0:	419c                	lw	a5,0(a1)
ffffffffc0200bf2:	97ba                	add	a5,a5,a4
ffffffffc0200bf4:	8782                	jr	a5
        break;
    case IRQ_S_EXT:
        cprintf("Supervisor external interrupt\n");
        break;
    case IRQ_H_EXT:
        cprintf("Hypervisor external interrupt\n");
ffffffffc0200bf6:	00005517          	auipc	a0,0x5
ffffffffc0200bfa:	36250513          	addi	a0,a0,866 # ffffffffc0205f58 <commands+0x690>
    default:
        cprintf("Unknown interrupt: cause %lu\n", (unsigned long)cause);
        print_trapframe(tf);
        break;
    }
}
ffffffffc0200bfe:	6402                	ld	s0,0(sp)
ffffffffc0200c00:	60a2                	ld	ra,8(sp)
ffffffffc0200c02:	0141                	addi	sp,sp,16
        cprintf("Supervisor software interrupt\n");
ffffffffc0200c04:	d90ff06f          	j	ffffffffc0200194 <cprintf>
        cprintf("Machine external interrupt\n");
ffffffffc0200c08:	00005517          	auipc	a0,0x5
ffffffffc0200c0c:	37050513          	addi	a0,a0,880 # ffffffffc0205f78 <commands+0x6b0>
ffffffffc0200c10:	b7fd                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("User software interrupt\n");
ffffffffc0200c12:	00005517          	auipc	a0,0x5
ffffffffc0200c16:	21e50513          	addi	a0,a0,542 # ffffffffc0205e30 <commands+0x568>
ffffffffc0200c1a:	b7d5                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("Supervisor software interrupt\n");
ffffffffc0200c1c:	00005517          	auipc	a0,0x5
ffffffffc0200c20:	23450513          	addi	a0,a0,564 # ffffffffc0205e50 <commands+0x588>
ffffffffc0200c24:	bfe9                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("Hypervisor software interrupt\n");
ffffffffc0200c26:	00005517          	auipc	a0,0x5
ffffffffc0200c2a:	24a50513          	addi	a0,a0,586 # ffffffffc0205e70 <commands+0x5a8>
ffffffffc0200c2e:	bfc1                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("Machine software interrupt\n");
ffffffffc0200c30:	00005517          	auipc	a0,0x5
ffffffffc0200c34:	26050513          	addi	a0,a0,608 # ffffffffc0205e90 <commands+0x5c8>
ffffffffc0200c38:	b7d9                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("User timer interrupt\n");
ffffffffc0200c3a:	00005517          	auipc	a0,0x5
ffffffffc0200c3e:	27650513          	addi	a0,a0,630 # ffffffffc0205eb0 <commands+0x5e8>
ffffffffc0200c42:	bf75                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        clock_set_next_event();
ffffffffc0200c44:	8efff0ef          	jal	ra,ffffffffc0200532 <clock_set_next_event>
        ticks++;
ffffffffc0200c48:	000aa797          	auipc	a5,0xaa
ffffffffc0200c4c:	ab078793          	addi	a5,a5,-1360 # ffffffffc02aa6f8 <ticks>
ffffffffc0200c50:	6398                	ld	a4,0(a5)
ffffffffc0200c52:	0705                	addi	a4,a4,1
ffffffffc0200c54:	e398                	sd	a4,0(a5)
        if (ticks % TICK_NUM == 0)
ffffffffc0200c56:	639c                	ld	a5,0(a5)
ffffffffc0200c58:	06400713          	li	a4,100
ffffffffc0200c5c:	02e7f7b3          	remu	a5,a5,a4
ffffffffc0200c60:	c7a9                	beqz	a5,ffffffffc0200caa <interrupt_handler+0xda>
}
ffffffffc0200c62:	60a2                	ld	ra,8(sp)
ffffffffc0200c64:	6402                	ld	s0,0(sp)
ffffffffc0200c66:	0141                	addi	sp,sp,16
ffffffffc0200c68:	8082                	ret
        cprintf("Hypervisor timer interrupt\n");
ffffffffc0200c6a:	00005517          	auipc	a0,0x5
ffffffffc0200c6e:	26e50513          	addi	a0,a0,622 # ffffffffc0205ed8 <commands+0x610>
ffffffffc0200c72:	b771                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("Machine timer interrupt\n");
ffffffffc0200c74:	00005517          	auipc	a0,0x5
ffffffffc0200c78:	28450513          	addi	a0,a0,644 # ffffffffc0205ef8 <commands+0x630>
ffffffffc0200c7c:	b749                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("User external interrupt\n");
ffffffffc0200c7e:	00005517          	auipc	a0,0x5
ffffffffc0200c82:	29a50513          	addi	a0,a0,666 # ffffffffc0205f18 <commands+0x650>
ffffffffc0200c86:	bfa5                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
        cprintf("Supervisor external interrupt\n");
ffffffffc0200c88:	00005517          	auipc	a0,0x5
ffffffffc0200c8c:	2b050513          	addi	a0,a0,688 # ffffffffc0205f38 <commands+0x670>
ffffffffc0200c90:	b7bd                	j	ffffffffc0200bfe <interrupt_handler+0x2e>
ffffffffc0200c92:	842a                	mv	s0,a0
        cprintf("Unknown interrupt: cause %lu\n", (unsigned long)cause);
ffffffffc0200c94:	00005517          	auipc	a0,0x5
ffffffffc0200c98:	30450513          	addi	a0,a0,772 # ffffffffc0205f98 <commands+0x6d0>
ffffffffc0200c9c:	cf8ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        print_trapframe(tf);
ffffffffc0200ca0:	8522                	mv	a0,s0
}
ffffffffc0200ca2:	6402                	ld	s0,0(sp)
ffffffffc0200ca4:	60a2                	ld	ra,8(sp)
ffffffffc0200ca6:	0141                	addi	sp,sp,16
        print_trapframe(tf);
ffffffffc0200ca8:	b5d9                	j	ffffffffc0200b6e <print_trapframe>
    cprintf("%d ticks\n", TICK_NUM);
ffffffffc0200caa:	06400593          	li	a1,100
ffffffffc0200cae:	00005517          	auipc	a0,0x5
ffffffffc0200cb2:	21a50513          	addi	a0,a0,538 # ffffffffc0205ec8 <commands+0x600>
ffffffffc0200cb6:	cdeff0ef          	jal	ra,ffffffffc0200194 <cprintf>
            current->need_resched = 1;
ffffffffc0200cba:	000aa797          	auipc	a5,0xaa
ffffffffc0200cbe:	a9e7b783          	ld	a5,-1378(a5) # ffffffffc02aa758 <current>
ffffffffc0200cc2:	4705                	li	a4,1
ffffffffc0200cc4:	ef98                	sd	a4,24(a5)
ffffffffc0200cc6:	bf71                	j	ffffffffc0200c62 <interrupt_handler+0x92>

ffffffffc0200cc8 <exception_handler>:

//lab5 function1 [待分工] update exception_handler
void exception_handler(struct trapframe *tf)
{
    switch (tf->cause)
ffffffffc0200cc8:	11853783          	ld	a5,280(a0)
{
ffffffffc0200ccc:	1141                	addi	sp,sp,-16
ffffffffc0200cce:	e022                	sd	s0,0(sp)
ffffffffc0200cd0:	e406                	sd	ra,8(sp)
ffffffffc0200cd2:	473d                	li	a4,15
ffffffffc0200cd4:	842a                	mv	s0,a0
ffffffffc0200cd6:	0ef76863          	bltu	a4,a5,ffffffffc0200dc6 <exception_handler+0xfe>
ffffffffc0200cda:	00005717          	auipc	a4,0x5
ffffffffc0200cde:	49270713          	addi	a4,a4,1170 # ffffffffc020616c <commands+0x8a4>
ffffffffc0200ce2:	078a                	slli	a5,a5,0x2
ffffffffc0200ce4:	97ba                	add	a5,a5,a4
ffffffffc0200ce6:	439c                	lw	a5,0(a5)
ffffffffc0200ce8:	97ba                	add	a5,a5,a4
ffffffffc0200cea:	8782                	jr	a5
        tf->epc += 4;
        syscall();
        return;

    case CAUSE_MISALIGNED_FETCH:
        cprintf("Instruction address misaligned\n");
ffffffffc0200cec:	00005517          	auipc	a0,0x5
ffffffffc0200cf0:	2fc50513          	addi	a0,a0,764 # ffffffffc0205fe8 <commands+0x720>
ffffffffc0200cf4:	ca0ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cf8:	10043783          	ld	a5,256(s0)
    }

    if (!trap_in_kernel(tf))
    {
        // 用户态访问非法地址等异常：打印现场后杀掉该进程，而不是让内核崩溃
        print_trapframe(tf);
ffffffffc0200cfc:	8522                	mv	a0,s0
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cfe:	1007f793          	andi	a5,a5,256
    if (!trap_in_kernel(tf))
ffffffffc0200d02:	0e079363          	bnez	a5,ffffffffc0200de8 <exception_handler+0x120>
        print_trapframe(tf);
ffffffffc0200d06:	e69ff0ef          	jal	ra,ffffffffc0200b6e <print_trapframe>
        current->flags |= PF_EXITING;
ffffffffc0200d0a:	000aa717          	auipc	a4,0xaa
ffffffffc0200d0e:	a4e73703          	ld	a4,-1458(a4) # ffffffffc02aa758 <current>
ffffffffc0200d12:	0b072783          	lw	a5,176(a4)
    else
    {
        print_trapframe(tf);
        panic("kernel exception: cause = 0x%lx\n", tf->cause);
    }
}
ffffffffc0200d16:	60a2                	ld	ra,8(sp)
ffffffffc0200d18:	6402                	ld	s0,0(sp)
        current->flags |= PF_EXITING;
ffffffffc0200d1a:	0017e793          	ori	a5,a5,1
ffffffffc0200d1e:	0af72823          	sw	a5,176(a4)
}
ffffffffc0200d22:	0141                	addi	sp,sp,16
ffffffffc0200d24:	8082                	ret
        cprintf("Instruction access fault\n");
ffffffffc0200d26:	00005517          	auipc	a0,0x5
ffffffffc0200d2a:	2e250513          	addi	a0,a0,738 # ffffffffc0206008 <commands+0x740>
ffffffffc0200d2e:	c66ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d32:	b7d9                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Illegal instruction\n");
ffffffffc0200d34:	00005517          	auipc	a0,0x5
ffffffffc0200d38:	2f450513          	addi	a0,a0,756 # ffffffffc0206028 <commands+0x760>
ffffffffc0200d3c:	c58ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d40:	bf65                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Breakpoint\n");
ffffffffc0200d42:	00005517          	auipc	a0,0x5
ffffffffc0200d46:	2fe50513          	addi	a0,a0,766 # ffffffffc0206040 <commands+0x778>
ffffffffc0200d4a:	c4aff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d4e:	b76d                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Load address misaligned\n");
ffffffffc0200d50:	00005517          	auipc	a0,0x5
ffffffffc0200d54:	30050513          	addi	a0,a0,768 # ffffffffc0206050 <commands+0x788>
ffffffffc0200d58:	c3cff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d5c:	bf71                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Load access fault\n");
ffffffffc0200d5e:	00005517          	auipc	a0,0x5
ffffffffc0200d62:	31250513          	addi	a0,a0,786 # ffffffffc0206070 <commands+0x7a8>
ffffffffc0200d66:	c2eff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d6a:	b779                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Store/AMO address misaligned\n");
ffffffffc0200d6c:	00005517          	auipc	a0,0x5
ffffffffc0200d70:	31c50513          	addi	a0,a0,796 # ffffffffc0206088 <commands+0x7c0>
ffffffffc0200d74:	c20ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d78:	b741                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Store/AMO access fault\n");
ffffffffc0200d7a:	00005517          	auipc	a0,0x5
ffffffffc0200d7e:	32e50513          	addi	a0,a0,814 # ffffffffc02060a8 <commands+0x7e0>
ffffffffc0200d82:	c12ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200d86:	bf8d                	j	ffffffffc0200cf8 <exception_handler+0x30>
        tf->epc += 4;
ffffffffc0200d88:	10853783          	ld	a5,264(a0)
}
ffffffffc0200d8c:	6402                	ld	s0,0(sp)
ffffffffc0200d8e:	60a2                	ld	ra,8(sp)
        tf->epc += 4;
ffffffffc0200d90:	0791                	addi	a5,a5,4
ffffffffc0200d92:	10f53423          	sd	a5,264(a0)
}
ffffffffc0200d96:	0141                	addi	sp,sp,16
        syscall();
ffffffffc0200d98:	39c0406f          	j	ffffffffc0205134 <syscall>
        cprintf("Instruction page fault\n");
ffffffffc0200d9c:	00005517          	auipc	a0,0x5
ffffffffc0200da0:	32450513          	addi	a0,a0,804 # ffffffffc02060c0 <commands+0x7f8>
ffffffffc0200da4:	bf0ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200da8:	bf81                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Load page fault\n");
ffffffffc0200daa:	00005517          	auipc	a0,0x5
ffffffffc0200dae:	32e50513          	addi	a0,a0,814 # ffffffffc02060d8 <commands+0x810>
ffffffffc0200db2:	be2ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200db6:	b789                	j	ffffffffc0200cf8 <exception_handler+0x30>
        cprintf("Store/AMO page fault\n");
ffffffffc0200db8:	00005517          	auipc	a0,0x5
ffffffffc0200dbc:	33850513          	addi	a0,a0,824 # ffffffffc02060f0 <commands+0x828>
ffffffffc0200dc0:	bd4ff0ef          	jal	ra,ffffffffc0200194 <cprintf>
        break;
ffffffffc0200dc4:	bf15                	j	ffffffffc0200cf8 <exception_handler+0x30>
        print_trapframe(tf);
ffffffffc0200dc6:	8522                	mv	a0,s0
ffffffffc0200dc8:	da7ff0ef          	jal	ra,ffffffffc0200b6e <print_trapframe>
        panic("unhandled exception: cause = 0x%lx\n", tf->cause);
ffffffffc0200dcc:	11843683          	ld	a3,280(s0)
ffffffffc0200dd0:	00005617          	auipc	a2,0x5
ffffffffc0200dd4:	33860613          	addi	a2,a2,824 # ffffffffc0206108 <commands+0x840>
ffffffffc0200dd8:	0cc00593          	li	a1,204
ffffffffc0200ddc:	00005517          	auipc	a0,0x5
ffffffffc0200de0:	35450513          	addi	a0,a0,852 # ffffffffc0206130 <commands+0x868>
ffffffffc0200de4:	e6aff0ef          	jal	ra,ffffffffc020044e <__panic>
        print_trapframe(tf);
ffffffffc0200de8:	d87ff0ef          	jal	ra,ffffffffc0200b6e <print_trapframe>
        panic("kernel exception: cause = 0x%lx\n", tf->cause);
ffffffffc0200dec:	11843683          	ld	a3,280(s0)
ffffffffc0200df0:	00005617          	auipc	a2,0x5
ffffffffc0200df4:	35860613          	addi	a2,a2,856 # ffffffffc0206148 <commands+0x880>
ffffffffc0200df8:	0d800593          	li	a1,216
ffffffffc0200dfc:	00005517          	auipc	a0,0x5
ffffffffc0200e00:	33450513          	addi	a0,a0,820 # ffffffffc0206130 <commands+0x868>
ffffffffc0200e04:	e4aff0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0200e08 <trap>:
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
ffffffffc0200e08:	1101                	addi	sp,sp,-32
ffffffffc0200e0a:	e822                	sd	s0,16(sp)
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
ffffffffc0200e0c:	000aa417          	auipc	s0,0xaa
ffffffffc0200e10:	94c40413          	addi	s0,s0,-1716 # ffffffffc02aa758 <current>
ffffffffc0200e14:	6018                	ld	a4,0(s0)
{
ffffffffc0200e16:	ec06                	sd	ra,24(sp)
ffffffffc0200e18:	e426                	sd	s1,8(sp)
ffffffffc0200e1a:	e04a                	sd	s2,0(sp)
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e1c:	11853683          	ld	a3,280(a0)
    if (current == NULL)
ffffffffc0200e20:	cf1d                	beqz	a4,ffffffffc0200e5e <trap+0x56>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200e22:	10053483          	ld	s1,256(a0)
    {
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
ffffffffc0200e26:	0a073903          	ld	s2,160(a4)
        current->tf = tf;
ffffffffc0200e2a:	f348                	sd	a0,160(a4)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200e2c:	1004f493          	andi	s1,s1,256
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e30:	0206c463          	bltz	a3,ffffffffc0200e58 <trap+0x50>
        exception_handler(tf);
ffffffffc0200e34:	e95ff0ef          	jal	ra,ffffffffc0200cc8 <exception_handler>

        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;
ffffffffc0200e38:	601c                	ld	a5,0(s0)
ffffffffc0200e3a:	0b27b023          	sd	s2,160(a5)
        if (!in_kernel)
ffffffffc0200e3e:	e499                	bnez	s1,ffffffffc0200e4c <trap+0x44>
        {
            if (current->flags & PF_EXITING)
ffffffffc0200e40:	0b07a703          	lw	a4,176(a5)
ffffffffc0200e44:	8b05                	andi	a4,a4,1
ffffffffc0200e46:	e329                	bnez	a4,ffffffffc0200e88 <trap+0x80>
            {
                do_exit(-E_KILLED);
            }
            if (current->need_resched)
ffffffffc0200e48:	6f9c                	ld	a5,24(a5)
ffffffffc0200e4a:	eb85                	bnez	a5,ffffffffc0200e7a <trap+0x72>
            {
                schedule();
            }
        }
    }
}
ffffffffc0200e4c:	60e2                	ld	ra,24(sp)
ffffffffc0200e4e:	6442                	ld	s0,16(sp)
ffffffffc0200e50:	64a2                	ld	s1,8(sp)
ffffffffc0200e52:	6902                	ld	s2,0(sp)
ffffffffc0200e54:	6105                	addi	sp,sp,32
ffffffffc0200e56:	8082                	ret
        interrupt_handler(tf);
ffffffffc0200e58:	d79ff0ef          	jal	ra,ffffffffc0200bd0 <interrupt_handler>
ffffffffc0200e5c:	bff1                	j	ffffffffc0200e38 <trap+0x30>
    if ((intptr_t)tf->cause < 0)
ffffffffc0200e5e:	0006c863          	bltz	a3,ffffffffc0200e6e <trap+0x66>
}
ffffffffc0200e62:	6442                	ld	s0,16(sp)
ffffffffc0200e64:	60e2                	ld	ra,24(sp)
ffffffffc0200e66:	64a2                	ld	s1,8(sp)
ffffffffc0200e68:	6902                	ld	s2,0(sp)
ffffffffc0200e6a:	6105                	addi	sp,sp,32
        exception_handler(tf);
ffffffffc0200e6c:	bdb1                	j	ffffffffc0200cc8 <exception_handler>
}
ffffffffc0200e6e:	6442                	ld	s0,16(sp)
ffffffffc0200e70:	60e2                	ld	ra,24(sp)
ffffffffc0200e72:	64a2                	ld	s1,8(sp)
ffffffffc0200e74:	6902                	ld	s2,0(sp)
ffffffffc0200e76:	6105                	addi	sp,sp,32
        interrupt_handler(tf);
ffffffffc0200e78:	bba1                	j	ffffffffc0200bd0 <interrupt_handler>
}
ffffffffc0200e7a:	6442                	ld	s0,16(sp)
ffffffffc0200e7c:	60e2                	ld	ra,24(sp)
ffffffffc0200e7e:	64a2                	ld	s1,8(sp)
ffffffffc0200e80:	6902                	ld	s2,0(sp)
ffffffffc0200e82:	6105                	addi	sp,sp,32
                schedule();
ffffffffc0200e84:	1c00406f          	j	ffffffffc0205044 <schedule>
                do_exit(-E_KILLED);
ffffffffc0200e88:	555d                	li	a0,-9
ffffffffc0200e8a:	28b030ef          	jal	ra,ffffffffc0204914 <do_exit>
            if (current->need_resched)
ffffffffc0200e8e:	601c                	ld	a5,0(s0)
ffffffffc0200e90:	bf65                	j	ffffffffc0200e48 <trap+0x40>
	...

ffffffffc0200e94 <__alltraps>:
    LOAD x2, 2*REGBYTES(sp)
    .endm

    .globl __alltraps
__alltraps:
    SAVE_ALL
ffffffffc0200e94:	14011173          	csrrw	sp,sscratch,sp
ffffffffc0200e98:	00011463          	bnez	sp,ffffffffc0200ea0 <__alltraps+0xc>
ffffffffc0200e9c:	14002173          	csrr	sp,sscratch
ffffffffc0200ea0:	712d                	addi	sp,sp,-288
ffffffffc0200ea2:	e002                	sd	zero,0(sp)
ffffffffc0200ea4:	e406                	sd	ra,8(sp)
ffffffffc0200ea6:	ec0e                	sd	gp,24(sp)
ffffffffc0200ea8:	f012                	sd	tp,32(sp)
ffffffffc0200eaa:	f416                	sd	t0,40(sp)
ffffffffc0200eac:	f81a                	sd	t1,48(sp)
ffffffffc0200eae:	fc1e                	sd	t2,56(sp)
ffffffffc0200eb0:	e0a2                	sd	s0,64(sp)
ffffffffc0200eb2:	e4a6                	sd	s1,72(sp)
ffffffffc0200eb4:	e8aa                	sd	a0,80(sp)
ffffffffc0200eb6:	ecae                	sd	a1,88(sp)
ffffffffc0200eb8:	f0b2                	sd	a2,96(sp)
ffffffffc0200eba:	f4b6                	sd	a3,104(sp)
ffffffffc0200ebc:	f8ba                	sd	a4,112(sp)
ffffffffc0200ebe:	fcbe                	sd	a5,120(sp)
ffffffffc0200ec0:	e142                	sd	a6,128(sp)
ffffffffc0200ec2:	e546                	sd	a7,136(sp)
ffffffffc0200ec4:	e94a                	sd	s2,144(sp)
ffffffffc0200ec6:	ed4e                	sd	s3,152(sp)
ffffffffc0200ec8:	f152                	sd	s4,160(sp)
ffffffffc0200eca:	f556                	sd	s5,168(sp)
ffffffffc0200ecc:	f95a                	sd	s6,176(sp)
ffffffffc0200ece:	fd5e                	sd	s7,184(sp)
ffffffffc0200ed0:	e1e2                	sd	s8,192(sp)
ffffffffc0200ed2:	e5e6                	sd	s9,200(sp)
ffffffffc0200ed4:	e9ea                	sd	s10,208(sp)
ffffffffc0200ed6:	edee                	sd	s11,216(sp)
ffffffffc0200ed8:	f1f2                	sd	t3,224(sp)
ffffffffc0200eda:	f5f6                	sd	t4,232(sp)
ffffffffc0200edc:	f9fa                	sd	t5,240(sp)
ffffffffc0200ede:	fdfe                	sd	t6,248(sp)
ffffffffc0200ee0:	14001473          	csrrw	s0,sscratch,zero
ffffffffc0200ee4:	100024f3          	csrr	s1,sstatus
ffffffffc0200ee8:	14102973          	csrr	s2,sepc
ffffffffc0200eec:	143029f3          	csrr	s3,stval
ffffffffc0200ef0:	14202a73          	csrr	s4,scause
ffffffffc0200ef4:	e822                	sd	s0,16(sp)
ffffffffc0200ef6:	e226                	sd	s1,256(sp)
ffffffffc0200ef8:	e64a                	sd	s2,264(sp)
ffffffffc0200efa:	ea4e                	sd	s3,272(sp)
ffffffffc0200efc:	ee52                	sd	s4,280(sp)

    #lab3:填写你在lab3中实现的代码
    #lab3 function1 2512075
    move  a0, sp
ffffffffc0200efe:	850a                	mv	a0,sp
    jal trap
ffffffffc0200f00:	f09ff0ef          	jal	ra,ffffffffc0200e08 <trap>

ffffffffc0200f04 <__trapret>:
    # sp should be the same as before "jal trap"

    .globl __trapret
__trapret:
    RESTORE_ALL
ffffffffc0200f04:	6492                	ld	s1,256(sp)
ffffffffc0200f06:	6932                	ld	s2,264(sp)
ffffffffc0200f08:	1004f413          	andi	s0,s1,256
ffffffffc0200f0c:	e401                	bnez	s0,ffffffffc0200f14 <__trapret+0x10>
ffffffffc0200f0e:	1200                	addi	s0,sp,288
ffffffffc0200f10:	14041073          	csrw	sscratch,s0
ffffffffc0200f14:	10049073          	csrw	sstatus,s1
ffffffffc0200f18:	14191073          	csrw	sepc,s2
ffffffffc0200f1c:	60a2                	ld	ra,8(sp)
ffffffffc0200f1e:	61e2                	ld	gp,24(sp)
ffffffffc0200f20:	7202                	ld	tp,32(sp)
ffffffffc0200f22:	72a2                	ld	t0,40(sp)
ffffffffc0200f24:	7342                	ld	t1,48(sp)
ffffffffc0200f26:	73e2                	ld	t2,56(sp)
ffffffffc0200f28:	6406                	ld	s0,64(sp)
ffffffffc0200f2a:	64a6                	ld	s1,72(sp)
ffffffffc0200f2c:	6546                	ld	a0,80(sp)
ffffffffc0200f2e:	65e6                	ld	a1,88(sp)
ffffffffc0200f30:	7606                	ld	a2,96(sp)
ffffffffc0200f32:	76a6                	ld	a3,104(sp)
ffffffffc0200f34:	7746                	ld	a4,112(sp)
ffffffffc0200f36:	77e6                	ld	a5,120(sp)
ffffffffc0200f38:	680a                	ld	a6,128(sp)
ffffffffc0200f3a:	68aa                	ld	a7,136(sp)
ffffffffc0200f3c:	694a                	ld	s2,144(sp)
ffffffffc0200f3e:	69ea                	ld	s3,152(sp)
ffffffffc0200f40:	7a0a                	ld	s4,160(sp)
ffffffffc0200f42:	7aaa                	ld	s5,168(sp)
ffffffffc0200f44:	7b4a                	ld	s6,176(sp)
ffffffffc0200f46:	7bea                	ld	s7,184(sp)
ffffffffc0200f48:	6c0e                	ld	s8,192(sp)
ffffffffc0200f4a:	6cae                	ld	s9,200(sp)
ffffffffc0200f4c:	6d4e                	ld	s10,208(sp)
ffffffffc0200f4e:	6dee                	ld	s11,216(sp)
ffffffffc0200f50:	7e0e                	ld	t3,224(sp)
ffffffffc0200f52:	7eae                	ld	t4,232(sp)
ffffffffc0200f54:	7f4e                	ld	t5,240(sp)
ffffffffc0200f56:	7fee                	ld	t6,248(sp)
ffffffffc0200f58:	6142                	ld	sp,16(sp)
    # return from supervisor call
    sret
ffffffffc0200f5a:	10200073          	sret

ffffffffc0200f5e <forkrets>:
 
    .globl forkrets
forkrets:
    # set stack to this new process's trapframe
    move sp, a0
ffffffffc0200f5e:	812a                	mv	sp,a0
    j __trapret
ffffffffc0200f60:	b755                	j	ffffffffc0200f04 <__trapret>

ffffffffc0200f62 <default_init>:
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc0200f62:	000a5797          	auipc	a5,0xa5
ffffffffc0200f66:	76678793          	addi	a5,a5,1894 # ffffffffc02a66c8 <free_area>
ffffffffc0200f6a:	e79c                	sd	a5,8(a5)
ffffffffc0200f6c:	e39c                	sd	a5,0(a5)

static void
default_init(void)
{
    list_init(&free_list);
    nr_free = 0;
ffffffffc0200f6e:	0007a823          	sw	zero,16(a5)
}
ffffffffc0200f72:	8082                	ret

ffffffffc0200f74 <default_nr_free_pages>:

static size_t
default_nr_free_pages(void)
{
    return nr_free;
}
ffffffffc0200f74:	000a5517          	auipc	a0,0xa5
ffffffffc0200f78:	76456503          	lwu	a0,1892(a0) # ffffffffc02a66d8 <free_area+0x10>
ffffffffc0200f7c:	8082                	ret

ffffffffc0200f7e <default_check>:

// below code is used to check the first fit allocation algorithm (your EXERCISE 1)
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
default_check(void)
{
ffffffffc0200f7e:	715d                	addi	sp,sp,-80
ffffffffc0200f80:	e0a2                	sd	s0,64(sp)
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc0200f82:	000a5417          	auipc	s0,0xa5
ffffffffc0200f86:	74640413          	addi	s0,s0,1862 # ffffffffc02a66c8 <free_area>
ffffffffc0200f8a:	641c                	ld	a5,8(s0)
ffffffffc0200f8c:	e486                	sd	ra,72(sp)
ffffffffc0200f8e:	fc26                	sd	s1,56(sp)
ffffffffc0200f90:	f84a                	sd	s2,48(sp)
ffffffffc0200f92:	f44e                	sd	s3,40(sp)
ffffffffc0200f94:	f052                	sd	s4,32(sp)
ffffffffc0200f96:	ec56                	sd	s5,24(sp)
ffffffffc0200f98:	e85a                	sd	s6,16(sp)
ffffffffc0200f9a:	e45e                	sd	s7,8(sp)
ffffffffc0200f9c:	e062                	sd	s8,0(sp)
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0200f9e:	2a878d63          	beq	a5,s0,ffffffffc0201258 <default_check+0x2da>
    int count = 0, total = 0;
ffffffffc0200fa2:	4481                	li	s1,0
ffffffffc0200fa4:	4901                	li	s2,0
 * test_bit - Determine whether a bit is set
 * @nr:     the bit to test
 * @addr:   the address to count from
 * */
static inline bool test_bit(int nr, volatile void *addr) {
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0200fa6:	ff07b703          	ld	a4,-16(a5)
    {
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc0200faa:	8b09                	andi	a4,a4,2
ffffffffc0200fac:	2a070a63          	beqz	a4,ffffffffc0201260 <default_check+0x2e2>
        count++, total += p->property;
ffffffffc0200fb0:	ff87a703          	lw	a4,-8(a5)
ffffffffc0200fb4:	679c                	ld	a5,8(a5)
ffffffffc0200fb6:	2905                	addiw	s2,s2,1
ffffffffc0200fb8:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0200fba:	fe8796e3          	bne	a5,s0,ffffffffc0200fa6 <default_check+0x28>
    }
    assert(total == nr_free_pages());
ffffffffc0200fbe:	89a6                	mv	s3,s1
ffffffffc0200fc0:	6eb000ef          	jal	ra,ffffffffc0201eaa <nr_free_pages>
ffffffffc0200fc4:	6f351e63          	bne	a0,s3,ffffffffc02016c0 <default_check+0x742>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200fc8:	4505                	li	a0,1
ffffffffc0200fca:	663000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0200fce:	8aaa                	mv	s5,a0
ffffffffc0200fd0:	42050863          	beqz	a0,ffffffffc0201400 <default_check+0x482>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200fd4:	4505                	li	a0,1
ffffffffc0200fd6:	657000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0200fda:	89aa                	mv	s3,a0
ffffffffc0200fdc:	70050263          	beqz	a0,ffffffffc02016e0 <default_check+0x762>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200fe0:	4505                	li	a0,1
ffffffffc0200fe2:	64b000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0200fe6:	8a2a                	mv	s4,a0
ffffffffc0200fe8:	48050c63          	beqz	a0,ffffffffc0201480 <default_check+0x502>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200fec:	293a8a63          	beq	s5,s3,ffffffffc0201280 <default_check+0x302>
ffffffffc0200ff0:	28aa8863          	beq	s5,a0,ffffffffc0201280 <default_check+0x302>
ffffffffc0200ff4:	28a98663          	beq	s3,a0,ffffffffc0201280 <default_check+0x302>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200ff8:	000aa783          	lw	a5,0(s5)
ffffffffc0200ffc:	2a079263          	bnez	a5,ffffffffc02012a0 <default_check+0x322>
ffffffffc0201000:	0009a783          	lw	a5,0(s3)
ffffffffc0201004:	28079e63          	bnez	a5,ffffffffc02012a0 <default_check+0x322>
ffffffffc0201008:	411c                	lw	a5,0(a0)
ffffffffc020100a:	28079b63          	bnez	a5,ffffffffc02012a0 <default_check+0x322>
extern uint_t va_pa_offset;

static inline ppn_t
page2ppn(struct Page *page)
{
    return page - pages + nbase;
ffffffffc020100e:	000a9797          	auipc	a5,0xa9
ffffffffc0201012:	72a7b783          	ld	a5,1834(a5) # ffffffffc02aa738 <pages>
ffffffffc0201016:	40fa8733          	sub	a4,s5,a5
ffffffffc020101a:	00006617          	auipc	a2,0x6
ffffffffc020101e:	69e63603          	ld	a2,1694(a2) # ffffffffc02076b8 <nbase>
ffffffffc0201022:	8719                	srai	a4,a4,0x6
ffffffffc0201024:	9732                	add	a4,a4,a2
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0201026:	000a9697          	auipc	a3,0xa9
ffffffffc020102a:	70a6b683          	ld	a3,1802(a3) # ffffffffc02aa730 <npage>
ffffffffc020102e:	06b2                	slli	a3,a3,0xc
}

static inline uintptr_t
page2pa(struct Page *page)
{
    return page2ppn(page) << PGSHIFT;
ffffffffc0201030:	0732                	slli	a4,a4,0xc
ffffffffc0201032:	28d77763          	bgeu	a4,a3,ffffffffc02012c0 <default_check+0x342>
    return page - pages + nbase;
ffffffffc0201036:	40f98733          	sub	a4,s3,a5
ffffffffc020103a:	8719                	srai	a4,a4,0x6
ffffffffc020103c:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc020103e:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0201040:	4cd77063          	bgeu	a4,a3,ffffffffc0201500 <default_check+0x582>
    return page - pages + nbase;
ffffffffc0201044:	40f507b3          	sub	a5,a0,a5
ffffffffc0201048:	8799                	srai	a5,a5,0x6
ffffffffc020104a:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc020104c:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc020104e:	30d7f963          	bgeu	a5,a3,ffffffffc0201360 <default_check+0x3e2>
    assert(alloc_page() == NULL);
ffffffffc0201052:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0201054:	00043c03          	ld	s8,0(s0)
ffffffffc0201058:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc020105c:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc0201060:	e400                	sd	s0,8(s0)
ffffffffc0201062:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc0201064:	000a5797          	auipc	a5,0xa5
ffffffffc0201068:	6607aa23          	sw	zero,1652(a5) # ffffffffc02a66d8 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc020106c:	5c1000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201070:	2c051863          	bnez	a0,ffffffffc0201340 <default_check+0x3c2>
    free_page(p0);
ffffffffc0201074:	4585                	li	a1,1
ffffffffc0201076:	8556                	mv	a0,s5
ffffffffc0201078:	5f3000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_page(p1);
ffffffffc020107c:	4585                	li	a1,1
ffffffffc020107e:	854e                	mv	a0,s3
ffffffffc0201080:	5eb000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_page(p2);
ffffffffc0201084:	4585                	li	a1,1
ffffffffc0201086:	8552                	mv	a0,s4
ffffffffc0201088:	5e3000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    assert(nr_free == 3);
ffffffffc020108c:	4818                	lw	a4,16(s0)
ffffffffc020108e:	478d                	li	a5,3
ffffffffc0201090:	28f71863          	bne	a4,a5,ffffffffc0201320 <default_check+0x3a2>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0201094:	4505                	li	a0,1
ffffffffc0201096:	597000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc020109a:	89aa                	mv	s3,a0
ffffffffc020109c:	26050263          	beqz	a0,ffffffffc0201300 <default_check+0x382>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02010a0:	4505                	li	a0,1
ffffffffc02010a2:	58b000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02010a6:	8aaa                	mv	s5,a0
ffffffffc02010a8:	3a050c63          	beqz	a0,ffffffffc0201460 <default_check+0x4e2>
    assert((p2 = alloc_page()) != NULL);
ffffffffc02010ac:	4505                	li	a0,1
ffffffffc02010ae:	57f000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02010b2:	8a2a                	mv	s4,a0
ffffffffc02010b4:	38050663          	beqz	a0,ffffffffc0201440 <default_check+0x4c2>
    assert(alloc_page() == NULL);
ffffffffc02010b8:	4505                	li	a0,1
ffffffffc02010ba:	573000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02010be:	36051163          	bnez	a0,ffffffffc0201420 <default_check+0x4a2>
    free_page(p0);
ffffffffc02010c2:	4585                	li	a1,1
ffffffffc02010c4:	854e                	mv	a0,s3
ffffffffc02010c6:	5a5000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    assert(!list_empty(&free_list));
ffffffffc02010ca:	641c                	ld	a5,8(s0)
ffffffffc02010cc:	20878a63          	beq	a5,s0,ffffffffc02012e0 <default_check+0x362>
    assert((p = alloc_page()) == p0);
ffffffffc02010d0:	4505                	li	a0,1
ffffffffc02010d2:	55b000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02010d6:	30a99563          	bne	s3,a0,ffffffffc02013e0 <default_check+0x462>
    assert(alloc_page() == NULL);
ffffffffc02010da:	4505                	li	a0,1
ffffffffc02010dc:	551000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02010e0:	2e051063          	bnez	a0,ffffffffc02013c0 <default_check+0x442>
    assert(nr_free == 0);
ffffffffc02010e4:	481c                	lw	a5,16(s0)
ffffffffc02010e6:	2a079d63          	bnez	a5,ffffffffc02013a0 <default_check+0x422>
    free_page(p);
ffffffffc02010ea:	854e                	mv	a0,s3
ffffffffc02010ec:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc02010ee:	01843023          	sd	s8,0(s0)
ffffffffc02010f2:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc02010f6:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc02010fa:	571000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_page(p1);
ffffffffc02010fe:	4585                	li	a1,1
ffffffffc0201100:	8556                	mv	a0,s5
ffffffffc0201102:	569000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_page(p2);
ffffffffc0201106:	4585                	li	a1,1
ffffffffc0201108:	8552                	mv	a0,s4
ffffffffc020110a:	561000ef          	jal	ra,ffffffffc0201e6a <free_pages>

    basic_check();

    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc020110e:	4515                	li	a0,5
ffffffffc0201110:	51d000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201114:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc0201116:	26050563          	beqz	a0,ffffffffc0201380 <default_check+0x402>
ffffffffc020111a:	651c                	ld	a5,8(a0)
ffffffffc020111c:	8385                	srli	a5,a5,0x1
ffffffffc020111e:	8b85                	andi	a5,a5,1
    assert(!PageProperty(p0));
ffffffffc0201120:	54079063          	bnez	a5,ffffffffc0201660 <default_check+0x6e2>

    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc0201124:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0201126:	00043b03          	ld	s6,0(s0)
ffffffffc020112a:	00843a83          	ld	s5,8(s0)
ffffffffc020112e:	e000                	sd	s0,0(s0)
ffffffffc0201130:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc0201132:	4fb000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201136:	50051563          	bnez	a0,ffffffffc0201640 <default_check+0x6c2>

    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    free_pages(p0 + 2, 3);
ffffffffc020113a:	08098a13          	addi	s4,s3,128
ffffffffc020113e:	8552                	mv	a0,s4
ffffffffc0201140:	458d                	li	a1,3
    unsigned int nr_free_store = nr_free;
ffffffffc0201142:	01042b83          	lw	s7,16(s0)
    nr_free = 0;
ffffffffc0201146:	000a5797          	auipc	a5,0xa5
ffffffffc020114a:	5807a923          	sw	zero,1426(a5) # ffffffffc02a66d8 <free_area+0x10>
    free_pages(p0 + 2, 3);
ffffffffc020114e:	51d000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc0201152:	4511                	li	a0,4
ffffffffc0201154:	4d9000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201158:	4c051463          	bnez	a0,ffffffffc0201620 <default_check+0x6a2>
ffffffffc020115c:	0889b783          	ld	a5,136(s3)
ffffffffc0201160:	8385                	srli	a5,a5,0x1
ffffffffc0201162:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc0201164:	48078e63          	beqz	a5,ffffffffc0201600 <default_check+0x682>
ffffffffc0201168:	0909a703          	lw	a4,144(s3)
ffffffffc020116c:	478d                	li	a5,3
ffffffffc020116e:	48f71963          	bne	a4,a5,ffffffffc0201600 <default_check+0x682>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc0201172:	450d                	li	a0,3
ffffffffc0201174:	4b9000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201178:	8c2a                	mv	s8,a0
ffffffffc020117a:	46050363          	beqz	a0,ffffffffc02015e0 <default_check+0x662>
    assert(alloc_page() == NULL);
ffffffffc020117e:	4505                	li	a0,1
ffffffffc0201180:	4ad000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201184:	42051e63          	bnez	a0,ffffffffc02015c0 <default_check+0x642>
    assert(p0 + 2 == p1);
ffffffffc0201188:	418a1c63          	bne	s4,s8,ffffffffc02015a0 <default_check+0x622>

    p2 = p0 + 1;
    free_page(p0);
ffffffffc020118c:	4585                	li	a1,1
ffffffffc020118e:	854e                	mv	a0,s3
ffffffffc0201190:	4db000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_pages(p1, 3);
ffffffffc0201194:	458d                	li	a1,3
ffffffffc0201196:	8552                	mv	a0,s4
ffffffffc0201198:	4d3000ef          	jal	ra,ffffffffc0201e6a <free_pages>
ffffffffc020119c:	0089b783          	ld	a5,8(s3)
    p2 = p0 + 1;
ffffffffc02011a0:	04098c13          	addi	s8,s3,64
ffffffffc02011a4:	8385                	srli	a5,a5,0x1
ffffffffc02011a6:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc02011a8:	3c078c63          	beqz	a5,ffffffffc0201580 <default_check+0x602>
ffffffffc02011ac:	0109a703          	lw	a4,16(s3)
ffffffffc02011b0:	4785                	li	a5,1
ffffffffc02011b2:	3cf71763          	bne	a4,a5,ffffffffc0201580 <default_check+0x602>
ffffffffc02011b6:	008a3783          	ld	a5,8(s4)
ffffffffc02011ba:	8385                	srli	a5,a5,0x1
ffffffffc02011bc:	8b85                	andi	a5,a5,1
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc02011be:	3a078163          	beqz	a5,ffffffffc0201560 <default_check+0x5e2>
ffffffffc02011c2:	010a2703          	lw	a4,16(s4)
ffffffffc02011c6:	478d                	li	a5,3
ffffffffc02011c8:	38f71c63          	bne	a4,a5,ffffffffc0201560 <default_check+0x5e2>

    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc02011cc:	4505                	li	a0,1
ffffffffc02011ce:	45f000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02011d2:	36a99763          	bne	s3,a0,ffffffffc0201540 <default_check+0x5c2>
    free_page(p0);
ffffffffc02011d6:	4585                	li	a1,1
ffffffffc02011d8:	493000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02011dc:	4509                	li	a0,2
ffffffffc02011de:	44f000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02011e2:	32aa1f63          	bne	s4,a0,ffffffffc0201520 <default_check+0x5a2>

    free_pages(p0, 2);
ffffffffc02011e6:	4589                	li	a1,2
ffffffffc02011e8:	483000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    free_page(p2);
ffffffffc02011ec:	4585                	li	a1,1
ffffffffc02011ee:	8562                	mv	a0,s8
ffffffffc02011f0:	47b000ef          	jal	ra,ffffffffc0201e6a <free_pages>

    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc02011f4:	4515                	li	a0,5
ffffffffc02011f6:	437000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc02011fa:	89aa                	mv	s3,a0
ffffffffc02011fc:	48050263          	beqz	a0,ffffffffc0201680 <default_check+0x702>
    assert(alloc_page() == NULL);
ffffffffc0201200:	4505                	li	a0,1
ffffffffc0201202:	42b000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0201206:	2c051d63          	bnez	a0,ffffffffc02014e0 <default_check+0x562>

    assert(nr_free == 0);
ffffffffc020120a:	481c                	lw	a5,16(s0)
ffffffffc020120c:	2a079a63          	bnez	a5,ffffffffc02014c0 <default_check+0x542>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc0201210:	4595                	li	a1,5
ffffffffc0201212:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc0201214:	01742823          	sw	s7,16(s0)
    free_list = free_list_store;
ffffffffc0201218:	01643023          	sd	s6,0(s0)
ffffffffc020121c:	01543423          	sd	s5,8(s0)
    free_pages(p0, 5);
ffffffffc0201220:	44b000ef          	jal	ra,ffffffffc0201e6a <free_pages>
    return listelm->next;
ffffffffc0201224:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0201226:	00878963          	beq	a5,s0,ffffffffc0201238 <default_check+0x2ba>
    {
        struct Page *p = le2page(le, page_link);
        count--, total -= p->property;
ffffffffc020122a:	ff87a703          	lw	a4,-8(a5)
ffffffffc020122e:	679c                	ld	a5,8(a5)
ffffffffc0201230:	397d                	addiw	s2,s2,-1
ffffffffc0201232:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0201234:	fe879be3          	bne	a5,s0,ffffffffc020122a <default_check+0x2ac>
    }
    assert(count == 0);
ffffffffc0201238:	26091463          	bnez	s2,ffffffffc02014a0 <default_check+0x522>
    assert(total == 0);
ffffffffc020123c:	46049263          	bnez	s1,ffffffffc02016a0 <default_check+0x722>
}
ffffffffc0201240:	60a6                	ld	ra,72(sp)
ffffffffc0201242:	6406                	ld	s0,64(sp)
ffffffffc0201244:	74e2                	ld	s1,56(sp)
ffffffffc0201246:	7942                	ld	s2,48(sp)
ffffffffc0201248:	79a2                	ld	s3,40(sp)
ffffffffc020124a:	7a02                	ld	s4,32(sp)
ffffffffc020124c:	6ae2                	ld	s5,24(sp)
ffffffffc020124e:	6b42                	ld	s6,16(sp)
ffffffffc0201250:	6ba2                	ld	s7,8(sp)
ffffffffc0201252:	6c02                	ld	s8,0(sp)
ffffffffc0201254:	6161                	addi	sp,sp,80
ffffffffc0201256:	8082                	ret
    while ((le = list_next(le)) != &free_list)
ffffffffc0201258:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc020125a:	4481                	li	s1,0
ffffffffc020125c:	4901                	li	s2,0
ffffffffc020125e:	b38d                	j	ffffffffc0200fc0 <default_check+0x42>
        assert(PageProperty(p));
ffffffffc0201260:	00005697          	auipc	a3,0x5
ffffffffc0201264:	f5068693          	addi	a3,a3,-176 # ffffffffc02061b0 <commands+0x8e8>
ffffffffc0201268:	00005617          	auipc	a2,0x5
ffffffffc020126c:	f5860613          	addi	a2,a2,-168 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201270:	0e200593          	li	a1,226
ffffffffc0201274:	00005517          	auipc	a0,0x5
ffffffffc0201278:	f6450513          	addi	a0,a0,-156 # ffffffffc02061d8 <commands+0x910>
ffffffffc020127c:	9d2ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0201280:	00005697          	auipc	a3,0x5
ffffffffc0201284:	ff068693          	addi	a3,a3,-16 # ffffffffc0206270 <commands+0x9a8>
ffffffffc0201288:	00005617          	auipc	a2,0x5
ffffffffc020128c:	f3860613          	addi	a2,a2,-200 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201290:	0ad00593          	li	a1,173
ffffffffc0201294:	00005517          	auipc	a0,0x5
ffffffffc0201298:	f4450513          	addi	a0,a0,-188 # ffffffffc02061d8 <commands+0x910>
ffffffffc020129c:	9b2ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc02012a0:	00005697          	auipc	a3,0x5
ffffffffc02012a4:	ff868693          	addi	a3,a3,-8 # ffffffffc0206298 <commands+0x9d0>
ffffffffc02012a8:	00005617          	auipc	a2,0x5
ffffffffc02012ac:	f1860613          	addi	a2,a2,-232 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02012b0:	0ae00593          	li	a1,174
ffffffffc02012b4:	00005517          	auipc	a0,0x5
ffffffffc02012b8:	f2450513          	addi	a0,a0,-220 # ffffffffc02061d8 <commands+0x910>
ffffffffc02012bc:	992ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc02012c0:	00005697          	auipc	a3,0x5
ffffffffc02012c4:	01868693          	addi	a3,a3,24 # ffffffffc02062d8 <commands+0xa10>
ffffffffc02012c8:	00005617          	auipc	a2,0x5
ffffffffc02012cc:	ef860613          	addi	a2,a2,-264 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02012d0:	0b000593          	li	a1,176
ffffffffc02012d4:	00005517          	auipc	a0,0x5
ffffffffc02012d8:	f0450513          	addi	a0,a0,-252 # ffffffffc02061d8 <commands+0x910>
ffffffffc02012dc:	972ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(!list_empty(&free_list));
ffffffffc02012e0:	00005697          	auipc	a3,0x5
ffffffffc02012e4:	08068693          	addi	a3,a3,128 # ffffffffc0206360 <commands+0xa98>
ffffffffc02012e8:	00005617          	auipc	a2,0x5
ffffffffc02012ec:	ed860613          	addi	a2,a2,-296 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02012f0:	0c900593          	li	a1,201
ffffffffc02012f4:	00005517          	auipc	a0,0x5
ffffffffc02012f8:	ee450513          	addi	a0,a0,-284 # ffffffffc02061d8 <commands+0x910>
ffffffffc02012fc:	952ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0201300:	00005697          	auipc	a3,0x5
ffffffffc0201304:	f1068693          	addi	a3,a3,-240 # ffffffffc0206210 <commands+0x948>
ffffffffc0201308:	00005617          	auipc	a2,0x5
ffffffffc020130c:	eb860613          	addi	a2,a2,-328 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201310:	0c200593          	li	a1,194
ffffffffc0201314:	00005517          	auipc	a0,0x5
ffffffffc0201318:	ec450513          	addi	a0,a0,-316 # ffffffffc02061d8 <commands+0x910>
ffffffffc020131c:	932ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(nr_free == 3);
ffffffffc0201320:	00005697          	auipc	a3,0x5
ffffffffc0201324:	03068693          	addi	a3,a3,48 # ffffffffc0206350 <commands+0xa88>
ffffffffc0201328:	00005617          	auipc	a2,0x5
ffffffffc020132c:	e9860613          	addi	a2,a2,-360 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201330:	0c000593          	li	a1,192
ffffffffc0201334:	00005517          	auipc	a0,0x5
ffffffffc0201338:	ea450513          	addi	a0,a0,-348 # ffffffffc02061d8 <commands+0x910>
ffffffffc020133c:	912ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201340:	00005697          	auipc	a3,0x5
ffffffffc0201344:	ff868693          	addi	a3,a3,-8 # ffffffffc0206338 <commands+0xa70>
ffffffffc0201348:	00005617          	auipc	a2,0x5
ffffffffc020134c:	e7860613          	addi	a2,a2,-392 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201350:	0bb00593          	li	a1,187
ffffffffc0201354:	00005517          	auipc	a0,0x5
ffffffffc0201358:	e8450513          	addi	a0,a0,-380 # ffffffffc02061d8 <commands+0x910>
ffffffffc020135c:	8f2ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0201360:	00005697          	auipc	a3,0x5
ffffffffc0201364:	fb868693          	addi	a3,a3,-72 # ffffffffc0206318 <commands+0xa50>
ffffffffc0201368:	00005617          	auipc	a2,0x5
ffffffffc020136c:	e5860613          	addi	a2,a2,-424 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201370:	0b200593          	li	a1,178
ffffffffc0201374:	00005517          	auipc	a0,0x5
ffffffffc0201378:	e6450513          	addi	a0,a0,-412 # ffffffffc02061d8 <commands+0x910>
ffffffffc020137c:	8d2ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(p0 != NULL);
ffffffffc0201380:	00005697          	auipc	a3,0x5
ffffffffc0201384:	02868693          	addi	a3,a3,40 # ffffffffc02063a8 <commands+0xae0>
ffffffffc0201388:	00005617          	auipc	a2,0x5
ffffffffc020138c:	e3860613          	addi	a2,a2,-456 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201390:	0ea00593          	li	a1,234
ffffffffc0201394:	00005517          	auipc	a0,0x5
ffffffffc0201398:	e4450513          	addi	a0,a0,-444 # ffffffffc02061d8 <commands+0x910>
ffffffffc020139c:	8b2ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(nr_free == 0);
ffffffffc02013a0:	00005697          	auipc	a3,0x5
ffffffffc02013a4:	ff868693          	addi	a3,a3,-8 # ffffffffc0206398 <commands+0xad0>
ffffffffc02013a8:	00005617          	auipc	a2,0x5
ffffffffc02013ac:	e1860613          	addi	a2,a2,-488 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02013b0:	0cf00593          	li	a1,207
ffffffffc02013b4:	00005517          	auipc	a0,0x5
ffffffffc02013b8:	e2450513          	addi	a0,a0,-476 # ffffffffc02061d8 <commands+0x910>
ffffffffc02013bc:	892ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02013c0:	00005697          	auipc	a3,0x5
ffffffffc02013c4:	f7868693          	addi	a3,a3,-136 # ffffffffc0206338 <commands+0xa70>
ffffffffc02013c8:	00005617          	auipc	a2,0x5
ffffffffc02013cc:	df860613          	addi	a2,a2,-520 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02013d0:	0cd00593          	li	a1,205
ffffffffc02013d4:	00005517          	auipc	a0,0x5
ffffffffc02013d8:	e0450513          	addi	a0,a0,-508 # ffffffffc02061d8 <commands+0x910>
ffffffffc02013dc:	872ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc02013e0:	00005697          	auipc	a3,0x5
ffffffffc02013e4:	f9868693          	addi	a3,a3,-104 # ffffffffc0206378 <commands+0xab0>
ffffffffc02013e8:	00005617          	auipc	a2,0x5
ffffffffc02013ec:	dd860613          	addi	a2,a2,-552 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02013f0:	0cc00593          	li	a1,204
ffffffffc02013f4:	00005517          	auipc	a0,0x5
ffffffffc02013f8:	de450513          	addi	a0,a0,-540 # ffffffffc02061d8 <commands+0x910>
ffffffffc02013fc:	852ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0201400:	00005697          	auipc	a3,0x5
ffffffffc0201404:	e1068693          	addi	a3,a3,-496 # ffffffffc0206210 <commands+0x948>
ffffffffc0201408:	00005617          	auipc	a2,0x5
ffffffffc020140c:	db860613          	addi	a2,a2,-584 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201410:	0a900593          	li	a1,169
ffffffffc0201414:	00005517          	auipc	a0,0x5
ffffffffc0201418:	dc450513          	addi	a0,a0,-572 # ffffffffc02061d8 <commands+0x910>
ffffffffc020141c:	832ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201420:	00005697          	auipc	a3,0x5
ffffffffc0201424:	f1868693          	addi	a3,a3,-232 # ffffffffc0206338 <commands+0xa70>
ffffffffc0201428:	00005617          	auipc	a2,0x5
ffffffffc020142c:	d9860613          	addi	a2,a2,-616 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201430:	0c600593          	li	a1,198
ffffffffc0201434:	00005517          	auipc	a0,0x5
ffffffffc0201438:	da450513          	addi	a0,a0,-604 # ffffffffc02061d8 <commands+0x910>
ffffffffc020143c:	812ff0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201440:	00005697          	auipc	a3,0x5
ffffffffc0201444:	e1068693          	addi	a3,a3,-496 # ffffffffc0206250 <commands+0x988>
ffffffffc0201448:	00005617          	auipc	a2,0x5
ffffffffc020144c:	d7860613          	addi	a2,a2,-648 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201450:	0c400593          	li	a1,196
ffffffffc0201454:	00005517          	auipc	a0,0x5
ffffffffc0201458:	d8450513          	addi	a0,a0,-636 # ffffffffc02061d8 <commands+0x910>
ffffffffc020145c:	ff3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201460:	00005697          	auipc	a3,0x5
ffffffffc0201464:	dd068693          	addi	a3,a3,-560 # ffffffffc0206230 <commands+0x968>
ffffffffc0201468:	00005617          	auipc	a2,0x5
ffffffffc020146c:	d5860613          	addi	a2,a2,-680 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201470:	0c300593          	li	a1,195
ffffffffc0201474:	00005517          	auipc	a0,0x5
ffffffffc0201478:	d6450513          	addi	a0,a0,-668 # ffffffffc02061d8 <commands+0x910>
ffffffffc020147c:	fd3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201480:	00005697          	auipc	a3,0x5
ffffffffc0201484:	dd068693          	addi	a3,a3,-560 # ffffffffc0206250 <commands+0x988>
ffffffffc0201488:	00005617          	auipc	a2,0x5
ffffffffc020148c:	d3860613          	addi	a2,a2,-712 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201490:	0ab00593          	li	a1,171
ffffffffc0201494:	00005517          	auipc	a0,0x5
ffffffffc0201498:	d4450513          	addi	a0,a0,-700 # ffffffffc02061d8 <commands+0x910>
ffffffffc020149c:	fb3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(count == 0);
ffffffffc02014a0:	00005697          	auipc	a3,0x5
ffffffffc02014a4:	05868693          	addi	a3,a3,88 # ffffffffc02064f8 <commands+0xc30>
ffffffffc02014a8:	00005617          	auipc	a2,0x5
ffffffffc02014ac:	d1860613          	addi	a2,a2,-744 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02014b0:	11800593          	li	a1,280
ffffffffc02014b4:	00005517          	auipc	a0,0x5
ffffffffc02014b8:	d2450513          	addi	a0,a0,-732 # ffffffffc02061d8 <commands+0x910>
ffffffffc02014bc:	f93fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(nr_free == 0);
ffffffffc02014c0:	00005697          	auipc	a3,0x5
ffffffffc02014c4:	ed868693          	addi	a3,a3,-296 # ffffffffc0206398 <commands+0xad0>
ffffffffc02014c8:	00005617          	auipc	a2,0x5
ffffffffc02014cc:	cf860613          	addi	a2,a2,-776 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02014d0:	10c00593          	li	a1,268
ffffffffc02014d4:	00005517          	auipc	a0,0x5
ffffffffc02014d8:	d0450513          	addi	a0,a0,-764 # ffffffffc02061d8 <commands+0x910>
ffffffffc02014dc:	f73fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02014e0:	00005697          	auipc	a3,0x5
ffffffffc02014e4:	e5868693          	addi	a3,a3,-424 # ffffffffc0206338 <commands+0xa70>
ffffffffc02014e8:	00005617          	auipc	a2,0x5
ffffffffc02014ec:	cd860613          	addi	a2,a2,-808 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02014f0:	10a00593          	li	a1,266
ffffffffc02014f4:	00005517          	auipc	a0,0x5
ffffffffc02014f8:	ce450513          	addi	a0,a0,-796 # ffffffffc02061d8 <commands+0x910>
ffffffffc02014fc:	f53fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0201500:	00005697          	auipc	a3,0x5
ffffffffc0201504:	df868693          	addi	a3,a3,-520 # ffffffffc02062f8 <commands+0xa30>
ffffffffc0201508:	00005617          	auipc	a2,0x5
ffffffffc020150c:	cb860613          	addi	a2,a2,-840 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201510:	0b100593          	li	a1,177
ffffffffc0201514:	00005517          	auipc	a0,0x5
ffffffffc0201518:	cc450513          	addi	a0,a0,-828 # ffffffffc02061d8 <commands+0x910>
ffffffffc020151c:	f33fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc0201520:	00005697          	auipc	a3,0x5
ffffffffc0201524:	f9868693          	addi	a3,a3,-104 # ffffffffc02064b8 <commands+0xbf0>
ffffffffc0201528:	00005617          	auipc	a2,0x5
ffffffffc020152c:	c9860613          	addi	a2,a2,-872 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201530:	10400593          	li	a1,260
ffffffffc0201534:	00005517          	auipc	a0,0x5
ffffffffc0201538:	ca450513          	addi	a0,a0,-860 # ffffffffc02061d8 <commands+0x910>
ffffffffc020153c:	f13fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc0201540:	00005697          	auipc	a3,0x5
ffffffffc0201544:	f5868693          	addi	a3,a3,-168 # ffffffffc0206498 <commands+0xbd0>
ffffffffc0201548:	00005617          	auipc	a2,0x5
ffffffffc020154c:	c7860613          	addi	a2,a2,-904 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201550:	10200593          	li	a1,258
ffffffffc0201554:	00005517          	auipc	a0,0x5
ffffffffc0201558:	c8450513          	addi	a0,a0,-892 # ffffffffc02061d8 <commands+0x910>
ffffffffc020155c:	ef3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201560:	00005697          	auipc	a3,0x5
ffffffffc0201564:	f1068693          	addi	a3,a3,-240 # ffffffffc0206470 <commands+0xba8>
ffffffffc0201568:	00005617          	auipc	a2,0x5
ffffffffc020156c:	c5860613          	addi	a2,a2,-936 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201570:	10000593          	li	a1,256
ffffffffc0201574:	00005517          	auipc	a0,0x5
ffffffffc0201578:	c6450513          	addi	a0,a0,-924 # ffffffffc02061d8 <commands+0x910>
ffffffffc020157c:	ed3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201580:	00005697          	auipc	a3,0x5
ffffffffc0201584:	ec868693          	addi	a3,a3,-312 # ffffffffc0206448 <commands+0xb80>
ffffffffc0201588:	00005617          	auipc	a2,0x5
ffffffffc020158c:	c3860613          	addi	a2,a2,-968 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201590:	0ff00593          	li	a1,255
ffffffffc0201594:	00005517          	auipc	a0,0x5
ffffffffc0201598:	c4450513          	addi	a0,a0,-956 # ffffffffc02061d8 <commands+0x910>
ffffffffc020159c:	eb3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(p0 + 2 == p1);
ffffffffc02015a0:	00005697          	auipc	a3,0x5
ffffffffc02015a4:	e9868693          	addi	a3,a3,-360 # ffffffffc0206438 <commands+0xb70>
ffffffffc02015a8:	00005617          	auipc	a2,0x5
ffffffffc02015ac:	c1860613          	addi	a2,a2,-1000 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02015b0:	0fa00593          	li	a1,250
ffffffffc02015b4:	00005517          	auipc	a0,0x5
ffffffffc02015b8:	c2450513          	addi	a0,a0,-988 # ffffffffc02061d8 <commands+0x910>
ffffffffc02015bc:	e93fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc02015c0:	00005697          	auipc	a3,0x5
ffffffffc02015c4:	d7868693          	addi	a3,a3,-648 # ffffffffc0206338 <commands+0xa70>
ffffffffc02015c8:	00005617          	auipc	a2,0x5
ffffffffc02015cc:	bf860613          	addi	a2,a2,-1032 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02015d0:	0f900593          	li	a1,249
ffffffffc02015d4:	00005517          	auipc	a0,0x5
ffffffffc02015d8:	c0450513          	addi	a0,a0,-1020 # ffffffffc02061d8 <commands+0x910>
ffffffffc02015dc:	e73fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc02015e0:	00005697          	auipc	a3,0x5
ffffffffc02015e4:	e3868693          	addi	a3,a3,-456 # ffffffffc0206418 <commands+0xb50>
ffffffffc02015e8:	00005617          	auipc	a2,0x5
ffffffffc02015ec:	bd860613          	addi	a2,a2,-1064 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02015f0:	0f800593          	li	a1,248
ffffffffc02015f4:	00005517          	auipc	a0,0x5
ffffffffc02015f8:	be450513          	addi	a0,a0,-1052 # ffffffffc02061d8 <commands+0x910>
ffffffffc02015fc:	e53fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc0201600:	00005697          	auipc	a3,0x5
ffffffffc0201604:	de868693          	addi	a3,a3,-536 # ffffffffc02063e8 <commands+0xb20>
ffffffffc0201608:	00005617          	auipc	a2,0x5
ffffffffc020160c:	bb860613          	addi	a2,a2,-1096 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201610:	0f700593          	li	a1,247
ffffffffc0201614:	00005517          	auipc	a0,0x5
ffffffffc0201618:	bc450513          	addi	a0,a0,-1084 # ffffffffc02061d8 <commands+0x910>
ffffffffc020161c:	e33fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc0201620:	00005697          	auipc	a3,0x5
ffffffffc0201624:	db068693          	addi	a3,a3,-592 # ffffffffc02063d0 <commands+0xb08>
ffffffffc0201628:	00005617          	auipc	a2,0x5
ffffffffc020162c:	b9860613          	addi	a2,a2,-1128 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201630:	0f600593          	li	a1,246
ffffffffc0201634:	00005517          	auipc	a0,0x5
ffffffffc0201638:	ba450513          	addi	a0,a0,-1116 # ffffffffc02061d8 <commands+0x910>
ffffffffc020163c:	e13fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201640:	00005697          	auipc	a3,0x5
ffffffffc0201644:	cf868693          	addi	a3,a3,-776 # ffffffffc0206338 <commands+0xa70>
ffffffffc0201648:	00005617          	auipc	a2,0x5
ffffffffc020164c:	b7860613          	addi	a2,a2,-1160 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201650:	0f000593          	li	a1,240
ffffffffc0201654:	00005517          	auipc	a0,0x5
ffffffffc0201658:	b8450513          	addi	a0,a0,-1148 # ffffffffc02061d8 <commands+0x910>
ffffffffc020165c:	df3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(!PageProperty(p0));
ffffffffc0201660:	00005697          	auipc	a3,0x5
ffffffffc0201664:	d5868693          	addi	a3,a3,-680 # ffffffffc02063b8 <commands+0xaf0>
ffffffffc0201668:	00005617          	auipc	a2,0x5
ffffffffc020166c:	b5860613          	addi	a2,a2,-1192 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201670:	0eb00593          	li	a1,235
ffffffffc0201674:	00005517          	auipc	a0,0x5
ffffffffc0201678:	b6450513          	addi	a0,a0,-1180 # ffffffffc02061d8 <commands+0x910>
ffffffffc020167c:	dd3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0201680:	00005697          	auipc	a3,0x5
ffffffffc0201684:	e5868693          	addi	a3,a3,-424 # ffffffffc02064d8 <commands+0xc10>
ffffffffc0201688:	00005617          	auipc	a2,0x5
ffffffffc020168c:	b3860613          	addi	a2,a2,-1224 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201690:	10900593          	li	a1,265
ffffffffc0201694:	00005517          	auipc	a0,0x5
ffffffffc0201698:	b4450513          	addi	a0,a0,-1212 # ffffffffc02061d8 <commands+0x910>
ffffffffc020169c:	db3fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(total == 0);
ffffffffc02016a0:	00005697          	auipc	a3,0x5
ffffffffc02016a4:	e6868693          	addi	a3,a3,-408 # ffffffffc0206508 <commands+0xc40>
ffffffffc02016a8:	00005617          	auipc	a2,0x5
ffffffffc02016ac:	b1860613          	addi	a2,a2,-1256 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02016b0:	11900593          	li	a1,281
ffffffffc02016b4:	00005517          	auipc	a0,0x5
ffffffffc02016b8:	b2450513          	addi	a0,a0,-1244 # ffffffffc02061d8 <commands+0x910>
ffffffffc02016bc:	d93fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(total == nr_free_pages());
ffffffffc02016c0:	00005697          	auipc	a3,0x5
ffffffffc02016c4:	b3068693          	addi	a3,a3,-1232 # ffffffffc02061f0 <commands+0x928>
ffffffffc02016c8:	00005617          	auipc	a2,0x5
ffffffffc02016cc:	af860613          	addi	a2,a2,-1288 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02016d0:	0e500593          	li	a1,229
ffffffffc02016d4:	00005517          	auipc	a0,0x5
ffffffffc02016d8:	b0450513          	addi	a0,a0,-1276 # ffffffffc02061d8 <commands+0x910>
ffffffffc02016dc:	d73fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02016e0:	00005697          	auipc	a3,0x5
ffffffffc02016e4:	b5068693          	addi	a3,a3,-1200 # ffffffffc0206230 <commands+0x968>
ffffffffc02016e8:	00005617          	auipc	a2,0x5
ffffffffc02016ec:	ad860613          	addi	a2,a2,-1320 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02016f0:	0aa00593          	li	a1,170
ffffffffc02016f4:	00005517          	auipc	a0,0x5
ffffffffc02016f8:	ae450513          	addi	a0,a0,-1308 # ffffffffc02061d8 <commands+0x910>
ffffffffc02016fc:	d53fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201700 <default_free_pages>:
{
ffffffffc0201700:	1141                	addi	sp,sp,-16
ffffffffc0201702:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0201704:	14058a63          	beqz	a1,ffffffffc0201858 <default_free_pages+0x158>
    for (; p != base + n; p++)
ffffffffc0201708:	00659693          	slli	a3,a1,0x6
ffffffffc020170c:	96aa                	add	a3,a3,a0
ffffffffc020170e:	87aa                	mv	a5,a0
ffffffffc0201710:	02d50863          	beq	a0,a3,ffffffffc0201740 <default_free_pages+0x40>
ffffffffc0201714:	6798                	ld	a4,8(a5)
ffffffffc0201716:	8b05                	andi	a4,a4,1
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc0201718:	12071063          	bnez	a4,ffffffffc0201838 <default_free_pages+0x138>
ffffffffc020171c:	6798                	ld	a4,8(a5)
ffffffffc020171e:	8b09                	andi	a4,a4,2
ffffffffc0201720:	10071c63          	bnez	a4,ffffffffc0201838 <default_free_pages+0x138>
        p->flags = 0;
ffffffffc0201724:	01878713          	addi	a4,a5,24
ffffffffc0201728:	0007b423          	sd	zero,8(a5)
        p->property = 0;
ffffffffc020172c:	0007a823          	sw	zero,16(a5)
}

static inline void
set_page_ref(struct Page *page, int val)
{
    page->ref = val;
ffffffffc0201730:	0007a023          	sw	zero,0(a5)
    elm->prev = elm->next = elm;
ffffffffc0201734:	f398                	sd	a4,32(a5)
ffffffffc0201736:	ef98                	sd	a4,24(a5)
    for (; p != base + n; p++)
ffffffffc0201738:	04078793          	addi	a5,a5,64
ffffffffc020173c:	fcd79ce3          	bne	a5,a3,ffffffffc0201714 <default_free_pages+0x14>
    base->property = n;
ffffffffc0201740:	2581                	sext.w	a1,a1
ffffffffc0201742:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc0201744:	00850893          	addi	a7,a0,8
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201748:	4789                	li	a5,2
ffffffffc020174a:	40f8b02f          	amoor.d	zero,a5,(a7)
    nr_free += n;
ffffffffc020174e:	000a5697          	auipc	a3,0xa5
ffffffffc0201752:	f7a68693          	addi	a3,a3,-134 # ffffffffc02a66c8 <free_area>
ffffffffc0201756:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc0201758:	669c                	ld	a5,8(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc020175a:	01850613          	addi	a2,a0,24
    nr_free += n;
ffffffffc020175e:	9db9                	addw	a1,a1,a4
ffffffffc0201760:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list))
ffffffffc0201762:	0ad78463          	beq	a5,a3,ffffffffc020180a <default_free_pages+0x10a>
            struct Page *page = le2page(le, page_link);
ffffffffc0201766:	fe878713          	addi	a4,a5,-24
ffffffffc020176a:	0006b803          	ld	a6,0(a3)
    if (list_empty(&free_list))
ffffffffc020176e:	4581                	li	a1,0
            if (base < page)
ffffffffc0201770:	00e56a63          	bltu	a0,a4,ffffffffc0201784 <default_free_pages+0x84>
    return listelm->next;
ffffffffc0201774:	6798                	ld	a4,8(a5)
            else if (list_next(le) == &free_list)
ffffffffc0201776:	04d70c63          	beq	a4,a3,ffffffffc02017ce <default_free_pages+0xce>
    for (; p != base + n; p++)
ffffffffc020177a:	87ba                	mv	a5,a4
            struct Page *page = le2page(le, page_link);
ffffffffc020177c:	fe878713          	addi	a4,a5,-24
            if (base < page)
ffffffffc0201780:	fee57ae3          	bgeu	a0,a4,ffffffffc0201774 <default_free_pages+0x74>
ffffffffc0201784:	c199                	beqz	a1,ffffffffc020178a <default_free_pages+0x8a>
ffffffffc0201786:	0106b023          	sd	a6,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc020178a:	6398                	ld	a4,0(a5)
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc020178c:	e390                	sd	a2,0(a5)
ffffffffc020178e:	e710                	sd	a2,8(a4)
    elm->next = next;
ffffffffc0201790:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201792:	ed18                	sd	a4,24(a0)
    if (le != &free_list)
ffffffffc0201794:	00d70d63          	beq	a4,a3,ffffffffc02017ae <default_free_pages+0xae>
        if (p + p->property == base)
ffffffffc0201798:	ff872583          	lw	a1,-8(a4)
        p = le2page(le, page_link);
ffffffffc020179c:	fe870613          	addi	a2,a4,-24
        if (p + p->property == base)
ffffffffc02017a0:	02059813          	slli	a6,a1,0x20
ffffffffc02017a4:	01a85793          	srli	a5,a6,0x1a
ffffffffc02017a8:	97b2                	add	a5,a5,a2
ffffffffc02017aa:	02f50c63          	beq	a0,a5,ffffffffc02017e2 <default_free_pages+0xe2>
    return listelm->next;
ffffffffc02017ae:	711c                	ld	a5,32(a0)
    if (le != &free_list)
ffffffffc02017b0:	00d78c63          	beq	a5,a3,ffffffffc02017c8 <default_free_pages+0xc8>
        if (base + base->property == p)
ffffffffc02017b4:	4910                	lw	a2,16(a0)
        p = le2page(le, page_link);
ffffffffc02017b6:	fe878693          	addi	a3,a5,-24
        if (base + base->property == p)
ffffffffc02017ba:	02061593          	slli	a1,a2,0x20
ffffffffc02017be:	01a5d713          	srli	a4,a1,0x1a
ffffffffc02017c2:	972a                	add	a4,a4,a0
ffffffffc02017c4:	04e68a63          	beq	a3,a4,ffffffffc0201818 <default_free_pages+0x118>
}
ffffffffc02017c8:	60a2                	ld	ra,8(sp)
ffffffffc02017ca:	0141                	addi	sp,sp,16
ffffffffc02017cc:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc02017ce:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc02017d0:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc02017d2:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc02017d4:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list)
ffffffffc02017d6:	02d70763          	beq	a4,a3,ffffffffc0201804 <default_free_pages+0x104>
    prev->next = next->prev = elm;
ffffffffc02017da:	8832                	mv	a6,a2
ffffffffc02017dc:	4585                	li	a1,1
    for (; p != base + n; p++)
ffffffffc02017de:	87ba                	mv	a5,a4
ffffffffc02017e0:	bf71                	j	ffffffffc020177c <default_free_pages+0x7c>
            p->property += base->property;
ffffffffc02017e2:	491c                	lw	a5,16(a0)
ffffffffc02017e4:	9dbd                	addw	a1,a1,a5
ffffffffc02017e6:	feb72c23          	sw	a1,-8(a4)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02017ea:	57f5                	li	a5,-3
ffffffffc02017ec:	60f8b02f          	amoand.d	zero,a5,(a7)
    __list_del(listelm->prev, listelm->next);
ffffffffc02017f0:	01853803          	ld	a6,24(a0)
ffffffffc02017f4:	710c                	ld	a1,32(a0)
            base = p;
ffffffffc02017f6:	8532                	mv	a0,a2
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc02017f8:	00b83423          	sd	a1,8(a6)
    return listelm->next;
ffffffffc02017fc:	671c                	ld	a5,8(a4)
    next->prev = prev;
ffffffffc02017fe:	0105b023          	sd	a6,0(a1)
ffffffffc0201802:	b77d                	j	ffffffffc02017b0 <default_free_pages+0xb0>
ffffffffc0201804:	e290                	sd	a2,0(a3)
        while ((le = list_next(le)) != &free_list)
ffffffffc0201806:	873e                	mv	a4,a5
ffffffffc0201808:	bf41                	j	ffffffffc0201798 <default_free_pages+0x98>
}
ffffffffc020180a:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc020180c:	e390                	sd	a2,0(a5)
ffffffffc020180e:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0201810:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201812:	ed1c                	sd	a5,24(a0)
ffffffffc0201814:	0141                	addi	sp,sp,16
ffffffffc0201816:	8082                	ret
            base->property += p->property;
ffffffffc0201818:	ff87a703          	lw	a4,-8(a5)
ffffffffc020181c:	ff078693          	addi	a3,a5,-16
ffffffffc0201820:	9e39                	addw	a2,a2,a4
ffffffffc0201822:	c910                	sw	a2,16(a0)
ffffffffc0201824:	5775                	li	a4,-3
ffffffffc0201826:	60e6b02f          	amoand.d	zero,a4,(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc020182a:	6398                	ld	a4,0(a5)
ffffffffc020182c:	679c                	ld	a5,8(a5)
}
ffffffffc020182e:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc0201830:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0201832:	e398                	sd	a4,0(a5)
ffffffffc0201834:	0141                	addi	sp,sp,16
ffffffffc0201836:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc0201838:	00005697          	auipc	a3,0x5
ffffffffc020183c:	ce868693          	addi	a3,a3,-792 # ffffffffc0206520 <commands+0xc58>
ffffffffc0201840:	00005617          	auipc	a2,0x5
ffffffffc0201844:	98060613          	addi	a2,a2,-1664 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201848:	06400593          	li	a1,100
ffffffffc020184c:	00005517          	auipc	a0,0x5
ffffffffc0201850:	98c50513          	addi	a0,a0,-1652 # ffffffffc02061d8 <commands+0x910>
ffffffffc0201854:	bfbfe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(n > 0);
ffffffffc0201858:	00005697          	auipc	a3,0x5
ffffffffc020185c:	cc068693          	addi	a3,a3,-832 # ffffffffc0206518 <commands+0xc50>
ffffffffc0201860:	00005617          	auipc	a2,0x5
ffffffffc0201864:	96060613          	addi	a2,a2,-1696 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201868:	06000593          	li	a1,96
ffffffffc020186c:	00005517          	auipc	a0,0x5
ffffffffc0201870:	96c50513          	addi	a0,a0,-1684 # ffffffffc02061d8 <commands+0x910>
ffffffffc0201874:	bdbfe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201878 <default_alloc_pages>:
    assert(n > 0);
ffffffffc0201878:	c941                	beqz	a0,ffffffffc0201908 <default_alloc_pages+0x90>
    if (n > nr_free)
ffffffffc020187a:	000a5597          	auipc	a1,0xa5
ffffffffc020187e:	e4e58593          	addi	a1,a1,-434 # ffffffffc02a66c8 <free_area>
ffffffffc0201882:	0105a803          	lw	a6,16(a1)
ffffffffc0201886:	872a                	mv	a4,a0
ffffffffc0201888:	02081793          	slli	a5,a6,0x20
ffffffffc020188c:	9381                	srli	a5,a5,0x20
ffffffffc020188e:	00a7ee63          	bltu	a5,a0,ffffffffc02018aa <default_alloc_pages+0x32>
    list_entry_t *le = &free_list;
ffffffffc0201892:	87ae                	mv	a5,a1
ffffffffc0201894:	a801                	j	ffffffffc02018a4 <default_alloc_pages+0x2c>
        if (p->property >= n)
ffffffffc0201896:	ff87a683          	lw	a3,-8(a5)
ffffffffc020189a:	02069613          	slli	a2,a3,0x20
ffffffffc020189e:	9201                	srli	a2,a2,0x20
ffffffffc02018a0:	00e67763          	bgeu	a2,a4,ffffffffc02018ae <default_alloc_pages+0x36>
    return listelm->next;
ffffffffc02018a4:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list)
ffffffffc02018a6:	feb798e3          	bne	a5,a1,ffffffffc0201896 <default_alloc_pages+0x1e>
        return NULL;
ffffffffc02018aa:	4501                	li	a0,0
}
ffffffffc02018ac:	8082                	ret
    return listelm->prev;
ffffffffc02018ae:	0007b883          	ld	a7,0(a5)
    __list_del(listelm->prev, listelm->next);
ffffffffc02018b2:	0087b303          	ld	t1,8(a5)
        struct Page *p = le2page(le, page_link);
ffffffffc02018b6:	fe878513          	addi	a0,a5,-24
            p->property = page->property - n;
ffffffffc02018ba:	00070e1b          	sext.w	t3,a4
    prev->next = next;
ffffffffc02018be:	0068b423          	sd	t1,8(a7)
    next->prev = prev;
ffffffffc02018c2:	01133023          	sd	a7,0(t1)
        if (page->property > n)
ffffffffc02018c6:	02c77863          	bgeu	a4,a2,ffffffffc02018f6 <default_alloc_pages+0x7e>
            struct Page *p = page + n;
ffffffffc02018ca:	071a                	slli	a4,a4,0x6
ffffffffc02018cc:	972a                	add	a4,a4,a0
            p->property = page->property - n;
ffffffffc02018ce:	41c686bb          	subw	a3,a3,t3
ffffffffc02018d2:	cb14                	sw	a3,16(a4)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02018d4:	00870613          	addi	a2,a4,8
ffffffffc02018d8:	4689                	li	a3,2
ffffffffc02018da:	40d6302f          	amoor.d	zero,a3,(a2)
    __list_add(elm, listelm, listelm->next);
ffffffffc02018de:	0088b683          	ld	a3,8(a7)
            list_add(prev, &(p->page_link));
ffffffffc02018e2:	01870613          	addi	a2,a4,24
        nr_free -= n;
ffffffffc02018e6:	0105a803          	lw	a6,16(a1)
    prev->next = next->prev = elm;
ffffffffc02018ea:	e290                	sd	a2,0(a3)
ffffffffc02018ec:	00c8b423          	sd	a2,8(a7)
    elm->next = next;
ffffffffc02018f0:	f314                	sd	a3,32(a4)
    elm->prev = prev;
ffffffffc02018f2:	01173c23          	sd	a7,24(a4)
ffffffffc02018f6:	41c8083b          	subw	a6,a6,t3
ffffffffc02018fa:	0105a823          	sw	a6,16(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02018fe:	5775                	li	a4,-3
ffffffffc0201900:	17c1                	addi	a5,a5,-16
ffffffffc0201902:	60e7b02f          	amoand.d	zero,a4,(a5)
}
ffffffffc0201906:	8082                	ret
{
ffffffffc0201908:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc020190a:	00005697          	auipc	a3,0x5
ffffffffc020190e:	c0e68693          	addi	a3,a3,-1010 # ffffffffc0206518 <commands+0xc50>
ffffffffc0201912:	00005617          	auipc	a2,0x5
ffffffffc0201916:	8ae60613          	addi	a2,a2,-1874 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020191a:	03c00593          	li	a1,60
ffffffffc020191e:	00005517          	auipc	a0,0x5
ffffffffc0201922:	8ba50513          	addi	a0,a0,-1862 # ffffffffc02061d8 <commands+0x910>
{
ffffffffc0201926:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0201928:	b27fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc020192c <default_init_memmap>:
{
ffffffffc020192c:	1141                	addi	sp,sp,-16
ffffffffc020192e:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0201930:	c9e9                	beqz	a1,ffffffffc0201a02 <default_init_memmap+0xd6>
    for (; p != base + n; p++)
ffffffffc0201932:	00659693          	slli	a3,a1,0x6
ffffffffc0201936:	96aa                	add	a3,a3,a0
ffffffffc0201938:	87aa                	mv	a5,a0
ffffffffc020193a:	02d50363          	beq	a0,a3,ffffffffc0201960 <default_init_memmap+0x34>
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc020193e:	6798                	ld	a4,8(a5)
ffffffffc0201940:	8b05                	andi	a4,a4,1
        assert(PageReserved(p));
ffffffffc0201942:	c34d                	beqz	a4,ffffffffc02019e4 <default_init_memmap+0xb8>
        p->flags = p->property = 0;
ffffffffc0201944:	01878713          	addi	a4,a5,24
ffffffffc0201948:	0007a823          	sw	zero,16(a5)
ffffffffc020194c:	0007b423          	sd	zero,8(a5)
ffffffffc0201950:	0007a023          	sw	zero,0(a5)
    elm->prev = elm->next = elm;
ffffffffc0201954:	f398                	sd	a4,32(a5)
ffffffffc0201956:	ef98                	sd	a4,24(a5)
    for (; p != base + n; p++)
ffffffffc0201958:	04078793          	addi	a5,a5,64
ffffffffc020195c:	fed791e3          	bne	a5,a3,ffffffffc020193e <default_init_memmap+0x12>
    base->property = n;
ffffffffc0201960:	2581                	sext.w	a1,a1
ffffffffc0201962:	c90c                	sw	a1,16(a0)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201964:	4789                	li	a5,2
ffffffffc0201966:	00850713          	addi	a4,a0,8
ffffffffc020196a:	40f7302f          	amoor.d	zero,a5,(a4)
    nr_free += n;
ffffffffc020196e:	000a5697          	auipc	a3,0xa5
ffffffffc0201972:	d5a68693          	addi	a3,a3,-678 # ffffffffc02a66c8 <free_area>
ffffffffc0201976:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc0201978:	669c                	ld	a5,8(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc020197a:	01850613          	addi	a2,a0,24
    nr_free += n;
ffffffffc020197e:	9db9                	addw	a1,a1,a4
ffffffffc0201980:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list))
ffffffffc0201982:	04d78a63          	beq	a5,a3,ffffffffc02019d6 <default_init_memmap+0xaa>
            struct Page *page = le2page(le, page_link);
ffffffffc0201986:	fe878713          	addi	a4,a5,-24
ffffffffc020198a:	0006b803          	ld	a6,0(a3)
    if (list_empty(&free_list))
ffffffffc020198e:	4581                	li	a1,0
            if (base < page)
ffffffffc0201990:	00e56a63          	bltu	a0,a4,ffffffffc02019a4 <default_init_memmap+0x78>
    return listelm->next;
ffffffffc0201994:	6798                	ld	a4,8(a5)
            else if (list_next(le) == &free_list)
ffffffffc0201996:	02d70263          	beq	a4,a3,ffffffffc02019ba <default_init_memmap+0x8e>
    for (; p != base + n; p++)
ffffffffc020199a:	87ba                	mv	a5,a4
            struct Page *page = le2page(le, page_link);
ffffffffc020199c:	fe878713          	addi	a4,a5,-24
            if (base < page)
ffffffffc02019a0:	fee57ae3          	bgeu	a0,a4,ffffffffc0201994 <default_init_memmap+0x68>
ffffffffc02019a4:	c199                	beqz	a1,ffffffffc02019aa <default_init_memmap+0x7e>
ffffffffc02019a6:	0106b023          	sd	a6,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc02019aa:	6398                	ld	a4,0(a5)
}
ffffffffc02019ac:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc02019ae:	e390                	sd	a2,0(a5)
ffffffffc02019b0:	e710                	sd	a2,8(a4)
    elm->next = next;
ffffffffc02019b2:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc02019b4:	ed18                	sd	a4,24(a0)
ffffffffc02019b6:	0141                	addi	sp,sp,16
ffffffffc02019b8:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc02019ba:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc02019bc:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc02019be:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc02019c0:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list)
ffffffffc02019c2:	00d70663          	beq	a4,a3,ffffffffc02019ce <default_init_memmap+0xa2>
    prev->next = next->prev = elm;
ffffffffc02019c6:	8832                	mv	a6,a2
ffffffffc02019c8:	4585                	li	a1,1
    for (; p != base + n; p++)
ffffffffc02019ca:	87ba                	mv	a5,a4
ffffffffc02019cc:	bfc1                	j	ffffffffc020199c <default_init_memmap+0x70>
}
ffffffffc02019ce:	60a2                	ld	ra,8(sp)
ffffffffc02019d0:	e290                	sd	a2,0(a3)
ffffffffc02019d2:	0141                	addi	sp,sp,16
ffffffffc02019d4:	8082                	ret
ffffffffc02019d6:	60a2                	ld	ra,8(sp)
ffffffffc02019d8:	e390                	sd	a2,0(a5)
ffffffffc02019da:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc02019dc:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc02019de:	ed1c                	sd	a5,24(a0)
ffffffffc02019e0:	0141                	addi	sp,sp,16
ffffffffc02019e2:	8082                	ret
        assert(PageReserved(p));
ffffffffc02019e4:	00005697          	auipc	a3,0x5
ffffffffc02019e8:	b6468693          	addi	a3,a3,-1180 # ffffffffc0206548 <commands+0xc80>
ffffffffc02019ec:	00004617          	auipc	a2,0x4
ffffffffc02019f0:	7d460613          	addi	a2,a2,2004 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02019f4:	45e9                	li	a1,26
ffffffffc02019f6:	00004517          	auipc	a0,0x4
ffffffffc02019fa:	7e250513          	addi	a0,a0,2018 # ffffffffc02061d8 <commands+0x910>
ffffffffc02019fe:	a51fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(n > 0);
ffffffffc0201a02:	00005697          	auipc	a3,0x5
ffffffffc0201a06:	b1668693          	addi	a3,a3,-1258 # ffffffffc0206518 <commands+0xc50>
ffffffffc0201a0a:	00004617          	auipc	a2,0x4
ffffffffc0201a0e:	7b660613          	addi	a2,a2,1974 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201a12:	45d9                	li	a1,22
ffffffffc0201a14:	00004517          	auipc	a0,0x4
ffffffffc0201a18:	7c450513          	addi	a0,a0,1988 # ffffffffc02061d8 <commands+0x910>
ffffffffc0201a1c:	a33fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201a20 <slob_free>:
static void slob_free(void *block, int size)
{
	slob_t *cur, *b = (slob_t *)block;
	unsigned long flags;

	if (!block)
ffffffffc0201a20:	c94d                	beqz	a0,ffffffffc0201ad2 <slob_free+0xb2>
{
ffffffffc0201a22:	1141                	addi	sp,sp,-16
ffffffffc0201a24:	e022                	sd	s0,0(sp)
ffffffffc0201a26:	e406                	sd	ra,8(sp)
ffffffffc0201a28:	842a                	mv	s0,a0
		return;

	if (size)
ffffffffc0201a2a:	e9c1                	bnez	a1,ffffffffc0201aba <slob_free+0x9a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a2c:	100027f3          	csrr	a5,sstatus
ffffffffc0201a30:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0201a32:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a34:	ebd9                	bnez	a5,ffffffffc0201aca <slob_free+0xaa>
		b->units = SLOB_UNITS(size);

	/* Find reinsertion point */
	spin_lock_irqsave(&slob_lock, flags);
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc0201a36:	000a5617          	auipc	a2,0xa5
ffffffffc0201a3a:	88260613          	addi	a2,a2,-1918 # ffffffffc02a62b8 <slobfree>
ffffffffc0201a3e:	621c                	ld	a5,0(a2)
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0201a40:	873e                	mv	a4,a5
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc0201a42:	679c                	ld	a5,8(a5)
ffffffffc0201a44:	02877a63          	bgeu	a4,s0,ffffffffc0201a78 <slob_free+0x58>
ffffffffc0201a48:	00f46463          	bltu	s0,a5,ffffffffc0201a50 <slob_free+0x30>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0201a4c:	fef76ae3          	bltu	a4,a5,ffffffffc0201a40 <slob_free+0x20>
			break;

	if (b + b->units == cur->next)
ffffffffc0201a50:	400c                	lw	a1,0(s0)
ffffffffc0201a52:	00459693          	slli	a3,a1,0x4
ffffffffc0201a56:	96a2                	add	a3,a3,s0
ffffffffc0201a58:	02d78a63          	beq	a5,a3,ffffffffc0201a8c <slob_free+0x6c>
		b->next = cur->next->next;
	}
	else
		b->next = cur->next;

	if (cur + cur->units == b)
ffffffffc0201a5c:	4314                	lw	a3,0(a4)
		b->next = cur->next;
ffffffffc0201a5e:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc0201a60:	00469793          	slli	a5,a3,0x4
ffffffffc0201a64:	97ba                	add	a5,a5,a4
ffffffffc0201a66:	02f40e63          	beq	s0,a5,ffffffffc0201aa2 <slob_free+0x82>
	{
		cur->units += b->units;
		cur->next = b->next;
	}
	else
		cur->next = b;
ffffffffc0201a6a:	e700                	sd	s0,8(a4)

	slobfree = cur;
ffffffffc0201a6c:	e218                	sd	a4,0(a2)
    if (flag)
ffffffffc0201a6e:	e129                	bnez	a0,ffffffffc0201ab0 <slob_free+0x90>

	spin_unlock_irqrestore(&slob_lock, flags);
}
ffffffffc0201a70:	60a2                	ld	ra,8(sp)
ffffffffc0201a72:	6402                	ld	s0,0(sp)
ffffffffc0201a74:	0141                	addi	sp,sp,16
ffffffffc0201a76:	8082                	ret
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0201a78:	fcf764e3          	bltu	a4,a5,ffffffffc0201a40 <slob_free+0x20>
ffffffffc0201a7c:	fcf472e3          	bgeu	s0,a5,ffffffffc0201a40 <slob_free+0x20>
	if (b + b->units == cur->next)
ffffffffc0201a80:	400c                	lw	a1,0(s0)
ffffffffc0201a82:	00459693          	slli	a3,a1,0x4
ffffffffc0201a86:	96a2                	add	a3,a3,s0
ffffffffc0201a88:	fcd79ae3          	bne	a5,a3,ffffffffc0201a5c <slob_free+0x3c>
		b->units += cur->next->units;
ffffffffc0201a8c:	4394                	lw	a3,0(a5)
		b->next = cur->next->next;
ffffffffc0201a8e:	679c                	ld	a5,8(a5)
		b->units += cur->next->units;
ffffffffc0201a90:	9db5                	addw	a1,a1,a3
ffffffffc0201a92:	c00c                	sw	a1,0(s0)
	if (cur + cur->units == b)
ffffffffc0201a94:	4314                	lw	a3,0(a4)
		b->next = cur->next->next;
ffffffffc0201a96:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc0201a98:	00469793          	slli	a5,a3,0x4
ffffffffc0201a9c:	97ba                	add	a5,a5,a4
ffffffffc0201a9e:	fcf416e3          	bne	s0,a5,ffffffffc0201a6a <slob_free+0x4a>
		cur->units += b->units;
ffffffffc0201aa2:	401c                	lw	a5,0(s0)
		cur->next = b->next;
ffffffffc0201aa4:	640c                	ld	a1,8(s0)
	slobfree = cur;
ffffffffc0201aa6:	e218                	sd	a4,0(a2)
		cur->units += b->units;
ffffffffc0201aa8:	9ebd                	addw	a3,a3,a5
ffffffffc0201aaa:	c314                	sw	a3,0(a4)
		cur->next = b->next;
ffffffffc0201aac:	e70c                	sd	a1,8(a4)
ffffffffc0201aae:	d169                	beqz	a0,ffffffffc0201a70 <slob_free+0x50>
}
ffffffffc0201ab0:	6402                	ld	s0,0(sp)
ffffffffc0201ab2:	60a2                	ld	ra,8(sp)
ffffffffc0201ab4:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0201ab6:	eb9fe06f          	j	ffffffffc020096e <intr_enable>
		b->units = SLOB_UNITS(size);
ffffffffc0201aba:	25bd                	addiw	a1,a1,15
ffffffffc0201abc:	8191                	srli	a1,a1,0x4
ffffffffc0201abe:	c10c                	sw	a1,0(a0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ac0:	100027f3          	csrr	a5,sstatus
ffffffffc0201ac4:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0201ac6:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ac8:	d7bd                	beqz	a5,ffffffffc0201a36 <slob_free+0x16>
        intr_disable();
ffffffffc0201aca:	eabfe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc0201ace:	4505                	li	a0,1
ffffffffc0201ad0:	b79d                	j	ffffffffc0201a36 <slob_free+0x16>
ffffffffc0201ad2:	8082                	ret

ffffffffc0201ad4 <__slob_get_free_pages.constprop.0>:
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201ad4:	4785                	li	a5,1
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201ad6:	1141                	addi	sp,sp,-16
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201ad8:	00a7953b          	sllw	a0,a5,a0
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201adc:	e406                	sd	ra,8(sp)
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201ade:	34e000ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
	if (!page)
ffffffffc0201ae2:	c91d                	beqz	a0,ffffffffc0201b18 <__slob_get_free_pages.constprop.0+0x44>
    return page - pages + nbase;
ffffffffc0201ae4:	000a9697          	auipc	a3,0xa9
ffffffffc0201ae8:	c546b683          	ld	a3,-940(a3) # ffffffffc02aa738 <pages>
ffffffffc0201aec:	8d15                	sub	a0,a0,a3
ffffffffc0201aee:	8519                	srai	a0,a0,0x6
ffffffffc0201af0:	00006697          	auipc	a3,0x6
ffffffffc0201af4:	bc86b683          	ld	a3,-1080(a3) # ffffffffc02076b8 <nbase>
ffffffffc0201af8:	9536                	add	a0,a0,a3
    return KADDR(page2pa(page));
ffffffffc0201afa:	00c51793          	slli	a5,a0,0xc
ffffffffc0201afe:	83b1                	srli	a5,a5,0xc
ffffffffc0201b00:	000a9717          	auipc	a4,0xa9
ffffffffc0201b04:	c3073703          	ld	a4,-976(a4) # ffffffffc02aa730 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc0201b08:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc0201b0a:	00e7fa63          	bgeu	a5,a4,ffffffffc0201b1e <__slob_get_free_pages.constprop.0+0x4a>
ffffffffc0201b0e:	000a9697          	auipc	a3,0xa9
ffffffffc0201b12:	c426b683          	ld	a3,-958(a3) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0201b16:	9536                	add	a0,a0,a3
}
ffffffffc0201b18:	60a2                	ld	ra,8(sp)
ffffffffc0201b1a:	0141                	addi	sp,sp,16
ffffffffc0201b1c:	8082                	ret
ffffffffc0201b1e:	86aa                	mv	a3,a0
ffffffffc0201b20:	00005617          	auipc	a2,0x5
ffffffffc0201b24:	a8860613          	addi	a2,a2,-1400 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0201b28:	07100593          	li	a1,113
ffffffffc0201b2c:	00005517          	auipc	a0,0x5
ffffffffc0201b30:	aa450513          	addi	a0,a0,-1372 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0201b34:	91bfe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201b38 <slob_alloc.constprop.0>:
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc0201b38:	1101                	addi	sp,sp,-32
ffffffffc0201b3a:	ec06                	sd	ra,24(sp)
ffffffffc0201b3c:	e822                	sd	s0,16(sp)
ffffffffc0201b3e:	e426                	sd	s1,8(sp)
ffffffffc0201b40:	e04a                	sd	s2,0(sp)
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0201b42:	01050713          	addi	a4,a0,16
ffffffffc0201b46:	6785                	lui	a5,0x1
ffffffffc0201b48:	0cf77363          	bgeu	a4,a5,ffffffffc0201c0e <slob_alloc.constprop.0+0xd6>
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc0201b4c:	00f50493          	addi	s1,a0,15
ffffffffc0201b50:	8091                	srli	s1,s1,0x4
ffffffffc0201b52:	2481                	sext.w	s1,s1
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b54:	10002673          	csrr	a2,sstatus
ffffffffc0201b58:	8a09                	andi	a2,a2,2
ffffffffc0201b5a:	e25d                	bnez	a2,ffffffffc0201c00 <slob_alloc.constprop.0+0xc8>
	prev = slobfree;
ffffffffc0201b5c:	000a4917          	auipc	s2,0xa4
ffffffffc0201b60:	75c90913          	addi	s2,s2,1884 # ffffffffc02a62b8 <slobfree>
ffffffffc0201b64:	00093683          	ld	a3,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b68:	669c                	ld	a5,8(a3)
		if (cur->units >= units + delta)
ffffffffc0201b6a:	4398                	lw	a4,0(a5)
ffffffffc0201b6c:	08975e63          	bge	a4,s1,ffffffffc0201c08 <slob_alloc.constprop.0+0xd0>
		if (cur == slobfree)
ffffffffc0201b70:	00f68b63          	beq	a3,a5,ffffffffc0201b86 <slob_alloc.constprop.0+0x4e>
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201b74:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201b76:	4018                	lw	a4,0(s0)
ffffffffc0201b78:	02975a63          	bge	a4,s1,ffffffffc0201bac <slob_alloc.constprop.0+0x74>
		if (cur == slobfree)
ffffffffc0201b7c:	00093683          	ld	a3,0(s2)
ffffffffc0201b80:	87a2                	mv	a5,s0
ffffffffc0201b82:	fef699e3          	bne	a3,a5,ffffffffc0201b74 <slob_alloc.constprop.0+0x3c>
    if (flag)
ffffffffc0201b86:	ee31                	bnez	a2,ffffffffc0201be2 <slob_alloc.constprop.0+0xaa>
			cur = (slob_t *)__slob_get_free_page(gfp);
ffffffffc0201b88:	4501                	li	a0,0
ffffffffc0201b8a:	f4bff0ef          	jal	ra,ffffffffc0201ad4 <__slob_get_free_pages.constprop.0>
ffffffffc0201b8e:	842a                	mv	s0,a0
			if (!cur)
ffffffffc0201b90:	cd05                	beqz	a0,ffffffffc0201bc8 <slob_alloc.constprop.0+0x90>
			slob_free(cur, PAGE_SIZE);
ffffffffc0201b92:	6585                	lui	a1,0x1
ffffffffc0201b94:	e8dff0ef          	jal	ra,ffffffffc0201a20 <slob_free>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b98:	10002673          	csrr	a2,sstatus
ffffffffc0201b9c:	8a09                	andi	a2,a2,2
ffffffffc0201b9e:	ee05                	bnez	a2,ffffffffc0201bd6 <slob_alloc.constprop.0+0x9e>
			cur = slobfree;
ffffffffc0201ba0:	00093783          	ld	a5,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201ba4:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201ba6:	4018                	lw	a4,0(s0)
ffffffffc0201ba8:	fc974ae3          	blt	a4,s1,ffffffffc0201b7c <slob_alloc.constprop.0+0x44>
			if (cur->units == units)	/* exact fit? */
ffffffffc0201bac:	04e48763          	beq	s1,a4,ffffffffc0201bfa <slob_alloc.constprop.0+0xc2>
				prev->next = cur + units;
ffffffffc0201bb0:	00449693          	slli	a3,s1,0x4
ffffffffc0201bb4:	96a2                	add	a3,a3,s0
ffffffffc0201bb6:	e794                	sd	a3,8(a5)
				prev->next->next = cur->next;
ffffffffc0201bb8:	640c                	ld	a1,8(s0)
				prev->next->units = cur->units - units;
ffffffffc0201bba:	9f05                	subw	a4,a4,s1
ffffffffc0201bbc:	c298                	sw	a4,0(a3)
				prev->next->next = cur->next;
ffffffffc0201bbe:	e68c                	sd	a1,8(a3)
				cur->units = units;
ffffffffc0201bc0:	c004                	sw	s1,0(s0)
			slobfree = prev;
ffffffffc0201bc2:	00f93023          	sd	a5,0(s2)
    if (flag)
ffffffffc0201bc6:	e20d                	bnez	a2,ffffffffc0201be8 <slob_alloc.constprop.0+0xb0>
}
ffffffffc0201bc8:	60e2                	ld	ra,24(sp)
ffffffffc0201bca:	8522                	mv	a0,s0
ffffffffc0201bcc:	6442                	ld	s0,16(sp)
ffffffffc0201bce:	64a2                	ld	s1,8(sp)
ffffffffc0201bd0:	6902                	ld	s2,0(sp)
ffffffffc0201bd2:	6105                	addi	sp,sp,32
ffffffffc0201bd4:	8082                	ret
        intr_disable();
ffffffffc0201bd6:	d9ffe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
			cur = slobfree;
ffffffffc0201bda:	00093783          	ld	a5,0(s2)
        return 1;
ffffffffc0201bde:	4605                	li	a2,1
ffffffffc0201be0:	b7d1                	j	ffffffffc0201ba4 <slob_alloc.constprop.0+0x6c>
        intr_enable();
ffffffffc0201be2:	d8dfe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0201be6:	b74d                	j	ffffffffc0201b88 <slob_alloc.constprop.0+0x50>
ffffffffc0201be8:	d87fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
}
ffffffffc0201bec:	60e2                	ld	ra,24(sp)
ffffffffc0201bee:	8522                	mv	a0,s0
ffffffffc0201bf0:	6442                	ld	s0,16(sp)
ffffffffc0201bf2:	64a2                	ld	s1,8(sp)
ffffffffc0201bf4:	6902                	ld	s2,0(sp)
ffffffffc0201bf6:	6105                	addi	sp,sp,32
ffffffffc0201bf8:	8082                	ret
				prev->next = cur->next; /* unlink */
ffffffffc0201bfa:	6418                	ld	a4,8(s0)
ffffffffc0201bfc:	e798                	sd	a4,8(a5)
ffffffffc0201bfe:	b7d1                	j	ffffffffc0201bc2 <slob_alloc.constprop.0+0x8a>
        intr_disable();
ffffffffc0201c00:	d75fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc0201c04:	4605                	li	a2,1
ffffffffc0201c06:	bf99                	j	ffffffffc0201b5c <slob_alloc.constprop.0+0x24>
		if (cur->units >= units + delta)
ffffffffc0201c08:	843e                	mv	s0,a5
ffffffffc0201c0a:	87b6                	mv	a5,a3
ffffffffc0201c0c:	b745                	j	ffffffffc0201bac <slob_alloc.constprop.0+0x74>
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0201c0e:	00005697          	auipc	a3,0x5
ffffffffc0201c12:	9d268693          	addi	a3,a3,-1582 # ffffffffc02065e0 <default_pmm_manager+0x70>
ffffffffc0201c16:	00004617          	auipc	a2,0x4
ffffffffc0201c1a:	5aa60613          	addi	a2,a2,1450 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0201c1e:	06300593          	li	a1,99
ffffffffc0201c22:	00005517          	auipc	a0,0x5
ffffffffc0201c26:	9de50513          	addi	a0,a0,-1570 # ffffffffc0206600 <default_pmm_manager+0x90>
ffffffffc0201c2a:	825fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201c2e <kmalloc_init>:
	cprintf("use SLOB allocator\n");
}

inline void
kmalloc_init(void)
{
ffffffffc0201c2e:	1141                	addi	sp,sp,-16
	cprintf("use SLOB allocator\n");
ffffffffc0201c30:	00005517          	auipc	a0,0x5
ffffffffc0201c34:	9e850513          	addi	a0,a0,-1560 # ffffffffc0206618 <default_pmm_manager+0xa8>
{
ffffffffc0201c38:	e406                	sd	ra,8(sp)
	cprintf("use SLOB allocator\n");
ffffffffc0201c3a:	d5afe0ef          	jal	ra,ffffffffc0200194 <cprintf>
	slob_init();
	cprintf("kmalloc_init() succeeded!\n");
}
ffffffffc0201c3e:	60a2                	ld	ra,8(sp)
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201c40:	00005517          	auipc	a0,0x5
ffffffffc0201c44:	9f050513          	addi	a0,a0,-1552 # ffffffffc0206630 <default_pmm_manager+0xc0>
}
ffffffffc0201c48:	0141                	addi	sp,sp,16
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201c4a:	d4afe06f          	j	ffffffffc0200194 <cprintf>

ffffffffc0201c4e <kmalloc>:
	return 0;
}

void *
kmalloc(size_t size)
{
ffffffffc0201c4e:	1101                	addi	sp,sp,-32
ffffffffc0201c50:	e04a                	sd	s2,0(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201c52:	6905                	lui	s2,0x1
{
ffffffffc0201c54:	e822                	sd	s0,16(sp)
ffffffffc0201c56:	ec06                	sd	ra,24(sp)
ffffffffc0201c58:	e426                	sd	s1,8(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201c5a:	fef90793          	addi	a5,s2,-17 # fef <_binary_obj___user_faultread_out_size-0x8bc1>
{
ffffffffc0201c5e:	842a                	mv	s0,a0
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201c60:	04a7f963          	bgeu	a5,a0,ffffffffc0201cb2 <kmalloc+0x64>
	bb = slob_alloc(sizeof(bigblock_t), gfp, 0);
ffffffffc0201c64:	4561                	li	a0,24
ffffffffc0201c66:	ed3ff0ef          	jal	ra,ffffffffc0201b38 <slob_alloc.constprop.0>
ffffffffc0201c6a:	84aa                	mv	s1,a0
	if (!bb)
ffffffffc0201c6c:	c929                	beqz	a0,ffffffffc0201cbe <kmalloc+0x70>
	bb->order = find_order(size);
ffffffffc0201c6e:	0004079b          	sext.w	a5,s0
	int order = 0;
ffffffffc0201c72:	4501                	li	a0,0
	for (; size > 4096; size >>= 1)
ffffffffc0201c74:	00f95763          	bge	s2,a5,ffffffffc0201c82 <kmalloc+0x34>
ffffffffc0201c78:	6705                	lui	a4,0x1
ffffffffc0201c7a:	8785                	srai	a5,a5,0x1
		order++;
ffffffffc0201c7c:	2505                	addiw	a0,a0,1
	for (; size > 4096; size >>= 1)
ffffffffc0201c7e:	fef74ee3          	blt	a4,a5,ffffffffc0201c7a <kmalloc+0x2c>
	bb->order = find_order(size);
ffffffffc0201c82:	c088                	sw	a0,0(s1)
	bb->pages = (void *)__slob_get_free_pages(gfp, bb->order);
ffffffffc0201c84:	e51ff0ef          	jal	ra,ffffffffc0201ad4 <__slob_get_free_pages.constprop.0>
ffffffffc0201c88:	e488                	sd	a0,8(s1)
ffffffffc0201c8a:	842a                	mv	s0,a0
	if (bb->pages)
ffffffffc0201c8c:	c525                	beqz	a0,ffffffffc0201cf4 <kmalloc+0xa6>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201c8e:	100027f3          	csrr	a5,sstatus
ffffffffc0201c92:	8b89                	andi	a5,a5,2
ffffffffc0201c94:	ef8d                	bnez	a5,ffffffffc0201cce <kmalloc+0x80>
		bb->next = bigblocks;
ffffffffc0201c96:	000a9797          	auipc	a5,0xa9
ffffffffc0201c9a:	a8278793          	addi	a5,a5,-1406 # ffffffffc02aa718 <bigblocks>
ffffffffc0201c9e:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201ca0:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201ca2:	e898                	sd	a4,16(s1)
	return __kmalloc(size, 0);
}
ffffffffc0201ca4:	60e2                	ld	ra,24(sp)
ffffffffc0201ca6:	8522                	mv	a0,s0
ffffffffc0201ca8:	6442                	ld	s0,16(sp)
ffffffffc0201caa:	64a2                	ld	s1,8(sp)
ffffffffc0201cac:	6902                	ld	s2,0(sp)
ffffffffc0201cae:	6105                	addi	sp,sp,32
ffffffffc0201cb0:	8082                	ret
		m = slob_alloc(size + SLOB_UNIT, gfp, 0);
ffffffffc0201cb2:	0541                	addi	a0,a0,16
ffffffffc0201cb4:	e85ff0ef          	jal	ra,ffffffffc0201b38 <slob_alloc.constprop.0>
		return m ? (void *)(m + 1) : 0;
ffffffffc0201cb8:	01050413          	addi	s0,a0,16
ffffffffc0201cbc:	f565                	bnez	a0,ffffffffc0201ca4 <kmalloc+0x56>
ffffffffc0201cbe:	4401                	li	s0,0
}
ffffffffc0201cc0:	60e2                	ld	ra,24(sp)
ffffffffc0201cc2:	8522                	mv	a0,s0
ffffffffc0201cc4:	6442                	ld	s0,16(sp)
ffffffffc0201cc6:	64a2                	ld	s1,8(sp)
ffffffffc0201cc8:	6902                	ld	s2,0(sp)
ffffffffc0201cca:	6105                	addi	sp,sp,32
ffffffffc0201ccc:	8082                	ret
        intr_disable();
ffffffffc0201cce:	ca7fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
		bb->next = bigblocks;
ffffffffc0201cd2:	000a9797          	auipc	a5,0xa9
ffffffffc0201cd6:	a4678793          	addi	a5,a5,-1466 # ffffffffc02aa718 <bigblocks>
ffffffffc0201cda:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201cdc:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201cde:	e898                	sd	a4,16(s1)
        intr_enable();
ffffffffc0201ce0:	c8ffe0ef          	jal	ra,ffffffffc020096e <intr_enable>
		return bb->pages;
ffffffffc0201ce4:	6480                	ld	s0,8(s1)
}
ffffffffc0201ce6:	60e2                	ld	ra,24(sp)
ffffffffc0201ce8:	64a2                	ld	s1,8(sp)
ffffffffc0201cea:	8522                	mv	a0,s0
ffffffffc0201cec:	6442                	ld	s0,16(sp)
ffffffffc0201cee:	6902                	ld	s2,0(sp)
ffffffffc0201cf0:	6105                	addi	sp,sp,32
ffffffffc0201cf2:	8082                	ret
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0201cf4:	45e1                	li	a1,24
ffffffffc0201cf6:	8526                	mv	a0,s1
ffffffffc0201cf8:	d29ff0ef          	jal	ra,ffffffffc0201a20 <slob_free>
	return __kmalloc(size, 0);
ffffffffc0201cfc:	b765                	j	ffffffffc0201ca4 <kmalloc+0x56>

ffffffffc0201cfe <kfree>:
void kfree(void *block)
{
	bigblock_t *bb, **last = &bigblocks;
	unsigned long flags;

	if (!block)
ffffffffc0201cfe:	c169                	beqz	a0,ffffffffc0201dc0 <kfree+0xc2>
{
ffffffffc0201d00:	1101                	addi	sp,sp,-32
ffffffffc0201d02:	e822                	sd	s0,16(sp)
ffffffffc0201d04:	ec06                	sd	ra,24(sp)
ffffffffc0201d06:	e426                	sd	s1,8(sp)
		return;

	if (!((unsigned long)block & (PAGE_SIZE - 1)))
ffffffffc0201d08:	03451793          	slli	a5,a0,0x34
ffffffffc0201d0c:	842a                	mv	s0,a0
ffffffffc0201d0e:	e3d9                	bnez	a5,ffffffffc0201d94 <kfree+0x96>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201d10:	100027f3          	csrr	a5,sstatus
ffffffffc0201d14:	8b89                	andi	a5,a5,2
ffffffffc0201d16:	e7d9                	bnez	a5,ffffffffc0201da4 <kfree+0xa6>
	{
		/* might be on the big block list */
		spin_lock_irqsave(&block_lock, flags);
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201d18:	000a9797          	auipc	a5,0xa9
ffffffffc0201d1c:	a007b783          	ld	a5,-1536(a5) # ffffffffc02aa718 <bigblocks>
    return 0;
ffffffffc0201d20:	4601                	li	a2,0
ffffffffc0201d22:	cbad                	beqz	a5,ffffffffc0201d94 <kfree+0x96>
	bigblock_t *bb, **last = &bigblocks;
ffffffffc0201d24:	000a9697          	auipc	a3,0xa9
ffffffffc0201d28:	9f468693          	addi	a3,a3,-1548 # ffffffffc02aa718 <bigblocks>
ffffffffc0201d2c:	a021                	j	ffffffffc0201d34 <kfree+0x36>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201d2e:	01048693          	addi	a3,s1,16
ffffffffc0201d32:	c3a5                	beqz	a5,ffffffffc0201d92 <kfree+0x94>
		{
			if (bb->pages == block)
ffffffffc0201d34:	6798                	ld	a4,8(a5)
ffffffffc0201d36:	84be                	mv	s1,a5
			{
				*last = bb->next;
ffffffffc0201d38:	6b9c                	ld	a5,16(a5)
			if (bb->pages == block)
ffffffffc0201d3a:	fe871ae3          	bne	a4,s0,ffffffffc0201d2e <kfree+0x30>
				*last = bb->next;
ffffffffc0201d3e:	e29c                	sd	a5,0(a3)
    if (flag)
ffffffffc0201d40:	ee2d                	bnez	a2,ffffffffc0201dba <kfree+0xbc>
    return pa2page(PADDR(kva));
ffffffffc0201d42:	c02007b7          	lui	a5,0xc0200
				spin_unlock_irqrestore(&block_lock, flags);
				__slob_free_pages((unsigned long)block, bb->order);
ffffffffc0201d46:	4098                	lw	a4,0(s1)
ffffffffc0201d48:	08f46963          	bltu	s0,a5,ffffffffc0201dda <kfree+0xdc>
ffffffffc0201d4c:	000a9697          	auipc	a3,0xa9
ffffffffc0201d50:	a046b683          	ld	a3,-1532(a3) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0201d54:	8c15                	sub	s0,s0,a3
    if (PPN(pa) >= npage)
ffffffffc0201d56:	8031                	srli	s0,s0,0xc
ffffffffc0201d58:	000a9797          	auipc	a5,0xa9
ffffffffc0201d5c:	9d87b783          	ld	a5,-1576(a5) # ffffffffc02aa730 <npage>
ffffffffc0201d60:	06f47163          	bgeu	s0,a5,ffffffffc0201dc2 <kfree+0xc4>
    return &pages[PPN(pa) - nbase];
ffffffffc0201d64:	00006517          	auipc	a0,0x6
ffffffffc0201d68:	95453503          	ld	a0,-1708(a0) # ffffffffc02076b8 <nbase>
ffffffffc0201d6c:	8c09                	sub	s0,s0,a0
ffffffffc0201d6e:	041a                	slli	s0,s0,0x6
	free_pages(kva2page(kva), 1 << order);
ffffffffc0201d70:	000a9517          	auipc	a0,0xa9
ffffffffc0201d74:	9c853503          	ld	a0,-1592(a0) # ffffffffc02aa738 <pages>
ffffffffc0201d78:	4585                	li	a1,1
ffffffffc0201d7a:	9522                	add	a0,a0,s0
ffffffffc0201d7c:	00e595bb          	sllw	a1,a1,a4
ffffffffc0201d80:	0ea000ef          	jal	ra,ffffffffc0201e6a <free_pages>
		spin_unlock_irqrestore(&block_lock, flags);
	}

	slob_free((slob_t *)block - 1, 0);
	return;
}
ffffffffc0201d84:	6442                	ld	s0,16(sp)
ffffffffc0201d86:	60e2                	ld	ra,24(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d88:	8526                	mv	a0,s1
}
ffffffffc0201d8a:	64a2                	ld	s1,8(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201d8c:	45e1                	li	a1,24
}
ffffffffc0201d8e:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201d90:	b941                	j	ffffffffc0201a20 <slob_free>
ffffffffc0201d92:	e20d                	bnez	a2,ffffffffc0201db4 <kfree+0xb6>
ffffffffc0201d94:	ff040513          	addi	a0,s0,-16
}
ffffffffc0201d98:	6442                	ld	s0,16(sp)
ffffffffc0201d9a:	60e2                	ld	ra,24(sp)
ffffffffc0201d9c:	64a2                	ld	s1,8(sp)
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201d9e:	4581                	li	a1,0
}
ffffffffc0201da0:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201da2:	b9bd                	j	ffffffffc0201a20 <slob_free>
        intr_disable();
ffffffffc0201da4:	bd1fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201da8:	000a9797          	auipc	a5,0xa9
ffffffffc0201dac:	9707b783          	ld	a5,-1680(a5) # ffffffffc02aa718 <bigblocks>
        return 1;
ffffffffc0201db0:	4605                	li	a2,1
ffffffffc0201db2:	fbad                	bnez	a5,ffffffffc0201d24 <kfree+0x26>
        intr_enable();
ffffffffc0201db4:	bbbfe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0201db8:	bff1                	j	ffffffffc0201d94 <kfree+0x96>
ffffffffc0201dba:	bb5fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0201dbe:	b751                	j	ffffffffc0201d42 <kfree+0x44>
ffffffffc0201dc0:	8082                	ret
        panic("pa2page called with invalid pa");
ffffffffc0201dc2:	00005617          	auipc	a2,0x5
ffffffffc0201dc6:	8b660613          	addi	a2,a2,-1866 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc0201dca:	06900593          	li	a1,105
ffffffffc0201dce:	00005517          	auipc	a0,0x5
ffffffffc0201dd2:	80250513          	addi	a0,a0,-2046 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0201dd6:	e78fe0ef          	jal	ra,ffffffffc020044e <__panic>
    return pa2page(PADDR(kva));
ffffffffc0201dda:	86a2                	mv	a3,s0
ffffffffc0201ddc:	00005617          	auipc	a2,0x5
ffffffffc0201de0:	87460613          	addi	a2,a2,-1932 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0201de4:	07700593          	li	a1,119
ffffffffc0201de8:	00004517          	auipc	a0,0x4
ffffffffc0201dec:	7e850513          	addi	a0,a0,2024 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0201df0:	e5efe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201df4 <pa2page.part.0>:
pa2page(uintptr_t pa)
ffffffffc0201df4:	1141                	addi	sp,sp,-16
        panic("pa2page called with invalid pa");
ffffffffc0201df6:	00005617          	auipc	a2,0x5
ffffffffc0201dfa:	88260613          	addi	a2,a2,-1918 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc0201dfe:	06900593          	li	a1,105
ffffffffc0201e02:	00004517          	auipc	a0,0x4
ffffffffc0201e06:	7ce50513          	addi	a0,a0,1998 # ffffffffc02065d0 <default_pmm_manager+0x60>
pa2page(uintptr_t pa)
ffffffffc0201e0a:	e406                	sd	ra,8(sp)
        panic("pa2page called with invalid pa");
ffffffffc0201e0c:	e42fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201e10 <pte2page.part.0>:
pte2page(pte_t pte)
ffffffffc0201e10:	1141                	addi	sp,sp,-16
        panic("pte2page called with invalid pte");
ffffffffc0201e12:	00005617          	auipc	a2,0x5
ffffffffc0201e16:	88660613          	addi	a2,a2,-1914 # ffffffffc0206698 <default_pmm_manager+0x128>
ffffffffc0201e1a:	07f00593          	li	a1,127
ffffffffc0201e1e:	00004517          	auipc	a0,0x4
ffffffffc0201e22:	7b250513          	addi	a0,a0,1970 # ffffffffc02065d0 <default_pmm_manager+0x60>
pte2page(pte_t pte)
ffffffffc0201e26:	e406                	sd	ra,8(sp)
        panic("pte2page called with invalid pte");
ffffffffc0201e28:	e26fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0201e2c <alloc_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201e2c:	100027f3          	csrr	a5,sstatus
ffffffffc0201e30:	8b89                	andi	a5,a5,2
ffffffffc0201e32:	e799                	bnez	a5,ffffffffc0201e40 <alloc_pages+0x14>
{
    struct Page *page = NULL;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        page = pmm_manager->alloc_pages(n);
ffffffffc0201e34:	000a9797          	auipc	a5,0xa9
ffffffffc0201e38:	90c7b783          	ld	a5,-1780(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201e3c:	6f9c                	ld	a5,24(a5)
ffffffffc0201e3e:	8782                	jr	a5
{
ffffffffc0201e40:	1141                	addi	sp,sp,-16
ffffffffc0201e42:	e406                	sd	ra,8(sp)
ffffffffc0201e44:	e022                	sd	s0,0(sp)
ffffffffc0201e46:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0201e48:	b2dfe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201e4c:	000a9797          	auipc	a5,0xa9
ffffffffc0201e50:	8f47b783          	ld	a5,-1804(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201e54:	6f9c                	ld	a5,24(a5)
ffffffffc0201e56:	8522                	mv	a0,s0
ffffffffc0201e58:	9782                	jalr	a5
ffffffffc0201e5a:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201e5c:	b13fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
    }
    local_intr_restore(intr_flag);
    return page;
}
ffffffffc0201e60:	60a2                	ld	ra,8(sp)
ffffffffc0201e62:	8522                	mv	a0,s0
ffffffffc0201e64:	6402                	ld	s0,0(sp)
ffffffffc0201e66:	0141                	addi	sp,sp,16
ffffffffc0201e68:	8082                	ret

ffffffffc0201e6a <free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201e6a:	100027f3          	csrr	a5,sstatus
ffffffffc0201e6e:	8b89                	andi	a5,a5,2
ffffffffc0201e70:	e799                	bnez	a5,ffffffffc0201e7e <free_pages+0x14>
void free_pages(struct Page *base, size_t n)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        pmm_manager->free_pages(base, n);
ffffffffc0201e72:	000a9797          	auipc	a5,0xa9
ffffffffc0201e76:	8ce7b783          	ld	a5,-1842(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201e7a:	739c                	ld	a5,32(a5)
ffffffffc0201e7c:	8782                	jr	a5
{
ffffffffc0201e7e:	1101                	addi	sp,sp,-32
ffffffffc0201e80:	ec06                	sd	ra,24(sp)
ffffffffc0201e82:	e822                	sd	s0,16(sp)
ffffffffc0201e84:	e426                	sd	s1,8(sp)
ffffffffc0201e86:	842a                	mv	s0,a0
ffffffffc0201e88:	84ae                	mv	s1,a1
        intr_disable();
ffffffffc0201e8a:	aebfe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0201e8e:	000a9797          	auipc	a5,0xa9
ffffffffc0201e92:	8b27b783          	ld	a5,-1870(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201e96:	739c                	ld	a5,32(a5)
ffffffffc0201e98:	85a6                	mv	a1,s1
ffffffffc0201e9a:	8522                	mv	a0,s0
ffffffffc0201e9c:	9782                	jalr	a5
    }
    local_intr_restore(intr_flag);
}
ffffffffc0201e9e:	6442                	ld	s0,16(sp)
ffffffffc0201ea0:	60e2                	ld	ra,24(sp)
ffffffffc0201ea2:	64a2                	ld	s1,8(sp)
ffffffffc0201ea4:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0201ea6:	ac9fe06f          	j	ffffffffc020096e <intr_enable>

ffffffffc0201eaa <nr_free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201eaa:	100027f3          	csrr	a5,sstatus
ffffffffc0201eae:	8b89                	andi	a5,a5,2
ffffffffc0201eb0:	e799                	bnez	a5,ffffffffc0201ebe <nr_free_pages+0x14>
{
    size_t ret;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        ret = pmm_manager->nr_free_pages();
ffffffffc0201eb2:	000a9797          	auipc	a5,0xa9
ffffffffc0201eb6:	88e7b783          	ld	a5,-1906(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201eba:	779c                	ld	a5,40(a5)
ffffffffc0201ebc:	8782                	jr	a5
{
ffffffffc0201ebe:	1141                	addi	sp,sp,-16
ffffffffc0201ec0:	e406                	sd	ra,8(sp)
ffffffffc0201ec2:	e022                	sd	s0,0(sp)
        intr_disable();
ffffffffc0201ec4:	ab1fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0201ec8:	000a9797          	auipc	a5,0xa9
ffffffffc0201ecc:	8787b783          	ld	a5,-1928(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201ed0:	779c                	ld	a5,40(a5)
ffffffffc0201ed2:	9782                	jalr	a5
ffffffffc0201ed4:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201ed6:	a99fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
    }
    local_intr_restore(intr_flag);
    return ret;
}
ffffffffc0201eda:	60a2                	ld	ra,8(sp)
ffffffffc0201edc:	8522                	mv	a0,s0
ffffffffc0201ede:	6402                	ld	s0,0(sp)
ffffffffc0201ee0:	0141                	addi	sp,sp,16
ffffffffc0201ee2:	8082                	ret

ffffffffc0201ee4 <get_pte>:
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)
{
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201ee4:	01e5d793          	srli	a5,a1,0x1e
ffffffffc0201ee8:	1ff7f793          	andi	a5,a5,511
{
ffffffffc0201eec:	7139                	addi	sp,sp,-64
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201eee:	078e                	slli	a5,a5,0x3
{
ffffffffc0201ef0:	f426                	sd	s1,40(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201ef2:	00f504b3          	add	s1,a0,a5
    if (!(*pdep1 & PTE_V))
ffffffffc0201ef6:	6094                	ld	a3,0(s1)
{
ffffffffc0201ef8:	f04a                	sd	s2,32(sp)
ffffffffc0201efa:	ec4e                	sd	s3,24(sp)
ffffffffc0201efc:	e852                	sd	s4,16(sp)
ffffffffc0201efe:	fc06                	sd	ra,56(sp)
ffffffffc0201f00:	f822                	sd	s0,48(sp)
ffffffffc0201f02:	e456                	sd	s5,8(sp)
ffffffffc0201f04:	e05a                	sd	s6,0(sp)
    if (!(*pdep1 & PTE_V))
ffffffffc0201f06:	0016f793          	andi	a5,a3,1
{
ffffffffc0201f0a:	892e                	mv	s2,a1
ffffffffc0201f0c:	8a32                	mv	s4,a2
ffffffffc0201f0e:	000a9997          	auipc	s3,0xa9
ffffffffc0201f12:	82298993          	addi	s3,s3,-2014 # ffffffffc02aa730 <npage>
    if (!(*pdep1 & PTE_V))
ffffffffc0201f16:	efbd                	bnez	a5,ffffffffc0201f94 <get_pte+0xb0>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201f18:	14060c63          	beqz	a2,ffffffffc0202070 <get_pte+0x18c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201f1c:	100027f3          	csrr	a5,sstatus
ffffffffc0201f20:	8b89                	andi	a5,a5,2
ffffffffc0201f22:	14079963          	bnez	a5,ffffffffc0202074 <get_pte+0x190>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201f26:	000a9797          	auipc	a5,0xa9
ffffffffc0201f2a:	81a7b783          	ld	a5,-2022(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201f2e:	6f9c                	ld	a5,24(a5)
ffffffffc0201f30:	4505                	li	a0,1
ffffffffc0201f32:	9782                	jalr	a5
ffffffffc0201f34:	842a                	mv	s0,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201f36:	12040d63          	beqz	s0,ffffffffc0202070 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201f3a:	000a8b17          	auipc	s6,0xa8
ffffffffc0201f3e:	7feb0b13          	addi	s6,s6,2046 # ffffffffc02aa738 <pages>
ffffffffc0201f42:	000b3503          	ld	a0,0(s6)
ffffffffc0201f46:	00080ab7          	lui	s5,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201f4a:	000a8997          	auipc	s3,0xa8
ffffffffc0201f4e:	7e698993          	addi	s3,s3,2022 # ffffffffc02aa730 <npage>
ffffffffc0201f52:	40a40533          	sub	a0,s0,a0
ffffffffc0201f56:	8519                	srai	a0,a0,0x6
ffffffffc0201f58:	9556                	add	a0,a0,s5
ffffffffc0201f5a:	0009b703          	ld	a4,0(s3)
ffffffffc0201f5e:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201f62:	4685                	li	a3,1
ffffffffc0201f64:	c014                	sw	a3,0(s0)
ffffffffc0201f66:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201f68:	0532                	slli	a0,a0,0xc
ffffffffc0201f6a:	16e7f763          	bgeu	a5,a4,ffffffffc02020d8 <get_pte+0x1f4>
ffffffffc0201f6e:	000a8797          	auipc	a5,0xa8
ffffffffc0201f72:	7e27b783          	ld	a5,2018(a5) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0201f76:	6605                	lui	a2,0x1
ffffffffc0201f78:	4581                	li	a1,0
ffffffffc0201f7a:	953e                	add	a0,a0,a5
ffffffffc0201f7c:	6b6030ef          	jal	ra,ffffffffc0205632 <memset>
    return page - pages + nbase;
ffffffffc0201f80:	000b3683          	ld	a3,0(s6)
ffffffffc0201f84:	40d406b3          	sub	a3,s0,a3
ffffffffc0201f88:	8699                	srai	a3,a3,0x6
ffffffffc0201f8a:	96d6                	add	a3,a3,s5
}

// construct PTE from a page and permission bits
static inline pte_t pte_create(uintptr_t ppn, int type)
{
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201f8c:	06aa                	slli	a3,a3,0xa
ffffffffc0201f8e:	0116e693          	ori	a3,a3,17
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0201f92:	e094                	sd	a3,0(s1)
    }

    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0201f94:	77fd                	lui	a5,0xfffff
ffffffffc0201f96:	068a                	slli	a3,a3,0x2
ffffffffc0201f98:	0009b703          	ld	a4,0(s3)
ffffffffc0201f9c:	8efd                	and	a3,a3,a5
ffffffffc0201f9e:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201fa2:	10e7ff63          	bgeu	a5,a4,ffffffffc02020c0 <get_pte+0x1dc>
ffffffffc0201fa6:	000a8a97          	auipc	s5,0xa8
ffffffffc0201faa:	7aaa8a93          	addi	s5,s5,1962 # ffffffffc02aa750 <va_pa_offset>
ffffffffc0201fae:	000ab403          	ld	s0,0(s5)
ffffffffc0201fb2:	01595793          	srli	a5,s2,0x15
ffffffffc0201fb6:	1ff7f793          	andi	a5,a5,511
ffffffffc0201fba:	96a2                	add	a3,a3,s0
ffffffffc0201fbc:	00379413          	slli	s0,a5,0x3
ffffffffc0201fc0:	9436                	add	s0,s0,a3
    if (!(*pdep0 & PTE_V))
ffffffffc0201fc2:	6014                	ld	a3,0(s0)
ffffffffc0201fc4:	0016f793          	andi	a5,a3,1
ffffffffc0201fc8:	ebad                	bnez	a5,ffffffffc020203a <get_pte+0x156>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201fca:	0a0a0363          	beqz	s4,ffffffffc0202070 <get_pte+0x18c>
ffffffffc0201fce:	100027f3          	csrr	a5,sstatus
ffffffffc0201fd2:	8b89                	andi	a5,a5,2
ffffffffc0201fd4:	efcd                	bnez	a5,ffffffffc020208e <get_pte+0x1aa>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201fd6:	000a8797          	auipc	a5,0xa8
ffffffffc0201fda:	76a7b783          	ld	a5,1898(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0201fde:	6f9c                	ld	a5,24(a5)
ffffffffc0201fe0:	4505                	li	a0,1
ffffffffc0201fe2:	9782                	jalr	a5
ffffffffc0201fe4:	84aa                	mv	s1,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201fe6:	c4c9                	beqz	s1,ffffffffc0202070 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201fe8:	000a8b17          	auipc	s6,0xa8
ffffffffc0201fec:	750b0b13          	addi	s6,s6,1872 # ffffffffc02aa738 <pages>
ffffffffc0201ff0:	000b3503          	ld	a0,0(s6)
ffffffffc0201ff4:	00080a37          	lui	s4,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201ff8:	0009b703          	ld	a4,0(s3)
ffffffffc0201ffc:	40a48533          	sub	a0,s1,a0
ffffffffc0202000:	8519                	srai	a0,a0,0x6
ffffffffc0202002:	9552                	add	a0,a0,s4
ffffffffc0202004:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0202008:	4685                	li	a3,1
ffffffffc020200a:	c094                	sw	a3,0(s1)
ffffffffc020200c:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc020200e:	0532                	slli	a0,a0,0xc
ffffffffc0202010:	0ee7f163          	bgeu	a5,a4,ffffffffc02020f2 <get_pte+0x20e>
ffffffffc0202014:	000ab783          	ld	a5,0(s5)
ffffffffc0202018:	6605                	lui	a2,0x1
ffffffffc020201a:	4581                	li	a1,0
ffffffffc020201c:	953e                	add	a0,a0,a5
ffffffffc020201e:	614030ef          	jal	ra,ffffffffc0205632 <memset>
    return page - pages + nbase;
ffffffffc0202022:	000b3683          	ld	a3,0(s6)
ffffffffc0202026:	40d486b3          	sub	a3,s1,a3
ffffffffc020202a:	8699                	srai	a3,a3,0x6
ffffffffc020202c:	96d2                	add	a3,a3,s4
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc020202e:	06aa                	slli	a3,a3,0xa
ffffffffc0202030:	0116e693          	ori	a3,a3,17
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0202034:	e014                	sd	a3,0(s0)
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0202036:	0009b703          	ld	a4,0(s3)
ffffffffc020203a:	068a                	slli	a3,a3,0x2
ffffffffc020203c:	757d                	lui	a0,0xfffff
ffffffffc020203e:	8ee9                	and	a3,a3,a0
ffffffffc0202040:	00c6d793          	srli	a5,a3,0xc
ffffffffc0202044:	06e7f263          	bgeu	a5,a4,ffffffffc02020a8 <get_pte+0x1c4>
ffffffffc0202048:	000ab503          	ld	a0,0(s5)
ffffffffc020204c:	00c95913          	srli	s2,s2,0xc
ffffffffc0202050:	1ff97913          	andi	s2,s2,511
ffffffffc0202054:	96aa                	add	a3,a3,a0
ffffffffc0202056:	00391513          	slli	a0,s2,0x3
ffffffffc020205a:	9536                	add	a0,a0,a3
}
ffffffffc020205c:	70e2                	ld	ra,56(sp)
ffffffffc020205e:	7442                	ld	s0,48(sp)
ffffffffc0202060:	74a2                	ld	s1,40(sp)
ffffffffc0202062:	7902                	ld	s2,32(sp)
ffffffffc0202064:	69e2                	ld	s3,24(sp)
ffffffffc0202066:	6a42                	ld	s4,16(sp)
ffffffffc0202068:	6aa2                	ld	s5,8(sp)
ffffffffc020206a:	6b02                	ld	s6,0(sp)
ffffffffc020206c:	6121                	addi	sp,sp,64
ffffffffc020206e:	8082                	ret
            return NULL;
ffffffffc0202070:	4501                	li	a0,0
ffffffffc0202072:	b7ed                	j	ffffffffc020205c <get_pte+0x178>
        intr_disable();
ffffffffc0202074:	901fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202078:	000a8797          	auipc	a5,0xa8
ffffffffc020207c:	6c87b783          	ld	a5,1736(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc0202080:	6f9c                	ld	a5,24(a5)
ffffffffc0202082:	4505                	li	a0,1
ffffffffc0202084:	9782                	jalr	a5
ffffffffc0202086:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202088:	8e7fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc020208c:	b56d                	j	ffffffffc0201f36 <get_pte+0x52>
        intr_disable();
ffffffffc020208e:	8e7fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202092:	000a8797          	auipc	a5,0xa8
ffffffffc0202096:	6ae7b783          	ld	a5,1710(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc020209a:	6f9c                	ld	a5,24(a5)
ffffffffc020209c:	4505                	li	a0,1
ffffffffc020209e:	9782                	jalr	a5
ffffffffc02020a0:	84aa                	mv	s1,a0
        intr_enable();
ffffffffc02020a2:	8cdfe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc02020a6:	b781                	j	ffffffffc0201fe6 <get_pte+0x102>
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc02020a8:	00004617          	auipc	a2,0x4
ffffffffc02020ac:	50060613          	addi	a2,a2,1280 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02020b0:	11300593          	li	a1,275
ffffffffc02020b4:	00004517          	auipc	a0,0x4
ffffffffc02020b8:	60c50513          	addi	a0,a0,1548 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02020bc:	b92fe0ef          	jal	ra,ffffffffc020044e <__panic>
    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc02020c0:	00004617          	auipc	a2,0x4
ffffffffc02020c4:	4e860613          	addi	a2,a2,1256 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02020c8:	10600593          	li	a1,262
ffffffffc02020cc:	00004517          	auipc	a0,0x4
ffffffffc02020d0:	5f450513          	addi	a0,a0,1524 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02020d4:	b7afe0ef          	jal	ra,ffffffffc020044e <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc02020d8:	86aa                	mv	a3,a0
ffffffffc02020da:	00004617          	auipc	a2,0x4
ffffffffc02020de:	4ce60613          	addi	a2,a2,1230 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02020e2:	10200593          	li	a1,258
ffffffffc02020e6:	00004517          	auipc	a0,0x4
ffffffffc02020ea:	5da50513          	addi	a0,a0,1498 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02020ee:	b60fe0ef          	jal	ra,ffffffffc020044e <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc02020f2:	86aa                	mv	a3,a0
ffffffffc02020f4:	00004617          	auipc	a2,0x4
ffffffffc02020f8:	4b460613          	addi	a2,a2,1204 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02020fc:	11000593          	li	a1,272
ffffffffc0202100:	00004517          	auipc	a0,0x4
ffffffffc0202104:	5c050513          	addi	a0,a0,1472 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202108:	b46fe0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc020210c <get_page>:

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
{
ffffffffc020210c:	1141                	addi	sp,sp,-16
ffffffffc020210e:	e022                	sd	s0,0(sp)
ffffffffc0202110:	8432                	mv	s0,a2
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0202112:	4601                	li	a2,0
{
ffffffffc0202114:	e406                	sd	ra,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0202116:	dcfff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
    if (ptep_store != NULL)
ffffffffc020211a:	c011                	beqz	s0,ffffffffc020211e <get_page+0x12>
    {
        *ptep_store = ptep;
ffffffffc020211c:	e008                	sd	a0,0(s0)
    }
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc020211e:	c511                	beqz	a0,ffffffffc020212a <get_page+0x1e>
ffffffffc0202120:	611c                	ld	a5,0(a0)
    {
        return pte2page(*ptep);
    }
    return NULL;
ffffffffc0202122:	4501                	li	a0,0
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc0202124:	0017f713          	andi	a4,a5,1
ffffffffc0202128:	e709                	bnez	a4,ffffffffc0202132 <get_page+0x26>
}
ffffffffc020212a:	60a2                	ld	ra,8(sp)
ffffffffc020212c:	6402                	ld	s0,0(sp)
ffffffffc020212e:	0141                	addi	sp,sp,16
ffffffffc0202130:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0202132:	078a                	slli	a5,a5,0x2
ffffffffc0202134:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202136:	000a8717          	auipc	a4,0xa8
ffffffffc020213a:	5fa73703          	ld	a4,1530(a4) # ffffffffc02aa730 <npage>
ffffffffc020213e:	00e7ff63          	bgeu	a5,a4,ffffffffc020215c <get_page+0x50>
ffffffffc0202142:	60a2                	ld	ra,8(sp)
ffffffffc0202144:	6402                	ld	s0,0(sp)
    return &pages[PPN(pa) - nbase];
ffffffffc0202146:	fff80537          	lui	a0,0xfff80
ffffffffc020214a:	97aa                	add	a5,a5,a0
ffffffffc020214c:	079a                	slli	a5,a5,0x6
ffffffffc020214e:	000a8517          	auipc	a0,0xa8
ffffffffc0202152:	5ea53503          	ld	a0,1514(a0) # ffffffffc02aa738 <pages>
ffffffffc0202156:	953e                	add	a0,a0,a5
ffffffffc0202158:	0141                	addi	sp,sp,16
ffffffffc020215a:	8082                	ret
ffffffffc020215c:	c99ff0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>

ffffffffc0202160 <unmap_range>:
        tlb_invalidate(pgdir, la);
    }
}

void unmap_range(pde_t *pgdir, uintptr_t start, uintptr_t end)
{
ffffffffc0202160:	7159                	addi	sp,sp,-112
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202162:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0202166:	f486                	sd	ra,104(sp)
ffffffffc0202168:	f0a2                	sd	s0,96(sp)
ffffffffc020216a:	eca6                	sd	s1,88(sp)
ffffffffc020216c:	e8ca                	sd	s2,80(sp)
ffffffffc020216e:	e4ce                	sd	s3,72(sp)
ffffffffc0202170:	e0d2                	sd	s4,64(sp)
ffffffffc0202172:	fc56                	sd	s5,56(sp)
ffffffffc0202174:	f85a                	sd	s6,48(sp)
ffffffffc0202176:	f45e                	sd	s7,40(sp)
ffffffffc0202178:	f062                	sd	s8,32(sp)
ffffffffc020217a:	ec66                	sd	s9,24(sp)
ffffffffc020217c:	e86a                	sd	s10,16(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020217e:	17d2                	slli	a5,a5,0x34
ffffffffc0202180:	e3ed                	bnez	a5,ffffffffc0202262 <unmap_range+0x102>
    assert(USER_ACCESS(start, end));
ffffffffc0202182:	002007b7          	lui	a5,0x200
ffffffffc0202186:	842e                	mv	s0,a1
ffffffffc0202188:	0ef5ed63          	bltu	a1,a5,ffffffffc0202282 <unmap_range+0x122>
ffffffffc020218c:	8932                	mv	s2,a2
ffffffffc020218e:	0ec5fa63          	bgeu	a1,a2,ffffffffc0202282 <unmap_range+0x122>
ffffffffc0202192:	4785                	li	a5,1
ffffffffc0202194:	07fe                	slli	a5,a5,0x1f
ffffffffc0202196:	0ec7e663          	bltu	a5,a2,ffffffffc0202282 <unmap_range+0x122>
ffffffffc020219a:	89aa                	mv	s3,a0
        }
        if (*ptep != 0)
        {
            page_remove_pte(pgdir, start, ptep);
        }
        start += PGSIZE;
ffffffffc020219c:	6a05                	lui	s4,0x1
    if (PPN(pa) >= npage)
ffffffffc020219e:	000a8c97          	auipc	s9,0xa8
ffffffffc02021a2:	592c8c93          	addi	s9,s9,1426 # ffffffffc02aa730 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc02021a6:	000a8c17          	auipc	s8,0xa8
ffffffffc02021aa:	592c0c13          	addi	s8,s8,1426 # ffffffffc02aa738 <pages>
ffffffffc02021ae:	fff80bb7          	lui	s7,0xfff80
        pmm_manager->free_pages(base, n);
ffffffffc02021b2:	000a8d17          	auipc	s10,0xa8
ffffffffc02021b6:	58ed0d13          	addi	s10,s10,1422 # ffffffffc02aa740 <pmm_manager>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02021ba:	00200b37          	lui	s6,0x200
ffffffffc02021be:	ffe00ab7          	lui	s5,0xffe00
        pte_t *ptep = get_pte(pgdir, start, 0);
ffffffffc02021c2:	4601                	li	a2,0
ffffffffc02021c4:	85a2                	mv	a1,s0
ffffffffc02021c6:	854e                	mv	a0,s3
ffffffffc02021c8:	d1dff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
ffffffffc02021cc:	84aa                	mv	s1,a0
        if (ptep == NULL)
ffffffffc02021ce:	cd29                	beqz	a0,ffffffffc0202228 <unmap_range+0xc8>
        if (*ptep != 0)
ffffffffc02021d0:	611c                	ld	a5,0(a0)
ffffffffc02021d2:	e395                	bnez	a5,ffffffffc02021f6 <unmap_range+0x96>
        start += PGSIZE;
ffffffffc02021d4:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc02021d6:	ff2466e3          	bltu	s0,s2,ffffffffc02021c2 <unmap_range+0x62>
}
ffffffffc02021da:	70a6                	ld	ra,104(sp)
ffffffffc02021dc:	7406                	ld	s0,96(sp)
ffffffffc02021de:	64e6                	ld	s1,88(sp)
ffffffffc02021e0:	6946                	ld	s2,80(sp)
ffffffffc02021e2:	69a6                	ld	s3,72(sp)
ffffffffc02021e4:	6a06                	ld	s4,64(sp)
ffffffffc02021e6:	7ae2                	ld	s5,56(sp)
ffffffffc02021e8:	7b42                	ld	s6,48(sp)
ffffffffc02021ea:	7ba2                	ld	s7,40(sp)
ffffffffc02021ec:	7c02                	ld	s8,32(sp)
ffffffffc02021ee:	6ce2                	ld	s9,24(sp)
ffffffffc02021f0:	6d42                	ld	s10,16(sp)
ffffffffc02021f2:	6165                	addi	sp,sp,112
ffffffffc02021f4:	8082                	ret
    if (*ptep & PTE_V)
ffffffffc02021f6:	0017f713          	andi	a4,a5,1
ffffffffc02021fa:	df69                	beqz	a4,ffffffffc02021d4 <unmap_range+0x74>
    if (PPN(pa) >= npage)
ffffffffc02021fc:	000cb703          	ld	a4,0(s9)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202200:	078a                	slli	a5,a5,0x2
ffffffffc0202202:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202204:	08e7ff63          	bgeu	a5,a4,ffffffffc02022a2 <unmap_range+0x142>
    return &pages[PPN(pa) - nbase];
ffffffffc0202208:	000c3503          	ld	a0,0(s8)
ffffffffc020220c:	97de                	add	a5,a5,s7
ffffffffc020220e:	079a                	slli	a5,a5,0x6
ffffffffc0202210:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc0202212:	411c                	lw	a5,0(a0)
ffffffffc0202214:	fff7871b          	addiw	a4,a5,-1
ffffffffc0202218:	c118                	sw	a4,0(a0)
        if (page_ref(page) == 0)
ffffffffc020221a:	cf11                	beqz	a4,ffffffffc0202236 <unmap_range+0xd6>
        *ptep = 0;
ffffffffc020221c:	0004b023          	sd	zero,0(s1)

// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0202220:	12040073          	sfence.vma	s0
        start += PGSIZE;
ffffffffc0202224:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc0202226:	bf45                	j	ffffffffc02021d6 <unmap_range+0x76>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc0202228:	945a                	add	s0,s0,s6
ffffffffc020222a:	01547433          	and	s0,s0,s5
    } while (start != 0 && start < end);
ffffffffc020222e:	d455                	beqz	s0,ffffffffc02021da <unmap_range+0x7a>
ffffffffc0202230:	f92469e3          	bltu	s0,s2,ffffffffc02021c2 <unmap_range+0x62>
ffffffffc0202234:	b75d                	j	ffffffffc02021da <unmap_range+0x7a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202236:	100027f3          	csrr	a5,sstatus
ffffffffc020223a:	8b89                	andi	a5,a5,2
ffffffffc020223c:	e799                	bnez	a5,ffffffffc020224a <unmap_range+0xea>
        pmm_manager->free_pages(base, n);
ffffffffc020223e:	000d3783          	ld	a5,0(s10)
ffffffffc0202242:	4585                	li	a1,1
ffffffffc0202244:	739c                	ld	a5,32(a5)
ffffffffc0202246:	9782                	jalr	a5
    if (flag)
ffffffffc0202248:	bfd1                	j	ffffffffc020221c <unmap_range+0xbc>
ffffffffc020224a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc020224c:	f28fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202250:	000d3783          	ld	a5,0(s10)
ffffffffc0202254:	6522                	ld	a0,8(sp)
ffffffffc0202256:	4585                	li	a1,1
ffffffffc0202258:	739c                	ld	a5,32(a5)
ffffffffc020225a:	9782                	jalr	a5
        intr_enable();
ffffffffc020225c:	f12fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202260:	bf75                	j	ffffffffc020221c <unmap_range+0xbc>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202262:	00004697          	auipc	a3,0x4
ffffffffc0202266:	46e68693          	addi	a3,a3,1134 # ffffffffc02066d0 <default_pmm_manager+0x160>
ffffffffc020226a:	00004617          	auipc	a2,0x4
ffffffffc020226e:	f5660613          	addi	a2,a2,-170 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202272:	13900593          	li	a1,313
ffffffffc0202276:	00004517          	auipc	a0,0x4
ffffffffc020227a:	44a50513          	addi	a0,a0,1098 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020227e:	9d0fe0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0202282:	00004697          	auipc	a3,0x4
ffffffffc0202286:	47e68693          	addi	a3,a3,1150 # ffffffffc0206700 <default_pmm_manager+0x190>
ffffffffc020228a:	00004617          	auipc	a2,0x4
ffffffffc020228e:	f3660613          	addi	a2,a2,-202 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202292:	13a00593          	li	a1,314
ffffffffc0202296:	00004517          	auipc	a0,0x4
ffffffffc020229a:	42a50513          	addi	a0,a0,1066 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020229e:	9b0fe0ef          	jal	ra,ffffffffc020044e <__panic>
ffffffffc02022a2:	b53ff0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>

ffffffffc02022a6 <exit_range>:
{
ffffffffc02022a6:	7119                	addi	sp,sp,-128
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02022a8:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc02022ac:	fc86                	sd	ra,120(sp)
ffffffffc02022ae:	f8a2                	sd	s0,112(sp)
ffffffffc02022b0:	f4a6                	sd	s1,104(sp)
ffffffffc02022b2:	f0ca                	sd	s2,96(sp)
ffffffffc02022b4:	ecce                	sd	s3,88(sp)
ffffffffc02022b6:	e8d2                	sd	s4,80(sp)
ffffffffc02022b8:	e4d6                	sd	s5,72(sp)
ffffffffc02022ba:	e0da                	sd	s6,64(sp)
ffffffffc02022bc:	fc5e                	sd	s7,56(sp)
ffffffffc02022be:	f862                	sd	s8,48(sp)
ffffffffc02022c0:	f466                	sd	s9,40(sp)
ffffffffc02022c2:	f06a                	sd	s10,32(sp)
ffffffffc02022c4:	ec6e                	sd	s11,24(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02022c6:	17d2                	slli	a5,a5,0x34
ffffffffc02022c8:	20079a63          	bnez	a5,ffffffffc02024dc <exit_range+0x236>
    assert(USER_ACCESS(start, end));
ffffffffc02022cc:	002007b7          	lui	a5,0x200
ffffffffc02022d0:	24f5e463          	bltu	a1,a5,ffffffffc0202518 <exit_range+0x272>
ffffffffc02022d4:	8ab2                	mv	s5,a2
ffffffffc02022d6:	24c5f163          	bgeu	a1,a2,ffffffffc0202518 <exit_range+0x272>
ffffffffc02022da:	4785                	li	a5,1
ffffffffc02022dc:	07fe                	slli	a5,a5,0x1f
ffffffffc02022de:	22c7ed63          	bltu	a5,a2,ffffffffc0202518 <exit_range+0x272>
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc02022e2:	c00009b7          	lui	s3,0xc0000
ffffffffc02022e6:	0135f9b3          	and	s3,a1,s3
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc02022ea:	ffe00937          	lui	s2,0xffe00
ffffffffc02022ee:	400007b7          	lui	a5,0x40000
    return KADDR(page2pa(page));
ffffffffc02022f2:	5cfd                	li	s9,-1
ffffffffc02022f4:	8c2a                	mv	s8,a0
ffffffffc02022f6:	0125f933          	and	s2,a1,s2
ffffffffc02022fa:	99be                	add	s3,s3,a5
    if (PPN(pa) >= npage)
ffffffffc02022fc:	000a8d17          	auipc	s10,0xa8
ffffffffc0202300:	434d0d13          	addi	s10,s10,1076 # ffffffffc02aa730 <npage>
    return KADDR(page2pa(page));
ffffffffc0202304:	00ccdc93          	srli	s9,s9,0xc
    return &pages[PPN(pa) - nbase];
ffffffffc0202308:	000a8717          	auipc	a4,0xa8
ffffffffc020230c:	43070713          	addi	a4,a4,1072 # ffffffffc02aa738 <pages>
        pmm_manager->free_pages(base, n);
ffffffffc0202310:	000a8d97          	auipc	s11,0xa8
ffffffffc0202314:	430d8d93          	addi	s11,s11,1072 # ffffffffc02aa740 <pmm_manager>
        pde1 = pgdir[PDX1(d1start)];
ffffffffc0202318:	c0000437          	lui	s0,0xc0000
ffffffffc020231c:	944e                	add	s0,s0,s3
ffffffffc020231e:	8079                	srli	s0,s0,0x1e
ffffffffc0202320:	1ff47413          	andi	s0,s0,511
ffffffffc0202324:	040e                	slli	s0,s0,0x3
ffffffffc0202326:	9462                	add	s0,s0,s8
ffffffffc0202328:	00043a03          	ld	s4,0(s0) # ffffffffc0000000 <_binary_obj___user_exit_out_size+0xffffffffbfff4ee0>
        if (pde1 & PTE_V)
ffffffffc020232c:	001a7793          	andi	a5,s4,1
ffffffffc0202330:	eb99                	bnez	a5,ffffffffc0202346 <exit_range+0xa0>
    } while (d1start != 0 && d1start < end);
ffffffffc0202332:	12098463          	beqz	s3,ffffffffc020245a <exit_range+0x1b4>
ffffffffc0202336:	400007b7          	lui	a5,0x40000
ffffffffc020233a:	97ce                	add	a5,a5,s3
ffffffffc020233c:	894e                	mv	s2,s3
ffffffffc020233e:	1159fe63          	bgeu	s3,s5,ffffffffc020245a <exit_range+0x1b4>
ffffffffc0202342:	89be                	mv	s3,a5
ffffffffc0202344:	bfd1                	j	ffffffffc0202318 <exit_range+0x72>
    if (PPN(pa) >= npage)
ffffffffc0202346:	000d3783          	ld	a5,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc020234a:	0a0a                	slli	s4,s4,0x2
ffffffffc020234c:	00ca5a13          	srli	s4,s4,0xc
    if (PPN(pa) >= npage)
ffffffffc0202350:	1cfa7263          	bgeu	s4,a5,ffffffffc0202514 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc0202354:	fff80637          	lui	a2,0xfff80
ffffffffc0202358:	9652                	add	a2,a2,s4
    return page - pages + nbase;
ffffffffc020235a:	000806b7          	lui	a3,0x80
ffffffffc020235e:	96b2                	add	a3,a3,a2
    return KADDR(page2pa(page));
ffffffffc0202360:	0196f5b3          	and	a1,a3,s9
    return &pages[PPN(pa) - nbase];
ffffffffc0202364:	061a                	slli	a2,a2,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc0202366:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202368:	18f5fa63          	bgeu	a1,a5,ffffffffc02024fc <exit_range+0x256>
ffffffffc020236c:	000a8817          	auipc	a6,0xa8
ffffffffc0202370:	3e480813          	addi	a6,a6,996 # ffffffffc02aa750 <va_pa_offset>
ffffffffc0202374:	00083b03          	ld	s6,0(a6)
            free_pd0 = 1;
ffffffffc0202378:	4b85                	li	s7,1
    return &pages[PPN(pa) - nbase];
ffffffffc020237a:	fff80e37          	lui	t3,0xfff80
    return KADDR(page2pa(page));
ffffffffc020237e:	9b36                	add	s6,s6,a3
    return page - pages + nbase;
ffffffffc0202380:	00080337          	lui	t1,0x80
ffffffffc0202384:	6885                	lui	a7,0x1
ffffffffc0202386:	a819                	j	ffffffffc020239c <exit_range+0xf6>
                    free_pd0 = 0;
ffffffffc0202388:	4b81                	li	s7,0
                d0start += PTSIZE;
ffffffffc020238a:	002007b7          	lui	a5,0x200
ffffffffc020238e:	993e                	add	s2,s2,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202390:	08090c63          	beqz	s2,ffffffffc0202428 <exit_range+0x182>
ffffffffc0202394:	09397a63          	bgeu	s2,s3,ffffffffc0202428 <exit_range+0x182>
ffffffffc0202398:	0f597063          	bgeu	s2,s5,ffffffffc0202478 <exit_range+0x1d2>
                pde0 = pd0[PDX0(d0start)];
ffffffffc020239c:	01595493          	srli	s1,s2,0x15
ffffffffc02023a0:	1ff4f493          	andi	s1,s1,511
ffffffffc02023a4:	048e                	slli	s1,s1,0x3
ffffffffc02023a6:	94da                	add	s1,s1,s6
ffffffffc02023a8:	609c                	ld	a5,0(s1)
                if (pde0 & PTE_V)
ffffffffc02023aa:	0017f693          	andi	a3,a5,1
ffffffffc02023ae:	dee9                	beqz	a3,ffffffffc0202388 <exit_range+0xe2>
    if (PPN(pa) >= npage)
ffffffffc02023b0:	000d3583          	ld	a1,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc02023b4:	078a                	slli	a5,a5,0x2
ffffffffc02023b6:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02023b8:	14b7fe63          	bgeu	a5,a1,ffffffffc0202514 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc02023bc:	97f2                	add	a5,a5,t3
    return page - pages + nbase;
ffffffffc02023be:	006786b3          	add	a3,a5,t1
    return KADDR(page2pa(page));
ffffffffc02023c2:	0196feb3          	and	t4,a3,s9
    return &pages[PPN(pa) - nbase];
ffffffffc02023c6:	00679513          	slli	a0,a5,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc02023ca:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02023cc:	12bef863          	bgeu	t4,a1,ffffffffc02024fc <exit_range+0x256>
ffffffffc02023d0:	00083783          	ld	a5,0(a6)
ffffffffc02023d4:	96be                	add	a3,a3,a5
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc02023d6:	011685b3          	add	a1,a3,a7
                        if (pt[i] & PTE_V)
ffffffffc02023da:	629c                	ld	a5,0(a3)
ffffffffc02023dc:	8b85                	andi	a5,a5,1
ffffffffc02023de:	f7d5                	bnez	a5,ffffffffc020238a <exit_range+0xe4>
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc02023e0:	06a1                	addi	a3,a3,8
ffffffffc02023e2:	fed59ce3          	bne	a1,a3,ffffffffc02023da <exit_range+0x134>
    return &pages[PPN(pa) - nbase];
ffffffffc02023e6:	631c                	ld	a5,0(a4)
ffffffffc02023e8:	953e                	add	a0,a0,a5
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02023ea:	100027f3          	csrr	a5,sstatus
ffffffffc02023ee:	8b89                	andi	a5,a5,2
ffffffffc02023f0:	e7d9                	bnez	a5,ffffffffc020247e <exit_range+0x1d8>
        pmm_manager->free_pages(base, n);
ffffffffc02023f2:	000db783          	ld	a5,0(s11)
ffffffffc02023f6:	4585                	li	a1,1
ffffffffc02023f8:	e032                	sd	a2,0(sp)
ffffffffc02023fa:	739c                	ld	a5,32(a5)
ffffffffc02023fc:	9782                	jalr	a5
    if (flag)
ffffffffc02023fe:	6602                	ld	a2,0(sp)
ffffffffc0202400:	000a8817          	auipc	a6,0xa8
ffffffffc0202404:	35080813          	addi	a6,a6,848 # ffffffffc02aa750 <va_pa_offset>
ffffffffc0202408:	fff80e37          	lui	t3,0xfff80
ffffffffc020240c:	00080337          	lui	t1,0x80
ffffffffc0202410:	6885                	lui	a7,0x1
ffffffffc0202412:	000a8717          	auipc	a4,0xa8
ffffffffc0202416:	32670713          	addi	a4,a4,806 # ffffffffc02aa738 <pages>
                        pd0[PDX0(d0start)] = 0;
ffffffffc020241a:	0004b023          	sd	zero,0(s1)
                d0start += PTSIZE;
ffffffffc020241e:	002007b7          	lui	a5,0x200
ffffffffc0202422:	993e                	add	s2,s2,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202424:	f60918e3          	bnez	s2,ffffffffc0202394 <exit_range+0xee>
            if (free_pd0)
ffffffffc0202428:	f00b85e3          	beqz	s7,ffffffffc0202332 <exit_range+0x8c>
    if (PPN(pa) >= npage)
ffffffffc020242c:	000d3783          	ld	a5,0(s10)
ffffffffc0202430:	0efa7263          	bgeu	s4,a5,ffffffffc0202514 <exit_range+0x26e>
    return &pages[PPN(pa) - nbase];
ffffffffc0202434:	6308                	ld	a0,0(a4)
ffffffffc0202436:	9532                	add	a0,a0,a2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202438:	100027f3          	csrr	a5,sstatus
ffffffffc020243c:	8b89                	andi	a5,a5,2
ffffffffc020243e:	efad                	bnez	a5,ffffffffc02024b8 <exit_range+0x212>
        pmm_manager->free_pages(base, n);
ffffffffc0202440:	000db783          	ld	a5,0(s11)
ffffffffc0202444:	4585                	li	a1,1
ffffffffc0202446:	739c                	ld	a5,32(a5)
ffffffffc0202448:	9782                	jalr	a5
ffffffffc020244a:	000a8717          	auipc	a4,0xa8
ffffffffc020244e:	2ee70713          	addi	a4,a4,750 # ffffffffc02aa738 <pages>
                pgdir[PDX1(d1start)] = 0;
ffffffffc0202452:	00043023          	sd	zero,0(s0)
    } while (d1start != 0 && d1start < end);
ffffffffc0202456:	ee0990e3          	bnez	s3,ffffffffc0202336 <exit_range+0x90>
}
ffffffffc020245a:	70e6                	ld	ra,120(sp)
ffffffffc020245c:	7446                	ld	s0,112(sp)
ffffffffc020245e:	74a6                	ld	s1,104(sp)
ffffffffc0202460:	7906                	ld	s2,96(sp)
ffffffffc0202462:	69e6                	ld	s3,88(sp)
ffffffffc0202464:	6a46                	ld	s4,80(sp)
ffffffffc0202466:	6aa6                	ld	s5,72(sp)
ffffffffc0202468:	6b06                	ld	s6,64(sp)
ffffffffc020246a:	7be2                	ld	s7,56(sp)
ffffffffc020246c:	7c42                	ld	s8,48(sp)
ffffffffc020246e:	7ca2                	ld	s9,40(sp)
ffffffffc0202470:	7d02                	ld	s10,32(sp)
ffffffffc0202472:	6de2                	ld	s11,24(sp)
ffffffffc0202474:	6109                	addi	sp,sp,128
ffffffffc0202476:	8082                	ret
            if (free_pd0)
ffffffffc0202478:	ea0b8fe3          	beqz	s7,ffffffffc0202336 <exit_range+0x90>
ffffffffc020247c:	bf45                	j	ffffffffc020242c <exit_range+0x186>
ffffffffc020247e:	e032                	sd	a2,0(sp)
        intr_disable();
ffffffffc0202480:	e42a                	sd	a0,8(sp)
ffffffffc0202482:	cf2fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202486:	000db783          	ld	a5,0(s11)
ffffffffc020248a:	6522                	ld	a0,8(sp)
ffffffffc020248c:	4585                	li	a1,1
ffffffffc020248e:	739c                	ld	a5,32(a5)
ffffffffc0202490:	9782                	jalr	a5
        intr_enable();
ffffffffc0202492:	cdcfe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202496:	6602                	ld	a2,0(sp)
ffffffffc0202498:	000a8717          	auipc	a4,0xa8
ffffffffc020249c:	2a070713          	addi	a4,a4,672 # ffffffffc02aa738 <pages>
ffffffffc02024a0:	6885                	lui	a7,0x1
ffffffffc02024a2:	00080337          	lui	t1,0x80
ffffffffc02024a6:	fff80e37          	lui	t3,0xfff80
ffffffffc02024aa:	000a8817          	auipc	a6,0xa8
ffffffffc02024ae:	2a680813          	addi	a6,a6,678 # ffffffffc02aa750 <va_pa_offset>
                        pd0[PDX0(d0start)] = 0;
ffffffffc02024b2:	0004b023          	sd	zero,0(s1)
ffffffffc02024b6:	b7a5                	j	ffffffffc020241e <exit_range+0x178>
ffffffffc02024b8:	e02a                	sd	a0,0(sp)
        intr_disable();
ffffffffc02024ba:	cbafe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc02024be:	000db783          	ld	a5,0(s11)
ffffffffc02024c2:	6502                	ld	a0,0(sp)
ffffffffc02024c4:	4585                	li	a1,1
ffffffffc02024c6:	739c                	ld	a5,32(a5)
ffffffffc02024c8:	9782                	jalr	a5
        intr_enable();
ffffffffc02024ca:	ca4fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc02024ce:	000a8717          	auipc	a4,0xa8
ffffffffc02024d2:	26a70713          	addi	a4,a4,618 # ffffffffc02aa738 <pages>
                pgdir[PDX1(d1start)] = 0;
ffffffffc02024d6:	00043023          	sd	zero,0(s0)
ffffffffc02024da:	bfb5                	j	ffffffffc0202456 <exit_range+0x1b0>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02024dc:	00004697          	auipc	a3,0x4
ffffffffc02024e0:	1f468693          	addi	a3,a3,500 # ffffffffc02066d0 <default_pmm_manager+0x160>
ffffffffc02024e4:	00004617          	auipc	a2,0x4
ffffffffc02024e8:	cdc60613          	addi	a2,a2,-804 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02024ec:	14e00593          	li	a1,334
ffffffffc02024f0:	00004517          	auipc	a0,0x4
ffffffffc02024f4:	1d050513          	addi	a0,a0,464 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02024f8:	f57fd0ef          	jal	ra,ffffffffc020044e <__panic>
    return KADDR(page2pa(page));
ffffffffc02024fc:	00004617          	auipc	a2,0x4
ffffffffc0202500:	0ac60613          	addi	a2,a2,172 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0202504:	07100593          	li	a1,113
ffffffffc0202508:	00004517          	auipc	a0,0x4
ffffffffc020250c:	0c850513          	addi	a0,a0,200 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0202510:	f3ffd0ef          	jal	ra,ffffffffc020044e <__panic>
ffffffffc0202514:	8e1ff0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>
    assert(USER_ACCESS(start, end));
ffffffffc0202518:	00004697          	auipc	a3,0x4
ffffffffc020251c:	1e868693          	addi	a3,a3,488 # ffffffffc0206700 <default_pmm_manager+0x190>
ffffffffc0202520:	00004617          	auipc	a2,0x4
ffffffffc0202524:	ca060613          	addi	a2,a2,-864 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202528:	14f00593          	li	a1,335
ffffffffc020252c:	00004517          	auipc	a0,0x4
ffffffffc0202530:	19450513          	addi	a0,a0,404 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202534:	f1bfd0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0202538 <page_remove>:
{
ffffffffc0202538:	7179                	addi	sp,sp,-48
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020253a:	4601                	li	a2,0
{
ffffffffc020253c:	ec26                	sd	s1,24(sp)
ffffffffc020253e:	f406                	sd	ra,40(sp)
ffffffffc0202540:	f022                	sd	s0,32(sp)
ffffffffc0202542:	84ae                	mv	s1,a1
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0202544:	9a1ff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
    if (ptep != NULL && (*ptep & PTE_V))
ffffffffc0202548:	c511                	beqz	a0,ffffffffc0202554 <page_remove+0x1c>
ffffffffc020254a:	611c                	ld	a5,0(a0)
ffffffffc020254c:	842a                	mv	s0,a0
ffffffffc020254e:	0017f713          	andi	a4,a5,1
ffffffffc0202552:	e711                	bnez	a4,ffffffffc020255e <page_remove+0x26>
}
ffffffffc0202554:	70a2                	ld	ra,40(sp)
ffffffffc0202556:	7402                	ld	s0,32(sp)
ffffffffc0202558:	64e2                	ld	s1,24(sp)
ffffffffc020255a:	6145                	addi	sp,sp,48
ffffffffc020255c:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc020255e:	078a                	slli	a5,a5,0x2
ffffffffc0202560:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202562:	000a8717          	auipc	a4,0xa8
ffffffffc0202566:	1ce73703          	ld	a4,462(a4) # ffffffffc02aa730 <npage>
ffffffffc020256a:	06e7f363          	bgeu	a5,a4,ffffffffc02025d0 <page_remove+0x98>
    return &pages[PPN(pa) - nbase];
ffffffffc020256e:	fff80537          	lui	a0,0xfff80
ffffffffc0202572:	97aa                	add	a5,a5,a0
ffffffffc0202574:	079a                	slli	a5,a5,0x6
ffffffffc0202576:	000a8517          	auipc	a0,0xa8
ffffffffc020257a:	1c253503          	ld	a0,450(a0) # ffffffffc02aa738 <pages>
ffffffffc020257e:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc0202580:	411c                	lw	a5,0(a0)
ffffffffc0202582:	fff7871b          	addiw	a4,a5,-1
ffffffffc0202586:	c118                	sw	a4,0(a0)
        if (page_ref(page) == 0)
ffffffffc0202588:	cb11                	beqz	a4,ffffffffc020259c <page_remove+0x64>
        *ptep = 0;
ffffffffc020258a:	00043023          	sd	zero,0(s0)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc020258e:	12048073          	sfence.vma	s1
}
ffffffffc0202592:	70a2                	ld	ra,40(sp)
ffffffffc0202594:	7402                	ld	s0,32(sp)
ffffffffc0202596:	64e2                	ld	s1,24(sp)
ffffffffc0202598:	6145                	addi	sp,sp,48
ffffffffc020259a:	8082                	ret
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020259c:	100027f3          	csrr	a5,sstatus
ffffffffc02025a0:	8b89                	andi	a5,a5,2
ffffffffc02025a2:	eb89                	bnez	a5,ffffffffc02025b4 <page_remove+0x7c>
        pmm_manager->free_pages(base, n);
ffffffffc02025a4:	000a8797          	auipc	a5,0xa8
ffffffffc02025a8:	19c7b783          	ld	a5,412(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc02025ac:	739c                	ld	a5,32(a5)
ffffffffc02025ae:	4585                	li	a1,1
ffffffffc02025b0:	9782                	jalr	a5
    if (flag)
ffffffffc02025b2:	bfe1                	j	ffffffffc020258a <page_remove+0x52>
        intr_disable();
ffffffffc02025b4:	e42a                	sd	a0,8(sp)
ffffffffc02025b6:	bbefe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc02025ba:	000a8797          	auipc	a5,0xa8
ffffffffc02025be:	1867b783          	ld	a5,390(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc02025c2:	739c                	ld	a5,32(a5)
ffffffffc02025c4:	6522                	ld	a0,8(sp)
ffffffffc02025c6:	4585                	li	a1,1
ffffffffc02025c8:	9782                	jalr	a5
        intr_enable();
ffffffffc02025ca:	ba4fe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc02025ce:	bf75                	j	ffffffffc020258a <page_remove+0x52>
ffffffffc02025d0:	825ff0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>

ffffffffc02025d4 <page_insert>:
{
ffffffffc02025d4:	7139                	addi	sp,sp,-64
ffffffffc02025d6:	e852                	sd	s4,16(sp)
ffffffffc02025d8:	8a32                	mv	s4,a2
ffffffffc02025da:	f822                	sd	s0,48(sp)
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02025dc:	4605                	li	a2,1
{
ffffffffc02025de:	842e                	mv	s0,a1
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02025e0:	85d2                	mv	a1,s4
{
ffffffffc02025e2:	f04a                	sd	s2,32(sp)
ffffffffc02025e4:	fc06                	sd	ra,56(sp)
ffffffffc02025e6:	f426                	sd	s1,40(sp)
ffffffffc02025e8:	ec4e                	sd	s3,24(sp)
ffffffffc02025ea:	e456                	sd	s5,8(sp)
ffffffffc02025ec:	8936                	mv	s2,a3
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02025ee:	8f7ff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
    if (ptep == NULL)
ffffffffc02025f2:	c165                	beqz	a0,ffffffffc02026d2 <page_insert+0xfe>
    page->ref += 1;
ffffffffc02025f4:	00042803          	lw	a6,0(s0)
    if (*ptep & PTE_V)
ffffffffc02025f8:	611c                	ld	a5,0(a0)
ffffffffc02025fa:	89aa                	mv	s3,a0
ffffffffc02025fc:	0018071b          	addiw	a4,a6,1
ffffffffc0202600:	c018                	sw	a4,0(s0)
ffffffffc0202602:	0017f713          	andi	a4,a5,1
ffffffffc0202606:	e721                	bnez	a4,ffffffffc020264e <page_insert+0x7a>
    return page - pages + nbase;
ffffffffc0202608:	000a8717          	auipc	a4,0xa8
ffffffffc020260c:	13073703          	ld	a4,304(a4) # ffffffffc02aa738 <pages>
    if ((perm & PTE_W) && !(perm & PTE_R))
ffffffffc0202610:	00697793          	andi	a5,s2,6
ffffffffc0202614:	4691                	li	a3,4
ffffffffc0202616:	00d79463          	bne	a5,a3,ffffffffc020261e <page_insert+0x4a>
        perm |= PTE_R;
ffffffffc020261a:	00296913          	ori	s2,s2,2
ffffffffc020261e:	8c19                	sub	s0,s0,a4
ffffffffc0202620:	000807b7          	lui	a5,0x80
ffffffffc0202624:	8419                	srai	s0,s0,0x6
ffffffffc0202626:	943e                	add	s0,s0,a5
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0202628:	042a                	slli	s0,s0,0xa
ffffffffc020262a:	00896433          	or	s0,s2,s0
ffffffffc020262e:	00146413          	ori	s0,s0,1
    *ptep = pte_create(page2ppn(page), perm | PTE_V);
ffffffffc0202632:	0089b023          	sd	s0,0(s3) # ffffffffc0000000 <_binary_obj___user_exit_out_size+0xffffffffbfff4ee0>
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0202636:	120a0073          	sfence.vma	s4
    return 0;
ffffffffc020263a:	4501                	li	a0,0
}
ffffffffc020263c:	70e2                	ld	ra,56(sp)
ffffffffc020263e:	7442                	ld	s0,48(sp)
ffffffffc0202640:	74a2                	ld	s1,40(sp)
ffffffffc0202642:	7902                	ld	s2,32(sp)
ffffffffc0202644:	69e2                	ld	s3,24(sp)
ffffffffc0202646:	6a42                	ld	s4,16(sp)
ffffffffc0202648:	6aa2                	ld	s5,8(sp)
ffffffffc020264a:	6121                	addi	sp,sp,64
ffffffffc020264c:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc020264e:	078a                	slli	a5,a5,0x2
ffffffffc0202650:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202652:	000a8717          	auipc	a4,0xa8
ffffffffc0202656:	0de73703          	ld	a4,222(a4) # ffffffffc02aa730 <npage>
ffffffffc020265a:	06e7fe63          	bgeu	a5,a4,ffffffffc02026d6 <page_insert+0x102>
    return &pages[PPN(pa) - nbase];
ffffffffc020265e:	000a8a97          	auipc	s5,0xa8
ffffffffc0202662:	0daa8a93          	addi	s5,s5,218 # ffffffffc02aa738 <pages>
ffffffffc0202666:	000ab703          	ld	a4,0(s5)
ffffffffc020266a:	fff804b7          	lui	s1,0xfff80
ffffffffc020266e:	94be                	add	s1,s1,a5
ffffffffc0202670:	049a                	slli	s1,s1,0x6
ffffffffc0202672:	94ba                	add	s1,s1,a4
        if (p == page)
ffffffffc0202674:	00940a63          	beq	s0,s1,ffffffffc0202688 <page_insert+0xb4>
    page->ref -= 1;
ffffffffc0202678:	409c                	lw	a5,0(s1)
ffffffffc020267a:	fff7869b          	addiw	a3,a5,-1
ffffffffc020267e:	c094                	sw	a3,0(s1)
        if (page_ref(page) == 0)
ffffffffc0202680:	c699                	beqz	a3,ffffffffc020268e <page_insert+0xba>
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0202682:	120a0073          	sfence.vma	s4
}
ffffffffc0202686:	b769                	j	ffffffffc0202610 <page_insert+0x3c>
ffffffffc0202688:	01042023          	sw	a6,0(s0)
    return page->ref;
ffffffffc020268c:	b751                	j	ffffffffc0202610 <page_insert+0x3c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020268e:	100027f3          	csrr	a5,sstatus
ffffffffc0202692:	8b89                	andi	a5,a5,2
ffffffffc0202694:	ef91                	bnez	a5,ffffffffc02026b0 <page_insert+0xdc>
        pmm_manager->free_pages(base, n);
ffffffffc0202696:	000a8797          	auipc	a5,0xa8
ffffffffc020269a:	0aa7b783          	ld	a5,170(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc020269e:	739c                	ld	a5,32(a5)
ffffffffc02026a0:	4585                	li	a1,1
ffffffffc02026a2:	8526                	mv	a0,s1
ffffffffc02026a4:	9782                	jalr	a5
    return page - pages + nbase;
ffffffffc02026a6:	000ab703          	ld	a4,0(s5)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02026aa:	120a0073          	sfence.vma	s4
ffffffffc02026ae:	b78d                	j	ffffffffc0202610 <page_insert+0x3c>
        intr_disable();
ffffffffc02026b0:	ac4fe0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc02026b4:	000a8797          	auipc	a5,0xa8
ffffffffc02026b8:	08c7b783          	ld	a5,140(a5) # ffffffffc02aa740 <pmm_manager>
ffffffffc02026bc:	739c                	ld	a5,32(a5)
ffffffffc02026be:	4585                	li	a1,1
ffffffffc02026c0:	8526                	mv	a0,s1
ffffffffc02026c2:	9782                	jalr	a5
        intr_enable();
ffffffffc02026c4:	aaafe0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc02026c8:	000ab703          	ld	a4,0(s5)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02026cc:	120a0073          	sfence.vma	s4
ffffffffc02026d0:	b781                	j	ffffffffc0202610 <page_insert+0x3c>
        return -E_NO_MEM;
ffffffffc02026d2:	5571                	li	a0,-4
ffffffffc02026d4:	b7a5                	j	ffffffffc020263c <page_insert+0x68>
ffffffffc02026d6:	f1eff0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>

ffffffffc02026da <pmm_init>:
    pmm_manager = &default_pmm_manager;
ffffffffc02026da:	00004797          	auipc	a5,0x4
ffffffffc02026de:	e9678793          	addi	a5,a5,-362 # ffffffffc0206570 <default_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc02026e2:	638c                	ld	a1,0(a5)
{
ffffffffc02026e4:	7159                	addi	sp,sp,-112
ffffffffc02026e6:	f85a                	sd	s6,48(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc02026e8:	00004517          	auipc	a0,0x4
ffffffffc02026ec:	03050513          	addi	a0,a0,48 # ffffffffc0206718 <default_pmm_manager+0x1a8>
    pmm_manager = &default_pmm_manager;
ffffffffc02026f0:	000a8b17          	auipc	s6,0xa8
ffffffffc02026f4:	050b0b13          	addi	s6,s6,80 # ffffffffc02aa740 <pmm_manager>
{
ffffffffc02026f8:	f486                	sd	ra,104(sp)
ffffffffc02026fa:	f0a2                	sd	s0,96(sp)
ffffffffc02026fc:	e8ca                	sd	s2,80(sp)
ffffffffc02026fe:	e4ce                	sd	s3,72(sp)
    pmm_manager = &default_pmm_manager;
ffffffffc0202700:	00fb3023          	sd	a5,0(s6)
{
ffffffffc0202704:	eca6                	sd	s1,88(sp)
ffffffffc0202706:	e0d2                	sd	s4,64(sp)
ffffffffc0202708:	fc56                	sd	s5,56(sp)
ffffffffc020270a:	f45e                	sd	s7,40(sp)
ffffffffc020270c:	f062                	sd	s8,32(sp)
ffffffffc020270e:	ec66                	sd	s9,24(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0202710:	a85fd0ef          	jal	ra,ffffffffc0200194 <cprintf>
    pmm_manager->init();
ffffffffc0202714:	000b3783          	ld	a5,0(s6)
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202718:	000a8997          	auipc	s3,0xa8
ffffffffc020271c:	03898993          	addi	s3,s3,56 # ffffffffc02aa750 <va_pa_offset>
    pmm_manager->init();
ffffffffc0202720:	679c                	ld	a5,8(a5)
ffffffffc0202722:	9782                	jalr	a5
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0202724:	57f5                	li	a5,-3
ffffffffc0202726:	07fa                	slli	a5,a5,0x1e
ffffffffc0202728:	00f9b023          	sd	a5,0(s3)
    uint64_t mem_base = get_memory_base();
ffffffffc020272c:	a2efe0ef          	jal	ra,ffffffffc020095a <get_memory_base>
ffffffffc0202730:	842a                	mv	s0,a0
    uint64_t mem_size = get_memory_size();
ffffffffc0202732:	a32fe0ef          	jal	ra,ffffffffc0200964 <get_memory_size>
    if (mem_base == 0 || mem_size == 0 || mem_base < 0x80000000UL ||
ffffffffc0202736:	800007b7          	lui	a5,0x80000
ffffffffc020273a:	fff7c793          	not	a5,a5
    uint64_t mem_size = get_memory_size();
ffffffffc020273e:	892a                	mv	s2,a0
    if (mem_base == 0 || mem_size == 0 || mem_base < 0x80000000UL ||
ffffffffc0202740:	2887f3e3          	bgeu	a5,s0,ffffffffc02031c6 <pmm_init+0xaec>
ffffffffc0202744:	280501e3          	beqz	a0,ffffffffc02031c6 <pmm_init+0xaec>
        mem_size > (uint64_t)-1 - mem_base)
ffffffffc0202748:	fff44793          	not	a5,s0
    if (mem_base == 0 || mem_size == 0 || mem_base < 0x80000000UL ||
ffffffffc020274c:	26a7ede3          	bltu	a5,a0,ffffffffc02031c6 <pmm_init+0xaec>
    uint64_t mem_end = mem_base + mem_size;
ffffffffc0202750:	47c5                	li	a5,17
ffffffffc0202752:	00a404b3          	add	s1,s0,a0
    if (mem_end > physical_limit)
ffffffffc0202756:	07ee                	slli	a5,a5,0x1b
ffffffffc0202758:	5897ea63          	bltu	a5,s1,ffffffffc0202cec <pmm_init+0x612>
    if (mem_base > PADDR(KERNBASE) || mem_end <= PADDR((uintptr_t)end))
ffffffffc020275c:	0009b783          	ld	a5,0(s3)
ffffffffc0202760:	c0200a37          	lui	s4,0xc0200
ffffffffc0202764:	40fa0733          	sub	a4,s4,a5
ffffffffc0202768:	74876f63          	bltu	a4,s0,ffffffffc0202ec6 <pmm_init+0x7ec>
ffffffffc020276c:	000a8697          	auipc	a3,0xa8
ffffffffc0202770:	00868693          	addi	a3,a3,8 # ffffffffc02aa774 <end>
ffffffffc0202774:	7346ed63          	bltu	a3,s4,ffffffffc0202eae <pmm_init+0x7d4>
ffffffffc0202778:	8e9d                	sub	a3,a3,a5
ffffffffc020277a:	7496f663          	bgeu	a3,s1,ffffffffc0202ec6 <pmm_init+0x7ec>
    cprintf("physical memory map:\n");
ffffffffc020277e:	00004517          	auipc	a0,0x4
ffffffffc0202782:	03a50513          	addi	a0,a0,58 # ffffffffc02067b8 <default_pmm_manager+0x248>
ffffffffc0202786:	a0ffd0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("  memory: 0x%016lx, [0x%016lx, 0x%016lx].\n", mem_size, mem_base,
ffffffffc020278a:	fff48693          	addi	a3,s1,-1 # fffffffffff7ffff <end+0x3fcd588b>
ffffffffc020278e:	85ca                	mv	a1,s2
ffffffffc0202790:	8622                	mv	a2,s0
ffffffffc0202792:	00004517          	auipc	a0,0x4
ffffffffc0202796:	03e50513          	addi	a0,a0,62 # ffffffffc02067d0 <default_pmm_manager+0x260>
ffffffffc020279a:	9fbfd0ef          	jal	ra,ffffffffc0200194 <cprintf>
    npage = ROUNDDOWN(mem_end, PGSIZE) / PGSIZE;
ffffffffc020279e:	000a9517          	auipc	a0,0xa9
ffffffffc02027a2:	fd550513          	addi	a0,a0,-43 # ffffffffc02ab773 <end+0xfff>
ffffffffc02027a6:	76fd                	lui	a3,0xfffff
ffffffffc02027a8:	00c4d713          	srli	a4,s1,0xc
ffffffffc02027ac:	000a8917          	auipc	s2,0xa8
ffffffffc02027b0:	f8490913          	addi	s2,s2,-124 # ffffffffc02aa730 <npage>
ffffffffc02027b4:	8d75                	and	a0,a0,a3
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc02027b6:	000a8b97          	auipc	s7,0xa8
ffffffffc02027ba:	f82b8b93          	addi	s7,s7,-126 # ffffffffc02aa738 <pages>
    npage = ROUNDDOWN(mem_end, PGSIZE) / PGSIZE;
ffffffffc02027be:	00e93023          	sd	a4,0(s2)
    size_t nr_desc = npage - nbase;
ffffffffc02027c2:	fff807b7          	lui	a5,0xfff80
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc02027c6:	00abb023          	sd	a0,0(s7)
    size_t nr_desc = npage - nbase;
ffffffffc02027ca:	973e                	add	a4,a4,a5
    uintptr_t desc_start = PADDR((uintptr_t)pages);
ffffffffc02027cc:	6d456463          	bltu	a0,s4,ffffffffc0202e94 <pmm_init+0x7ba>
ffffffffc02027d0:	0009b783          	ld	a5,0(s3)
ffffffffc02027d4:	40f506b3          	sub	a3,a0,a5
    if (desc_start > mem_end || nr_desc > (mem_end - desc_start) / sizeof(struct Page))
ffffffffc02027d8:	6ad4e263          	bltu	s1,a3,ffffffffc0202e7c <pmm_init+0x7a2>
ffffffffc02027dc:	8f89                	sub	a5,a5,a0
ffffffffc02027de:	97a6                	add	a5,a5,s1
ffffffffc02027e0:	8399                	srli	a5,a5,0x6
ffffffffc02027e2:	68e7ed63          	bltu	a5,a4,ffffffffc0202e7c <pmm_init+0x7a2>
    for (i = 0; i < nr_desc; i++)
ffffffffc02027e6:	4781                	li	a5,0
ffffffffc02027e8:	4605                	li	a2,1
ffffffffc02027ea:	c315                	beqz	a4,ffffffffc020280e <pmm_init+0x134>
        struct Page *p = pages + i;
ffffffffc02027ec:	00679693          	slli	a3,a5,0x6
ffffffffc02027f0:	96aa                	add	a3,a3,a0
        p->flags = 0;
ffffffffc02027f2:	0006b423          	sd	zero,8(a3) # fffffffffffff008 <end+0x3fd54894>
        p->property = 0;
ffffffffc02027f6:	0006a823          	sw	zero,16(a3)
    page->ref = val;
ffffffffc02027fa:	0006a023          	sw	zero,0(a3)
ffffffffc02027fe:	06a1                	addi	a3,a3,8
ffffffffc0202800:	40c6b02f          	amoor.d	zero,a2,(a3)
    for (i = 0; i < nr_desc; i++)
ffffffffc0202804:	0785                	addi	a5,a5,1
        struct Page *p = pages + i;
ffffffffc0202806:	000bb503          	ld	a0,0(s7)
    for (i = 0; i < nr_desc; i++)
ffffffffc020280a:	fef711e3          	bne	a4,a5,ffffffffc02027ec <pmm_init+0x112>
    uintptr_t free_start = ROUNDUP(PADDR(pages + nr_desc), PGSIZE);
ffffffffc020280e:	071a                	slli	a4,a4,0x6
ffffffffc0202810:	00e506b3          	add	a3,a0,a4
ffffffffc0202814:	c02007b7          	lui	a5,0xc0200
ffffffffc0202818:	6cf6ef63          	bltu	a3,a5,ffffffffc0202ef6 <pmm_init+0x81c>
ffffffffc020281c:	0009b603          	ld	a2,0(s3)
ffffffffc0202820:	6785                	lui	a5,0x1
    uintptr_t free_end = npage * PGSIZE;
ffffffffc0202822:	00093703          	ld	a4,0(s2)
    uintptr_t free_start = ROUNDUP(PADDR(pages + nr_desc), PGSIZE);
ffffffffc0202826:	17fd                	addi	a5,a5,-1
ffffffffc0202828:	8f91                	sub	a5,a5,a2
ffffffffc020282a:	96be                	add	a3,a3,a5
ffffffffc020282c:	77fd                	lui	a5,0xfffff
ffffffffc020282e:	8efd                	and	a3,a3,a5
    uintptr_t free_end = npage * PGSIZE;
ffffffffc0202830:	00c71793          	slli	a5,a4,0xc
    if (free_start < free_end)
ffffffffc0202834:	4ef6ee63          	bltu	a3,a5,ffffffffc0202d30 <pmm_init+0x656>
    return page;
}

static void check_alloc_page(void)
{
    pmm_manager->check();
ffffffffc0202838:	000b3783          	ld	a5,0(s6)
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc020283c:	000a8497          	auipc	s1,0xa8
ffffffffc0202840:	eec48493          	addi	s1,s1,-276 # ffffffffc02aa728 <boot_pgdir_va>
    pmm_manager->check();
ffffffffc0202844:	7b9c                	ld	a5,48(a5)
ffffffffc0202846:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc0202848:	00004517          	auipc	a0,0x4
ffffffffc020284c:	ff050513          	addi	a0,a0,-16 # ffffffffc0206838 <default_pmm_manager+0x2c8>
ffffffffc0202850:	945fd0ef          	jal	ra,ffffffffc0200194 <cprintf>
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc0202854:	00007697          	auipc	a3,0x7
ffffffffc0202858:	7ac68693          	addi	a3,a3,1964 # ffffffffc020a000 <boot_page_table_sv39>
ffffffffc020285c:	e094                	sd	a3,0(s1)
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc020285e:	c02007b7          	lui	a5,0xc0200
ffffffffc0202862:	66f6ee63          	bltu	a3,a5,ffffffffc0202ede <pmm_init+0x804>
ffffffffc0202866:	0009b783          	ld	a5,0(s3)
ffffffffc020286a:	8e9d                	sub	a3,a3,a5
ffffffffc020286c:	000a8797          	auipc	a5,0xa8
ffffffffc0202870:	ead7ba23          	sd	a3,-332(a5) # ffffffffc02aa720 <boot_pgdir_pa>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202874:	100027f3          	csrr	a5,sstatus
ffffffffc0202878:	8b89                	andi	a5,a5,2
ffffffffc020287a:	4a079163          	bnez	a5,ffffffffc0202d1c <pmm_init+0x642>
        ret = pmm_manager->nr_free_pages();
ffffffffc020287e:	000b3783          	ld	a5,0(s6)
ffffffffc0202882:	779c                	ld	a5,40(a5)
ffffffffc0202884:	9782                	jalr	a5
ffffffffc0202886:	842a                	mv	s0,a0
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();

    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0202888:	00093703          	ld	a4,0(s2)
ffffffffc020288c:	c80007b7          	lui	a5,0xc8000
ffffffffc0202890:	83b1                	srli	a5,a5,0xc
ffffffffc0202892:	70e7ee63          	bltu	a5,a4,ffffffffc0202fae <pmm_init+0x8d4>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0202896:	6088                	ld	a0,0(s1)
ffffffffc0202898:	6e050b63          	beqz	a0,ffffffffc0202f8e <pmm_init+0x8b4>
ffffffffc020289c:	03451793          	slli	a5,a0,0x34
ffffffffc02028a0:	6e079763          	bnez	a5,ffffffffc0202f8e <pmm_init+0x8b4>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc02028a4:	4601                	li	a2,0
ffffffffc02028a6:	4581                	li	a1,0
ffffffffc02028a8:	865ff0ef          	jal	ra,ffffffffc020210c <get_page>
ffffffffc02028ac:	6c051163          	bnez	a0,ffffffffc0202f6e <pmm_init+0x894>
ffffffffc02028b0:	100027f3          	csrr	a5,sstatus
ffffffffc02028b4:	8b89                	andi	a5,a5,2
ffffffffc02028b6:	44079863          	bnez	a5,ffffffffc0202d06 <pmm_init+0x62c>
        page = pmm_manager->alloc_pages(n);
ffffffffc02028ba:	000b3783          	ld	a5,0(s6)
ffffffffc02028be:	4505                	li	a0,1
ffffffffc02028c0:	6f9c                	ld	a5,24(a5)
ffffffffc02028c2:	9782                	jalr	a5
ffffffffc02028c4:	8a2a                	mv	s4,a0

    struct Page *p1, *p2;
    p1 = alloc_page();
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc02028c6:	6088                	ld	a0,0(s1)
ffffffffc02028c8:	4681                	li	a3,0
ffffffffc02028ca:	4601                	li	a2,0
ffffffffc02028cc:	85d2                	mv	a1,s4
ffffffffc02028ce:	d07ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc02028d2:	64051e63          	bnez	a0,ffffffffc0202f2e <pmm_init+0x854>

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc02028d6:	6088                	ld	a0,0(s1)
ffffffffc02028d8:	4601                	li	a2,0
ffffffffc02028da:	4581                	li	a1,0
ffffffffc02028dc:	e08ff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
ffffffffc02028e0:	62050763          	beqz	a0,ffffffffc0202f0e <pmm_init+0x834>
    assert(pte2page(*ptep) == p1);
ffffffffc02028e4:	611c                	ld	a5,0(a0)
    if (!(pte & PTE_V))
ffffffffc02028e6:	0017f713          	andi	a4,a5,1
ffffffffc02028ea:	58070763          	beqz	a4,ffffffffc0202e78 <pmm_init+0x79e>
    if (PPN(pa) >= npage)
ffffffffc02028ee:	00093703          	ld	a4,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc02028f2:	078a                	slli	a5,a5,0x2
ffffffffc02028f4:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02028f6:	56e7ff63          	bgeu	a5,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc02028fa:	000bb683          	ld	a3,0(s7)
ffffffffc02028fe:	fff80637          	lui	a2,0xfff80
ffffffffc0202902:	97b2                	add	a5,a5,a2
ffffffffc0202904:	079a                	slli	a5,a5,0x6
ffffffffc0202906:	97b6                	add	a5,a5,a3
ffffffffc0202908:	18fa16e3          	bne	s4,a5,ffffffffc0203294 <pmm_init+0xbba>
    assert(page_ref(p1) == 1);
ffffffffc020290c:	000a2683          	lw	a3,0(s4) # ffffffffc0200000 <kern_entry>
ffffffffc0202910:	4785                	li	a5,1
ffffffffc0202912:	16f691e3          	bne	a3,a5,ffffffffc0203274 <pmm_init+0xb9a>

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc0202916:	6088                	ld	a0,0(s1)
ffffffffc0202918:	77fd                	lui	a5,0xfffff
ffffffffc020291a:	6114                	ld	a3,0(a0)
ffffffffc020291c:	068a                	slli	a3,a3,0x2
ffffffffc020291e:	8efd                	and	a3,a3,a5
ffffffffc0202920:	00c6d613          	srli	a2,a3,0xc
ffffffffc0202924:	12e67ce3          	bgeu	a2,a4,ffffffffc020325c <pmm_init+0xb82>
ffffffffc0202928:	0009bc03          	ld	s8,0(s3)
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc020292c:	96e2                	add	a3,a3,s8
ffffffffc020292e:	0006ba83          	ld	s5,0(a3)
ffffffffc0202932:	0a8a                	slli	s5,s5,0x2
ffffffffc0202934:	00fafab3          	and	s5,s5,a5
ffffffffc0202938:	00cad793          	srli	a5,s5,0xc
ffffffffc020293c:	10e7f3e3          	bgeu	a5,a4,ffffffffc0203242 <pmm_init+0xb68>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202940:	4601                	li	a2,0
ffffffffc0202942:	6585                	lui	a1,0x1
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0202944:	9ae2                	add	s5,s5,s8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202946:	d9eff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc020294a:	0aa1                	addi	s5,s5,8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc020294c:	61551163          	bne	a0,s5,ffffffffc0202f4e <pmm_init+0x874>
ffffffffc0202950:	100027f3          	csrr	a5,sstatus
ffffffffc0202954:	8b89                	andi	a5,a5,2
ffffffffc0202956:	38079d63          	bnez	a5,ffffffffc0202cf0 <pmm_init+0x616>
        page = pmm_manager->alloc_pages(n);
ffffffffc020295a:	000b3783          	ld	a5,0(s6)
ffffffffc020295e:	4505                	li	a0,1
ffffffffc0202960:	6f9c                	ld	a5,24(a5)
ffffffffc0202962:	9782                	jalr	a5
ffffffffc0202964:	8c2a                	mv	s8,a0

    p2 = alloc_page();
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0202966:	6088                	ld	a0,0(s1)
ffffffffc0202968:	46d1                	li	a3,20
ffffffffc020296a:	6605                	lui	a2,0x1
ffffffffc020296c:	85e2                	mv	a1,s8
ffffffffc020296e:	c67ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc0202972:	0a0518e3          	bnez	a0,ffffffffc0203222 <pmm_init+0xb48>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202976:	6088                	ld	a0,0(s1)
ffffffffc0202978:	4601                	li	a2,0
ffffffffc020297a:	6585                	lui	a1,0x1
ffffffffc020297c:	d68ff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
ffffffffc0202980:	080501e3          	beqz	a0,ffffffffc0203202 <pmm_init+0xb28>
    assert(*ptep & PTE_U);
ffffffffc0202984:	611c                	ld	a5,0(a0)
ffffffffc0202986:	0107f713          	andi	a4,a5,16
ffffffffc020298a:	200705e3          	beqz	a4,ffffffffc0203394 <pmm_init+0xcba>
    assert(*ptep & PTE_W);
ffffffffc020298e:	8b91                	andi	a5,a5,4
ffffffffc0202990:	1e0782e3          	beqz	a5,ffffffffc0203374 <pmm_init+0xc9a>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0202994:	6088                	ld	a0,0(s1)
ffffffffc0202996:	611c                	ld	a5,0(a0)
ffffffffc0202998:	8bc1                	andi	a5,a5,16
ffffffffc020299a:	1a078de3          	beqz	a5,ffffffffc0203354 <pmm_init+0xc7a>
    assert(page_ref(p2) == 1);
ffffffffc020299e:	000c2703          	lw	a4,0(s8)
ffffffffc02029a2:	4785                	li	a5,1
ffffffffc02029a4:	18f718e3          	bne	a4,a5,ffffffffc0203334 <pmm_init+0xc5a>

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc02029a8:	4681                	li	a3,0
ffffffffc02029aa:	6605                	lui	a2,0x1
ffffffffc02029ac:	85d2                	mv	a1,s4
ffffffffc02029ae:	c27ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc02029b2:	160511e3          	bnez	a0,ffffffffc0203314 <pmm_init+0xc3a>
    assert(page_ref(p1) == 2);
ffffffffc02029b6:	000a2703          	lw	a4,0(s4)
ffffffffc02029ba:	4789                	li	a5,2
ffffffffc02029bc:	12f71ce3          	bne	a4,a5,ffffffffc02032f4 <pmm_init+0xc1a>
    assert(page_ref(p2) == 0);
ffffffffc02029c0:	000c2783          	lw	a5,0(s8)
ffffffffc02029c4:	100798e3          	bnez	a5,ffffffffc02032d4 <pmm_init+0xbfa>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc02029c8:	6088                	ld	a0,0(s1)
ffffffffc02029ca:	4601                	li	a2,0
ffffffffc02029cc:	6585                	lui	a1,0x1
ffffffffc02029ce:	d16ff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
ffffffffc02029d2:	0e0501e3          	beqz	a0,ffffffffc02032b4 <pmm_init+0xbda>
    assert(pte2page(*ptep) == p1);
ffffffffc02029d6:	6118                	ld	a4,0(a0)
    if (!(pte & PTE_V))
ffffffffc02029d8:	00177793          	andi	a5,a4,1
ffffffffc02029dc:	48078e63          	beqz	a5,ffffffffc0202e78 <pmm_init+0x79e>
    if (PPN(pa) >= npage)
ffffffffc02029e0:	00093683          	ld	a3,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc02029e4:	00271793          	slli	a5,a4,0x2
ffffffffc02029e8:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02029ea:	48d7f563          	bgeu	a5,a3,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc02029ee:	000bb683          	ld	a3,0(s7)
ffffffffc02029f2:	fff80ab7          	lui	s5,0xfff80
ffffffffc02029f6:	97d6                	add	a5,a5,s5
ffffffffc02029f8:	079a                	slli	a5,a5,0x6
ffffffffc02029fa:	97b6                	add	a5,a5,a3
ffffffffc02029fc:	7afa1563          	bne	s4,a5,ffffffffc02031a6 <pmm_init+0xacc>
    assert((*ptep & PTE_U) == 0);
ffffffffc0202a00:	8b41                	andi	a4,a4,16
ffffffffc0202a02:	78071263          	bnez	a4,ffffffffc0203186 <pmm_init+0xaac>

    page_remove(boot_pgdir_va, 0x0);
ffffffffc0202a06:	6088                	ld	a0,0(s1)
ffffffffc0202a08:	4581                	li	a1,0
ffffffffc0202a0a:	b2fff0ef          	jal	ra,ffffffffc0202538 <page_remove>
    assert(page_ref(p1) == 1);
ffffffffc0202a0e:	000a2c83          	lw	s9,0(s4)
ffffffffc0202a12:	4785                	li	a5,1
ffffffffc0202a14:	74fc9963          	bne	s9,a5,ffffffffc0203166 <pmm_init+0xa8c>
    assert(page_ref(p2) == 0);
ffffffffc0202a18:	000c2783          	lw	a5,0(s8)
ffffffffc0202a1c:	72079563          	bnez	a5,ffffffffc0203146 <pmm_init+0xa6c>

    page_remove(boot_pgdir_va, PGSIZE);
ffffffffc0202a20:	6088                	ld	a0,0(s1)
ffffffffc0202a22:	6585                	lui	a1,0x1
ffffffffc0202a24:	b15ff0ef          	jal	ra,ffffffffc0202538 <page_remove>
    assert(page_ref(p1) == 0);
ffffffffc0202a28:	000a2783          	lw	a5,0(s4)
ffffffffc0202a2c:	6e079d63          	bnez	a5,ffffffffc0203126 <pmm_init+0xa4c>
    assert(page_ref(p2) == 0);
ffffffffc0202a30:	000c2783          	lw	a5,0(s8)
ffffffffc0202a34:	6c079963          	bnez	a5,ffffffffc0203106 <pmm_init+0xa2c>

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0202a38:	0004ba03          	ld	s4,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202a3c:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202a40:	000a3683          	ld	a3,0(s4)
ffffffffc0202a44:	068a                	slli	a3,a3,0x2
ffffffffc0202a46:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0202a48:	42e6f663          	bgeu	a3,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc0202a4c:	000bb503          	ld	a0,0(s7)
ffffffffc0202a50:	96d6                	add	a3,a3,s5
ffffffffc0202a52:	069a                	slli	a3,a3,0x6
    return page->ref;
ffffffffc0202a54:	00d507b3          	add	a5,a0,a3
ffffffffc0202a58:	439c                	lw	a5,0(a5)
ffffffffc0202a5a:	69979663          	bne	a5,s9,ffffffffc02030e6 <pmm_init+0xa0c>
    return page - pages + nbase;
ffffffffc0202a5e:	8699                	srai	a3,a3,0x6
ffffffffc0202a60:	000805b7          	lui	a1,0x80
ffffffffc0202a64:	96ae                	add	a3,a3,a1
    return KADDR(page2pa(page));
ffffffffc0202a66:	00c69613          	slli	a2,a3,0xc
ffffffffc0202a6a:	8231                	srli	a2,a2,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0202a6c:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202a6e:	66e67063          	bgeu	a2,a4,ffffffffc02030ce <pmm_init+0x9f4>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
ffffffffc0202a72:	0009b603          	ld	a2,0(s3)
ffffffffc0202a76:	96b2                	add	a3,a3,a2
    return pa2page(PDE_ADDR(pde));
ffffffffc0202a78:	629c                	ld	a5,0(a3)
ffffffffc0202a7a:	078a                	slli	a5,a5,0x2
ffffffffc0202a7c:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202a7e:	3ee7fb63          	bgeu	a5,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc0202a82:	8f8d                	sub	a5,a5,a1
ffffffffc0202a84:	079a                	slli	a5,a5,0x6
ffffffffc0202a86:	953e                	add	a0,a0,a5
ffffffffc0202a88:	100027f3          	csrr	a5,sstatus
ffffffffc0202a8c:	8b89                	andi	a5,a5,2
ffffffffc0202a8e:	30079263          	bnez	a5,ffffffffc0202d92 <pmm_init+0x6b8>
        pmm_manager->free_pages(base, n);
ffffffffc0202a92:	000b3783          	ld	a5,0(s6)
ffffffffc0202a96:	4585                	li	a1,1
ffffffffc0202a98:	739c                	ld	a5,32(a5)
ffffffffc0202a9a:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202a9c:	000a3783          	ld	a5,0(s4)
    if (PPN(pa) >= npage)
ffffffffc0202aa0:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202aa4:	078a                	slli	a5,a5,0x2
ffffffffc0202aa6:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202aa8:	3ce7f663          	bgeu	a5,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc0202aac:	000bb503          	ld	a0,0(s7)
ffffffffc0202ab0:	fff80737          	lui	a4,0xfff80
ffffffffc0202ab4:	97ba                	add	a5,a5,a4
ffffffffc0202ab6:	079a                	slli	a5,a5,0x6
ffffffffc0202ab8:	953e                	add	a0,a0,a5
ffffffffc0202aba:	100027f3          	csrr	a5,sstatus
ffffffffc0202abe:	8b89                	andi	a5,a5,2
ffffffffc0202ac0:	2a079d63          	bnez	a5,ffffffffc0202d7a <pmm_init+0x6a0>
ffffffffc0202ac4:	000b3783          	ld	a5,0(s6)
ffffffffc0202ac8:	4585                	li	a1,1
ffffffffc0202aca:	739c                	ld	a5,32(a5)
ffffffffc0202acc:	9782                	jalr	a5
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202ace:	609c                	ld	a5,0(s1)
ffffffffc0202ad0:	0007b023          	sd	zero,0(a5) # fffffffffffff000 <end+0x3fd5488c>
    asm volatile("sfence.vma");
ffffffffc0202ad4:	12000073          	sfence.vma
ffffffffc0202ad8:	100027f3          	csrr	a5,sstatus
ffffffffc0202adc:	8b89                	andi	a5,a5,2
ffffffffc0202ade:	28079463          	bnez	a5,ffffffffc0202d66 <pmm_init+0x68c>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202ae2:	000b3783          	ld	a5,0(s6)
ffffffffc0202ae6:	779c                	ld	a5,40(a5)
ffffffffc0202ae8:	9782                	jalr	a5
ffffffffc0202aea:	8a2a                	mv	s4,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202aec:	51441163          	bne	s0,s4,ffffffffc0202fee <pmm_init+0x914>

    cprintf("check_pgdir() succeeded!\n");
ffffffffc0202af0:	00004517          	auipc	a0,0x4
ffffffffc0202af4:	07050513          	addi	a0,a0,112 # ffffffffc0206b60 <default_pmm_manager+0x5f0>
ffffffffc0202af8:	e9cfd0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc0202afc:	100027f3          	csrr	a5,sstatus
ffffffffc0202b00:	8b89                	andi	a5,a5,2
ffffffffc0202b02:	24079863          	bnez	a5,ffffffffc0202d52 <pmm_init+0x678>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202b06:	000b3783          	ld	a5,0(s6)
ffffffffc0202b0a:	779c                	ld	a5,40(a5)
ffffffffc0202b0c:	9782                	jalr	a5
ffffffffc0202b0e:	8c2a                	mv	s8,a0
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202b10:	00093703          	ld	a4,0(s2)
ffffffffc0202b14:	c0200437          	lui	s0,0xc0200
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202b18:	7afd                	lui	s5,0xfffff
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202b1a:	00c71793          	slli	a5,a4,0xc
ffffffffc0202b1e:	6a05                	lui	s4,0x1
ffffffffc0202b20:	02f47c63          	bgeu	s0,a5,ffffffffc0202b58 <pmm_init+0x47e>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202b24:	00c45793          	srli	a5,s0,0xc
ffffffffc0202b28:	6088                	ld	a0,0(s1)
ffffffffc0202b2a:	2ee7f863          	bgeu	a5,a4,ffffffffc0202e1a <pmm_init+0x740>
ffffffffc0202b2e:	0009b583          	ld	a1,0(s3)
ffffffffc0202b32:	4601                	li	a2,0
ffffffffc0202b34:	95a2                	add	a1,a1,s0
ffffffffc0202b36:	baeff0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
ffffffffc0202b3a:	30050d63          	beqz	a0,ffffffffc0202e54 <pmm_init+0x77a>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202b3e:	611c                	ld	a5,0(a0)
ffffffffc0202b40:	078a                	slli	a5,a5,0x2
ffffffffc0202b42:	0157f7b3          	and	a5,a5,s5
ffffffffc0202b46:	2e879763          	bne	a5,s0,ffffffffc0202e34 <pmm_init+0x75a>
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0202b4a:	00093703          	ld	a4,0(s2)
ffffffffc0202b4e:	9452                	add	s0,s0,s4
ffffffffc0202b50:	00c71793          	slli	a5,a4,0xc
ffffffffc0202b54:	fcf468e3          	bltu	s0,a5,ffffffffc0202b24 <pmm_init+0x44a>
    }

    assert(boot_pgdir_va[0] == 0);
ffffffffc0202b58:	609c                	ld	a5,0(s1)
ffffffffc0202b5a:	639c                	ld	a5,0(a5)
ffffffffc0202b5c:	46079963          	bnez	a5,ffffffffc0202fce <pmm_init+0x8f4>
ffffffffc0202b60:	100027f3          	csrr	a5,sstatus
ffffffffc0202b64:	8b89                	andi	a5,a5,2
ffffffffc0202b66:	24079263          	bnez	a5,ffffffffc0202daa <pmm_init+0x6d0>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202b6a:	000b3783          	ld	a5,0(s6)
ffffffffc0202b6e:	4505                	li	a0,1
ffffffffc0202b70:	6f9c                	ld	a5,24(a5)
ffffffffc0202b72:	9782                	jalr	a5
ffffffffc0202b74:	8a2a                	mv	s4,a0

    struct Page *p;
    p = alloc_page();
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0202b76:	6088                	ld	a0,0(s1)
ffffffffc0202b78:	4699                	li	a3,6
ffffffffc0202b7a:	10000613          	li	a2,256
ffffffffc0202b7e:	85d2                	mv	a1,s4
ffffffffc0202b80:	a55ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc0202b84:	4a051563          	bnez	a0,ffffffffc020302e <pmm_init+0x954>
    assert(page_ref(p) == 1);
ffffffffc0202b88:	000a2703          	lw	a4,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x8bb0>
ffffffffc0202b8c:	4785                	li	a5,1
ffffffffc0202b8e:	48f71063          	bne	a4,a5,ffffffffc020300e <pmm_init+0x934>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0202b92:	6088                	ld	a0,0(s1)
ffffffffc0202b94:	6405                	lui	s0,0x1
ffffffffc0202b96:	4699                	li	a3,6
ffffffffc0202b98:	10040613          	addi	a2,s0,256 # 1100 <_binary_obj___user_faultread_out_size-0x8ab0>
ffffffffc0202b9c:	85d2                	mv	a1,s4
ffffffffc0202b9e:	a37ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc0202ba2:	50051663          	bnez	a0,ffffffffc02030ae <pmm_init+0x9d4>
    assert(page_ref(p) == 2);
ffffffffc0202ba6:	000a2703          	lw	a4,0(s4)
ffffffffc0202baa:	4789                	li	a5,2
ffffffffc0202bac:	4ef71163          	bne	a4,a5,ffffffffc020308e <pmm_init+0x9b4>

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
ffffffffc0202bb0:	00004597          	auipc	a1,0x4
ffffffffc0202bb4:	0f858593          	addi	a1,a1,248 # ffffffffc0206ca8 <default_pmm_manager+0x738>
ffffffffc0202bb8:	10000513          	li	a0,256
ffffffffc0202bbc:	20b020ef          	jal	ra,ffffffffc02055c6 <strcpy>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0202bc0:	10040593          	addi	a1,s0,256
ffffffffc0202bc4:	10000513          	li	a0,256
ffffffffc0202bc8:	211020ef          	jal	ra,ffffffffc02055d8 <strcmp>
ffffffffc0202bcc:	4a051163          	bnez	a0,ffffffffc020306e <pmm_init+0x994>
    return page - pages + nbase;
ffffffffc0202bd0:	000bb683          	ld	a3,0(s7)
ffffffffc0202bd4:	00080737          	lui	a4,0x80
    return KADDR(page2pa(page));
ffffffffc0202bd8:	547d                	li	s0,-1
    return page - pages + nbase;
ffffffffc0202bda:	40da06b3          	sub	a3,s4,a3
ffffffffc0202bde:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0202be0:	00093783          	ld	a5,0(s2)
    return page - pages + nbase;
ffffffffc0202be4:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0202be6:	8031                	srli	s0,s0,0xc
ffffffffc0202be8:	0086f733          	and	a4,a3,s0
    return page2ppn(page) << PGSHIFT;
ffffffffc0202bec:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202bee:	4ef77063          	bgeu	a4,a5,ffffffffc02030ce <pmm_init+0x9f4>

    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202bf2:	0009b783          	ld	a5,0(s3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202bf6:	10000513          	li	a0,256
    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202bfa:	96be                	add	a3,a3,a5
ffffffffc0202bfc:	10068023          	sb	zero,256(a3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202c00:	191020ef          	jal	ra,ffffffffc0205590 <strlen>
ffffffffc0202c04:	44051563          	bnez	a0,ffffffffc020304e <pmm_init+0x974>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
ffffffffc0202c08:	0004ba83          	ld	s5,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202c0c:	00093783          	ld	a5,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c10:	000ab683          	ld	a3,0(s5) # fffffffffffff000 <end+0x3fd5488c>
ffffffffc0202c14:	068a                	slli	a3,a3,0x2
ffffffffc0202c16:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c18:	24f6fe63          	bgeu	a3,a5,ffffffffc0202e74 <pmm_init+0x79a>
    return KADDR(page2pa(page));
ffffffffc0202c1c:	8c75                	and	s0,s0,a3
    return page2ppn(page) << PGSHIFT;
ffffffffc0202c1e:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202c20:	4af47763          	bgeu	s0,a5,ffffffffc02030ce <pmm_init+0x9f4>
ffffffffc0202c24:	0009b403          	ld	s0,0(s3)
ffffffffc0202c28:	9436                	add	s0,s0,a3
ffffffffc0202c2a:	100027f3          	csrr	a5,sstatus
ffffffffc0202c2e:	8b89                	andi	a5,a5,2
ffffffffc0202c30:	1c079a63          	bnez	a5,ffffffffc0202e04 <pmm_init+0x72a>
        pmm_manager->free_pages(base, n);
ffffffffc0202c34:	000b3783          	ld	a5,0(s6)
ffffffffc0202c38:	4585                	li	a1,1
ffffffffc0202c3a:	8552                	mv	a0,s4
ffffffffc0202c3c:	739c                	ld	a5,32(a5)
ffffffffc0202c3e:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c40:	601c                	ld	a5,0(s0)
    if (PPN(pa) >= npage)
ffffffffc0202c42:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c46:	078a                	slli	a5,a5,0x2
ffffffffc0202c48:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c4a:	22e7f563          	bgeu	a5,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c4e:	000bb503          	ld	a0,0(s7)
ffffffffc0202c52:	fff80737          	lui	a4,0xfff80
ffffffffc0202c56:	97ba                	add	a5,a5,a4
ffffffffc0202c58:	079a                	slli	a5,a5,0x6
ffffffffc0202c5a:	953e                	add	a0,a0,a5
ffffffffc0202c5c:	100027f3          	csrr	a5,sstatus
ffffffffc0202c60:	8b89                	andi	a5,a5,2
ffffffffc0202c62:	18079563          	bnez	a5,ffffffffc0202dec <pmm_init+0x712>
ffffffffc0202c66:	000b3783          	ld	a5,0(s6)
ffffffffc0202c6a:	4585                	li	a1,1
ffffffffc0202c6c:	739c                	ld	a5,32(a5)
ffffffffc0202c6e:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c70:	000ab783          	ld	a5,0(s5)
    if (PPN(pa) >= npage)
ffffffffc0202c74:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202c78:	078a                	slli	a5,a5,0x2
ffffffffc0202c7a:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202c7c:	1ee7fc63          	bgeu	a5,a4,ffffffffc0202e74 <pmm_init+0x79a>
    return &pages[PPN(pa) - nbase];
ffffffffc0202c80:	000bb503          	ld	a0,0(s7)
ffffffffc0202c84:	fff80737          	lui	a4,0xfff80
ffffffffc0202c88:	97ba                	add	a5,a5,a4
ffffffffc0202c8a:	079a                	slli	a5,a5,0x6
ffffffffc0202c8c:	953e                	add	a0,a0,a5
ffffffffc0202c8e:	100027f3          	csrr	a5,sstatus
ffffffffc0202c92:	8b89                	andi	a5,a5,2
ffffffffc0202c94:	14079063          	bnez	a5,ffffffffc0202dd4 <pmm_init+0x6fa>
ffffffffc0202c98:	000b3783          	ld	a5,0(s6)
ffffffffc0202c9c:	4585                	li	a1,1
ffffffffc0202c9e:	739c                	ld	a5,32(a5)
ffffffffc0202ca0:	9782                	jalr	a5
    free_page(p);
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202ca2:	609c                	ld	a5,0(s1)
ffffffffc0202ca4:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma");
ffffffffc0202ca8:	12000073          	sfence.vma
ffffffffc0202cac:	100027f3          	csrr	a5,sstatus
ffffffffc0202cb0:	8b89                	andi	a5,a5,2
ffffffffc0202cb2:	10079763          	bnez	a5,ffffffffc0202dc0 <pmm_init+0x6e6>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202cb6:	000b3783          	ld	a5,0(s6)
ffffffffc0202cba:	779c                	ld	a5,40(a5)
ffffffffc0202cbc:	9782                	jalr	a5
ffffffffc0202cbe:	842a                	mv	s0,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202cc0:	528c1163          	bne	s8,s0,ffffffffc02031e2 <pmm_init+0xb08>

    cprintf("check_boot_pgdir() succeeded!\n");
ffffffffc0202cc4:	00004517          	auipc	a0,0x4
ffffffffc0202cc8:	05c50513          	addi	a0,a0,92 # ffffffffc0206d20 <default_pmm_manager+0x7b0>
ffffffffc0202ccc:	cc8fd0ef          	jal	ra,ffffffffc0200194 <cprintf>
}
ffffffffc0202cd0:	7406                	ld	s0,96(sp)
ffffffffc0202cd2:	70a6                	ld	ra,104(sp)
ffffffffc0202cd4:	64e6                	ld	s1,88(sp)
ffffffffc0202cd6:	6946                	ld	s2,80(sp)
ffffffffc0202cd8:	69a6                	ld	s3,72(sp)
ffffffffc0202cda:	6a06                	ld	s4,64(sp)
ffffffffc0202cdc:	7ae2                	ld	s5,56(sp)
ffffffffc0202cde:	7b42                	ld	s6,48(sp)
ffffffffc0202ce0:	7ba2                	ld	s7,40(sp)
ffffffffc0202ce2:	7c02                	ld	s8,32(sp)
ffffffffc0202ce4:	6ce2                	ld	s9,24(sp)
ffffffffc0202ce6:	6165                	addi	sp,sp,112
    kmalloc_init();
ffffffffc0202ce8:	f47fe06f          	j	ffffffffc0201c2e <kmalloc_init>
ffffffffc0202cec:	84be                	mv	s1,a5
ffffffffc0202cee:	b4bd                	j	ffffffffc020275c <pmm_init+0x82>
        intr_disable();
ffffffffc0202cf0:	c85fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202cf4:	000b3783          	ld	a5,0(s6)
ffffffffc0202cf8:	4505                	li	a0,1
ffffffffc0202cfa:	6f9c                	ld	a5,24(a5)
ffffffffc0202cfc:	9782                	jalr	a5
ffffffffc0202cfe:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202d00:	c6ffd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d04:	b18d                	j	ffffffffc0202966 <pmm_init+0x28c>
        intr_disable();
ffffffffc0202d06:	c6ffd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202d0a:	000b3783          	ld	a5,0(s6)
ffffffffc0202d0e:	4505                	li	a0,1
ffffffffc0202d10:	6f9c                	ld	a5,24(a5)
ffffffffc0202d12:	9782                	jalr	a5
ffffffffc0202d14:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202d16:	c59fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d1a:	b675                	j	ffffffffc02028c6 <pmm_init+0x1ec>
        intr_disable();
ffffffffc0202d1c:	c59fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202d20:	000b3783          	ld	a5,0(s6)
ffffffffc0202d24:	779c                	ld	a5,40(a5)
ffffffffc0202d26:	9782                	jalr	a5
ffffffffc0202d28:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202d2a:	c45fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d2e:	bea9                	j	ffffffffc0202888 <pmm_init+0x1ae>
    if (PPN(pa) >= npage)
ffffffffc0202d30:	00c6d613          	srli	a2,a3,0xc
ffffffffc0202d34:	14e67063          	bgeu	a2,a4,ffffffffc0202e74 <pmm_init+0x79a>
    pmm_manager->init_memmap(base, n);
ffffffffc0202d38:	000b3583          	ld	a1,0(s6)
    return &pages[PPN(pa) - nbase];
ffffffffc0202d3c:	fff80737          	lui	a4,0xfff80
ffffffffc0202d40:	9732                	add	a4,a4,a2
ffffffffc0202d42:	6990                	ld	a2,16(a1)
        init_memmap(pa2page(free_start), (free_end - free_start) / PGSIZE);
ffffffffc0202d44:	8f95                	sub	a5,a5,a3
ffffffffc0202d46:	071a                	slli	a4,a4,0x6
    pmm_manager->init_memmap(base, n);
ffffffffc0202d48:	00c7d593          	srli	a1,a5,0xc
ffffffffc0202d4c:	953a                	add	a0,a0,a4
ffffffffc0202d4e:	9602                	jalr	a2
}
ffffffffc0202d50:	b4e5                	j	ffffffffc0202838 <pmm_init+0x15e>
        intr_disable();
ffffffffc0202d52:	c23fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202d56:	000b3783          	ld	a5,0(s6)
ffffffffc0202d5a:	779c                	ld	a5,40(a5)
ffffffffc0202d5c:	9782                	jalr	a5
ffffffffc0202d5e:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202d60:	c0ffd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d64:	b375                	j	ffffffffc0202b10 <pmm_init+0x436>
        intr_disable();
ffffffffc0202d66:	c0ffd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202d6a:	000b3783          	ld	a5,0(s6)
ffffffffc0202d6e:	779c                	ld	a5,40(a5)
ffffffffc0202d70:	9782                	jalr	a5
ffffffffc0202d72:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202d74:	bfbfd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d78:	bb95                	j	ffffffffc0202aec <pmm_init+0x412>
ffffffffc0202d7a:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202d7c:	bf9fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202d80:	000b3783          	ld	a5,0(s6)
ffffffffc0202d84:	6522                	ld	a0,8(sp)
ffffffffc0202d86:	4585                	li	a1,1
ffffffffc0202d88:	739c                	ld	a5,32(a5)
ffffffffc0202d8a:	9782                	jalr	a5
        intr_enable();
ffffffffc0202d8c:	be3fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202d90:	bb3d                	j	ffffffffc0202ace <pmm_init+0x3f4>
ffffffffc0202d92:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202d94:	be1fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202d98:	000b3783          	ld	a5,0(s6)
ffffffffc0202d9c:	6522                	ld	a0,8(sp)
ffffffffc0202d9e:	4585                	li	a1,1
ffffffffc0202da0:	739c                	ld	a5,32(a5)
ffffffffc0202da2:	9782                	jalr	a5
        intr_enable();
ffffffffc0202da4:	bcbfd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202da8:	b9d5                	j	ffffffffc0202a9c <pmm_init+0x3c2>
        intr_disable();
ffffffffc0202daa:	bcbfd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202dae:	000b3783          	ld	a5,0(s6)
ffffffffc0202db2:	4505                	li	a0,1
ffffffffc0202db4:	6f9c                	ld	a5,24(a5)
ffffffffc0202db6:	9782                	jalr	a5
ffffffffc0202db8:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202dba:	bb5fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202dbe:	bb65                	j	ffffffffc0202b76 <pmm_init+0x49c>
        intr_disable();
ffffffffc0202dc0:	bb5fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202dc4:	000b3783          	ld	a5,0(s6)
ffffffffc0202dc8:	779c                	ld	a5,40(a5)
ffffffffc0202dca:	9782                	jalr	a5
ffffffffc0202dcc:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202dce:	ba1fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202dd2:	b5fd                	j	ffffffffc0202cc0 <pmm_init+0x5e6>
ffffffffc0202dd4:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202dd6:	b9ffd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202dda:	000b3783          	ld	a5,0(s6)
ffffffffc0202dde:	6522                	ld	a0,8(sp)
ffffffffc0202de0:	4585                	li	a1,1
ffffffffc0202de2:	739c                	ld	a5,32(a5)
ffffffffc0202de4:	9782                	jalr	a5
        intr_enable();
ffffffffc0202de6:	b89fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202dea:	bd65                	j	ffffffffc0202ca2 <pmm_init+0x5c8>
ffffffffc0202dec:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202dee:	b87fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202df2:	000b3783          	ld	a5,0(s6)
ffffffffc0202df6:	6522                	ld	a0,8(sp)
ffffffffc0202df8:	4585                	li	a1,1
ffffffffc0202dfa:	739c                	ld	a5,32(a5)
ffffffffc0202dfc:	9782                	jalr	a5
        intr_enable();
ffffffffc0202dfe:	b71fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202e02:	b5bd                	j	ffffffffc0202c70 <pmm_init+0x596>
        intr_disable();
ffffffffc0202e04:	b71fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0202e08:	000b3783          	ld	a5,0(s6)
ffffffffc0202e0c:	4585                	li	a1,1
ffffffffc0202e0e:	8552                	mv	a0,s4
ffffffffc0202e10:	739c                	ld	a5,32(a5)
ffffffffc0202e12:	9782                	jalr	a5
        intr_enable();
ffffffffc0202e14:	b5bfd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0202e18:	b525                	j	ffffffffc0202c40 <pmm_init+0x566>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202e1a:	86a2                	mv	a3,s0
ffffffffc0202e1c:	00003617          	auipc	a2,0x3
ffffffffc0202e20:	78c60613          	addi	a2,a2,1932 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0202e24:	24d00593          	li	a1,589
ffffffffc0202e28:	00004517          	auipc	a0,0x4
ffffffffc0202e2c:	89850513          	addi	a0,a0,-1896 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202e30:	e1efd0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202e34:	00004697          	auipc	a3,0x4
ffffffffc0202e38:	d8c68693          	addi	a3,a3,-628 # ffffffffc0206bc0 <default_pmm_manager+0x650>
ffffffffc0202e3c:	00003617          	auipc	a2,0x3
ffffffffc0202e40:	38460613          	addi	a2,a2,900 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202e44:	24e00593          	li	a1,590
ffffffffc0202e48:	00004517          	auipc	a0,0x4
ffffffffc0202e4c:	87850513          	addi	a0,a0,-1928 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202e50:	dfefd0ef          	jal	ra,ffffffffc020044e <__panic>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202e54:	00004697          	auipc	a3,0x4
ffffffffc0202e58:	d2c68693          	addi	a3,a3,-724 # ffffffffc0206b80 <default_pmm_manager+0x610>
ffffffffc0202e5c:	00003617          	auipc	a2,0x3
ffffffffc0202e60:	36460613          	addi	a2,a2,868 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202e64:	24d00593          	li	a1,589
ffffffffc0202e68:	00004517          	auipc	a0,0x4
ffffffffc0202e6c:	85850513          	addi	a0,a0,-1960 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202e70:	ddefd0ef          	jal	ra,ffffffffc020044e <__panic>
ffffffffc0202e74:	f81fe0ef          	jal	ra,ffffffffc0201df4 <pa2page.part.0>
ffffffffc0202e78:	f99fe0ef          	jal	ra,ffffffffc0201e10 <pte2page.part.0>
        panic("page_init: insufficient memory for page descriptors");
ffffffffc0202e7c:	00004617          	auipc	a2,0x4
ffffffffc0202e80:	98460613          	addi	a2,a2,-1660 # ffffffffc0206800 <default_pmm_manager+0x290>
ffffffffc0202e84:	08d00593          	li	a1,141
ffffffffc0202e88:	00004517          	auipc	a0,0x4
ffffffffc0202e8c:	83850513          	addi	a0,a0,-1992 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202e90:	dbefd0ef          	jal	ra,ffffffffc020044e <__panic>
    uintptr_t desc_start = PADDR((uintptr_t)pages);
ffffffffc0202e94:	86aa                	mv	a3,a0
ffffffffc0202e96:	00003617          	auipc	a2,0x3
ffffffffc0202e9a:	7ba60613          	addi	a2,a2,1978 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0202e9e:	08a00593          	li	a1,138
ffffffffc0202ea2:	00004517          	auipc	a0,0x4
ffffffffc0202ea6:	81e50513          	addi	a0,a0,-2018 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202eaa:	da4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    if (mem_base > PADDR(KERNBASE) || mem_end <= PADDR((uintptr_t)end))
ffffffffc0202eae:	00003617          	auipc	a2,0x3
ffffffffc0202eb2:	7a260613          	addi	a2,a2,1954 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0202eb6:	07800593          	li	a1,120
ffffffffc0202eba:	00004517          	auipc	a0,0x4
ffffffffc0202ebe:	80650513          	addi	a0,a0,-2042 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202ec2:	d8cfd0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("page_init: kernel lies outside the available memory range");
ffffffffc0202ec6:	00004617          	auipc	a2,0x4
ffffffffc0202eca:	8b260613          	addi	a2,a2,-1870 # ffffffffc0206778 <default_pmm_manager+0x208>
ffffffffc0202ece:	07a00593          	li	a1,122
ffffffffc0202ed2:	00003517          	auipc	a0,0x3
ffffffffc0202ed6:	7ee50513          	addi	a0,a0,2030 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202eda:	d74fd0ef          	jal	ra,ffffffffc020044e <__panic>
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0202ede:	00003617          	auipc	a2,0x3
ffffffffc0202ee2:	77260613          	addi	a2,a2,1906 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0202ee6:	0e200593          	li	a1,226
ffffffffc0202eea:	00003517          	auipc	a0,0x3
ffffffffc0202eee:	7d650513          	addi	a0,a0,2006 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202ef2:	d5cfd0ef          	jal	ra,ffffffffc020044e <__panic>
    uintptr_t free_start = ROUNDUP(PADDR(pages + nr_desc), PGSIZE);
ffffffffc0202ef6:	00003617          	auipc	a2,0x3
ffffffffc0202efa:	75a60613          	addi	a2,a2,1882 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0202efe:	09b00593          	li	a1,155
ffffffffc0202f02:	00003517          	auipc	a0,0x3
ffffffffc0202f06:	7be50513          	addi	a0,a0,1982 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202f0a:	d44fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0202f0e:	00004697          	auipc	a3,0x4
ffffffffc0202f12:	a0a68693          	addi	a3,a3,-1526 # ffffffffc0206918 <default_pmm_manager+0x3a8>
ffffffffc0202f16:	00003617          	auipc	a2,0x3
ffffffffc0202f1a:	2aa60613          	addi	a2,a2,682 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202f1e:	21700593          	li	a1,535
ffffffffc0202f22:	00003517          	auipc	a0,0x3
ffffffffc0202f26:	79e50513          	addi	a0,a0,1950 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202f2a:	d24fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0202f2e:	00004697          	auipc	a3,0x4
ffffffffc0202f32:	9ba68693          	addi	a3,a3,-1606 # ffffffffc02068e8 <default_pmm_manager+0x378>
ffffffffc0202f36:	00003617          	auipc	a2,0x3
ffffffffc0202f3a:	28a60613          	addi	a2,a2,650 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202f3e:	21400593          	li	a1,532
ffffffffc0202f42:	00003517          	auipc	a0,0x3
ffffffffc0202f46:	77e50513          	addi	a0,a0,1918 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202f4a:	d04fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202f4e:	00004697          	auipc	a3,0x4
ffffffffc0202f52:	a2a68693          	addi	a3,a3,-1494 # ffffffffc0206978 <default_pmm_manager+0x408>
ffffffffc0202f56:	00003617          	auipc	a2,0x3
ffffffffc0202f5a:	26a60613          	addi	a2,a2,618 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202f5e:	21d00593          	li	a1,541
ffffffffc0202f62:	00003517          	auipc	a0,0x3
ffffffffc0202f66:	75e50513          	addi	a0,a0,1886 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202f6a:	ce4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0202f6e:	00004697          	auipc	a3,0x4
ffffffffc0202f72:	94a68693          	addi	a3,a3,-1718 # ffffffffc02068b8 <default_pmm_manager+0x348>
ffffffffc0202f76:	00003617          	auipc	a2,0x3
ffffffffc0202f7a:	24a60613          	addi	a2,a2,586 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202f7e:	21000593          	li	a1,528
ffffffffc0202f82:	00003517          	auipc	a0,0x3
ffffffffc0202f86:	73e50513          	addi	a0,a0,1854 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202f8a:	cc4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0202f8e:	00004697          	auipc	a3,0x4
ffffffffc0202f92:	8ea68693          	addi	a3,a3,-1814 # ffffffffc0206878 <default_pmm_manager+0x308>
ffffffffc0202f96:	00003617          	auipc	a2,0x3
ffffffffc0202f9a:	22a60613          	addi	a2,a2,554 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202f9e:	20f00593          	li	a1,527
ffffffffc0202fa2:	00003517          	auipc	a0,0x3
ffffffffc0202fa6:	71e50513          	addi	a0,a0,1822 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202faa:	ca4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0202fae:	00004697          	auipc	a3,0x4
ffffffffc0202fb2:	8aa68693          	addi	a3,a3,-1878 # ffffffffc0206858 <default_pmm_manager+0x2e8>
ffffffffc0202fb6:	00003617          	auipc	a2,0x3
ffffffffc0202fba:	20a60613          	addi	a2,a2,522 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202fbe:	20e00593          	li	a1,526
ffffffffc0202fc2:	00003517          	auipc	a0,0x3
ffffffffc0202fc6:	6fe50513          	addi	a0,a0,1790 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202fca:	c84fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(boot_pgdir_va[0] == 0);
ffffffffc0202fce:	00004697          	auipc	a3,0x4
ffffffffc0202fd2:	c0a68693          	addi	a3,a3,-1014 # ffffffffc0206bd8 <default_pmm_manager+0x668>
ffffffffc0202fd6:	00003617          	auipc	a2,0x3
ffffffffc0202fda:	1ea60613          	addi	a2,a2,490 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202fde:	25100593          	li	a1,593
ffffffffc0202fe2:	00003517          	auipc	a0,0x3
ffffffffc0202fe6:	6de50513          	addi	a0,a0,1758 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0202fea:	c64fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0202fee:	00004697          	auipc	a3,0x4
ffffffffc0202ff2:	b4a68693          	addi	a3,a3,-1206 # ffffffffc0206b38 <default_pmm_manager+0x5c8>
ffffffffc0202ff6:	00003617          	auipc	a2,0x3
ffffffffc0202ffa:	1ca60613          	addi	a2,a2,458 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0202ffe:	23e00593          	li	a1,574
ffffffffc0203002:	00003517          	auipc	a0,0x3
ffffffffc0203006:	6be50513          	addi	a0,a0,1726 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020300a:	c44fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p) == 1);
ffffffffc020300e:	00004697          	auipc	a3,0x4
ffffffffc0203012:	c2268693          	addi	a3,a3,-990 # ffffffffc0206c30 <default_pmm_manager+0x6c0>
ffffffffc0203016:	00003617          	auipc	a2,0x3
ffffffffc020301a:	1aa60613          	addi	a2,a2,426 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020301e:	25600593          	li	a1,598
ffffffffc0203022:	00003517          	auipc	a0,0x3
ffffffffc0203026:	69e50513          	addi	a0,a0,1694 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020302a:	c24fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc020302e:	00004697          	auipc	a3,0x4
ffffffffc0203032:	bc268693          	addi	a3,a3,-1086 # ffffffffc0206bf0 <default_pmm_manager+0x680>
ffffffffc0203036:	00003617          	auipc	a2,0x3
ffffffffc020303a:	18a60613          	addi	a2,a2,394 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020303e:	25500593          	li	a1,597
ffffffffc0203042:	00003517          	auipc	a0,0x3
ffffffffc0203046:	67e50513          	addi	a0,a0,1662 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020304a:	c04fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(strlen((const char *)0x100) == 0);
ffffffffc020304e:	00004697          	auipc	a3,0x4
ffffffffc0203052:	caa68693          	addi	a3,a3,-854 # ffffffffc0206cf8 <default_pmm_manager+0x788>
ffffffffc0203056:	00003617          	auipc	a2,0x3
ffffffffc020305a:	16a60613          	addi	a2,a2,362 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020305e:	25f00593          	li	a1,607
ffffffffc0203062:	00003517          	auipc	a0,0x3
ffffffffc0203066:	65e50513          	addi	a0,a0,1630 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020306a:	be4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc020306e:	00004697          	auipc	a3,0x4
ffffffffc0203072:	c5268693          	addi	a3,a3,-942 # ffffffffc0206cc0 <default_pmm_manager+0x750>
ffffffffc0203076:	00003617          	auipc	a2,0x3
ffffffffc020307a:	14a60613          	addi	a2,a2,330 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020307e:	25c00593          	li	a1,604
ffffffffc0203082:	00003517          	auipc	a0,0x3
ffffffffc0203086:	63e50513          	addi	a0,a0,1598 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020308a:	bc4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p) == 2);
ffffffffc020308e:	00004697          	auipc	a3,0x4
ffffffffc0203092:	c0268693          	addi	a3,a3,-1022 # ffffffffc0206c90 <default_pmm_manager+0x720>
ffffffffc0203096:	00003617          	auipc	a2,0x3
ffffffffc020309a:	12a60613          	addi	a2,a2,298 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020309e:	25800593          	li	a1,600
ffffffffc02030a2:	00003517          	auipc	a0,0x3
ffffffffc02030a6:	61e50513          	addi	a0,a0,1566 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02030aa:	ba4fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc02030ae:	00004697          	auipc	a3,0x4
ffffffffc02030b2:	b9a68693          	addi	a3,a3,-1126 # ffffffffc0206c48 <default_pmm_manager+0x6d8>
ffffffffc02030b6:	00003617          	auipc	a2,0x3
ffffffffc02030ba:	10a60613          	addi	a2,a2,266 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02030be:	25700593          	li	a1,599
ffffffffc02030c2:	00003517          	auipc	a0,0x3
ffffffffc02030c6:	5fe50513          	addi	a0,a0,1534 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02030ca:	b84fd0ef          	jal	ra,ffffffffc020044e <__panic>
    return KADDR(page2pa(page));
ffffffffc02030ce:	00003617          	auipc	a2,0x3
ffffffffc02030d2:	4da60613          	addi	a2,a2,1242 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02030d6:	07100593          	li	a1,113
ffffffffc02030da:	00003517          	auipc	a0,0x3
ffffffffc02030de:	4f650513          	addi	a0,a0,1270 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc02030e2:	b6cfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc02030e6:	00004697          	auipc	a3,0x4
ffffffffc02030ea:	a2268693          	addi	a3,a3,-1502 # ffffffffc0206b08 <default_pmm_manager+0x598>
ffffffffc02030ee:	00003617          	auipc	a2,0x3
ffffffffc02030f2:	0d260613          	addi	a2,a2,210 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02030f6:	23600593          	li	a1,566
ffffffffc02030fa:	00003517          	auipc	a0,0x3
ffffffffc02030fe:	5c650513          	addi	a0,a0,1478 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203102:	b4cfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0203106:	00004697          	auipc	a3,0x4
ffffffffc020310a:	9ba68693          	addi	a3,a3,-1606 # ffffffffc0206ac0 <default_pmm_manager+0x550>
ffffffffc020310e:	00003617          	auipc	a2,0x3
ffffffffc0203112:	0b260613          	addi	a2,a2,178 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203116:	23400593          	li	a1,564
ffffffffc020311a:	00003517          	auipc	a0,0x3
ffffffffc020311e:	5a650513          	addi	a0,a0,1446 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203122:	b2cfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p1) == 0);
ffffffffc0203126:	00004697          	auipc	a3,0x4
ffffffffc020312a:	9ca68693          	addi	a3,a3,-1590 # ffffffffc0206af0 <default_pmm_manager+0x580>
ffffffffc020312e:	00003617          	auipc	a2,0x3
ffffffffc0203132:	09260613          	addi	a2,a2,146 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203136:	23300593          	li	a1,563
ffffffffc020313a:	00003517          	auipc	a0,0x3
ffffffffc020313e:	58650513          	addi	a0,a0,1414 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203142:	b0cfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0203146:	00004697          	auipc	a3,0x4
ffffffffc020314a:	97a68693          	addi	a3,a3,-1670 # ffffffffc0206ac0 <default_pmm_manager+0x550>
ffffffffc020314e:	00003617          	auipc	a2,0x3
ffffffffc0203152:	07260613          	addi	a2,a2,114 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203156:	23000593          	li	a1,560
ffffffffc020315a:	00003517          	auipc	a0,0x3
ffffffffc020315e:	56650513          	addi	a0,a0,1382 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203162:	aecfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0203166:	00003697          	auipc	a3,0x3
ffffffffc020316a:	7fa68693          	addi	a3,a3,2042 # ffffffffc0206960 <default_pmm_manager+0x3f0>
ffffffffc020316e:	00003617          	auipc	a2,0x3
ffffffffc0203172:	05260613          	addi	a2,a2,82 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203176:	22f00593          	li	a1,559
ffffffffc020317a:	00003517          	auipc	a0,0x3
ffffffffc020317e:	54650513          	addi	a0,a0,1350 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203182:	accfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((*ptep & PTE_U) == 0);
ffffffffc0203186:	00004697          	auipc	a3,0x4
ffffffffc020318a:	95268693          	addi	a3,a3,-1710 # ffffffffc0206ad8 <default_pmm_manager+0x568>
ffffffffc020318e:	00003617          	auipc	a2,0x3
ffffffffc0203192:	03260613          	addi	a2,a2,50 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203196:	22c00593          	li	a1,556
ffffffffc020319a:	00003517          	auipc	a0,0x3
ffffffffc020319e:	52650513          	addi	a0,a0,1318 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02031a2:	aacfd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc02031a6:	00003697          	auipc	a3,0x3
ffffffffc02031aa:	7a268693          	addi	a3,a3,1954 # ffffffffc0206948 <default_pmm_manager+0x3d8>
ffffffffc02031ae:	00003617          	auipc	a2,0x3
ffffffffc02031b2:	01260613          	addi	a2,a2,18 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02031b6:	22b00593          	li	a1,555
ffffffffc02031ba:	00003517          	auipc	a0,0x3
ffffffffc02031be:	50650513          	addi	a0,a0,1286 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02031c2:	a8cfd0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("page_init: invalid physical memory info (base=0x%lx, size=0x%lx)",
ffffffffc02031c6:	874a                	mv	a4,s2
ffffffffc02031c8:	86a2                	mv	a3,s0
ffffffffc02031ca:	00003617          	auipc	a2,0x3
ffffffffc02031ce:	56660613          	addi	a2,a2,1382 # ffffffffc0206730 <default_pmm_manager+0x1c0>
ffffffffc02031d2:	06d00593          	li	a1,109
ffffffffc02031d6:	00003517          	auipc	a0,0x3
ffffffffc02031da:	4ea50513          	addi	a0,a0,1258 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02031de:	a70fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc02031e2:	00004697          	auipc	a3,0x4
ffffffffc02031e6:	95668693          	addi	a3,a3,-1706 # ffffffffc0206b38 <default_pmm_manager+0x5c8>
ffffffffc02031ea:	00003617          	auipc	a2,0x3
ffffffffc02031ee:	fd660613          	addi	a2,a2,-42 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02031f2:	26800593          	li	a1,616
ffffffffc02031f6:	00003517          	auipc	a0,0x3
ffffffffc02031fa:	4ca50513          	addi	a0,a0,1226 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02031fe:	a50fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0203202:	00003697          	auipc	a3,0x3
ffffffffc0203206:	7e668693          	addi	a3,a3,2022 # ffffffffc02069e8 <default_pmm_manager+0x478>
ffffffffc020320a:	00003617          	auipc	a2,0x3
ffffffffc020320e:	fb660613          	addi	a2,a2,-74 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203212:	22100593          	li	a1,545
ffffffffc0203216:	00003517          	auipc	a0,0x3
ffffffffc020321a:	4aa50513          	addi	a0,a0,1194 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020321e:	a30fd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0203222:	00003697          	auipc	a3,0x3
ffffffffc0203226:	78668693          	addi	a3,a3,1926 # ffffffffc02069a8 <default_pmm_manager+0x438>
ffffffffc020322a:	00003617          	auipc	a2,0x3
ffffffffc020322e:	f9660613          	addi	a2,a2,-106 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203232:	22000593          	li	a1,544
ffffffffc0203236:	00003517          	auipc	a0,0x3
ffffffffc020323a:	48a50513          	addi	a0,a0,1162 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020323e:	a10fd0ef          	jal	ra,ffffffffc020044e <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0203242:	86d6                	mv	a3,s5
ffffffffc0203244:	00003617          	auipc	a2,0x3
ffffffffc0203248:	36460613          	addi	a2,a2,868 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc020324c:	21c00593          	li	a1,540
ffffffffc0203250:	00003517          	auipc	a0,0x3
ffffffffc0203254:	47050513          	addi	a0,a0,1136 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203258:	9f6fd0ef          	jal	ra,ffffffffc020044e <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc020325c:	00003617          	auipc	a2,0x3
ffffffffc0203260:	34c60613          	addi	a2,a2,844 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0203264:	21b00593          	li	a1,539
ffffffffc0203268:	00003517          	auipc	a0,0x3
ffffffffc020326c:	45850513          	addi	a0,a0,1112 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203270:	9defd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0203274:	00003697          	auipc	a3,0x3
ffffffffc0203278:	6ec68693          	addi	a3,a3,1772 # ffffffffc0206960 <default_pmm_manager+0x3f0>
ffffffffc020327c:	00003617          	auipc	a2,0x3
ffffffffc0203280:	f4460613          	addi	a2,a2,-188 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203284:	21900593          	li	a1,537
ffffffffc0203288:	00003517          	auipc	a0,0x3
ffffffffc020328c:	43850513          	addi	a0,a0,1080 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203290:	9befd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc0203294:	00003697          	auipc	a3,0x3
ffffffffc0203298:	6b468693          	addi	a3,a3,1716 # ffffffffc0206948 <default_pmm_manager+0x3d8>
ffffffffc020329c:	00003617          	auipc	a2,0x3
ffffffffc02032a0:	f2460613          	addi	a2,a2,-220 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02032a4:	21800593          	li	a1,536
ffffffffc02032a8:	00003517          	auipc	a0,0x3
ffffffffc02032ac:	41850513          	addi	a0,a0,1048 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02032b0:	99efd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc02032b4:	00003697          	auipc	a3,0x3
ffffffffc02032b8:	73468693          	addi	a3,a3,1844 # ffffffffc02069e8 <default_pmm_manager+0x478>
ffffffffc02032bc:	00003617          	auipc	a2,0x3
ffffffffc02032c0:	f0460613          	addi	a2,a2,-252 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02032c4:	22a00593          	li	a1,554
ffffffffc02032c8:	00003517          	auipc	a0,0x3
ffffffffc02032cc:	3f850513          	addi	a0,a0,1016 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02032d0:	97efd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p2) == 0);
ffffffffc02032d4:	00003697          	auipc	a3,0x3
ffffffffc02032d8:	7ec68693          	addi	a3,a3,2028 # ffffffffc0206ac0 <default_pmm_manager+0x550>
ffffffffc02032dc:	00003617          	auipc	a2,0x3
ffffffffc02032e0:	ee460613          	addi	a2,a2,-284 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02032e4:	22900593          	li	a1,553
ffffffffc02032e8:	00003517          	auipc	a0,0x3
ffffffffc02032ec:	3d850513          	addi	a0,a0,984 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02032f0:	95efd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p1) == 2);
ffffffffc02032f4:	00003697          	auipc	a3,0x3
ffffffffc02032f8:	7b468693          	addi	a3,a3,1972 # ffffffffc0206aa8 <default_pmm_manager+0x538>
ffffffffc02032fc:	00003617          	auipc	a2,0x3
ffffffffc0203300:	ec460613          	addi	a2,a2,-316 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203304:	22800593          	li	a1,552
ffffffffc0203308:	00003517          	auipc	a0,0x3
ffffffffc020330c:	3b850513          	addi	a0,a0,952 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203310:	93efd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0203314:	00003697          	auipc	a3,0x3
ffffffffc0203318:	76468693          	addi	a3,a3,1892 # ffffffffc0206a78 <default_pmm_manager+0x508>
ffffffffc020331c:	00003617          	auipc	a2,0x3
ffffffffc0203320:	ea460613          	addi	a2,a2,-348 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203324:	22700593          	li	a1,551
ffffffffc0203328:	00003517          	auipc	a0,0x3
ffffffffc020332c:	39850513          	addi	a0,a0,920 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203330:	91efd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(page_ref(p2) == 1);
ffffffffc0203334:	00003697          	auipc	a3,0x3
ffffffffc0203338:	72c68693          	addi	a3,a3,1836 # ffffffffc0206a60 <default_pmm_manager+0x4f0>
ffffffffc020333c:	00003617          	auipc	a2,0x3
ffffffffc0203340:	e8460613          	addi	a2,a2,-380 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203344:	22500593          	li	a1,549
ffffffffc0203348:	00003517          	auipc	a0,0x3
ffffffffc020334c:	37850513          	addi	a0,a0,888 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203350:	8fefd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0203354:	00003697          	auipc	a3,0x3
ffffffffc0203358:	6ec68693          	addi	a3,a3,1772 # ffffffffc0206a40 <default_pmm_manager+0x4d0>
ffffffffc020335c:	00003617          	auipc	a2,0x3
ffffffffc0203360:	e6460613          	addi	a2,a2,-412 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203364:	22400593          	li	a1,548
ffffffffc0203368:	00003517          	auipc	a0,0x3
ffffffffc020336c:	35850513          	addi	a0,a0,856 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203370:	8defd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(*ptep & PTE_W);
ffffffffc0203374:	00003697          	auipc	a3,0x3
ffffffffc0203378:	6bc68693          	addi	a3,a3,1724 # ffffffffc0206a30 <default_pmm_manager+0x4c0>
ffffffffc020337c:	00003617          	auipc	a2,0x3
ffffffffc0203380:	e4460613          	addi	a2,a2,-444 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203384:	22300593          	li	a1,547
ffffffffc0203388:	00003517          	auipc	a0,0x3
ffffffffc020338c:	33850513          	addi	a0,a0,824 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203390:	8befd0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(*ptep & PTE_U);
ffffffffc0203394:	00003697          	auipc	a3,0x3
ffffffffc0203398:	68c68693          	addi	a3,a3,1676 # ffffffffc0206a20 <default_pmm_manager+0x4b0>
ffffffffc020339c:	00003617          	auipc	a2,0x3
ffffffffc02033a0:	e2460613          	addi	a2,a2,-476 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02033a4:	22200593          	li	a1,546
ffffffffc02033a8:	00003517          	auipc	a0,0x3
ffffffffc02033ac:	31850513          	addi	a0,a0,792 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02033b0:	89efd0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc02033b4 <copy_range>:
{
ffffffffc02033b4:	7159                	addi	sp,sp,-112
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02033b6:	00d66733          	or	a4,a2,a3
{
ffffffffc02033ba:	f486                	sd	ra,104(sp)
ffffffffc02033bc:	f0a2                	sd	s0,96(sp)
ffffffffc02033be:	eca6                	sd	s1,88(sp)
ffffffffc02033c0:	e8ca                	sd	s2,80(sp)
ffffffffc02033c2:	e4ce                	sd	s3,72(sp)
ffffffffc02033c4:	e0d2                	sd	s4,64(sp)
ffffffffc02033c6:	fc56                	sd	s5,56(sp)
ffffffffc02033c8:	f85a                	sd	s6,48(sp)
ffffffffc02033ca:	f45e                	sd	s7,40(sp)
ffffffffc02033cc:	f062                	sd	s8,32(sp)
ffffffffc02033ce:	ec66                	sd	s9,24(sp)
ffffffffc02033d0:	e86a                	sd	s10,16(sp)
ffffffffc02033d2:	e46e                	sd	s11,8(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02033d4:	1752                	slli	a4,a4,0x34
ffffffffc02033d6:	1a071e63          	bnez	a4,ffffffffc0203592 <copy_range+0x1de>
    assert(USER_ACCESS(start, end));
ffffffffc02033da:	00200737          	lui	a4,0x200
ffffffffc02033de:	8d32                	mv	s10,a2
ffffffffc02033e0:	18e66963          	bltu	a2,a4,ffffffffc0203572 <copy_range+0x1be>
ffffffffc02033e4:	8936                	mv	s2,a3
ffffffffc02033e6:	18d67663          	bgeu	a2,a3,ffffffffc0203572 <copy_range+0x1be>
ffffffffc02033ea:	4705                	li	a4,1
ffffffffc02033ec:	077e                	slli	a4,a4,0x1f
ffffffffc02033ee:	18d76263          	bltu	a4,a3,ffffffffc0203572 <copy_range+0x1be>
ffffffffc02033f2:	5afd                	li	s5,-1
ffffffffc02033f4:	8c2a                	mv	s8,a0
ffffffffc02033f6:	89ae                	mv	s3,a1
        start += PGSIZE;
ffffffffc02033f8:	6a05                	lui	s4,0x1
    if (PPN(pa) >= npage)
ffffffffc02033fa:	000a7b97          	auipc	s7,0xa7
ffffffffc02033fe:	336b8b93          	addi	s7,s7,822 # ffffffffc02aa730 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc0203402:	000a7b17          	auipc	s6,0xa7
ffffffffc0203406:	336b0b13          	addi	s6,s6,822 # ffffffffc02aa738 <pages>
    return KADDR(page2pa(page));
ffffffffc020340a:	00cada93          	srli	s5,s5,0xc
        page = pmm_manager->alloc_pages(n);
ffffffffc020340e:	000a7c97          	auipc	s9,0xa7
ffffffffc0203412:	332c8c93          	addi	s9,s9,818 # ffffffffc02aa740 <pmm_manager>
        pte_t *ptep = get_pte(from, start, 0);
ffffffffc0203416:	4601                	li	a2,0
ffffffffc0203418:	85ea                	mv	a1,s10
ffffffffc020341a:	854e                	mv	a0,s3
ffffffffc020341c:	ac9fe0ef          	jal	ra,ffffffffc0201ee4 <get_pte>
        if (ptep == NULL)
ffffffffc0203420:	c969                	beqz	a0,ffffffffc02034f2 <copy_range+0x13e>
        if (*ptep & PTE_V)
ffffffffc0203422:	6104                	ld	s1,0(a0)
ffffffffc0203424:	0014f713          	andi	a4,s1,1
ffffffffc0203428:	e705                	bnez	a4,ffffffffc0203450 <copy_range+0x9c>
        start += PGSIZE;
ffffffffc020342a:	9d52                	add	s10,s10,s4
    } while (start != 0 && start < end);
ffffffffc020342c:	ff2d65e3          	bltu	s10,s2,ffffffffc0203416 <copy_range+0x62>
    return 0;
ffffffffc0203430:	4501                	li	a0,0
}
ffffffffc0203432:	70a6                	ld	ra,104(sp)
ffffffffc0203434:	7406                	ld	s0,96(sp)
ffffffffc0203436:	64e6                	ld	s1,88(sp)
ffffffffc0203438:	6946                	ld	s2,80(sp)
ffffffffc020343a:	69a6                	ld	s3,72(sp)
ffffffffc020343c:	6a06                	ld	s4,64(sp)
ffffffffc020343e:	7ae2                	ld	s5,56(sp)
ffffffffc0203440:	7b42                	ld	s6,48(sp)
ffffffffc0203442:	7ba2                	ld	s7,40(sp)
ffffffffc0203444:	7c02                	ld	s8,32(sp)
ffffffffc0203446:	6ce2                	ld	s9,24(sp)
ffffffffc0203448:	6d42                	ld	s10,16(sp)
ffffffffc020344a:	6da2                	ld	s11,8(sp)
ffffffffc020344c:	6165                	addi	sp,sp,112
ffffffffc020344e:	8082                	ret
    if (PPN(pa) >= npage)
ffffffffc0203450:	000bb683          	ld	a3,0(s7)
    return pa2page(PTE_ADDR(pte));
ffffffffc0203454:	00249713          	slli	a4,s1,0x2
ffffffffc0203458:	8331                	srli	a4,a4,0xc
            uint32_t perm = (*ptep & PTE_USER);
ffffffffc020345a:	88fd                	andi	s1,s1,31
    if (PPN(pa) >= npage)
ffffffffc020345c:	14d77b63          	bgeu	a4,a3,ffffffffc02035b2 <copy_range+0x1fe>
    return &pages[PPN(pa) - nbase];
ffffffffc0203460:	000b3403          	ld	s0,0(s6)
ffffffffc0203464:	fff807b7          	lui	a5,0xfff80
ffffffffc0203468:	973e                	add	a4,a4,a5
ffffffffc020346a:	071a                	slli	a4,a4,0x6
ffffffffc020346c:	943a                	add	s0,s0,a4
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020346e:	10002773          	csrr	a4,sstatus
ffffffffc0203472:	8b09                	andi	a4,a4,2
ffffffffc0203474:	ef41                	bnez	a4,ffffffffc020350c <copy_range+0x158>
        page = pmm_manager->alloc_pages(n);
ffffffffc0203476:	000cb703          	ld	a4,0(s9)
ffffffffc020347a:	4505                	li	a0,1
ffffffffc020347c:	6f18                	ld	a4,24(a4)
ffffffffc020347e:	9702                	jalr	a4
ffffffffc0203480:	8daa                	mv	s11,a0
            if (npage == NULL)
ffffffffc0203482:	0a0d8163          	beqz	s11,ffffffffc0203524 <copy_range+0x170>
    return page - pages + nbase;
ffffffffc0203486:	000b3683          	ld	a3,0(s6)
ffffffffc020348a:	00080537          	lui	a0,0x80
    return KADDR(page2pa(page));
ffffffffc020348e:	000bb603          	ld	a2,0(s7)
    return page - pages + nbase;
ffffffffc0203492:	40dd8733          	sub	a4,s11,a3
ffffffffc0203496:	8719                	srai	a4,a4,0x6
ffffffffc0203498:	972a                	add	a4,a4,a0
    return KADDR(page2pa(page));
ffffffffc020349a:	015775b3          	and	a1,a4,s5
    return page2ppn(page) << PGSHIFT;
ffffffffc020349e:	0732                	slli	a4,a4,0xc
    return KADDR(page2pa(page));
ffffffffc02034a0:	0ac5fc63          	bgeu	a1,a2,ffffffffc0203558 <copy_range+0x1a4>
    return page - pages + nbase;
ffffffffc02034a4:	40d406b3          	sub	a3,s0,a3
    return KADDR(page2pa(page));
ffffffffc02034a8:	000a7797          	auipc	a5,0xa7
ffffffffc02034ac:	2a878793          	addi	a5,a5,680 # ffffffffc02aa750 <va_pa_offset>
ffffffffc02034b0:	638c                	ld	a1,0(a5)
    return page - pages + nbase;
ffffffffc02034b2:	8699                	srai	a3,a3,0x6
ffffffffc02034b4:	96aa                	add	a3,a3,a0
    return KADDR(page2pa(page));
ffffffffc02034b6:	0156f8b3          	and	a7,a3,s5
ffffffffc02034ba:	00b70533          	add	a0,a4,a1
    return page2ppn(page) << PGSHIFT;
ffffffffc02034be:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02034c0:	08c8f063          	bgeu	a7,a2,ffffffffc0203540 <copy_range+0x18c>
            memcpy(page2kva(npage), page2kva(page), PGSIZE);
ffffffffc02034c4:	95b6                	add	a1,a1,a3
ffffffffc02034c6:	6605                	lui	a2,0x1
ffffffffc02034c8:	17c020ef          	jal	ra,ffffffffc0205644 <memcpy>
            if (page_insert(to, npage, start, perm) != 0)
ffffffffc02034cc:	86a6                	mv	a3,s1
ffffffffc02034ce:	866a                	mv	a2,s10
ffffffffc02034d0:	85ee                	mv	a1,s11
ffffffffc02034d2:	8562                	mv	a0,s8
ffffffffc02034d4:	900ff0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc02034d8:	d929                	beqz	a0,ffffffffc020342a <copy_range+0x76>
ffffffffc02034da:	100027f3          	csrr	a5,sstatus
ffffffffc02034de:	8b89                	andi	a5,a5,2
ffffffffc02034e0:	e7a1                	bnez	a5,ffffffffc0203528 <copy_range+0x174>
        pmm_manager->free_pages(base, n);
ffffffffc02034e2:	000cb783          	ld	a5,0(s9)
ffffffffc02034e6:	856e                	mv	a0,s11
ffffffffc02034e8:	4585                	li	a1,1
ffffffffc02034ea:	739c                	ld	a5,32(a5)
ffffffffc02034ec:	9782                	jalr	a5
                return -E_NO_MEM;
ffffffffc02034ee:	5571                	li	a0,-4
ffffffffc02034f0:	b789                	j	ffffffffc0203432 <copy_range+0x7e>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02034f2:	00200637          	lui	a2,0x200
ffffffffc02034f6:	00cd07b3          	add	a5,s10,a2
ffffffffc02034fa:	ffe00637          	lui	a2,0xffe00
ffffffffc02034fe:	00c7fd33          	and	s10,a5,a2
    } while (start != 0 && start < end);
ffffffffc0203502:	f20d07e3          	beqz	s10,ffffffffc0203430 <copy_range+0x7c>
ffffffffc0203506:	f12d68e3          	bltu	s10,s2,ffffffffc0203416 <copy_range+0x62>
ffffffffc020350a:	b71d                	j	ffffffffc0203430 <copy_range+0x7c>
        intr_disable();
ffffffffc020350c:	c68fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0203510:	000cb703          	ld	a4,0(s9)
ffffffffc0203514:	4505                	li	a0,1
ffffffffc0203516:	6f18                	ld	a4,24(a4)
ffffffffc0203518:	9702                	jalr	a4
ffffffffc020351a:	8daa                	mv	s11,a0
        intr_enable();
ffffffffc020351c:	c52fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
            if (npage == NULL)
ffffffffc0203520:	f60d93e3          	bnez	s11,ffffffffc0203486 <copy_range+0xd2>
                return -E_NO_MEM;
ffffffffc0203524:	5571                	li	a0,-4
ffffffffc0203526:	b731                	j	ffffffffc0203432 <copy_range+0x7e>
        intr_disable();
ffffffffc0203528:	c4cfd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc020352c:	000cb783          	ld	a5,0(s9)
ffffffffc0203530:	856e                	mv	a0,s11
ffffffffc0203532:	4585                	li	a1,1
ffffffffc0203534:	739c                	ld	a5,32(a5)
ffffffffc0203536:	9782                	jalr	a5
        intr_enable();
ffffffffc0203538:	c36fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
                return -E_NO_MEM;
ffffffffc020353c:	5571                	li	a0,-4
ffffffffc020353e:	bdd5                	j	ffffffffc0203432 <copy_range+0x7e>
ffffffffc0203540:	00003617          	auipc	a2,0x3
ffffffffc0203544:	06860613          	addi	a2,a2,104 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0203548:	07100593          	li	a1,113
ffffffffc020354c:	00003517          	auipc	a0,0x3
ffffffffc0203550:	08450513          	addi	a0,a0,132 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0203554:	efbfc0ef          	jal	ra,ffffffffc020044e <__panic>
ffffffffc0203558:	86ba                	mv	a3,a4
ffffffffc020355a:	00003617          	auipc	a2,0x3
ffffffffc020355e:	04e60613          	addi	a2,a2,78 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc0203562:	07100593          	li	a1,113
ffffffffc0203566:	00003517          	auipc	a0,0x3
ffffffffc020356a:	06a50513          	addi	a0,a0,106 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc020356e:	ee1fc0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0203572:	00003697          	auipc	a3,0x3
ffffffffc0203576:	18e68693          	addi	a3,a3,398 # ffffffffc0206700 <default_pmm_manager+0x190>
ffffffffc020357a:	00003617          	auipc	a2,0x3
ffffffffc020357e:	c4660613          	addi	a2,a2,-954 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203582:	19000593          	li	a1,400
ffffffffc0203586:	00003517          	auipc	a0,0x3
ffffffffc020358a:	13a50513          	addi	a0,a0,314 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc020358e:	ec1fc0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0203592:	00003697          	auipc	a3,0x3
ffffffffc0203596:	13e68693          	addi	a3,a3,318 # ffffffffc02066d0 <default_pmm_manager+0x160>
ffffffffc020359a:	00003617          	auipc	a2,0x3
ffffffffc020359e:	c2660613          	addi	a2,a2,-986 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02035a2:	18f00593          	li	a1,399
ffffffffc02035a6:	00003517          	auipc	a0,0x3
ffffffffc02035aa:	11a50513          	addi	a0,a0,282 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc02035ae:	ea1fc0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02035b2:	00003617          	auipc	a2,0x3
ffffffffc02035b6:	0c660613          	addi	a2,a2,198 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc02035ba:	06900593          	li	a1,105
ffffffffc02035be:	00003517          	auipc	a0,0x3
ffffffffc02035c2:	01250513          	addi	a0,a0,18 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc02035c6:	e89fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc02035ca <pgdir_alloc_page>:
{
ffffffffc02035ca:	7179                	addi	sp,sp,-48
ffffffffc02035cc:	ec26                	sd	s1,24(sp)
ffffffffc02035ce:	e84a                	sd	s2,16(sp)
ffffffffc02035d0:	e052                	sd	s4,0(sp)
ffffffffc02035d2:	f406                	sd	ra,40(sp)
ffffffffc02035d4:	f022                	sd	s0,32(sp)
ffffffffc02035d6:	e44e                	sd	s3,8(sp)
ffffffffc02035d8:	8a2a                	mv	s4,a0
ffffffffc02035da:	84ae                	mv	s1,a1
ffffffffc02035dc:	8932                	mv	s2,a2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02035de:	100027f3          	csrr	a5,sstatus
ffffffffc02035e2:	8b89                	andi	a5,a5,2
        page = pmm_manager->alloc_pages(n);
ffffffffc02035e4:	000a7997          	auipc	s3,0xa7
ffffffffc02035e8:	15c98993          	addi	s3,s3,348 # ffffffffc02aa740 <pmm_manager>
ffffffffc02035ec:	ef8d                	bnez	a5,ffffffffc0203626 <pgdir_alloc_page+0x5c>
ffffffffc02035ee:	0009b783          	ld	a5,0(s3)
ffffffffc02035f2:	4505                	li	a0,1
ffffffffc02035f4:	6f9c                	ld	a5,24(a5)
ffffffffc02035f6:	9782                	jalr	a5
ffffffffc02035f8:	842a                	mv	s0,a0
    if (page != NULL)
ffffffffc02035fa:	cc09                	beqz	s0,ffffffffc0203614 <pgdir_alloc_page+0x4a>
        if (page_insert(pgdir, page, la, perm) != 0)
ffffffffc02035fc:	86ca                	mv	a3,s2
ffffffffc02035fe:	8626                	mv	a2,s1
ffffffffc0203600:	85a2                	mv	a1,s0
ffffffffc0203602:	8552                	mv	a0,s4
ffffffffc0203604:	fd1fe0ef          	jal	ra,ffffffffc02025d4 <page_insert>
ffffffffc0203608:	e915                	bnez	a0,ffffffffc020363c <pgdir_alloc_page+0x72>
        assert(page_ref(page) == 1);
ffffffffc020360a:	4018                	lw	a4,0(s0)
        page->pra_vaddr = la;
ffffffffc020360c:	fc04                	sd	s1,56(s0)
        assert(page_ref(page) == 1);
ffffffffc020360e:	4785                	li	a5,1
ffffffffc0203610:	04f71e63          	bne	a4,a5,ffffffffc020366c <pgdir_alloc_page+0xa2>
}
ffffffffc0203614:	70a2                	ld	ra,40(sp)
ffffffffc0203616:	8522                	mv	a0,s0
ffffffffc0203618:	7402                	ld	s0,32(sp)
ffffffffc020361a:	64e2                	ld	s1,24(sp)
ffffffffc020361c:	6942                	ld	s2,16(sp)
ffffffffc020361e:	69a2                	ld	s3,8(sp)
ffffffffc0203620:	6a02                	ld	s4,0(sp)
ffffffffc0203622:	6145                	addi	sp,sp,48
ffffffffc0203624:	8082                	ret
        intr_disable();
ffffffffc0203626:	b4efd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc020362a:	0009b783          	ld	a5,0(s3)
ffffffffc020362e:	4505                	li	a0,1
ffffffffc0203630:	6f9c                	ld	a5,24(a5)
ffffffffc0203632:	9782                	jalr	a5
ffffffffc0203634:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0203636:	b38fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc020363a:	b7c1                	j	ffffffffc02035fa <pgdir_alloc_page+0x30>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020363c:	100027f3          	csrr	a5,sstatus
ffffffffc0203640:	8b89                	andi	a5,a5,2
ffffffffc0203642:	eb89                	bnez	a5,ffffffffc0203654 <pgdir_alloc_page+0x8a>
        pmm_manager->free_pages(base, n);
ffffffffc0203644:	0009b783          	ld	a5,0(s3)
ffffffffc0203648:	8522                	mv	a0,s0
ffffffffc020364a:	4585                	li	a1,1
ffffffffc020364c:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc020364e:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc0203650:	9782                	jalr	a5
    if (flag)
ffffffffc0203652:	b7c9                	j	ffffffffc0203614 <pgdir_alloc_page+0x4a>
        intr_disable();
ffffffffc0203654:	b20fd0ef          	jal	ra,ffffffffc0200974 <intr_disable>
ffffffffc0203658:	0009b783          	ld	a5,0(s3)
ffffffffc020365c:	8522                	mv	a0,s0
ffffffffc020365e:	4585                	li	a1,1
ffffffffc0203660:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc0203662:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc0203664:	9782                	jalr	a5
        intr_enable();
ffffffffc0203666:	b08fd0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc020366a:	b76d                	j	ffffffffc0203614 <pgdir_alloc_page+0x4a>
        assert(page_ref(page) == 1);
ffffffffc020366c:	00003697          	auipc	a3,0x3
ffffffffc0203670:	6d468693          	addi	a3,a3,1748 # ffffffffc0206d40 <default_pmm_manager+0x7d0>
ffffffffc0203674:	00003617          	auipc	a2,0x3
ffffffffc0203678:	b4c60613          	addi	a2,a2,-1204 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc020367c:	1f500593          	li	a1,501
ffffffffc0203680:	00003517          	auipc	a0,0x3
ffffffffc0203684:	04050513          	addi	a0,a0,64 # ffffffffc02066c0 <default_pmm_manager+0x150>
ffffffffc0203688:	dc7fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc020368c <print_pgdir>:
    return 0;
}

// print_pgdir - print the PDT&PT of the current process
void print_pgdir(void)
{
ffffffffc020368c:	7119                	addi	sp,sp,-128
    cprintf("-------------------- BEGIN --------------------\n");
ffffffffc020368e:	00003517          	auipc	a0,0x3
ffffffffc0203692:	6ca50513          	addi	a0,a0,1738 # ffffffffc0206d58 <default_pmm_manager+0x7e8>
{
ffffffffc0203696:	fc86                	sd	ra,120(sp)
ffffffffc0203698:	f8a2                	sd	s0,112(sp)
ffffffffc020369a:	f4a6                	sd	s1,104(sp)
ffffffffc020369c:	f0ca                	sd	s2,96(sp)
ffffffffc020369e:	ecce                	sd	s3,88(sp)
ffffffffc02036a0:	e8d2                	sd	s4,80(sp)
ffffffffc02036a2:	e4d6                	sd	s5,72(sp)
ffffffffc02036a4:	e0da                	sd	s6,64(sp)
ffffffffc02036a6:	fc5e                	sd	s7,56(sp)
ffffffffc02036a8:	f862                	sd	s8,48(sp)
ffffffffc02036aa:	f466                	sd	s9,40(sp)
ffffffffc02036ac:	f06a                	sd	s10,32(sp)
ffffffffc02036ae:	ec6e                	sd	s11,24(sp)
    cprintf("-------------------- BEGIN --------------------\n");
ffffffffc02036b0:	ae5fc0ef          	jal	ra,ffffffffc0200194 <cprintf>
    pde_t *pd1 = (current != NULL && current->mm != NULL) ? current->mm->pgdir
ffffffffc02036b4:	000a7797          	auipc	a5,0xa7
ffffffffc02036b8:	0a47b783          	ld	a5,164(a5) # ffffffffc02aa758 <current>
                                                           : boot_pgdir_va;
ffffffffc02036bc:	c791                	beqz	a5,ffffffffc02036c8 <print_pgdir+0x3c>
    pde_t *pd1 = (current != NULL && current->mm != NULL) ? current->mm->pgdir
ffffffffc02036be:	779c                	ld	a5,40(a5)
ffffffffc02036c0:	c781                	beqz	a5,ffffffffc02036c8 <print_pgdir+0x3c>
                                                           : boot_pgdir_va;
ffffffffc02036c2:	0187ba03          	ld	s4,24(a5)
ffffffffc02036c6:	a029                	j	ffffffffc02036d0 <print_pgdir+0x44>
ffffffffc02036c8:	000a7a17          	auipc	s4,0xa7
ffffffffc02036cc:	060a3a03          	ld	s4,96(s4) # ffffffffc02aa728 <boot_pgdir_va>
    return KADDR(page2pa(page));
ffffffffc02036d0:	5c7d                	li	s8,-1
ffffffffc02036d2:	6b05                	lui	s6,0x1
ffffffffc02036d4:	00cc5793          	srli	a5,s8,0xc
ffffffffc02036d8:	9b52                	add	s6,s6,s4
{
ffffffffc02036da:	4a81                	li	s5,0
    for (int i = 0; i < NPDEENTRY; i++)
    {
        // skip invalid entries and level-1 leaf entries (the 1GB kernel mapping)
        if (!(pd1[i] & PTE_V) || (pd1[i] & (PTE_R | PTE_X)))
ffffffffc02036dc:	4b85                	li	s7,1
ffffffffc02036de:	e43e                	sd	a5,8(sp)
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc02036e0:	000a7d17          	auipc	s10,0xa7
ffffffffc02036e4:	068d0d13          	addi	s10,s10,104 # ffffffffc02aa748 <str.0>
        {
            if (!(pd0[j] & PTE_V) || !(pd0[j] & PTE_U))
            {
                continue;
            }
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc02036e8:	00003997          	auipc	s3,0x3
ffffffffc02036ec:	6a898993          	addi	s3,s3,1704 # ffffffffc0206d90 <default_pmm_manager+0x820>
ffffffffc02036f0:	a801                	j	ffffffffc0203700 <print_pgdir+0x74>
    for (int i = 0; i < NPDEENTRY; i++)
ffffffffc02036f2:	400007b7          	lui	a5,0x40000
ffffffffc02036f6:	0a21                	addi	s4,s4,8
ffffffffc02036f8:	01578abb          	addw	s5,a5,s5
ffffffffc02036fc:	0b6a0763          	beq	s4,s6,ffffffffc02037aa <print_pgdir+0x11e>
        if (!(pd1[i] & PTE_V) || (pd1[i] & (PTE_R | PTE_X)))
ffffffffc0203700:	000a3783          	ld	a5,0(s4)
ffffffffc0203704:	00b7f713          	andi	a4,a5,11
ffffffffc0203708:	ff7715e3          	bne	a4,s7,ffffffffc02036f2 <print_pgdir+0x66>
    if (PPN(pa) >= npage)
ffffffffc020370c:	000a7717          	auipc	a4,0xa7
ffffffffc0203710:	02470713          	addi	a4,a4,36 # ffffffffc02aa730 <npage>
ffffffffc0203714:	6318                	ld	a4,0(a4)
    return pa2page(PDE_ADDR(pde));
ffffffffc0203716:	078a                	slli	a5,a5,0x2
ffffffffc0203718:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020371a:	0ce7f963          	bgeu	a5,a4,ffffffffc02037ec <print_pgdir+0x160>
    return KADDR(page2pa(page));
ffffffffc020371e:	66a2                	ld	a3,8(sp)
ffffffffc0203720:	00d7f633          	and	a2,a5,a3
    return page2ppn(page) << PGSHIFT;
ffffffffc0203724:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc0203726:	0ae67663          	bgeu	a2,a4,ffffffffc02037d2 <print_pgdir+0x146>
ffffffffc020372a:	000a7717          	auipc	a4,0xa7
ffffffffc020372e:	02670713          	addi	a4,a4,38 # ffffffffc02aa750 <va_pa_offset>
ffffffffc0203732:	6318                	ld	a4,0(a4)
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc0203734:	000a891b          	sext.w	s2,s5
ffffffffc0203738:	4d81                	li	s11,0
ffffffffc020373a:	00e78cb3          	add	s9,a5,a4
            if (!(pd0[j] & PTE_V) || !(pd0[j] & PTE_U))
ffffffffc020373e:	4c45                	li	s8,17
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc0203740:	6485                	lui	s1,0x1
    str[1] = 'r';
ffffffffc0203742:	07200413          	li	s0,114
ffffffffc0203746:	a811                	j	ffffffffc020375a <print_pgdir+0xce>
        for (int j = 0; j < NPTEENTRY; j++)
ffffffffc0203748:	002007b7          	lui	a5,0x200
ffffffffc020374c:	01b78dbb          	addw	s11,a5,s11
ffffffffc0203750:	400007b7          	lui	a5,0x40000
ffffffffc0203754:	0ca1                	addi	s9,s9,8
ffffffffc0203756:	f8fd8ee3          	beq	s11,a5,ffffffffc02036f2 <print_pgdir+0x66>
            if (!(pd0[j] & PTE_V) || !(pd0[j] & PTE_U))
ffffffffc020375a:	000cb783          	ld	a5,0(s9)
ffffffffc020375e:	0117f613          	andi	a2,a5,17
ffffffffc0203762:	ff8613e3          	bne	a2,s8,ffffffffc0203748 <print_pgdir+0xbc>
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc0203766:	01b965b3          	or	a1,s2,s11
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc020376a:	0107f893          	andi	a7,a5,16
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc020376e:	00958633          	add	a2,a1,s1
                    PGADDR(i, j, 0, 0) + PGSIZE, perm2str(pd0[j] & PTE_USER));
ffffffffc0203772:	2781                	sext.w	a5,a5
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc0203774:	07500513          	li	a0,117
ffffffffc0203778:	00089463          	bnez	a7,ffffffffc0203780 <print_pgdir+0xf4>
ffffffffc020377c:	02d00513          	li	a0,45
ffffffffc0203780:	00ad0023          	sb	a0,0(s10)
    str[1] = 'r';
ffffffffc0203784:	008d00a3          	sb	s0,1(s10)
    str[2] = (perm & PTE_W) ? 'w' : '-';
ffffffffc0203788:	8b91                	andi	a5,a5,4
ffffffffc020378a:	07700893          	li	a7,119
ffffffffc020378e:	e399                	bnez	a5,ffffffffc0203794 <print_pgdir+0x108>
ffffffffc0203790:	02d00893          	li	a7,45
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc0203794:	86ea                	mv	a3,s10
ffffffffc0203796:	854e                	mv	a0,s3
    str[2] = (perm & PTE_W) ? 'w' : '-';
ffffffffc0203798:	011d0123          	sb	a7,2(s10)
    str[3] = '\0';
ffffffffc020379c:	000a7797          	auipc	a5,0xa7
ffffffffc02037a0:	fa0787a3          	sb	zero,-81(a5) # ffffffffc02aa74b <str.0+0x3>
            cprintf("  %016lx-%016lx %s\n", PGADDR(i, j, 0, 0),
ffffffffc02037a4:	9f1fc0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc02037a8:	b745                	j	ffffffffc0203748 <print_pgdir+0xbc>
        }
    }
    cprintf("--------------------- END ---------------------\n");
}
ffffffffc02037aa:	7446                	ld	s0,112(sp)
ffffffffc02037ac:	70e6                	ld	ra,120(sp)
ffffffffc02037ae:	74a6                	ld	s1,104(sp)
ffffffffc02037b0:	7906                	ld	s2,96(sp)
ffffffffc02037b2:	69e6                	ld	s3,88(sp)
ffffffffc02037b4:	6a46                	ld	s4,80(sp)
ffffffffc02037b6:	6aa6                	ld	s5,72(sp)
ffffffffc02037b8:	6b06                	ld	s6,64(sp)
ffffffffc02037ba:	7be2                	ld	s7,56(sp)
ffffffffc02037bc:	7c42                	ld	s8,48(sp)
ffffffffc02037be:	7ca2                	ld	s9,40(sp)
ffffffffc02037c0:	7d02                	ld	s10,32(sp)
ffffffffc02037c2:	6de2                	ld	s11,24(sp)
    cprintf("--------------------- END ---------------------\n");
ffffffffc02037c4:	00003517          	auipc	a0,0x3
ffffffffc02037c8:	5e450513          	addi	a0,a0,1508 # ffffffffc0206da8 <default_pmm_manager+0x838>
}
ffffffffc02037cc:	6109                	addi	sp,sp,128
    cprintf("--------------------- END ---------------------\n");
ffffffffc02037ce:	9c7fc06f          	j	ffffffffc0200194 <cprintf>
ffffffffc02037d2:	86be                	mv	a3,a5
ffffffffc02037d4:	00003617          	auipc	a2,0x3
ffffffffc02037d8:	dd460613          	addi	a2,a2,-556 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02037dc:	07100593          	li	a1,113
ffffffffc02037e0:	00003517          	auipc	a0,0x3
ffffffffc02037e4:	df050513          	addi	a0,a0,-528 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc02037e8:	c67fc0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02037ec:	00003617          	auipc	a2,0x3
ffffffffc02037f0:	e8c60613          	addi	a2,a2,-372 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc02037f4:	06900593          	li	a1,105
ffffffffc02037f8:	00003517          	auipc	a0,0x3
ffffffffc02037fc:	dd850513          	addi	a0,a0,-552 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0203800:	c4ffc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203804 <check_vma_overlap.part.0>:
    return vma;
}

// check_vma_overlap - check if vma1 overlaps vma2 ?
static inline void
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0203804:	1141                	addi	sp,sp,-16
{
    assert(prev->vm_start < prev->vm_end);
    assert(prev->vm_end <= next->vm_start);
    assert(next->vm_start < next->vm_end);
ffffffffc0203806:	00003697          	auipc	a3,0x3
ffffffffc020380a:	5da68693          	addi	a3,a3,1498 # ffffffffc0206de0 <default_pmm_manager+0x870>
ffffffffc020380e:	00003617          	auipc	a2,0x3
ffffffffc0203812:	9b260613          	addi	a2,a2,-1614 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203816:	07400593          	li	a1,116
ffffffffc020381a:	00003517          	auipc	a0,0x3
ffffffffc020381e:	5e650513          	addi	a0,a0,1510 # ffffffffc0206e00 <default_pmm_manager+0x890>
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0203822:	e406                	sd	ra,8(sp)
    assert(next->vm_start < next->vm_end);
ffffffffc0203824:	c2bfc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203828 <mm_create>:
{
ffffffffc0203828:	1141                	addi	sp,sp,-16
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc020382a:	04000513          	li	a0,64
{
ffffffffc020382e:	e406                	sd	ra,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203830:	c1efe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
    if (mm != NULL)
ffffffffc0203834:	cd19                	beqz	a0,ffffffffc0203852 <mm_create+0x2a>
    elm->prev = elm->next = elm;
ffffffffc0203836:	e508                	sd	a0,8(a0)
ffffffffc0203838:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc020383a:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc020383e:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203842:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc0203846:	02053423          	sd	zero,40(a0)
}

static inline void
set_mm_count(struct mm_struct *mm, int val)
{
    mm->mm_count = val;
ffffffffc020384a:	02052823          	sw	zero,48(a0)
typedef volatile bool lock_t;

static inline void
lock_init(lock_t *lock)
{
    *lock = 0;
ffffffffc020384e:	02053c23          	sd	zero,56(a0)
}
ffffffffc0203852:	60a2                	ld	ra,8(sp)
ffffffffc0203854:	0141                	addi	sp,sp,16
ffffffffc0203856:	8082                	ret

ffffffffc0203858 <find_vma>:
{
ffffffffc0203858:	86aa                	mv	a3,a0
    if (mm != NULL)
ffffffffc020385a:	c505                	beqz	a0,ffffffffc0203882 <find_vma+0x2a>
        vma = mm->mmap_cache;
ffffffffc020385c:	6908                	ld	a0,16(a0)
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc020385e:	c501                	beqz	a0,ffffffffc0203866 <find_vma+0xe>
ffffffffc0203860:	651c                	ld	a5,8(a0)
ffffffffc0203862:	02f5f263          	bgeu	a1,a5,ffffffffc0203886 <find_vma+0x2e>
    return listelm->next;
ffffffffc0203866:	669c                	ld	a5,8(a3)
            while ((le = list_next(le)) != list)
ffffffffc0203868:	00f68d63          	beq	a3,a5,ffffffffc0203882 <find_vma+0x2a>
                if (vma->vm_start <= addr && addr < vma->vm_end)
ffffffffc020386c:	fe87b703          	ld	a4,-24(a5)
ffffffffc0203870:	00e5e663          	bltu	a1,a4,ffffffffc020387c <find_vma+0x24>
ffffffffc0203874:	ff07b703          	ld	a4,-16(a5)
ffffffffc0203878:	00e5ec63          	bltu	a1,a4,ffffffffc0203890 <find_vma+0x38>
ffffffffc020387c:	679c                	ld	a5,8(a5)
            while ((le = list_next(le)) != list)
ffffffffc020387e:	fef697e3          	bne	a3,a5,ffffffffc020386c <find_vma+0x14>
    struct vma_struct *vma = NULL;
ffffffffc0203882:	4501                	li	a0,0
}
ffffffffc0203884:	8082                	ret
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc0203886:	691c                	ld	a5,16(a0)
ffffffffc0203888:	fcf5ffe3          	bgeu	a1,a5,ffffffffc0203866 <find_vma+0xe>
            mm->mmap_cache = vma;
ffffffffc020388c:	ea88                	sd	a0,16(a3)
ffffffffc020388e:	8082                	ret
                vma = le2vma(le, list_link);
ffffffffc0203890:	fe078513          	addi	a0,a5,-32
            mm->mmap_cache = vma;
ffffffffc0203894:	ea88                	sd	a0,16(a3)
ffffffffc0203896:	8082                	ret

ffffffffc0203898 <insert_vma_struct>:
}

// insert_vma_struct -insert vma in mm's list link
void insert_vma_struct(struct mm_struct *mm, struct vma_struct *vma)
{
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203898:	6590                	ld	a2,8(a1)
ffffffffc020389a:	0105b803          	ld	a6,16(a1)
{
ffffffffc020389e:	1141                	addi	sp,sp,-16
ffffffffc02038a0:	e406                	sd	ra,8(sp)
ffffffffc02038a2:	87aa                	mv	a5,a0
    assert(vma->vm_start < vma->vm_end);
ffffffffc02038a4:	01066763          	bltu	a2,a6,ffffffffc02038b2 <insert_vma_struct+0x1a>
ffffffffc02038a8:	a085                	j	ffffffffc0203908 <insert_vma_struct+0x70>

    list_entry_t *le = list;
    while ((le = list_next(le)) != list)
    {
        struct vma_struct *mmap_prev = le2vma(le, list_link);
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02038aa:	fe87b703          	ld	a4,-24(a5)
ffffffffc02038ae:	04e66863          	bltu	a2,a4,ffffffffc02038fe <insert_vma_struct+0x66>
ffffffffc02038b2:	86be                	mv	a3,a5
ffffffffc02038b4:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != list)
ffffffffc02038b6:	fef51ae3          	bne	a0,a5,ffffffffc02038aa <insert_vma_struct+0x12>
    }

    le_next = list_next(le_prev);

    /* check overlap */
    if (le_prev != list)
ffffffffc02038ba:	02a68463          	beq	a3,a0,ffffffffc02038e2 <insert_vma_struct+0x4a>
    {
        check_vma_overlap(le2vma(le_prev, list_link), vma);
ffffffffc02038be:	ff06b703          	ld	a4,-16(a3)
    assert(prev->vm_start < prev->vm_end);
ffffffffc02038c2:	fe86b883          	ld	a7,-24(a3)
ffffffffc02038c6:	08e8f163          	bgeu	a7,a4,ffffffffc0203948 <insert_vma_struct+0xb0>
    assert(prev->vm_end <= next->vm_start);
ffffffffc02038ca:	04e66f63          	bltu	a2,a4,ffffffffc0203928 <insert_vma_struct+0x90>
    }
    if (le_next != list)
ffffffffc02038ce:	00f50a63          	beq	a0,a5,ffffffffc02038e2 <insert_vma_struct+0x4a>
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02038d2:	fe87b703          	ld	a4,-24(a5)
    assert(prev->vm_end <= next->vm_start);
ffffffffc02038d6:	05076963          	bltu	a4,a6,ffffffffc0203928 <insert_vma_struct+0x90>
    assert(next->vm_start < next->vm_end);
ffffffffc02038da:	ff07b603          	ld	a2,-16(a5)
ffffffffc02038de:	02c77363          	bgeu	a4,a2,ffffffffc0203904 <insert_vma_struct+0x6c>
    }

    vma->vm_mm = mm;
    list_add_after(le_prev, &(vma->list_link));

    mm->map_count++;
ffffffffc02038e2:	5118                	lw	a4,32(a0)
    vma->vm_mm = mm;
ffffffffc02038e4:	e188                	sd	a0,0(a1)
    list_add_after(le_prev, &(vma->list_link));
ffffffffc02038e6:	02058613          	addi	a2,a1,32
    prev->next = next->prev = elm;
ffffffffc02038ea:	e390                	sd	a2,0(a5)
ffffffffc02038ec:	e690                	sd	a2,8(a3)
}
ffffffffc02038ee:	60a2                	ld	ra,8(sp)
    elm->next = next;
ffffffffc02038f0:	f59c                	sd	a5,40(a1)
    elm->prev = prev;
ffffffffc02038f2:	f194                	sd	a3,32(a1)
    mm->map_count++;
ffffffffc02038f4:	0017079b          	addiw	a5,a4,1
ffffffffc02038f8:	d11c                	sw	a5,32(a0)
}
ffffffffc02038fa:	0141                	addi	sp,sp,16
ffffffffc02038fc:	8082                	ret
    if (le_prev != list)
ffffffffc02038fe:	fca690e3          	bne	a3,a0,ffffffffc02038be <insert_vma_struct+0x26>
ffffffffc0203902:	bfd1                	j	ffffffffc02038d6 <insert_vma_struct+0x3e>
ffffffffc0203904:	f01ff0ef          	jal	ra,ffffffffc0203804 <check_vma_overlap.part.0>
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203908:	00003697          	auipc	a3,0x3
ffffffffc020390c:	50868693          	addi	a3,a3,1288 # ffffffffc0206e10 <default_pmm_manager+0x8a0>
ffffffffc0203910:	00003617          	auipc	a2,0x3
ffffffffc0203914:	8b060613          	addi	a2,a2,-1872 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203918:	07a00593          	li	a1,122
ffffffffc020391c:	00003517          	auipc	a0,0x3
ffffffffc0203920:	4e450513          	addi	a0,a0,1252 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203924:	b2bfc0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(prev->vm_end <= next->vm_start);
ffffffffc0203928:	00003697          	auipc	a3,0x3
ffffffffc020392c:	52868693          	addi	a3,a3,1320 # ffffffffc0206e50 <default_pmm_manager+0x8e0>
ffffffffc0203930:	00003617          	auipc	a2,0x3
ffffffffc0203934:	89060613          	addi	a2,a2,-1904 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203938:	07300593          	li	a1,115
ffffffffc020393c:	00003517          	auipc	a0,0x3
ffffffffc0203940:	4c450513          	addi	a0,a0,1220 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203944:	b0bfc0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(prev->vm_start < prev->vm_end);
ffffffffc0203948:	00003697          	auipc	a3,0x3
ffffffffc020394c:	4e868693          	addi	a3,a3,1256 # ffffffffc0206e30 <default_pmm_manager+0x8c0>
ffffffffc0203950:	00003617          	auipc	a2,0x3
ffffffffc0203954:	87060613          	addi	a2,a2,-1936 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203958:	07200593          	li	a1,114
ffffffffc020395c:	00003517          	auipc	a0,0x3
ffffffffc0203960:	4a450513          	addi	a0,a0,1188 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203964:	aebfc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203968 <mm_destroy>:

// mm_destroy - free mm and mm internal fields
void mm_destroy(struct mm_struct *mm)
{
    assert(mm_count(mm) == 0);
ffffffffc0203968:	591c                	lw	a5,48(a0)
{
ffffffffc020396a:	1141                	addi	sp,sp,-16
ffffffffc020396c:	e406                	sd	ra,8(sp)
ffffffffc020396e:	e022                	sd	s0,0(sp)
    assert(mm_count(mm) == 0);
ffffffffc0203970:	e78d                	bnez	a5,ffffffffc020399a <mm_destroy+0x32>
ffffffffc0203972:	842a                	mv	s0,a0
    return listelm->next;
ffffffffc0203974:	6508                	ld	a0,8(a0)

    list_entry_t *list = &(mm->mmap_list), *le;
    while ((le = list_next(list)) != list)
ffffffffc0203976:	00a40c63          	beq	s0,a0,ffffffffc020398e <mm_destroy+0x26>
    __list_del(listelm->prev, listelm->next);
ffffffffc020397a:	6118                	ld	a4,0(a0)
ffffffffc020397c:	651c                	ld	a5,8(a0)
    {
        list_del(le);
        kfree(le2vma(le, list_link)); // kfree vma
ffffffffc020397e:	1501                	addi	a0,a0,-32
    prev->next = next;
ffffffffc0203980:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0203982:	e398                	sd	a4,0(a5)
ffffffffc0203984:	b7afe0ef          	jal	ra,ffffffffc0201cfe <kfree>
    return listelm->next;
ffffffffc0203988:	6408                	ld	a0,8(s0)
    while ((le = list_next(list)) != list)
ffffffffc020398a:	fea418e3          	bne	s0,a0,ffffffffc020397a <mm_destroy+0x12>
    }
    kfree(mm); // kfree mm
ffffffffc020398e:	8522                	mv	a0,s0
    mm = NULL;
}
ffffffffc0203990:	6402                	ld	s0,0(sp)
ffffffffc0203992:	60a2                	ld	ra,8(sp)
ffffffffc0203994:	0141                	addi	sp,sp,16
    kfree(mm); // kfree mm
ffffffffc0203996:	b68fe06f          	j	ffffffffc0201cfe <kfree>
    assert(mm_count(mm) == 0);
ffffffffc020399a:	00003697          	auipc	a3,0x3
ffffffffc020399e:	4d668693          	addi	a3,a3,1238 # ffffffffc0206e70 <default_pmm_manager+0x900>
ffffffffc02039a2:	00003617          	auipc	a2,0x3
ffffffffc02039a6:	81e60613          	addi	a2,a2,-2018 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc02039aa:	09e00593          	li	a1,158
ffffffffc02039ae:	00003517          	auipc	a0,0x3
ffffffffc02039b2:	45250513          	addi	a0,a0,1106 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc02039b6:	a99fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc02039ba <mm_map>:

int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags,
           struct vma_struct **vma_store)
{
ffffffffc02039ba:	7139                	addi	sp,sp,-64
ffffffffc02039bc:	f822                	sd	s0,48(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02039be:	6405                	lui	s0,0x1
ffffffffc02039c0:	147d                	addi	s0,s0,-1
ffffffffc02039c2:	77fd                	lui	a5,0xfffff
ffffffffc02039c4:	9622                	add	a2,a2,s0
ffffffffc02039c6:	962e                	add	a2,a2,a1
{
ffffffffc02039c8:	f426                	sd	s1,40(sp)
ffffffffc02039ca:	fc06                	sd	ra,56(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02039cc:	00f5f4b3          	and	s1,a1,a5
{
ffffffffc02039d0:	f04a                	sd	s2,32(sp)
ffffffffc02039d2:	ec4e                	sd	s3,24(sp)
ffffffffc02039d4:	e852                	sd	s4,16(sp)
ffffffffc02039d6:	e456                	sd	s5,8(sp)
    if (!USER_ACCESS(start, end))
ffffffffc02039d8:	002005b7          	lui	a1,0x200
ffffffffc02039dc:	00f67433          	and	s0,a2,a5
ffffffffc02039e0:	06b4e363          	bltu	s1,a1,ffffffffc0203a46 <mm_map+0x8c>
ffffffffc02039e4:	0684f163          	bgeu	s1,s0,ffffffffc0203a46 <mm_map+0x8c>
ffffffffc02039e8:	4785                	li	a5,1
ffffffffc02039ea:	07fe                	slli	a5,a5,0x1f
ffffffffc02039ec:	0487ed63          	bltu	a5,s0,ffffffffc0203a46 <mm_map+0x8c>
ffffffffc02039f0:	89aa                	mv	s3,a0
    {
        return -E_INVAL;
    }

    assert(mm != NULL);
ffffffffc02039f2:	cd21                	beqz	a0,ffffffffc0203a4a <mm_map+0x90>

    int ret = -E_INVAL;

    struct vma_struct *vma;
    if ((vma = find_vma(mm, start)) != NULL && end > vma->vm_start)
ffffffffc02039f4:	85a6                	mv	a1,s1
ffffffffc02039f6:	8ab6                	mv	s5,a3
ffffffffc02039f8:	8a3a                	mv	s4,a4
ffffffffc02039fa:	e5fff0ef          	jal	ra,ffffffffc0203858 <find_vma>
ffffffffc02039fe:	c501                	beqz	a0,ffffffffc0203a06 <mm_map+0x4c>
ffffffffc0203a00:	651c                	ld	a5,8(a0)
ffffffffc0203a02:	0487e263          	bltu	a5,s0,ffffffffc0203a46 <mm_map+0x8c>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203a06:	03000513          	li	a0,48
ffffffffc0203a0a:	a44fe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
ffffffffc0203a0e:	892a                	mv	s2,a0
    {
        goto out;
    }
    ret = -E_NO_MEM;
ffffffffc0203a10:	5571                	li	a0,-4
    if (vma != NULL)
ffffffffc0203a12:	02090163          	beqz	s2,ffffffffc0203a34 <mm_map+0x7a>

    if ((vma = vma_create(start, end, vm_flags)) == NULL)
    {
        goto out;
    }
    insert_vma_struct(mm, vma);
ffffffffc0203a16:	854e                	mv	a0,s3
        vma->vm_start = vm_start;
ffffffffc0203a18:	00993423          	sd	s1,8(s2)
        vma->vm_end = vm_end;
ffffffffc0203a1c:	00893823          	sd	s0,16(s2)
        vma->vm_flags = vm_flags;
ffffffffc0203a20:	01592c23          	sw	s5,24(s2)
    insert_vma_struct(mm, vma);
ffffffffc0203a24:	85ca                	mv	a1,s2
ffffffffc0203a26:	e73ff0ef          	jal	ra,ffffffffc0203898 <insert_vma_struct>
    if (vma_store != NULL)
    {
        *vma_store = vma;
    }
    ret = 0;
ffffffffc0203a2a:	4501                	li	a0,0
    if (vma_store != NULL)
ffffffffc0203a2c:	000a0463          	beqz	s4,ffffffffc0203a34 <mm_map+0x7a>
        *vma_store = vma;
ffffffffc0203a30:	012a3023          	sd	s2,0(s4)

out:
    return ret;
}
ffffffffc0203a34:	70e2                	ld	ra,56(sp)
ffffffffc0203a36:	7442                	ld	s0,48(sp)
ffffffffc0203a38:	74a2                	ld	s1,40(sp)
ffffffffc0203a3a:	7902                	ld	s2,32(sp)
ffffffffc0203a3c:	69e2                	ld	s3,24(sp)
ffffffffc0203a3e:	6a42                	ld	s4,16(sp)
ffffffffc0203a40:	6aa2                	ld	s5,8(sp)
ffffffffc0203a42:	6121                	addi	sp,sp,64
ffffffffc0203a44:	8082                	ret
        return -E_INVAL;
ffffffffc0203a46:	5575                	li	a0,-3
ffffffffc0203a48:	b7f5                	j	ffffffffc0203a34 <mm_map+0x7a>
    assert(mm != NULL);
ffffffffc0203a4a:	00003697          	auipc	a3,0x3
ffffffffc0203a4e:	43e68693          	addi	a3,a3,1086 # ffffffffc0206e88 <default_pmm_manager+0x918>
ffffffffc0203a52:	00002617          	auipc	a2,0x2
ffffffffc0203a56:	76e60613          	addi	a2,a2,1902 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203a5a:	0b300593          	li	a1,179
ffffffffc0203a5e:	00003517          	auipc	a0,0x3
ffffffffc0203a62:	3a250513          	addi	a0,a0,930 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203a66:	9e9fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203a6a <dup_mmap>:

//lab5 function3 [待分工]
// dup_mmap - copy the vma list of "from" to "to", and copy the page content
int dup_mmap(struct mm_struct *to, struct mm_struct *from)
{
ffffffffc0203a6a:	7139                	addi	sp,sp,-64
ffffffffc0203a6c:	fc06                	sd	ra,56(sp)
ffffffffc0203a6e:	f822                	sd	s0,48(sp)
ffffffffc0203a70:	f426                	sd	s1,40(sp)
ffffffffc0203a72:	f04a                	sd	s2,32(sp)
ffffffffc0203a74:	ec4e                	sd	s3,24(sp)
ffffffffc0203a76:	e852                	sd	s4,16(sp)
ffffffffc0203a78:	e456                	sd	s5,8(sp)
    assert(to != NULL && from != NULL);
ffffffffc0203a7a:	c52d                	beqz	a0,ffffffffc0203ae4 <dup_mmap+0x7a>
ffffffffc0203a7c:	892a                	mv	s2,a0
ffffffffc0203a7e:	84ae                	mv	s1,a1
    list_entry_t *list = &(from->mmap_list), *le = list;
ffffffffc0203a80:	842e                	mv	s0,a1
    assert(to != NULL && from != NULL);
ffffffffc0203a82:	e595                	bnez	a1,ffffffffc0203aae <dup_mmap+0x44>
ffffffffc0203a84:	a085                	j	ffffffffc0203ae4 <dup_mmap+0x7a>
        struct vma_struct *new_vma = vma_create(vma->vm_start, vma->vm_end, vma->vm_flags);
        if (new_vma == NULL)
        {
            return -E_NO_MEM;
        }
        insert_vma_struct(to, new_vma);
ffffffffc0203a86:	854a                	mv	a0,s2
        vma->vm_start = vm_start;
ffffffffc0203a88:	0155b423          	sd	s5,8(a1) # 200008 <_binary_obj___user_exit_out_size+0x1f4ee8>
        vma->vm_end = vm_end;
ffffffffc0203a8c:	0145b823          	sd	s4,16(a1)
        vma->vm_flags = vm_flags;
ffffffffc0203a90:	0135ac23          	sw	s3,24(a1)
        insert_vma_struct(to, new_vma);
ffffffffc0203a94:	e05ff0ef          	jal	ra,ffffffffc0203898 <insert_vma_struct>

        // fork does not share the physical pages with the parent
        bool share = 0;
        if (copy_range(to->pgdir, from->pgdir, vma->vm_start, vma->vm_end, share) != 0)
ffffffffc0203a98:	ff043683          	ld	a3,-16(s0) # ff0 <_binary_obj___user_faultread_out_size-0x8bc0>
ffffffffc0203a9c:	fe843603          	ld	a2,-24(s0)
ffffffffc0203aa0:	6c8c                	ld	a1,24(s1)
ffffffffc0203aa2:	01893503          	ld	a0,24(s2)
ffffffffc0203aa6:	4701                	li	a4,0
ffffffffc0203aa8:	90dff0ef          	jal	ra,ffffffffc02033b4 <copy_range>
ffffffffc0203aac:	e105                	bnez	a0,ffffffffc0203acc <dup_mmap+0x62>
ffffffffc0203aae:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203ab0:	02848863          	beq	s1,s0,ffffffffc0203ae0 <dup_mmap+0x76>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203ab4:	03000513          	li	a0,48
        struct vma_struct *new_vma = vma_create(vma->vm_start, vma->vm_end, vma->vm_flags);
ffffffffc0203ab8:	fe843a83          	ld	s5,-24(s0)
ffffffffc0203abc:	ff043a03          	ld	s4,-16(s0)
ffffffffc0203ac0:	ff842983          	lw	s3,-8(s0)
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203ac4:	98afe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
ffffffffc0203ac8:	85aa                	mv	a1,a0
    if (vma != NULL)
ffffffffc0203aca:	fd55                	bnez	a0,ffffffffc0203a86 <dup_mmap+0x1c>
            return -E_NO_MEM;
ffffffffc0203acc:	5571                	li	a0,-4
        {
            return -E_NO_MEM;
        }
    }
    return 0;
}
ffffffffc0203ace:	70e2                	ld	ra,56(sp)
ffffffffc0203ad0:	7442                	ld	s0,48(sp)
ffffffffc0203ad2:	74a2                	ld	s1,40(sp)
ffffffffc0203ad4:	7902                	ld	s2,32(sp)
ffffffffc0203ad6:	69e2                	ld	s3,24(sp)
ffffffffc0203ad8:	6a42                	ld	s4,16(sp)
ffffffffc0203ada:	6aa2                	ld	s5,8(sp)
ffffffffc0203adc:	6121                	addi	sp,sp,64
ffffffffc0203ade:	8082                	ret
    return 0;
ffffffffc0203ae0:	4501                	li	a0,0
ffffffffc0203ae2:	b7f5                	j	ffffffffc0203ace <dup_mmap+0x64>
    assert(to != NULL && from != NULL);
ffffffffc0203ae4:	00003697          	auipc	a3,0x3
ffffffffc0203ae8:	3b468693          	addi	a3,a3,948 # ffffffffc0206e98 <default_pmm_manager+0x928>
ffffffffc0203aec:	00002617          	auipc	a2,0x2
ffffffffc0203af0:	6d460613          	addi	a2,a2,1748 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203af4:	0d100593          	li	a1,209
ffffffffc0203af8:	00003517          	auipc	a0,0x3
ffffffffc0203afc:	30850513          	addi	a0,a0,776 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203b00:	94ffc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203b04 <exit_mmap>:

void exit_mmap(struct mm_struct *mm)
{
ffffffffc0203b04:	1101                	addi	sp,sp,-32
ffffffffc0203b06:	ec06                	sd	ra,24(sp)
ffffffffc0203b08:	e822                	sd	s0,16(sp)
ffffffffc0203b0a:	e426                	sd	s1,8(sp)
ffffffffc0203b0c:	e04a                	sd	s2,0(sp)
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203b0e:	c531                	beqz	a0,ffffffffc0203b5a <exit_mmap+0x56>
ffffffffc0203b10:	591c                	lw	a5,48(a0)
ffffffffc0203b12:	84aa                	mv	s1,a0
ffffffffc0203b14:	e3b9                	bnez	a5,ffffffffc0203b5a <exit_mmap+0x56>
ffffffffc0203b16:	6500                	ld	s0,8(a0)
    pde_t *pgdir = mm->pgdir;
ffffffffc0203b18:	01853903          	ld	s2,24(a0)
    list_entry_t *list = &(mm->mmap_list), *le = list;
    while ((le = list_next(le)) != list)
ffffffffc0203b1c:	02850663          	beq	a0,s0,ffffffffc0203b48 <exit_mmap+0x44>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        unmap_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203b20:	ff043603          	ld	a2,-16(s0)
ffffffffc0203b24:	fe843583          	ld	a1,-24(s0)
ffffffffc0203b28:	854a                	mv	a0,s2
ffffffffc0203b2a:	e36fe0ef          	jal	ra,ffffffffc0202160 <unmap_range>
ffffffffc0203b2e:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203b30:	fe8498e3          	bne	s1,s0,ffffffffc0203b20 <exit_mmap+0x1c>
ffffffffc0203b34:	6400                	ld	s0,8(s0)
    }
    while ((le = list_next(le)) != list)
ffffffffc0203b36:	00848c63          	beq	s1,s0,ffffffffc0203b4e <exit_mmap+0x4a>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        exit_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203b3a:	ff043603          	ld	a2,-16(s0)
ffffffffc0203b3e:	fe843583          	ld	a1,-24(s0)
ffffffffc0203b42:	854a                	mv	a0,s2
ffffffffc0203b44:	f62fe0ef          	jal	ra,ffffffffc02022a6 <exit_range>
ffffffffc0203b48:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203b4a:	fe8498e3          	bne	s1,s0,ffffffffc0203b3a <exit_mmap+0x36>
    }
}
ffffffffc0203b4e:	60e2                	ld	ra,24(sp)
ffffffffc0203b50:	6442                	ld	s0,16(sp)
ffffffffc0203b52:	64a2                	ld	s1,8(sp)
ffffffffc0203b54:	6902                	ld	s2,0(sp)
ffffffffc0203b56:	6105                	addi	sp,sp,32
ffffffffc0203b58:	8082                	ret
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0203b5a:	00003697          	auipc	a3,0x3
ffffffffc0203b5e:	35e68693          	addi	a3,a3,862 # ffffffffc0206eb8 <default_pmm_manager+0x948>
ffffffffc0203b62:	00002617          	auipc	a2,0x2
ffffffffc0203b66:	65e60613          	addi	a2,a2,1630 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203b6a:	0e900593          	li	a1,233
ffffffffc0203b6e:	00003517          	auipc	a0,0x3
ffffffffc0203b72:	29250513          	addi	a0,a0,658 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203b76:	8d9fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203b7a <vmm_init>:
}

// vmm_init - initialize virtual memory management
//          - now just call check_vmm to check correctness of vmm
void vmm_init(void)
{
ffffffffc0203b7a:	7139                	addi	sp,sp,-64
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203b7c:	04000513          	li	a0,64
{
ffffffffc0203b80:	fc06                	sd	ra,56(sp)
ffffffffc0203b82:	f822                	sd	s0,48(sp)
ffffffffc0203b84:	f426                	sd	s1,40(sp)
ffffffffc0203b86:	f04a                	sd	s2,32(sp)
ffffffffc0203b88:	ec4e                	sd	s3,24(sp)
ffffffffc0203b8a:	e852                	sd	s4,16(sp)
ffffffffc0203b8c:	e456                	sd	s5,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203b8e:	8c0fe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
    if (mm != NULL)
ffffffffc0203b92:	2e050663          	beqz	a0,ffffffffc0203e7e <vmm_init+0x304>
ffffffffc0203b96:	84aa                	mv	s1,a0
    elm->prev = elm->next = elm;
ffffffffc0203b98:	e508                	sd	a0,8(a0)
ffffffffc0203b9a:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc0203b9c:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0203ba0:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203ba4:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc0203ba8:	02053423          	sd	zero,40(a0)
ffffffffc0203bac:	02052823          	sw	zero,48(a0)
ffffffffc0203bb0:	02053c23          	sd	zero,56(a0)
ffffffffc0203bb4:	03200413          	li	s0,50
ffffffffc0203bb8:	a811                	j	ffffffffc0203bcc <vmm_init+0x52>
        vma->vm_start = vm_start;
ffffffffc0203bba:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203bbc:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203bbe:	00052c23          	sw	zero,24(a0)
    assert(mm != NULL);

    int step1 = 10, step2 = step1 * 10;

    int i;
    for (i = step1; i >= 1; i--)
ffffffffc0203bc2:	146d                	addi	s0,s0,-5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203bc4:	8526                	mv	a0,s1
ffffffffc0203bc6:	cd3ff0ef          	jal	ra,ffffffffc0203898 <insert_vma_struct>
    for (i = step1; i >= 1; i--)
ffffffffc0203bca:	c80d                	beqz	s0,ffffffffc0203bfc <vmm_init+0x82>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203bcc:	03000513          	li	a0,48
ffffffffc0203bd0:	87efe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
ffffffffc0203bd4:	85aa                	mv	a1,a0
ffffffffc0203bd6:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc0203bda:	f165                	bnez	a0,ffffffffc0203bba <vmm_init+0x40>
        assert(vma != NULL);
ffffffffc0203bdc:	00003697          	auipc	a3,0x3
ffffffffc0203be0:	47468693          	addi	a3,a3,1140 # ffffffffc0207050 <default_pmm_manager+0xae0>
ffffffffc0203be4:	00002617          	auipc	a2,0x2
ffffffffc0203be8:	5dc60613          	addi	a2,a2,1500 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203bec:	12d00593          	li	a1,301
ffffffffc0203bf0:	00003517          	auipc	a0,0x3
ffffffffc0203bf4:	21050513          	addi	a0,a0,528 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203bf8:	857fc0ef          	jal	ra,ffffffffc020044e <__panic>
ffffffffc0203bfc:	03700413          	li	s0,55
    }

    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c00:	1f900913          	li	s2,505
ffffffffc0203c04:	a819                	j	ffffffffc0203c1a <vmm_init+0xa0>
        vma->vm_start = vm_start;
ffffffffc0203c06:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc0203c08:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0203c0a:	00052c23          	sw	zero,24(a0)
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c0e:	0415                	addi	s0,s0,5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0203c10:	8526                	mv	a0,s1
ffffffffc0203c12:	c87ff0ef          	jal	ra,ffffffffc0203898 <insert_vma_struct>
    for (i = step1 + 1; i <= step2; i++)
ffffffffc0203c16:	03240a63          	beq	s0,s2,ffffffffc0203c4a <vmm_init+0xd0>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203c1a:	03000513          	li	a0,48
ffffffffc0203c1e:	830fe0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
ffffffffc0203c22:	85aa                	mv	a1,a0
ffffffffc0203c24:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc0203c28:	fd79                	bnez	a0,ffffffffc0203c06 <vmm_init+0x8c>
        assert(vma != NULL);
ffffffffc0203c2a:	00003697          	auipc	a3,0x3
ffffffffc0203c2e:	42668693          	addi	a3,a3,1062 # ffffffffc0207050 <default_pmm_manager+0xae0>
ffffffffc0203c32:	00002617          	auipc	a2,0x2
ffffffffc0203c36:	58e60613          	addi	a2,a2,1422 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203c3a:	13400593          	li	a1,308
ffffffffc0203c3e:	00003517          	auipc	a0,0x3
ffffffffc0203c42:	1c250513          	addi	a0,a0,450 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203c46:	809fc0ef          	jal	ra,ffffffffc020044e <__panic>
    return listelm->next;
ffffffffc0203c4a:	649c                	ld	a5,8(s1)
ffffffffc0203c4c:	471d                	li	a4,7
    }

    list_entry_t *le = list_next(&(mm->mmap_list));

    for (i = 1; i <= step2; i++)
ffffffffc0203c4e:	1fb00593          	li	a1,507
    {
        assert(le != &(mm->mmap_list));
ffffffffc0203c52:	16f48663          	beq	s1,a5,ffffffffc0203dbe <vmm_init+0x244>
        struct vma_struct *mmap = le2vma(le, list_link);
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203c56:	fe87b603          	ld	a2,-24(a5) # ffffffffffffefe8 <end+0x3fd54874>
ffffffffc0203c5a:	ffe70693          	addi	a3,a4,-2
ffffffffc0203c5e:	10d61063          	bne	a2,a3,ffffffffc0203d5e <vmm_init+0x1e4>
ffffffffc0203c62:	ff07b683          	ld	a3,-16(a5)
ffffffffc0203c66:	0ed71c63          	bne	a4,a3,ffffffffc0203d5e <vmm_init+0x1e4>
    for (i = 1; i <= step2; i++)
ffffffffc0203c6a:	0715                	addi	a4,a4,5
ffffffffc0203c6c:	679c                	ld	a5,8(a5)
ffffffffc0203c6e:	feb712e3          	bne	a4,a1,ffffffffc0203c52 <vmm_init+0xd8>
ffffffffc0203c72:	4a1d                	li	s4,7
ffffffffc0203c74:	4415                	li	s0,5
        le = list_next(le);
    }

    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203c76:	1f900a93          	li	s5,505
    {
        struct vma_struct *vma1 = find_vma(mm, i);
ffffffffc0203c7a:	85a2                	mv	a1,s0
ffffffffc0203c7c:	8526                	mv	a0,s1
ffffffffc0203c7e:	bdbff0ef          	jal	ra,ffffffffc0203858 <find_vma>
ffffffffc0203c82:	892a                	mv	s2,a0
        assert(vma1 != NULL);
ffffffffc0203c84:	16050d63          	beqz	a0,ffffffffc0203dfe <vmm_init+0x284>
        struct vma_struct *vma2 = find_vma(mm, i + 1);
ffffffffc0203c88:	00140593          	addi	a1,s0,1
ffffffffc0203c8c:	8526                	mv	a0,s1
ffffffffc0203c8e:	bcbff0ef          	jal	ra,ffffffffc0203858 <find_vma>
ffffffffc0203c92:	89aa                	mv	s3,a0
        assert(vma2 != NULL);
ffffffffc0203c94:	14050563          	beqz	a0,ffffffffc0203dde <vmm_init+0x264>
        struct vma_struct *vma3 = find_vma(mm, i + 2);
ffffffffc0203c98:	85d2                	mv	a1,s4
ffffffffc0203c9a:	8526                	mv	a0,s1
ffffffffc0203c9c:	bbdff0ef          	jal	ra,ffffffffc0203858 <find_vma>
        assert(vma3 == NULL);
ffffffffc0203ca0:	16051f63          	bnez	a0,ffffffffc0203e1e <vmm_init+0x2a4>
        struct vma_struct *vma4 = find_vma(mm, i + 3);
ffffffffc0203ca4:	00340593          	addi	a1,s0,3
ffffffffc0203ca8:	8526                	mv	a0,s1
ffffffffc0203caa:	bafff0ef          	jal	ra,ffffffffc0203858 <find_vma>
        assert(vma4 == NULL);
ffffffffc0203cae:	1a051863          	bnez	a0,ffffffffc0203e5e <vmm_init+0x2e4>
        struct vma_struct *vma5 = find_vma(mm, i + 4);
ffffffffc0203cb2:	00440593          	addi	a1,s0,4
ffffffffc0203cb6:	8526                	mv	a0,s1
ffffffffc0203cb8:	ba1ff0ef          	jal	ra,ffffffffc0203858 <find_vma>
        assert(vma5 == NULL);
ffffffffc0203cbc:	18051163          	bnez	a0,ffffffffc0203e3e <vmm_init+0x2c4>

        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203cc0:	00893783          	ld	a5,8(s2)
ffffffffc0203cc4:	0a879d63          	bne	a5,s0,ffffffffc0203d7e <vmm_init+0x204>
ffffffffc0203cc8:	01093783          	ld	a5,16(s2)
ffffffffc0203ccc:	0b479963          	bne	a5,s4,ffffffffc0203d7e <vmm_init+0x204>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203cd0:	0089b783          	ld	a5,8(s3)
ffffffffc0203cd4:	0c879563          	bne	a5,s0,ffffffffc0203d9e <vmm_init+0x224>
ffffffffc0203cd8:	0109b783          	ld	a5,16(s3)
ffffffffc0203cdc:	0d479163          	bne	a5,s4,ffffffffc0203d9e <vmm_init+0x224>
    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203ce0:	0415                	addi	s0,s0,5
ffffffffc0203ce2:	0a15                	addi	s4,s4,5
ffffffffc0203ce4:	f9541be3          	bne	s0,s5,ffffffffc0203c7a <vmm_init+0x100>
ffffffffc0203ce8:	4411                	li	s0,4
    }

    for (i = 4; i >= 0; i--)
ffffffffc0203cea:	597d                	li	s2,-1
    {
        struct vma_struct *vma_below_5 = find_vma(mm, i);
ffffffffc0203cec:	85a2                	mv	a1,s0
ffffffffc0203cee:	8526                	mv	a0,s1
ffffffffc0203cf0:	b69ff0ef          	jal	ra,ffffffffc0203858 <find_vma>
ffffffffc0203cf4:	0004059b          	sext.w	a1,s0
        if (vma_below_5 != NULL)
ffffffffc0203cf8:	c90d                	beqz	a0,ffffffffc0203d2a <vmm_init+0x1b0>
        {
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
ffffffffc0203cfa:	6914                	ld	a3,16(a0)
ffffffffc0203cfc:	6510                	ld	a2,8(a0)
ffffffffc0203cfe:	00003517          	auipc	a0,0x3
ffffffffc0203d02:	2da50513          	addi	a0,a0,730 # ffffffffc0206fd8 <default_pmm_manager+0xa68>
ffffffffc0203d06:	c8efc0ef          	jal	ra,ffffffffc0200194 <cprintf>
        }
        assert(vma_below_5 == NULL);
ffffffffc0203d0a:	00003697          	auipc	a3,0x3
ffffffffc0203d0e:	2f668693          	addi	a3,a3,758 # ffffffffc0207000 <default_pmm_manager+0xa90>
ffffffffc0203d12:	00002617          	auipc	a2,0x2
ffffffffc0203d16:	4ae60613          	addi	a2,a2,1198 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203d1a:	15a00593          	li	a1,346
ffffffffc0203d1e:	00003517          	auipc	a0,0x3
ffffffffc0203d22:	0e250513          	addi	a0,a0,226 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203d26:	f28fc0ef          	jal	ra,ffffffffc020044e <__panic>
    for (i = 4; i >= 0; i--)
ffffffffc0203d2a:	147d                	addi	s0,s0,-1
ffffffffc0203d2c:	fd2410e3          	bne	s0,s2,ffffffffc0203cec <vmm_init+0x172>
    }

    mm_destroy(mm);
ffffffffc0203d30:	8526                	mv	a0,s1
ffffffffc0203d32:	c37ff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>

    cprintf("check_vma_struct() succeeded!\n");
ffffffffc0203d36:	00003517          	auipc	a0,0x3
ffffffffc0203d3a:	2e250513          	addi	a0,a0,738 # ffffffffc0207018 <default_pmm_manager+0xaa8>
ffffffffc0203d3e:	c56fc0ef          	jal	ra,ffffffffc0200194 <cprintf>
}
ffffffffc0203d42:	7442                	ld	s0,48(sp)
ffffffffc0203d44:	70e2                	ld	ra,56(sp)
ffffffffc0203d46:	74a2                	ld	s1,40(sp)
ffffffffc0203d48:	7902                	ld	s2,32(sp)
ffffffffc0203d4a:	69e2                	ld	s3,24(sp)
ffffffffc0203d4c:	6a42                	ld	s4,16(sp)
ffffffffc0203d4e:	6aa2                	ld	s5,8(sp)
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203d50:	00003517          	auipc	a0,0x3
ffffffffc0203d54:	2e850513          	addi	a0,a0,744 # ffffffffc0207038 <default_pmm_manager+0xac8>
}
ffffffffc0203d58:	6121                	addi	sp,sp,64
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203d5a:	c3afc06f          	j	ffffffffc0200194 <cprintf>
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203d5e:	00003697          	auipc	a3,0x3
ffffffffc0203d62:	19268693          	addi	a3,a3,402 # ffffffffc0206ef0 <default_pmm_manager+0x980>
ffffffffc0203d66:	00002617          	auipc	a2,0x2
ffffffffc0203d6a:	45a60613          	addi	a2,a2,1114 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203d6e:	13e00593          	li	a1,318
ffffffffc0203d72:	00003517          	auipc	a0,0x3
ffffffffc0203d76:	08e50513          	addi	a0,a0,142 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203d7a:	ed4fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203d7e:	00003697          	auipc	a3,0x3
ffffffffc0203d82:	1fa68693          	addi	a3,a3,506 # ffffffffc0206f78 <default_pmm_manager+0xa08>
ffffffffc0203d86:	00002617          	auipc	a2,0x2
ffffffffc0203d8a:	43a60613          	addi	a2,a2,1082 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203d8e:	14f00593          	li	a1,335
ffffffffc0203d92:	00003517          	auipc	a0,0x3
ffffffffc0203d96:	06e50513          	addi	a0,a0,110 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203d9a:	eb4fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203d9e:	00003697          	auipc	a3,0x3
ffffffffc0203da2:	20a68693          	addi	a3,a3,522 # ffffffffc0206fa8 <default_pmm_manager+0xa38>
ffffffffc0203da6:	00002617          	auipc	a2,0x2
ffffffffc0203daa:	41a60613          	addi	a2,a2,1050 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203dae:	15000593          	li	a1,336
ffffffffc0203db2:	00003517          	auipc	a0,0x3
ffffffffc0203db6:	04e50513          	addi	a0,a0,78 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203dba:	e94fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(le != &(mm->mmap_list));
ffffffffc0203dbe:	00003697          	auipc	a3,0x3
ffffffffc0203dc2:	11a68693          	addi	a3,a3,282 # ffffffffc0206ed8 <default_pmm_manager+0x968>
ffffffffc0203dc6:	00002617          	auipc	a2,0x2
ffffffffc0203dca:	3fa60613          	addi	a2,a2,1018 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203dce:	13c00593          	li	a1,316
ffffffffc0203dd2:	00003517          	auipc	a0,0x3
ffffffffc0203dd6:	02e50513          	addi	a0,a0,46 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203dda:	e74fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma2 != NULL);
ffffffffc0203dde:	00003697          	auipc	a3,0x3
ffffffffc0203de2:	15a68693          	addi	a3,a3,346 # ffffffffc0206f38 <default_pmm_manager+0x9c8>
ffffffffc0203de6:	00002617          	auipc	a2,0x2
ffffffffc0203dea:	3da60613          	addi	a2,a2,986 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203dee:	14700593          	li	a1,327
ffffffffc0203df2:	00003517          	auipc	a0,0x3
ffffffffc0203df6:	00e50513          	addi	a0,a0,14 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203dfa:	e54fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma1 != NULL);
ffffffffc0203dfe:	00003697          	auipc	a3,0x3
ffffffffc0203e02:	12a68693          	addi	a3,a3,298 # ffffffffc0206f28 <default_pmm_manager+0x9b8>
ffffffffc0203e06:	00002617          	auipc	a2,0x2
ffffffffc0203e0a:	3ba60613          	addi	a2,a2,954 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203e0e:	14500593          	li	a1,325
ffffffffc0203e12:	00003517          	auipc	a0,0x3
ffffffffc0203e16:	fee50513          	addi	a0,a0,-18 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203e1a:	e34fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma3 == NULL);
ffffffffc0203e1e:	00003697          	auipc	a3,0x3
ffffffffc0203e22:	12a68693          	addi	a3,a3,298 # ffffffffc0206f48 <default_pmm_manager+0x9d8>
ffffffffc0203e26:	00002617          	auipc	a2,0x2
ffffffffc0203e2a:	39a60613          	addi	a2,a2,922 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203e2e:	14900593          	li	a1,329
ffffffffc0203e32:	00003517          	auipc	a0,0x3
ffffffffc0203e36:	fce50513          	addi	a0,a0,-50 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203e3a:	e14fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma5 == NULL);
ffffffffc0203e3e:	00003697          	auipc	a3,0x3
ffffffffc0203e42:	12a68693          	addi	a3,a3,298 # ffffffffc0206f68 <default_pmm_manager+0x9f8>
ffffffffc0203e46:	00002617          	auipc	a2,0x2
ffffffffc0203e4a:	37a60613          	addi	a2,a2,890 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203e4e:	14d00593          	li	a1,333
ffffffffc0203e52:	00003517          	auipc	a0,0x3
ffffffffc0203e56:	fae50513          	addi	a0,a0,-82 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203e5a:	df4fc0ef          	jal	ra,ffffffffc020044e <__panic>
        assert(vma4 == NULL);
ffffffffc0203e5e:	00003697          	auipc	a3,0x3
ffffffffc0203e62:	0fa68693          	addi	a3,a3,250 # ffffffffc0206f58 <default_pmm_manager+0x9e8>
ffffffffc0203e66:	00002617          	auipc	a2,0x2
ffffffffc0203e6a:	35a60613          	addi	a2,a2,858 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203e6e:	14b00593          	li	a1,331
ffffffffc0203e72:	00003517          	auipc	a0,0x3
ffffffffc0203e76:	f8e50513          	addi	a0,a0,-114 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203e7a:	dd4fc0ef          	jal	ra,ffffffffc020044e <__panic>
    assert(mm != NULL);
ffffffffc0203e7e:	00003697          	auipc	a3,0x3
ffffffffc0203e82:	00a68693          	addi	a3,a3,10 # ffffffffc0206e88 <default_pmm_manager+0x918>
ffffffffc0203e86:	00002617          	auipc	a2,0x2
ffffffffc0203e8a:	33a60613          	addi	a2,a2,826 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0203e8e:	12500593          	li	a1,293
ffffffffc0203e92:	00003517          	auipc	a0,0x3
ffffffffc0203e96:	f6e50513          	addi	a0,a0,-146 # ffffffffc0206e00 <default_pmm_manager+0x890>
ffffffffc0203e9a:	db4fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0203e9e <user_mem_check>:
}
bool user_mem_check(struct mm_struct *mm, uintptr_t addr, size_t len, bool write)
{
ffffffffc0203e9e:	7179                	addi	sp,sp,-48
ffffffffc0203ea0:	f022                	sd	s0,32(sp)
ffffffffc0203ea2:	f406                	sd	ra,40(sp)
ffffffffc0203ea4:	ec26                	sd	s1,24(sp)
ffffffffc0203ea6:	e84a                	sd	s2,16(sp)
ffffffffc0203ea8:	e44e                	sd	s3,8(sp)
ffffffffc0203eaa:	e052                	sd	s4,0(sp)
ffffffffc0203eac:	842e                	mv	s0,a1
    if (mm != NULL)
ffffffffc0203eae:	c135                	beqz	a0,ffffffffc0203f12 <user_mem_check+0x74>
    {
        if (!USER_ACCESS(addr, addr + len))
ffffffffc0203eb0:	002007b7          	lui	a5,0x200
ffffffffc0203eb4:	04f5e663          	bltu	a1,a5,ffffffffc0203f00 <user_mem_check+0x62>
ffffffffc0203eb8:	00c584b3          	add	s1,a1,a2
ffffffffc0203ebc:	0495f263          	bgeu	a1,s1,ffffffffc0203f00 <user_mem_check+0x62>
ffffffffc0203ec0:	4785                	li	a5,1
ffffffffc0203ec2:	07fe                	slli	a5,a5,0x1f
ffffffffc0203ec4:	0297ee63          	bltu	a5,s1,ffffffffc0203f00 <user_mem_check+0x62>
ffffffffc0203ec8:	892a                	mv	s2,a0
ffffffffc0203eca:	89b6                	mv	s3,a3
            {
                return 0;
            }
            if (write && (vma->vm_flags & VM_STACK))
            {
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203ecc:	6a05                	lui	s4,0x1
ffffffffc0203ece:	a821                	j	ffffffffc0203ee6 <user_mem_check+0x48>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203ed0:	0027f693          	andi	a3,a5,2
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203ed4:	9752                	add	a4,a4,s4
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203ed6:	8ba1                	andi	a5,a5,8
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203ed8:	c685                	beqz	a3,ffffffffc0203f00 <user_mem_check+0x62>
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203eda:	c399                	beqz	a5,ffffffffc0203ee0 <user_mem_check+0x42>
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203edc:	02e46263          	bltu	s0,a4,ffffffffc0203f00 <user_mem_check+0x62>
                { // check stack start & size
                    return 0;
                }
            }
            start = vma->vm_end;
ffffffffc0203ee0:	6900                	ld	s0,16(a0)
        while (start < end)
ffffffffc0203ee2:	04947663          	bgeu	s0,s1,ffffffffc0203f2e <user_mem_check+0x90>
            if ((vma = find_vma(mm, start)) == NULL || start < vma->vm_start)
ffffffffc0203ee6:	85a2                	mv	a1,s0
ffffffffc0203ee8:	854a                	mv	a0,s2
ffffffffc0203eea:	96fff0ef          	jal	ra,ffffffffc0203858 <find_vma>
ffffffffc0203eee:	c909                	beqz	a0,ffffffffc0203f00 <user_mem_check+0x62>
ffffffffc0203ef0:	6518                	ld	a4,8(a0)
ffffffffc0203ef2:	00e46763          	bltu	s0,a4,ffffffffc0203f00 <user_mem_check+0x62>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203ef6:	4d1c                	lw	a5,24(a0)
ffffffffc0203ef8:	fc099ce3          	bnez	s3,ffffffffc0203ed0 <user_mem_check+0x32>
ffffffffc0203efc:	8b85                	andi	a5,a5,1
ffffffffc0203efe:	f3ed                	bnez	a5,ffffffffc0203ee0 <user_mem_check+0x42>
            return 0;
ffffffffc0203f00:	4501                	li	a0,0
        }
        return 1;
    }
    return KERN_ACCESS(addr, addr + len);
ffffffffc0203f02:	70a2                	ld	ra,40(sp)
ffffffffc0203f04:	7402                	ld	s0,32(sp)
ffffffffc0203f06:	64e2                	ld	s1,24(sp)
ffffffffc0203f08:	6942                	ld	s2,16(sp)
ffffffffc0203f0a:	69a2                	ld	s3,8(sp)
ffffffffc0203f0c:	6a02                	ld	s4,0(sp)
ffffffffc0203f0e:	6145                	addi	sp,sp,48
ffffffffc0203f10:	8082                	ret
    return KERN_ACCESS(addr, addr + len);
ffffffffc0203f12:	c02007b7          	lui	a5,0xc0200
ffffffffc0203f16:	4501                	li	a0,0
ffffffffc0203f18:	fef5e5e3          	bltu	a1,a5,ffffffffc0203f02 <user_mem_check+0x64>
ffffffffc0203f1c:	962e                	add	a2,a2,a1
ffffffffc0203f1e:	fec5f2e3          	bgeu	a1,a2,ffffffffc0203f02 <user_mem_check+0x64>
ffffffffc0203f22:	c8000537          	lui	a0,0xc8000
ffffffffc0203f26:	0505                	addi	a0,a0,1
ffffffffc0203f28:	00a63533          	sltu	a0,a2,a0
ffffffffc0203f2c:	bfd9                	j	ffffffffc0203f02 <user_mem_check+0x64>
        return 1;
ffffffffc0203f2e:	4505                	li	a0,1
ffffffffc0203f30:	bfc9                	j	ffffffffc0203f02 <user_mem_check+0x64>

ffffffffc0203f32 <kernel_thread_entry>:
.text
.globl kernel_thread_entry
kernel_thread_entry:        # void kernel_thread(void)
	move a0, s1
ffffffffc0203f32:	8526                	mv	a0,s1
	jalr s0
ffffffffc0203f34:	9402                	jalr	s0

	jal do_exit
ffffffffc0203f36:	1df000ef          	jal	ra,ffffffffc0204914 <do_exit>

ffffffffc0203f3a <alloc_proc>:
//lab4 请补充你在lab4中的代码
//LAB4 function2 2512075
//lab5 function2 [待分工] update alloc_proc
static struct proc_struct *
alloc_proc(void)
{
ffffffffc0203f3a:	1141                	addi	sp,sp,-16
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));
ffffffffc0203f3c:	10800513          	li	a0,264
{
ffffffffc0203f40:	e022                	sd	s0,0(sp)
ffffffffc0203f42:	e406                	sd	ra,8(sp)
    struct proc_struct *proc = kmalloc(sizeof(struct proc_struct));
ffffffffc0203f44:	d0bfd0ef          	jal	ra,ffffffffc0201c4e <kmalloc>
ffffffffc0203f48:	842a                	mv	s0,a0
    if (proc != NULL)
ffffffffc0203f4a:	c525                	beqz	a0,ffffffffc0203fb2 <alloc_proc+0x78>
    {
        proc->state = PROC_UNINIT;
ffffffffc0203f4c:	57fd                	li	a5,-1
ffffffffc0203f4e:	1782                	slli	a5,a5,0x20
ffffffffc0203f50:	e11c                	sd	a5,0(a0)
        proc->runs = 0;
        proc->kstack = 0;
        proc->need_resched = 0;
        proc->parent = NULL;
        proc->mm = NULL;
        memset(&(proc->context), 0, sizeof(struct context));
ffffffffc0203f52:	07000613          	li	a2,112
ffffffffc0203f56:	4581                	li	a1,0
        proc->runs = 0;
ffffffffc0203f58:	00052423          	sw	zero,8(a0) # ffffffffc8000008 <end+0x7d55894>
        proc->kstack = 0;
ffffffffc0203f5c:	00053823          	sd	zero,16(a0)
        proc->need_resched = 0;
ffffffffc0203f60:	00053c23          	sd	zero,24(a0)
        proc->parent = NULL;
ffffffffc0203f64:	02053023          	sd	zero,32(a0)
        proc->mm = NULL;
ffffffffc0203f68:	02053423          	sd	zero,40(a0)
        memset(&(proc->context), 0, sizeof(struct context));
ffffffffc0203f6c:	03050513          	addi	a0,a0,48
ffffffffc0203f70:	6c2010ef          	jal	ra,ffffffffc0205632 <memset>
        proc->tf = NULL;
        proc->pgdir = boot_pgdir_pa;
ffffffffc0203f74:	000a6797          	auipc	a5,0xa6
ffffffffc0203f78:	7ac7b783          	ld	a5,1964(a5) # ffffffffc02aa720 <boot_pgdir_pa>
ffffffffc0203f7c:	f45c                	sd	a5,168(s0)
        proc->tf = NULL;
ffffffffc0203f7e:	0a043023          	sd	zero,160(s0)
        proc->flags = 0;
ffffffffc0203f82:	0a042823          	sw	zero,176(s0)
        memset(proc->name, 0, PROC_NAME_LEN + 1);
ffffffffc0203f86:	4641                	li	a2,16
ffffffffc0203f88:	4581                	li	a1,0
ffffffffc0203f8a:	0b440513          	addi	a0,s0,180
ffffffffc0203f8e:	6a4010ef          	jal	ra,ffffffffc0205632 <memset>
        proc->exit_code = 0;
        proc->wait_state = 0;
        proc->cptr = proc->yptr = proc->optr = NULL;
        list_init(&(proc->list_link));
ffffffffc0203f92:	0c840713          	addi	a4,s0,200
        list_init(&(proc->hash_link));
ffffffffc0203f96:	0d840793          	addi	a5,s0,216
        proc->exit_code = 0;
ffffffffc0203f9a:	0e043423          	sd	zero,232(s0)
        proc->cptr = proc->yptr = proc->optr = NULL;
ffffffffc0203f9e:	0e043823          	sd	zero,240(s0)
ffffffffc0203fa2:	0e043c23          	sd	zero,248(s0)
ffffffffc0203fa6:	10043023          	sd	zero,256(s0)
    elm->prev = elm->next = elm;
ffffffffc0203faa:	e878                	sd	a4,208(s0)
ffffffffc0203fac:	e478                	sd	a4,200(s0)
ffffffffc0203fae:	f07c                	sd	a5,224(s0)
ffffffffc0203fb0:	ec7c                	sd	a5,216(s0)
    }
    return proc;
}
ffffffffc0203fb2:	60a2                	ld	ra,8(sp)
ffffffffc0203fb4:	8522                	mv	a0,s0
ffffffffc0203fb6:	6402                	ld	s0,0(sp)
ffffffffc0203fb8:	0141                	addi	sp,sp,16
ffffffffc0203fba:	8082                	ret

ffffffffc0203fbc <forkret>:
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
ffffffffc0203fbc:	000a6797          	auipc	a5,0xa6
ffffffffc0203fc0:	79c7b783          	ld	a5,1948(a5) # ffffffffc02aa758 <current>
ffffffffc0203fc4:	73c8                	ld	a0,160(a5)
ffffffffc0203fc6:	f99fc06f          	j	ffffffffc0200f5e <forkrets>

ffffffffc0203fca <put_pgdir>:
    return pa2page(PADDR(kva));
ffffffffc0203fca:	6d14                	ld	a3,24(a0)
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
ffffffffc0203fcc:	1141                	addi	sp,sp,-16
ffffffffc0203fce:	e406                	sd	ra,8(sp)
ffffffffc0203fd0:	c02007b7          	lui	a5,0xc0200
ffffffffc0203fd4:	02f6ee63          	bltu	a3,a5,ffffffffc0204010 <put_pgdir+0x46>
ffffffffc0203fd8:	000a6517          	auipc	a0,0xa6
ffffffffc0203fdc:	77853503          	ld	a0,1912(a0) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0203fe0:	8e89                	sub	a3,a3,a0
    if (PPN(pa) >= npage)
ffffffffc0203fe2:	82b1                	srli	a3,a3,0xc
ffffffffc0203fe4:	000a6797          	auipc	a5,0xa6
ffffffffc0203fe8:	74c7b783          	ld	a5,1868(a5) # ffffffffc02aa730 <npage>
ffffffffc0203fec:	02f6fe63          	bgeu	a3,a5,ffffffffc0204028 <put_pgdir+0x5e>
    return &pages[PPN(pa) - nbase];
ffffffffc0203ff0:	00003517          	auipc	a0,0x3
ffffffffc0203ff4:	6c853503          	ld	a0,1736(a0) # ffffffffc02076b8 <nbase>
    free_page(kva2page(mm->pgdir));
}
ffffffffc0203ff8:	60a2                	ld	ra,8(sp)
ffffffffc0203ffa:	8e89                	sub	a3,a3,a0
ffffffffc0203ffc:	069a                	slli	a3,a3,0x6
    free_page(kva2page(mm->pgdir));
ffffffffc0203ffe:	000a6517          	auipc	a0,0xa6
ffffffffc0204002:	73a53503          	ld	a0,1850(a0) # ffffffffc02aa738 <pages>
ffffffffc0204006:	4585                	li	a1,1
ffffffffc0204008:	9536                	add	a0,a0,a3
}
ffffffffc020400a:	0141                	addi	sp,sp,16
    free_page(kva2page(mm->pgdir));
ffffffffc020400c:	e5ffd06f          	j	ffffffffc0201e6a <free_pages>
    return pa2page(PADDR(kva));
ffffffffc0204010:	00002617          	auipc	a2,0x2
ffffffffc0204014:	64060613          	addi	a2,a2,1600 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0204018:	07700593          	li	a1,119
ffffffffc020401c:	00002517          	auipc	a0,0x2
ffffffffc0204020:	5b450513          	addi	a0,a0,1460 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0204024:	c2afc0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204028:	00002617          	auipc	a2,0x2
ffffffffc020402c:	65060613          	addi	a2,a2,1616 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc0204030:	06900593          	li	a1,105
ffffffffc0204034:	00002517          	auipc	a0,0x2
ffffffffc0204038:	59c50513          	addi	a0,a0,1436 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc020403c:	c12fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0204040 <setup_pgdir>:
{
ffffffffc0204040:	1101                	addi	sp,sp,-32
ffffffffc0204042:	e426                	sd	s1,8(sp)
ffffffffc0204044:	84aa                	mv	s1,a0
    if ((page = alloc_page()) == NULL)
ffffffffc0204046:	4505                	li	a0,1
{
ffffffffc0204048:	ec06                	sd	ra,24(sp)
ffffffffc020404a:	e822                	sd	s0,16(sp)
    if ((page = alloc_page()) == NULL)
ffffffffc020404c:	de1fd0ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
ffffffffc0204050:	c939                	beqz	a0,ffffffffc02040a6 <setup_pgdir+0x66>
    return page - pages + nbase;
ffffffffc0204052:	000a6697          	auipc	a3,0xa6
ffffffffc0204056:	6e66b683          	ld	a3,1766(a3) # ffffffffc02aa738 <pages>
ffffffffc020405a:	40d506b3          	sub	a3,a0,a3
ffffffffc020405e:	8699                	srai	a3,a3,0x6
ffffffffc0204060:	00003417          	auipc	s0,0x3
ffffffffc0204064:	65843403          	ld	s0,1624(s0) # ffffffffc02076b8 <nbase>
ffffffffc0204068:	96a2                	add	a3,a3,s0
    return KADDR(page2pa(page));
ffffffffc020406a:	00c69793          	slli	a5,a3,0xc
ffffffffc020406e:	83b1                	srli	a5,a5,0xc
ffffffffc0204070:	000a6717          	auipc	a4,0xa6
ffffffffc0204074:	6c073703          	ld	a4,1728(a4) # ffffffffc02aa730 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc0204078:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc020407a:	02e7f863          	bgeu	a5,a4,ffffffffc02040aa <setup_pgdir+0x6a>
ffffffffc020407e:	000a6417          	auipc	s0,0xa6
ffffffffc0204082:	6d243403          	ld	s0,1746(s0) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0204086:	9436                	add	s0,s0,a3
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc0204088:	6605                	lui	a2,0x1
ffffffffc020408a:	000a6597          	auipc	a1,0xa6
ffffffffc020408e:	69e5b583          	ld	a1,1694(a1) # ffffffffc02aa728 <boot_pgdir_va>
ffffffffc0204092:	8522                	mv	a0,s0
ffffffffc0204094:	5b0010ef          	jal	ra,ffffffffc0205644 <memcpy>
    return 0;
ffffffffc0204098:	4501                	li	a0,0
    mm->pgdir = pgdir;
ffffffffc020409a:	ec80                	sd	s0,24(s1)
}
ffffffffc020409c:	60e2                	ld	ra,24(sp)
ffffffffc020409e:	6442                	ld	s0,16(sp)
ffffffffc02040a0:	64a2                	ld	s1,8(sp)
ffffffffc02040a2:	6105                	addi	sp,sp,32
ffffffffc02040a4:	8082                	ret
        return -E_NO_MEM;
ffffffffc02040a6:	5571                	li	a0,-4
ffffffffc02040a8:	bfd5                	j	ffffffffc020409c <setup_pgdir+0x5c>
ffffffffc02040aa:	00002617          	auipc	a2,0x2
ffffffffc02040ae:	4fe60613          	addi	a2,a2,1278 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02040b2:	07100593          	li	a1,113
ffffffffc02040b6:	00002517          	auipc	a0,0x2
ffffffffc02040ba:	51a50513          	addi	a0,a0,1306 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc02040be:	b90fc0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc02040c2 <do_fork>:
    proc->context.sp = (uintptr_t)(proc->tf);
}

// do_fork - create a new process/thread, and return its pid
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
ffffffffc02040c2:	7159                	addi	sp,sp,-112
ffffffffc02040c4:	e8ca                	sd	s2,80(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc02040c6:	000a6917          	auipc	s2,0xa6
ffffffffc02040ca:	6aa90913          	addi	s2,s2,1706 # ffffffffc02aa770 <nr_process>
ffffffffc02040ce:	00092703          	lw	a4,0(s2)
{
ffffffffc02040d2:	f486                	sd	ra,104(sp)
ffffffffc02040d4:	f0a2                	sd	s0,96(sp)
ffffffffc02040d6:	eca6                	sd	s1,88(sp)
ffffffffc02040d8:	e4ce                	sd	s3,72(sp)
ffffffffc02040da:	e0d2                	sd	s4,64(sp)
ffffffffc02040dc:	fc56                	sd	s5,56(sp)
ffffffffc02040de:	f85a                	sd	s6,48(sp)
ffffffffc02040e0:	f45e                	sd	s7,40(sp)
ffffffffc02040e2:	f062                	sd	s8,32(sp)
ffffffffc02040e4:	ec66                	sd	s9,24(sp)
ffffffffc02040e6:	e86a                	sd	s10,16(sp)
ffffffffc02040e8:	e46e                	sd	s11,8(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc02040ea:	6785                	lui	a5,0x1
ffffffffc02040ec:	2ef75b63          	bge	a4,a5,ffffffffc02043e2 <do_fork+0x320>
ffffffffc02040f0:	8a2a                	mv	s4,a0
ffffffffc02040f2:	89ae                	mv	s3,a1
ffffffffc02040f4:	84b2                	mv	s1,a2
    {
        return -E_NO_FREE_PROC;
    }

    struct proc_struct *proc = alloc_proc();
ffffffffc02040f6:	e45ff0ef          	jal	ra,ffffffffc0203f3a <alloc_proc>
ffffffffc02040fa:	842a                	mv	s0,a0
    if (proc == NULL)
ffffffffc02040fc:	2e050863          	beqz	a0,ffffffffc02043ec <do_fork+0x32a>
    {
        return -E_NO_MEM;
    }
    proc->parent = current;
ffffffffc0204100:	000a6c17          	auipc	s8,0xa6
ffffffffc0204104:	658c0c13          	addi	s8,s8,1624 # ffffffffc02aa758 <current>
ffffffffc0204108:	000c3783          	ld	a5,0(s8)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc020410c:	4509                	li	a0,2
    proc->parent = current;
ffffffffc020410e:	f01c                	sd	a5,32(s0)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204110:	d1dfd0ef          	jal	ra,ffffffffc0201e2c <alloc_pages>
    if (page != NULL)
ffffffffc0204114:	2a050d63          	beqz	a0,ffffffffc02043ce <do_fork+0x30c>
    return page - pages + nbase;
ffffffffc0204118:	000a6a97          	auipc	s5,0xa6
ffffffffc020411c:	620a8a93          	addi	s5,s5,1568 # ffffffffc02aa738 <pages>
ffffffffc0204120:	000ab683          	ld	a3,0(s5)
ffffffffc0204124:	00003b17          	auipc	s6,0x3
ffffffffc0204128:	594b0b13          	addi	s6,s6,1428 # ffffffffc02076b8 <nbase>
ffffffffc020412c:	000b3783          	ld	a5,0(s6)
ffffffffc0204130:	40d506b3          	sub	a3,a0,a3
ffffffffc0204134:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0204136:	000a6b97          	auipc	s7,0xa6
ffffffffc020413a:	5fab8b93          	addi	s7,s7,1530 # ffffffffc02aa730 <npage>
    return page - pages + nbase;
ffffffffc020413e:	96be                	add	a3,a3,a5
    return KADDR(page2pa(page));
ffffffffc0204140:	000bb703          	ld	a4,0(s7)
ffffffffc0204144:	00c69793          	slli	a5,a3,0xc
ffffffffc0204148:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc020414a:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc020414c:	30e7f363          	bgeu	a5,a4,ffffffffc0204452 <do_fork+0x390>
    struct mm_struct *mm, *oldmm = current->mm;
ffffffffc0204150:	000c3783          	ld	a5,0(s8)
ffffffffc0204154:	000a6c97          	auipc	s9,0xa6
ffffffffc0204158:	5fcc8c93          	addi	s9,s9,1532 # ffffffffc02aa750 <va_pa_offset>
ffffffffc020415c:	000cb703          	ld	a4,0(s9)
ffffffffc0204160:	0287bc03          	ld	s8,40(a5) # 1028 <_binary_obj___user_faultread_out_size-0x8b88>
ffffffffc0204164:	96ba                	add	a3,a3,a4
        proc->kstack = (uintptr_t)page2kva(page);
ffffffffc0204166:	e814                	sd	a3,16(s0)
    if (oldmm == NULL)
ffffffffc0204168:	200c0a63          	beqz	s8,ffffffffc020437c <do_fork+0x2ba>
    if (clone_flags & CLONE_VM)
ffffffffc020416c:	100a7a13          	andi	s4,s4,256
ffffffffc0204170:	180a0163          	beqz	s4,ffffffffc02042f2 <do_fork+0x230>
}

static inline int
mm_count_inc(struct mm_struct *mm)
{
    mm->mm_count += 1;
ffffffffc0204174:	030c2703          	lw	a4,48(s8)
        proc->pgdir = current->pgdir;
ffffffffc0204178:	77d0                	ld	a2,168(a5)
ffffffffc020417a:	0017079b          	addiw	a5,a4,1
ffffffffc020417e:	02fc2823          	sw	a5,48(s8)
        proc->mm = oldmm;
ffffffffc0204182:	03843423          	sd	s8,40(s0)
        proc->pgdir = current->pgdir;
ffffffffc0204186:	f450                	sd	a2,168(s0)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc0204188:	6709                	lui	a4,0x2
ffffffffc020418a:	ee070713          	addi	a4,a4,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x7cd0>
ffffffffc020418e:	9736                	add	a4,a4,a3
    *(proc->tf) = *tf;
ffffffffc0204190:	8626                	mv	a2,s1
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc0204192:	f058                	sd	a4,160(s0)
    *(proc->tf) = *tf;
ffffffffc0204194:	87ba                	mv	a5,a4
ffffffffc0204196:	12048313          	addi	t1,s1,288 # 1120 <_binary_obj___user_faultread_out_size-0x8a90>
ffffffffc020419a:	00063883          	ld	a7,0(a2)
ffffffffc020419e:	00863803          	ld	a6,8(a2)
ffffffffc02041a2:	6a08                	ld	a0,16(a2)
ffffffffc02041a4:	6e0c                	ld	a1,24(a2)
ffffffffc02041a6:	0117b023          	sd	a7,0(a5)
ffffffffc02041aa:	0107b423          	sd	a6,8(a5)
ffffffffc02041ae:	eb88                	sd	a0,16(a5)
ffffffffc02041b0:	ef8c                	sd	a1,24(a5)
ffffffffc02041b2:	02060613          	addi	a2,a2,32
ffffffffc02041b6:	02078793          	addi	a5,a5,32
ffffffffc02041ba:	fe6610e3          	bne	a2,t1,ffffffffc020419a <do_fork+0xd8>
    proc->tf->gpr.a0 = 0;
ffffffffc02041be:	04073823          	sd	zero,80(a4)
    proc->tf->gpr.sp = (stack == 0) ? proc->kstack + KSTACKSIZE : stack;
ffffffffc02041c2:	00099463          	bnez	s3,ffffffffc02041ca <do_fork+0x108>
ffffffffc02041c6:	6989                	lui	s3,0x2
ffffffffc02041c8:	99b6                	add	s3,s3,a3
ffffffffc02041ca:	01373823          	sd	s3,16(a4)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc02041ce:	00000797          	auipc	a5,0x0
ffffffffc02041d2:	dee78793          	addi	a5,a5,-530 # ffffffffc0203fbc <forkret>
ffffffffc02041d6:	f81c                	sd	a5,48(s0)
    proc->context.sp = (uintptr_t)(proc->tf);
ffffffffc02041d8:	fc18                	sd	a4,56(s0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02041da:	100027f3          	csrr	a5,sstatus
ffffffffc02041de:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02041e0:	4981                	li	s3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02041e2:	18079963          	bnez	a5,ffffffffc0204374 <do_fork+0x2b2>
    if (++last_pid >= MAX_PID)
ffffffffc02041e6:	000a2817          	auipc	a6,0xa2
ffffffffc02041ea:	0da80813          	addi	a6,a6,218 # ffffffffc02a62c0 <last_pid.1>
ffffffffc02041ee:	00082783          	lw	a5,0(a6)
ffffffffc02041f2:	6709                	lui	a4,0x2
ffffffffc02041f4:	0017851b          	addiw	a0,a5,1
ffffffffc02041f8:	00a82023          	sw	a0,0(a6)
ffffffffc02041fc:	14e55e63          	bge	a0,a4,ffffffffc0204358 <do_fork+0x296>
    if (last_pid >= next_safe)
ffffffffc0204200:	000a2317          	auipc	t1,0xa2
ffffffffc0204204:	0c430313          	addi	t1,t1,196 # ffffffffc02a62c4 <next_safe.0>
ffffffffc0204208:	00032783          	lw	a5,0(t1)
ffffffffc020420c:	000a6497          	auipc	s1,0xa6
ffffffffc0204210:	4d448493          	addi	s1,s1,1236 # ffffffffc02aa6e0 <proc_list>
ffffffffc0204214:	06f54063          	blt	a0,a5,ffffffffc0204274 <do_fork+0x1b2>
    return listelm->next;
ffffffffc0204218:	000a6497          	auipc	s1,0xa6
ffffffffc020421c:	4c848493          	addi	s1,s1,1224 # ffffffffc02aa6e0 <proc_list>
ffffffffc0204220:	0084be03          	ld	t3,8(s1)
        next_safe = MAX_PID;
ffffffffc0204224:	6789                	lui	a5,0x2
ffffffffc0204226:	00f32023          	sw	a5,0(t1)
ffffffffc020422a:	86aa                	mv	a3,a0
ffffffffc020422c:	4581                	li	a1,0
        while ((le = list_next(le)) != list)
ffffffffc020422e:	6e89                	lui	t4,0x2
ffffffffc0204230:	1a9e0463          	beq	t3,s1,ffffffffc02043d8 <do_fork+0x316>
ffffffffc0204234:	88ae                	mv	a7,a1
ffffffffc0204236:	87f2                	mv	a5,t3
ffffffffc0204238:	6609                	lui	a2,0x2
ffffffffc020423a:	a811                	j	ffffffffc020424e <do_fork+0x18c>
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc020423c:	00e6d663          	bge	a3,a4,ffffffffc0204248 <do_fork+0x186>
ffffffffc0204240:	00c75463          	bge	a4,a2,ffffffffc0204248 <do_fork+0x186>
ffffffffc0204244:	863a                	mv	a2,a4
ffffffffc0204246:	4885                	li	a7,1
ffffffffc0204248:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc020424a:	00978d63          	beq	a5,s1,ffffffffc0204264 <do_fork+0x1a2>
            if (proc->pid == last_pid)
ffffffffc020424e:	f3c7a703          	lw	a4,-196(a5) # 1f3c <_binary_obj___user_faultread_out_size-0x7c74>
ffffffffc0204252:	fed715e3          	bne	a4,a3,ffffffffc020423c <do_fork+0x17a>
                if (++last_pid >= next_safe)
ffffffffc0204256:	2685                	addiw	a3,a3,1
ffffffffc0204258:	10c6d963          	bge	a3,a2,ffffffffc020436a <do_fork+0x2a8>
ffffffffc020425c:	679c                	ld	a5,8(a5)
ffffffffc020425e:	4585                	li	a1,1
        while ((le = list_next(le)) != list)
ffffffffc0204260:	fe9797e3          	bne	a5,s1,ffffffffc020424e <do_fork+0x18c>
ffffffffc0204264:	c581                	beqz	a1,ffffffffc020426c <do_fork+0x1aa>
ffffffffc0204266:	00d82023          	sw	a3,0(a6)
ffffffffc020426a:	8536                	mv	a0,a3
ffffffffc020426c:	00088463          	beqz	a7,ffffffffc0204274 <do_fork+0x1b2>
ffffffffc0204270:	00c32023          	sw	a2,0(t1)
    copy_thread(proc, stack, tf);

    bool intr_flag;
    local_intr_save(intr_flag);
    {
        proc->pid = get_pid();
ffffffffc0204274:	c048                	sw	a0,4(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204276:	45a9                	li	a1,10
ffffffffc0204278:	2501                	sext.w	a0,a0
ffffffffc020427a:	713000ef          	jal	ra,ffffffffc020518c <hash32>
ffffffffc020427e:	02051793          	slli	a5,a0,0x20
ffffffffc0204282:	01c7d513          	srli	a0,a5,0x1c
ffffffffc0204286:	000a2797          	auipc	a5,0xa2
ffffffffc020428a:	45a78793          	addi	a5,a5,1114 # ffffffffc02a66e0 <hash_list>
ffffffffc020428e:	953e                	add	a0,a0,a5
    __list_add(elm, listelm, listelm->next);
ffffffffc0204290:	650c                	ld	a1,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204292:	7014                	ld	a3,32(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204294:	0d840793          	addi	a5,s0,216
    prev->next = next->prev = elm;
ffffffffc0204298:	e19c                	sd	a5,0(a1)
    __list_add(elm, listelm, listelm->next);
ffffffffc020429a:	6490                	ld	a2,8(s1)
    prev->next = next->prev = elm;
ffffffffc020429c:	e51c                	sd	a5,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc020429e:	7af8                	ld	a4,240(a3)
    list_add(&proc_list, &(proc->list_link));
ffffffffc02042a0:	0c840793          	addi	a5,s0,200
    elm->next = next;
ffffffffc02042a4:	f06c                	sd	a1,224(s0)
    elm->prev = prev;
ffffffffc02042a6:	ec68                	sd	a0,216(s0)
    prev->next = next->prev = elm;
ffffffffc02042a8:	e21c                	sd	a5,0(a2)
ffffffffc02042aa:	e49c                	sd	a5,8(s1)
    elm->next = next;
ffffffffc02042ac:	e870                	sd	a2,208(s0)
    elm->prev = prev;
ffffffffc02042ae:	e464                	sd	s1,200(s0)
    proc->yptr = NULL;
ffffffffc02042b0:	0e043c23          	sd	zero,248(s0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc02042b4:	10e43023          	sd	a4,256(s0)
ffffffffc02042b8:	c311                	beqz	a4,ffffffffc02042bc <do_fork+0x1fa>
        proc->optr->yptr = proc;
ffffffffc02042ba:	ff60                	sd	s0,248(a4)
    nr_process++;
ffffffffc02042bc:	00092783          	lw	a5,0(s2)
    proc->parent->cptr = proc;
ffffffffc02042c0:	fae0                	sd	s0,240(a3)
        hash_proc(proc);
        set_links(proc);
        wakeup_proc(proc);
ffffffffc02042c2:	8522                	mv	a0,s0
    nr_process++;
ffffffffc02042c4:	2785                	addiw	a5,a5,1
ffffffffc02042c6:	00f92023          	sw	a5,0(s2)
        wakeup_proc(proc);
ffffffffc02042ca:	4fb000ef          	jal	ra,ffffffffc0204fc4 <wakeup_proc>
    if (flag)
ffffffffc02042ce:	08099263          	bnez	s3,ffffffffc0204352 <do_fork+0x290>
    }
    local_intr_restore(intr_flag);

    return proc->pid;
ffffffffc02042d2:	4048                	lw	a0,4(s0)
bad_fork_cleanup_kstack:
    put_kstack(proc);
bad_fork_cleanup_proc:
    kfree(proc);
    return -E_NO_MEM;
}
ffffffffc02042d4:	70a6                	ld	ra,104(sp)
ffffffffc02042d6:	7406                	ld	s0,96(sp)
ffffffffc02042d8:	64e6                	ld	s1,88(sp)
ffffffffc02042da:	6946                	ld	s2,80(sp)
ffffffffc02042dc:	69a6                	ld	s3,72(sp)
ffffffffc02042de:	6a06                	ld	s4,64(sp)
ffffffffc02042e0:	7ae2                	ld	s5,56(sp)
ffffffffc02042e2:	7b42                	ld	s6,48(sp)
ffffffffc02042e4:	7ba2                	ld	s7,40(sp)
ffffffffc02042e6:	7c02                	ld	s8,32(sp)
ffffffffc02042e8:	6ce2                	ld	s9,24(sp)
ffffffffc02042ea:	6d42                	ld	s10,16(sp)
ffffffffc02042ec:	6da2                	ld	s11,8(sp)
ffffffffc02042ee:	6165                	addi	sp,sp,112
ffffffffc02042f0:	8082                	ret
    mm = mm_create();
ffffffffc02042f2:	d36ff0ef          	jal	ra,ffffffffc0203828 <mm_create>
ffffffffc02042f6:	8d2a                	mv	s10,a0
    if (mm == NULL)
ffffffffc02042f8:	c15d                	beqz	a0,ffffffffc020439e <do_fork+0x2dc>
    if (setup_pgdir(mm) != 0)
ffffffffc02042fa:	d47ff0ef          	jal	ra,ffffffffc0204040 <setup_pgdir>
ffffffffc02042fe:	ed49                	bnez	a0,ffffffffc0204398 <do_fork+0x2d6>
static inline void
lock_mm(struct mm_struct *mm)
{
    if (mm != NULL)
    {
        lock(&(mm->mm_lock));
ffffffffc0204300:	038c0d93          	addi	s11,s8,56
 * test_and_set_bit - Atomically set a bit and return its old value
 * @nr:     the bit to set
 * @addr:   the address to count from
 * */
static inline bool test_and_set_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0204304:	4785                	li	a5,1
ffffffffc0204306:	40fdb7af          	amoor.d	a5,a5,(s11)
}

static inline void
lock(lock_t *lock)
{
    while (!try_lock(lock))
ffffffffc020430a:	8b85                	andi	a5,a5,1
ffffffffc020430c:	4a05                	li	s4,1
ffffffffc020430e:	c799                	beqz	a5,ffffffffc020431c <do_fork+0x25a>
    {
        schedule();
ffffffffc0204310:	535000ef          	jal	ra,ffffffffc0205044 <schedule>
ffffffffc0204314:	414db7af          	amoor.d	a5,s4,(s11)
    while (!try_lock(lock))
ffffffffc0204318:	8b85                	andi	a5,a5,1
ffffffffc020431a:	fbfd                	bnez	a5,ffffffffc0204310 <do_fork+0x24e>
    int ret = dup_mmap(mm, oldmm);
ffffffffc020431c:	85e2                	mv	a1,s8
ffffffffc020431e:	856a                	mv	a0,s10
ffffffffc0204320:	f4aff0ef          	jal	ra,ffffffffc0203a6a <dup_mmap>
 * test_and_clear_bit - Atomically clear a bit and return its old value
 * @nr:     the bit to clear
 * @addr:   the address to count from
 * */
static inline bool test_and_clear_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204324:	57f9                	li	a5,-2
ffffffffc0204326:	038c0713          	addi	a4,s8,56
ffffffffc020432a:	60f737af          	amoand.d	a5,a5,(a4)
ffffffffc020432e:	8b85                	andi	a5,a5,1
}

static inline void
unlock(lock_t *lock)
{
    if (!test_and_clear_bit(0, lock))
ffffffffc0204330:	10078563          	beqz	a5,ffffffffc020443a <do_fork+0x378>
    if (ret != 0)
ffffffffc0204334:	ed21                	bnez	a0,ffffffffc020438c <do_fork+0x2ca>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204336:	018d3783          	ld	a5,24(s10)
ffffffffc020433a:	c0200737          	lui	a4,0xc0200
    proc->mm = mm;
ffffffffc020433e:	03a43423          	sd	s10,40(s0)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204342:	0ce7ef63          	bltu	a5,a4,ffffffffc0204420 <do_fork+0x35e>
ffffffffc0204346:	000cb703          	ld	a4,0(s9)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE) - 1;
ffffffffc020434a:	6814                	ld	a3,16(s0)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc020434c:	8f99                	sub	a5,a5,a4
ffffffffc020434e:	f45c                	sd	a5,168(s0)
    return 0;
ffffffffc0204350:	bd25                	j	ffffffffc0204188 <do_fork+0xc6>
        intr_enable();
ffffffffc0204352:	e1cfc0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0204356:	bfb5                	j	ffffffffc02042d2 <do_fork+0x210>
        last_pid = 1;
ffffffffc0204358:	4785                	li	a5,1
ffffffffc020435a:	00f82023          	sw	a5,0(a6)
        goto inside;
ffffffffc020435e:	4505                	li	a0,1
ffffffffc0204360:	000a2317          	auipc	t1,0xa2
ffffffffc0204364:	f6430313          	addi	t1,t1,-156 # ffffffffc02a62c4 <next_safe.0>
ffffffffc0204368:	bd45                	j	ffffffffc0204218 <do_fork+0x156>
                    if (last_pid >= MAX_PID)
ffffffffc020436a:	01d6c363          	blt	a3,t4,ffffffffc0204370 <do_fork+0x2ae>
                        last_pid = 1;
ffffffffc020436e:	4685                	li	a3,1
                    goto repeat;
ffffffffc0204370:	4585                	li	a1,1
ffffffffc0204372:	bd7d                	j	ffffffffc0204230 <do_fork+0x16e>
        intr_disable();
ffffffffc0204374:	e00fc0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc0204378:	4985                	li	s3,1
ffffffffc020437a:	b5b5                	j	ffffffffc02041e6 <do_fork+0x124>
        proc->pgdir = boot_pgdir_pa;
ffffffffc020437c:	000a6797          	auipc	a5,0xa6
ffffffffc0204380:	3a47b783          	ld	a5,932(a5) # ffffffffc02aa720 <boot_pgdir_pa>
        proc->mm = NULL;
ffffffffc0204384:	02043423          	sd	zero,40(s0)
        proc->pgdir = boot_pgdir_pa;
ffffffffc0204388:	f45c                	sd	a5,168(s0)
        return 0;
ffffffffc020438a:	bbfd                	j	ffffffffc0204188 <do_fork+0xc6>
        exit_mmap(mm);
ffffffffc020438c:	856a                	mv	a0,s10
ffffffffc020438e:	f76ff0ef          	jal	ra,ffffffffc0203b04 <exit_mmap>
        put_pgdir(mm);
ffffffffc0204392:	856a                	mv	a0,s10
ffffffffc0204394:	c37ff0ef          	jal	ra,ffffffffc0203fca <put_pgdir>
        mm_destroy(mm);
ffffffffc0204398:	856a                	mv	a0,s10
ffffffffc020439a:	dceff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc020439e:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc02043a0:	c02007b7          	lui	a5,0xc0200
ffffffffc02043a4:	06f6e263          	bltu	a3,a5,ffffffffc0204408 <do_fork+0x346>
ffffffffc02043a8:	000cb783          	ld	a5,0(s9)
    if (PPN(pa) >= npage)
ffffffffc02043ac:	000bb703          	ld	a4,0(s7)
    return pa2page(PADDR(kva));
ffffffffc02043b0:	40f687b3          	sub	a5,a3,a5
    if (PPN(pa) >= npage)
ffffffffc02043b4:	83b1                	srli	a5,a5,0xc
ffffffffc02043b6:	02e7fd63          	bgeu	a5,a4,ffffffffc02043f0 <do_fork+0x32e>
    return &pages[PPN(pa) - nbase];
ffffffffc02043ba:	000b3703          	ld	a4,0(s6)
ffffffffc02043be:	000ab503          	ld	a0,0(s5)
ffffffffc02043c2:	4589                	li	a1,2
ffffffffc02043c4:	8f99                	sub	a5,a5,a4
ffffffffc02043c6:	079a                	slli	a5,a5,0x6
ffffffffc02043c8:	953e                	add	a0,a0,a5
ffffffffc02043ca:	aa1fd0ef          	jal	ra,ffffffffc0201e6a <free_pages>
    kfree(proc);
ffffffffc02043ce:	8522                	mv	a0,s0
ffffffffc02043d0:	92ffd0ef          	jal	ra,ffffffffc0201cfe <kfree>
    return -E_NO_MEM;
ffffffffc02043d4:	5571                	li	a0,-4
ffffffffc02043d6:	bdfd                	j	ffffffffc02042d4 <do_fork+0x212>
ffffffffc02043d8:	c599                	beqz	a1,ffffffffc02043e6 <do_fork+0x324>
ffffffffc02043da:	00d82023          	sw	a3,0(a6)
    return last_pid;
ffffffffc02043de:	8536                	mv	a0,a3
ffffffffc02043e0:	bd51                	j	ffffffffc0204274 <do_fork+0x1b2>
        return -E_NO_FREE_PROC;
ffffffffc02043e2:	556d                	li	a0,-5
ffffffffc02043e4:	bdc5                	j	ffffffffc02042d4 <do_fork+0x212>
    return last_pid;
ffffffffc02043e6:	00082503          	lw	a0,0(a6)
ffffffffc02043ea:	b569                	j	ffffffffc0204274 <do_fork+0x1b2>
        return -E_NO_MEM;
ffffffffc02043ec:	5571                	li	a0,-4
ffffffffc02043ee:	b5dd                	j	ffffffffc02042d4 <do_fork+0x212>
        panic("pa2page called with invalid pa");
ffffffffc02043f0:	00002617          	auipc	a2,0x2
ffffffffc02043f4:	28860613          	addi	a2,a2,648 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc02043f8:	06900593          	li	a1,105
ffffffffc02043fc:	00002517          	auipc	a0,0x2
ffffffffc0204400:	1d450513          	addi	a0,a0,468 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0204404:	84afc0ef          	jal	ra,ffffffffc020044e <__panic>
    return pa2page(PADDR(kva));
ffffffffc0204408:	00002617          	auipc	a2,0x2
ffffffffc020440c:	24860613          	addi	a2,a2,584 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0204410:	07700593          	li	a1,119
ffffffffc0204414:	00002517          	auipc	a0,0x2
ffffffffc0204418:	1bc50513          	addi	a0,a0,444 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc020441c:	832fc0ef          	jal	ra,ffffffffc020044e <__panic>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204420:	86be                	mv	a3,a5
ffffffffc0204422:	00002617          	auipc	a2,0x2
ffffffffc0204426:	22e60613          	addi	a2,a2,558 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc020442a:	16700593          	li	a1,359
ffffffffc020442e:	00003517          	auipc	a0,0x3
ffffffffc0204432:	c5a50513          	addi	a0,a0,-934 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204436:	818fc0ef          	jal	ra,ffffffffc020044e <__panic>
    {
        panic("Unlock failed.\n");
ffffffffc020443a:	00003617          	auipc	a2,0x3
ffffffffc020443e:	c2660613          	addi	a2,a2,-986 # ffffffffc0207060 <default_pmm_manager+0xaf0>
ffffffffc0204442:	03f00593          	li	a1,63
ffffffffc0204446:	00003517          	auipc	a0,0x3
ffffffffc020444a:	c2a50513          	addi	a0,a0,-982 # ffffffffc0207070 <default_pmm_manager+0xb00>
ffffffffc020444e:	800fc0ef          	jal	ra,ffffffffc020044e <__panic>
    return KADDR(page2pa(page));
ffffffffc0204452:	00002617          	auipc	a2,0x2
ffffffffc0204456:	15660613          	addi	a2,a2,342 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc020445a:	07100593          	li	a1,113
ffffffffc020445e:	00002517          	auipc	a0,0x2
ffffffffc0204462:	17250513          	addi	a0,a0,370 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0204466:	fe9fb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc020446a <kernel_thread>:
{
ffffffffc020446a:	7129                	addi	sp,sp,-320
ffffffffc020446c:	fa22                	sd	s0,304(sp)
ffffffffc020446e:	f626                	sd	s1,296(sp)
ffffffffc0204470:	f24a                	sd	s2,288(sp)
ffffffffc0204472:	84ae                	mv	s1,a1
ffffffffc0204474:	892a                	mv	s2,a0
ffffffffc0204476:	8432                	mv	s0,a2
    memset(&tf, 0, sizeof(tf));
ffffffffc0204478:	4581                	li	a1,0
ffffffffc020447a:	12000613          	li	a2,288
ffffffffc020447e:	850a                	mv	a0,sp
{
ffffffffc0204480:	fe06                	sd	ra,312(sp)
    memset(&tf, 0, sizeof(tf));
ffffffffc0204482:	1b0010ef          	jal	ra,ffffffffc0205632 <memset>
    tf.gpr.s0 = (uintptr_t)fn;
ffffffffc0204486:	e0ca                	sd	s2,64(sp)
    tf.gpr.s1 = (uintptr_t)arg;
ffffffffc0204488:	e4a6                	sd	s1,72(sp)
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
ffffffffc020448a:	100027f3          	csrr	a5,sstatus
ffffffffc020448e:	edd7f793          	andi	a5,a5,-291
ffffffffc0204492:	1207e793          	ori	a5,a5,288
ffffffffc0204496:	e23e                	sd	a5,256(sp)
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc0204498:	860a                	mv	a2,sp
ffffffffc020449a:	10046513          	ori	a0,s0,256
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc020449e:	00000797          	auipc	a5,0x0
ffffffffc02044a2:	a9478793          	addi	a5,a5,-1388 # ffffffffc0203f32 <kernel_thread_entry>
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc02044a6:	4581                	li	a1,0
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc02044a8:	e63e                	sd	a5,264(sp)
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc02044aa:	c19ff0ef          	jal	ra,ffffffffc02040c2 <do_fork>
}
ffffffffc02044ae:	70f2                	ld	ra,312(sp)
ffffffffc02044b0:	7452                	ld	s0,304(sp)
ffffffffc02044b2:	74b2                	ld	s1,296(sp)
ffffffffc02044b4:	7912                	ld	s2,288(sp)
ffffffffc02044b6:	6131                	addi	sp,sp,320
ffffffffc02044b8:	8082                	ret

ffffffffc02044ba <do_execve>:
static int load_icode(unsigned char *binary, size_t size);

// do_execve - replace the image of current process with the program in binary
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    struct mm_struct *mm = current->mm;
ffffffffc02044ba:	000a6797          	auipc	a5,0xa6
ffffffffc02044be:	29e78793          	addi	a5,a5,670 # ffffffffc02aa758 <current>
ffffffffc02044c2:	639c                	ld	a5,0(a5)
{
ffffffffc02044c4:	7135                	addi	sp,sp,-160
ffffffffc02044c6:	e922                	sd	s0,144(sp)
    struct mm_struct *mm = current->mm;
ffffffffc02044c8:	7780                	ld	s0,40(a5)
{
ffffffffc02044ca:	fcce                	sd	s3,120(sp)
ffffffffc02044cc:	ed06                	sd	ra,152(sp)
ffffffffc02044ce:	e526                	sd	s1,136(sp)
ffffffffc02044d0:	e14a                	sd	s2,128(sp)
ffffffffc02044d2:	f8d2                	sd	s4,112(sp)
ffffffffc02044d4:	f4d6                	sd	s5,104(sp)
ffffffffc02044d6:	f0da                	sd	s6,96(sp)
ffffffffc02044d8:	ecde                	sd	s7,88(sp)
ffffffffc02044da:	e8e2                	sd	s8,80(sp)
ffffffffc02044dc:	e4e6                	sd	s9,72(sp)
ffffffffc02044de:	e0ea                	sd	s10,64(sp)
ffffffffc02044e0:	fc6e                	sd	s11,56(sp)
ffffffffc02044e2:	f42a                	sd	a0,40(sp)
ffffffffc02044e4:	89b2                	mv	s3,a2

    if (mm != NULL)
ffffffffc02044e6:	c405                	beqz	s0,ffffffffc020450e <do_execve+0x54>
    {
        // 先切回内核页表，再回收旧的用户地址空间
        lsatp(boot_pgdir_pa);
ffffffffc02044e8:	000a6617          	auipc	a2,0xa6
ffffffffc02044ec:	23863603          	ld	a2,568(a2) # ffffffffc02aa720 <boot_pgdir_pa>
#define barrier() __asm__ __volatile__("fence" ::: "memory")

static inline void
lsatp(unsigned long pgdir)
{
  write_csr(satp, 0x8000000000000000 | (pgdir >> RISCV_PGSHIFT));
ffffffffc02044f0:	56fd                	li	a3,-1
ffffffffc02044f2:	00c65713          	srli	a4,a2,0xc
ffffffffc02044f6:	16fe                	slli	a3,a3,0x3f
ffffffffc02044f8:	8f55                	or	a4,a4,a3
ffffffffc02044fa:	18071073          	csrw	satp,a4
    return mm->mm_count;
ffffffffc02044fe:	5818                	lw	a4,48(s0)
        current->mm = NULL;
ffffffffc0204500:	0207b423          	sd	zero,40(a5)
        current->pgdir = boot_pgdir_pa;
ffffffffc0204504:	f7d0                	sd	a2,168(a5)
        if (mm_count(mm) == 0)
ffffffffc0204506:	18070663          	beqz	a4,ffffffffc0204692 <do_execve+0x1d8>
    mm->mm_count -= 1;
ffffffffc020450a:	377d                	addiw	a4,a4,-1
ffffffffc020450c:	d818                	sw	a4,48(s0)

    int ret = -E_NO_MEM;
    struct mm_struct *mm;

    // (1) create a new mm for current process
    if ((mm = mm_create()) == NULL)
ffffffffc020450e:	b1aff0ef          	jal	ra,ffffffffc0203828 <mm_create>
ffffffffc0204512:	84aa                	mv	s1,a0
ffffffffc0204514:	22050d63          	beqz	a0,ffffffffc020474e <do_execve+0x294>
    {
        goto bad_mm;
    }
    // (2) allocate a new pgdir
    if (setup_pgdir(mm) != 0)
ffffffffc0204518:	b29ff0ef          	jal	ra,ffffffffc0204040 <setup_pgdir>
ffffffffc020451c:	892a                	mv	s2,a0
ffffffffc020451e:	1a051763          	bnez	a0,ffffffffc02046cc <do_execve+0x212>
    {
        goto bad_pgdir_cleanup_mm;
    }

    struct elfhdr *elf = (struct elfhdr *)binary;
    if (elf->e_magic != ELF_MAGIC)
ffffffffc0204522:	0009a703          	lw	a4,0(s3) # 2000 <_binary_obj___user_faultread_out_size-0x7bb0>
ffffffffc0204526:	464c47b7          	lui	a5,0x464c4
ffffffffc020452a:	57f78793          	addi	a5,a5,1407 # 464c457f <_binary_obj___user_exit_out_size+0x464b945f>
ffffffffc020452e:	12f71b63          	bne	a4,a5,ffffffffc0204664 <do_execve+0x1aa>
    {
        ret = -E_INVAL_ELF;
        goto bad_elf_cleanup_pgdir;
    }
    if (elf->e_phnum < 1 || elf->e_phnum > 65536U / sizeof(struct proghdr))
ffffffffc0204532:	0389d783          	lhu	a5,56(s3)
ffffffffc0204536:	49100713          	li	a4,1169
ffffffffc020453a:	37fd                	addiw	a5,a5,-1
ffffffffc020453c:	17c2                	slli	a5,a5,0x30
ffffffffc020453e:	93c1                	srli	a5,a5,0x30
ffffffffc0204540:	12f76263          	bltu	a4,a5,ffffffffc0204664 <do_execve+0x1aa>
    {
        ret = -E_INVAL_ELF;
        goto bad_elf_cleanup_pgdir;
    }
    struct proghdr *ph = (struct proghdr *)(binary + elf->e_phoff);
ffffffffc0204544:	0209b403          	ld	s0,32(s3)
ffffffffc0204548:	57fd                	li	a5,-1
ffffffffc020454a:	83b1                	srli	a5,a5,0xc
    return page - pages + nbase;
ffffffffc020454c:	000a6d97          	auipc	s11,0xa6
ffffffffc0204550:	1ecd8d93          	addi	s11,s11,492 # ffffffffc02aa738 <pages>
ffffffffc0204554:	944e                	add	s0,s0,s3
ffffffffc0204556:	00003d17          	auipc	s10,0x3
ffffffffc020455a:	162d0d13          	addi	s10,s10,354 # ffffffffc02076b8 <nbase>
    return KADDR(page2pa(page));
ffffffffc020455e:	e83e                	sd	a5,16(sp)
ffffffffc0204560:	000a6c97          	auipc	s9,0xa6
ffffffffc0204564:	1d0c8c93          	addi	s9,s9,464 # ffffffffc02aa730 <npage>
ffffffffc0204568:	a801                	j	ffffffffc0204578 <do_execve+0xbe>

    // (3) copy TEXT/DATA section, and build BSS section
    int i;
    for (i = 0; i < elf->e_phnum; i++, ph++)
ffffffffc020456a:	0389d783          	lhu	a5,56(s3)
ffffffffc020456e:	2905                	addiw	s2,s2,1
ffffffffc0204570:	03840413          	addi	s0,s0,56
ffffffffc0204574:	16f95e63          	bge	s2,a5,ffffffffc02046f0 <do_execve+0x236>
    {
        if (ph->p_type != ELF_PT_LOAD)
ffffffffc0204578:	4014                	lw	a3,0(s0)
ffffffffc020457a:	4785                	li	a5,1
ffffffffc020457c:	fef697e3          	bne	a3,a5,ffffffffc020456a <do_execve+0xb0>
        {
            continue;
        }
        if (ph->p_filesz > ph->p_memsz)
ffffffffc0204580:	7410                	ld	a2,40(s0)
ffffffffc0204582:	701c                	ld	a5,32(s0)
ffffffffc0204584:	1cf66363          	bltu	a2,a5,ffffffffc020474a <do_execve+0x290>
            ret = -E_INVAL_ELF;
            goto bad_cleanup_mmap;
        }

        uint32_t vm_flags = VM_READ;
        if (ph->p_flags & ELF_PF_X)
ffffffffc0204588:	405c                	lw	a5,4(s0)
ffffffffc020458a:	0017f713          	andi	a4,a5,1
        {
            vm_flags |= VM_EXEC;
        }
        if (ph->p_flags & ELF_PF_W)
ffffffffc020458e:	8b89                	andi	a5,a5,2
        if (ph->p_flags & ELF_PF_X)
ffffffffc0204590:	14071363          	bnez	a4,ffffffffc02046d6 <do_execve+0x21c>
        if (ph->p_flags & ELF_PF_W)
ffffffffc0204594:	1a079363          	bnez	a5,ffffffffc020473a <do_execve+0x280>
ffffffffc0204598:	47cd                	li	a5,19
ffffffffc020459a:	e03e                	sd	a5,0(sp)
        if (vm_flags & VM_EXEC)
        {
            perm |= PTE_X;
        }

        if ((ret = mm_map(mm, ph->p_va, ph->p_memsz, vm_flags, NULL)) != 0)
ffffffffc020459c:	680c                	ld	a1,16(s0)
ffffffffc020459e:	4701                	li	a4,0
ffffffffc02045a0:	8526                	mv	a0,s1
ffffffffc02045a2:	c18ff0ef          	jal	ra,ffffffffc02039ba <mm_map>
ffffffffc02045a6:	8a2a                	mv	s4,a0
ffffffffc02045a8:	16051f63          	bnez	a0,ffffffffc0204726 <do_execve+0x26c>
        {
            goto bad_cleanup_mmap;
        }

        uintptr_t start = ph->p_va;
ffffffffc02045ac:	01043b83          	ld	s7,16(s0)
        uintptr_t end = ph->p_va + ph->p_memsz;
        uintptr_t filesz_end = ph->p_va + ph->p_filesz;
ffffffffc02045b0:	02043a83          	ld	s5,32(s0)
        uintptr_t end = ph->p_va + ph->p_memsz;
ffffffffc02045b4:	02843a03          	ld	s4,40(s0)
        uintptr_t la = ROUNDDOWN(start, PGSIZE);
ffffffffc02045b8:	777d                	lui	a4,0xfffff
        uintptr_t filesz_end = ph->p_va + ph->p_filesz;
ffffffffc02045ba:	015b87b3          	add	a5,s7,s5
        uintptr_t end = ph->p_va + ph->p_memsz;
ffffffffc02045be:	9a5e                	add	s4,s4,s7
        uintptr_t filesz_end = ph->p_va + ph->p_filesz;
ffffffffc02045c0:	e43e                	sd	a5,8(sp)
        uintptr_t la = ROUNDDOWN(start, PGSIZE);
ffffffffc02045c2:	00ebfab3          	and	s5,s7,a4
        while (start < end)
ffffffffc02045c6:	fb4bf2e3          	bgeu	s7,s4,ffffffffc020456a <do_execve+0xb0>
ffffffffc02045ca:	000a6c17          	auipc	s8,0xa6
ffffffffc02045ce:	186c0c13          	addi	s8,s8,390 # ffffffffc02aa750 <va_pa_offset>
ffffffffc02045d2:	a815                	j	ffffffffc0204606 <do_execve+0x14c>
            }
            char *dst = (char *)page2kva(page) + off;
            if (start < filesz_end)
            {
                size_t copy = bytes;
                if (copy > filesz_end - start)
ffffffffc02045d4:	417788b3          	sub	a7,a5,s7
ffffffffc02045d8:	011b7363          	bgeu	s6,a7,ffffffffc02045de <do_execve+0x124>
ffffffffc02045dc:	88da                	mv	a7,s6
                {
                    copy = filesz_end - start;
                }
                memcpy(dst, binary + ph->p_offset + (start - ph->p_va), copy);
ffffffffc02045de:	640c                	ld	a1,8(s0)
ffffffffc02045e0:	01043303          	ld	t1,16(s0)
ffffffffc02045e4:	8646                	mv	a2,a7
ffffffffc02045e6:	8536                	mv	a0,a3
ffffffffc02045e8:	406585b3          	sub	a1,a1,t1
ffffffffc02045ec:	95de                	add	a1,a1,s7
ffffffffc02045ee:	95ce                	add	a1,a1,s3
ffffffffc02045f0:	f046                	sd	a7,32(sp)
ffffffffc02045f2:	ec36                	sd	a3,24(sp)
ffffffffc02045f4:	050010ef          	jal	ra,ffffffffc0205644 <memcpy>
                if (copy < bytes)
ffffffffc02045f8:	7882                	ld	a7,32(sp)
ffffffffc02045fa:	66e2                	ld	a3,24(sp)
ffffffffc02045fc:	0f68e263          	bltu	a7,s6,ffffffffc02046e0 <do_execve+0x226>
            }
            else
            {
                memset(dst, 0, bytes);
            }
            start += bytes;
ffffffffc0204600:	9bda                	add	s7,s7,s6
        while (start < end)
ffffffffc0204602:	f74bf4e3          	bgeu	s7,s4,ffffffffc020456a <do_execve+0xb0>
            struct Page *page = pgdir_alloc_page(mm->pgdir, la, perm);
ffffffffc0204606:	6c88                	ld	a0,24(s1)
ffffffffc0204608:	6602                	ld	a2,0(sp)
ffffffffc020460a:	85d6                	mv	a1,s5
ffffffffc020460c:	fbffe0ef          	jal	ra,ffffffffc02035ca <pgdir_alloc_page>
            if (page == NULL)
ffffffffc0204610:	10050a63          	beqz	a0,ffffffffc0204724 <do_execve+0x26a>
            size_t off = start - la;
ffffffffc0204614:	6785                	lui	a5,0x1
ffffffffc0204616:	415b88b3          	sub	a7,s7,s5
            size_t bytes = PGSIZE - off;
ffffffffc020461a:	9abe                	add	s5,s5,a5
ffffffffc020461c:	417a8633          	sub	a2,s5,s7
            if (bytes > end - start)
ffffffffc0204620:	417a0b33          	sub	s6,s4,s7
ffffffffc0204624:	01667363          	bgeu	a2,s6,ffffffffc020462a <do_execve+0x170>
ffffffffc0204628:	8b32                	mv	s6,a2
    return page - pages + nbase;
ffffffffc020462a:	000db683          	ld	a3,0(s11)
ffffffffc020462e:	000d3583          	ld	a1,0(s10)
    return KADDR(page2pa(page));
ffffffffc0204632:	67c2                	ld	a5,16(sp)
    return page - pages + nbase;
ffffffffc0204634:	40d506b3          	sub	a3,a0,a3
ffffffffc0204638:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc020463a:	000cb603          	ld	a2,0(s9)
    return page - pages + nbase;
ffffffffc020463e:	96ae                	add	a3,a3,a1
    return KADDR(page2pa(page));
ffffffffc0204640:	00f6f5b3          	and	a1,a3,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc0204644:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204646:	16c5fb63          	bgeu	a1,a2,ffffffffc02047bc <do_execve+0x302>
ffffffffc020464a:	000c3603          	ld	a2,0(s8)
            if (start < filesz_end)
ffffffffc020464e:	67a2                	ld	a5,8(sp)
ffffffffc0204650:	96b2                	add	a3,a3,a2
            char *dst = (char *)page2kva(page) + off;
ffffffffc0204652:	96c6                	add	a3,a3,a7
            if (start < filesz_end)
ffffffffc0204654:	f8fbe0e3          	bltu	s7,a5,ffffffffc02045d4 <do_execve+0x11a>
                memset(dst, 0, bytes);
ffffffffc0204658:	865a                	mv	a2,s6
ffffffffc020465a:	4581                	li	a1,0
ffffffffc020465c:	8536                	mv	a0,a3
ffffffffc020465e:	7d5000ef          	jal	ra,ffffffffc0205632 <memset>
ffffffffc0204662:	bf79                	j	ffffffffc0204600 <do_execve+0x146>
    return 0;

bad_cleanup_mmap:
    exit_mmap(mm);
bad_elf_cleanup_pgdir:
    put_pgdir(mm);
ffffffffc0204664:	8526                	mv	a0,s1
ffffffffc0204666:	965ff0ef          	jal	ra,ffffffffc0203fca <put_pgdir>
bad_pgdir_cleanup_mm:
    mm_destroy(mm);
ffffffffc020466a:	8526                	mv	a0,s1
ffffffffc020466c:	afcff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
        ret = -E_INVAL_ELF;
ffffffffc0204670:	5a61                	li	s4,-8
}
ffffffffc0204672:	60ea                	ld	ra,152(sp)
ffffffffc0204674:	644a                	ld	s0,144(sp)
ffffffffc0204676:	64aa                	ld	s1,136(sp)
ffffffffc0204678:	690a                	ld	s2,128(sp)
ffffffffc020467a:	79e6                	ld	s3,120(sp)
ffffffffc020467c:	7aa6                	ld	s5,104(sp)
ffffffffc020467e:	7b06                	ld	s6,96(sp)
ffffffffc0204680:	6be6                	ld	s7,88(sp)
ffffffffc0204682:	6c46                	ld	s8,80(sp)
ffffffffc0204684:	6ca6                	ld	s9,72(sp)
ffffffffc0204686:	6d06                	ld	s10,64(sp)
ffffffffc0204688:	7de2                	ld	s11,56(sp)
ffffffffc020468a:	8552                	mv	a0,s4
ffffffffc020468c:	7a46                	ld	s4,112(sp)
ffffffffc020468e:	610d                	addi	sp,sp,160
ffffffffc0204690:	8082                	ret
            exit_mmap(mm);
ffffffffc0204692:	8522                	mv	a0,s0
ffffffffc0204694:	c70ff0ef          	jal	ra,ffffffffc0203b04 <exit_mmap>
            put_pgdir(mm);
ffffffffc0204698:	8522                	mv	a0,s0
ffffffffc020469a:	931ff0ef          	jal	ra,ffffffffc0203fca <put_pgdir>
            mm_destroy(mm);
ffffffffc020469e:	8522                	mv	a0,s0
ffffffffc02046a0:	ac8ff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
    if (current->mm != NULL)
ffffffffc02046a4:	000a6797          	auipc	a5,0xa6
ffffffffc02046a8:	0b478793          	addi	a5,a5,180 # ffffffffc02aa758 <current>
ffffffffc02046ac:	639c                	ld	a5,0(a5)
ffffffffc02046ae:	779c                	ld	a5,40(a5)
ffffffffc02046b0:	e4078fe3          	beqz	a5,ffffffffc020450e <do_execve+0x54>
        panic("load_icode: current->mm must be empty.\n");
ffffffffc02046b4:	00003617          	auipc	a2,0x3
ffffffffc02046b8:	9ec60613          	addi	a2,a2,-1556 # ffffffffc02070a0 <default_pmm_manager+0xb30>
ffffffffc02046bc:	1ce00593          	li	a1,462
ffffffffc02046c0:	00003517          	auipc	a0,0x3
ffffffffc02046c4:	9c850513          	addi	a0,a0,-1592 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc02046c8:	d87fb0ef          	jal	ra,ffffffffc020044e <__panic>
    mm_destroy(mm);
ffffffffc02046cc:	8526                	mv	a0,s1
ffffffffc02046ce:	a9aff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
    int ret = -E_NO_MEM;
ffffffffc02046d2:	5a71                	li	s4,-4
ffffffffc02046d4:	bf79                	j	ffffffffc0204672 <do_execve+0x1b8>
        if (ph->p_flags & ELF_PF_W)
ffffffffc02046d6:	c7b5                	beqz	a5,ffffffffc0204742 <do_execve+0x288>
ffffffffc02046d8:	47fd                	li	a5,31
ffffffffc02046da:	e03e                	sd	a5,0(sp)
ffffffffc02046dc:	469d                	li	a3,7
            perm |= PTE_X;
ffffffffc02046de:	bd7d                	j	ffffffffc020459c <do_execve+0xe2>
                    memset(dst + copy, 0, bytes - copy);
ffffffffc02046e0:	411b0633          	sub	a2,s6,a7
ffffffffc02046e4:	4581                	li	a1,0
ffffffffc02046e6:	01168533          	add	a0,a3,a7
ffffffffc02046ea:	749000ef          	jal	ra,ffffffffc0205632 <memset>
ffffffffc02046ee:	bf09                	j	ffffffffc0204600 <do_execve+0x146>
    if ((ret = mm_map(mm, USTACKTOP - USTACKSIZE, USTACKSIZE,
ffffffffc02046f0:	4701                	li	a4,0
ffffffffc02046f2:	46ad                	li	a3,11
ffffffffc02046f4:	00100637          	lui	a2,0x100
ffffffffc02046f8:	7ff005b7          	lui	a1,0x7ff00
ffffffffc02046fc:	8526                	mv	a0,s1
ffffffffc02046fe:	abcff0ef          	jal	ra,ffffffffc02039ba <mm_map>
ffffffffc0204702:	8a2a                	mv	s4,a0
ffffffffc0204704:	e10d                	bnez	a0,ffffffffc0204726 <do_execve+0x26c>
ffffffffc0204706:	7ffff437          	lui	s0,0x7ffff
    for (i = 0; i < USTACKPAGE; i++)
ffffffffc020470a:	7afd                	lui	s5,0xfffff
ffffffffc020470c:	7feff937          	lui	s2,0x7feff
ffffffffc0204710:	a021                	j	ffffffffc0204718 <do_execve+0x25e>
ffffffffc0204712:	9456                	add	s0,s0,s5
ffffffffc0204714:	03240f63          	beq	s0,s2,ffffffffc0204752 <do_execve+0x298>
        if (pgdir_alloc_page(mm->pgdir, USTACKTOP - (i + 1) * PGSIZE,
ffffffffc0204718:	6c88                	ld	a0,24(s1)
ffffffffc020471a:	4659                	li	a2,22
ffffffffc020471c:	85a2                	mv	a1,s0
ffffffffc020471e:	eadfe0ef          	jal	ra,ffffffffc02035ca <pgdir_alloc_page>
ffffffffc0204722:	f965                	bnez	a0,ffffffffc0204712 <do_execve+0x258>
                ret = -E_NO_MEM;
ffffffffc0204724:	5a71                	li	s4,-4
    exit_mmap(mm);
ffffffffc0204726:	8526                	mv	a0,s1
ffffffffc0204728:	bdcff0ef          	jal	ra,ffffffffc0203b04 <exit_mmap>
    put_pgdir(mm);
ffffffffc020472c:	8526                	mv	a0,s1
ffffffffc020472e:	89dff0ef          	jal	ra,ffffffffc0203fca <put_pgdir>
    mm_destroy(mm);
ffffffffc0204732:	8526                	mv	a0,s1
ffffffffc0204734:	a34ff0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
    return ret;
ffffffffc0204738:	bf2d                	j	ffffffffc0204672 <do_execve+0x1b8>
            perm |= PTE_W;
ffffffffc020473a:	47dd                	li	a5,23
        if (ph->p_flags & ELF_PF_W)
ffffffffc020473c:	468d                	li	a3,3
            perm |= PTE_W;
ffffffffc020473e:	e03e                	sd	a5,0(sp)
ffffffffc0204740:	bdb1                	j	ffffffffc020459c <do_execve+0xe2>
        if (ph->p_flags & ELF_PF_W)
ffffffffc0204742:	47ed                	li	a5,27
ffffffffc0204744:	e03e                	sd	a5,0(sp)
            vm_flags |= VM_EXEC;
ffffffffc0204746:	4695                	li	a3,5
ffffffffc0204748:	bd91                	j	ffffffffc020459c <do_execve+0xe2>
            ret = -E_INVAL_ELF;
ffffffffc020474a:	5a61                	li	s4,-8
ffffffffc020474c:	bfe9                	j	ffffffffc0204726 <do_execve+0x26c>
    int ret = -E_NO_MEM;
ffffffffc020474e:	5a71                	li	s4,-4
ffffffffc0204750:	b70d                	j	ffffffffc0204672 <do_execve+0x1b8>
    current->mm = mm;
ffffffffc0204752:	000a6797          	auipc	a5,0xa6
ffffffffc0204756:	00678793          	addi	a5,a5,6 # ffffffffc02aa758 <current>
ffffffffc020475a:	6398                	ld	a4,0(a5)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc020475c:	6c94                	ld	a3,24(s1)
ffffffffc020475e:	c02007b7          	lui	a5,0xc0200
    current->mm = mm;
ffffffffc0204762:	f704                	sd	s1,40(a4)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204764:	08f6ef63          	bltu	a3,a5,ffffffffc0204802 <do_execve+0x348>
ffffffffc0204768:	000a6797          	auipc	a5,0xa6
ffffffffc020476c:	fe87b783          	ld	a5,-24(a5) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0204770:	8e9d                	sub	a3,a3,a5
ffffffffc0204772:	f754                	sd	a3,168(a4)
ffffffffc0204774:	577d                	li	a4,-1
ffffffffc0204776:	00c6d793          	srli	a5,a3,0xc
ffffffffc020477a:	177e                	slli	a4,a4,0x3f
ffffffffc020477c:	8fd9                	or	a5,a5,a4
ffffffffc020477e:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc0204782:	12000073          	sfence.vma
    struct trapframe *tf = current->tf;
ffffffffc0204786:	000a6917          	auipc	s2,0xa6
ffffffffc020478a:	fd290913          	addi	s2,s2,-46 # ffffffffc02aa758 <current>
ffffffffc020478e:	00093403          	ld	s0,0(s2)
ffffffffc0204792:	7044                	ld	s1,160(s0)
    if (tf != NULL && !trap_in_kernel(tf))
ffffffffc0204794:	c499                	beqz	s1,ffffffffc02047a2 <do_execve+0x2e8>
ffffffffc0204796:	8526                	mv	a0,s1
ffffffffc0204798:	9fefc0ef          	jal	ra,ffffffffc0200996 <trap_in_kernel>
ffffffffc020479c:	cd05                	beqz	a0,ffffffffc02047d4 <do_execve+0x31a>
    set_proc_name(current, name);
ffffffffc020479e:	00093403          	ld	s0,0(s2)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc02047a2:	0b440413          	addi	s0,s0,180 # 7ffff0b4 <_binary_obj___user_exit_out_size+0x7fff3f94>
ffffffffc02047a6:	4641                	li	a2,16
ffffffffc02047a8:	4581                	li	a1,0
ffffffffc02047aa:	8522                	mv	a0,s0
ffffffffc02047ac:	687000ef          	jal	ra,ffffffffc0205632 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc02047b0:	75a2                	ld	a1,40(sp)
ffffffffc02047b2:	463d                	li	a2,15
ffffffffc02047b4:	8522                	mv	a0,s0
ffffffffc02047b6:	68f000ef          	jal	ra,ffffffffc0205644 <memcpy>
ffffffffc02047ba:	bd65                	j	ffffffffc0204672 <do_execve+0x1b8>
    return KADDR(page2pa(page));
ffffffffc02047bc:	00002617          	auipc	a2,0x2
ffffffffc02047c0:	dec60613          	addi	a2,a2,-532 # ffffffffc02065a8 <default_pmm_manager+0x38>
ffffffffc02047c4:	07100593          	li	a1,113
ffffffffc02047c8:	00002517          	auipc	a0,0x2
ffffffffc02047cc:	e0850513          	addi	a0,a0,-504 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc02047d0:	c7ffb0ef          	jal	ra,ffffffffc020044e <__panic>
        tf->epc = elf->e_entry;
ffffffffc02047d4:	0189b703          	ld	a4,24(s3)
        tf->gpr.sp = USTACKTOP;
ffffffffc02047d8:	4785                	li	a5,1
ffffffffc02047da:	07fe                	slli	a5,a5,0x1f
ffffffffc02047dc:	e89c                	sd	a5,16(s1)
        tf->gpr.a0 = 0;
ffffffffc02047de:	0404b823          	sd	zero,80(s1)
        tf->epc = elf->e_entry;
ffffffffc02047e2:	10e4b423          	sd	a4,264(s1)
        tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~SSTATUS_SPP;
ffffffffc02047e6:	100027f3          	csrr	a5,sstatus
ffffffffc02047ea:	edf7f793          	andi	a5,a5,-289
    set_proc_name(current, name);
ffffffffc02047ee:	000a6717          	auipc	a4,0xa6
ffffffffc02047f2:	f6a70713          	addi	a4,a4,-150 # ffffffffc02aa758 <current>
        tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~SSTATUS_SPP;
ffffffffc02047f6:	0207e793          	ori	a5,a5,32
    set_proc_name(current, name);
ffffffffc02047fa:	6300                	ld	s0,0(a4)
        tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~SSTATUS_SPP;
ffffffffc02047fc:	10f4b023          	sd	a5,256(s1)
ffffffffc0204800:	b74d                	j	ffffffffc02047a2 <do_execve+0x2e8>
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204802:	00002617          	auipc	a2,0x2
ffffffffc0204806:	e4e60613          	addi	a2,a2,-434 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc020480a:	25200593          	li	a1,594
ffffffffc020480e:	00003517          	auipc	a0,0x3
ffffffffc0204812:	87a50513          	addi	a0,a0,-1926 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204816:	c39fb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc020481a <kernel_execve.constprop.0.isra.0>:
}

// kernel_execve - build a trapframe and jump to the common exception return
//                 path, so that the CPU finally enters U mode
static int
kernel_execve(const char *name, unsigned char *binary, size_t size)
ffffffffc020481a:	7169                	addi	sp,sp,-304
ffffffffc020481c:	f222                	sd	s0,288(sp)
ffffffffc020481e:	842a                	mv	s0,a0
{
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204820:	00003517          	auipc	a0,0x3
ffffffffc0204824:	8a850513          	addi	a0,a0,-1880 # ffffffffc02070c8 <default_pmm_manager+0xb58>
kernel_execve(const char *name, unsigned char *binary, size_t size)
ffffffffc0204828:	f606                	sd	ra,296(sp)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc020482a:	567000ef          	jal	ra,ffffffffc0205590 <strlen>
ffffffffc020482e:	85aa                	mv	a1,a0
ffffffffc0204830:	86a2                	mv	a3,s0
ffffffffc0204832:	00026617          	auipc	a2,0x26
ffffffffc0204836:	cf660613          	addi	a2,a2,-778 # ffffffffc022a528 <_binary_obj___user_exit_out_start>
ffffffffc020483a:	00003517          	auipc	a0,0x3
ffffffffc020483e:	88e50513          	addi	a0,a0,-1906 # ffffffffc02070c8 <default_pmm_manager+0xb58>
ffffffffc0204842:	c79ff0ef          	jal	ra,ffffffffc02044ba <do_execve>
    if (ret != 0)
ffffffffc0204846:	e141                	bnez	a0,ffffffffc02048c6 <kernel_execve.constprop.0.isra.0+0xac>
        return ret;
    }

    struct elfhdr *elf = (struct elfhdr *)binary;
    struct trapframe tf;
    memset(&tf, 0, sizeof(tf));
ffffffffc0204848:	840a                	mv	s0,sp
ffffffffc020484a:	12000613          	li	a2,288
ffffffffc020484e:	4581                	li	a1,0
ffffffffc0204850:	8522                	mv	a0,s0
ffffffffc0204852:	5e1000ef          	jal	ra,ffffffffc0205632 <memset>
    tf.gpr.sp = USTACKTOP;
    tf.gpr.a0 = 0;
    tf.epc = elf->e_entry;
ffffffffc0204856:	00026797          	auipc	a5,0x26
ffffffffc020485a:	cd278793          	addi	a5,a5,-814 # ffffffffc022a528 <_binary_obj___user_exit_out_start>
ffffffffc020485e:	0197c803          	lbu	a6,25(a5)
ffffffffc0204862:	0187c703          	lbu	a4,24(a5)
ffffffffc0204866:	01a7c503          	lbu	a0,26(a5)
ffffffffc020486a:	01b7c583          	lbu	a1,27(a5)
ffffffffc020486e:	01c7c603          	lbu	a2,28(a5)
ffffffffc0204872:	0822                	slli	a6,a6,0x8
ffffffffc0204874:	01d7c683          	lbu	a3,29(a5)
ffffffffc0204878:	00e86833          	or	a6,a6,a4
ffffffffc020487c:	0542                	slli	a0,a0,0x10
ffffffffc020487e:	01e7c703          	lbu	a4,30(a5)
ffffffffc0204882:	01056533          	or	a0,a0,a6
ffffffffc0204886:	05e2                	slli	a1,a1,0x18
ffffffffc0204888:	01f7c783          	lbu	a5,31(a5)
ffffffffc020488c:	8dc9                	or	a1,a1,a0
ffffffffc020488e:	1602                	slli	a2,a2,0x20
ffffffffc0204890:	8e4d                	or	a2,a2,a1
ffffffffc0204892:	16a2                	slli	a3,a3,0x28
ffffffffc0204894:	8ed1                	or	a3,a3,a2
ffffffffc0204896:	1742                	slli	a4,a4,0x30
ffffffffc0204898:	8f55                	or	a4,a4,a3
ffffffffc020489a:	17e2                	slli	a5,a5,0x38
ffffffffc020489c:	8fd9                	or	a5,a5,a4
    tf.gpr.sp = USTACKTOP;
ffffffffc020489e:	4705                	li	a4,1
ffffffffc02048a0:	077e                	slli	a4,a4,0x1f
ffffffffc02048a2:	e83a                	sd	a4,16(sp)
    tf.gpr.a0 = 0;
ffffffffc02048a4:	e882                	sd	zero,80(sp)
    tf.epc = elf->e_entry;
ffffffffc02048a6:	e63e                	sd	a5,264(sp)
    tf.status = (read_csr(sstatus) | SSTATUS_SPIE) & ~SSTATUS_SPP;
ffffffffc02048a8:	100027f3          	csrr	a5,sstatus
ffffffffc02048ac:	edf7f793          	andi	a5,a5,-289
ffffffffc02048b0:	0207e793          	ori	a5,a5,32
ffffffffc02048b4:	e23e                	sd	a5,256(sp)

    current->tf = &tf;
ffffffffc02048b6:	000a6797          	auipc	a5,0xa6
ffffffffc02048ba:	ea27b783          	ld	a5,-350(a5) # ffffffffc02aa758 <current>
ffffffffc02048be:	f3c0                	sd	s0,160(a5)
    asm volatile(
ffffffffc02048c0:	8122                	mv	sp,s0
ffffffffc02048c2:	e42fc06f          	j	ffffffffc0200f04 <__trapret>
        "j __trapret\n"
        :
        : "r"(&tf)
        : "memory");
    return ret; // never reached
}
ffffffffc02048c6:	70b2                	ld	ra,296(sp)
ffffffffc02048c8:	7412                	ld	s0,288(sp)
ffffffffc02048ca:	6155                	addi	sp,sp,304
ffffffffc02048cc:	8082                	ret

ffffffffc02048ce <user_main>:
// user_main - the kernel thread that turns itself into the first user process
static int
user_main(void *arg)
{
#ifdef TEST
    KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
ffffffffc02048ce:	000a6797          	auipc	a5,0xa6
ffffffffc02048d2:	e8a7b783          	ld	a5,-374(a5) # ffffffffc02aa758 <current>
ffffffffc02048d6:	43cc                	lw	a1,4(a5)
{
ffffffffc02048d8:	1141                	addi	sp,sp,-16
    KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
ffffffffc02048da:	00002617          	auipc	a2,0x2
ffffffffc02048de:	7ee60613          	addi	a2,a2,2030 # ffffffffc02070c8 <default_pmm_manager+0xb58>
ffffffffc02048e2:	00002517          	auipc	a0,0x2
ffffffffc02048e6:	7ee50513          	addi	a0,a0,2030 # ffffffffc02070d0 <default_pmm_manager+0xb60>
{
ffffffffc02048ea:	e406                	sd	ra,8(sp)
    KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
ffffffffc02048ec:	8a9fb0ef          	jal	ra,ffffffffc0200194 <cprintf>
ffffffffc02048f0:	3fe07517          	auipc	a0,0x3fe07
ffffffffc02048f4:	83050513          	addi	a0,a0,-2000 # b120 <_binary_obj___user_exit_out_size>
ffffffffc02048f8:	f23ff0ef          	jal	ra,ffffffffc020481a <kernel_execve.constprop.0.isra.0>
#else
    KERNEL_EXECVE(exit);
#endif
    panic("user_main execve failed.\n");
ffffffffc02048fc:	00002617          	auipc	a2,0x2
ffffffffc0204900:	7fc60613          	addi	a2,a2,2044 # ffffffffc02070f8 <default_pmm_manager+0xb88>
ffffffffc0204904:	35700593          	li	a1,855
ffffffffc0204908:	00002517          	auipc	a0,0x2
ffffffffc020490c:	78050513          	addi	a0,a0,1920 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204910:	b3ffb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0204914 <do_exit>:
{
ffffffffc0204914:	7179                	addi	sp,sp,-48
ffffffffc0204916:	f022                	sd	s0,32(sp)
    if (current == idleproc)
ffffffffc0204918:	000a6417          	auipc	s0,0xa6
ffffffffc020491c:	e4040413          	addi	s0,s0,-448 # ffffffffc02aa758 <current>
ffffffffc0204920:	601c                	ld	a5,0(s0)
{
ffffffffc0204922:	f406                	sd	ra,40(sp)
ffffffffc0204924:	ec26                	sd	s1,24(sp)
ffffffffc0204926:	e84a                	sd	s2,16(sp)
ffffffffc0204928:	e44e                	sd	s3,8(sp)
ffffffffc020492a:	e052                	sd	s4,0(sp)
    if (current == idleproc)
ffffffffc020492c:	000a6717          	auipc	a4,0xa6
ffffffffc0204930:	e3473703          	ld	a4,-460(a4) # ffffffffc02aa760 <idleproc>
ffffffffc0204934:	0ce78e63          	beq	a5,a4,ffffffffc0204a10 <do_exit+0xfc>
    if (current == initproc)
ffffffffc0204938:	000a6497          	auipc	s1,0xa6
ffffffffc020493c:	e3048493          	addi	s1,s1,-464 # ffffffffc02aa768 <initproc>
ffffffffc0204940:	6098                	ld	a4,0(s1)
ffffffffc0204942:	0ee78d63          	beq	a5,a4,ffffffffc0204a3c <do_exit+0x128>
    struct mm_struct *mm = current->mm;
ffffffffc0204946:	0287b983          	ld	s3,40(a5)
ffffffffc020494a:	892a                	mv	s2,a0
    if (mm != NULL)
ffffffffc020494c:	02098663          	beqz	s3,ffffffffc0204978 <do_exit+0x64>
        lsatp(boot_pgdir_pa);
ffffffffc0204950:	000a6617          	auipc	a2,0xa6
ffffffffc0204954:	dd063603          	ld	a2,-560(a2) # ffffffffc02aa720 <boot_pgdir_pa>
ffffffffc0204958:	56fd                	li	a3,-1
ffffffffc020495a:	00c65713          	srli	a4,a2,0xc
ffffffffc020495e:	16fe                	slli	a3,a3,0x3f
ffffffffc0204960:	8f55                	or	a4,a4,a3
ffffffffc0204962:	18071073          	csrw	satp,a4
    return mm->mm_count;
ffffffffc0204966:	0309a703          	lw	a4,48(s3)
        current->mm = NULL;
ffffffffc020496a:	0207b423          	sd	zero,40(a5)
        current->pgdir = boot_pgdir_pa;
ffffffffc020496e:	f7d0                	sd	a2,168(a5)
        if (mm_count(mm) == 0)
ffffffffc0204970:	cf45                	beqz	a4,ffffffffc0204a28 <do_exit+0x114>
    mm->mm_count -= 1;
ffffffffc0204972:	377d                	addiw	a4,a4,-1
ffffffffc0204974:	02e9a823          	sw	a4,48(s3)
    current->state = PROC_ZOMBIE;
ffffffffc0204978:	601c                	ld	a5,0(s0)
ffffffffc020497a:	470d                	li	a4,3
ffffffffc020497c:	c398                	sw	a4,0(a5)
    current->exit_code = error_code;
ffffffffc020497e:	0f27a423          	sw	s2,232(a5)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204982:	100027f3          	csrr	a5,sstatus
ffffffffc0204986:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204988:	4a01                	li	s4,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020498a:	e7e9                	bnez	a5,ffffffffc0204a54 <do_exit+0x140>
        proc = current->parent;
ffffffffc020498c:	601c                	ld	a5,0(s0)
ffffffffc020498e:	7388                	ld	a0,32(a5)
        if (proc != NULL && proc->wait_state == WT_CHILD)
ffffffffc0204990:	c901                	beqz	a0,ffffffffc02049a0 <do_exit+0x8c>
ffffffffc0204992:	0ec52703          	lw	a4,236(a0)
ffffffffc0204996:	800007b7          	lui	a5,0x80000
ffffffffc020499a:	0785                	addi	a5,a5,1
ffffffffc020499c:	06f70763          	beq	a4,a5,ffffffffc0204a0a <do_exit+0xf6>
        while (current->cptr != NULL)
ffffffffc02049a0:	6018                	ld	a4,0(s0)
ffffffffc02049a2:	7b7c                	ld	a5,240(a4)
ffffffffc02049a4:	c3a1                	beqz	a5,ffffffffc02049e4 <do_exit+0xd0>
            if (proc->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc02049a6:	800009b7          	lui	s3,0x80000
ffffffffc02049aa:	490d                	li	s2,3
ffffffffc02049ac:	0985                	addi	s3,s3,1
ffffffffc02049ae:	a021                	j	ffffffffc02049b6 <do_exit+0xa2>
        while (current->cptr != NULL)
ffffffffc02049b0:	6018                	ld	a4,0(s0)
ffffffffc02049b2:	7b7c                	ld	a5,240(a4)
ffffffffc02049b4:	cb85                	beqz	a5,ffffffffc02049e4 <do_exit+0xd0>
            current->cptr = proc->optr;
ffffffffc02049b6:	1007b683          	ld	a3,256(a5) # ffffffff80000100 <_binary_obj___user_exit_out_size+0xffffffff7fff4fe0>
            if ((proc->optr = initproc->cptr) != NULL)
ffffffffc02049ba:	6088                	ld	a0,0(s1)
            current->cptr = proc->optr;
ffffffffc02049bc:	fb74                	sd	a3,240(a4)
            if ((proc->optr = initproc->cptr) != NULL)
ffffffffc02049be:	7978                	ld	a4,240(a0)
            proc->yptr = NULL;
ffffffffc02049c0:	0e07bc23          	sd	zero,248(a5)
            if ((proc->optr = initproc->cptr) != NULL)
ffffffffc02049c4:	10e7b023          	sd	a4,256(a5)
ffffffffc02049c8:	c311                	beqz	a4,ffffffffc02049cc <do_exit+0xb8>
                initproc->cptr->yptr = proc;
ffffffffc02049ca:	ff7c                	sd	a5,248(a4)
            if (proc->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc02049cc:	4398                	lw	a4,0(a5)
            proc->parent = initproc;
ffffffffc02049ce:	f388                	sd	a0,32(a5)
            initproc->cptr = proc;
ffffffffc02049d0:	f97c                	sd	a5,240(a0)
            if (proc->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc02049d2:	fd271fe3          	bne	a4,s2,ffffffffc02049b0 <do_exit+0x9c>
ffffffffc02049d6:	0ec52783          	lw	a5,236(a0)
ffffffffc02049da:	fd379be3          	bne	a5,s3,ffffffffc02049b0 <do_exit+0x9c>
                wakeup_proc(initproc);
ffffffffc02049de:	5e6000ef          	jal	ra,ffffffffc0204fc4 <wakeup_proc>
ffffffffc02049e2:	b7f9                	j	ffffffffc02049b0 <do_exit+0x9c>
    if (flag)
ffffffffc02049e4:	020a1063          	bnez	s4,ffffffffc0204a04 <do_exit+0xf0>
    schedule();
ffffffffc02049e8:	65c000ef          	jal	ra,ffffffffc0205044 <schedule>
    panic("do_exit will not return!!\n");
ffffffffc02049ec:	00002617          	auipc	a2,0x2
ffffffffc02049f0:	74c60613          	addi	a2,a2,1868 # ffffffffc0207138 <default_pmm_manager+0xbc8>
ffffffffc02049f4:	2cb00593          	li	a1,715
ffffffffc02049f8:	00002517          	auipc	a0,0x2
ffffffffc02049fc:	69050513          	addi	a0,a0,1680 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204a00:	a4ffb0ef          	jal	ra,ffffffffc020044e <__panic>
        intr_enable();
ffffffffc0204a04:	f6bfb0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0204a08:	b7c5                	j	ffffffffc02049e8 <do_exit+0xd4>
            wakeup_proc(proc);
ffffffffc0204a0a:	5ba000ef          	jal	ra,ffffffffc0204fc4 <wakeup_proc>
ffffffffc0204a0e:	bf49                	j	ffffffffc02049a0 <do_exit+0x8c>
        panic("idleproc exit.\n");
ffffffffc0204a10:	00002617          	auipc	a2,0x2
ffffffffc0204a14:	70860613          	addi	a2,a2,1800 # ffffffffc0207118 <default_pmm_manager+0xba8>
ffffffffc0204a18:	29000593          	li	a1,656
ffffffffc0204a1c:	00002517          	auipc	a0,0x2
ffffffffc0204a20:	66c50513          	addi	a0,a0,1644 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204a24:	a2bfb0ef          	jal	ra,ffffffffc020044e <__panic>
            exit_mmap(mm);
ffffffffc0204a28:	854e                	mv	a0,s3
ffffffffc0204a2a:	8daff0ef          	jal	ra,ffffffffc0203b04 <exit_mmap>
            put_pgdir(mm);
ffffffffc0204a2e:	854e                	mv	a0,s3
ffffffffc0204a30:	d9aff0ef          	jal	ra,ffffffffc0203fca <put_pgdir>
            mm_destroy(mm);
ffffffffc0204a34:	854e                	mv	a0,s3
ffffffffc0204a36:	f33fe0ef          	jal	ra,ffffffffc0203968 <mm_destroy>
ffffffffc0204a3a:	bf3d                	j	ffffffffc0204978 <do_exit+0x64>
        panic("initproc exit.\n");
ffffffffc0204a3c:	00002617          	auipc	a2,0x2
ffffffffc0204a40:	6ec60613          	addi	a2,a2,1772 # ffffffffc0207128 <default_pmm_manager+0xbb8>
ffffffffc0204a44:	29400593          	li	a1,660
ffffffffc0204a48:	00002517          	auipc	a0,0x2
ffffffffc0204a4c:	64050513          	addi	a0,a0,1600 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204a50:	9fffb0ef          	jal	ra,ffffffffc020044e <__panic>
        intr_disable();
ffffffffc0204a54:	f21fb0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc0204a58:	4a05                	li	s4,1
ffffffffc0204a5a:	bf0d                	j	ffffffffc020498c <do_exit+0x78>

ffffffffc0204a5c <do_wait.part.0>:
int do_wait(int pid, int *code_store)
ffffffffc0204a5c:	715d                	addi	sp,sp,-80
ffffffffc0204a5e:	e0a2                	sd	s0,64(sp)
ffffffffc0204a60:	fc26                	sd	s1,56(sp)
        current->wait_state = WT_CHILD;
ffffffffc0204a62:	80000437          	lui	s0,0x80000
    if (0 < pid && pid < MAX_PID)
ffffffffc0204a66:	6489                	lui	s1,0x2
int do_wait(int pid, int *code_store)
ffffffffc0204a68:	f84a                	sd	s2,48(sp)
ffffffffc0204a6a:	f44e                	sd	s3,40(sp)
ffffffffc0204a6c:	f052                	sd	s4,32(sp)
ffffffffc0204a6e:	ec56                	sd	s5,24(sp)
ffffffffc0204a70:	e85a                	sd	s6,16(sp)
ffffffffc0204a72:	e486                	sd	ra,72(sp)
ffffffffc0204a74:	e45e                	sd	s7,8(sp)
ffffffffc0204a76:	8b2a                	mv	s6,a0
ffffffffc0204a78:	89ae                	mv	s3,a1
    if (0 < pid && pid < MAX_PID)
ffffffffc0204a7a:	00050a9b          	sext.w	s5,a0
ffffffffc0204a7e:	fff5091b          	addiw	s2,a0,-1
ffffffffc0204a82:	14f9                	addi	s1,s1,-2
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204a84:	000a2a17          	auipc	s4,0xa2
ffffffffc0204a88:	c5ca0a13          	addi	s4,s4,-932 # ffffffffc02a66e0 <hash_list>
        current->wait_state = WT_CHILD;
ffffffffc0204a8c:	0405                	addi	s0,s0,1
    if (pid != 0)
ffffffffc0204a8e:	080b0063          	beqz	s6,ffffffffc0204b0e <do_wait.part.0+0xb2>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204a92:	0324e463          	bltu	s1,s2,ffffffffc0204aba <do_wait.part.0+0x5e>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204a96:	45a9                	li	a1,10
ffffffffc0204a98:	8556                	mv	a0,s5
ffffffffc0204a9a:	6f2000ef          	jal	ra,ffffffffc020518c <hash32>
ffffffffc0204a9e:	02051793          	slli	a5,a0,0x20
ffffffffc0204aa2:	01c7d693          	srli	a3,a5,0x1c
ffffffffc0204aa6:	96d2                	add	a3,a3,s4
ffffffffc0204aa8:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0204aaa:	a029                	j	ffffffffc0204ab4 <do_wait.part.0+0x58>
            if (proc->pid == pid)
ffffffffc0204aac:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204ab0:	03670163          	beq	a4,s6,ffffffffc0204ad2 <do_wait.part.0+0x76>
    return listelm->next;
ffffffffc0204ab4:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204ab6:	fef69be3          	bne	a3,a5,ffffffffc0204aac <do_wait.part.0+0x50>
    return -E_BAD_PROC;
ffffffffc0204aba:	5579                	li	a0,-2
}
ffffffffc0204abc:	60a6                	ld	ra,72(sp)
ffffffffc0204abe:	6406                	ld	s0,64(sp)
ffffffffc0204ac0:	74e2                	ld	s1,56(sp)
ffffffffc0204ac2:	7942                	ld	s2,48(sp)
ffffffffc0204ac4:	79a2                	ld	s3,40(sp)
ffffffffc0204ac6:	7a02                	ld	s4,32(sp)
ffffffffc0204ac8:	6ae2                	ld	s5,24(sp)
ffffffffc0204aca:	6b42                	ld	s6,16(sp)
ffffffffc0204acc:	6ba2                	ld	s7,8(sp)
ffffffffc0204ace:	6161                	addi	sp,sp,80
ffffffffc0204ad0:	8082                	ret
        if (proc != NULL && proc->parent == current)
ffffffffc0204ad2:	000a6b97          	auipc	s7,0xa6
ffffffffc0204ad6:	c86b8b93          	addi	s7,s7,-890 # ffffffffc02aa758 <current>
ffffffffc0204ada:	000bb683          	ld	a3,0(s7)
ffffffffc0204ade:	f487b703          	ld	a4,-184(a5)
ffffffffc0204ae2:	fcd71ce3          	bne	a4,a3,ffffffffc0204aba <do_wait.part.0+0x5e>
            if (proc->state == PROC_ZOMBIE)
ffffffffc0204ae6:	f287a603          	lw	a2,-216(a5)
ffffffffc0204aea:	470d                	li	a4,3
ffffffffc0204aec:	12e60263          	beq	a2,a4,ffffffffc0204c10 <do_wait.part.0+0x1b4>
        current->state = PROC_SLEEPING;
ffffffffc0204af0:	4785                	li	a5,1
ffffffffc0204af2:	c29c                	sw	a5,0(a3)
        current->wait_state = WT_CHILD;
ffffffffc0204af4:	0e86a623          	sw	s0,236(a3)
        schedule();
ffffffffc0204af8:	54c000ef          	jal	ra,ffffffffc0205044 <schedule>
        if (current->flags & PF_EXITING)
ffffffffc0204afc:	000bb783          	ld	a5,0(s7)
ffffffffc0204b00:	0b07a783          	lw	a5,176(a5)
ffffffffc0204b04:	8b85                	andi	a5,a5,1
ffffffffc0204b06:	d7c1                	beqz	a5,ffffffffc0204a8e <do_wait.part.0+0x32>
            do_exit(-E_KILLED);
ffffffffc0204b08:	555d                	li	a0,-9
ffffffffc0204b0a:	e0bff0ef          	jal	ra,ffffffffc0204914 <do_exit>
ffffffffc0204b0e:	000a6617          	auipc	a2,0xa6
ffffffffc0204b12:	bd260613          	addi	a2,a2,-1070 # ffffffffc02aa6e0 <proc_list>
ffffffffc0204b16:	661c                	ld	a5,8(a2)
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204b18:	fac781e3          	beq	a5,a2,ffffffffc0204aba <do_wait.part.0+0x5e>
            if (proc->parent == current)
ffffffffc0204b1c:	000a6b97          	auipc	s7,0xa6
ffffffffc0204b20:	c3cb8b93          	addi	s7,s7,-964 # ffffffffc02aa758 <current>
ffffffffc0204b24:	000bb683          	ld	a3,0(s7)
    haskid = 0;
ffffffffc0204b28:	4581                	li	a1,0
                if (proc->state == PROC_ZOMBIE)
ffffffffc0204b2a:	450d                	li	a0,3
ffffffffc0204b2c:	a021                	j	ffffffffc0204b34 <do_wait.part.0+0xd8>
ffffffffc0204b2e:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204b30:	00c78e63          	beq	a5,a2,ffffffffc0204b4c <do_wait.part.0+0xf0>
            if (proc->parent == current)
ffffffffc0204b34:	f587b703          	ld	a4,-168(a5)
ffffffffc0204b38:	fed71be3          	bne	a4,a3,ffffffffc0204b2e <do_wait.part.0+0xd2>
                if (proc->state == PROC_ZOMBIE)
ffffffffc0204b3c:	f387a703          	lw	a4,-200(a5)
ffffffffc0204b40:	00a70863          	beq	a4,a0,ffffffffc0204b50 <do_wait.part.0+0xf4>
ffffffffc0204b44:	679c                	ld	a5,8(a5)
                haskid = 1;
ffffffffc0204b46:	4585                	li	a1,1
        while ((le = list_next(le)) != &proc_list)
ffffffffc0204b48:	fec796e3          	bne	a5,a2,ffffffffc0204b34 <do_wait.part.0+0xd8>
    if (haskid)
ffffffffc0204b4c:	f1d5                	bnez	a1,ffffffffc0204af0 <do_wait.part.0+0x94>
ffffffffc0204b4e:	b7b5                	j	ffffffffc0204aba <do_wait.part.0+0x5e>
            proc = le2proc(le, list_link);
ffffffffc0204b50:	f3878413          	addi	s0,a5,-200
    if (proc == idleproc || proc == initproc)
ffffffffc0204b54:	000a6797          	auipc	a5,0xa6
ffffffffc0204b58:	c0c7b783          	ld	a5,-1012(a5) # ffffffffc02aa760 <idleproc>
ffffffffc0204b5c:	0a878d63          	beq	a5,s0,ffffffffc0204c16 <do_wait.part.0+0x1ba>
ffffffffc0204b60:	000a6797          	auipc	a5,0xa6
ffffffffc0204b64:	c087b783          	ld	a5,-1016(a5) # ffffffffc02aa768 <initproc>
ffffffffc0204b68:	0af40763          	beq	s0,a5,ffffffffc0204c16 <do_wait.part.0+0x1ba>
    if (code_store != NULL)
ffffffffc0204b6c:	00098663          	beqz	s3,ffffffffc0204b78 <do_wait.part.0+0x11c>
        *code_store = proc->exit_code;
ffffffffc0204b70:	0e842783          	lw	a5,232(s0) # ffffffff800000e8 <_binary_obj___user_exit_out_size+0xffffffff7fff4fc8>
ffffffffc0204b74:	00f9a023          	sw	a5,0(s3) # ffffffff80000000 <_binary_obj___user_exit_out_size+0xffffffff7fff4ee0>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204b78:	100027f3          	csrr	a5,sstatus
ffffffffc0204b7c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204b7e:	4581                	li	a1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204b80:	e7c1                	bnez	a5,ffffffffc0204c08 <do_wait.part.0+0x1ac>
    __list_del(listelm->prev, listelm->next);
ffffffffc0204b82:	6c70                	ld	a2,216(s0)
ffffffffc0204b84:	7074                	ld	a3,224(s0)
    if (proc->optr != NULL)
ffffffffc0204b86:	10043703          	ld	a4,256(s0)
        proc->optr->yptr = proc->yptr;
ffffffffc0204b8a:	7c7c                	ld	a5,248(s0)
    prev->next = next;
ffffffffc0204b8c:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204b8e:	e290                	sd	a2,0(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc0204b90:	6470                	ld	a2,200(s0)
ffffffffc0204b92:	6874                	ld	a3,208(s0)
    prev->next = next;
ffffffffc0204b94:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204b96:	e290                	sd	a2,0(a3)
    if (proc->optr != NULL)
ffffffffc0204b98:	c319                	beqz	a4,ffffffffc0204b9e <do_wait.part.0+0x142>
        proc->optr->yptr = proc->yptr;
ffffffffc0204b9a:	ff7c                	sd	a5,248(a4)
    if (proc->yptr != NULL)
ffffffffc0204b9c:	7c7c                	ld	a5,248(s0)
ffffffffc0204b9e:	c3b5                	beqz	a5,ffffffffc0204c02 <do_wait.part.0+0x1a6>
        proc->yptr->optr = proc->optr;
ffffffffc0204ba0:	10e7b023          	sd	a4,256(a5)
    nr_process--;
ffffffffc0204ba4:	000a6717          	auipc	a4,0xa6
ffffffffc0204ba8:	bcc70713          	addi	a4,a4,-1076 # ffffffffc02aa770 <nr_process>
ffffffffc0204bac:	431c                	lw	a5,0(a4)
ffffffffc0204bae:	37fd                	addiw	a5,a5,-1
ffffffffc0204bb0:	c31c                	sw	a5,0(a4)
    if (flag)
ffffffffc0204bb2:	e5a9                	bnez	a1,ffffffffc0204bfc <do_wait.part.0+0x1a0>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204bb4:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc0204bb6:	c02007b7          	lui	a5,0xc0200
ffffffffc0204bba:	08f6e663          	bltu	a3,a5,ffffffffc0204c46 <do_wait.part.0+0x1ea>
ffffffffc0204bbe:	000a6797          	auipc	a5,0xa6
ffffffffc0204bc2:	b927b783          	ld	a5,-1134(a5) # ffffffffc02aa750 <va_pa_offset>
ffffffffc0204bc6:	8e9d                	sub	a3,a3,a5
    if (PPN(pa) >= npage)
ffffffffc0204bc8:	82b1                	srli	a3,a3,0xc
ffffffffc0204bca:	000a6797          	auipc	a5,0xa6
ffffffffc0204bce:	b667b783          	ld	a5,-1178(a5) # ffffffffc02aa730 <npage>
ffffffffc0204bd2:	04f6fe63          	bgeu	a3,a5,ffffffffc0204c2e <do_wait.part.0+0x1d2>
    return &pages[PPN(pa) - nbase];
ffffffffc0204bd6:	00003517          	auipc	a0,0x3
ffffffffc0204bda:	ae253503          	ld	a0,-1310(a0) # ffffffffc02076b8 <nbase>
ffffffffc0204bde:	8e89                	sub	a3,a3,a0
ffffffffc0204be0:	069a                	slli	a3,a3,0x6
ffffffffc0204be2:	000a6517          	auipc	a0,0xa6
ffffffffc0204be6:	b5653503          	ld	a0,-1194(a0) # ffffffffc02aa738 <pages>
ffffffffc0204bea:	9536                	add	a0,a0,a3
ffffffffc0204bec:	4589                	li	a1,2
ffffffffc0204bee:	a7cfd0ef          	jal	ra,ffffffffc0201e6a <free_pages>
    kfree(proc);
ffffffffc0204bf2:	8522                	mv	a0,s0
ffffffffc0204bf4:	90afd0ef          	jal	ra,ffffffffc0201cfe <kfree>
    return 0;
ffffffffc0204bf8:	4501                	li	a0,0
ffffffffc0204bfa:	b5c9                	j	ffffffffc0204abc <do_wait.part.0+0x60>
        intr_enable();
ffffffffc0204bfc:	d73fb0ef          	jal	ra,ffffffffc020096e <intr_enable>
ffffffffc0204c00:	bf55                	j	ffffffffc0204bb4 <do_wait.part.0+0x158>
        proc->parent->cptr = proc->optr;
ffffffffc0204c02:	701c                	ld	a5,32(s0)
ffffffffc0204c04:	fbf8                	sd	a4,240(a5)
ffffffffc0204c06:	bf79                	j	ffffffffc0204ba4 <do_wait.part.0+0x148>
        intr_disable();
ffffffffc0204c08:	d6dfb0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc0204c0c:	4585                	li	a1,1
ffffffffc0204c0e:	bf95                	j	ffffffffc0204b82 <do_wait.part.0+0x126>
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc0204c10:	f2878413          	addi	s0,a5,-216
ffffffffc0204c14:	b781                	j	ffffffffc0204b54 <do_wait.part.0+0xf8>
        panic("wait idleproc or initproc.\n");
ffffffffc0204c16:	00002617          	auipc	a2,0x2
ffffffffc0204c1a:	54260613          	addi	a2,a2,1346 # ffffffffc0207158 <default_pmm_manager+0xbe8>
ffffffffc0204c1e:	30d00593          	li	a1,781
ffffffffc0204c22:	00002517          	auipc	a0,0x2
ffffffffc0204c26:	46650513          	addi	a0,a0,1126 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204c2a:	825fb0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204c2e:	00002617          	auipc	a2,0x2
ffffffffc0204c32:	a4a60613          	addi	a2,a2,-1462 # ffffffffc0206678 <default_pmm_manager+0x108>
ffffffffc0204c36:	06900593          	li	a1,105
ffffffffc0204c3a:	00002517          	auipc	a0,0x2
ffffffffc0204c3e:	99650513          	addi	a0,a0,-1642 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0204c42:	80dfb0ef          	jal	ra,ffffffffc020044e <__panic>
    return pa2page(PADDR(kva));
ffffffffc0204c46:	00002617          	auipc	a2,0x2
ffffffffc0204c4a:	a0a60613          	addi	a2,a2,-1526 # ffffffffc0206650 <default_pmm_manager+0xe0>
ffffffffc0204c4e:	07700593          	li	a1,119
ffffffffc0204c52:	00002517          	auipc	a0,0x2
ffffffffc0204c56:	97e50513          	addi	a0,a0,-1666 # ffffffffc02065d0 <default_pmm_manager+0x60>
ffffffffc0204c5a:	ff4fb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0204c5e <init_main>:
}

// init_main - the second kernel thread, it creates user_main and waits for it
static int
init_main(void *arg)
{
ffffffffc0204c5e:	1141                	addi	sp,sp,-16
ffffffffc0204c60:	85aa                	mv	a1,a0
    int pid = kernel_thread(user_main, arg, 0);
ffffffffc0204c62:	4601                	li	a2,0
ffffffffc0204c64:	00000517          	auipc	a0,0x0
ffffffffc0204c68:	c6a50513          	addi	a0,a0,-918 # ffffffffc02048ce <user_main>
{
ffffffffc0204c6c:	e406                	sd	ra,8(sp)
    int pid = kernel_thread(user_main, arg, 0);
ffffffffc0204c6e:	ffcff0ef          	jal	ra,ffffffffc020446a <kernel_thread>
    if (pid <= 0)
ffffffffc0204c72:	00a04563          	bgtz	a0,ffffffffc0204c7c <init_main+0x1e>
ffffffffc0204c76:	a805                	j	ffffffffc0204ca6 <init_main+0x48>
        panic("create user_main failed.\n");
    }

    while (do_wait(0, NULL) == 0)
    {
        schedule();
ffffffffc0204c78:	3cc000ef          	jal	ra,ffffffffc0205044 <schedule>
    if (code_store != NULL)
ffffffffc0204c7c:	4581                	li	a1,0
ffffffffc0204c7e:	4501                	li	a0,0
ffffffffc0204c80:	dddff0ef          	jal	ra,ffffffffc0204a5c <do_wait.part.0>
    while (do_wait(0, NULL) == 0)
ffffffffc0204c84:	d975                	beqz	a0,ffffffffc0204c78 <init_main+0x1a>
    }

    cprintf("all user-mode processes have quit.\n");
ffffffffc0204c86:	00002517          	auipc	a0,0x2
ffffffffc0204c8a:	51250513          	addi	a0,a0,1298 # ffffffffc0207198 <default_pmm_manager+0xc28>
ffffffffc0204c8e:	d06fb0ef          	jal	ra,ffffffffc0200194 <cprintf>
    cprintf("init check memory pass.\n");
ffffffffc0204c92:	00002517          	auipc	a0,0x2
ffffffffc0204c96:	52e50513          	addi	a0,a0,1326 # ffffffffc02071c0 <default_pmm_manager+0xc50>
ffffffffc0204c9a:	cfafb0ef          	jal	ra,ffffffffc0200194 <cprintf>
    return 0;
}
ffffffffc0204c9e:	60a2                	ld	ra,8(sp)
ffffffffc0204ca0:	4501                	li	a0,0
ffffffffc0204ca2:	0141                	addi	sp,sp,16
ffffffffc0204ca4:	8082                	ret
        panic("create user_main failed.\n");
ffffffffc0204ca6:	00002617          	auipc	a2,0x2
ffffffffc0204caa:	4d260613          	addi	a2,a2,1234 # ffffffffc0207178 <default_pmm_manager+0xc08>
ffffffffc0204cae:	36100593          	li	a1,865
ffffffffc0204cb2:	00002517          	auipc	a0,0x2
ffffffffc0204cb6:	3d650513          	addi	a0,a0,982 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204cba:	f94fb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0204cbe <do_wait>:
{
ffffffffc0204cbe:	1101                	addi	sp,sp,-32
ffffffffc0204cc0:	e822                	sd	s0,16(sp)
ffffffffc0204cc2:	e426                	sd	s1,8(sp)
ffffffffc0204cc4:	ec06                	sd	ra,24(sp)
ffffffffc0204cc6:	842e                	mv	s0,a1
ffffffffc0204cc8:	84aa                	mv	s1,a0
    if (code_store != NULL)
ffffffffc0204cca:	c999                	beqz	a1,ffffffffc0204ce0 <do_wait+0x22>
    struct mm_struct *mm = current->mm;
ffffffffc0204ccc:	000a6797          	auipc	a5,0xa6
ffffffffc0204cd0:	a8c7b783          	ld	a5,-1396(a5) # ffffffffc02aa758 <current>
        if (!user_mem_check(mm, (uintptr_t)code_store, sizeof(int), 1))
ffffffffc0204cd4:	7788                	ld	a0,40(a5)
ffffffffc0204cd6:	4685                	li	a3,1
ffffffffc0204cd8:	4611                	li	a2,4
ffffffffc0204cda:	9c4ff0ef          	jal	ra,ffffffffc0203e9e <user_mem_check>
ffffffffc0204cde:	c909                	beqz	a0,ffffffffc0204cf0 <do_wait+0x32>
ffffffffc0204ce0:	85a2                	mv	a1,s0
}
ffffffffc0204ce2:	6442                	ld	s0,16(sp)
ffffffffc0204ce4:	60e2                	ld	ra,24(sp)
ffffffffc0204ce6:	8526                	mv	a0,s1
ffffffffc0204ce8:	64a2                	ld	s1,8(sp)
ffffffffc0204cea:	6105                	addi	sp,sp,32
ffffffffc0204cec:	d71ff06f          	j	ffffffffc0204a5c <do_wait.part.0>
ffffffffc0204cf0:	60e2                	ld	ra,24(sp)
ffffffffc0204cf2:	6442                	ld	s0,16(sp)
ffffffffc0204cf4:	64a2                	ld	s1,8(sp)
ffffffffc0204cf6:	5575                	li	a0,-3
ffffffffc0204cf8:	6105                	addi	sp,sp,32
ffffffffc0204cfa:	8082                	ret

ffffffffc0204cfc <do_kill>:
    if (0 < pid && pid < MAX_PID)
ffffffffc0204cfc:	6789                	lui	a5,0x2
ffffffffc0204cfe:	fff5071b          	addiw	a4,a0,-1
ffffffffc0204d02:	17f9                	addi	a5,a5,-2
ffffffffc0204d04:	06e7e963          	bltu	a5,a4,ffffffffc0204d76 <do_kill+0x7a>
{
ffffffffc0204d08:	1141                	addi	sp,sp,-16
ffffffffc0204d0a:	e022                	sd	s0,0(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204d0c:	45a9                	li	a1,10
ffffffffc0204d0e:	842a                	mv	s0,a0
ffffffffc0204d10:	2501                	sext.w	a0,a0
{
ffffffffc0204d12:	e406                	sd	ra,8(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204d14:	478000ef          	jal	ra,ffffffffc020518c <hash32>
ffffffffc0204d18:	02051793          	slli	a5,a0,0x20
ffffffffc0204d1c:	01c7d513          	srli	a0,a5,0x1c
ffffffffc0204d20:	000a2797          	auipc	a5,0xa2
ffffffffc0204d24:	9c078793          	addi	a5,a5,-1600 # ffffffffc02a66e0 <hash_list>
ffffffffc0204d28:	953e                	add	a0,a0,a5
ffffffffc0204d2a:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc0204d2c:	a029                	j	ffffffffc0204d36 <do_kill+0x3a>
            if (proc->pid == pid)
ffffffffc0204d2e:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204d32:	00870a63          	beq	a4,s0,ffffffffc0204d46 <do_kill+0x4a>
    return listelm->next;
ffffffffc0204d36:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204d38:	fef51be3          	bne	a0,a5,ffffffffc0204d2e <do_kill+0x32>
}
ffffffffc0204d3c:	60a2                	ld	ra,8(sp)
ffffffffc0204d3e:	6402                	ld	s0,0(sp)
    return -E_INVAL;
ffffffffc0204d40:	5575                	li	a0,-3
}
ffffffffc0204d42:	0141                	addi	sp,sp,16
ffffffffc0204d44:	8082                	ret
        if (!(proc->flags & PF_EXITING))
ffffffffc0204d46:	fd87a703          	lw	a4,-40(a5)
ffffffffc0204d4a:	00177693          	andi	a3,a4,1
ffffffffc0204d4e:	c691                	beqz	a3,ffffffffc0204d5a <do_kill+0x5e>
}
ffffffffc0204d50:	60a2                	ld	ra,8(sp)
ffffffffc0204d52:	6402                	ld	s0,0(sp)
        return 0;
ffffffffc0204d54:	4501                	li	a0,0
}
ffffffffc0204d56:	0141                	addi	sp,sp,16
ffffffffc0204d58:	8082                	ret
            if (proc->state == PROC_SLEEPING)
ffffffffc0204d5a:	f287a683          	lw	a3,-216(a5)
            proc->flags |= PF_EXITING;
ffffffffc0204d5e:	00176713          	ori	a4,a4,1
ffffffffc0204d62:	fce7ac23          	sw	a4,-40(a5)
            if (proc->state == PROC_SLEEPING)
ffffffffc0204d66:	4705                	li	a4,1
ffffffffc0204d68:	fee694e3          	bne	a3,a4,ffffffffc0204d50 <do_kill+0x54>
                wakeup_proc(proc);
ffffffffc0204d6c:	f2878513          	addi	a0,a5,-216
ffffffffc0204d70:	254000ef          	jal	ra,ffffffffc0204fc4 <wakeup_proc>
ffffffffc0204d74:	bff1                	j	ffffffffc0204d50 <do_kill+0x54>
    return -E_INVAL;
ffffffffc0204d76:	5575                	li	a0,-3
}
ffffffffc0204d78:	8082                	ret

ffffffffc0204d7a <do_yield>:
    current->need_resched = 1;
ffffffffc0204d7a:	000a6797          	auipc	a5,0xa6
ffffffffc0204d7e:	9de7b783          	ld	a5,-1570(a5) # ffffffffc02aa758 <current>
ffffffffc0204d82:	4705                	li	a4,1
ffffffffc0204d84:	ef98                	sd	a4,24(a5)
}
ffffffffc0204d86:	4501                	li	a0,0
ffffffffc0204d88:	8082                	ret

ffffffffc0204d8a <proc_init>:

void proc_init(void)
{
ffffffffc0204d8a:	1101                	addi	sp,sp,-32
ffffffffc0204d8c:	e426                	sd	s1,8(sp)
    elm->prev = elm->next = elm;
ffffffffc0204d8e:	000a6797          	auipc	a5,0xa6
ffffffffc0204d92:	95278793          	addi	a5,a5,-1710 # ffffffffc02aa6e0 <proc_list>
ffffffffc0204d96:	ec06                	sd	ra,24(sp)
ffffffffc0204d98:	e822                	sd	s0,16(sp)
ffffffffc0204d9a:	e04a                	sd	s2,0(sp)
ffffffffc0204d9c:	000a2497          	auipc	s1,0xa2
ffffffffc0204da0:	94448493          	addi	s1,s1,-1724 # ffffffffc02a66e0 <hash_list>
ffffffffc0204da4:	e79c                	sd	a5,8(a5)
ffffffffc0204da6:	e39c                	sd	a5,0(a5)
    int i;
    list_init(&proc_list);
    for (i = 0; i < HASH_LIST_SIZE; i++)
ffffffffc0204da8:	000a6717          	auipc	a4,0xa6
ffffffffc0204dac:	93870713          	addi	a4,a4,-1736 # ffffffffc02aa6e0 <proc_list>
ffffffffc0204db0:	87a6                	mv	a5,s1
ffffffffc0204db2:	e79c                	sd	a5,8(a5)
ffffffffc0204db4:	e39c                	sd	a5,0(a5)
ffffffffc0204db6:	07c1                	addi	a5,a5,16
ffffffffc0204db8:	fef71de3          	bne	a4,a5,ffffffffc0204db2 <proc_init+0x28>
    {
        list_init(hash_list + i);
    }

    if ((idleproc = alloc_proc()) == NULL)
ffffffffc0204dbc:	97eff0ef          	jal	ra,ffffffffc0203f3a <alloc_proc>
ffffffffc0204dc0:	000a6417          	auipc	s0,0xa6
ffffffffc0204dc4:	9a040413          	addi	s0,s0,-1632 # ffffffffc02aa760 <idleproc>
ffffffffc0204dc8:	e008                	sd	a0,0(s0)
ffffffffc0204dca:	0e050b63          	beqz	a0,ffffffffc0204ec0 <proc_init+0x136>
    {
        panic("cannot alloc idleproc.\n");
    }
    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
ffffffffc0204dce:	4789                	li	a5,2
ffffffffc0204dd0:	e11c                	sd	a5,0(a0)
    idleproc->kstack = (uintptr_t)bootstack;
ffffffffc0204dd2:	00003797          	auipc	a5,0x3
ffffffffc0204dd6:	22e78793          	addi	a5,a5,558 # ffffffffc0208000 <bootstack>
ffffffffc0204dda:	e91c                	sd	a5,16(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204ddc:	0b450913          	addi	s2,a0,180
    idleproc->need_resched = 1;
ffffffffc0204de0:	4785                	li	a5,1
ffffffffc0204de2:	ed1c                	sd	a5,24(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204de4:	4641                	li	a2,16
ffffffffc0204de6:	4581                	li	a1,0
ffffffffc0204de8:	854a                	mv	a0,s2
ffffffffc0204dea:	049000ef          	jal	ra,ffffffffc0205632 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204dee:	463d                	li	a2,15
ffffffffc0204df0:	00002597          	auipc	a1,0x2
ffffffffc0204df4:	40858593          	addi	a1,a1,1032 # ffffffffc02071f8 <default_pmm_manager+0xc88>
ffffffffc0204df8:	854a                	mv	a0,s2
ffffffffc0204dfa:	04b000ef          	jal	ra,ffffffffc0205644 <memcpy>
    set_proc_name(idleproc, "idle");
    current = idleproc;
ffffffffc0204dfe:	601c                	ld	a5,0(s0)

    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc0204e00:	4601                	li	a2,0
ffffffffc0204e02:	00002597          	auipc	a1,0x2
ffffffffc0204e06:	3fe58593          	addi	a1,a1,1022 # ffffffffc0207200 <default_pmm_manager+0xc90>
ffffffffc0204e0a:	00000517          	auipc	a0,0x0
ffffffffc0204e0e:	e5450513          	addi	a0,a0,-428 # ffffffffc0204c5e <init_main>
    current = idleproc;
ffffffffc0204e12:	000a6717          	auipc	a4,0xa6
ffffffffc0204e16:	94f73323          	sd	a5,-1722(a4) # ffffffffc02aa758 <current>
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc0204e1a:	e50ff0ef          	jal	ra,ffffffffc020446a <kernel_thread>
ffffffffc0204e1e:	842a                	mv	s0,a0
    if (pid <= 0)
ffffffffc0204e20:	08a05463          	blez	a0,ffffffffc0204ea8 <proc_init+0x11e>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204e24:	6789                	lui	a5,0x2
ffffffffc0204e26:	fff5071b          	addiw	a4,a0,-1
ffffffffc0204e2a:	17f9                	addi	a5,a5,-2
ffffffffc0204e2c:	2501                	sext.w	a0,a0
ffffffffc0204e2e:	02e7e363          	bltu	a5,a4,ffffffffc0204e54 <proc_init+0xca>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204e32:	45a9                	li	a1,10
ffffffffc0204e34:	358000ef          	jal	ra,ffffffffc020518c <hash32>
ffffffffc0204e38:	02051793          	slli	a5,a0,0x20
ffffffffc0204e3c:	01c7d693          	srli	a3,a5,0x1c
ffffffffc0204e40:	96a6                	add	a3,a3,s1
ffffffffc0204e42:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0204e44:	a029                	j	ffffffffc0204e4e <proc_init+0xc4>
            if (proc->pid == pid)
ffffffffc0204e46:	f2c7a703          	lw	a4,-212(a5) # 1f2c <_binary_obj___user_faultread_out_size-0x7c84>
ffffffffc0204e4a:	02870563          	beq	a4,s0,ffffffffc0204e74 <proc_init+0xea>
    return listelm->next;
ffffffffc0204e4e:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204e50:	fef69be3          	bne	a3,a5,ffffffffc0204e46 <proc_init+0xbc>
        panic("create init_main failed.\n");
    }
    initproc = find_proc(pid);
    if (initproc == NULL)
    {
        panic("cannot find initproc.\n");
ffffffffc0204e54:	00002617          	auipc	a2,0x2
ffffffffc0204e58:	3dc60613          	addi	a2,a2,988 # ffffffffc0207230 <default_pmm_manager+0xcc0>
ffffffffc0204e5c:	38a00593          	li	a1,906
ffffffffc0204e60:	00002517          	auipc	a0,0x2
ffffffffc0204e64:	22850513          	addi	a0,a0,552 # ffffffffc0207088 <default_pmm_manager+0xb18>
    initproc = find_proc(pid);
ffffffffc0204e68:	000a6797          	auipc	a5,0xa6
ffffffffc0204e6c:	9007b023          	sd	zero,-1792(a5) # ffffffffc02aa768 <initproc>
        panic("cannot find initproc.\n");
ffffffffc0204e70:	ddefb0ef          	jal	ra,ffffffffc020044e <__panic>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204e74:	fdc78413          	addi	s0,a5,-36
ffffffffc0204e78:	4641                	li	a2,16
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc0204e7a:	f2878793          	addi	a5,a5,-216
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204e7e:	4581                	li	a1,0
ffffffffc0204e80:	8522                	mv	a0,s0
    initproc = find_proc(pid);
ffffffffc0204e82:	000a6717          	auipc	a4,0xa6
ffffffffc0204e86:	8ef73323          	sd	a5,-1818(a4) # ffffffffc02aa768 <initproc>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204e8a:	7a8000ef          	jal	ra,ffffffffc0205632 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204e8e:	8522                	mv	a0,s0
    }
    set_proc_name(initproc, "init");
}
ffffffffc0204e90:	6442                	ld	s0,16(sp)
ffffffffc0204e92:	60e2                	ld	ra,24(sp)
ffffffffc0204e94:	64a2                	ld	s1,8(sp)
ffffffffc0204e96:	6902                	ld	s2,0(sp)
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204e98:	463d                	li	a2,15
ffffffffc0204e9a:	00002597          	auipc	a1,0x2
ffffffffc0204e9e:	3ae58593          	addi	a1,a1,942 # ffffffffc0207248 <default_pmm_manager+0xcd8>
}
ffffffffc0204ea2:	6105                	addi	sp,sp,32
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204ea4:	7a00006f          	j	ffffffffc0205644 <memcpy>
        panic("create init_main failed.\n");
ffffffffc0204ea8:	00002617          	auipc	a2,0x2
ffffffffc0204eac:	36860613          	addi	a2,a2,872 # ffffffffc0207210 <default_pmm_manager+0xca0>
ffffffffc0204eb0:	38500593          	li	a1,901
ffffffffc0204eb4:	00002517          	auipc	a0,0x2
ffffffffc0204eb8:	1d450513          	addi	a0,a0,468 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204ebc:	d92fb0ef          	jal	ra,ffffffffc020044e <__panic>
        panic("cannot alloc idleproc.\n");
ffffffffc0204ec0:	00002617          	auipc	a2,0x2
ffffffffc0204ec4:	32060613          	addi	a2,a2,800 # ffffffffc02071e0 <default_pmm_manager+0xc70>
ffffffffc0204ec8:	37900593          	li	a1,889
ffffffffc0204ecc:	00002517          	auipc	a0,0x2
ffffffffc0204ed0:	1bc50513          	addi	a0,a0,444 # ffffffffc0207088 <default_pmm_manager+0xb18>
ffffffffc0204ed4:	d7afb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0204ed8 <cpu_idle>:

void cpu_idle(void)
{
ffffffffc0204ed8:	1141                	addi	sp,sp,-16
ffffffffc0204eda:	e022                	sd	s0,0(sp)
ffffffffc0204edc:	e406                	sd	ra,8(sp)
ffffffffc0204ede:	000a6417          	auipc	s0,0xa6
ffffffffc0204ee2:	87a40413          	addi	s0,s0,-1926 # ffffffffc02aa758 <current>
    while (1)
    {
        if (current->need_resched)
ffffffffc0204ee6:	6018                	ld	a4,0(s0)
ffffffffc0204ee8:	6f1c                	ld	a5,24(a4)
ffffffffc0204eea:	dffd                	beqz	a5,ffffffffc0204ee8 <cpu_idle+0x10>
        {
            schedule();
ffffffffc0204eec:	158000ef          	jal	ra,ffffffffc0205044 <schedule>
ffffffffc0204ef0:	bfdd                	j	ffffffffc0204ee6 <cpu_idle+0xe>

ffffffffc0204ef2 <proc_run>:
        }
    }
}

void proc_run(struct proc_struct *proc)
{
ffffffffc0204ef2:	7179                	addi	sp,sp,-48
ffffffffc0204ef4:	f026                	sd	s1,32(sp)
    if (proc != current)
ffffffffc0204ef6:	000a6497          	auipc	s1,0xa6
ffffffffc0204efa:	86248493          	addi	s1,s1,-1950 # ffffffffc02aa758 <current>
ffffffffc0204efe:	6098                	ld	a4,0(s1)
{
ffffffffc0204f00:	f406                	sd	ra,40(sp)
ffffffffc0204f02:	ec4a                	sd	s2,24(sp)
    if (proc != current)
ffffffffc0204f04:	02a70963          	beq	a4,a0,ffffffffc0204f36 <proc_run+0x44>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204f08:	100027f3          	csrr	a5,sstatus
ffffffffc0204f0c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204f0e:	4901                	li	s2,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204f10:	ef95                	bnez	a5,ffffffffc0204f4c <proc_run+0x5a>
    {
        bool intr_flag;
        local_intr_save(intr_flag);
        struct proc_struct *prev = current;
        current = proc;
        write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc0204f12:	755c                	ld	a5,168(a0)
ffffffffc0204f14:	56fd                	li	a3,-1
ffffffffc0204f16:	16fe                	slli	a3,a3,0x3f
ffffffffc0204f18:	83b1                	srli	a5,a5,0xc
        current = proc;
ffffffffc0204f1a:	e088                	sd	a0,0(s1)
        write_csr(satp, ((uintptr_t)SATP_MODE_SV39 << 60) |
ffffffffc0204f1c:	8fd5                	or	a5,a5,a3
ffffffffc0204f1e:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc0204f22:	12000073          	sfence.vma
                            (proc->pgdir >> RISCV_PGSHIFT));
        flush_tlb();
        switch_to(&prev->context, &proc->context);
ffffffffc0204f26:	03050593          	addi	a1,a0,48
ffffffffc0204f2a:	03070513          	addi	a0,a4,48
ffffffffc0204f2e:	02c000ef          	jal	ra,ffffffffc0204f5a <switch_to>
    if (flag)
ffffffffc0204f32:	00091763          	bnez	s2,ffffffffc0204f40 <proc_run+0x4e>
        local_intr_restore(intr_flag);
    }
}
ffffffffc0204f36:	70a2                	ld	ra,40(sp)
ffffffffc0204f38:	7482                	ld	s1,32(sp)
ffffffffc0204f3a:	6962                	ld	s2,24(sp)
ffffffffc0204f3c:	6145                	addi	sp,sp,48
ffffffffc0204f3e:	8082                	ret
ffffffffc0204f40:	70a2                	ld	ra,40(sp)
ffffffffc0204f42:	7482                	ld	s1,32(sp)
ffffffffc0204f44:	6962                	ld	s2,24(sp)
ffffffffc0204f46:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc0204f48:	a27fb06f          	j	ffffffffc020096e <intr_enable>
ffffffffc0204f4c:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0204f4e:	a27fb0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        struct proc_struct *prev = current;
ffffffffc0204f52:	6098                	ld	a4,0(s1)
        return 1;
ffffffffc0204f54:	6522                	ld	a0,8(sp)
ffffffffc0204f56:	4905                	li	s2,1
ffffffffc0204f58:	bf6d                	j	ffffffffc0204f12 <proc_run+0x20>

ffffffffc0204f5a <switch_to>:
//lab4 请补充你在lab4中的代码
//LAB4 function3 2511794
    .text
    .globl switch_to
switch_to:
    STORE ra,  0*REGBYTES(a0)
ffffffffc0204f5a:	00153023          	sd	ra,0(a0)
    STORE sp,  1*REGBYTES(a0)
ffffffffc0204f5e:	00253423          	sd	sp,8(a0)
    STORE s0,  2*REGBYTES(a0)
ffffffffc0204f62:	e900                	sd	s0,16(a0)
    STORE s1,  3*REGBYTES(a0)
ffffffffc0204f64:	ed04                	sd	s1,24(a0)
    STORE s2,  4*REGBYTES(a0)
ffffffffc0204f66:	03253023          	sd	s2,32(a0)
    STORE s3,  5*REGBYTES(a0)
ffffffffc0204f6a:	03353423          	sd	s3,40(a0)
    STORE s4,  6*REGBYTES(a0)
ffffffffc0204f6e:	03453823          	sd	s4,48(a0)
    STORE s5,  7*REGBYTES(a0)
ffffffffc0204f72:	03553c23          	sd	s5,56(a0)
    STORE s6,  8*REGBYTES(a0)
ffffffffc0204f76:	05653023          	sd	s6,64(a0)
    STORE s7,  9*REGBYTES(a0)
ffffffffc0204f7a:	05753423          	sd	s7,72(a0)
    STORE s8, 10*REGBYTES(a0)
ffffffffc0204f7e:	05853823          	sd	s8,80(a0)
    STORE s9, 11*REGBYTES(a0)
ffffffffc0204f82:	05953c23          	sd	s9,88(a0)
    STORE s10, 12*REGBYTES(a0)
ffffffffc0204f86:	07a53023          	sd	s10,96(a0)
    STORE s11, 13*REGBYTES(a0)
ffffffffc0204f8a:	07b53423          	sd	s11,104(a0)

    LOAD ra,  0*REGBYTES(a1)
ffffffffc0204f8e:	0005b083          	ld	ra,0(a1)
    LOAD sp,  1*REGBYTES(a1)
ffffffffc0204f92:	0085b103          	ld	sp,8(a1)
    LOAD s0,  2*REGBYTES(a1)
ffffffffc0204f96:	6980                	ld	s0,16(a1)
    LOAD s1,  3*REGBYTES(a1)
ffffffffc0204f98:	6d84                	ld	s1,24(a1)
    LOAD s2,  4*REGBYTES(a1)
ffffffffc0204f9a:	0205b903          	ld	s2,32(a1)
    LOAD s3,  5*REGBYTES(a1)
ffffffffc0204f9e:	0285b983          	ld	s3,40(a1)
    LOAD s4,  6*REGBYTES(a1)
ffffffffc0204fa2:	0305ba03          	ld	s4,48(a1)
    LOAD s5,  7*REGBYTES(a1)
ffffffffc0204fa6:	0385ba83          	ld	s5,56(a1)
    LOAD s6,  8*REGBYTES(a1)
ffffffffc0204faa:	0405bb03          	ld	s6,64(a1)
    LOAD s7,  9*REGBYTES(a1)
ffffffffc0204fae:	0485bb83          	ld	s7,72(a1)
    LOAD s8, 10*REGBYTES(a1)
ffffffffc0204fb2:	0505bc03          	ld	s8,80(a1)
    LOAD s9, 11*REGBYTES(a1)
ffffffffc0204fb6:	0585bc83          	ld	s9,88(a1)
    LOAD s10, 12*REGBYTES(a1)
ffffffffc0204fba:	0605bd03          	ld	s10,96(a1)
    LOAD s11, 13*REGBYTES(a1)
ffffffffc0204fbe:	0685bd83          	ld	s11,104(a1)
    ret
ffffffffc0204fc2:	8082                	ret

ffffffffc0204fc4 <wakeup_proc>:
#include <sched.h>
#include <assert.h>

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0204fc4:	4118                	lw	a4,0(a0)
{
ffffffffc0204fc6:	1101                	addi	sp,sp,-32
ffffffffc0204fc8:	ec06                	sd	ra,24(sp)
ffffffffc0204fca:	e822                	sd	s0,16(sp)
ffffffffc0204fcc:	e426                	sd	s1,8(sp)
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0204fce:	478d                	li	a5,3
ffffffffc0204fd0:	04f70b63          	beq	a4,a5,ffffffffc0205026 <wakeup_proc+0x62>
ffffffffc0204fd4:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204fd6:	100027f3          	csrr	a5,sstatus
ffffffffc0204fda:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204fdc:	4481                	li	s1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204fde:	ef9d                	bnez	a5,ffffffffc020501c <wakeup_proc+0x58>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
ffffffffc0204fe0:	4789                	li	a5,2
ffffffffc0204fe2:	02f70163          	beq	a4,a5,ffffffffc0205004 <wakeup_proc+0x40>
        {
            proc->state = PROC_RUNNABLE;
ffffffffc0204fe6:	c01c                	sw	a5,0(s0)
            proc->wait_state = 0;
ffffffffc0204fe8:	0e042623          	sw	zero,236(s0)
    if (flag)
ffffffffc0204fec:	e491                	bnez	s1,ffffffffc0204ff8 <wakeup_proc+0x34>
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc0204fee:	60e2                	ld	ra,24(sp)
ffffffffc0204ff0:	6442                	ld	s0,16(sp)
ffffffffc0204ff2:	64a2                	ld	s1,8(sp)
ffffffffc0204ff4:	6105                	addi	sp,sp,32
ffffffffc0204ff6:	8082                	ret
ffffffffc0204ff8:	6442                	ld	s0,16(sp)
ffffffffc0204ffa:	60e2                	ld	ra,24(sp)
ffffffffc0204ffc:	64a2                	ld	s1,8(sp)
ffffffffc0204ffe:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0205000:	96ffb06f          	j	ffffffffc020096e <intr_enable>
            warn("wakeup runnable process.\n");
ffffffffc0205004:	00002617          	auipc	a2,0x2
ffffffffc0205008:	28460613          	addi	a2,a2,644 # ffffffffc0207288 <default_pmm_manager+0xd18>
ffffffffc020500c:	45d1                	li	a1,20
ffffffffc020500e:	00002517          	auipc	a0,0x2
ffffffffc0205012:	26250513          	addi	a0,a0,610 # ffffffffc0207270 <default_pmm_manager+0xd00>
ffffffffc0205016:	ca0fb0ef          	jal	ra,ffffffffc02004b6 <__warn>
ffffffffc020501a:	bfc9                	j	ffffffffc0204fec <wakeup_proc+0x28>
        intr_disable();
ffffffffc020501c:	959fb0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        if (proc->state != PROC_RUNNABLE)
ffffffffc0205020:	4018                	lw	a4,0(s0)
        return 1;
ffffffffc0205022:	4485                	li	s1,1
ffffffffc0205024:	bf75                	j	ffffffffc0204fe0 <wakeup_proc+0x1c>
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205026:	00002697          	auipc	a3,0x2
ffffffffc020502a:	22a68693          	addi	a3,a3,554 # ffffffffc0207250 <default_pmm_manager+0xce0>
ffffffffc020502e:	00001617          	auipc	a2,0x1
ffffffffc0205032:	19260613          	addi	a2,a2,402 # ffffffffc02061c0 <commands+0x8f8>
ffffffffc0205036:	45a5                	li	a1,9
ffffffffc0205038:	00002517          	auipc	a0,0x2
ffffffffc020503c:	23850513          	addi	a0,a0,568 # ffffffffc0207270 <default_pmm_manager+0xd00>
ffffffffc0205040:	c0efb0ef          	jal	ra,ffffffffc020044e <__panic>

ffffffffc0205044 <schedule>:

//lab4 请补充你在lab4中的代码
//LAB4 function3 2511794
void schedule(void)
{
ffffffffc0205044:	1141                	addi	sp,sp,-16
ffffffffc0205046:	e406                	sd	ra,8(sp)
ffffffffc0205048:	e022                	sd	s0,0(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020504a:	100027f3          	csrr	a5,sstatus
ffffffffc020504e:	8b89                	andi	a5,a5,2
ffffffffc0205050:	4401                	li	s0,0
ffffffffc0205052:	ebbd                	bnez	a5,ffffffffc02050c8 <schedule+0x84>
    bool intr_flag;
    local_intr_save(intr_flag);
    current->need_resched = 0;
ffffffffc0205054:	000a5717          	auipc	a4,0xa5
ffffffffc0205058:	70473703          	ld	a4,1796(a4) # ffffffffc02aa758 <current>
ffffffffc020505c:	00073c23          	sd	zero,24(a4)

    list_entry_t *start = (current == idleproc) ? &proc_list : &current->list_link;
ffffffffc0205060:	000a5517          	auipc	a0,0xa5
ffffffffc0205064:	70053503          	ld	a0,1792(a0) # ffffffffc02aa760 <idleproc>
ffffffffc0205068:	04a70a63          	beq	a4,a0,ffffffffc02050bc <schedule+0x78>
ffffffffc020506c:	0c870713          	addi	a4,a4,200
ffffffffc0205070:	000a5617          	auipc	a2,0xa5
ffffffffc0205074:	67060613          	addi	a2,a2,1648 # ffffffffc02aa6e0 <proc_list>
    list_entry_t *le = start;
ffffffffc0205078:	87ba                	mv	a5,a4
    {
        le = list_next(le);
        if (le != &proc_list)
        {
            struct proc_struct *proc = le2proc(le, list_link);
            if (proc->state == PROC_RUNNABLE)
ffffffffc020507a:	4589                	li	a1,2
ffffffffc020507c:	679c                	ld	a5,8(a5)
        if (le != &proc_list)
ffffffffc020507e:	00c78663          	beq	a5,a2,ffffffffc020508a <schedule+0x46>
            if (proc->state == PROC_RUNNABLE)
ffffffffc0205082:	f387a683          	lw	a3,-200(a5)
ffffffffc0205086:	00b68e63          	beq	a3,a1,ffffffffc02050a2 <schedule+0x5e>
            {
                next = proc;
                break;
            }
        }
    } while (le != start);
ffffffffc020508a:	fef719e3          	bne	a4,a5,ffffffffc020507c <schedule+0x38>

    if (next == NULL)
    {
        next = idleproc;
    }
    next->runs++;
ffffffffc020508e:	451c                	lw	a5,8(a0)
ffffffffc0205090:	2785                	addiw	a5,a5,1
ffffffffc0205092:	c51c                	sw	a5,8(a0)
    proc_run(next);
ffffffffc0205094:	e5fff0ef          	jal	ra,ffffffffc0204ef2 <proc_run>
    if (flag)
ffffffffc0205098:	ec09                	bnez	s0,ffffffffc02050b2 <schedule+0x6e>
    local_intr_restore(intr_flag);
}
ffffffffc020509a:	60a2                	ld	ra,8(sp)
ffffffffc020509c:	6402                	ld	s0,0(sp)
ffffffffc020509e:	0141                	addi	sp,sp,16
ffffffffc02050a0:	8082                	ret
            struct proc_struct *proc = le2proc(le, list_link);
ffffffffc02050a2:	f3878513          	addi	a0,a5,-200
    next->runs++;
ffffffffc02050a6:	451c                	lw	a5,8(a0)
ffffffffc02050a8:	2785                	addiw	a5,a5,1
ffffffffc02050aa:	c51c                	sw	a5,8(a0)
    proc_run(next);
ffffffffc02050ac:	e47ff0ef          	jal	ra,ffffffffc0204ef2 <proc_run>
ffffffffc02050b0:	d46d                	beqz	s0,ffffffffc020509a <schedule+0x56>
}
ffffffffc02050b2:	6402                	ld	s0,0(sp)
ffffffffc02050b4:	60a2                	ld	ra,8(sp)
ffffffffc02050b6:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc02050b8:	8b7fb06f          	j	ffffffffc020096e <intr_enable>
    list_entry_t *start = (current == idleproc) ? &proc_list : &current->list_link;
ffffffffc02050bc:	000a5617          	auipc	a2,0xa5
ffffffffc02050c0:	62460613          	addi	a2,a2,1572 # ffffffffc02aa6e0 <proc_list>
ffffffffc02050c4:	8732                	mv	a4,a2
ffffffffc02050c6:	bf4d                	j	ffffffffc0205078 <schedule+0x34>
        intr_disable();
ffffffffc02050c8:	8adfb0ef          	jal	ra,ffffffffc0200974 <intr_disable>
        return 1;
ffffffffc02050cc:	4405                	li	s0,1
ffffffffc02050ce:	b759                	j	ffffffffc0205054 <schedule+0x10>

ffffffffc02050d0 <sys_getpid>:
    return do_kill((int)arg[0]);
}

static int sys_getpid(uint64_t arg[])
{
    return current->pid;
ffffffffc02050d0:	000a5797          	auipc	a5,0xa5
ffffffffc02050d4:	6887b783          	ld	a5,1672(a5) # ffffffffc02aa758 <current>
}
ffffffffc02050d8:	43c8                	lw	a0,4(a5)
ffffffffc02050da:	8082                	ret

ffffffffc02050dc <sys_pgdir>:
    cputchar((int)arg[0]);
    return 0;
}

static int sys_pgdir(uint64_t arg[])
{
ffffffffc02050dc:	1141                	addi	sp,sp,-16
ffffffffc02050de:	e406                	sd	ra,8(sp)
    print_pgdir();
ffffffffc02050e0:	dacfe0ef          	jal	ra,ffffffffc020368c <print_pgdir>
    return 0;
}
ffffffffc02050e4:	60a2                	ld	ra,8(sp)
ffffffffc02050e6:	4501                	li	a0,0
ffffffffc02050e8:	0141                	addi	sp,sp,16
ffffffffc02050ea:	8082                	ret

ffffffffc02050ec <sys_putc>:
    cputchar((int)arg[0]);
ffffffffc02050ec:	4108                	lw	a0,0(a0)
{
ffffffffc02050ee:	1141                	addi	sp,sp,-16
ffffffffc02050f0:	e406                	sd	ra,8(sp)
    cputchar((int)arg[0]);
ffffffffc02050f2:	8d8fb0ef          	jal	ra,ffffffffc02001ca <cputchar>
}
ffffffffc02050f6:	60a2                	ld	ra,8(sp)
ffffffffc02050f8:	4501                	li	a0,0
ffffffffc02050fa:	0141                	addi	sp,sp,16
ffffffffc02050fc:	8082                	ret

ffffffffc02050fe <sys_kill>:
    return do_kill((int)arg[0]);
ffffffffc02050fe:	4108                	lw	a0,0(a0)
ffffffffc0205100:	bfdff06f          	j	ffffffffc0204cfc <do_kill>

ffffffffc0205104 <sys_yield>:
    return do_yield();
ffffffffc0205104:	c77ff06f          	j	ffffffffc0204d7a <do_yield>

ffffffffc0205108 <sys_exec>:
    return do_execve((const char *)arg[0], (size_t)arg[1],
ffffffffc0205108:	6d14                	ld	a3,24(a0)
ffffffffc020510a:	6910                	ld	a2,16(a0)
ffffffffc020510c:	650c                	ld	a1,8(a0)
ffffffffc020510e:	6108                	ld	a0,0(a0)
ffffffffc0205110:	baaff06f          	j	ffffffffc02044ba <do_execve>

ffffffffc0205114 <sys_wait>:
    return do_wait((int)arg[0], (int *)arg[1]);
ffffffffc0205114:	650c                	ld	a1,8(a0)
ffffffffc0205116:	4108                	lw	a0,0(a0)
ffffffffc0205118:	ba7ff06f          	j	ffffffffc0204cbe <do_wait>

ffffffffc020511c <sys_fork>:
    struct trapframe *tf = current->tf;
ffffffffc020511c:	000a5797          	auipc	a5,0xa5
ffffffffc0205120:	63c7b783          	ld	a5,1596(a5) # ffffffffc02aa758 <current>
ffffffffc0205124:	73d0                	ld	a2,160(a5)
    return do_fork(0, stack, tf);
ffffffffc0205126:	4501                	li	a0,0
ffffffffc0205128:	6a0c                	ld	a1,16(a2)
ffffffffc020512a:	f99fe06f          	j	ffffffffc02040c2 <do_fork>

ffffffffc020512e <sys_exit>:
    return do_exit((int)arg[0]);
ffffffffc020512e:	4108                	lw	a0,0(a0)
ffffffffc0205130:	fe4ff06f          	j	ffffffffc0204914 <do_exit>

ffffffffc0205134 <syscall>:
{
ffffffffc0205134:	7139                	addi	sp,sp,-64
    struct trapframe *tf = current->tf;
ffffffffc0205136:	000a5797          	auipc	a5,0xa5
ffffffffc020513a:	6227b783          	ld	a5,1570(a5) # ffffffffc02aa758 <current>
{
ffffffffc020513e:	f822                	sd	s0,48(sp)
    struct trapframe *tf = current->tf;
ffffffffc0205140:	73c0                	ld	s0,160(a5)
{
ffffffffc0205142:	fc06                	sd	ra,56(sp)
    if (num < NUM_SYSCALLS && syscalls[num] != NULL)
ffffffffc0205144:	477d                	li	a4,31
    uint64_t arg[5] = {tf->gpr.a1, tf->gpr.a2, tf->gpr.a3, tf->gpr.a4, tf->gpr.a5};
ffffffffc0205146:	05843803          	ld	a6,88(s0)
ffffffffc020514a:	7028                	ld	a0,96(s0)
ffffffffc020514c:	742c                	ld	a1,104(s0)
ffffffffc020514e:	7830                	ld	a2,112(s0)
ffffffffc0205150:	7c34                	ld	a3,120(s0)
    uint64_t num = tf->gpr.a0;
ffffffffc0205152:	683c                	ld	a5,80(s0)
    uint64_t arg[5] = {tf->gpr.a1, tf->gpr.a2, tf->gpr.a3, tf->gpr.a4, tf->gpr.a5};
ffffffffc0205154:	e442                	sd	a6,8(sp)
ffffffffc0205156:	e82a                	sd	a0,16(sp)
ffffffffc0205158:	ec2e                	sd	a1,24(sp)
ffffffffc020515a:	f032                	sd	a2,32(sp)
ffffffffc020515c:	f436                	sd	a3,40(sp)
    if (num < NUM_SYSCALLS && syscalls[num] != NULL)
ffffffffc020515e:	02f76163          	bltu	a4,a5,ffffffffc0205180 <syscall+0x4c>
ffffffffc0205162:	078e                	slli	a5,a5,0x3
ffffffffc0205164:	00002717          	auipc	a4,0x2
ffffffffc0205168:	14470713          	addi	a4,a4,324 # ffffffffc02072a8 <syscalls>
ffffffffc020516c:	97ba                	add	a5,a5,a4
ffffffffc020516e:	639c                	ld	a5,0(a5)
ffffffffc0205170:	cb81                	beqz	a5,ffffffffc0205180 <syscall+0x4c>
        tf->gpr.a0 = syscalls[num](arg);
ffffffffc0205172:	0028                	addi	a0,sp,8
ffffffffc0205174:	9782                	jalr	a5
}
ffffffffc0205176:	70e2                	ld	ra,56(sp)
        tf->gpr.a0 = syscalls[num](arg);
ffffffffc0205178:	e828                	sd	a0,80(s0)
}
ffffffffc020517a:	7442                	ld	s0,48(sp)
ffffffffc020517c:	6121                	addi	sp,sp,64
ffffffffc020517e:	8082                	ret
        tf->gpr.a0 = -E_INVAL;
ffffffffc0205180:	57f5                	li	a5,-3
}
ffffffffc0205182:	70e2                	ld	ra,56(sp)
        tf->gpr.a0 = -E_INVAL;
ffffffffc0205184:	e83c                	sd	a5,80(s0)
}
ffffffffc0205186:	7442                	ld	s0,48(sp)
ffffffffc0205188:	6121                	addi	sp,sp,64
ffffffffc020518a:	8082                	ret

ffffffffc020518c <hash32>:
 *
 * High bits are more random, so we use them.
 * */
uint32_t
hash32(uint32_t val, unsigned int bits) {
    uint32_t hash = val * GOLDEN_RATIO_PRIME_32;
ffffffffc020518c:	9e3707b7          	lui	a5,0x9e370
ffffffffc0205190:	2785                	addiw	a5,a5,1
ffffffffc0205192:	02a7853b          	mulw	a0,a5,a0
    return (hash >> (32 - bits));
ffffffffc0205196:	02000793          	li	a5,32
ffffffffc020519a:	9f8d                	subw	a5,a5,a1
}
ffffffffc020519c:	00f5553b          	srlw	a0,a0,a5
ffffffffc02051a0:	8082                	ret

ffffffffc02051a2 <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc02051a2:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc02051a6:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc02051a8:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc02051ac:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc02051ae:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc02051b2:	f022                	sd	s0,32(sp)
ffffffffc02051b4:	ec26                	sd	s1,24(sp)
ffffffffc02051b6:	e84a                	sd	s2,16(sp)
ffffffffc02051b8:	f406                	sd	ra,40(sp)
ffffffffc02051ba:	e44e                	sd	s3,8(sp)
ffffffffc02051bc:	84aa                	mv	s1,a0
ffffffffc02051be:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc02051c0:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc02051c4:	2a01                	sext.w	s4,s4
    if (num >= base) {
ffffffffc02051c6:	03067e63          	bgeu	a2,a6,ffffffffc0205202 <printnum+0x60>
ffffffffc02051ca:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc02051cc:	00805763          	blez	s0,ffffffffc02051da <printnum+0x38>
ffffffffc02051d0:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc02051d2:	85ca                	mv	a1,s2
ffffffffc02051d4:	854e                	mv	a0,s3
ffffffffc02051d6:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc02051d8:	fc65                	bnez	s0,ffffffffc02051d0 <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02051da:	1a02                	slli	s4,s4,0x20
ffffffffc02051dc:	00002797          	auipc	a5,0x2
ffffffffc02051e0:	1cc78793          	addi	a5,a5,460 # ffffffffc02073a8 <syscalls+0x100>
ffffffffc02051e4:	020a5a13          	srli	s4,s4,0x20
ffffffffc02051e8:	9a3e                	add	s4,s4,a5
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
ffffffffc02051ea:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02051ec:	000a4503          	lbu	a0,0(s4)
}
ffffffffc02051f0:	70a2                	ld	ra,40(sp)
ffffffffc02051f2:	69a2                	ld	s3,8(sp)
ffffffffc02051f4:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc02051f6:	85ca                	mv	a1,s2
ffffffffc02051f8:	87a6                	mv	a5,s1
}
ffffffffc02051fa:	6942                	ld	s2,16(sp)
ffffffffc02051fc:	64e2                	ld	s1,24(sp)
ffffffffc02051fe:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0205200:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0205202:	03065633          	divu	a2,a2,a6
ffffffffc0205206:	8722                	mv	a4,s0
ffffffffc0205208:	f9bff0ef          	jal	ra,ffffffffc02051a2 <printnum>
ffffffffc020520c:	b7f9                	j	ffffffffc02051da <printnum+0x38>

ffffffffc020520e <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc020520e:	7119                	addi	sp,sp,-128
ffffffffc0205210:	f4a6                	sd	s1,104(sp)
ffffffffc0205212:	f0ca                	sd	s2,96(sp)
ffffffffc0205214:	ecce                	sd	s3,88(sp)
ffffffffc0205216:	e8d2                	sd	s4,80(sp)
ffffffffc0205218:	e4d6                	sd	s5,72(sp)
ffffffffc020521a:	e0da                	sd	s6,64(sp)
ffffffffc020521c:	fc5e                	sd	s7,56(sp)
ffffffffc020521e:	f06a                	sd	s10,32(sp)
ffffffffc0205220:	fc86                	sd	ra,120(sp)
ffffffffc0205222:	f8a2                	sd	s0,112(sp)
ffffffffc0205224:	f862                	sd	s8,48(sp)
ffffffffc0205226:	f466                	sd	s9,40(sp)
ffffffffc0205228:	ec6e                	sd	s11,24(sp)
ffffffffc020522a:	892a                	mv	s2,a0
ffffffffc020522c:	84ae                	mv	s1,a1
ffffffffc020522e:	8d32                	mv	s10,a2
ffffffffc0205230:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0205232:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
ffffffffc0205236:	5b7d                	li	s6,-1
ffffffffc0205238:	00002a97          	auipc	s5,0x2
ffffffffc020523c:	19ca8a93          	addi	s5,s5,412 # ffffffffc02073d4 <syscalls+0x12c>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205240:	00002b97          	auipc	s7,0x2
ffffffffc0205244:	3b0b8b93          	addi	s7,s7,944 # ffffffffc02075f0 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0205248:	000d4503          	lbu	a0,0(s10)
ffffffffc020524c:	001d0413          	addi	s0,s10,1
ffffffffc0205250:	01350a63          	beq	a0,s3,ffffffffc0205264 <vprintfmt+0x56>
            if (ch == '\0') {
ffffffffc0205254:	c121                	beqz	a0,ffffffffc0205294 <vprintfmt+0x86>
            putch(ch, putdat);
ffffffffc0205256:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0205258:	0405                	addi	s0,s0,1
            putch(ch, putdat);
ffffffffc020525a:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc020525c:	fff44503          	lbu	a0,-1(s0)
ffffffffc0205260:	ff351ae3          	bne	a0,s3,ffffffffc0205254 <vprintfmt+0x46>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205264:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
ffffffffc0205268:	02000793          	li	a5,32
        lflag = altflag = 0;
ffffffffc020526c:	4c81                	li	s9,0
ffffffffc020526e:	4881                	li	a7,0
        width = precision = -1;
ffffffffc0205270:	5c7d                	li	s8,-1
ffffffffc0205272:	5dfd                	li	s11,-1
ffffffffc0205274:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
ffffffffc0205278:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020527a:	fdd6059b          	addiw	a1,a2,-35
ffffffffc020527e:	0ff5f593          	zext.b	a1,a1
ffffffffc0205282:	00140d13          	addi	s10,s0,1
ffffffffc0205286:	04b56263          	bltu	a0,a1,ffffffffc02052ca <vprintfmt+0xbc>
ffffffffc020528a:	058a                	slli	a1,a1,0x2
ffffffffc020528c:	95d6                	add	a1,a1,s5
ffffffffc020528e:	4194                	lw	a3,0(a1)
ffffffffc0205290:	96d6                	add	a3,a3,s5
ffffffffc0205292:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0205294:	70e6                	ld	ra,120(sp)
ffffffffc0205296:	7446                	ld	s0,112(sp)
ffffffffc0205298:	74a6                	ld	s1,104(sp)
ffffffffc020529a:	7906                	ld	s2,96(sp)
ffffffffc020529c:	69e6                	ld	s3,88(sp)
ffffffffc020529e:	6a46                	ld	s4,80(sp)
ffffffffc02052a0:	6aa6                	ld	s5,72(sp)
ffffffffc02052a2:	6b06                	ld	s6,64(sp)
ffffffffc02052a4:	7be2                	ld	s7,56(sp)
ffffffffc02052a6:	7c42                	ld	s8,48(sp)
ffffffffc02052a8:	7ca2                	ld	s9,40(sp)
ffffffffc02052aa:	7d02                	ld	s10,32(sp)
ffffffffc02052ac:	6de2                	ld	s11,24(sp)
ffffffffc02052ae:	6109                	addi	sp,sp,128
ffffffffc02052b0:	8082                	ret
            padc = '0';
ffffffffc02052b2:	87b2                	mv	a5,a2
            goto reswitch;
ffffffffc02052b4:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02052b8:	846a                	mv	s0,s10
ffffffffc02052ba:	00140d13          	addi	s10,s0,1
ffffffffc02052be:	fdd6059b          	addiw	a1,a2,-35
ffffffffc02052c2:	0ff5f593          	zext.b	a1,a1
ffffffffc02052c6:	fcb572e3          	bgeu	a0,a1,ffffffffc020528a <vprintfmt+0x7c>
            putch('%', putdat);
ffffffffc02052ca:	85a6                	mv	a1,s1
ffffffffc02052cc:	02500513          	li	a0,37
ffffffffc02052d0:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc02052d2:	fff44783          	lbu	a5,-1(s0)
ffffffffc02052d6:	8d22                	mv	s10,s0
ffffffffc02052d8:	f73788e3          	beq	a5,s3,ffffffffc0205248 <vprintfmt+0x3a>
ffffffffc02052dc:	ffed4783          	lbu	a5,-2(s10)
ffffffffc02052e0:	1d7d                	addi	s10,s10,-1
ffffffffc02052e2:	ff379de3          	bne	a5,s3,ffffffffc02052dc <vprintfmt+0xce>
ffffffffc02052e6:	b78d                	j	ffffffffc0205248 <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
ffffffffc02052e8:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
ffffffffc02052ec:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02052f0:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
ffffffffc02052f2:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
ffffffffc02052f6:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc02052fa:	02d86463          	bltu	a6,a3,ffffffffc0205322 <vprintfmt+0x114>
                ch = *fmt;
ffffffffc02052fe:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0205302:	002c169b          	slliw	a3,s8,0x2
ffffffffc0205306:	0186873b          	addw	a4,a3,s8
ffffffffc020530a:	0017171b          	slliw	a4,a4,0x1
ffffffffc020530e:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
ffffffffc0205310:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc0205314:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc0205316:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
ffffffffc020531a:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc020531e:	fed870e3          	bgeu	a6,a3,ffffffffc02052fe <vprintfmt+0xf0>
            if (width < 0)
ffffffffc0205322:	f40ddce3          	bgez	s11,ffffffffc020527a <vprintfmt+0x6c>
                width = precision, precision = -1;
ffffffffc0205326:	8de2                	mv	s11,s8
ffffffffc0205328:	5c7d                	li	s8,-1
ffffffffc020532a:	bf81                	j	ffffffffc020527a <vprintfmt+0x6c>
            if (width < 0)
ffffffffc020532c:	fffdc693          	not	a3,s11
ffffffffc0205330:	96fd                	srai	a3,a3,0x3f
ffffffffc0205332:	00ddfdb3          	and	s11,s11,a3
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205336:	00144603          	lbu	a2,1(s0)
ffffffffc020533a:	2d81                	sext.w	s11,s11
ffffffffc020533c:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc020533e:	bf35                	j	ffffffffc020527a <vprintfmt+0x6c>
            precision = va_arg(ap, int);
ffffffffc0205340:	000a2c03          	lw	s8,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205344:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
ffffffffc0205348:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020534a:	846a                	mv	s0,s10
            goto process_precision;
ffffffffc020534c:	bfd9                	j	ffffffffc0205322 <vprintfmt+0x114>
    if (lflag >= 2) {
ffffffffc020534e:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205350:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0205354:	01174463          	blt	a4,a7,ffffffffc020535c <vprintfmt+0x14e>
    else if (lflag) {
ffffffffc0205358:	1a088e63          	beqz	a7,ffffffffc0205514 <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
ffffffffc020535c:	000a3603          	ld	a2,0(s4)
ffffffffc0205360:	46c1                	li	a3,16
ffffffffc0205362:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0205364:	2781                	sext.w	a5,a5
ffffffffc0205366:	876e                	mv	a4,s11
ffffffffc0205368:	85a6                	mv	a1,s1
ffffffffc020536a:	854a                	mv	a0,s2
ffffffffc020536c:	e37ff0ef          	jal	ra,ffffffffc02051a2 <printnum>
            break;
ffffffffc0205370:	bde1                	j	ffffffffc0205248 <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
ffffffffc0205372:	000a2503          	lw	a0,0(s4)
ffffffffc0205376:	85a6                	mv	a1,s1
ffffffffc0205378:	0a21                	addi	s4,s4,8
ffffffffc020537a:	9902                	jalr	s2
            break;
ffffffffc020537c:	b5f1                	j	ffffffffc0205248 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc020537e:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205380:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0205384:	01174463          	blt	a4,a7,ffffffffc020538c <vprintfmt+0x17e>
    else if (lflag) {
ffffffffc0205388:	18088163          	beqz	a7,ffffffffc020550a <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
ffffffffc020538c:	000a3603          	ld	a2,0(s4)
ffffffffc0205390:	46a9                	li	a3,10
ffffffffc0205392:	8a2e                	mv	s4,a1
ffffffffc0205394:	bfc1                	j	ffffffffc0205364 <vprintfmt+0x156>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0205396:	00144603          	lbu	a2,1(s0)
            altflag = 1;
ffffffffc020539a:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc020539c:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc020539e:	bdf1                	j	ffffffffc020527a <vprintfmt+0x6c>
            putch(ch, putdat);
ffffffffc02053a0:	85a6                	mv	a1,s1
ffffffffc02053a2:	02500513          	li	a0,37
ffffffffc02053a6:	9902                	jalr	s2
            break;
ffffffffc02053a8:	b545                	j	ffffffffc0205248 <vprintfmt+0x3a>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02053aa:	00144603          	lbu	a2,1(s0)
            lflag ++;
ffffffffc02053ae:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02053b0:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc02053b2:	b5e1                	j	ffffffffc020527a <vprintfmt+0x6c>
    if (lflag >= 2) {
ffffffffc02053b4:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc02053b6:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc02053ba:	01174463          	blt	a4,a7,ffffffffc02053c2 <vprintfmt+0x1b4>
    else if (lflag) {
ffffffffc02053be:	14088163          	beqz	a7,ffffffffc0205500 <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
ffffffffc02053c2:	000a3603          	ld	a2,0(s4)
ffffffffc02053c6:	46a1                	li	a3,8
ffffffffc02053c8:	8a2e                	mv	s4,a1
ffffffffc02053ca:	bf69                	j	ffffffffc0205364 <vprintfmt+0x156>
            putch('0', putdat);
ffffffffc02053cc:	03000513          	li	a0,48
ffffffffc02053d0:	85a6                	mv	a1,s1
ffffffffc02053d2:	e03e                	sd	a5,0(sp)
ffffffffc02053d4:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc02053d6:	85a6                	mv	a1,s1
ffffffffc02053d8:	07800513          	li	a0,120
ffffffffc02053dc:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc02053de:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc02053e0:	6782                	ld	a5,0(sp)
ffffffffc02053e2:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc02053e4:	ff8a3603          	ld	a2,-8(s4)
            goto number;
ffffffffc02053e8:	bfb5                	j	ffffffffc0205364 <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc02053ea:	000a3403          	ld	s0,0(s4)
ffffffffc02053ee:	008a0713          	addi	a4,s4,8
ffffffffc02053f2:	e03a                	sd	a4,0(sp)
ffffffffc02053f4:	14040263          	beqz	s0,ffffffffc0205538 <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
ffffffffc02053f8:	0fb05763          	blez	s11,ffffffffc02054e6 <vprintfmt+0x2d8>
ffffffffc02053fc:	02d00693          	li	a3,45
ffffffffc0205400:	0cd79163          	bne	a5,a3,ffffffffc02054c2 <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205404:	00044783          	lbu	a5,0(s0)
ffffffffc0205408:	0007851b          	sext.w	a0,a5
ffffffffc020540c:	cf85                	beqz	a5,ffffffffc0205444 <vprintfmt+0x236>
ffffffffc020540e:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205412:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205416:	000c4563          	bltz	s8,ffffffffc0205420 <vprintfmt+0x212>
ffffffffc020541a:	3c7d                	addiw	s8,s8,-1
ffffffffc020541c:	036c0263          	beq	s8,s6,ffffffffc0205440 <vprintfmt+0x232>
                    putch('?', putdat);
ffffffffc0205420:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0205422:	0e0c8e63          	beqz	s9,ffffffffc020551e <vprintfmt+0x310>
ffffffffc0205426:	3781                	addiw	a5,a5,-32
ffffffffc0205428:	0ef47b63          	bgeu	s0,a5,ffffffffc020551e <vprintfmt+0x310>
                    putch('?', putdat);
ffffffffc020542c:	03f00513          	li	a0,63
ffffffffc0205430:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0205432:	000a4783          	lbu	a5,0(s4)
ffffffffc0205436:	3dfd                	addiw	s11,s11,-1
ffffffffc0205438:	0a05                	addi	s4,s4,1
ffffffffc020543a:	0007851b          	sext.w	a0,a5
ffffffffc020543e:	ffe1                	bnez	a5,ffffffffc0205416 <vprintfmt+0x208>
            for (; width > 0; width --) {
ffffffffc0205440:	01b05963          	blez	s11,ffffffffc0205452 <vprintfmt+0x244>
ffffffffc0205444:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
ffffffffc0205446:	85a6                	mv	a1,s1
ffffffffc0205448:	02000513          	li	a0,32
ffffffffc020544c:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc020544e:	fe0d9be3          	bnez	s11,ffffffffc0205444 <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0205452:	6a02                	ld	s4,0(sp)
ffffffffc0205454:	bbd5                	j	ffffffffc0205248 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0205456:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0205458:	008a0c93          	addi	s9,s4,8
    if (lflag >= 2) {
ffffffffc020545c:	01174463          	blt	a4,a7,ffffffffc0205464 <vprintfmt+0x256>
    else if (lflag) {
ffffffffc0205460:	08088d63          	beqz	a7,ffffffffc02054fa <vprintfmt+0x2ec>
        return va_arg(*ap, long);
ffffffffc0205464:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc0205468:	0a044d63          	bltz	s0,ffffffffc0205522 <vprintfmt+0x314>
            num = getint(&ap, lflag);
ffffffffc020546c:	8622                	mv	a2,s0
ffffffffc020546e:	8a66                	mv	s4,s9
ffffffffc0205470:	46a9                	li	a3,10
ffffffffc0205472:	bdcd                	j	ffffffffc0205364 <vprintfmt+0x156>
            err = va_arg(ap, int);
ffffffffc0205474:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205478:	4761                	li	a4,24
            err = va_arg(ap, int);
ffffffffc020547a:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc020547c:	41f7d69b          	sraiw	a3,a5,0x1f
ffffffffc0205480:	8fb5                	xor	a5,a5,a3
ffffffffc0205482:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0205486:	02d74163          	blt	a4,a3,ffffffffc02054a8 <vprintfmt+0x29a>
ffffffffc020548a:	00369793          	slli	a5,a3,0x3
ffffffffc020548e:	97de                	add	a5,a5,s7
ffffffffc0205490:	639c                	ld	a5,0(a5)
ffffffffc0205492:	cb99                	beqz	a5,ffffffffc02054a8 <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
ffffffffc0205494:	86be                	mv	a3,a5
ffffffffc0205496:	00000617          	auipc	a2,0x0
ffffffffc020549a:	1f260613          	addi	a2,a2,498 # ffffffffc0205688 <etext+0x2c>
ffffffffc020549e:	85a6                	mv	a1,s1
ffffffffc02054a0:	854a                	mv	a0,s2
ffffffffc02054a2:	0ce000ef          	jal	ra,ffffffffc0205570 <printfmt>
ffffffffc02054a6:	b34d                	j	ffffffffc0205248 <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
ffffffffc02054a8:	00002617          	auipc	a2,0x2
ffffffffc02054ac:	f2060613          	addi	a2,a2,-224 # ffffffffc02073c8 <syscalls+0x120>
ffffffffc02054b0:	85a6                	mv	a1,s1
ffffffffc02054b2:	854a                	mv	a0,s2
ffffffffc02054b4:	0bc000ef          	jal	ra,ffffffffc0205570 <printfmt>
ffffffffc02054b8:	bb41                	j	ffffffffc0205248 <vprintfmt+0x3a>
                p = "(null)";
ffffffffc02054ba:	00002417          	auipc	s0,0x2
ffffffffc02054be:	f0640413          	addi	s0,s0,-250 # ffffffffc02073c0 <syscalls+0x118>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc02054c2:	85e2                	mv	a1,s8
ffffffffc02054c4:	8522                	mv	a0,s0
ffffffffc02054c6:	e43e                	sd	a5,8(sp)
ffffffffc02054c8:	0e2000ef          	jal	ra,ffffffffc02055aa <strnlen>
ffffffffc02054cc:	40ad8dbb          	subw	s11,s11,a0
ffffffffc02054d0:	01b05b63          	blez	s11,ffffffffc02054e6 <vprintfmt+0x2d8>
                    putch(padc, putdat);
ffffffffc02054d4:	67a2                	ld	a5,8(sp)
ffffffffc02054d6:	00078a1b          	sext.w	s4,a5
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc02054da:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
ffffffffc02054dc:	85a6                	mv	a1,s1
ffffffffc02054de:	8552                	mv	a0,s4
ffffffffc02054e0:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc02054e2:	fe0d9ce3          	bnez	s11,ffffffffc02054da <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc02054e6:	00044783          	lbu	a5,0(s0)
ffffffffc02054ea:	00140a13          	addi	s4,s0,1
ffffffffc02054ee:	0007851b          	sext.w	a0,a5
ffffffffc02054f2:	d3a5                	beqz	a5,ffffffffc0205452 <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc02054f4:	05e00413          	li	s0,94
ffffffffc02054f8:	bf39                	j	ffffffffc0205416 <vprintfmt+0x208>
        return va_arg(*ap, int);
ffffffffc02054fa:	000a2403          	lw	s0,0(s4)
ffffffffc02054fe:	b7ad                	j	ffffffffc0205468 <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
ffffffffc0205500:	000a6603          	lwu	a2,0(s4)
ffffffffc0205504:	46a1                	li	a3,8
ffffffffc0205506:	8a2e                	mv	s4,a1
ffffffffc0205508:	bdb1                	j	ffffffffc0205364 <vprintfmt+0x156>
ffffffffc020550a:	000a6603          	lwu	a2,0(s4)
ffffffffc020550e:	46a9                	li	a3,10
ffffffffc0205510:	8a2e                	mv	s4,a1
ffffffffc0205512:	bd89                	j	ffffffffc0205364 <vprintfmt+0x156>
ffffffffc0205514:	000a6603          	lwu	a2,0(s4)
ffffffffc0205518:	46c1                	li	a3,16
ffffffffc020551a:	8a2e                	mv	s4,a1
ffffffffc020551c:	b5a1                	j	ffffffffc0205364 <vprintfmt+0x156>
                    putch(ch, putdat);
ffffffffc020551e:	9902                	jalr	s2
ffffffffc0205520:	bf09                	j	ffffffffc0205432 <vprintfmt+0x224>
                putch('-', putdat);
ffffffffc0205522:	85a6                	mv	a1,s1
ffffffffc0205524:	02d00513          	li	a0,45
ffffffffc0205528:	e03e                	sd	a5,0(sp)
ffffffffc020552a:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc020552c:	6782                	ld	a5,0(sp)
ffffffffc020552e:	8a66                	mv	s4,s9
ffffffffc0205530:	40800633          	neg	a2,s0
ffffffffc0205534:	46a9                	li	a3,10
ffffffffc0205536:	b53d                	j	ffffffffc0205364 <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
ffffffffc0205538:	03b05163          	blez	s11,ffffffffc020555a <vprintfmt+0x34c>
ffffffffc020553c:	02d00693          	li	a3,45
ffffffffc0205540:	f6d79de3          	bne	a5,a3,ffffffffc02054ba <vprintfmt+0x2ac>
                p = "(null)";
ffffffffc0205544:	00002417          	auipc	s0,0x2
ffffffffc0205548:	e7c40413          	addi	s0,s0,-388 # ffffffffc02073c0 <syscalls+0x118>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc020554c:	02800793          	li	a5,40
ffffffffc0205550:	02800513          	li	a0,40
ffffffffc0205554:	00140a13          	addi	s4,s0,1
ffffffffc0205558:	bd6d                	j	ffffffffc0205412 <vprintfmt+0x204>
ffffffffc020555a:	00002a17          	auipc	s4,0x2
ffffffffc020555e:	e67a0a13          	addi	s4,s4,-409 # ffffffffc02073c1 <syscalls+0x119>
ffffffffc0205562:	02800513          	li	a0,40
ffffffffc0205566:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc020556a:	05e00413          	li	s0,94
ffffffffc020556e:	b565                	j	ffffffffc0205416 <vprintfmt+0x208>

ffffffffc0205570 <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0205570:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc0205572:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0205576:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0205578:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc020557a:	ec06                	sd	ra,24(sp)
ffffffffc020557c:	f83a                	sd	a4,48(sp)
ffffffffc020557e:	fc3e                	sd	a5,56(sp)
ffffffffc0205580:	e0c2                	sd	a6,64(sp)
ffffffffc0205582:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0205584:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0205586:	c89ff0ef          	jal	ra,ffffffffc020520e <vprintfmt>
}
ffffffffc020558a:	60e2                	ld	ra,24(sp)
ffffffffc020558c:	6161                	addi	sp,sp,80
ffffffffc020558e:	8082                	ret

ffffffffc0205590 <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc0205590:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc0205594:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0205596:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc0205598:	cb81                	beqz	a5,ffffffffc02055a8 <strlen+0x18>
        cnt ++;
ffffffffc020559a:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc020559c:	00a707b3          	add	a5,a4,a0
ffffffffc02055a0:	0007c783          	lbu	a5,0(a5)
ffffffffc02055a4:	fbfd                	bnez	a5,ffffffffc020559a <strlen+0xa>
ffffffffc02055a6:	8082                	ret
    }
    return cnt;
}
ffffffffc02055a8:	8082                	ret

ffffffffc02055aa <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc02055aa:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc02055ac:	e589                	bnez	a1,ffffffffc02055b6 <strnlen+0xc>
ffffffffc02055ae:	a811                	j	ffffffffc02055c2 <strnlen+0x18>
        cnt ++;
ffffffffc02055b0:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc02055b2:	00f58863          	beq	a1,a5,ffffffffc02055c2 <strnlen+0x18>
ffffffffc02055b6:	00f50733          	add	a4,a0,a5
ffffffffc02055ba:	00074703          	lbu	a4,0(a4)
ffffffffc02055be:	fb6d                	bnez	a4,ffffffffc02055b0 <strnlen+0x6>
ffffffffc02055c0:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc02055c2:	852e                	mv	a0,a1
ffffffffc02055c4:	8082                	ret

ffffffffc02055c6 <strcpy>:
char *
strcpy(char *dst, const char *src) {
#ifdef __HAVE_ARCH_STRCPY
    return __strcpy(dst, src);
#else
    char *p = dst;
ffffffffc02055c6:	87aa                	mv	a5,a0
    while ((*p ++ = *src ++) != '\0')
ffffffffc02055c8:	0005c703          	lbu	a4,0(a1)
ffffffffc02055cc:	0785                	addi	a5,a5,1
ffffffffc02055ce:	0585                	addi	a1,a1,1
ffffffffc02055d0:	fee78fa3          	sb	a4,-1(a5)
ffffffffc02055d4:	fb75                	bnez	a4,ffffffffc02055c8 <strcpy+0x2>
        /* nothing */;
    return dst;
#endif /* __HAVE_ARCH_STRCPY */
}
ffffffffc02055d6:	8082                	ret

ffffffffc02055d8 <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc02055d8:	00054783          	lbu	a5,0(a0)
        s1 ++, s2 ++;
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc02055dc:	0005c703          	lbu	a4,0(a1)
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc02055e0:	cb89                	beqz	a5,ffffffffc02055f2 <strcmp+0x1a>
        s1 ++, s2 ++;
ffffffffc02055e2:	0505                	addi	a0,a0,1
ffffffffc02055e4:	0585                	addi	a1,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc02055e6:	fee789e3          	beq	a5,a4,ffffffffc02055d8 <strcmp>
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc02055ea:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc02055ee:	9d19                	subw	a0,a0,a4
ffffffffc02055f0:	8082                	ret
ffffffffc02055f2:	4501                	li	a0,0
ffffffffc02055f4:	bfed                	j	ffffffffc02055ee <strcmp+0x16>

ffffffffc02055f6 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc02055f6:	c20d                	beqz	a2,ffffffffc0205618 <strncmp+0x22>
ffffffffc02055f8:	962e                	add	a2,a2,a1
ffffffffc02055fa:	a031                	j	ffffffffc0205606 <strncmp+0x10>
        n --, s1 ++, s2 ++;
ffffffffc02055fc:	0505                	addi	a0,a0,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc02055fe:	00e79a63          	bne	a5,a4,ffffffffc0205612 <strncmp+0x1c>
ffffffffc0205602:	00b60b63          	beq	a2,a1,ffffffffc0205618 <strncmp+0x22>
ffffffffc0205606:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc020560a:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc020560c:	fff5c703          	lbu	a4,-1(a1)
ffffffffc0205610:	f7f5                	bnez	a5,ffffffffc02055fc <strncmp+0x6>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205612:	40e7853b          	subw	a0,a5,a4
}
ffffffffc0205616:	8082                	ret
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0205618:	4501                	li	a0,0
ffffffffc020561a:	8082                	ret

ffffffffc020561c <strchr>:
 * The strchr() function returns a pointer to the first occurrence of
 * character in @s. If the value is not found, the function returns 'NULL'.
 * */
char *
strchr(const char *s, char c) {
    while (*s != '\0') {
ffffffffc020561c:	00054783          	lbu	a5,0(a0)
ffffffffc0205620:	c799                	beqz	a5,ffffffffc020562e <strchr+0x12>
        if (*s == c) {
ffffffffc0205622:	00f58763          	beq	a1,a5,ffffffffc0205630 <strchr+0x14>
    while (*s != '\0') {
ffffffffc0205626:	00154783          	lbu	a5,1(a0)
            return (char *)s;
        }
        s ++;
ffffffffc020562a:	0505                	addi	a0,a0,1
    while (*s != '\0') {
ffffffffc020562c:	fbfd                	bnez	a5,ffffffffc0205622 <strchr+0x6>
    }
    return NULL;
ffffffffc020562e:	4501                	li	a0,0
}
ffffffffc0205630:	8082                	ret

ffffffffc0205632 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc0205632:	ca01                	beqz	a2,ffffffffc0205642 <memset+0x10>
ffffffffc0205634:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc0205636:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc0205638:	0785                	addi	a5,a5,1
ffffffffc020563a:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc020563e:	fec79de3          	bne	a5,a2,ffffffffc0205638 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc0205642:	8082                	ret

ffffffffc0205644 <memcpy>:
#ifdef __HAVE_ARCH_MEMCPY
    return __memcpy(dst, src, n);
#else
    const char *s = src;
    char *d = dst;
    while (n -- > 0) {
ffffffffc0205644:	ca19                	beqz	a2,ffffffffc020565a <memcpy+0x16>
ffffffffc0205646:	962e                	add	a2,a2,a1
    char *d = dst;
ffffffffc0205648:	87aa                	mv	a5,a0
        *d ++ = *s ++;
ffffffffc020564a:	0005c703          	lbu	a4,0(a1)
ffffffffc020564e:	0585                	addi	a1,a1,1
ffffffffc0205650:	0785                	addi	a5,a5,1
ffffffffc0205652:	fee78fa3          	sb	a4,-1(a5)
    while (n -- > 0) {
ffffffffc0205656:	fec59ae3          	bne	a1,a2,ffffffffc020564a <memcpy+0x6>
    }
    return dst;
#endif /* __HAVE_ARCH_MEMCPY */
}
ffffffffc020565a:	8082                	ret
