"""Build one two-sided trading pavilion per outpost, visible in Studio edit mode."""
import math
import re
from uuid import uuid5, NAMESPACE_URL

INK, STEEL, WHITE = "152039", "344673", "E0EBFF"
METAL, PLASTIC, NEON = 1088, 272, 288


def item(kind, name, key, props="", children=""):
    ref = uuid5(NAMESPACE_URL, "LastCore/Market/" + key).hex.upper()
    return (f'<Item class="{kind}" referent="RBX{ref}"><Properties><string name="Name">{name}</string>'
            f'{props}</Properties>{children}</Item>')


def color3(name, code):
    channels = "".join(f"<{c}>{int(code[i*2:i*2+2],16)/255:.6f}</{c}>" for i,c in enumerate("RGB"))
    return f'<Color3 name="{name}">{channels}</Color3>'


def label(key, text, color, distance=115, aspect=10.56/2.42):
    # Match the panel proportions; reserve extra horizontal pixels for long
    # names so TextScaled fits them on one line, including Vietnamese accents.
    width = max(round(150*aspect), 110*len(text))
    gui = (f'<Vector2 name="CanvasSize"><X>{width}</X><Y>150</Y></Vector2><token name="Face">2</token>'
           '<token name="SizingMode">0</token><float name="LightInfluence">0</float>'
           f'<float name="MaxDistance">{distance}</float>')
    props = ('<UDim2 name="Position"><XS>0.06</XS><XO>0</XO><YS>0.1</YS><YO>0</YO></UDim2>'
             '<UDim2 name="Size"><XS>0.88</XS><XO>0</XO><YS>0.8</YS><YO>0</YO></UDim2>'
             '<bool name="TextScaled">true</bool><bool name="TextWrapped">false</bool>'
             '<float name="BackgroundTransparency">1</float><token name="Font">20</token>'
             '<float name="TextSize">98</float><bool name="AutoLocalize">false</bool>'
             f'<string name="Text">{text}</string>' + color3("TextColor3",color))
    return item("SurfaceGui","Sign",key+"/sign",gui,item("TextLabel","Title",key+"/title",props))


def prompt(key, op, text):
    props = (f'<string name="ActionText">{text}</string><string name="ObjectText">Trạm giao dịch</string>'
             '<float name="HoldDuration">0.22</float><float name="MaxActivationDistance">6</float>'
             '<bool name="RequiresLineOfSight">false</bool><bool name="ClickablePrompt">true</bool>'
             '<bool name="Enabled">true</bool><token name="KeyboardKeyCode">101</token>'
             '<bool name="AutoLocalize">false</bool>')
    return item("ProximityPrompt",op,key+"/prompt",props)


def dock_angle(unit):
    index = ord(unit)-65
    if index < 8:
        return -index*math.pi/4
    return -math.pi/8-(index-8)*math.pi/2


