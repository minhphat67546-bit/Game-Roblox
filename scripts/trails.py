"""Walkable offshore circuit and training decks, built into the Studio place."""
import math
import re
from districts import frame, ROOMS
from market import item, label, METAL, NEON, PLASTIC

INK, DECK, RAIL, WHITE = "152439", "395371", "6989A1", "E1F5FF"
RADIUS = 510
STEP = math.pi / 4
OFFSET = math.radians(9.65)


def action(key, name, verb, title):
    props = (f'<string name="ActionText">{verb}</string><string name="ObjectText">{title}</string>'
             '<float name="HoldDuration">0.35</float><float name="MaxActivationDistance">7</float>'
             '<bool name="RequiresLineOfSight">false</bool><bool name="ClickablePrompt">true</bool>'
             '<token name="KeyboardKeyCode">101</token><bool name="AutoLocalize">false</bool>')
    return item("ProximityPrompt", name, key + "/use", props)


class Model:
    def __init__(self, name, bearing, radius, offset=0):
        self.key = "Circuit/" + name
        self.name = name
        self.angle = bearing
        self.x = radius * math.sin(bearing) + offset * math.cos(bearing)
        self.z = -radius * math.cos(bearing) + offset * math.sin(bearing)
        self.parts = []

    def part(self, tag, x, y, z, w, h, d, color, mat=METAL, *, solid=False, child="", turn=0, roll=0):
        # +Z points inwards. Local +X follows the clockwise route.
        c, s = math.cos(self.angle), math.sin(self.angle)
        a, b = math.cos(self.angle + turn), math.sin(self.angle + turn)
        u, v = math.cos(roll), math.sin(roll)
        cf = frame(self.x+c*x-s*z, y, self.z+s*x+c*z, (a*u,-a*v,-b,v,u,0,b*u,-b*v,a))
        hit = str(solid).lower()
        props = (cf + f'<Vector3 name="size"><X>{w}</X><Y>{h}</Y><Z>{d}</Z></Vector3>'
                 f'<bool name="Anchored">true</bool><bool name="CanCollide">{hit}</bool>'
                 f'<bool name="CanQuery">{hit}</bool><bool name="CanTouch">false</bool>'
                 f'<bool name="CastShadow">{hit}</bool><token name="shape">1</token>'
                 f'<Color3uint8 name="Color3uint8">{0xff000000+int(color,16)}</Color3uint8>'
                 f'<token name="Material">{mat}</token>')
        self.parts.append(item("Part", tag, f"{self.key}/{len(self.parts)}", props, child))

    def xml(self):
        return item("Model", self.name, self.key, children="".join(self.parts))


def treadmill(i):
    letter = chr(65+i)
    machine = Model("Treadmill_"+letter, STEP*i, 302, -16)
    p, mint = machine.part, "63FFCA"
    p("Stand",0,.27,0,6,.4,9,DECK,solid=True)
    p("Belt",0,.56,0,4.7,.2,8.6,INK,solid=True,
      child=action(machine.key,"Train","Bắt đầu tập","Máy chạy bộ "+letter))
    for n in range(8):
        p("Tread",0,.675,n-3.5,4.4,.03,.12,RAIL)
    for side in (-1,1):
        p("Runner",2.65*side,.6,0,.56,.4,9,WHITE)
        p("Stripe",2.65*side,.83,0,.18,.06,8.5,mint,NEON)
        p("Arm",2.6*side,2.6,-3,.35,4.2,.55,RAIL)
        p("Grip",2.6*side,3.6,-1.4,.43,.42,3.6,INK)
        p("Key",1.8*side,3.88,-2.55,.8,.32,.26,mint if side==1 else "F98253",NEON)
    p("Dashboard",0,4.7,-3.2,6.2,2.6,.75,INK,solid=True)
    p("Readout",0,5,-2.80,5.8,1.3,.09,DECK,child=label(machine.key,"THỂ LỰC",mint))
    for j in range(10):
        p("Level",-.99+j*.22,3.9,-2.78,.14,.27,.1,mint,NEON)
    return machine.xml()


def road(name, angle, radius, length, width, color, cross=False):
    model = Model(name, angle, radius)
    def p(tag,x,y,z,w,h,d,tone,mat=METAL,solid=False):
        if cross:
            x,z,w,d = z,x,d,w
        model.part(tag,x,y,z,w,h,d,tone,mat,solid=solid)
    p("Road",0,-1,0,width,2.4,length,DECK,solid=True)
    for side in (-1,1):
        x = side*(width/2-.45)
        p("Barrier",x,1.6,0,.9,3,length-16,INK,solid=True)
        p("Edge",x,3.15,0,.7,.14,length-16,color,NEON)
        p("Line",x*.76,.24,0,.29,.06,length-6,WHITE)
    spans = round(length/32)
    for k in range(spans):
        z = length*((k+.5)/spans-.5)
        p("Dash",0,.24,z,.42,.06,11,WHITE)
        if k%2==0:
            p("Beam",0,-2.8,z,width+1,1.6,3,INK)
            for side in (-1,1):
                x = side*(width/2-.5)
                p("Support",x,-10,z,2,27,2,RAIL)
                p("Light",x,4,z,1.15,1.1,1.15,color,NEON)
    if not cross:
        # Paint the arc from each existing pier, across the island rim to the gate.
        for j in range(1,8):
            a = -(8-j)*OFFSET/8
            model.part("Access",248*math.sin(a),.42,radius-248*math.cos(a),3.4,.06,1.1,color,NEON,turn=a)
        for x in (-8,8):
            p("Gate",x,6,length/2-16,1,12,1,RAIL,solid=True)
        model.part("Sign",0,11,length/2-16,17,3,1,INK,child=label(model.key,"RA TRẠM "+name[-2:],color))
    return model.xml()


