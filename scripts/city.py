"""Geometry of the continuous evacuation city, built once into the place."""
import math
from random import Random
from market import item, label, METAL, NEON, PLASTIC, dock_angle
from city_blocks import Deck, STEP, DARK, WHITE, RIM, EXIT_TURN, RING, BEND
from trees import tree

CYAN, AMBER, PEACH, GLASS = "5BE4F8", "FFC663", "FF826B", "1C3956"
CONCRETE, NIGHT, MINT = "768CA5", "243756", "4BE1AB"
QUARTERS = [
    ("GA BẮC", "ĐÀI QUAN SÁT", CYAN, "426AC5"),
    ("GA ĐÔNG", "PHỐ CẢNG", AMBER, "BA5437"),
    ("GA NAM", "KHU AN CƯ", "FF9EAD", "AC526C"),
    ("GA TÂY", "VƯỜN ƯƠM", MINT, "127568"),
]
HALF = math.pi/2


def drum(p,key,x,y,z,diam,h,color,material=METAL,solid=False):
    p(key,x,y,z,h,diam,diam,color,material,roll=HALF,shape=2,solid=solid)


def hull():
    model=Deck("Saucer",0,0)
    p=model.part
    # One solid disc below all roads and all 12 home entrances.
    drum(p,"CityDeck",0,-2.1,0,1004,4,"596D89",solid=True)
    for i,(r,y,h,col) in enumerate([
        (503,-4,1,CYAN),(502,-8,7,"304963"),(493,-13,5,"1F3048"),
        (479,-16,1,"96EAF9"),(464,-20,7,"4C6579"),(426,-28,10,NIGHT),
        (384,-35,6,"405977"),(330,-43,11,NIGHT),(245,-51,7,"1A2941"),
        (185,-55,1.4,"FFBC64"),(142,-59,7,NIGHT)
    ]):
        drum(p,"Shield",0,y,0,r*2,h,col,NEON if i in (0,3,9) else METAL)
    for j in range(64):
        a=j*math.pi/32
        def arc(key,r,y,d,h,col,mat=METAL,solid=False):
            p(key,r*math.sin(a),y,-r*math.cos(a),2*r*math.tan(math.pi/64)+.075,h,d,col,mat,turn=a,solid=solid)
        arc("Rim",499,1.25,2,3,"273954",solid=True)
        arc("RimLight",499,2.86,1.5,.29,AMBER if j%4==0 else CYAN,NEON)
        arc("Apron",493,-.06,9.5,.1,"718399")
        arc("HullLight",502,-8,1.4,1.1,AMBER if j%4==0 else CYAN,NEON)
        if j%16 not in (1,2):
            arc("Street",RING,.13,16,.12,"2A3B54")
            if j%8 not in (0,3,4):
                arc("Lane",259.6,.21,.42,.05,"F9C664")
            if j%8:
                arc("Curb",245.6,.21,.5,.05,WHITE)
        arc("Tramway",355,-.015,21,.14,"273852")
        arc("Curb",345,.11,.58,.1,"FFCB87")
        arc("Curb",365,.11,.58,.1,"FFCB87")
        # The train track is supported over the street without ground-level fences.
        arc("Viaduct",355,19.8,9.6,2.4,"374A66",solid=True)
        for r in (350.3,359.7):
            arc("Rail",r,20.4,.38,.45,"86EAFF",NEON)
    return model.xml()


def heart():
    # The original playing surface and camera sightlines below Y=56 stay clear.
    model=Deck("Helios",0,0)
    p=model.part
    for y,d,h,c,mat in [(57,44,3,DARK,METAL),(59,39,1,AMBER,NEON),(64,31,9,GLASS,METAL),
                        (69,42,1.4,WHITE,METAL),(73,25,8,NIGHT,METAL),(77,20,1,AMBER,NEON),
                        (114,4,74,"FFD477",NEON),(153,9,3,WHITE,METAL),(158,4,10,NIGHT,METAL),
                        (173,.95,22,"FFF3B4",NEON)]:
        drum(p,"Spire",0,y,0,d,h,c,mat)
    for j in range(8):
        a=j*math.pi/4
        for r,y,w,h,c,mat in ((21,79,4,47,"C4D7EB",METAL),(23,80,1.35,44,AMBER,NEON),
                              (21,106,2,9,GLASS,METAL),(21,112,1,3,"FF9A4D",NEON)):
            p("Blade",r*math.sin(a),y,-r*math.cos(a),w,h,w,c,mat,turn=a)
    p("SolarHeart",0,120,0,31,31,31,"FFBB46",NEON,shape=0)
    # Two intersecting orbits around the last artificial sun.
    for yaw,r in ((.18,30),(1.75,25)):
        for k in range(32):
            angle=k*math.pi/16
            x=r*math.cos(angle)
            p("Orbit",x*math.cos(yaw),120+r*math.sin(angle),x*math.sin(yaw),
              2*r*math.tan(math.pi/32),1.75,1.75,AMBER if k%4 else WHITE,NEON,turn=yaw,roll=angle+HALF)
    for i in range(40):
        a=i*math.pi/20
        p("Halo",35*math.sin(a),120+9*math.cos(a),-35*math.cos(a),5.58,1.1,1.1,"FFF3B8",NEON,
          turn=a,roll=-.25*math.sin(a))
    return model.xml()