def pavilion(unit):
    # X follows the shopfront left to right, +Z faces the landing pad.
    angle = dock_angle(unit)
    c,s = math.cos(angle),math.sin(angle)
    parts = []

    def part(name,x,y,z,w,h,d,color,material=METAL,*,roll=0,shape=1,solid=False,child=""):
        dx,dz = 22.7-z, 13.8+x-308
        px,pz = c*dx+s*dz, -s*dx+c*dz
        a,b = math.cos(roll),math.sin(roll)
        # Rotate the kiosk -90 degrees around the vertical before the dock rotation.
        rot = (s*a,-s*b,-c, b,a,0, c*a,-c*b,s)
        if shape==2 and w==h:  # face-on coin or circular badge
            w,d=d,w
            rot=(-c,0,-s,0,1,0,s,0,-c)
        matrix = "".join(f'<R{i//3}{i%3}>{v:.8g}</R{i//3}{i%3}>' for i,v in enumerate(rot))
        collision=str(solid).lower()
        props=(f'<CoordinateFrame name="CFrame"><X>{px:.8f}</X><Y>{y}</Y><Z>{pz:.8f}</Z>{matrix}</CoordinateFrame>'
               f'<Vector3 name="size"><X>{w}</X><Y>{h}</Y><Z>{d}</Z></Vector3>'
               f'<bool name="Anchored">true</bool><bool name="CanCollide">{collision}</bool>'
               f'<bool name="CanQuery">{collision}</bool><bool name="CanTouch">false</bool>'
               f'<bool name="CastShadow">{collision}</bool><token name="shape">{shape}</token>'
               f'<Color3uint8 name="Color3uint8">{0xff000000+int(color,16)}</Color3uint8>'
               f'<token name="Material">{material}</token>')
        parts.append(item("Part",name,f"{unit}/{len(parts)}",props,child))

    part("Plinth",0,.41,0,23,.42,8,INK,solid=True)
    part("Back",0,5.4,-3.3,22.7,10,.7,INK,solid=True)
    part("Roof",0,10.65,.25,23.7,.95,9.3,STEEL,solid=True)
    part("Cap",0,11.21,.25,22.6,.26,8.6,WHITE)
    for x in (-11,0,11):
        part("Post",x,5.5,1.2,.64,10.1,5.5,STEEL,solid=True)
        part("Trim",x,6.4,4,.38,7.4,.12,WHITE)
    for side,op,title,tone,rim,accent in [
        (-1,"TradeSell","BÁN ĐỒ","FF8A33","FFDB59","BA482B"),
        (1,"TradeUpgrade","NÂNG CẤP","21CDC9","6CFFF5","2360B9")
    ]:
        x=5.65*side
        key=unit+op
        part("Apron",x,.32,6,9.7,.12,4,STEEL)
        for dx in (-4.7,4.7):
            part("Strip",x+dx,.41,6,.14,.05,4,rim,NEON)
        part("Welcome",x,.41,8,9.5,.05,.15,rim,NEON)
        part("Inset",x,5.9,-2.8,10.1,7,.5,accent)
        for n in range(-2,3):
            part("Slats",x+n*1.95,5.9,-2.49,1.78,6.8,.2,INK)
        part("Counter"+op[5:],x,2.04,2.55,10.45,3,2.65,INK,solid=True,child=prompt(key,op,title))
        part("Face",x,2.2,3.92,9.9,2.17,.24,tone,PLASTIC)
        part("Top",x,3.56,2.53,10.52,.35,3,WHITE)
        part("Glow",x,3.29,4.06,10.1,.13,.14,rim,NEON)
        for i in (-1,1):
            for j in range(3):
                part("Vent",x+i*(3.1+j*.49),2.08,4.08,.22,1,.1,accent,roll=-.32)
        part("Marquee",x,10.45,4.84,10.95,2.8,.62,tone)
        part("Title",x,10.45,5.18,10.56,2.42,.13,INK,child=label(key,title,rim))
        for j in range(9):
            part("Valance",x+(j-4)*1.18,8.82,4.46,1.18,.56,1.15,WHITE if j%2 else tone,PLASTIC)
        lamp=item("PointLight","KioskLight",key+"/light",color3("Color",rim)+
                  '<float name="Range">12</float><float name="Brightness">1.6</float>')
        part("Light",x,8.97,2,8,.13,.5,rim,NEON,child=lamp)
        # Floating service bot with two hands and a hinged antenna.
        part("Body",x,4.14,.12,2.6,2,1.85,tone,PLASTIC)
        part("VisorShell",x,6.08,.45,3.64,2.25,2.2,WHITE,PLASTIC)
        part("Visor",x,6.07,1.6,3.22,1.81,.25,INK,PLASTIC)
        for i in (-1,1):
            part("Ear",x+1.93*i,6.1,.4,.41,1.35,1.5,tone)
            part("Eye",x+.76*i,6.22,1.76,.34,.71,.1,rim,NEON)
            part("Hand",x+1.82*i,4.23,1.45,1,1,1,tone,PLASTIC,shape=0)
        part("Smile",x,5.69,1.76,.6,.13,.1,rim,NEON)
        part("Aerial",x+.45*side,7.65,.51,.14,1.24,.14,STEEL,roll=-side*.26)
        part("Tip",x+.59*side,8.25,.51,.52,.52,.52,rim,NEON,shape=0)
        part("Badge",x,2.05,4.23,2.94,2.94,.39,INK,shape=2)
        part("Crest",x,13.32,3.5,4.8,4.8,.8,INK,shape=2)
        for y,z,k in ((2.05,4.49,1),(13.32,4,1.68)):
            if side<0:
                part("Coin",x,y,z,2.38*k,2.38*k,.18,"FFB12E",shape=2)
                part("CoinStar",x,y,z+.14,1.03*k,1.03*k,.16,"FFF395",NEON,roll=.785)
            else:
                for j in (-1,1):
                    for i in (-1,1):
                        part("Chevron",x+i*.42*k,y+j*.37*k,z,1.19*k,.34*k,.22,rim,NEON,roll=-i*.62)
        if side<0:
            for j,n in enumerate((3,5,2)):
                for i in range(n):
                    part("Credits",x+2.48+j*.84,3.84+i*.2,2.7,.18,.74,.74,"FFE667" if i%2 else "FFAE33",roll=math.pi/2,shape=2)
        else:
            for i in range(3):
                part("PowerCell",x-3.9+i*.84,4.3,2.7,.65,1.12,.65,STEEL)
                part("Battery",x-3.9+i*.84,4.3,3.04,.42,.72,.08,rim,NEON)
    return item("Model","Market_"+unit,"model/"+unit,children="".join(parts))


def pack_market(xml):
    start='<!--MARKETS-->'
    end='<!--END_MARKETS-->'
    xml=re.sub(start+'.*?'+end,'',xml,flags=re.S)
    anchor='<string name="Name">LastCore</string></Properties>'
    if xml.count(anchor)!=1:
        raise ValueError("Cannot locate the LastCore model")
    markets=''.join(pavilion(unit) for unit in "ABCDEFGHIJKL")
    xml=xml.replace(anchor,anchor+start+item("Folder","TradeStations","folder",children=markets)+end)
    return xml.replace('name="ActionText">Kho, bán và nâng cấp<','name="ActionText">Mở kho và giao pin<')