def station(i):
    angle, tone = STEP*i+OFFSET, ROOMS[i][2]
    number = f"{i+1:02d}"
    model = Model("Relay_"+number,angle,RADIUS)
    p = model.part
    p("Pontoon",0,-6,0,88,9,80,INK,solid=True)
    p("Deck",0,-.8,0,88,2.2,80,DECK,solid=True)
    for side in (-1,1):
        p("SideRail",43*side,1.7,-19,1,3,40,RAIL,solid=True)
        p("FrontRail",27*side,1.7,39,33,3,1,RAIL,solid=True)
        p("Lane",7*side,.35,18,.4,.07,42,tone,NEON)
        p("CanopyPost",18*side,7,-17,1.5,14,2,WHITE,solid=True)
        p("Brace",14.8*side,10.9,-17,1,8,1,tone,roll=side*.8)
        p("Tank",32*side,5,-21,11,10,14,RAIL,solid=True)
        for y in (2,8):
            p("Band",32*side,y,-21,11.4,1,14.4,tone)
        # Each skyline has a distinct pair of solar arrays, stacks, vanes or spires.
        x = 32*side
        if i%4==0:
            p("Mast",x,15,-21,1,11,1,INK)
            for n in range(-2,3):
                p("Solar",x+2.9*n,20,-21,2.65,.6,13,"3766BF")
        elif i%4==1:
            for j in (-1,1):
                h = 13+j*5
                p("Chimney",x+3*j,10+h/2,-21,3,h,4,INK)
                p("Cap",x+3*j,10+h,-21,3.4,1,4.4,tone,NEON)
        elif i%4==2:
            p("Mast",x,18,-21,1.5,20,2,WHITE)
            for n in range(3):
                t = n*math.tau/3+.23
                p("Vane",x-5*math.sin(t),28+5*math.cos(t),-19,1.5,10,.6,WHITE,roll=t)
            p("Hub",x,28,-18,3,3,1,tone,NEON,roll=.785)
        else:
            p("Spire",x,20,-21,2,22,2,INK)
            for n in range(3):
                p("Signal",x,21+4*n,-21,10-3*n,.8,1,tone,NEON)
    p("BackRail",0,1.7,-39,87,3,1,RAIL,solid=True)
    p("Awning",0,14,-19,40,1.4,23,INK,solid=True)
    p("Fascia",0,14,-7.4,40,.7,.6,tone,NEON)
    p("Number",0,17,-8,18,4,1,INK,child=label(model.key,"TRẠM "+number,tone))
    p("Console",0,2.5,-6,5,4.6,4,INK,solid=True,
      child=action(model.key,"ScanRelay","Quét tín hiệu","Trạm "+number))
    p("Display",0,3.5,-3.95,4.5,1,.12,RAIL,child=label(model.key+"/panel","QUÉT",WHITE))
    p("Beam",0,6,-6,.5,3,.5,tone,NEON)
    p("Beacon",0,8,-6,2.5,2.5,2.5,tone,NEON,roll=.785)
    chest = Model(f"Outer_{17+i:02d}",angle,RADIUS+13,11)
    chest.part("Case",0,1.5,0,6,2.5,4,INK,solid=True)
    chest.part("Lid",0,3,0,6.3,.75,4.2,tone,PLASTIC,solid=True,
               child=action(chest.key,"OpenChest","Lục tìm","Hòm viễn chinh "+number))
    for side in (-1,1):
        chest.part("Latch",2*side,2.1,2.1,.5,2.2,.2,tone,NEON)
    model.parts.append(chest.xml())
    return model.xml()


def lower(match):
    # Keep original refs. Cut a lane only through breakwater pieces at bridge mouths.
    x,y,z = map(float,match.group(2,3,4))
    delta = (math.atan2(x,-z)-OFFSET+STEP/2)%STEP-STEP/2
    if match[1]=="Stone":
        # Keep the short walk from each dock to its bridge free of ankle-high rocks.
        if 239 < math.hypot(x,z) < 252 and -.18<delta<.02:
            return match[0].replace(f"<Y>{match[3]}</Y>","<Y>-5</Y>")
        return match[0]
    if 250 < math.hypot(x,z) < 260 and abs(delta)<math.radians(4.2):
        y = -24 if match[1]=="Crag" else -2
        return match[0].replace(f"<Y>{match[3]}</Y>",f"<Y>{y}</Y>")
    return match[0]


def pack_trails(xml):
    start,end = "<!--CIRCUIT-->","<!--END_CIRCUIT-->"
    xml = re.sub(start+".*?"+end,"",xml,flags=re.S)
    xml = re.sub(r'name="Name">(Crag|Edge|Stone)</string><CoordinateFrame name="CFrame">'
                 r'<X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',lower,xml)
    parts = []
    for i in range(8):
        angle = STEP*i+OFFSET
        tone = ROOMS[i][2]
        parts.extend([treadmill(i),station(i),
                      road(f"Bridge_{i+1:02d}",angle,360,232,18,tone),
                      road(f"Link_{i+1:02d}",angle+STEP/2,RADIUS*math.cos(STEP/2),
                           round(2*RADIUS*math.sin(STEP/2)-60,3),24,tone,True)])
    anchor = '<string name="Name">LastCore</string></Properties>'
    if xml.count(anchor)!=1:
        raise ValueError("Cannot locate the LastCore model")
    group = item("Folder","Circuit","Circuit",children="".join(parts))
    return xml.replace(anchor,anchor+start+group+end)