def grove(model,x,z,scale=1,pink=False,base=0):
    seed=f"{model.name}/{x}/{z}/{base}"
    rng=Random(seed)
    tone=3 if pink else rng.choice((0,0,1,1,2))
    tall=12.1*scale*rng.uniform(.92,1.14)
    tree(model,x,z,tall,tone,seed,base,planter=True,compact=base>0)


def tower(model,x,z,w,d,h,seed,quarter,store=None):
    """Backlit floor plates, multiple rooflines, inhabitable retail recesses."""
    p=model.part
    rng=Random(seed)
    _,_,tone,accent=QUARTERS[quarter]
    trim=rng.choice(["CEE0ED","8EADC6",accent,"B8C7D9"])
    facade=rng.choice(["203956","294262","334E6C","233250","2E475F"])
    face=z+d/2
    # Open lobby at the base, with lit windows set behind broad columns.
    p("Lobby",x,6,z-3,w-1,12,d-6,NIGHT,solid=True)
    p("Doors",x,5,face-5.95,w-3,9,.25,"376886")
    for s in (-1,1):
        p("Column",x+s*(w/2-1.2),6,face-1,2.2,12,3,trim,solid=True)
        p("Door",x+2.1*s,4.2,face-5.68,4,8.3,.3,GLASS)
        p("Handle",x+.45*s,4,face-5.43,.2,2,.3,AMBER,NEON)
    p("Porch",x,11.5,face,w+1,1.2,6.2,trim)
    p("Strip",x,11.35,face+3.15,w+.8,.55,.2,tone,NEON)
    if store:
        model.sign("store"+str(seed),x,8.7,face+1.2,min(w-3,24),store,AMBER if seed%2 else WHITE)
    # Roof and side spines make the silhouette legible against space.
    p("Flats",x,12+(h-12)/2,z,w,h-12,d,facade,solid=True)
    p("Cornice",x,h+.2,z,w+1.5,1.6,d+1.5,trim)
    p("Crown",x,h+1.2,z,w+.2,.45,d+.2,tone,NEON)
    step=rng.choice([6.5,7.5,8])
    for i in range(int((h-14)/step)):
        y=15.7+i*step
        p("Glass",x,y,z,w+.42,3.95,d+.42,"132840")
        color=rng.choice([tone,"FFE09F","9FD8EC","FFBC7A","77ACCD"])
        lit=rng.choice([.31,.47,.72,.85])
        sign=(-1)**(i+seed)
        p("Occupied",x+sign*(w*(1-lit)/2-1.4),y,z,w*lit-1.1,2.1,d+.65,color,NEON if rng.random()<.55 else PLASTIC)
        if i%2==0:
            p("Balcony",x,y-2,z,w+1.25,.55,d+1.25,trim)
        if i%3==0:
            p("SideWindow",x,y,z+d*.11,w+.64,1.85,d*.42,color,NEON)
    for side in (-1,1):
        p("Corner",x+side*(w/2-.8),6+h/2,z,2,h-12,d+1.65,trim)
        p("Chase",x+side*w*.18,6+h/2,z,1.4,h-12,d+1.4,NIGHT)
    p("Mast",x+w/2,7+h/2,z+2,2.5,h-10,5,accent)
    p("Neon",x+w/2+1.31,7+h/2,z+2,.4,h-11,.8,tone,NEON)
    if seed%3==0:
        for j in range(2):
            drum(p,"Tank",x-6+j*11,h+5,z,9,8,trim)
            drum(p,"Gasket",x-6+j*11,h+7,z,9.3,1,accent)
    elif seed%3==1:
        p("Plant",x-3,h+5,z,w*.7,8,d*.7,NIGHT)
        p("DeckEdge",x-3,h+9,z,w*.7+.5,1,d*.7+.5,tone,NEON)
        p("Antenna",x,h+16,z,.8,19,.8,RIM)
        p("Lamp",x,h+26,z,1.6,1.6,1.6,"FF5249",NEON,shape=0)
    else:
        for k in (-1,1):
            grove(model,x+k*7,z,.82,quarter==2,h+1)

