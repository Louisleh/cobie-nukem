"""Author the Afterlight surfaces. Run --graphs to seed Material Maker sources.
Normal run reads the edited graph palette and relief. All pattern coordinates
wrap on both axes. No screenshots or third party source plates are involved.
The second map packs two slope normals and roughness for Compatibility.
"""
from pathlib import Path
import json
import sys
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets"
SOURCE = ROOT / "source/material_maker"
OUT = ROOT / "textures/materials/afterlight"
FAMILIES = {
    # dark grain, paint, raised edges, repeat, slope, roughness, metallic
    "parquet": ("342426", "a4613e", "ebbc7a", 16, 0.24, .48, .05),
    "culvert": ("17232c", "536672", "acbfc0", 4, .39, .57, .28),
    "vitreous": ("1e343c", "819899", "d4ddd2", 3, .21, .39, .26),
    "casework": ("111d28", "495262", "b39c7c", 2, .38, .46, .48),
    "dugout": ("1d2831", "475459", "97a09a", 8, .25, .66, .19),
    "pitch": ("092533", "18634f", "88ad69", 48, .34, .71, .02),
}

def seed_graph(name):
    low, mid, high, rep, strength, rough, metal = FAMILIES[name]
    doc = json.loads((SOURCE / "salmon_wet_municipal.ptex").read_text())
    doc.update(name="afterlight_"+name, label="Afterlight / "+name.title())
    pat, col, norm, surface = (n["parameters"] for n in doc["nodes"])
    pat.update(x_scale=rep, y_scale=rep if name != 'parquet' else 2)
    for sample, rgb in zip(col["gradient"]["points"], (low,mid,high)):
        sample.update({k:round((v/255.)**2.2,6) for k,v in zip("rgb",bytes.fromhex(rgb))})
    norm["amount"] = strength
    surface.update(roughness=rough,metallic=metal,normal_scale=strength)
    return json.dumps(doc,indent=2) + '\n'

def clamp(t):
    return np.clip(t,0,1)

def smooth(t):
    t=clamp(t)
    return t*t*(3-2*t)

def pulse(d,w,b=.001):
    return smooth((w+b-abs(d))/(2*b))

def grid(v):
    return abs((v+.5)%1-.5)

def noise(u,v,n,rx,ry=None):
    ry=ry or rx
    px=u*rx
    py=v*ry
    field=n.normal(size=(ry,rx)).astype(np.float32)
    i=np.floor(px).astype(np.int32)
    j=np.floor(py).astype(np.int32)
    a=smooth(px-i)
    b=smooth(py-j)
    return ((1-a)*(1-b)*field[j%ry,i%rx]+a*(1-b)*field[j%ry,(i+1)%rx]
           +(1-a)*b*field[(j+1)%ry,i%rx]+a*b*field[(j+1)%ry,(i+1)%rx])

def save(name, c):
    Image.fromarray((clamp(c)*255+.5).astype('uint8')).save(OUT/(name+'.png'),compress_level=7)

