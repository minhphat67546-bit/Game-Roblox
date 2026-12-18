"""Dress the existing rooms in foundation coordinates, leaving every loot lid in place."""
import math
import re
from xml.etree import ElementTree as ET
from market import item, label, color3, NEON, METAL, PLASTIC

ROOMS = [
    ("Hospital", "Y TẾ", "45ECD9", "D6F5F9", (-1,)),
    ("Harbour", "CẢNG 02", "FF9B36", "E46429", (1,)),
    ("Orchard", "NHÀ KÍNH", "A9FC64", "259482", (-1, 1)),
    ("PowerStation", "ĐIỆN", "FFE452", "2B3E59", ()),
    ("FuelStop", "TIẾP NHIÊN LIỆU", "FF6751", "F6EBDA", (-1,)),
    ("Apartments", "KHU Ở", "FFBB87", "CB9B88", (-1, 1)),
    ("Radio", "LIÊN LẠC", "B097FF", "515BBB", (1,)),
    ("Salvage", "TÁI CHẾ", "61EEA7", "CB7842", ()),
]
CONTAINERS = {
    "Hospital": "Hộp cứu thương", "Harbour": "Kiện tiếp tế",
    "Orchard": "Hộp hạt giống", "PowerStation": "Hộp nguồn",
    "FuelStop": "Hộp dụng cụ", "Apartments": "Vali sơ tán",
    "Radio": "Tủ máy chủ", "Salvage": "Thùng tái chế",
}
DARK, STEEL, WHITE = '132942', '456480', 'E7F5FF'


def frame(x, y, z, rot):
    matrix = ''.join(f'<R{i//3}{i%3}>{v:.10g}</R{i//3}{i%3}>' for i, v in enumerate(rot))
    return (f'<CoordinateFrame name="CFrame"><X>{x:.9f}</X><Y>{y:.9f}</Y>'
            f'<Z>{z:.9f}</Z>{matrix}</CoordinateFrame>')


def move_desks(room, sides, c, s, ox, oz):
    # Swing the complete desk (including props and solid partitions) against
    # the side wall. Detect the original partition location before transforming.
    pattern = r'<CoordinateFrame name="CFrame">.*?</CoordinateFrame>'
    for side in sides:
        start = [m.start() for m in re.finditer('>Window</string>', room)][0 if side < 0 else 1]
        start = room.index('>Screen</string>', start)
        end = room.index('>Cabinet</string>', start)
        block = room[start:end]
        def local(cf):
            x, z = cf[0]-ox, cf[2]-oz
            return c*x-s*z, s*x+c*z

        def numbers(match):
            return [float(el.text) for el in ET.fromstring(match.group())]

        x, z = local(numbers(re.search(pattern, block)))
        if abs(x-21.5*side)<.01 and abs(z+.6)<.01:
            continue
        if abs(x-16*side)>.01 or abs(z+4)>.01:
            raise ValueError("Desk layout changed. Check its clearance before rebuilding.")

        def turn(match):
            cf = numbers(match)
            x, z = local(cf)
            u, v = side*(21.5-(z+4)), -.6+side*(x-16*side)
            r = cf[3:]
            return frame(ox+c*u+s*v, cf[1], oz-s*u+c*v,
                         [-side*t for t in r[6:]]+r[3:6]+[side*t for t in r[:3]])
        room = room[:start]+re.sub(pattern, turn, block)+room[end:]
    return room


