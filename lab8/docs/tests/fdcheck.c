#include <stdio.h>
#include <ulib.h>
#include <unistd.h>
#include <file.h>

int main(void)
{
    int fd = open("/hello", O_RDONLY);
    assert(fd >= 0);
    int pid = fork(), status = -1;
    assert(pid >= 0);
    if (!pid) {
        unsigned char header[4];
        assert(read(fd, header, 4) == 4);
        assert(header[0] == 0x7f && header[1] == 'E');
        assert(close(fd) == 0);
        exit(0);
    }
    assert(waitpid(pid, &status) == 0 && status == 0);
    assert(close(fd) == 0);
    cprintf("fdcheck pass.\n");
    return 0;
}
