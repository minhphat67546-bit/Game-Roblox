"""Three playable outlying arenas, visible and editable in the Studio place."""
import math
import re
from market import item, label, NEON, PLASTIC
from trails import Model, action, INK, WHITE, DECK, RAIL, STEP

GOLD = "FFCA53"
WORLDS = (
    ("MẶT TRĂNG", 2400, 0, "767C98", "484C69", "72F4EA"),
    ("SAO HỎA", -2400, 0, "BD6247", "713747", "FFCE67"),
    ("EUROPA", 0, -2400, "80BDCE", "306592", "E9FAFF"),
)


def gate(m, name, x, z, title, tint, small=False):
    p = m.part
    first=len(m.parts)
    w = 7 if small else 11
    key = m.key+"/"+name
    p("Pad",x,.27,z,w+.8,.44,5,INK,solid=True)
    for side in (-1,1):
        a = x+side*w/2
        p("Post",a,4.6,z,.72,9,1.2,DECK,solid=True)
        p("Ribbon",a,5,z+.68,.28,7,.2,tint,NEON)
    p("Header",x,9,z,w+1,2.2,1.4,INK,child=label(key,title,tint))
    p(name,x,1.7,z,3,2.6,1.7,RAIL,child=action(key,"Transit","Di chuyển",title))
    p("Key",x,2.8,z+.88,2.7,.42,.1,tint,NEON)
    if name=="Forward":
        # Keep the onward route removable without touching the return airlock.
        m.parts[first:]=[item("Folder","Preview",key+"/preview",children="".join(m.parts[first:]))]


def guardian(m):
    p=m.part
    red="FF7658"
    for side in (-1,1):
        x=side*9
        p("Shoe",x,2,0,8,4,10,INK,solid=True)
        p("Ankle",x,6,0,5,8,6,RAIL,solid=True)
        p("Knee",x,8,2,6,5,5,WHITE,roll=.23*side)
        p("Calf",x*.73,10,0,6,10,6,DECK,roll=side*.42)
        p("Shoulder",x*1.55,23,0,11,9,13,WHITE,roll=-side*.23)
        p("Elbow",x*2,17,0,6,11,6,INK,roll=side*.35)
        p("Gauntlet",x*2.18,12,2,9,9,11,DECK,roll=side*.12)
        for j in range(3):
            p("Vent",x*2.18,10+j*1.6,7.6,6,.55,.5,red,NEON)
        p("Horn",side*6,31,0,1.5,9,2,GOLD,roll=-side*.5)
        p("Brace",side*6,19,6,3,8,1,GOLD,roll=-side*.8)
    p("Pelvis",0,13,0,17,5,9,INK)
    p("Armor",0,19,0,21,11,11,DECK)
    p("Pilot",0,27,0,12,8,9,WHITE)
    p("Visor",0,27,5,11,4,2,INK)
    p("Eye",0,27,6.1,8,1,.3,red,NEON)
    p("Cable",0,11,3,2,16,3,INK)
    p("Reactor",0,3.4,5,5,5,3,INK,roll=.785,solid=True)
    p("Weak",0,3.4,6.7,3.7,3.7,.62,red,NEON,roll=.785,
      child=action(m.key+"/weak","Strike","Đánh lõi","Vệ binh • Chờ lõi xanh"))
    for side in (-1,1):
        x=side*39
        key=m.key+"/s"+str(side)
        p("Support",x,2.5,8,5,5,5,INK,solid=True,child=action(key,"Assist","Làm mát","Trụ hỗ trợ"))
        p("Coolant",x,5.5,8,4,1.4,4,"71F3F8",NEON)


def build_world(index, data):
    title,x,z,ground,shade,tone=data
    m=Model("Planet_"+str(index),0,-z,x)
    p=m.part
    p("Land",0,-5,0,202,10,202,ground,PLASTIC,solid=True)
    p("Under",0,-21,0,190,24,190,shade)
    for i in range(4):
        a=i*math.pi/2
        p("Wall",98*math.cos(a),2,98*math.sin(a),2,5,198,shade,turn=a,solid=True)
        for j in range(9):
            b=a+(j-4)*.19
            h=15+(17*j+11*i)%32
            r=145+(j%3)*12
            p("Peak",r*math.cos(b),h/2-18,r*math.sin(b),36,h+40,37,
              shade if j%2 else ground,turn=b,roll=(-1)**j*.28)
            if index==3:
                p("IceCap",r*math.cos(b),h+5,r*math.sin(b),13,28,11,WHITE,turn=b,roll=.15)
    # Preserve the centre lanes between the airlock, the three sites and the guardian.
    for n in range(12):
        a=n*math.pi/6
        xx,zz=math.cos(a),math.sin(a)
        p("Ring",34*xx,.08,34*zz,.5,.1,17.9,tone,turn=a)
        if n%3==0:
            continue
        if index==1:
            for k in range(8):
                b=k*math.pi/4
                p("Crater",75*xx+6*math.cos(b),.3,75*zz+6*math.sin(b),1.8,1.2,5,shade,turn=b)
        elif index==2:
            for k in range(3):
                p("Mesa",78*xx,2+4*k,78*zz,16-3*k,4,16-3*k,shade if k%2==0 else "DD8753",turn=a,solid=True)
        else:
            for k in (-1,0,1):
                p("Crystal",78*xx+4*k,6,78*zz,3,21-7*abs(k),4,WHITE if k else "45DBFF",turn=a,roll=-.44*k)
    gate(m,"Home",0,84,"CĂN CỨ",GOLD)
    if index==1:
        guardian(m)
    for j,(px,pz) in enumerate(((-62,25),(0,-54),(62,25)),1):
        key=m.key+"/node"+str(j)
        verb=("Khởi động","Lấy mẫu","Căn chỉnh")[index-1]
        p("Plinth",px,.18,pz,15,.36,15,shade,solid=True)
        p("Node"+str(j),px,2.5,pz,4,4.5,4,INK,solid=True,
          child=action(key,"Explore",verb,title+" • "+str(j)))
        p("Lamp",px,5,pz,3.8,1,3.8,tone,NEON)
        p("Needle",px,9,pz,1,8,1,WHITE)
        p("Sign",px,13,pz,10,2.7,1,INK,child=label(key,"0"+str(j),tone))
        for side in (-1,1):
            p("Line",px+7*side,.4,pz,.4,.1,14,tone,NEON)
    if index<3:
        gate(m,"Forward",0,-84,WORLDS[index][0],tone)
    return m.xml()


def pack_worlds(xml):
    start,end="<!--WORLDS-->","<!--END_WORLDS-->"
    xml=re.sub(start+".*?"+end,"",xml,flags=re.S)
    pieces=[]
    for i in range(8):
        m=Model("Launch_"+chr(65+i),STEP*i,288,-16)
        gate(m,"Lift",0,0,"MẶT TRĂNG","74FFDB",True)
        pieces.append(m.xml())
    pieces.extend(build_world(i,w) for i,w in enumerate(WORLDS,1))
    group=item("Folder","Frontier","Worlds",children="".join(pieces))
    anchor='<!--END_CIRCUIT-->'
    if xml.count(anchor)!=1:
        raise ValueError("Missing circuit")
    return xml.replace(anchor,anchor+start+group+end)
