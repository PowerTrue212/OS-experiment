#include <stdio.h>
#include <ulib.h>
#include <unistd.h>
#include <file.h>

int main(void)
{
    int fd = open("/hello", O_RDONLY);
    assert(fd >= 0);
    unsigned char *p = mmap(NULL, 4096, PROT_READ, MAP_PRIVATE, fd, 0);
    assert((intptr_t)p > 0);
    assert(close(fd) == 0);
    int pid = fork(), status = -1;
    assert(pid >= 0);
    if (!pid) {
        assert(p[0] == 0x7f && p[1] == 'E');
        assert(munmap(p, 4096) == 0);
        exit(0);
    }
    assert(waitpid(pid, &status) == 0 && status == 0);
    assert(p[2] == 'L' && p[3] == 'F');
    assert(munmap(p, 4096) == 0);
    cprintf("fdcheck pass.\n");
    return 0;
}
