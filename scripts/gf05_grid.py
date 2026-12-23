"""Private GF05 reference -> survey, road graph and comparable routes.
This adapter is for GF05-local-f01f835 ONLY. Never use its row IDs on Team Create.
Python 3.10+; reads no place file. Keep generated files outside the repository.
"""
import csv
import heapq
import itertools
import math
from collections import Counter, defaultdict
from pathlib import Path
import sys

from gf05_roads import LINKS, read_survey

REFERENCE = "GF05-local-f01f835"
# GridRoads export, not contiguous Part indices. An outer node is the intersection
# of two ring axes, NOT the centre of the little bridge between trimmed solids.
RING = [1313, 1334, 1345, 1356, 1377, 1399, 1420, 1431, 1442, 1463,
        1485, 1506, 1517, 1528, 1549, 1571, 1592, 1603, 1614, 1635]
JOINS = [97, 99, 101, 103, 105, 107, 109, 111, 113, 115,
         117, 119, 121, 123, 125, 127, 129, 131, 133, 135]
# Original intersection pad (or spoke apron), bend and outer node.
SPOKES = [(26,None,135), (29,None,97), (68,None,105), (71,None,107),
          (47,None,115), (44,None,117), (53,None,125), (50,None,127),
          (1,137,133), (20,139,99), (20,141,103), (24,143,109),
          (24,145,113), (5,147,119), (5,149,123), (1,151,129)]
CODES = {"01A": (1,129), "01B": (129,131), "02": (20,99), "03": (20,103),
         "04A": (103,105), "04B": (68,105), "05": (105,107), "06": (24,109),
         "07": (24,113), "08": (5,119), "09A": (123,149), "09B": (149,5)}
ACCESS = range(929, 1007, 7)
CORE = [1030, 1057, 1084, 1111]


def save(path, header, data):
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(header.split())
        writer.writerows(data)


def parse(path):
    with path.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    if len(rows) != 532 or {r["source"] for r in rows} != {REFERENCE}:
        raise ValueError("Requires the complete local f01f835 GridRoads export")
    parts = {}
    for row in rows:
        i = int(row["index_1based"])
        if i in parts:
            raise ValueError(f"Repeated reference {i}")
        def point(key):
            return tuple(float(row[key+c]) for c in ("X","Z"))
        a,b = point("localZminus_"), point("localZplus_")
        width = float(row["sizeX"])
        if not all(map(math.isfinite, (*a,*b,width))) or width <= 0 or math.dist(a,b)<.001:
            raise ValueError(f"Bad geometry at reference {i}")
        parts[i] = (row["kind"], a, b, width, (float(row["cx"]),float(row["cz"])))
    if Counter(v[0] for v in parts.values()) != dict(Road=176, StopLine=184,
            SpokeApron=24, Sidewalk=32, BendPad=12, IntersectionPad=88, JunctionPad=16):
        raise ValueError("Unexpected GF05 layout")
    return parts


def intersect(one, two):
    (x,z),(u,v) = one
    (p,q),(r,s) = two
    cross = (u-x)*(s-q) - (v-z)*(r-p)
    if abs(cross)<1e-6:
        raise ValueError("Parallel axes cannot define a junction")
    t = ((p-x)*(s-q)-(q-z)*(r-p))/cross
    return (x+(u-x)*t, z+(v-z)*t)


def geometry(parts):
    nodes = {i:r[4] for i,r in parts.items() if r[0] in ("IntersectionPad","BendPad")}
    for j,n in enumerate(JOINS):
        nodes[n] = intersect(parts[RING[j-1]][1:3], parts[RING[j]][1:3])
        if math.dist(nodes[n], parts[n][4]) > 1:
            raise ValueError(f"Check junction {n} against export")
    for start, bend, end in SPOKES:
        if bend is None:
            nodes[start] = tuple(round(k,3) for k in parts[start][1])
    revised = dict(nodes)
    # Continue the inner grid tangent to a point on the existing rim.
    # Preserve unmarked branches. Retain the split for the pink approach.
    for start,bend,end in SPOKES:
        if end not in {129,99,103,105,109,113,119,123}:
            continue
        x,z = nodes[start]
        ex,ez = nodes[end]
        tangent = (x+1,z) if abs(ex-x)>abs(ez-z) else (x,z+1)
        j = JOINS.index(end)
        options = []
        for neighbour in (JOINS[j-1], JOINS[(j+1)%len(JOINS)]):
            p = intersect(((x,z),tangent), (nodes[end], nodes[neighbour]))
            if math.dist(p,nodes[neighbour]) <= math.dist(nodes[end], nodes[neighbour])+.001:
                options.append(p)
        revised[end] = min(options,key=lambda p: math.dist(p,nodes[end]))
        if bend:
            revised[bend] = (nodes[bend][0], z) if tangent[0]!=x else (x,nodes[bend][1])
    return nodes, revised


def chains(nodes):
    for i,n in enumerate(JOINS):
        yield [nodes[n],nodes[JOINS[(i+1)%len(JOINS)]]],20
    for a,b,c in SPOKES:
        yield [nodes[i] for i in (a,b,c) if i is not None],18


