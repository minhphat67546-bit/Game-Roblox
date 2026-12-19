"""Workshop furnishings in local studs. Local +Z faces the entrance."""
from math import cos, sin, pi, atan2
from market import NEON

INK, SLATE, WHITE, BRASS = "142337", "526C84", "D6E9EE", "EBA254"
# (X, Z, yaw). Keep six studs clear in front of each latch for a walk-up.
BAYS = (
    ((-26,-17,-90), (9,-41,0)),     # optics alcove / behind the telescope
    ((-21,-41,0), (26,-28,90)),     # end of the track / crystal seam
    ((-25,-37,-55), (20,-13,180)),  # cargo corner / under the service loft
    ((-23,-13,180), (23,-40,30)),   # nursery nook / behind the long tank
    ((-7,-41,0), (26,-22,90)),      # chart recess / radio booth
    ((-26,-24,-90), (14,-40,0)),    # cold aisle / behind the pod bank
    ((-23,-40,-20), (26,-34,90)),   # compressor plinth / pipe chase
    ((-26,-30,-90), (21,-14,150)),  # firebrick recess / slag skip
)


def drum(p,name,x,y,z,height,width,color,*,solid=False,glow=False):
    p(name,x,y,z,height,width,width,color,shape=2,roll=pi/2,solid=solid,
      **({"material":NEON} if glow else {}))


def ring(p,x,y,z,r,shade):
    for j in range(20):
        a=pi*j/10
        p("Orbit",x+r*cos(a),y,z+r*sin(a),
          .16,.16,r*.325,shade,NEON,turn=a)


def observatory(p,tone,paint):
    # A telescope on its equatorial mount, pointing across a star field.
    p("StarField",0,8.5,-44.4,58,14,.55,"131636")
    for j in range(42):
        size=.14+(j%4)*.07
        p("Star",((j*23)%57)-28,2+(j*17%36)/3,-44,size,size,.18,
          tone if j%3 else WHITE,NEON,shape=0)
    for x,y in ((-21,10),(-10,5),(1,11),(16,8)):
        p("StarMap",x,y,-44,2.4,2.4,2.4,paint,shape=0)
        p("Halo",x,y,-42.8,4,.14,.14,"FCC77B",NEON,roll=.37)
    for radius in (8,10):
        ring(p,5,.78,-27,radius,tone)
    drum(p,"Plinth",5,1.45,-27,1.5,12,INK,solid=True)
    drum(p,"Rim",5,2.22,-27,.14,11,tone,glow=True)
    drum(p,"Pedestal",5,4.1,-27,3.7,7,paint,solid=True)
    p("Pivot",5,6.6,-27,5,5,5,SLATE,shape=0)
    for t,length,width,color in ((-8,3,2.3,BRASS),(-5,4,3,INK),(1,10,4,WHITE),
                                  (6,2,4.6,paint),(7.1,.3,4.1,tone),(-2,.6,4.2,BRASS)):
        p("Telescope",5+t*cos(.39),9.4+t*sin(.39),-27,length,width,width,color,
          shape=2,roll=.39)
    # The optical cabinet screens the side aisle from the doorway.
    p("OpticsCabinet",-14,5.1,-18,3,8.8,10,INK,solid=True)
    for n in range(3):
        for j in range(2):
            p("Eyepiece",-12,2.6+2.5*n,-20+4*j,1.3,2,2,BRASS,shape=2)
            p("Lens",-11.3,2.6+2.5*n,-20+4*j,.18,1.6,1.6,tone,NEON,shape=2)
    drum(p,"OrreryBase",-18,2.6,-35,4,8,paint,solid=True)
    p("Sun",-18,8,-35,4,4,4,"FFC073",NEON,shape=0)
    ring(p,-18,8,-35,6,tone)
    for j,c in enumerate((WHITE,paint,BRASS)):
        p("Moon",-18+6*cos(2*j),8,-35+6*sin(2*j),1.7,1.7,1.7,c,shape=0)