def bake(name, index, size=1024):
    doc=json.loads((SOURCE/("afterlight_"+name+".ptex")).read_text())
    pat,col,norm,mat=(m["parameters"] for m in doc["nodes"])
    rgb=np.array([[p[k]**(1/2.2) for k in 'rgb'] for p in col["gradient"]["points"]])
    u,v=np.meshgrid(*([(np.arange(size,dtype=np.float32)+.5)/size]*2))
    n=np.random.default_rng(8700+index)
    def band(freq,fy=None): return noise(u,v,n,freq,fy)
    clouds=.44*band(4)+.28*band(11)+.17*band(29)+.09*band(81)
    dust=band(357)
    grit=n.normal(size=u.shape).astype(np.float32)
    pits=smooth((-grit-.7*dust-1.96)*2.1)
    grit=grit*.41+dust*.38
    rep=pat['x_scale']
    X=u*rep
    Y=v*pat['y_scale']
    fade=band(6,2)
    chip=smooth((band(119)+clouds-.22)*2.3)
    bolts=0
    warning=0
    if name=='pitch':
        # Tangled blades and a coarser broken thatch under the green.
        tips=band(460,126)
        fibers=noise(u+.012*band(4,9)+.0016*tips,v,n,520,79)
        hi=.18*grit+.42*fibers+.24*tips+.29*clouds
        tone=.43+.22*hi+.06*grit-.12*pits
        edge=0
    elif name=='parquet':
        # Offset planks, bookmatched maple, glue joints and occasional tacks.
        Y+=np.floor(X)*.377
        seam=np.minimum(grid(X),grid(Y)*8)
        wood=band(184,5)+.6*band(390,21)+.4*band(41,2)
        grain=np.cos(1180*u+3*wood+1.4*band(19,3))
        variation=n.uniform(-.112,.112,(2,rep))[np.floor(Y).astype(int)%2,np.floor(X).astype(int)]
        bolts=pulse(np.hypot(grid(X)-.21,(grid(Y)-.022)*8),.025,.008)
        cut=pulse(seam,.023,.014)
        edge=pulse(seam-.042,.011,.01)
        hi=.11*wood+.055*grain-.92*cut+.08*grit-.42*bolts
        tone=.46+variation+.062*wood+.048*grain+.1*clouds-.42*cut
    elif name=='dugout':
        Y=Y*.5
        X+=np.floor(Y)*.5
        seam=np.minimum(grid(X),grid(Y)*2)+.011*dust
        cut=pulse(seam,.022,.018)
        edge=pulse(seam-.05,.017,.014)
        m=n.uniform(-.10,.10,(rep//2,rep))[np.floor(Y).astype(int)%4,np.floor(X).astype(int)%rep]
        hi=.28*grit-.84*cut-.4*pits+.14*clouds
        tone=.53+m+.11*clouds+.06*grit-.24*cut-.16*pits+.04*band(103,4)
    else:
        x,y=grid(X),grid(Y)
        seam=np.minimum(np.minimum(x,y),(x+y-.105)*.707)
        cut=pulse(seam,.008,.003)+.86*(seam<-.008)
        bolster=np.hypot(x-.082,y-.082)
        bolts=pulse(bolster,.019,.004)
        edge=pulse(seam-.019,.008,.004)+pulse(bolster-.025,.003,.002)
        panel=n.uniform(-.045,.045,(rep,rep))[np.floor(Y).astype(int),np.floor(X).astype(int)]
        hi=.2*clouds+.065*grit-cut*.91+edge*.39-.45*bolts
        tone=.5+panel+clouds*.082+grit*.035-.37*cut-.30*bolts
        if name=='casework':
            channel=pulse(seam-.065,.005,.002)
            slots=pulse(y-.065,.018,.005)*pulse(grid(X*20),.27,.07)*(x>.17)
            banding=pulse(x-.12,.023,.004)*(y>.18)
            warning=banding*(grid(8*Y+6*X)<.275)*(1-.7*chip)
            hi+=-.4*channel-.6*slots
            tone+=-.19*channel-.38*slots-.10*banding
        elif name=='culvert':
            # Interleaved raised steel lozenges surrounded by recessed bolts.
            rib=clamp(1.25-abs(grid(10*(X+Y))*1.7)-abs(grid(10*(X-Y))*5.4))*(seam>.05)
            hi+=.4*rib+.08*grit-.15*pits
            tone+=.18*rib-.04*pits+.032*grit
        else:
            corner=(x+y<.22)*(x+y>.185)
            etch=pulse(x-.16,.003,.002)*(y>.38)
            hi+=-.16*etch-.14*corner
            tone+=-.15*etch-.22*corner+.02*band(44,77)
    tone+=.14*edge+.16*edge*chip+.045*grit-.12*bolts
    tone=clamp(tone)[...,None]
    albedo=rgb[0]+(rgb[1]-rgb[0])*clamp(tone*2)+(rgb[2]-rgb[1])*clamp(tone*2-1)
    if name=='casework':
        albedo=albedo*(1-warning[...,None])+warning[...,None]*[.78,.48,.16]
    dy,dx=[(np.roll(hi,1,axis=k)-np.roll(hi,-1,axis=k))*norm['amount'] for k in (0,1)]
    rough=clamp(mat['roughness']+.08*fade+.12*clouds+.04*grit-.135*edge)
    save(name,albedo)
    save(name+'_surface',np.dstack([.5+dx,.5+dy,rough]))

if __name__=='__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for i,key in enumerate(FAMILIES):
        if '--graphs' in sys.argv:
            (SOURCE/("afterlight_"+key+".ptex")).write_text(seed_graph(key))
        bake(key,i)
        print("Baked",key,flush=True)
