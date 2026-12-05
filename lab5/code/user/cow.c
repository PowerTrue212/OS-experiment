#include <error.h>
#include <stdio.h>
#include <ulib.h>

#define TEST_PAGE_SIZE 4096

static volatile int parent_data __attribute__((aligned(TEST_PAGE_SIZE))) = 10;
static volatile int child_data __attribute__((aligned(TEST_PAGE_SIZE))) = 20;
static volatile int wait_code __attribute__((aligned(TEST_PAGE_SIZE))) = -1;
static const int read_only __attribute__((section(".rodata"))) = 40;

int main(void)
{
    int child = fork();
    assert(child >= 0);
    if (child == 0)
    {
        assert(parent_data == 10);
        child_data = 21;

        int grandchild = fork();
        assert(grandchild >= 0);
        if (grandchild == 0)
        {
            assert(parent_data == 10 && child_data == 21);
            child_data = 22;
            exit(22);
        }
        assert(waitpid(grandchild, (int *)&wait_code) == 0 && wait_code == 22);
        assert(parent_data == 10 && child_data == 21);
        exit(21);
    }

    parent_data = 11;
    assert(waitpid(child, (int *)&wait_code) == 0 && wait_code == 21);
    assert(parent_data == 11 && child_data == 20);
    cprintf("cow isolation pass.\n");

    int observer = fork();
    assert(observer >= 0);
    if (observer == 0)
    {
        for (;;)
        {
            assert(wait_code == 21);
            yield();
        }
    }

    int writer = fork();
    assert(writer >= 0);
    if (writer == 0)
    {
        // Check the hardware permission on this user read-only mapping.
        asm volatile("sw zero, 0(%0)" : : "r"(&read_only) : "memory");
        exit(0);
    }
    assert(waitpid(writer, (int *)&read_only) == -E_INVAL);
    assert(waitpid(writer, (int *)&wait_code) == 0 && wait_code == -E_KILLED);
    // Schedule the observer after the writeback, then collect its status.
    yield();
    assert(kill(observer) == 0);
    int observer_code;
    assert(waitpid(observer, &observer_code) == 0 && observer_code == -E_KILLED);
    assert(*(const volatile int *)&read_only == 40);
    cprintf("cow read-only and wait writeback pass.\n");
    cprintf("cow pass.\n");
    return 0;
}
