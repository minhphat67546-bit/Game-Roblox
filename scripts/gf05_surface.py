"""Private layout study. Python 3.10+, shapely 2.1. XZ plane, in studs."""
from pathlib import Path
import math
import json
import sys
import shapely as sh
from shapely import LineString, Polygon
from gf05_grid import parse, geometry, chains, CODES, RING, JOINS


def join(items):
    return sh.union_all(items,grid_size=.0001)


def strip(a,b,width):
    return LineString([a,b]).buffer(width/2,cap_style="flat")


def paint(points,width):
    path = LineString(points)
    half = width/2
    for side in (points,points[::-1]):
        (x,z),(u,v) = side[:2]
        d = math.dist((x,z),(u,v))
        dx,dz = (u-x)/d,(v-z)/d
        def rect(start,end,lo,hi):
            return Polygon([(x+s*dx-t*dz,z+s*dz+t*dx)
                            for s,t in [(start,lo),(end,lo),(end,hi),(start,hi)]])
        for j in range(7):
            p = (j-3)*width/8
            yield rect(12,16,p-.52,p+.52)
        yield rect(17.3,18.1,.5,half-1)
    for s in range(21,int(path.length-23),10):
        yield strip(path.interpolate(s),path.interpolate(s+4),.44)


def surfaces(parts,old,new):
    original,inner,curbs,lines,retained = [],[],[],[],[]
    for i,(k,a,b,w,_) in parts.items():
        block = strip(a,b,w)
        if k=="StopLine":
            lines.append(block)
            if i<min(RING):
                retained.append(block)
        elif k=="Sidewalk":
            curbs.append(block)
        else:
            original.append(block)
            if k=="IntersectionPad" or (k=="Road" and i<min(RING)):
                inner.append(block)
    before = join(original)
    external = []
    axes = []
    for path,w in chains(new):
        # One continuous marking sequence through each intermediate bend.
        line = LineString(path)
        external.append(line.buffer(w/2,quad_segs=8))
        retained.extend(paint(path,w))
        axes.append(line)
    outer = join(external)
    road = join(inner+[outer])
    walk = join(curbs+[outer.buffer(5,quad_segs=8)]).difference(road)
    stripes = join(retained).intersection(road)
    # Indicative outer lot boundaries only. Keep the inner square clear.
    rim = Polygon([new[i] for i in JOINS])
    margin = max(max(map(abs,parts[i][1])) for i in range(929,1007,7))+6
    lots = rim.difference(sh.box(-margin,-margin,margin,margin)).difference(
        road.union(walk).buffer(3))
    if not road.is_valid or road.geom_type!="Polygon":
        raise ValueError("Road union is disconnected")
    if road.intersection(walk).area>.001 or stripes.difference(road).area>.001:
        raise ValueError("Overlapping sidewalk or misplaced paint")
    if not all(road.covers(axis) for axis in axes):
        raise ValueError("Uncovered road centreline")
    for name,(a,b) in CODES.items():
        width = 20 if a in JOINS and b in JOINS else 18
        if not road.covers(strip(new[a],new[b],width-.01)):
            raise ValueError("Gap on "+name)
    return {"Before":[before,join(curbs).difference(before),join(lines)],
            "After":[road,walk,stripes,lots]}


def triangles(geom):
    faces = []
    for poly in sh.get_parts(geom):
        if poly.geom_type!="Polygon":
            continue
        for tri in sh.get_parts(sh.constrained_delaunay_triangles(poly)):
            faces.append(list(sh.orient_polygons(tri,exterior_cw=True).exterior.coords)[:3])
    area = sum(Polygon(t).area for t in faces)
    if abs(area-geom.area)>.001:
        raise ValueError("Triangulation does not match plan")
    return faces


if __name__=="__main__":
    parts = parse(Path(sys.argv[1]))
    plans = surfaces(parts,*geometry(parts))
    result = {key:[triangles(g) for g in layers] for key,layers in plans.items()}
    with Path(sys.argv[2]).open("x") as f:
        json.dump(result,f)