def dress(name, title, glow, paint, foundation):
    c, s, ox, oy, oz = [float(foundation.findtext(k)) for k in ('R00','R02','X','Y','Z')]
    parts = []

    def add(tag,x,y,z,w,h,d,color,mat=PLASTIC,angle=0,ball=False,solid=False,child=''):
        a, b = math.cos(angle), math.sin(angle)
        rot = (c*a,-c*b,s,b,a,0,-s*a,s*b,c)
        cf = frame(ox+c*x+s*z,oy+y,oz-s*x+c*z,rot)
        hit = str(solid).lower()
        glass='<float name="Transparency">0.48</float>' if tag.startswith('Door') else ''
        data = (glass+cf+f'<Vector3 name="size"><X>{w}</X><Y>{h}</Y><Z>{d}</Z></Vector3>'
                f'<bool name="Anchored">true</bool><bool name="CanCollide">{hit}</bool>'
                f'<bool name="CanQuery">{hit}</bool><bool name="CanTouch">false</bool>'
                f'<bool name="CastShadow">{hit}</bool><token name="shape">{0 if ball else 1}</token>'
                f'<Color3uint8 name="Color3uint8">{0xff000000+int(color,16)}</Color3uint8>'
                f'<token name="Material">{mat}</token>')
        parts.append(item('Part',tag,'rooms/'+name+str(len(parts)),data,child))

    def strip(x,y,z,w,h,d):
        add('Guide',x,y,z,w,h,d,glow,NEON)

    def orb(x,y,z,r,color,lit=False):
        add('Orb',x,y,z,r,r,r,color,NEON if lit else PLASTIC,ball=True)

    def arch(x,z,width,height):
        for sign in (-1,1):
            add('Frame',x+sign*width/2,height/2+.6,z,.52,height,.68,paint,METAL)
            strip(x+sign*width/2,height/2+.6,z+.36,.19,height-.4,.06)
        add('Beam',x,height+.58,z,width+.55,.55,.7,DARK)
        strip(x,height+.28,z,width-.7,.1,.66)

    if name.startswith('Turbine'):
        # Mounted on the rear bulkhead, away from the lid and the interaction area.
        for x in (-6.4,6.4):
            add('Housing',x,7.92,-11.64,8.6,8.6,.66,DARK,METAL)
            for i in range(4):
                add('Rotor',x,7.92,-11.15,7.25,.58,.3,paint,METAL,i*math.pi/4)
            orb(x,7.92,-10.94,1.65,glow,True)
            strip(x,12.11,-11.2,8.32,.22,.38)
        return item('Model',name,'rooms/'+name,children=''.join(parts))
    if name=='Corona':
        # A travelling ring of light between the suspended cell and the outer halo.
        for j in range(24):
            a=j*math.pi/12
            add('Beacon',17*math.cos(a),24+3*math.sin(a),17*math.sin(a),
                1.12,2.72,1.12,glow if j%3==0 else paint,NEON)
        return item('Model',name,'rooms/'+name,children=''.join(parts))

    lamp = item('PointLight','RoomLight',name+'/lamp',color3('Color',glow)+
                '<float name="Brightness">0.85</float><float name="Range">19</float><bool name="Shadows">false</bool>')
    add('Luminaire',0,14,-5,6,.22,1,glow,NEON,child=lamp)
    add('Sign',0,13.85,9.4,16,2.7,.36,DARK,child=label(name,title,glow))
    for sign in (-1,1):
        add("DoorLeft" if sign<0 else "DoorRight",sign*2.59,6.06,8,5.16,10.75,.24,glow)
        strip(sign*15.5,13.6,9.3,14,.36,.32)
        add('Jamb',sign*5.9,6,9.35,1.25,11.8,1.15,paint,METAL)
        strip(sign*5.9,6,9.98,.29,10.4,.15)
        strip(sign*3.48,.61,-2,.18,.055,18)
    # Non-solid, flush fronts. Keep the actual lid, its power light and distance
    # checks in place. From the room the front of each case faces positive Z.
    for x in (-16.5,16.5):
        def badge(tag,dx,y,w,h,col,angle=0):
            add(tag,x+dx,y,-12.025,w,h,.13,col,PLASTIC,angle)
        if name in ('Hospital','Apartments','FuelStop'):
            tint=WHITE if name=='Hospital' else DARK
            for j in (-1,1):
                add('HandlePost',x+j*1.15,4.91,-14.4,.29,1,.48,tint,METAL)
            add('CarryHandle',x,5.36,-14.4,2.6,.34,.48,tint,METAL)
        if name=='Hospital':
            badge('FirstAid',0,2.05,1.95,1.95,WHITE)
            for w,h in ((1.45,.46),(.46,1.45)):
                add('MedCross',x,2.05,-11.91,w,h,.13,'EC2846')
            for side in (-1,1):
                badge('Latch',1.98*side,2.1,.46,2.5,WHITE)
        elif name=='Harbour':
            for side in (-1,1):
                badge('TieDown',1.68*side,2.54,.27,3.94,DARK)
                add('Webbing',x+1.68*side,4.53,-14.25,.27,.18,4.57,DARK)
                badge('LiftArrow',.41*side,2.13,1.36,.38,WHITE,-side*.71)
            badge('LiftStem',0,1.67,.38,1.2,WHITE)
        elif name=='Orchard':
            for j in (-1,1):
                add('Sprout',x+j*.78,5.08,-14.4,1.87,.64,.74,'9FEB57',angle=j*.61)
            for side in (-1,1):
                badge('SeedLeaf',side*.68,2.09,1.47,.69,'C1FA64',side*.55)
            badge('Seedling',0,1.44,.24,1.06,WHITE)
        elif name=='PowerStation':
            for j in (-1,1):
                add('TerminalBase',x+j*1.92,4.76,-14.4,1.24,.64,1.46,DARK,METAL)
                add('TerminalPin',x+j*1.92,5.19,-14.4,.74,.36,.85,glow,METAL)
            badge('PowerCell',0,2.08,3,2,DARK)
            for j in range(3):
                add('Charge',x+(j-1)*.81,2,-11.92,.56,1.13,.13,glow)
            badge('Terminal',1.66,2.08,.36,.76,DARK)
        elif name=='FuelStop':
            badge('Mallet',-.18,1.75,.39,1.93,WHITE,-.69)
            badge('HammerHead',.48,2.55,1.76,.67,WHITE,-.69)
            for j in (-1,1):
                badge('Latch',j*1.85,3.4,.63,1.5,DARK)
        elif name=='Apartments':
            for side in (-1,1):
                badge('SuitcaseBelt',1.6*side,2.03,.4,2.98,'613B38')
                add('Buckle',x+1.6*side,2.48,-11.90,.71,.58,.13,'FFDE86')
            badge('TravelTag',.65,1.82,.84,1.18,WHITE,-.35)
        elif name=='Radio':
            for j in (-1,1):
                add('Antenna',x+j*2.6,5.39,-14.46,.22,2,.22,DARK,METAL)
                orb(x+j*2.6,6.36,-14.46,.41,glow)
            for j in range(3):
                badge('ServerBay',0,1.38+j*.62,3.67,.4,DARK)
                add('Port',x+1.4,1.38+j*.62,-11.9,.33,.19,.15,glow)
        else:
            for j in (-1,1):
                add('RecyclerFin',x+j*1.9,4.98,-14.4,1.32,1.08,3.94,paint,METAL,j*.29)
            for i in range(3):
                a=i*math.tau/3
                badge('Recycler',math.sin(a)*.78,2.05+math.cos(a)*.78,1.51,.48,glow,-a)
    # Reuse the two cabinet collision volumes, dressing their faces differently.
    if name not in ('Hospital', 'Apartments'):
        for x in (-5.1, 5.1):
            add('Housing',x,3.47,-15.12,9.34,6.25,.35,paint,METAL)
            if name=='Harbour':
                for dx in range(-4,5,2):
                    add('Rib',x+dx,3.5,-14.89,.31,5.8,.24,DARK)
                add('Serial',x,4,-14.64,4,2,.25,DARK,
                    child=label(name+str(x),'A • 03' if x<0 else 'B • 04',WHITE))
            elif name=='Orchard':
                for y in (1.5,4):
                    add('Nursery',x,y,-14.7,8.9,.74,.9,WHITE)
                    for dx in (-2.3,2.3):
                        orb(x+dx,y+.89,-14.52,1.55,'65CD47')
                    strip(x,y+1.99,-14.62,8.8,.12,.78)
            elif name in ('Radio','PowerStation'):
                add('Readout',x,3.5,-14.88,8.8,5.55,.28,DARK)
                for j,h in enumerate([2.5,3.4,1.9,2.8,4.1,3.6,2.1]):
                    strip(x-3+j,1.2+h/2,-14.7,.51,h,.14)
            else:
                for y in range(2,6):
                    add('Vent',x,y,-14.81,7,.55,.22,DARK)
                strip(x,5.96,-14.8,7,.25,.16)
    if name=='Hospital':
        add('ScanLine',-10.7,4.25,0,4.6,.12,.3,glow,NEON)
        for z in (2,-1.8):
            arch(-10.7,z,6.4,7.1)
        add('Scanner',-10.7,1.7,0,4,2.2,8,STEEL,solid=True)
        add('Bed',-10.7,3.01,0,4.36,.5,8.25,WHITE)
        add('Pillow',-10.7,3.56,-2.8,3.55,.57,1.64,glow)
        for x in (-16,16):
            add('Panel',x,8.6,-18.7,6,6,.66,WHITE)
            for w,h in [(4,1.2),(1.2,4)]:
                add('Cross',x,8.6,-18.26,w,h,.28,'FF465C',NEON)
        # Triage assistant at the right of the entrance, out of the loot path.
        orb(8.7,4.9,2.7,3,WHITE)
        add('Visor',8.7,5,3.96,2.62,1.1,.53,DARK)
        for x in (8.15,9.25):
            strip(x,5,4.25,.26,.57,.1)
        add('Medic',8.7,2.65,2.7,2.25,2.1,1.85,WHITE)
        for w,h in ((1.25,.38),(.38,1.25)):
            add('Badge',8.7,2.7,3.68,w,h,.12,'FF5065',NEON)
        strip(8.7,1.5,2.7,1.74,.22,1.5)
        add('Monitor',0,10,-18.65,16,6,.8,DARK)
        for x,y,w,a in [(-5,10,4,0),(-2.5,11,2.3,1.11),(-1.4,10.4,3.42,-1.19),(0,9.4,2,.73),(3.6,10,6,0)]:
            add('ECG',x,y,-18.1,w,.22,.1,glow,NEON,a)
    elif name=='Harbour':
        add('Belt',10,1.94,-.3,6.4,2.7,10.9,DARK,solid=True)
        for z in range(-5,5):
            add('Roller',10,3.37,z,6.25,.25,.62,STEEL,METAL)
        for z,x in [(-3,10),(2,9)]:
            add('Freight',x,4.99,z,3.6,3,3.4,paint,solid=True)
            for dx in (-1,1):
                add('Strap',x+dx,5,z,.24,3.08,3.49,WHITE)
        add('Gantry',0,13,-10,43,1.22,1.6,paint,METAL)
        for x in (-4,-2):
            add('Cable',x,11,-10,.24,4,.24,DARK)
            add('Claw',x,8.8,-10,.65,2.4,.7,glow,METAL,(x+3)*.5)
    elif name=='Orchard':
        for x in [-11,11]:
            add('Trough',x,1.62,-1,5.5,2,10,paint,solid=True)
            add('Water',x,2.65,-1,5,.22,9.6,'43DCCF')
            for z in [-4,-1,2]:
                add('Stem',x,4,z,.45,3,.46,'39894F')
                for j in [-1,1]:
                    add('Leaf',x+1*j,5,z,2.9,1,1.9,'73CE54',angle=.62*j)
                orb(x,6,z,1.26,'FFBE38',True)
            strip(x,11,-1,1,.28,10)
        for x in [-12,12]:
            add('Vine',x,12-abs(x)%3,-18.6,.61,4+abs(x)%4,.5,'77BC52')
            orb(x,10-abs(x)%3,-18.45,1.52,glow)
    elif name=='PowerStation':
        for x in (-6,0,6):
            add('Transformer',x,10,-17,3.4,7,3,DARK,METAL)
            for y in range(7,14,2):
                strip(x,y,-17,3.65,.6,3.4)
        for j in range(6):
            add('Hazard',-4+j*1.6,.65,4,.78,.08,2.7,glow)
    elif name=='FuelStop':
        add('Shuttle',-10,3.3,0,4,3.3,9,WHITE,METAL,solid=True)
        add('Cockpit',-10,5,1,3,1.7,4,'245886')
        for j in [-1,1]:
            add('Wing',-10+j*3,2.85,-1,3.7,.8,5,paint,angle=.19*j)
            add('Engine',-10+j*4,3.2,-2,1.4,1.65,6,DARK,METAL)
            strip(-10+j*4,3.2,1.15,1.2,1.42,.24)
    elif name=='Apartments':
        add('Sofa',10,1.6,-1,6.9,2,4,'E88E6A',solid=True)
        add('Cushion',10,3.3,-2.6,6.9,3,1.1,'FDA384')
        for x in (7,13):
            add('Arm',x,2.6,-1,1,2,4,paint)
        add('Rug',10,.61,3,8,.05,4,'FDE097')
        add('Suitcase',-10,2,-2,4,3,2,'518FCA',solid=True)
        add('Handle',-10,3.8,-2,2,.6,.4,DARK)
        for x in (-13,-9,-6):
            orb(x,1.46,2,1.78,glow if x==-9 else 'F67985')
        add('Screen',0,10,-18,14,6,.5,DARK)
        orb(0,10,-17.6,4.5,'4981CE')
        orb(4,11,-17.6,1.3,WHITE)
    elif name=='Radio':
        add('Console',10,2,-1,6,3,5,DARK,solid=True)
        strip(10,3.6,-1,5.6,.21,4.3)
        add('Planet',10,7,-1,4,4,4,'8196FF',NEON,ball=True)
        for i in range(12):
            a=i*math.pi/6
            add('HoloOrbit',10+3.3*math.cos(a),7+3.3*math.sin(a),-1,1.7,.12,.15,glow,NEON,a+math.pi/2)
        for x in (-6,6):
            add('Server',x,10,-17,2.7,7,2.6,DARK)
            for y in (8,10,12):
                strip(x,y,-15.62,1.65,.18,.12)
    elif name=='Salvage':
        add('Rail',0,13,-8,41,.84,1,paint)
        for x in (-8,8):
            add('RobotArm',x,10.6,-8,1.2,5.3,1.5,paint,METAL,.32)
            orb(x+.84,8,-8,1.83,STEEL)
            add('Magnet',x+.84,7,-8,3.5,1.14,2.55,DARK)
            strip(x+.84,6.3,-8,3.5,.26,2.5)
    return item('Model',name,'rooms/'+name,children=''.join(parts))