def measure(folder, original, revised):
    changes, table = [], []
    for code,(a,b) in CODES.items():
        w = 20 if a in JOINS and b in JOINS else 18
        x,z = revised[a]
        u,v = revised[b]
        first, last = (0 if a==149 else 12), (0 if b==149 else 12)
        table.append([code,round(x,5),.36,round(z,5),round(u,5),.36,round(v,5),
                      w,5,first,last,int(bool(first)),int(bool(last)),REFERENCE+"-proposal"])
        changes.append([code,*LINKS[code],a,b,
                        *[round(k,4) for p in (original[a],original[b],revised[a],revised[b]) for k in p],
                        round(math.dist(original[a],revised[a]),3),
                        round(math.dist(original[b],revised[b]),3)])
    path = folder/"GF05-proposed.csv"
    save(path, "id ax ay az bx by bz width walkway trim_a trim_b cross_a cross_b revision", table)
    read_survey(path)
    save(folder/"nodes.csv","id nodeA nodeB refA refB oldAX oldAZ oldBX oldBZ newAX newAZ newBX newBZ moveA moveB",changes)

def network(parts, nodes):
    graph = defaultdict(dict)
    def edge(a,b):
        if a == b:
            raise ValueError("Collapsed road")
        graph[a][b] = graph[b][a] = math.dist(a,b)

    def snap(a,other):
        x,z = a
        candidates = [p for p in nodes.values() if math.dist(p,a)<=11.01 and
                      (p[0]==x==other[0] or p[1]==z==other[1]) and
                      math.dist(p,other)>=math.dist(a,other)]
        return min(candidates,key=lambda p: math.dist(a,p),default=a)

    for i,(kind,a,b,_,_) in parts.items():
        if kind=="Road" and i<min(RING):
            edge(snap(a,b),snap(b,a))
    for path,_ in chains(nodes):
        for a,b in itertools.pairwise(path):
            edge(a,b)
    expected = {parts[i][1] for i in ACCESS} | {parts[i][2] for i in CORE}
    if {p for p in graph if len(graph[p])==1} != expected:
        raise ValueError("Unexpected open road end")
    return graph


def shortest(graph, start, target, blocked=None):
    queue = [(0,start)]
    prev = {start:None}
    dist = {start:0}
    while queue:
        cost,p = heapq.heappop(queue)
        if cost > dist[p]:
            continue
        if p == target:
            route = []
            while p is not None:
                route.append(p)
                p = prev[p]
            return cost,route[::-1]
        for q,step in graph[p].items():
            if frozenset((p,q))==blocked:
                continue
            if cost+step < dist.get(q,math.inf):
                dist[q] = cost+step
                prev[q] = p
                heapq.heappush(queue,(cost+step,q))
    return math.inf,[]


def survey(folder, parts, plans, mapping=None):
    portals = {f"P{i:02}":parts[r][1] for i,r in enumerate(ACCESS,1)}
    labels = {}
    if mapping:
        with mapping.open(encoding="utf-8-sig") as f:
            rows = list(csv.DictReader(f))
        labels = {r["portal"]:r["base"] for r in rows}
        if (len(rows)!=12 or labels.keys()!=portals.keys() or
                set(labels.values())!=set("ABCDEFGHIJKL") or
                any(r["source"]!=REFERENCE for r in rows)):
            raise ValueError("Expected verified A-L to P01-P12 bijection on same build")
    save(folder/"portals.csv","source portal x z base",
         ([REFERENCE,p,*a,labels.get(p,"")] for p,a in portals.items()))
    data,groups = [],defaultdict(list)
    def fmt(p):
        return "/".join(f"{v:.3f}" for v in p)
    for stage,nodes in plans.items():
        graph = network(parts,nodes)
        for side,i in zip("NESW",CORE):
            end = parts[i][2]
            for portal,a in portals.items():
                # Reflect across the target axis. Compare only symmetric starts.
                x,z = a
                pair = (abs(x),z) if side in "NS" else (abs(z),x)
                d,path = shortest(graph,a,end)
                if len(path)<3:
                    raise ValueError(f"Disconnected {portal} to {side}")
                if shortest(graph,a,end,frozenset(path[:2]))[1]:
                    raise ValueError("Expected a single access stub")
                cut = path[1:3]
                alt,detour = shortest(graph,a,end,frozenset(cut))
                if not detour:
                    raise ValueError(f"Missing fallback {portal} to {side}")
                for variant,length,route in [("main",d,path),("detour",alt,detour)]:
                    groups[stage,side,variant,pair].append((portal,length))
                    for speed in (16,25,40):
                        data.append([stage,side,fmt(end),portal,labels.get(portal,""),variant,
                            " ".join(map(fmt,cut)) if variant=="detour" else "",
                            "unreachable",round(length,3),speed,round(length/speed,4),"",
                            round((length/d-1)*100,2),int(length>d*1.10),
                            " ".join(map(fmt,route))])
    save(folder/"routes.csv","plan target targetXZ portal base route blockedXZ stub_blocked studs speed travel_s wait_s extra_pct above10 pathXZ",data)
    stats = []
    for (stage,side,variant,pair),items in groups.items():
        lo,hi = min(v for _,v in items), max(v for _,v in items)
        stats.append([stage,side,variant,fmt(pair)," ".join(k for k,_ in items),
                      round(lo,3),round(hi,3),
                      round(100*(hi/lo-1),2) if len(items)>1 else "",
                      ("review" if hi>1.10*lo else "ok") if len(items)>1 else "single"])
    save(folder/"groups.csv","plan target route absLateral_signedAxis portals min max spread_pct status",stats)


if __name__=="__main__":
    if len(sys.argv) not in (3,4):
        sys.exit("gf05_grid.py GridRoads.csv NEW_PRIVATE_DIRECTORY [verified-portals.csv]")
    parts = parse(Path(sys.argv[1]))
    original, revised = geometry(parts)
    folder = Path(sys.argv[2])
    folder.mkdir(parents=True,exist_ok=False)
    measure(folder,original,revised)
    survey(folder,parts,{"reference":original,"proposal":revised},
           Path(sys.argv[3]) if len(sys.argv)==4 else None)
