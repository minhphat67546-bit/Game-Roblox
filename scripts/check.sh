#!/usr/bin/env bash
# Run from any directory. The build check leaves the place untouched.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/build.py --check
luau-compile --null src/*/*.luau tests/*.luau
luau-analyze src/shared/SlotGrid.luau src/server/Packing.luau src/client/Inspection.luau
for suite in lastcore orbit outposts inventory packing drag feedback ui field journey milestones onboarding retention robot companion persistence hour timeline windows weather soak economy; do
    lune run "tests/$suite.luau"
done
