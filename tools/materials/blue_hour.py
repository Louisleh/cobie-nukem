"""Author Blue Hour scalar fields from coordinates. No source maps required.
Run python3 tools/materials/blue_hour.py from the Godot project with Pillow and NumPy.
Cartographic shapes deliberately simplified for the visible Pacific hemisphere.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]/"assets/textures/blue_hour"
ROOT.mkdir(parents=True,exist_ok=True)


def clamp(x):
    return np.clip(x,0.,1.)


def smooth(x):
    return x*x*(3.-2.*x)


def mix(a,b,t):
    return a+(b-a)*t


def noise(x,y,seed=0):
    rng=np.random.default_rng(seed)
    field=rng.random((512,512),dtype=np.float32)
    u,v=np.floor(x).astype(np.int32),np.floor(y).astype(np.int32)
    h=smooth(x-u)
    return mix(mix(field[v%512,u%512],field[v%512,(u+1)%512],h),
               mix(field[(v+1)%512,u%512],field[(v+1)%512,(u+1)%512],h),smooth(y-v))


def fbm(x,y,octaves,fade=.57,seed=800):
    weights=fade**np.arange(octaves)
    total=0.
    for i,w in enumerate(weights/weights.sum()):
        total=total+w*noise(x,y,seed+i)
        x,y=x*1.574-y*1.227,1.227*x+1.574*y
    return total


def island(x,y,points):
    on=np.zeros_like(x,dtype=bool)
    px,py=points[-1]
    for qx,qy in points:
        if qy!=py:
            on ^= ((py<y)!=(qy<y)) & (x < (y-py)*((qx-px)/(qy-py))+px)
        px,py=qx,qy
    return on


def globe():
    y,x=np.mgrid[90:-90:1024j,-270:90:2048j].astype(np.float32)
    ridges=fbm(.71*x,.71*y,5,.71,432)
    fine=fbm(x*.28,y*.28,6,.70,241)
    wet=fbm(x/19,y/19,6,seed=492)
    u=x+(ridges-.5)*(4.+abs(y)*.12)
    v=y+(fine-.5)*(5.+abs(y)*.070)
    # Sketch the Americas. The Earth rises to the right of the array.
    land=island(u,v,[(-169,66),(-159,71),(-138,69),(-127,71),(-115,67),(-83,71),(-87,64),
        (-98,60),(-95,54),(-80,51),(-78,58),(-80,63),(-71,61),(-64,54),(-54,50),(-61,46),
        (-66,47),(-71,42),(-75,39),(-77,35),(-81,32),(-80,25),(-82,26),(-84,30),(-89,29),
        (-95,29),(-97,26),(-96,19),(-92,18),(-90,21),(-87,21),(-89,16),(-84,15),(-83,10),
        (-80,8),(-78,9),(-74,11),(-69,12),(-63,10),(-54,5),(-49,0),(-44,-2),(-35,-5),
        (-40,-20),(-47,-24),(-51,-31),(-58,-35),(-63,-42),(-67,-53),(-73,-54),(-75,-48),
        (-71,-30),(-70,-18),(-77,-13),(-81,-6),(-80,0),(-77,4),(-78,7),(-84,9),(-94,15),
        (-106,20),(-113,30),(-114,30),(-110,22),(-115,27),(-118,33),(-123,38),(-124,47),
        (-128,52),(-135,58),(-142,60),(-151,59),(-164,55),(-159,59),(-167,62)])
    land |= island(u,v,[(-53,59),(-69,77),(-43,85),(-17,81),(-24,66)])
    land |= island(u,v,[(-86,23),(-80,23),(-74,20),(-79,20)])
    land |= island(u,v,[(-264,69),(-212,71),(-181,67),(-171,63),(-191,60),(-205,50),
         (-206,54),(-215,49),(-219,44),(-223,35),(-227,32),(-234,43),(-242,25),(-267,6)])
    land |= island(u,v,[(-247,-23),(-232,-12),(-218,-14),(-206,-26),(-215,-38),(-236,-32)])
    land |= (abs(v)>78) & (wet>.46)
    land |= v < -71
    # Orographic snow and dry coastal ranges.
    line=-116.-.64*(y-37.)+5.*np.sin(y*.14)
    andes=-74.+3.4*np.sin(y*.16)
    mountains=np.exp(-((u-np.where(y>14,line,andes))*.154)**2)
    height=clamp(.18*wet+.37*fine+1.42*mountains*ridges)
    dry=clamp(np.exp(-((abs(y)-29.)*.089)**2)*1.34-fine*.79+.2*mountains)
    ice=clamp((abs(y)-64+12*(fine+wet-1.))*.21+clamp(height-.69)*3.)
    # Spiral cloud fronts are separate from the terrain channel.
    a,b=x.copy(),y.copy()
    pressure=0.
    for sx,sy,size in [(-149,33,14),(-179,52,18),(-94,-29,16),(-114,-8,9),(-65,25,7),(-131,-54,12)]:
        dx=(x-sx)*.88
        dy=y-sy
        r=np.hypot(dx,dy)/size
        t=np.exp(-(r**1.4))*np.sign(sy)*5.36
        a+=dx*(np.cos(t)-1.)-dy*np.sin(t)
        b+=dx*np.sin(t)+dy*(np.cos(t)-1.)
        pressure+=.13*np.exp(-r*r*1.5)-.40*np.exp(-r*r*255)
    w=fbm(a*.13,b*.24,6,.61,951)
    storms=fbm(a*.049+w*.98,b*.19+w*.82,6,.74,46)
    cloud=smooth(clamp((storms+.32*w-.60+pressure+.06*(abs(y)/90.)) * 4.48))
    # RGB is original painted colour, A is the overlying water vapour.
    colors=[]
    for forest,sand,sea,shallow,snow in zip((41,88,68),(199,153,98),(7,28,68),(16,105,141),(244,249,255)):
        blue=mix(sea,shallow,clamp(wet*.93+fine*.18-.09)**2.35)
        green=mix(forest,sand,dry)*(.59+height*.58+fine*.31)
        colors.append(np.where(land,mix(green,snow,ice),blue))
    data=np.stack([*colors,14+cloud*241],axis=-1)
    # Keep the back meridian continuous.
    for i in range(20):
        data[:,i]=mix(data[:,-1],data[:,i],smooth(i/20))
    Image.fromarray(np.clip(data,0,255).astype(np.uint8)).save(ROOT/"blue_marble.png")


def periodic(size,period,seed):
    field=np.random.default_rng(seed).random((period,period),dtype=np.float32)
    p=np.arange(size,dtype=np.float32)*(period/size)
    k=p.astype(np.int32)
    t=smooth(p-k)
    rows=mix(field[:,k],field[:,(k+1)%period],t)
    return mix(rows[k],rows[(k+1)%period],t[:,None])


def terrain(size=2048):
    # R/G is the slope of granular crust. B stores aggregate at several
    # scales. A is a second height field with raised ejecta and impact pits.
    rng=np.random.default_rng(7046)
    strata=[periodic(size,2**i,333+i)-.5 for i in range(2,12)]
    aggregate=clamp(.47+sum(layer*w for layer,w in zip(strata,[.41,.39,.30,.29,.24,.23,.18,.11,.16,.22])))
    bumps=np.zeros((size,size),dtype=np.float32)
    for radius,count in [(108,6),(50,19),(30,43),(15,133),(8,445),(3,2700),(1,4500)]:
        for i in range(count):
            r=radius*rng.uniform(.74,1.33)
            cx,cy=rng.integers(0,size,2)
            d=int(np.ceil(1.76*r))
            indices=np.arange(-d,d+1)
            patch=np.ix_((indices+cy)%size,(indices+cx)%size)
            xx=indices[None,:]/r
            yy=indices[:,None]/(r*rng.uniform(.77,1.22))
            dist=np.hypot(xx,yy)+.19*(aggregate[patch]-.5)
            pit=smooth(clamp((1.-dist)*1.42))
            rim=np.exp(-((dist-.929)*6.17)**2)
            rough=rng.uniform(.65,1.10)
            bumps[patch]+=rough*(.19*rim-.24*pit)*(.4+.6*(r/124.)**.25)
    low=clamp(.53+.41*strata[0]+.34*strata[1]+.23*strata[2]+.13*strata[3]+.1*strata[4])
    height=4.3*aggregate+23*low+5.*strata[4]+2.5*strata[5]+1.42*strata[6]
    def slope(d):
        return clamp(.5+.072*(np.roll(height,1,d)-np.roll(height,-1,d)))
    data=np.stack([slope(1),slope(0),aggregate,clamp(.47+.22*aggregate+1.27*bumps)],axis=-1)
    Image.fromarray((data*255).astype(np.uint8)).save(ROOT/"aggregate.png")


if __name__=="__main__":
    globe()
    terrain()