def geode(p,tone,paint):
    # A narrow-gauge tram disappearing into a sealed mine portal.
    for j in range(10):
        p("Sleeper",-13,.82,-11-3*j,9,.23,1,"724D47")
    for side in (-1,1):
        p("Rail",-13+3*side,1,-25,.42,.42,31,SLATE)
        p("PitProp",-21+6*side,6,-43,1.3,11,2,BRASS,solid=True)
    p("PitLintel",-21,12,-43,14,1.5,2,BRASS)
    p("Tunnel",-21,6,-44.3,12,11,.5,INK)
    for j in range(5):
        p("Shutter",-21,6+j,-44,11,.33,.5,SLATE)
    p("OreCart",-13,4.25,-23,11,5.4,8,"B97542",solid=True)
    for s in (-1,1):
        for dz in (-2.4,2.4):
            p("Wheel",-13+5.6*s,1.94,-23+dz,.7,2.4,2.4,INK,shape=2)
    p("CartLip",-13,7,-23,11.5,.55,8.5,BRASS)
    for x,z,y,m in ((-13,-23,7.2,.62),(14,-19,5,.93),(23,-40,3,.85),(-1,-39,3,.68)):
        if y!=7.2:
            drum(p,"Basalt",x,y/2+.42,z,y-.6,10*m,"233846",solid=True)
            drum(p,"Vein",x,y-.25,z,.26,10*m+.12,tone,glow=True)
        for j in range(-2,3):
            h=(10-abs(j)*2)*m
            dx=x+j*2.12*m
            depth=z+(abs(j)%2)*1.2
            color=(tone,"2195E1","80E9F5","29BAC9","5B7CCA")[j+2]
            p("Crystal",dx,y+h/2,depth,2.2*m,h,2.3*m,color,roll=-.19*j)
            p("Point",dx+j*.09*h,y+h-.22,depth,1.55*m,1.55*m,2.05*m,color,roll=pi/4)
            p("Glint",dx+.31,y+h*.64,depth+1.22*m,.16,h*.45,.14,tone,NEON,roll=-.19*j)
    for x in (-17,-13,-9):
        p("Brace",x,4.25,-18.9,.6,5.4,.45,INK)
    p("LoadPlate",-13,4.85,-18.57,4,1.6,.35,BRASS)
    for k in range(3):
        p("Warning",-14+k,4.85,-18.38,.46,1.42,.12,INK,roll=-.48)
    # Rock ribs frame the glowing mineral seam along the rear wall.
    for k in range(9):
        h=4+(7*k)%10
        p("Rock",-9+4.6*k,h/2+.75,-43,4.9,h,2.7,("2A4657","38596C","466479")[k%3],roll=.13*sin(k))
    for x in (7,14,21):
        p("DrillPipe",x,14.7,-27,33,1.5,1.5,SLATE,shape=2,turn=pi/2)


def shipyard(p,tone,paint):
    # Rolling bridge crane, hanging ion motor and ribbed freight containers.
    for x in (-13,13):
        p("GantryRail",x,15.3,-27,1.6,1.5,33,"DA8131")
        for z in (-15,-39):
            p("GantryLeg",x,8,z,1.6,15,1.6,SLATE,solid=True)
            for j in range(3):
                p("Caution",x,2+j*.85,z,1.65,.43,1.65,tone)
    p("Crane",0,14,-28,30,2,2.5,BRASS)
    for x in (-4,4):
        p("Hoist",x,11,-28,.32,6,.32,INK)
    for x,width,d,color in ((0,11,5.7,SLATE),(-6,2,4,INK),(6,2,6.5,paint),(-3,.65,6,BRASS),
                            (4,.65,6,BRASS),(7,.5,5.5,"5AE2FF"),(7.4,.4,4,INK)):
        p("IonDrive",x,8,-28,width,d,d,color,shape=2)
    for j in range(3):
        p("Vent",-6+6*j,8,-44,5,8,.5,INK)
        for k in range(5):
            p("Slat",-6+6*j,5.6+1.2*k,-43.6,4.5,.5,.42,SLATE)
    p("Lift",0,1.42,-28,16,1.45,8,INK,solid=True)
    for n in range(7):
        p("LiftStripe",n*2-6,2.18,-28,.9,.12,7,BRASS)
    for x,y,z,color in ((-21,4,-23,paint),(-21,10.6,-23,"496684"),(22,4,-34,"375174")):
        p("Freight",x,y,z,14,6.6,8,color,solid=True)
        for k in range(-3,4):
            p("Rib",x+k*2,y,z+4,.34,6.5,.44,INK)
        for dy in (-3,3):
            p("Corner",x,y+dy,z+4.1,14,.45,.44,SLATE)
    p("ServiceLoft",22,11.4,-15,17,1.3,10,SLATE,solid=True)
    p("LoftRim",22,11.24,-20.1,17,.4,.25,tone,NEON)
    for j in range(4):
        p("Spare",16.3+3.8*j,13.5,-14,3.55,2.9,3.5,paint if j%2 else SLATE)
    p("ServiceTools",14.6,5.75,-15,2,10.1,10,paint,solid=True)
    for j in range(5):
        p("Drawer",14.6,1.6+j*1.25,-9.92,1.6,.28,.2,tone)