def promenade(model,q):
    """The four public squares have two usable ramps up to a viewing gallery."""
    p=model.part
    station,quarter,tone,accent=QUARTERS[q]
    p("Platform",0,20,10,56,2,18,CONCRETE,solid=True)
    p("Edge",0,21.1,2,55,.15,1,AMBER,NEON)
    p("Edge",0,20.3,19.2,56,1,1.5,tone,NEON)
    p("Roof",0,35,9,54,1.5,19,WHITE,solid=True)
    p("Panel",0,36,9,51,.7,16,accent)
    p("Guide",0,34.5,18.6,54,.85,.55,tone,NEON)
    model.sign("station",0,30.9,18.6,24,station,WHITE)
    model.sign("plaza",0,15.6,18,30,quarter,tone)
    for side in (-1,1):
        p("Pier",side*20,17,6,2.5,34,3,"C1D4E2",solid=True)
        p("Light",side*20,11,7.55,.7,14,.25,tone,NEON)
        # Rise 21 studs across a run of 44. The treads are painted onto a smooth ramp.
        slope=-side*math.atan2(21,44)
        p("Ramp",side*50,9.85,11.5,50,1.4,16.5,RIM,solid=True,roll=slope)
        for z in (3.5,19.5):
            p("Handrail",side*50,12.6,z,49,2.7,.5,accent,roll=slope,solid=True)
            p("Cap",side*50,14.17,z,49,.5,.63,tone,NEON,roll=slope)
        for j in range(1,12):
            p("Tread",side*(28+j*44/12),21.15-j*21/12,11.5,.45,.08,15,WHITE,roll=slope)
        p("Seat",side*11,22.6,14,11,.8,3,accent,solid=True)
        p("Bench",side*11,21.64,14,8,1.27,2,DARK,solid=True)
        p("Chairs",side*11,24,15.3,11,3,.55,trim_color(q))
        for i in range(3):
            p("Case",side*(15+i*2.6),1.54,30,2.15,3.15,1.8,(accent,AMBER,WHITE)[i],solid=True)
            p("Grip",side*(15+i*2.6),3.35,30,1.1,.4,.5,NIGHT)
        grove(model,side*32,49,1.43,q==2)
        grove(model,side*22,68,1.0,q in (1,2))
        if q==3:
            for j in range(3):
                x=side*(46+j*13)
                grove(model,x,65+(j%2)*7,1.07-j*.08,j==2)
        else:
            tower(model,side*55,67,32,30,[36,57,76][q]+side*6,q*115+side,q,
                  (("THƯ VIỆN","BẢN TIN"),("HÀNH LÝ","CẤP CỨU"),("NHÀ ĂN","TRƯỜNG HỌC"))[q][side>0])
    # Diary console faces the arriving player on the raised platform.
    key=model.key+"/Diary"
    fields=('<string name="ActionText">Đọc nhật ký</string>'
            '<string name="ObjectText">Nhật ký của An • '+station+'</string>'
            '<float name="MaxActivationDistance">10</float><float name="HoldDuration">0.15</float>'
            '<bool name="RequiresLineOfSight">true</bool><bool name="ClickablePrompt">true</bool>'
            '<token name="KeyboardKeyCode">101</token><bool name="AutoLocalize">false</bool>')
    console=item("ProximityPrompt","ReadLog",key,fields)
    p("ConsoleBase",0,22.25,6,4,2.5,2,NIGHT,solid=True)
    p(f"Log_{q+1}",0,25,6,6,3.7,1.6,DARK,solid=True,child=console)
    p("Screen",0,25,6.85,5.3,3,.1,tone,NEON)
    for j in range(3):
        p("Glyph",-.7,25.75-.75*j,6.94,3.25-.56*j,.28,.12,GLASS)
    model.sign("log",0,29.6,6,17,"NHẬT KÝ",tone)
    for sign in (-1,1):
        model.sign("ramp"+str(sign),sign*49,7.5,20.1,18,"↑  NHẬT KÝ",AMBER)
def trim_color(q):
    return ("70C6D8","FFAD79","ED8DAA","70D6BB")[q]


