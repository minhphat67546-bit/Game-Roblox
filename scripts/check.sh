#!/usr/bin/env bash
# Run from any directory. The build check leaves the place untouched.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/build.py --check
luau-compile --null src/*/*.luau tests/*.luau
luau-analyze src/shared/SlotGrid.luau src/server/Packing.luau src/client/Inspection.luau
for suite in lastcore swords districts orbit outposts inventory packing drag feedback ui field journey persistence hour timeline circuit firsttrip soak economy routes; do
    lune run "tests/$suite.luau"
done
