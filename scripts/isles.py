"""Build the sea lanes, satellite islands and four additional player docks.

Bearings increase clockwise from north. All geometry is anchored and built
offline. No runtime terrain changes, extra asset requests or teleport pads.
"""
import math
import re
from copy import deepcopy
from uuid import uuid5, NAMESPACE_URL
from xml.etree import ElementTree as ET
from districts import frame
from market import item, label, METAL, NEON, dock_angle

DARK, DECK, RIM, WHITE = "13243F", "385675", "6D8CA8", "DFEDFA"
STEP = math.pi / 8
RADIUS = 440
# The intermediate vertices turn the outer route around the original docks.
ISLES = [
    ("Observatory", "ĐÀI THIÊN VĂN", "9C96FF", "5549B2"),
    ("Geode", "MỎ PHA LÊ", "48F8FB", "207A9F"),
    ("Shipyard", "XƯỞNG TÀU", "FFAC4D", "D55830"),
    ("ReefLab", "VƯỜN SAN HÔ", "FF93BE", "C34376"),
    ("Beacon", "HẢI ĐĂNG", "FFE856", "E75143"),
    ("Cryo", "TRẠM BĂNG", "82D9FF", "4387E0"),
    ("WindFarm", "ĐẢO GIÓ", "87FFC0", "15977E"),
    ("Caldera", "LÒ ĐỊA NHIỆT", "FF7050", "A04346"),
]
GLYPHS = {"I": ("111","010","010","010","111"), "J": ("111","001","001","101","010"),
          "K": ("101","110","100","110","101"), "L": ("100","100","100","100","111")}


