"""Small sculpted trees using native branches and a layered, asymmetric canopy."""
import math
from random import Random
import re
from xml.etree import ElementTree as ET

from market import item, METAL
from city_blocks import Deck, prop

WOOD, LEAF = 512, 272
# Deep underside, midtones and young leaves. No neon on the foliage.
PALETTES = (
    ("296552", "43A27F", "61C688", "B3E780"),
    ("226055", "368B73", "4EC690", "83DEB2"),
    ("335738", "649743", "8EC853", "C1E578"),
    ("B75579", "E86C95", "FF94AE", "FFB6B7"),
    ("834242", "CD674D", "EB9650", "FFC467"),
)


def tree(model,x,z,height,palette,seed,y=0,planter=False,compact=False):
    rng=Random(seed)
    p=model.part
    colors=PALETTES[palette]
    bark="503F3A" if palette!=3 else "5C4145"
    size=height/14
    phase=rng.random()*math.tau

    def spray(px,py,pz,w,h,d,c,angle,tilt,tag="LeafPad"):
        # A SpecialMesh follows all three dimensions, unlike ball collision bounds.
        mesh=item("SpecialMesh","Foliage",model.key+"/leaves/"+str(len(model.parts)),
                  '<token name="MeshType">3</token><Vector3 name="Scale"><X>1</X><Y>1</Y><Z>1</Z></Vector3>')
        p(tag,px,py,pz,w,h,d,c,LEAF,turn=angle,roll=tilt,child=mesh)
        model.parts[-1]=model.parts[-1].replace('name="CastShadow">false','name="CastShadow">true')

    def limb(a,b,diameter,solid=False):
        vx,vy,vz=(u-v for u,v in zip(b,a))
        yaw=math.atan2(vz,vx)
        pitch=math.atan2(vy,math.hypot(vx,vz))
        width=diameter*size
        p("Bough" if not solid else "Rootstock",*(.5*(u+v) for u,v in zip(a,b)),
          math.dist(a,b)+width*.44,width,width,bark,WOOD,turn=yaw,roll=pitch,shape=2,solid=solid)

    if planter:
        radius=min(4.15,3.42*size)
        for lift,thick,dia,tone in ((.29,.78,1.92,"303F52"),(.84,.55,2,"B5C7C3"),(1.11,.15,1.81,"385A40")):
            p("Bed",x,y+lift,z,thick,dia*radius,dia*radius,tone,METAL,
              solid=True,shape=2,roll=math.pi/2)
        y+=1.14
        for j in range(3):
            theta=phase+j*2.1
            spray(x+.58*radius*math.cos(theta),y+.32,z+.58*radius*math.sin(theta),
                  radius*.74,.88,radius*.84,("508455","669E51","2C6A4B")[j],theta,.17,"GroundCover")

    def offset(a,lift,reach):
        return (x+reach*size*math.cos(a),y+lift*size,z+reach*size*math.sin(a))

    fork=offset(phase,4.9,.67)
    bend=offset(phase+2.7,8.4,.88)
    limb((x,y,z),fork,1.08,True)
    limb(fork,bend,.78)
    # Unequal lengths and heights keep the silhouette clear at eye level.
    spread=1.21 if not compact else .88
    levels=[(7.85,3.45),(8.9,3.64),(10.6,2.95),(12.6,.95)]
    if not compact:
        levels.insert(3,(11.1,3.26))
    for i,(level,reach) in enumerate(levels):
        a=phase+i*2.37+rng.uniform(-.36,.36)
        r=reach*rng.uniform(.86,1.2)*spread
        top=level+rng.uniform(-.48,.5)
        foot=fork if i<2 else bend
        end=offset(a,top,r)
        if not compact and i<3:
            joint=offset(a+.18,top-1.85,r*.59)
            limb(foot,joint,.53)
            limb(joint,end,.35)
        else:
            limb(foot,end,.47)
        dx,dy,dz=end
        w=rng.uniform(5.7,7.5)*size*spread
        d=rng.uniform(.69,.96)*w
        tilt=rng.uniform(-.23,.15)
        spray(dx,dy+.66*size,dz,w,rng.uniform(3.1,4.1)*size,d,
              colors[min(3,1+i//2)],a,tilt)
    if planter and not compact:
        # Short grass and fallen leaves on the rim of each bed.
        for j in range(4):
            a=phase+j*1.57
            spray(x+radius*.69*math.cos(a),y+.69,z+radius*.69*math.sin(a),
              .67,1.43,.53,colors[3] if j%2 else "AAD273",a,-.66,"Sprig")


def street_trees(xml):
    """Use the old roadside trunks as placement anchors, preserving map hierarchy."""
    # Only migrate the original street trees. The rooftop tower trim also uses 'Crown'.
    segments=[]
    for section,after in (("03_OuterRoads","04_Containment"),("05_Districts","06_Foundry")):
        a=xml.index(">"+section+"<")
        b=xml.index(">"+after+"<",a)
        part=xml[a:b]
        # Retain one invisible anchor per tree so repeated builds are identical.
        pattern=r'<Item class="Part" [^>]+><Properties><string name="Name">(?:Trunk|Crown|TreeAnchor)</string>.*?</Item>'
        def replace(match):
            raw=match.group()
            o=ET.fromstring(raw)
            if prop(o,"Name").text=="Crown":
                return ""
            cf=prop(o,"CFrame")
            x,z=float(cf.findtext("X")),float(cf.findtext("Z"))
            h=float(prop(o,"size").findtext("Y"))
            # Leave the inside kerb of the four new bypasses clear. Keep
            # the invisible anchor aligned with its trunk on repeated builds.
            radius=math.hypot(x,z)
            moved=section=="03_OuterRoads" and 241<radius<249 and math.atan2(x,-z)%(math.pi/2)<3*math.pi/32
            if moved:
                x,z=round(x*236/radius,9),round(z*236/radius,9)
                cf.find("X").text,cf.find("Z").text=str(x),str(z)
            segments.append((x,z,h))
            if prop(o,"Name").text!="TreeAnchor":
                prop(o,"Name").text="TreeAnchor"
                for key in ("CanCollide","CanTouch","CanQuery","CastShadow","Transparency"):
                    v=prop(o,key)
                    if v is None:
                        v=ET.SubElement(o.find("Properties"),"float" if key=="Transparency" else "bool",name=key)
                    v.text="1" if key=="Transparency" else "false"
                return ET.tostring(o,encoding="unicode")
            return ET.tostring(o,encoding="unicode") if moved else raw
        xml=xml[:a]+re.sub(pattern,replace,part,flags=re.S)+xml[b:]
    avenue=Deck("StreetTrees",0,0)
    for j,(x,z,h) in enumerate(segments):
        tone=(0,1,0,2,1,4,0,2)[j%8]
        tree(avenue,x,z,max(11,min(17,h*1.28)),tone,j+8000,compact=True)
    return xml,avenue.xml()
