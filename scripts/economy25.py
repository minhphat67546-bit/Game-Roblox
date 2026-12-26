"""Run from the repo root with Lune and the TODO's three historical commits."""
import csv
from concurrent.futures import ThreadPoolExecutor
import io
from pathlib import Path
import subprocess
import sys
import tempfile


def simulate(root, mode):
    log = subprocess.check_output(
        ["lune", "run", "tests/economy.luau", "8311", "250", mode],
        cwd=root, encoding="utf-8"
    )
    rows = list(csv.DictReader(io.StringIO(log[log.index("seed,runs,"):])))
    keys = {(r["route"], int(r["players"]), r["mode"]) for r in rows}
    assert len(rows) == 18 and keys == {
        (route, size, movement) for route in ("Outer", "Inner", "Core")
        for size in (2, 4, 8) for movement in ("walk", "sprint")
    }
    for r in rows:
        assert int(r["trips"]) == 250 * int(r["players"])
        assert int(r["blocked"]) == int(r["capacity"]) + int(r["shape"])
        assert int(r["p10"]) <= int(r["median"]) <= int(r["p90"])
        assert r["auto_pack"] == str(mode == "paired").lower()
    for walk, sprint in zip(rows[::2], rows[1::2]):
        assert (walk["route"], walk["players"]) == (sprint["route"], sprint["players"])
        assert float(sprint["active_s"]) < float(walk["active_s"])
    return rows


def historical(ref):
    # Keep the map, loot logic and server harness of each original snapshot.
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for path in ("LastCore.rbxlx", "tests/server.luau", "tests/economy.luau",
                     "tests/economyMotion.luau", "src/shared/Field.luau", "src/client/Movement.luau"):
            target = root / path
            target.parent.mkdir(parents=True, exist_ok=True)
            if path in ("LastCore.rbxlx", "tests/server.luau"):
                target.write_bytes(subprocess.check_output(["git", "show", f"{ref}:{path}"]))
            else:
                target.write_bytes(Path(path).read_bytes())
        return simulate(root, "paired")


if __name__ == "__main__":
    results = []
    with ThreadPoolExecutor(max_workers=3) as pool:
        jobs = [(ref, pool.submit(historical, ref)) for ref in ("f8921f2", "1b2e035", "1b1f045")]
        jobs.extend(("current", pool.submit(simulate, ".", mode)) for mode in ("paired", "manual"))
        for ref, job in jobs:
            results.extend(dict(version=ref, **r) for r in job.result())
    with open(sys.argv[1], "w", encoding="utf-8", newline="") as out:
        writer = csv.DictWriter(out, fieldnames=results[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(results)
    print(len(results), "rows,", sum(int(r["trips"]) for r in results), "player trips")