def reef(p,tone,paint):
    # Two offset aquarium walls and a freestanding nursery, with a winding aisle.
    for x,z,w in ((-22,-32,16),(17,-25,21),(-9,-15,6)):
        p("TankBed",x,1.8,z,w,2.2,6,INK,solid=True)
        p("Lagoon",x,7.2,z-2.66,w,9.3,.66,"086781",solid=True)
        p("Water",x,7.2,z,w,9,5.4,"6CEDEC",solid=True,alpha=.77)
        p("TankCap",x,12,z,w+.5,.7,6.2,"5894A0")
        p("RoseLight",x,11.55,z+2.8,w,.16,.16,tone,NEON)
        for s in (-1,1):
            p("Seal",x+s*(w/2-.2),7.2,z+2.63,.43,9,.45,WHITE)
        for k in range(int(w/4)):
            a=x-w/2+2.5+4*k
            h=3+k%3
            c=(paint,"F5A35A","FB789E")[k%3]
            p("Coral",a,3+h/2,z,.67,h,.8,c)
            for s in (-1,1):
                p("Branch",a+s*.85,2.9+h*.75,z,.61,2.9,.65,c,roll=-s*.68)
                p("Polyp",a+s*1.7,4+h*.75,z,1,1,1,"FFD3B0",shape=0)
            for j in range(3):
                b=.23+.12*j
                p("Bubble",a+sin(k+j),8.4+j*1.14-(k%2),z+1,b,b,b,"A6FEFF",NEON,shape=0)
    p("Filter",-12.7,5.8,-14,2,10.2,8,"12627A",solid=True)
    for k in range(4):
        p("Valve",-12.7,3+1.8*k,-18.1,1.5,.4,.3,WHITE)
    for x,z in ((-5,-38),(5,-38)):
        drum(p,"Incubator",x,2.24,z,3.1,6,paint,solid=True)
        drum(p,"Culture",x,5.6,z,3.8,4.7,"62D5DF",solid=True)
        drum(p,"LidRing",x,7.7,z,.6,5.1,WHITE)
        drum(p,"Seal",x,4,z,.21,5,tone,glow=True)


def beacon(p,tone,paint):
    # Flight deck with a horseshoe of pilot seats and a standing radar plot.
    p("Chart", -6,6.5,-31,19,11.6,1.4,INK,solid=True)
    p("Glass",-6,7,-30.23,17,9,.17,"0D454D")
    for j in range(7):
        p("Grid",-13.5+2.5*j,7,-30.1,.09,9,.1,"288187")
    for y in (4,7,10):
        p("Grid",-6,y,-30,17,.09,.1,"288187")
    for j in range(7):
        x=-13+j*2.26
        y=7+2.5*sin(j*1.37)
        p("Signal",x,y,-29.8,.7,.7,.3,tone,NEON,shape=0)
        if j:
            dy=y-(7+2.5*sin((j-1)*1.37))
            p("Route",x-1.13,y-dy/2,-29.87,(2.26**2+dy**2)**.5,.13,.15,tone,NEON,
              roll=atan2(dy,2.26))
    for x,z in ((-21,-21),(-10,-24),(9,-23)):
        p("CaptainSeat",x,2.2,z,4,3,4,INK,solid=True)
        p("Cushion",x,3.8,z,4.1,.69,4.1,paint)
        p("SeatBack",x,5,z+1.7,4.3,5,.85,paint,solid=True)
        p("Headrest",x,7.8,z+1.7,3.2,1.2,1,WHITE)
        for s in (-1,1):
            p("Armrest",x+s*2,4.4,z,.53,1.2,3,SLATE)
    drum(p,"NavTable",13,2.5,-36,3.6,10,"224557",solid=True)
    drum(p,"Projection",13,4.38,-36,.14,9,"2AD2EF",glow=True)
    p("Planet",13,8.5,-36,6,6,6,"379ADA",shape=0)
    for k in range(3):
        ring(p,13,7+k*1.5,-36,3.35,"6BFFF2")
    p("Radio",16,6,-18,3,10.5,10,INK,solid=True)
    for j in range(5):
        p("RadioBand",14.4,2.6+1.7*j,-18,.4,1.4,9,SLATE)
        p("RadioDial",14.1,2.6+1.7*j,-15,.42,.86,.86,tone,NEON,shape=2)
    for x in (-23,0,23):
        p("Warning",x,14,-43,11,1.1,.5,paint)