def bazaar(model,x,z,q,i):
    p=model.part
    tint=trim_color(q)
    p("Cart",x,1.85,z,13.5,3.8,6,"6C4454",solid=True)
    for side in (-1,1):
        p("Awning",x+side*6,5.8,z,.6,8,.6,WHITE)
    for j in range(7):
        p("Fabric",x+2.2*(j-3),9.6,z,2.2,.7,9,tint if j%2==0 else "F6E6C0",PLASTIC)
        p("Flap",x+2.2*(j-3),8.76,z+4.1,2.2,1.4,.8,tint if j%2==0 else "F6E6C0",PLASTIC)
    for j in range(5):
        p("Basket",x+2.5*(j-2),4.25,z,2.1,1.3,3.8,["FD9256","8AD879","F4CC61"][(i+j)%3],PLASTIC)
    model.sign("stall"+str(i),x,2.7,z+3.35,12,("RAU XANH","NƯỚC","GẠO","TRÁI CÂY")[i%4],AMBER)


def district(j):
    model=Deck("Block_%02d"%(j+1),j*STEP,355)
    p=model.part
    q=j//4
    _,_,tone,accent=QUARTERS[q]
    # The wide spaces between quarters hold stations and market squares.
    if j%4==3:
        promenade(model,q)
    else:
        p("Pylon",0,9.4,0,4,19,5,CONCRETE,solid=True)
        p("Cap",0,17,0,12,3,7,DARK)
        p("Indicator",0,10,2.72,1,12,.32,tone,NEON)
    for s in (-1,1):
        p("Stanchion",s*46,9.6,3,2,19.5,3,CONCRETE,solid=True)
        p("Guide",s*46,13,4.6,.64,8,.25,tone,NEON)
    if j%4!=3:
        # Infill above the rear part of the residential lobby. The roofs
        # leave the base letter, gallery, shop, fan rotors and rail clear.
        height=(42,55,34,0,51,36,68,0,45,63,38,0,50,35,58,0)[j]
        p("Residential",0,10+height/2,18,43,height-20,12,"33465C",solid=True)
        p("Lintel",0,19,18,45,3,12.6,accent)
        p("Trim",0,height,18,46,1.3,14.5,WHITE)
        p("Roofline",0,height+1,18,43,.54,13,tone,NEON)
        for y in range(24,height-1,6):
            p("Glass",0,y,18,43.35,3,12.45,"122337")
            s=1 if (y//6+j)%2 else -1
            p("Lit",s*7,y,18,19,1.8,12.67,("FFCB87" if y%12 else "87C6F9"),NEON)
        for side in (-1,1):
            p("Post",side*20.5,10+height/2,18,2.4,height-20,13.3,"95AFC2")
            p("Divider",side*5,10+height/2,18,1.2,height-20,13.3,"516681")
        p("Vent",10,height+2.35,18,11,4,8,DARK)
        p("Tank",-10,height+3,18,8,5,7,RIM)
    heights=[46,89,65,43,112,62,37,32,76,105,53,37,49,66,96,39]
    # Leave a corridor on the north axis for the view of the departing Earth.
    for side in (-1,1):
        seed=2*j+(side==1)
        if j in (3,7,11,15) or (j in (0,6,12) and side<0):
            bazaar(model,side*28,-30,q,seed)
            grove(model,side*50,-30,1.18,q==2)
            grove(model,side*15,-45,1.08,q==2)
            continue
        tower(model,side*32,-37,37,34,heights[j]+side*8,seed,q,
              (("TRẠM TIN","CĂN HỘ"),("PHỤ TÙNG","KHO VẬN"),("NHÀ ĂN","TẠP HÓA"),("HẠT GIỐNG","Y TẾ"))[q][side>0])
        grove(model,side*54,-19,1.05,q==2)
    if j not in (0,15,7):
        # Taller single landmark at the end of each view corridor.
        height=[0,66,106,138,75,55,79,0,102,73,132,56,32,57,108,0][j]
        tower(model,(-1)**j*14,-111,43,36,height,300+j,q,
              ("TRUNG TÂM DỮ LIỆU","ĐIỀU PHỐI","CĂN HỘ","KHO GENE")[q])
        if j in (3,6,8,11,12,14):
            tower(model,(-1)**(j+1)*38,-110,35,33,height*.51+11,400+j,q)
    else:
        for x,back,size in ((-32,-115,1.24),(-15,-103,.84),(28,-111,1.1)):
            grove(model,x,back,size,True)
    # Illuminated zebra crossings guide players from transit towards the ring.
    for i in range(7):
        p("Crossing",0,.18,-8+2.6*i,11,.08,1.2,"B3C8CB")
    for side in (-1,1):
        x=side*58
        p("Lamp",x,7,-8,.72,14,.72,DARK)
        p("Lantern",x,14,-8,2,2.6,2,AMBER,NEON)
    return model.xml()


def train():
    model=Deck("EvacExpress",0,355)
    p=model.part
    for j in (-1,0,1):
        # Each car follows the radius instead of clipping the curved platform.
        car=Deck("Car"+str(j),j*.087,355)
        def add(*args,**kwargs):
            car.part(*args,**kwargs)
        add("Car",0,25.25,0,29.5,7.4,8.25,"DAE3E5")
        add("Cab",0,26,0,29.8,3.3,8.46,"102644")
        add("Line",0,23.6,0,29.96,.85,8.6,"FF764B",NEON)
        add("Roof",0,29,0,26,1,7.5,"4E657D")
        for i in range(-3,4):
            add("Window",4*i,26,0,3.35,2.5,8.57,"FFE3AD" if i%3 else "73D9F4",NEON)
        for s in (-1,1):
            add("Door",s*8,25.38,0,3,6.45,8.8,"30507A")
            add("Glass",s*8,26.3,0,2,2.5,9,"8FCBDC")
        if j:
            add("Nose",j*15,24.4,0,1.5,4.7,8,WHITE)
            for s in (-1,1):
                add("Light",j*15.8,24.4,s*2.6,.25,1.1,1.4,AMBER if j>0 else PEACH,NEON)
        model.parts+=car.parts
    return model.xml()


def exits():
    # The shared boulevard has its own walkable surface at the approaches.
    # The older spokes already run from the bridge to each airlock.
    for unit in "ABCDEFGHIJKL":
        angled = unit in "IJKL"
        angle = -dock_angle(unit)
        turn = EXIT_TURN if angled else 0
        lane = Deck("Exit_"+unit, angle+turn, 305*math.cos(turn), -305*math.sin(turn))
        for side in (-1,1):
            lane.part("Shoulder",side*12.54,.24,38,2.05,.16,42,"8197AD",solid=True)
            lane.part("Edge",side*10.5,.415,39.5 if angled else 42,
                      .48,.08,19 if angled else 24,WHITE)
        if not angled:
            yield lane.xml()
            continue

        def chevron(deck,z):
            for side in (-1,1):
                deck.part("Chevron",side*1.92,.52,z,4.62,.08,.76,AMBER,NEON,turn=-side*.55)

        for z in (34,43,51):
            chevron(lane,z)
        yield lane.xml()
        # Cover the inside corner as well as the centreline at both joins.
        for i in (3,0):
            join = Deck(f"Junction_{unit}_{i}",angle-(4-i)*BEND,RING)
            join.part("Asphalt",0,.213,0,19,.32,16,"2A3B54",solid=True)
            if i==3:
                join.part("Edge",0,.435,7.25,17.65,.06,.46,WHITE)
            # Turn towards the tangent, then back towards the airlock.
            heading = HALF-BEND/2 if i==3 else 0
            for side in (-1,1):
                join.part("Turn",side*1.92*math.cos(heading),.54,side*1.92*math.sin(heading),
                          4.62,.08,.76,AMBER,NEON,turn=heading-side*.55)
            yield join.xml()
        # Clockwise coordinates decrease as the player turns left. Place
        # the inner and outer kerbs separately, opening the T junctions.
        half = RING*math.sin(BEND/2)
        radius = RING*math.cos(BEND/2)
        for j in range(3,0,-1):
            deck = Deck(f"Bypass_{unit}_{j}",angle-(4.5-j)*BEND+HALF,0,-radius)
            deck.part("Asphalt",0,.226+j*.006,0,16,.32,2*half+1,"2A3B54",solid=True)
            for side in (-1,1):
                # +X is inward. The outer side opens to the workshop and home.
                start = 10 if side<0 and j==3 else 0
                end = 11 if j==1 else 0
                if side<0 and j==2:
                    start = 11
                if side<0 and j==3:
                    end = 11
                span = 2*half-start-end
                if span>4:
                    deck.part("Kerb",side*8.72,.24,(start-end)/2,1.45,.2,span,"8197AD",solid=True)
                    deck.part("Edge",side*7.24,.452,(start-end)/2,.45,.06,span,WHITE)
            chevron(deck,-3 if j==1 else 0)
            yield deck.xml()


def city():
    groups=[hull(),heart(),train(),*exits()]+[district(j) for j in range(16)]
    return item("Folder","09_ArkCity","City",children="".join(groups))
