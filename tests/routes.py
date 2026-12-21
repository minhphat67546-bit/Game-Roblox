"""Check the BUILT place, independent of the generators. Run from project root."""
from math import ceil, cos, hypot, pi, sin
from xml.etree import ElementTree as ET


def prop(obj, name):
    return obj.find(f"Properties/*[@name='{name}']")


def name(obj):
    return prop(obj, "Name").text


def walk(parent, path=""):
    for node in parent.findall("Item"):
        key = path + "/" + name(node)
        yield node, key
        yield from walk(node, key)


def values(obj, key):
    return [float(v.text) for v in prop(obj, key)]


class Box:
    def __init__(self, obj, path):
        self.obj, self.path = obj, path
        self.x, self.y, self.z, *r = values(obj, "CFrame")
        self.w, self.h, self.d = values(obj, "size")
        self.r = r
        self.axes = [(r[k], r[k+6], size/2) for k, size in enumerate((self.w, self.h, self.d))]
        dy = sum(abs(r[k+3])*a[2] for k, a in enumerate(self.axes))
        self.bottom, self.top = self.y-dy, self.y+dy
        self.solid = obj.findtext("Properties/*[@name='CanCollide']", "true") == "true"

    def overlaps(self, x, z, u, v, width, length):
        # Separating axes of an upright sweep and projected part, including
        # sloped parts. Circumscribe curved obstacles conservatively.
        dx, dz = self.x-x, self.z-z
        axes = [(u, v), (-v, u)]
        axes.extend((-b, a) for a, b, _ in self.axes if abs(a)+abs(b)>.00001)
        for a, b in axes:
            span = abs(a*u+b*v)*length/2 + abs(b*u-a*v)*width/2
            if abs(a*dx+b*dz) > span+sum(abs(a*i+b*j)*h for i,j,h in self.axes):
                return False
        return True

    def supports(self, x, z):
        return all(abs((x-self.x)*a+(z-self.z)*b)<=h+.001 for a,b,h in self.axes)


root = ET.parse("LastCore.rbxlx")
world = next(o for o in root.iter("Item") if name(o)=="LastCore")
parts = [Box(o,p) for o,p in walk(world) if prop(o,"size") is not None and prop(o,"CFrame") is not None]
by_path = {p.path:p for p in parts}
obstacles = [p for p in parts if p.solid and p.top>1 and p.bottom<5.5]
floors = [p for p in parts if p.solid and .29<p.top<1 and abs(p.r[4])>.99999
          and (p.obj.get("class")=="SpawnLocation" or name(p.obj) in ("Road","Path","Border","Asphalt"))]


def segment(key, a, b, doorway=False):
    x,z = a
    dx,dz = b[0]-x,b[1]-z
    length = hypot(dx,dz)
    u,v = dx/length,dz/length
    # Conservative 16-wide clearance, 4.5 high, with a 1 stud end cap.
    # Independently require 10 studs of continuous solid paving.
    def crosses(part):
        return part.overlaps(x+dx/2,z+dz/2,u,v,16,length+2)
    for part in obstacles:
        assert not crosses(part), (key, a, b, part.path)
    if doorway:
        # From the shelter threshold onto the round pier and spawn pad.
        pier = by_path["/02_Outposts/Base_"+key+"/Pier/Deck"]
        assert pier.solid and pier.top>=.1 and prop(pier.obj,"shape").text=="2"
        for end in (a,b):
            assert hypot(end[0]-pier.x,end[1]-pier.z)+5<min(pier.h,pier.d)/2
        return
    deck = [p for p in floors if crosses(p)]
    for offset in range(-5,6):
        last = None
        for step in range(ceil(length*2)+1):
            t = step/ceil(length*2)
            px,pz = x+dx*t-offset*v,z+dz*t+offset*u
            y = max((p.top for p in deck if p.supports(px,pz)),default=None)
            assert y is not None and (last is None or abs(y-last)<.3), (key,px,pz,last,y)
            last = y
    return u,v


