"""Bake the six seamless directions and transparent celestial discs. No Roblox uploads."""
import json
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image,ImageDraw
import zstandard as zstd
ROOT=Path(__file__).resolve().parents[1]
folder=ROOT/'assets/space'
rng=np.random.default_rng(870)
noise=rng.standard_normal((96,96,96)).astype('f')
def fb(x,y,z,f,n=6):
    return sum(.56**i*map_coordinates(noise,[(a*f*2**i+31+i*7) for a in (x,y,z)],order=1,mode='grid-wrap') for i in range(n))
def col(k,c):
    return k[...,None]*np.array(c)
def clip(x):return np.clip(x,0,1)
def write(name,rgb,alpha):
    a=np.dstack((rgb,255*clip(alpha))).clip(0,255).astype('uint8')
    a[a[:,:,3]==0]=0
    blob=zstd.ZstdCompressor(level=12).compress(a.tobytes())
    (folder/(name+'.zst')).write_bytes(blob)
def uv(n):
    y,x=np.mgrid[:n,:n].astype('f')
    return (x+.5)*2/n-1,1-(y+.5)*2/n
def sky(name,d,u):
    s,t=uv(448)
    x,y,z=(np.array(d)[:,None,None]+np.cross(d,u)[:,None,None]*s+np.array(u)[:,None,None]*t)/np.sqrt(1+s*s+t*t)
    f=fb(x,y,z,3)
    g=fb(z,x,y,8)
    lat=y-.38*x-.28*z+.085*f
    w=np.exp(-abs(lat)*3.8)
    neb=w*clip(.44+.22*f+.22*g)**2
    dust=1-.8*np.exp(-abs(lat+.054*g)*23)
    rgb=np.array([3,6,17])+col(w,[6,9,19])+col(neb*dust,[33,60,116])+col(neb*clip(-x+g*.24),[96,9,15])
    rgb+=col(neb*clip(z),[0,45,25])
    # Sparse stars, more concentrated in the galactic band.
    p=rng.random(s.shape)
    b=np.where(p<.003+w*.025, rng.random(s.shape)**4*(135+160*w),0)
    stars=gaussian_filter(b,.42)+2*gaussian_filter(b,1.2)
    rgb+=col(stars,[.86,.91,1])
    if name=='East':
        # Precompose the entire ring on ONE opaque face. Independent transparent
        # planet planes can disappear where Roblox sorts two adjacent sky faces.
        rgb=saturn_face(rgb)
    write(name,rgb,np.ones(rgb.shape[:2]))

def saturn_face(stars):
    s,t=uv(896)
    rays=np.array([np.ones_like(s),t,s])
    az,el,roll=1.99,.45,-.33
    forward=np.array([np.sin(az)*np.cos(el),np.sin(el),-np.cos(az)*np.cos(el)])
    right=np.array([np.cos(az),0,np.sin(az)])
    up=np.cross(right,forward)
    dot=lambda axis: np.einsum('i,ihw->hw',axis,rays)
    depth=dot(forward)
    size=486/850*np.maximum(depth,.001)
    u=.5+dot(right*np.cos(roll)-up*np.sin(roll))/size
    v=.5-dot(right*np.sin(roll)+up*np.cos(roll))/size
    tile=planet('Saturn',[237,196,144],384)
    rgba=np.stack([map_coordinates(c,[v*384-.5,u*384-.5],order=1,mode='constant')
                   for c in tile.transpose(2,0,1)],axis=-1)
    y,x=np.nonzero(rgba[:,:,3])
    assert min(y.min(),x.min(),895-y.max(),895-x.max())>10, 'Saturn crosses a sky seam'
    background=np.asarray(Image.fromarray(stars.clip(0,255).astype('uint8')).resize((896,896),Image.Resampling.BICUBIC))
    return background*(1-rgba[:,:,3:])+rgba[:,:,:3]

def blast():
    # A single shared sprite. The live flash, shock wave and cooling are animated in Luau.
    x,y=uv(160)
    r=np.hypot(x,y)
    f=fb(x,y,r,5)
    heat=clip(1-r*1.65+f*.12)
    rgb=col(r*0+1,[255,53,4])+col(heat,[0,245,45])+col(heat**3,[0,110,235])
    alpha=clip(heat*3+np.exp(-r*3.4)*(1+.15*f))*clip((1-r)*5)
    write('Blast',rgb,alpha)
