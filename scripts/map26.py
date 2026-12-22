"""Offline survey of LastCore.rbxlx at 18984c4. Python 3.10+, stdlib only.
From repository root: python scripts/map26.py [output_directory]
No game code is executed. No files inside the place are written.
"""
import csv
import hashlib
import heapq
import itertools
import math
from pathlib import Path
import statistics
import sys
import xml.etree.ElementTree as ET

# Source locations: shared/Gear.isles and server/Loot.supplyDrop & disaster.
NAMES = ("Bệnh viện", "Cảng hàng", "Nhà kính", "Nhà máy điện", "Trạm xăng",
         "Chung cư", "Trạm sóng", "Bãi phế liệu", "Đài thiên văn", "Xưởng tinh thể",
         "Xưởng tàu", "Vườn san hô", "Đài dẫn tàu", "Trạm băng", "Trạm khí", "Lò nhiệt")
UNITS = "ABCDEFGHIJKL"
SPEEDS = (16, 25, 40)
SIZE, MID = 1024, 512


def polar(angle, radius):
    return radius * math.sin(angle), -radius * math.cos(angle)


def site(i):
    if i < 8:
        return polar((2*i+1)*math.pi/8, 188)
    j = i-8
    return polar((4*(j//2)+j%2+0.5)*math.pi/8, 433)


def index(x, z):
    return (round(z)+MID)*SIZE + round(x)+MID


def xy(i):
    return i % SIZE-MID, i // SIZE-MID


def read_parts(node, path=""):
    for child in node.findall("Item"):
        props = {v.get("name"): v for v in child.find("Properties")}
        key = path + "/" + props["Name"].text
        if "size" in props and "CFrame" in props:
            x, y, z, *r = (float(v.text) for v in props["CFrame"])
            half = [float(v.text)/2 for v in props["size"]]
            yield key, (x, y, z, r, half, "CanCollide" not in props or props["CanCollide"].text == "true")
        yield from read_parts(child, key)


def grid(parts):
    # The continuous CityDeck supports the area between raised paths.
    # Exclude the 120 stud PvP core and a 2 stud margin at the deck edge.
    open_cells = bytearray(SIZE*SIZE)
    for z in range(-500, 501):
        for x in range(-500, 501):
            if 120**2 < x*x+z*z <= 500**2:
                open_cells[index(x, z)] = 1
    blockers = {}
    for key, (x, y, z, r, half, solid) in parts:
        dy = sum(abs(r[k+3])*half[k] for k in range(3))
        if not solid or y+dy <= 1 or y-dy >= 5.5:
            continue
        # Rectangle axes projected to XZ. Curved objects use bounding boxes.
        # Test cell centres against the footprint expanded by 2 studs.
        axes = [(1, 0), (0, 1)]
        for k in range(3):
            length = math.hypot(r[k], r[6+k])
            if length > 1e-5:
                axes.append((-r[6+k]/length, r[k]/length))
        planes = [(a, b, 2+sum(abs(a*r[k]+b*r[6+k])*half[k] for k in range(3)))
                  for a, b in axes]
        w, h = planes[0][2], planes[1][2]
        for iz in range(max(-500, math.ceil(z-h)), min(500, math.floor(z+h))+1):
            for ix in range(max(-500, math.ceil(x-w)), min(500, math.floor(x+w))+1):
                if all(abs(a*(ix-x)+b*(iz-z)) <= span for a, b, span in planes):
                    cell = index(ix, iz)
                    open_cells[cell] = 0
                    blockers.setdefault(cell, key)
    return open_cells, blockers


def distances(walk, start, targets):
    # 8 neighbours. Both flanking cells must be accessible on a diagonal.
    if not walk[start]:
        raise ValueError(f"Spawn blocked: {xy(start)}")
    left = set(targets)
    cost = [math.inf]*len(walk)
    previous = bytearray(len(walk))
    cost[start] = 0
    queue = [(0, start)]
    diag = math.sqrt(2)
    steps = [(d, 1, 0, 0) for d in (1, -1, SIZE, -SIZE)]
    steps += [(a+b, diag, a, b) for a in (1, -1) for b in (SIZE, -SIZE)]
    moves = list(enumerate(steps))
    while queue and left:
        value, i = heapq.heappop(queue)
        if value > cost[i]:
            continue
        left.discard(i)
        for direction, (step, delta, side1, side2) in moves:
            j = i+step
            new = value+delta
            if new < cost[j] and walk[j] and walk[i+side1] and walk[i+side2]:
                cost[j] = new
                previous[j] = direction
                heapq.heappush(queue, (new, j))
    def trace(i):
        points = [xy(i)]
        last = None
        while i != start:
            step = steps[previous[i]][0]
            if last is not None and step != last:
                points.append(xy(i))
            i -= step
            last = step
        points.append(xy(start))
        return " / ".join(f"{x} {z}" for x, z in reversed(points))
    return cost, trace


def first_blocker(blockers, start, end):
    count = math.ceil(math.dist(start, end)*4)
    for n in range(count):
        x, z = (a+(b-a)*n/count for a, b in zip(start, end))
        if math.dist((x, z), end) <= math.sqrt(120):
            break
        if math.hypot(x, z) <= 120:
            return "PvP"
        obj = blockers.get(index(x, z))
        if obj:
            return obj
    return ""


def approach(walk, x, z):
    # Estimated root Y=3, LostPack Y=2, Salvage prompt radius=11.
    # No line-of-sight requirement in LootServer. This includes through-wall approaches.
    return [index(a, b) for a in range(round(x)-11, round(x)+12)
            for b in range(round(z)-11, round(z)+12)
            if (a-x)**2+(b-z)**2+1 <= 121 and walk[index(a, b)]]


def segment_info(walk, route):
    length = 0
    for p, q in zip(route, route[1:]):
        d = math.dist(p, q)
        count = max(1, math.ceil(d*4))
        for step in range(count+1):
            x, z = (a+(b-a)*step/count for a, b in zip(p, q))
            if not walk[index(x, z)]:
                return math.inf
        length += d
    return length


def fmt(points):
    return " / ".join(f"{x:.2f} {z:.2f}" for x, z in points)


def write(folder, name, columns, rows):
    with (folder/name).open("w", encoding="utf-8-sig", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(columns.split())
        writer.writerows(rows)


def survey():
    raw = Path("LastCore.rbxlx").read_bytes()
    if hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest() != "5baa98ab546b4c7da52b50cb55f0c7acd3e343a2":
        raise SystemExit("Expected main 18984c4 LastCore.rbxlx. Revisit geometry and site rules for other builds.")
    world = next(i for i in ET.fromstring(raw).iter("Item")
                 if i.findtext("Properties/string[@name='Name']") == "LastCore")
    parts = list(read_parts(world))
    by_path = dict(parts)
    walk, blockers = grid(parts)
    zones = [approach(walk, *site(d)) for d in range(16)]
    goals = set(itertools.chain.from_iterable(zones))
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "survey-26")
    folder.mkdir(parents=True, exist_ok=True)
    routes, drops, summary, markers = [], [], [], []
    for i, u in enumerate(UNITS):
        base = f"/02_Outposts/Base_{u}"
        market = f"/TradeStations/Market_{u}"
        gym = f"/Training/Treadmill_{u}"
        def mark(path, offset=0):
            x, y, z, r, _, _ = by_path[path]
            pos = (x+offset*r[2], z+offset*r[8])
            markers.append([u, path, round(x, 3), round(y, 3), round(z, 3), offset, *map(lambda v: round(v, 3), pos)])
            return pos
        start = mark(base+"/Landing/Spawn_"+u)
        stops = [mark(market+"/CounterSell", 5), mark(market+"/CounterUpgrade", 5),
                 mark(base+"/Shelter/Store", 6), mark(gym+"/Belt", 3)]
        screen = mark(gym+"/Dashboard")
        bx, _, bz, r, _, _ = by_path[gym+"/Belt"]
        faces_city = (r[2]*start[0]+r[8]*start[1])/math.hypot(*start)
        dashboard_ahead = (bx-screen[0])*r[2]+(bz-screen[1])*r[8] > 0
        # Main centreline from studio_exits. Model a closure of the final
        # spoke only: keep the fork, detour to an adjacent spoke at r=253.
        gate = i if i < 8 else 2*(i-8)
        angle = gate*math.pi/4
        def ring(j):
            return polar(angle+j*math.pi/32, 253)
        entry = 0 if i < 8 else 3
        main = [start]+[ring(j) for j in range(entry, -1, -1)]+[polar(angle, 127)]
        choices = []
        for sign in (-1, 1):
            alt = [start]+[ring(j) for j in range(entry, sign*8+sign, sign)]
            alt.append(polar(angle+sign*math.pi/4, 127))
            choices.append((round(segment_info(walk, alt), 6), (gate+sign)%8, alt))
        length, other, alt = min(choices)
        m = segment_info(walk, main)
        returns = [segment_info(walk, [start, p]) for p in stops]
        routes.append([u, UNITS[gate], round(m, 2), UNITS[other], round(length, 2),
                       *[round(d, 2) for d in returns], round(faces_city, 3), dashboard_ahead,
                       fmt(main), fmt(alt)])
        cost, trace = distances(walk, index(*start), goals)
        times = []
        for d, cells in enumerate(zones):
            if not cells or not math.isfinite(min(cost[j] for j in cells)):
                raise ValueError(f"No approach from {u} to district {d+1}")
            target = min(cells, key=cost.__getitem__)
            value = cost[target]
            times.append(value)
            drops.append([u, d+1, NAMES[d], *[round(q, 3) for q in site(d)], *xy(target),
                          round(value, 2), *[round(value/s, 3) for s in SPEEDS], 0.15,
                          first_blocker(blockers, start, site(d)), trace(target)])
        event = statistics.mean(min(group) for group in itertools.combinations(times, 3))
        summary.append([u, times.index(min(times))+1,
                        *[round(n, 2) for n in (min(times), statistics.mean(times), max(times), event)]])
        print(u, routes[-1][1:11], summary[-1][1:], flush=True)
    write(folder, "routes.csv", "base main_spoke main_stud alt_spoke alt_stud sell_stud upgrade_stud store_stud belt_stud inward_dot dashboard_ahead main_xz alt_xz", routes)
    write(folder, "markers.csv", "base path x y z local_z approach_x approach_z", markers)
    write(folder, "supplies.csv", "base district name site_x site_z access_x access_z stud sec16 sec25 sec40 hold_sec first_direct_blocker route_xz", drops)
    write(folder, "summary.csv", "base nearest_district nearest_stud mean16_stud max_stud mean560_min_stud", summary)


if __name__ == "__main__":
    survey()

