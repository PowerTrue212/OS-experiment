// lab9 challenge2 tests 2511794
#include <stdio.h>
#include <ulib.h>
#include <unistd.h>
#include <stat.h>
#include <file.h>

#define P 4096
#define RW (PROT_READ | PROT_WRITE)
static void join(int pid)
{
    int status = -1;
    assert(pid > 0 && waitpid(pid, &status) == 0 && status == 0);
}

static int byte_at(int fd, int pos)
{
    unsigned char c;
    assert(seek(fd, pos, LSEEK_SET) == 0);
    assert(read(fd, &c, 1) == 1);
    return c;
}

int main(void)
{
    int fd = open("/mapdata", O_RDWR);
    int ro = open("/mapdata", O_RDONLY);
    assert(fd >= 0 && ro >= 0);
    assert(mmap(NULL, P, RW, MAP_SHARED, ro, 0) == MAP_FAILED);
    assert(mmap(NULL, P, RW, MAP_SHARED | MAP_PRIVATE, fd, 0) == MAP_FAILED);
    assert(seek(fd, P, LSEEK_SET) == 0 && write(fd, "abcd", 4) == 4);
    volatile char *s = mmap(NULL, P, RW, MAP_SHARED, fd, P);
    volatile char *p = mmap(NULL, P, RW, MAP_PRIVATE, ro, P);
    volatile char *anon = mmap(NULL, P, RW, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    assert((intptr_t)s > 0 && (intptr_t)p > 0 && (intptr_t)anon > 0);
    assert(s[0] == 'a' && p[0] == 'a');
    p[0] = 'X';
    assert(s[0] == 'a' && byte_at(fd, P) == 'a');
    s[0] = 'Y';
    assert(p[0] == 'X');
    cprintf("[map] private COW and read-only fd checks OK\n");
    int pid = fork();
    if (!pid) {
        int other = open("/mapdata", O_RDWR);
        assert(other >= 0);
        volatile char *alias = mmap(NULL, 2 * P, RW, MAP_SHARED, other, 0);
        assert((intptr_t)alias > 0 && close(other) == 0);
        assert(alias[P] == 'Y' && p[0] == 'X');
        alias[P + 1] = 'Z';
        assert(s[1] == 'Z');
        p[0] = 'Q';
        anon[0] = 42;
        assert(munmap((void *)alias, 2 * P) == 0);
        s[2] = 'W'; // implicit exit must write this byte
        exit(0);
    }
    join(pid);
    assert(s[1] == 'Z' && s[2] == 'W' && p[0] == 'X' && anon[0] == 42);
    assert(byte_at(fd, P + 1) == 'Z' && byte_at(fd, P + 2) == 'W');
    cprintf("[map] independent aliases, fork, exit writeback and anonymous sharing OK\n");
    s[3] = 'K';
    assert(munmap((void *)s, P) == 0);
    assert(munmap((void *)p, P) == 0 && munmap((void *)anon, P) == 0);
    assert(byte_at(fd, P) == 'Y' && byte_at(fd, P + 3) == 'K');
    struct stat st;
    assert(fstat(fd, &st) == 0 && st.st_size == P + 4);
    for (int i = 0; i < 32; i++) {
        volatile char *copy = mmap(NULL, P, RW, MAP_PRIVATE, ro, P);
        assert((intptr_t)copy > 0);
        copy[0] = 'T';
        assert(copy[0] == 'T' && munmap((void *)copy, P) == 0);
    }
    assert(byte_at(fd, P) == 'Y');
    assert(close(fd) == 0 && close(ro) == 0);
    cprintf("[map] explicit writeback, EOF and 32 private first-write cycles OK\n");
    cprintf("mapcheck pass.\n");
    return 0;
}