def bearing(i):
    return (4*(i//2) + i%2 + .5)*STEP


def prop(obj, key):
    return obj.find(f"Properties/*[@name='{key}']")


def clone_at(template, key, angle, x=0, z=0):
    """Copy a model in its local frame. Every descendant needs a fresh referent."""
    model = deepcopy(template)
    c,s = math.cos(angle),math.sin(angle)
    for i,node in enumerate(model.iter("Item")):
        node.set("referent", "RBX"+uuid5(NAMESPACE_URL, f"LastCore/islands/{key}/{i}").hex.upper())
        cf = prop(node, "CFrame")
        if cf is None:
            continue
        px,_,pz,*r = [float(v.text) for v in cf]
        cf.find("X").text = f"{x+c*px-s*pz:.9f}"
        cf.find("Z").text = f"{z+s*px+c*pz:.9f}"
        for j in range(3):
            cf.find(f"R0{j}").text = f"{c*r[j]-s*r[j+6]:.10g}"
            cf.find(f"R2{j}").text = f"{s*r[j]+c*r[j+6]:.10g}"
    prop(model,"Name").text = key
    return model


def outpost(template, letter, color):
    # Retain both sides of the physical base identifier even in Edit mode.
    base = deepcopy(template)
    shelter = next(v for v in base.findall('Item') if prop(v,'Name').text=='Shelter')
    pixels = [v for v in shelter.findall('Item') if prop(v,'Name').text=='Trace'
              and float(prop(v,'CFrame').findtext('Y'))>16]
    for v in pixels:
        shelter.remove(v)
    for side in (-1,1):
        for row,bits in enumerate(GLYPHS[letter]):
            for col,bit in enumerate(bits):
                if bit == '1':
                    pixel = deepcopy(pixels[0])
                    cf = prop(pixel,'CFrame')
                    for axis,n in zip("XYZ", (side*(col-1)*1.7,23.4-row*1.7,-318+1.1*side)):
                        cf.find(axis).text = str(n)
                    shelter.append(pixel)
    accent=next(prop(v,'Color3uint8').text for v in shelter.findall('Item') if prop(v,'Name').text=='Trim')
    for v in base.iter('Item'):
        if v.get('class')=='SpawnLocation':
            prop(v,'Name').text='Spawn_'+letter
        if v.get('class')=='ProximityPrompt':
            prop(v,'ObjectText').text='Căn cứ '+letter
        tone=prop(v,'Color3uint8')
        if tone is not None and tone.text==accent:
            tone.text=str(0xff000000+int(color,16))
    return ET.tostring(clone_at(base,'Base_'+letter,-dock_angle(letter)),encoding='unicode')


def free_crossings(match):
    # Only lower original rim stones that intersect a new bridge mouth.
    part=match.group()
    x,y,z=[float(v) for v in re.search(r'<X>(.*?)</X><Y>(.*?)</Y><Z>(.*?)</Z>',part).groups()]
    a=math.atan2(x,-z) % (math.pi/2)
    if min(abs(a-n*STEP) for n in (.5,1,1.5)) > .101:
        return part
    target=-20 if '>Crag<' in part else -1.35
    if y<=target:
        return part
    return re.sub(r'<Y>.*?</Y>', f'<Y>{target}</Y>', part, count=1)


class Deck:
    """Small native-part builder in the radial frame used by the existing map."""
    def __init__(self,name,angle,radius,offset=0):
        self.key="Isles/"+name
        self.name=name
        self.angle=angle
        self.radius=radius
        self.offset=offset
        self.parts=[]

    def point(self,x,z):
        c,s=math.cos(self.angle),math.sin(self.angle)
        x+=self.offset
        return c*x-s*(z-self.radius), s*x+c*(z-self.radius)

    def part(self,name,x,y,z,w,h,d,color,material=METAL,*,solid=False,child="",turn=0,roll=0,shape=1):
        px,pz=self.point(x,z)
        a,b=math.cos(self.angle+turn),math.sin(self.angle+turn)
        u,v=math.cos(roll),math.sin(roll)
        cf=frame(px,y,pz,(a*u,-a*v,-b,v,u,0,b*u,b*v,a))
        flag=str(solid).lower()
        props=(cf+f'<Vector3 name="size"><X>{w}</X><Y>{h}</Y><Z>{d}</Z></Vector3>'
               f'<bool name="Anchored">true</bool><bool name="CanCollide">{flag}</bool>'
               f'<bool name="CanQuery">{flag}</bool><bool name="CanTouch">false</bool>'
               f'<bool name="CastShadow">{flag}</bool><token name="shape">{shape}</token>'
               f'<Color3uint8 name="Color3uint8">{0xff000000+int(color,16)}</Color3uint8>'
               f'<token name="Material">{material}</token>')
        self.parts.append(item("Part",name,f"{self.key}/{len(self.parts)}",props,child))

    def sign(self,key,x,y,z,width,caption,tone,turn=0):
        self.part("Sign",x,y,z,width,4,.45,DARK,child=label(self.key+'/'+key,caption,tone,distance=185),turn=turn)

    def xml(self):
        return item("Model",self.name,self.key,children="".join(self.parts))


def road(name,angle,radius,length,width,tone,cross=False,offset=0):
    model=Deck(name,angle,radius,offset)
    def p(tag,x,y,z,w,h,d,color,mat=METAL,solid=False):
        if cross:
            x,z,w,d=z,x,d,w
        model.part(tag,x,y,z,w,h,d,color,mat,solid=solid)
    p("Span",0,-1,0,width,2.4,length,DECK,solid=True)
    for side in (-1,1):
        x=side*(width/2-.45)
        p("Rail",x,1.5,0,.9,2.8,length-10,DARK,solid=True)
        p("Edge",x,2.95,0,.7,.16,length-10,tone,NEON)
        p("Stripe",x*.77,.235,0,.23,.04,length-3,WHITE)
    spans=max(2,round(length/26))
    for k in range(spans):
        z=length*((k+.5)/spans-.5)
        p("Dash",0,.25,z,.35,.05,7,WHITE)
        if k%2==0:
            p("Beam",0,-2.65,z,width+1,1.5,3,DARK)
            for side in (-1,1):
                x=side*(width/2-.55)
                p("Pile",x,-10,z,2,26,2,RIM)
                p("Cap",x,3.42,z,1.05,.84,1.05,tone,NEON)
    return model


def approach(i):
    _,title,tone,_=ISLES[i]
    # 245..398. The inner rim and island both overlap the walkable span.
    gate=road(f"Causeway_{i+1:02}",bearing(i),321.5,153,18,tone)
    for x in (-8,8):
        gate.part("Arch",x,7,58,1.1,14,1.5,WHITE,solid=True)
        gate.part("Guide",x,6,58.81,.38,10,.12,tone,NEON)
    gate.sign("out",0,12,58.5,22,f"{i+1:02}   {title}",tone)
    gate.sign("in",0,12,57.5,22,"VỀ ĐẢO CHÍNH",WHITE,math.pi)
    for side in (-1,1):
        for j in range(3):
            gate.part("Arrow",side*1.6,.29,68-j*4,3.95,.06,.52,tone,NEON,turn=side*.54)
    # Follow the shore from the mouth of the adjacent pier.
    for j in range(1,10):
        delta=(1 if i%2 else -1)*j*STEP/20
        gate.part("Route",246*math.sin(delta),.48,321.5-246*math.cos(delta),3.7,.08,.7,tone,NEON,turn=delta)
    return gate.xml()


def loop():
    # Polygon segments terminate before the through-lane on each deck.
    nodes={j*4+k for j in range(4) for k in (0,1)}
    for i in range(16):
        angle=(i+1)*STEP
        left=45 if i in nodes else -2
        right=45 if (i+1)%16 in nodes else -2
        span=2*RADIUS*math.sin(STEP/2)-left-right
        yield road(f"Link_{i+1:02}",angle,RADIUS*math.cos(STEP/2),span,14,"80D7FF",
                   cross=True,offset=(left-right)/2).xml()


def landmark(model, i, tone, paint):
    # The rear skyline is visible from the mainland. Keep both front loot
    # lanes and the east-west path open even for the largest silhouettes.
    p=model.part

    def cylinder(name,x,y,z,d,h,color,material=METAL):
        p(name,x,y,z,h,d,d,color,material,roll=math.pi/2,shape=2)

    def ring(name,x,y,z,radius,thickness,color):
        for j in range(16):
            a=j*math.pi/8
            p(name,x+radius*math.cos(a),y+radius*math.sin(a),z,
              2*radius*math.tan(math.pi/16),thickness,thickness,color,NEON,roll=a+math.pi/2)

    def orb(name,x,y,z,d,color):
        p(name,x,y,z,d,d,d,color,NEON,shape=0)

    p("Podium",0,.78,-29,34,.86,25,paint,solid=True)
    p("Foot",0,2.8,-30,24,3.6,17,DARK,solid=True)
    p("Trim",0,4.7,-30,25,.36,18,tone,NEON)
    if i==0:
        cylinder("Pedestal",0,10,-30,13,11,WHITE)
        cylinder("Focus",0,16,-30,16,2,paint)
        ring("Orbit",0,31,-30,15,1.15,tone)
        ring("InnerOrbit",0,31,-30,11,.44,WHITE)
        orb("Star",0,31,-30,8,"FFDA83")
        orb("Moon",9,37,-30,3,WHITE)
        p("Telescope",0,23,-21,33,6,6,DARK,shape=2,roll=.56)
        for t in (-13,11,14):
            p("Lens",t*math.cos(.56),23+t*math.sin(.56),-21,2,8,8,WHITE,shape=2,roll=.56)
    elif i==1:
        for j,(x,h) in enumerate([(-11,24),(-5,33),(1,46),(9,27),(13,17)]):
            t=-x*.036
            for k in range(2):
                p("Shard",x,h*.48,-30+k,h*.64,6.5,6.5,paint if k==0 else tone,
                  NEON if k else METAL,roll=t+math.pi/2)
            p("Facet",x-math.sin(t)*h*.32,h*.79,-29,5,5,5,WHITE,NEON,roll=t+.78)
        for x in (-31,31):
            for z in range(-38,-15,4):
                p("Sleeper",x,.48,z,9,.15,1.4,"996047")
            for k in (-3,3):
                p("MineTrack",x+k,.6,-27,.58,.25,25,RIM)
            p("OreCart",x,3,-28,8,5,10,DARK,solid=True)
            for j in range(3):
                orb("Ore",x+2*j-2,6,-28,2.8,tone)
    elif i==2:
        for side in (-1,1):
            x=side*25
            p("Crane",x,19,-30,4,38,5,paint,solid=True)
            for j in range(5):
                p("Rung",x,5+j*6,-27,4.4,1,.6,WHITE)
            p("Cable",side*10,29,-30,.38,13,.38,WHITE)
            p("Thruster",side*10,14,-30,6,6,15,RIM)
            orb("Exhaust",side*10,14,-22,4,tone)
            p("Wing",side*10,16,-33,20,2,10,paint,turn=side*.37)
        p("Gantry",0,37,-30,56,4,5,tone)
        p("Hull",0,16,-30,12,9,29,WHITE)
        p("Cockpit",0,21,-26,8,4,10,"498ACA")
        p("TailFin",0,23,-42,1.5,13,7,paint)
    elif i==3:
        for x,d,h in [(-28,11,22),(0,17,36),(28,11,22)]:
            cylinder("TankBase",x,4,-30,d+3,7,paint)
            for y in (7,h+3):
                cylinder("TankRing",x,y,-30,d+2,1.2,tone,NEON)
            for side in (-1,1):
                p("Tube",x+side*d/2,h/2+4,-30,1,h-3,1,RIM)
                p("Coral",x+side*2,h*.45+2,-30,1.6,h*.48,1.6,tone,roll=-side*.45)
                p("Branch",x+side*d*.33,h*.55+3,-29,1.1,h*.3,1.1,"FF705E")
                for j in range(3):
                    orb("Bubble",x+side*(j+1),h*.7+j*2,-28,1.3-.27*j,"81FFF8")
            p("Reef",x,h*.39+3,-30,2,h*.64,2,"FF8770")
    elif i==4:
        for n in range(6):
            cylinder("Lighthouse",0,8+6*n,-30,19-1.35*n,6,paint if n%2 else WHITE)
        cylinder("Balcony",0,42,-30,16,2,DARK)
        cylinder("Lantern",0,47,-30,9,9,tone,NEON)
        for j in range(6):
            a=j*math.pi/3
            p("Pillar",6*math.cos(a),47,-30+6*math.sin(a),.7,9,.7,WHITE)
        for j in range(3):
            cylinder("Roof",0,52+j*2,-30,16-j*5,2,paint)
        p("Finial",0,60,-30,.8,9,.8,RIM)
        orb("Beacon",0,65,-30,2,tone)
    elif i==5:
        for x in (-27,0,27):
            y=5 if x==0 else 1
            cylinder("Freezer",x,y+11,-30,15,22,WHITE)
            for h in (3,10,19,22):
                cylinder("Frost",x,y+h,-30,15.6,1.3,paint)
            for k in range(-2,3):
                p("Ice",x+2*k,y+25+2*(k%2),-31+2*(k%2),2.8,9+2*k,3,tone,NEON,roll=-k*.21)
            p("ColdGauge",x,y+11,-22,4,10,.6,DARK)
            p("Reading",x,y+11,-21.6,1.7,8,.3,tone,NEON)
    elif i==6:
        for x,height in ((-30,29),(0,46),(30,29)):
            cylinder("Turbine",x,height*.5,-30,3.8,height,WHITE)
            p("Nacelle",x,height,-30,6,5,9,paint)
            for j in range(3):
                t=j*2*math.pi/3+.34+x/90
                for dist,length,color in ((8,15,WHITE),(16,3,tone)):
                    p("Blade",x+dist*math.cos(t),height+dist*math.sin(t),-25,length,2,1.25,color,roll=t)
            orb("Hub",x,height,-24,4.5,tone)
    else:
        for x,h in ((-26,26),(0,40),(26,30)):
            cylinder("Chimney",x,h/2,-30,13,h,paint)
            for y in (h*.4,h*.7,h-1):
                cylinder("HeatBand",x,y,-30,14,1.8,DARK)
            cylinder("Magma",x,h,-30,12.8,1,tone,NEON)
            for j in range(4):
                orb("Ember",x+math.sin(j*4)*3,h+2+j*3,-30,2.2-j*.46,"FFAD39")
            for k in (-1,1):
                p("HotPipe",x+3*k,h*.5,-23,1,h*.8,1,tone,NEON)


def island(i,template):
    name,title,tone,paint=ISLES[i]
    angle=bearing(i)
    deck=Deck(name,angle,RADIUS)
    p=deck.part
    p("Keel",0,-11,0,95,18,90,DARK,solid=True)
    p("Deck",0,-1,0,100,2.7,96,DECK,solid=True)
    p("Avenue",0,.39,7,100,.07,16,DARK)
    p("Landing",0,.4,31,17,.09,34,DARK)
    for x in (-7,7):
        p("Line",x,.48,32,.32,.04,31,tone,NEON)
    for side in (-1,1):
        p("Fender",side*49,-4,0,3,7,95,paint)
        p("Railing",side*49,2,-27,1,4,39,RIM,solid=True)
        p("RailLight",side*49,4,-27,1,.24,39,tone,NEON)
        p("Bow",side*29,2,47,39,4,1,RIM,solid=True)
        p("BowLight",side*29,4,47,39,.22,1,tone,NEON)
        p("Flank",side*49,2,34,1,4,26,RIM,solid=True)
        # Loot bays face the route arriving from the mainland.
        x=side*27
        p("Bay",x,.47,27,24,.24,23,paint,solid=True)
        p("Panel",x,7,19,22,13,1,DARK,solid=True)
        deck.sign("bay"+str(side),x,9.4,19.78,14,f"RƯƠNG   {17+2*i+(side==1):02}",tone)
        for end in (-1,1):
            p("Louver",x+end*9,7,19.65,.4,11,.24,paint)
            p("BayLight",x+end*7,4,19.63,.25,4,.26,tone,NEON)
        p("Awning",x,14,24,24,1,13,WHITE,solid=True)
        p("Marquee",x,14,30.55,24,.68,.28,tone,NEON)
        for k in (-10,10):
            p("Post",x+k,7,28,1,14,1,RIM,solid=True)
            p("Strip",x+k,7,28.6,.4,12,.18,tone,NEON)
        p("FloorMark",x,.64,33,7.5,.05,.5,tone,NEON)
        n=17+i*2+(side==1)
        chest=clone_at(template,f"Outer_{n:02}",angle,*deck.point(x,24))
        for node in chest.iter("Item"):
            if node.get("class")=="ProximityPrompt":
                prop(node,"ObjectText").text=f"Rương cá nhân {n}"
            elif prop(node,"Name").text in ("Lid","Trace"):
                prop(node,"Color3uint8").text=str(0xff000000+int(tone,16))
        deck.parts.append(ET.tostring(chest,encoding="unicode"))
        # Wayfinding for players travelling along the outer ring.
        neighbor=ISLES[(i+side)%8][1]
        p("Post",side*37,6,-6,1.2,12,1.2,WHITE,solid=True)
        deck.sign("direction"+str(side),side*37,11,-5.1,22,
                  ("←  " if side<0 else "")+neighbor+("  →" if side>0 else ""),WHITE)
    p("Stern",0,2,-47,100,4,1,RIM,solid=True)
    for x in (-11,11):
        p("Upright",x,8,-9,1.4,16,1.5,paint,solid=True)
    deck.sign("name",0,14,-8,25,title,tone)
    deck.sign("return",0,14,-10,25,"ĐẢO CHÍNH",WHITE,math.pi)
    # The HUD uses one shared header for the two chests in this area.
    start=len(deck.parts)
    p("Header",0,16.35,-9,25,.6,1.4,tone,NEON)
    deck.parts[start]=item("Model","Cover",deck.key+"/cover",children=deck.parts[start])
    landmark(deck,i,tone,paint)
    return deck.xml()


def pack_isles(xml):
    for key in ("OUTER_DOCKS","ISLANDS"):
        xml=re.sub(f'<!--{key}-->.*?<!--END_{key}-->','',xml,flags=re.S)
    xml=re.sub(r'<Item class="Part" [^>]+><Properties><string name="Name">(?:Edge|Crag)</string>'
               r'<CoordinateFrame name="CFrame">.*?</Properties></Item>', free_crossings, xml, flags=re.S)
    root=ET.fromstring(xml)
    models={prop(n,"Name").text:n for n in root.iter("Item") if n.get("class")=="Model"}
    docks=''.join(outpost(models['Base_A'],unit,tone) for unit,tone in
                  zip("IJKL",["B99AFF","FF88A7","7EDFFF","84F9B2"]))
    anchor='<string name="Name">02_Outposts</string></Properties>'
    assert xml.count(anchor)==1
    # Append after the original Base_H. Keep the same hierarchy for all docks.
    first=xml.index(anchor)+len(anchor)
    end=xml.rindex('</Item>',first,xml.index('>03_OuterRoads<',first))
    xml=xml[:end]+'<!--OUTER_DOCKS-->'+docks+'<!--END_OUTER_DOCKS-->'+xml[end:]
    template=clone_at(models['Outer_01'],'Template',-math.pi/8)
    lid=next(p for p in template.findall('Item') if prop(p,'Name').text=='Lid')
    cf=prop(lid,'CFrame')
    template=clone_at(template,'Template',0,-float(cf.findtext('X')),-float(cf.findtext('Z')))
    areas=''.join(island(i,template) for i in range(len(ISLES)))
    roads=''.join(approach(i) for i in range(len(ISLES)))+''.join(loop())
    folder=item("Folder","08_Archipelago","Isles",children=areas+roads)
    anchor='<string name="Name">LastCore</string></Properties>'
    return xml.replace(anchor,anchor+'<!--ISLANDS-->'+folder+'<!--END_ISLANDS-->')
