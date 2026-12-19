"""Build city avenues, district workshops and four additional homes."""
import math
import re
from copy import deepcopy
from uuid import uuid5, NAMESPACE_URL
from xml.etree import ElementTree as ET
from districts import frame
from market import item, label, color3, METAL, NEON, dock_angle

DARK, DECK, RIM, WHITE = "13243F", "385675", "6D8CA8", "DFEDFA"
STEP = math.pi / 8
RADIUS = 440
# The outer boulevard follows the perimeter of the habitat.
ISLES = [
    ("Observatory", "ĐÀI THIÊN VĂN", "9C96FF", "5549B2"),
    ("Geode", "XƯỞNG TINH THỂ", "48F8FB", "207A9F"),
    ("Shipyard", "XƯỞNG TÀU", "FFAC4D", "D55830"),
    ("ReefLab", "VƯỜN SAN HÔ", "FF93BE", "C34376"),
    ("Beacon", "ĐÀI DẪN TÀU", "FFE856", "E75143"),
    ("Cryo", "TRẠM BĂNG", "82D9FF", "4387E0"),
    ("WindFarm", "TRẠM KHÍ", "87FFC0", "15977E"),
    ("Caldera", "LÒ NHIỆT", "FF7050", "A04346"),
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
        # World yaw followed by local roll. Preserve an orthonormal frame so
        # Studio and network clients agree on slanted limbs and ramps.
        cf=frame(px,y,pz,(a*u,-a*v,-b,v,u,0,b*u,-b*v,a))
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
    # No rails or retaining walls. All sidewalks open into the adjoining blocks.
    model=Deck(name,angle,radius,offset)
    def p(tag,x,y,z,w,h,d,color,mat=METAL,solid=False):
        if cross:
            x,z,w,d=z,x,d,w
        model.part(tag,x,y,z,w,h,d,color,mat,solid=solid)
    p("Span",0,-1,0,width,2.4,length,"2B3D57",solid=True)
    for side in (-1,1):
        edge=side*(width*.5-.65)
        p("Pavement",side*(width/2+3),.1,0,6,.5,length,"8197AD",solid=True)
        p("Line",edge,.25,0,.32,.07,length-3,tone)
        if not cross:
            for z in (-42,22):
                p("Light",side*13.5,6,z,.55,12,.55,DARK)
                p("Arm",side*12,12,z,3.8,.55,.55,WHITE)
                p("Lamp",side*11,11.5,z,2.2,.75,.7,"FFDB94",NEON)
    spans=max(2,round(length/18))
    for k in range(spans):
        z=length*((k+.5)/spans-.5)
        p("Dash",0,.25,z,.42,.05,7,WHITE)
    return model


def approach(i):
    _,title,tone,_=ISLES[i]
    # 245..398. The inner rim and workshop both overlap the walkable span.
    gate=road(f"Avenue_{i+1:02}",bearing(i),321.5,153,23,tone)
    for x in (-8,8):
        gate.part("Arch",x,7,58,1.1,14,1.5,WHITE,solid=True)
        gate.part("Guide",x,6,58.81,.38,10,.12,tone,NEON)
    gate.sign("out",0,12,58.5,22,f"{i+1:02}   {title}",tone)
    gate.sign("in",0,12,57.5,22,"VỀ TRUNG TÂM",WHITE,math.pi)
    for side in (-1,1):
        for j in range(3):
            gate.part("Arrow",side*1.6,.29,68-j*4,3.95,.06,.52,tone,NEON,turn=side*.54)
    # Follow the inner boulevard from the nearest housing entrance.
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
        yield road(f"Link_{i+1:02}",angle,RADIUS*math.cos(STEP/2),span,18,"80D7FF",
                   cross=True,offset=(left-right)/2).xml()


def lamp(key,shade,power,reach):
    props=(color3("Color",shade)+f'<float name="Brightness">{power}</float>'
           f'<float name="Range">{reach}</float><bool name="Shadows">false</bool>')
    return item("PointLight","WorkLight",key,props)


def shop_fitting(deck,i,side,tone,paint):
    """Display local supplies on the customer side of the stockroom partitions."""
    p=deck.part
    x=20*side
    stock=side*21
    p("Partition",side*18.7,5.8,-24,21.6,10.7,1.3,"283B52",solid=True)
    p("Frame",side*18.7,11.35,-24,22.2,.67,1.6,paint)
    p("Guide",stock,10.63,-24.75,14,.29,.21,tone,NEON)
    for end in (-1,1):
        p("Post",stock+end*8,5.7,-23.36,.85,10.7,1.65,RIM,solid=True)
        p("DeskLeg",stock+end*6,2,-20,.9,3.5,5,DARK,solid=True)
    p("Counter",stock,3.43,-20,15.5,.64,5.4,"B3C6CE",solid=True)
    p("Casework",stock,1.87,-20,14.6,3,4.6,paint,solid=True)
    p("Baseboard",stock,1,-17.61,14,.5,.22,DARK)
    p("Shelf",stock,7.1,-22.4,15.7,.45,2.4,RIM)
    if i in (0,4):
        # Optical workshop and flight control. Recessed instrument panel and lens rack.
        p("Monitor",x,5.4,-21,6.1,3.4,.68,DARK,solid=True)
        p("Readout",x,5.4,-20.61,5.4,2.6,.13,"25608B")
        for n in range(3):
            p("Telemetry",x-1.8+n*.53,6.1-.67*n,-20.52,1.26+n,.17,.05,tone,NEON)
        for j in range(4):
            p("Lens",stock+3*j-4.5,8.53,-22.4,1.55,2.35,2.35,RIM,shape=2)
        p("Keyboard",x,3.85,-19,4,.22,1,DARK)
    elif i in (1,3):
        # Samples in trays. Coral and mineral fragments have distinct profiles.
        for j in range(3):
            a=stock+j*4.5-4.5
            p("Tray",a,4,-20,4,.56,2.8,DARK)
            for k in (-1,0,1):
                p("Specimen",a+k,5.24-.36*abs(k),-20,.64 if i==3 else 1.2,
                  2.8-abs(k)*.58,1.2,tone if k==0 else paint,roll=-k*.35)
            p("Jar",a,8.42,-22.2,2.21,1.76,1.76,WHITE,shape=2,roll=math.pi/2)
            p("Seal",a,9.39,-22.2,.43,1.85,1.85,paint,shape=2,roll=math.pi/2)
    elif i in (5,6):
        for j in range(5):
            a=stock+j*2.75-5.5
            p("Bottle",a,5.66,-20,3.8,1.9,1.9,"C0D0D6",shape=2,roll=math.pi/2)
            for y in (4.23,6.85):
                p("Seal",a,y,-20,.65,2,2,paint,shape=2,roll=math.pi/2)
            p("Valve",a,7.72,-20,.89,.9,.9,tone)
    else:
        for j in range(3):
            a=stock+j*4.6-4.6
            p("Spares",a,4.85,-20,3.8,2.4,2.8,"9C714B",solid=True)
            p("Tape",a,4.85,-20,.5,2.46,2.85,"E4C087")
            p("Tool",a,8.55,-22.45,2.2,2.3,1.44,paint)
            p("Handle",a,9.9,-22.45,1.5,.45,.8,WHITE)
    p("Endcap",side*8.8,5.7,-24,1.85,10,1.8,paint,solid=True)
    for y in (3,4.25,5.5):
        p("Inlay",side*8.8,y,-23.07,1.2,.26,.18,tone)
    p("Overhead",stock,15.75,-33,12,.45,1.5,"FFE8BF",NEON,
      child=lamp(deck.key+"/light"+str(side),"FFE7CD",1.85,23))


def block(i,template):
    # The entire site is in the workshop's own frame. Negative Z is toward
    # the hull. Keep the road at +7 clear for circulation and supply drops.
    name,title,tone,paint=ISLES[i]
    angle=bearing(i)
    deck=Deck(name,angle,RADIUS)
    p=deck.part
    p("Deck",0,-1,0,100,2.7,96,"738598",solid=True)
    p("Avenue",0,.39,7,100,.07,18,"283D53")
    p("Landing",0,.4,31,21,.09,34,"354C62")
    for j in range(-3,4):
        p("Crosswalk",0,.47,7+2.36*j,11,.07,1.07,"B5C4C8")
    for side in (-1,1):
        p("Curb",side*30,.49,-2.4,38,.24,.7,"C4CBD0")
        p("Paving",side*30,.42,28,36,.12,19,"657B90")
        p("Seat",side*21,2.07,23,11,.62,3.3,"BE875D",solid=True)
        p("Bench",side*21,1.12,23,8,1.5,2.4,DARK,solid=True)
        p("Backrest",side*21,3.5,24.46,11,2.35,.52,"BE875D",solid=True)
    # A walk-in ground floor with a recessed entrance, two windows and a
    # sheltered back room. Both chests are behind the counter sightlines.
    trim=("9DAABF","87A5B5","CFA280","D7B7AA","D4C9AD","B7D6D8","BBD4B5","B88672")[i]
    p("Floor",0,.52,-27,64,.35,38,"637586",solid=True)
    p("Rear",0,8.7,-45.5,64,17,1.4,"40516A",solid=True)
    p("Ceiling",0,17,-27,65,1.58,39,"718291",solid=True)
    p("EntryLamp",0,15.75,-17,8,.45,1.5,"D0E9FF",NEON,
      child=lamp(deck.key+"/entrance","D8EBFF",1.55,24))
    p("Lintel",0,14.49,-8.6,63.8,4.7,1.4,trim,solid=True)
    p("Eave",0,17.45,-7.88,66,.94,5.8,"233447")
    p("Fascia",0,17.35,-4.83,65,.34,.33,tone,NEON)
    p("Transom",0,14.7,-7.47,25.5,4.34,.6,DARK,child=label(deck.key+"/front",title,tone,distance=132))
    for side in (-1,1):
        x=side*20.5
        p("SideWall",side*31.35,8.7,-27,1.35,17,37,trim,solid=True)
        p("Skirting",side*30.58,1.5,-27,.27,2,37,DARK)
        p("Reveal",side*8.65,6.5,-8.32,1.35,12.5,2,paint,solid=True)
        p("EntryLight",side*8.65,7,-7.23,.35,8,.23,tone,NEON)
        p("Base",x,2.36,-8.6,22.8,4.1,1.3,trim,solid=True)
        p("Window",x,8.15,-8.6,22.8,8,1.26,"193347",solid=True)
        for j in range(-2,3):
            p("Fin",x+j*5.22,8.2,-7.78,.48,8.6,.46,"44566B")
        for j in range(3):
            p("Blind",x,10.1+j*.76,-7.68,21.5,.37,.63,paint)
        p("Sill",x,4.25,-7.8,23.2,.64,1.7,DARK)
        p("Guide",x,11.4,-9.46,20,.36,.27,"FFDAAD",NEON)
        p("Post",side*31,8.1,-8.1,2.3,16,2.9,"374D62",solid=True)
        p("Stripe",side*5,.75,-20,.34,.06,23,"E9CC92")
        # Keep the first few studs behind the door clear for the camera.
        shop_fitting(deck,i,side,tone,paint)
        for k in (-1,1):
            p("Stock",side*27,2.06,-39+k*1.74,4.7,2.72,3.3,"9B7556",solid=True)
            p("Band",side*27,2.06,-39+k*1.74,.69,2.8,3.37,"DDB783")
        p("BackPanel",side*19,7.6,-44.66,16,11,.42,"293C51")
        for y in (6.6,7.6,8.6):
            p("Slat",side*19,y,-44.25,14,.38,.65,"5F7685")
        n=17+i*2+(side==1)
        chest=clone_at(template,f"Outer_{n:02}",angle,*deck.point(side*19,-39))
        for part in chest.findall("Item"):
            if prop(part,"Name").text=="Trace" and float(prop(part,"CFrame").findtext("Y"))>4:
                chest.remove(part)
        for node in chest.iter("Item"):
            if node.get("class")=="ProximityPrompt":
                prop(node,"ObjectText").text=""
            elif prop(node,"Name").text in ("Lid","Trace"):
                prop(node,"Color3uint8").text=str(0xff000000+int(tone,16))
        deck.parts.append(ET.tostring(chest,encoding="unicode"))
    # A back-wall storage rack, leaving both pickup bays clear.
    p("Rack",0,6.1,-42,13,11,4.2,"2F4056",solid=True)
    for level in range(3):
        y=2.5+level*3.4
        p("Rail",0,y-1.63,-39.75,13.5,.32,.6,trim)
        for j in range(-1,2):
            p("Crate",4.1*j,y,-40.7,3.65,2.7,2.23,paint if (level+j)%3==0 else "81909E")
            p("Handle",4.1*j,y+.44,-39.53,1.65,.42,.19,DARK)
    # Modest service roofs follow the scale of the adjacent shop fronts.
    floors=(1,0,0,1,1,0,1,0)[i]
    if floors:
        p("Studio",0,22,-29,57,9.3,31,trim,solid=True)
        p("WindowBand",0,22.14,-29,57.38,4.7,31.28,"18314C")
        for j in range(-4,5):
            p("WindowFrame",j*6.4,22,-13.27,.64,6,.4,trim)
            if (j+i)%3==0:
                p("Lamp",j*6.4+2,22.6,-13.26,3.35,1.26,.34,"F7C783",NEON)
        p("Cornice",0,27,-29,60,1.3,34,DARK)
    else:
        for x in (-19,17):
            p("Vent",x,19,-33,12,3,8,"425467")
            for j in range(4):
                p("Flue",x,20.55,-36+j*2,11,.23,.57,RIM)
    return deck.xml()


def pack_blocks(xml):
    for key in ("OUTER_DOCKS","ISLANDS"):
        xml=re.sub(f'<!--{key}-->.*?<!--END_{key}-->','',xml,flags=re.S)
    # Only the interaction verb belongs in the proximity prompt.
    xml=re.sub(r'<string name="ObjectText">Rương (?:cá nhân|chung|lõi) [0-9]+</string>',
               '<string name="ObjectText"></string>',xml)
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
    areas=''.join(block(i,template) for i in range(len(ISLES)))
    roads=''.join(approach(i) for i in range(len(ISLES)))+''.join(loop())
    folder=item("Folder","08_Workshops","Isles",children=areas+roads)
    anchor='<string name="Name">LastCore</string></Properties>'
    return xml.replace(anchor,anchor+'<!--ISLANDS-->'+folder+'<!--END_ISLANDS-->')