def earth():
    coast=Image.new('L',(2048,1024))
    draw=ImageDraw.Draw(coast)
    for feat in json.loads((folder/'ne_110m_land.geojson').read_text())['features']:
        geo=feat['geometry']
        for poly in ([geo['coordinates']] if geo['type']=='Polygon' else geo['coordinates']):
            for i,ring in enumerate(poly):
                draw.polygon([((lo+180)*2048/360,(90-la)*1024/180) for lo,la in ring],fill=255 if i==0 else 0)
    x,y=uv(768)
    x*=1.23;y*=1.23
    r=np.hypot(x,y)
    z=np.sqrt(clip(1-r*r))
    a=.32
    la=np.arcsin(clip((y*np.cos(a)+z*np.sin(a)+1)/2)*2-1)
    lo=np.arctan2(x,z*np.cos(a)-y*np.sin(a))+1.63
    m=map_coordinates(np.asarray(coast,dtype='f')/255,[(.5-la/np.pi)*1023,(.5+lo/(2*np.pi))%1*2047],order=1)
    f=fb(x,y,z,6,7)
    g=fb(y,z,x,32,5)
    land=col(.87+.14*f+.10*g,[95,122,107])+col(clip(1.1-abs(la-.4)*4+.2*f),[97,38,7])
    sea=col(1+.13*f,[10,61,125])+col(clip(1-abs(la)*1.9),[0,15,21])
    base=sea+(land-sea)*m[...,None]
    clouds=clip((fb(x+.045*f,y*1.8,z,11,7)+.37*g-.14)*.72)
    clouds=np.maximum(clouds,clip((abs(la)-1.12)*6+.2*f))
    base+=(np.array([216,233,255])-base)*clouds[...,None]*.92
    sun=clip(-x*.91+y*.36-z*.22+.06)
    rgb=base*(.16+.97*sun**.6)[...,None]+[2,6,15]
    rgb+=col((1-z)**1.8*(.32+sun),[60,168,255])
    rgb+=col(clip(g-1.03)*m*(1-sun),[255,125,37])
    # Ash canopies, scattered ember fronts and expanding luminous blast rings.
    for cx,cy,k in [(.06,.46,.11),(.51,.3,.15),(.32,.14,.082),(.52,-.21,.054),(-.18,.23,.072),(.14,-.34,.048),(.72,.42,.07)]:
        h=np.hypot(x-cx,(y-cy)*1.28)/k
        fire=clip((1-h+.26*g+.13*f)*2.1)
        halo=np.exp(-h*1.28)
        ring=np.exp(-abs(h-1.24+.038*g)*22)
        rgb+=col(halo,[345,53,3])+col(fire,[255,63,0])+col(ring,[174,49,5])+col(clip(1-h*3+.14*g),[255,244,168])
    rim=np.exp(-abs(r-1)*95)
    rgb+=col(rim,[86,189,248])
    outside=col(.36+.66*rim,[65,169,255])
    write('Earth',np.where((r<=1)[...,None],rgb,outside),np.where(r<=1,1,.68*rim+.3*np.exp(-abs(r-1)*17)))
def planet(name,tone,n=192):
    x,y=uv(n)
    r=np.hypot(x,y)
    if name=='Sun':
        f=fb(x,y,r,15)
        d=clip(r-.37)
        glow=np.exp(-8*d)
        disk=clip((.38-r)*250)
        rgb=col(glow**.38*(1+.07*f),[255,148,48])+col(disk,[110,96,133])+col(disk*clip(f),[0,28,95])
        rgb+=col(np.exp(-abs(y)*145)*(1-r),[125,89,50])
        write(name,rgb,clip(glow*1.55+.32*np.exp(-abs(y)*145)*clip(1-r)))
        return
    k=2.6 if name=='Saturn' else 1.12
    x*=k;y*=k;r*=k
    z=np.sqrt(clip(1-r*r))
    f=fb(x,y,z,4)
    b=.93+.09*f
    if name in ('Jupiter','Saturn'):
        t=y+.016*f
        b=1+.13*np.sin(t*21)+.074*np.sin(t*78)+.038*f+.055*np.cos(t*154)
        if name=='Jupiter':b-=.28*np.exp(-((x+.36)**2*37+(y+.26)**2*177))
    rgb=col(b*(.21+.85*clip(-x*.77+y*.32+z*.47)**.65),tone)+col((1-z)**2,[24,35,55])
    alpha=clip((1-r)*115)
    if name=='Saturn':
        d=np.hypot(x,y*4)
        ring=(d>1.32)&(d<2.33)&((r>1)|(y<0))
        rgb[ring]=col((.78+.1*np.cos(d*96)+.05*np.sin(d*46)),[248,211,173])[ring]
        alpha[ring]=np.where((d[ring]>1.94)&(d[ring]<2.035),.16,.88)
        return np.dstack((rgb*alpha[...,None],alpha))
    write(name,rgb,alpha)
if __name__=='__main__':
    earth()
    blast()
    for name,tone,n in [('Sun',None,384),('Mercury',[169,161,153],96),('Venus',[253,194,116],128),('Mars',[230,103,59],160),('Jupiter',[232,178,133],320),('Uranus',[121,223,232],128),('Neptune',[66,114,245],128),('Moon',[173,183,199],144)]:
        planet(name,tone,n)
    for name,d,u in [('North',[0,0,-1],[0,1,0]),('South',[0,0,1],[0,1,0]),('East',[1,0,0],[0,1,0]),('West',[-1,0,0],[0,1,0]),('Top',[0,1,0],[0,0,1]),('Bottom',[0,-1,0],[0,0,-1])]:
        sky(name,d,u)
