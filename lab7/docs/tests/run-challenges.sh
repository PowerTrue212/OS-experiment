#!/usr/bin/env bash
set -euo pipefail
lab=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
printf 'Build and serial logs in %s\n' "$work"
cp -r "$lab/code/." "$work/"
cd "$work"
for i in 0 1 2 3; do
    # Only this file depends on LAB7_CASE.
    touch kern/sync/check_extra.c
    make -j6 DEFS="-DLAB7_CASE=$i" > "build$i.log" 2>&1
    log="case$i.txt"
    timeout 8 qemu-system-riscv64 -machine virt -nographic -bios default \
        -device loader,file=bin/ucore.img,addr=0x80200000 \
        -serial file:"$log" -monitor none -no-reboot || test "$?" = 124
    if grep -Eqi 'kernel panic|assertion failed' "$log"; then exit 1; fi
    case $i in
        0) grep -F '[lock] contention and handoff OK' "$log"
           grep -F '[rcu] old readers=2, new value=20, reclaimed=0' "$log"
           grep -F '[rcu] old readers=1, reclaimed=0' "$log"
           grep -F '[rcu] old readers=0, reclaimed=1, epoch reuse OK' "$log" ;;
        1) grep -F '[lock] wait cycle' "$log"
           test "$(grep -c 'waits for' "$log")" -eq 2 ;;
        2) grep -F '[lock] recursive acquire' "$log" ;;
        3) grep -F '[lock] concurrent entry' "$log" ;;
    esac
    if [ "$i" -gt 0 ]; then
        grep -F 'Welcome to the kernel debug monitor!!' "$log"
        grep -q 'K> ' "$log"
    fi
done
