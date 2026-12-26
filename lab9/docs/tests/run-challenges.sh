#!/usr/bin/env bash
set -euo pipefail
lab=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
printf 'Build and serial logs in %s\n' "$work"
cp -r "$lab/code/." "$work/"
cd "$work"
mkdir -p disk0
truncate -s 4100 disk0/mapdata
cp "$lab"/docs/tests/{mapcheck,fdcheck}.c user/
make -j6 DEFS=-DLAB9_LRU SFS_KB=1024 >build.log 2>&1
{
    sleep 3
    echo mapcheck
    sleep 2
    echo testmmap
    sleep 1
    echo fdcheck
    sleep 3
    printf '\001x'
} | timeout 20 make qemu DEFS=-DLAB9_LRU SFS_KB=1024 >map.txt 2>&1
if grep -Eqi 'kernel panic|assertion failed|writeback failed' map.txt; then exit 1; fi
grep -F 'SWAP: manager = LRU' map.txt
grep -F '[lru] victims 2,1,3' map.txt
grep -F 'check_swap() succeeded!' map.txt
grep -F 'mapcheck pass.' map.txt
grep -F 'mmaptest pass' map.txt
grep -F 'fdcheck pass.' map.txt