def point(angle, radius):
    return sin(angle)*radius,-cos(angle)*radius


def check_route(unit, angle, fork):
    home = "/02_Outposts/Base_"+unit
    spawn = by_path[home+"/Landing/Spawn_"+unit]
    route = [(spawn.x,spawn.z)]
    trim = by_path[home+"/Shelter/Trim"]
    segment(unit,(trim.x+8*trim.r[2],trim.z+8*trim.r[8]),route[0],doorway=True)
    if fork:
        for i in (3,2,1,0):
            route.append(point(angle+i*pi/32,253))
    route.append(point(angle,127))
    for n,(a,b) in enumerate(zip(route,route[1:])):
        u,v = segment(unit,a,b)
        if n==0:
            assert -spawn.r[2]*u-spawn.r[8]*v>.99999
            for p in parts:
                if p.path==home+"/Landing/Line" or p.path==home+"/Pier/Path":
                    assert p.r[2]*u+p.r[8]*v>.99999
        if fork and n in (1,4):
            junction = f"/09_ArkCity/Junction_{unit}_{4-n}/Turn"
            marks = [p for p in parts if p.path==junction]
            assert len(marks)==2
            for p in marks:
                side = (p.x-a[0])*v-(p.z-a[1])*u
                assert abs(abs(side)-1.92)<.01 and side*(p.r[0]*u+p.r[6]*v)<-.9
        if fork and n<4:
            prefix = "Exit_"+unit if n==0 else f"Bypass_{unit}_{4-n}"
            marks = [p for p in parts if p.path=="/09_ArkCity/"+prefix+"/Chevron"]
            assert len(marks)==(6 if n==0 else 2)
            for p in marks:
                side = (p.x-a[0])*v-(p.z-a[1])*u
                assert abs(abs(side)-1.92)<.01 and side*(p.r[0]*u+p.r[6]*v)<-.9
    machine = "/Training/Treadmill_"+unit
    belt,screen = by_path[machine+"/Belt"],by_path[machine+"/Dashboard"]
    assert (screen.x-belt.x)*spawn.x+(screen.z-belt.z)*spawn.z<-900
    assert -belt.r[2]*(screen.x-belt.x)-belt.r[8]*(screen.z-belt.z)>3
    print(unit," -> ".join(f"({x:.3f}, {z:.3f})" for x,z in route))


for i,unit in enumerate("ABCDEFGH"):
    check_route(unit,i*pi/4,False)
for i,unit in enumerate("IJKL"):
    check_route(unit,i*pi/2,True)


def check_signs():
    texts = []
    for panel in parts:
        gui = panel.obj.find("Item[@class='SurfaceGui']")
        if gui is None:
            continue
        title = gui.find("Item[@class='TextLabel']")
        text = prop(title,"Text").text
        texts.append(text)
        assert text.strip() and not any(c.isdigit() for c in text), text
        assert prop(gui,"Face").text=="2" and abs(panel.r[4]-1)<.0001
        assert prop(title,"TextScaled").text=="true"
        assert values(title,"Position")==[.06,0,.1,0] and values(title,"Size")==[.88,0,.8,0]
        u,v = panel.r[2],panel.r[8]
        distance = panel.d/2+.7
        for other in parts:
            if other is panel or abs(other.x-panel.x)>35 or abs(other.z-panel.z)>35:
                continue
            if other.bottom>=panel.y+.4*panel.h or other.top<=panel.y-.4*panel.h:
                continue
            assert not other.overlaps(panel.x+distance*u,panel.z+distance*v,u,v,.88*panel.w,1.4), (text,other.path)
    assert len(texts)==141 and texts.count("NHẬT KÝ")==4 and texts.count("ĐÀI THIÊN VĂN")==2
    assert {"CẢNG","VƯỜN ƯƠM","A","B"} <= set(texts)
    print("PASS: 12 paved routes, spawn headings, arrows, treadmill orientation, 141 inset signs")


check_signs()