def pack_districts(xml):
    start,end='<!--DISTRICT_ART-->','<!--END_DISTRICT_ART-->'
    xml=re.sub(start+'.*?'+end,'',xml,flags=re.S)
    scenes=[]
    for index,(name,title,glow,paint,sides) in enumerate(ROOMS):
        a=xml.index(f'<string name="Name">{name}</string>',xml.index('>05_Districts<'))
        b=xml.index('>Cover</string>',a)
        room=xml[a:b]
        f=ET.fromstring(re.search(r'<CoordinateFrame name="CFrame">.*?</CoordinateFrame>',room).group())
        c,s,x,z=[float(f.findtext(k)) for k in ('R00','R02','X','Z')]
        for n in (index*2+1, index*2+2):
            key=f'Outer_{n:02d}'
            pos=room.index(f'<string name="Name">{key}</string>')
            prompt=room.index('<string name="ObjectText">',pos)+len('<string name="ObjectText">')
            end_text=room.index('</string>',prompt)
            room=room[:prompt]+f'{CONTAINERS[name]} · {n:02d}'+room[end_text:]
        scenes.append(dress(name,title,glow,paint,f))
        xml=xml[:a]+move_desks(room,sides,c,s,x,z)+xml[b:]
    foundry=xml[xml.index('>06_Foundry<'):xml.index('>07_Heart<')]
    for i in range(1,9):
        section=foundry[foundry.index(f'>Sector_{i:02d}<'):]
        section=section[section.index('>BunkerFloor<'):]
        f=ET.fromstring(re.search(r'<CoordinateFrame name="CFrame">.*?</CoordinateFrame>',section).group())
        scenes.append(dress(f'Turbine{i}', '', 'FF9546', '647F99', f))
    origin=ET.fromstring(frame(0,0,0,(1,0,0,0,1,0,0,0,1)))
    scenes.append(dress('Corona', '', 'FF374C', '7D2544', origin))
    anchor='<string name="Name">LastCore</string></Properties>'
    return xml.replace(anchor,anchor+start+item('Folder','DistrictArt','rooms',children=''.join(scenes))+end)