def cryo(p,tone,paint):
    # Staggered banks of pressure vessels with insulated transfer lines.
    p("IceFloor",0,.72,-27,60,.04,34,"8AABBB")
    for x,z in ((-12,-19),(-12,-26),(-12,-33),(7,-26),(15,-26),(23,-26)):
        drum(p,"Freezer",x,6.45,z,11.5,6.6,"8DB6CC",solid=True)
        for y in (1.55,11.35):
            drum(p,"Collar",x,y,z,1.6,7,WHITE)
            drum(p,"Frost",x,y+.86,z,.21,6.8,tone,glow=True)
        p("Vacuum",x,6.5,z+3.15,3.3,6.6,.43,"193759")
        p("Coolant",x,6.5,z+3.41,2.5,5.9,.15,"3897CC")
        for j in range(3):
            p("Gauge",x-.61,8.6-j*.7,z+3.51,.55,.21,.14,WHITE,NEON)
        drum(p,"Tube",x,14,z,4.1,1.5,SLATE)
    for x in (-12,15):
        p("Supply",x,14.7,-26,32,1.5,1.5,paint,shape=2,turn=pi/2)
    for j in range(9):
        p("ThermalCurtain",-10+2*j,10.8,-42,1.88,9.6,1,"AADDFF",alpha=.39)
    for j in range(6):
        p("Mark",-4.4,.77,-14-5*j,.45,.06,3,WHITE)


def wind(p,tone,paint):
    # Axial fan, motor bank and a service chase behind the return duct.
    for z,d,c in ((-44,15,WHITE),(-43.6,14.1,INK),(-43.26,12,SLATE)):
        p("Turbine",1,8.5,z,.61,d,d,c,shape=2,turn=pi/2)
    for j in range(6):
        a=pi*j/3
        p("FanBlade",1+3.5*cos(a),8.5+3.5*sin(a),-42.61,5.3,2.3,.6,paint,roll=a+.4)
    p("Hub",1,8.5,-42,1,3,3,tone,NEON,shape=2,turn=pi/2)
    for j in range(13):
        x=j-6
        p("Grille",x+1,8.5,-41.3,.13,2*(46-x*x)**.5,.14,INK)
    for k in range(5):
        p("AirChannel",1,.76,-16-k*5,7,.11,2.7,INK)
        for n in range(6):
            p("VentSlat",-1.5+n,.84,-16-k*5,.34,.1,2.5,SLATE)
    for z in (-16,-27):
        p("CompressorFoot",-19,2,z,16,2.7,7,INK,solid=True)
        p("Compressor",-19,5.9,z,14,6.2,6.2,paint,shape=2,solid=True)
        for dx in (-6,0,6):
            p("Band",-19+dx,5.9,z,.72,6.6,6.6,WHITE,shape=2)
        p("Meter",-11.8,5.9,z,.6,3,3,tone,NEON,shape=2)
    for n in range(3):
        x=9+n*4
        drum(p,"Intake",x,7,-24,12.5,3.8,SLATE,solid=True)
        for y in (2,9,12):
            drum(p,"PipeFlange",x,y,-24,.7,4.1,paint)
        p("Return",x,13,-33,20,3.6,3.6,SLATE,shape=2,turn=pi/2)
        p("Elbow",x,13,-24,4,4,4,SLATE,shape=0)
        p("Flow",x,6,-22.1,.4,3.5,.18,tone,NEON)


def caldera(p,tone,paint):
    # Foundry facing a recessed glowing channel beneath the walkway.
    p("BrickKiln",-1,7.7,-40,21,14,9,"632F35",solid=True)
    p("KilnMouth",-1,6.3,-35.4,14,10,.5,INK)
    p("Ember",-1,6,-35.1,12,8,.22,"FF8131",NEON)
    for j in range(-3,4):
        p("Grate",-1+j*1.8,6,-34.86,.63,9,.33,"4E2D34")
    p("Throat",-1,11.5,-35,16,1.6,1.8,paint)
    p("Slag",-1,.76,-25,5,.1,20,"FF932A",NEON)
    for j in range(17):
        p("Walkway",-1,.86,-15-1.2*j,6,.13,.66,INK)
    for x in (-14,12):
        drum(p,"Chimney",x,8.2,-35,15,4.8,SLATE,solid=True)
        for y in (2,6,12):
            drum(p,"Band",x,y,-35,.77,5.1,BRASS)
    p("Firebreak",-16,5.4,-23,3,9.4,13,paint,solid=True)
    for j in range(5):
        p("Brick",-14.4,2+j*1.74,-23,.43,.5,12.6,"CE6546")
    for x,z in ((11,-14),(24,-29),(-24,-40)):
        drum(p,"Crucible",x,3.35,z,5.3,7,INK,solid=True)
        drum(p,"KilnRim",x,6,z,.62,7.5,BRASS)
        drum(p,"Melt",x,6.37,z,.14,6.2,"FF853E",glow=True)
        for s in (-1,1):
            p("Trunnion",x+s*3.6,4,z,1.3,2.3,2.3,SLATE,shape=2)


ROOMS=(observatory,geode,shipyard,reef,beacon,cryo,wind,caldera)
