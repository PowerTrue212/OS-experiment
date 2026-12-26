#include <ulib.h>
#include <file.h>
#include <stat.h>
#include <unistd.h>
#include <stdio.h>

static unsigned char data[9000], copy[9000];

int main(void)
{
    // 测试文件只在 QEMU 内存盘中使用。
    int fd = open("rwcase", O_RDWR | O_TRUNC);
    if (fd < 0) return 1;
    for (int i = 0; i < sizeof(data); i++) data[i] = (i * 17 + 3) % 251;
    if (write(fd, data, sizeof(data)) != sizeof(data)) return 2;
    if (seek(fd, 4093, LSEEK_SET) || write(fd, "abcdef", 6) != 6) return 3;
    for (int i = 0; i < 6; i++) data[4093 + i] = 'a' + i;
    struct stat info;
    if (fstat(fd, &info) || info.st_size != sizeof(data)) return 4;
    if (seek(fd, 0, LSEEK_SET) || read(fd, copy, sizeof(copy)) != sizeof(copy)) return 5;
    for (int i = 0; i < sizeof(copy); i++)
        if (copy[i] != data[i]) return 6;
    if (read(fd, copy, 1) != 0) return 7;
    close(fd);
    cprintf("SFS 9000 bytes, cross-block overwrite, size and EOF pass.\n");
    return 0;
}
