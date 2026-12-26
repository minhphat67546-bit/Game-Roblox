#!/usr/bin/env bash
# Run from any directory. The build check leaves the place untouched.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tests/test_ui_contract.py
python3 scripts/check_ui_contract.py --place LastCore.rbxlx
python3 scripts/build.py --check
python3 tests/routes.py
luau-compile --null src/*/*.luau tests/*.luau
luau-analyze src/shared/SlotGrid.luau src/server/Packing.luau src/client/Inspection.luau
for suite in lastcore swords districts orbit outposts isles training base12 baseAppearance tactical inventory packing drag feedback thumbnail ui field step1 journey persistence hour timeline soak economy supplyTiers weaponReady spawnAccess supplyValue combatClips combatNetwork; do
    lune run "tests/$suite.luau"
done
