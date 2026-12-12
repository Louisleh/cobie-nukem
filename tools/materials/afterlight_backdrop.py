"""Procedural paint for a storm break over the Cascades and a Douglas fir.
Rebuild with Python 3, Pillow and NumPy. No captured plates or attachments.
"""
from pathlib import Path
from random import Random
from math import sin, cos
import sys
sys.dont_write_bytecode=True
from afterlight import OUT, clamp, save, smooth, noise, np, Image
from PIL import ImageDraw


def mix(a,b,v):
    return a+(np.asarray(b)-a)*v[...,None]


def sky():
    # Longitude is signed about the shed gable. The panorama occupies the
    # first 62 degrees above the waterline. No polar singularity at the top.
    x=np.arange(4096,dtype=np.float32)[None,:]/4096
    h=np.arange(1024,dtype=np.float32)[:,None]/1024
    u=(x-.5)*6.2831853
    v=1.04-1.14*h
    r=np.random.default_rng(8931)
    def octave(f,g):return noise(x,h,r,f,g).astype(np.float32)
    # Scattered sunbreak between retreating cloud shelves. The brightest patch
    # deliberately misses the ball and the crosshair.
    spot=((u+.245)**2+((v-.31)*1.23)**2)**.5
    sh=.44*octave(12,4)+.29*octave(26,8)+.15*octave(63,19)
    a=x+.009*sh
    b=h+.041*sh
    curls=sum(k*noise(a,b,r,f,g).astype(np.float32) for k,f,g in [
        (.39,16,9),(.28,46,15),(.18,93,38),(.105,196,65),(.075,375,118),
        (.043,745,249),(.022,1563,542),(.012,2982,929)])
    glow=np.exp(-spot*3.35)
    window=np.exp(-spot**2*6.)
    sky=mix(np.array([.87,.6,.475]),[.088,.215,.36],smooth((v-.04)*1.72))
    sky=sky+glow[...,None]*[.60,.44,.176]
    density=smooth((v-.07)*3.6+sh*.44+.91*curls-.32*window)
    folds=smooth(.54+.59*curls-.32*sh)
    light=smooth((np.roll(density,-37,axis=0)-density)*.87+.35+folds*.4)
    bank=mix(np.array([.051,.104,.196]),[.36,.472,.58],light)
    bank+=glow[...,None]*[.28,.13,.066]
    silver=clamp(1-abs(density-.36)*1.82)*window
    col=mix(sky,bank,density)+silver[...,None]*[.21,.15,.093]
    col+=((.92*np.exp(-spot*15)+.48*np.exp(-spot**2*1900))*(1-.72*density))[...,None]*[1,.774,.46]
    # Tail of rain, a scalloped snowline, three receding layers of foothills.
    col+=.036*octave(580,3)[...,None]*clamp(.42-v)[...,None]
    for layer in range(3):
        rr=np.random.default_rng(7533+layer)
        heights=sum(amp*noise(x,np.zeros_like(x),rr,f,1) for f,amp in [
            (10,.044),(24,.026),(51,.013),(121,.007),(261,.0035),(588,.0025),(1440,.0012)])
        peak=np.exp(-((u-.42)**2)/.072)
        edge=.195-.039*layer+heights+.12*peak*(layer==0)
        base=np.array([[.23,.31,.397],[.13,.235,.32],[.045,.145,.218]][layer])
        facet=np.roll(heights,6,axis=1)-np.roll(heights,-6,axis=1)
        rock=base+clamp(facet*6+.34*curls+.17)[...,None]*[.12,.13,.145]
        if layer==0:
            snow=smooth((v-.198+.022*curls-.018*sh+facet*.67)*25)
            rock+=snow[...,None]*[.34,.305,.28]
        rock+=glow[...,None]*[.5,.30,.162]
        rock+=clamp((edge-v)*2.)[...,None]*[.17,.215,.265]
        col=mix(col,rock,smooth((edge-v)*660))
    col=mix(col,[.044,.102,.173],smooth((v-.80)*4.18))
    save('squall',col)


def tree():
    # Shells and spurs, then needles on the sun side of each spray. Two
    # crowns in one atlas avoid clone silhouettes along the fence.
    canvas=Image.new("RGBA",(2048,2048))
    d=ImageDraw.Draw(canvas)
    for index in range(2):
        seed=Random(578+index*112)
        cx=512+index*1024
        def spine(t):return cx+12*sin(4*t+index)*t
        for j in range(220):
            t=j/220
            y=2047-2000*t
            d.line((spine(t),y,spine(t+.005),y-10),fill=(67,60,50),width=int(44*(1-t)**1.24)+2)
        for i in range(274):
            t=.135+.865*i/274.
            x0=spine(t)
            y0=2047-t*1992
            sign=1 if i%2==0 else -1
            az=seed.random()*3.14159
            l=(430*(1-t)**.59+7)*seed.uniform(.42,1.13)*(1.15-.31*index)
            sag=l*seed.uniform(.08,.36)*(1.16-t)
            lift=l*seed.uniform(.09,.34)
            a=sin(az)*.84+.16
            light=(.32+.68*seed.random())*(1.08 if sign<0 else .84)
            ink=np.array([21,48,51])+light*np.array([21,41,32])
            last=x0,y0
            for k in range(31):
                f=k/30.
                x=x0+sign*l*f*a
                y=y0+sag*sin(f*2.7)-lift*f**4+seed.uniform(-3,3)
                d.line((*last,x,y),fill=tuple((ink*.71).astype(int)),width=int(l*.016*(1-f))+3)
                last=x,y
                for side in [-1,1]:
                    size=seed.uniform(.07,.26)*l*(1-.66*f)
                    vx=sign*size*seed.uniform(.46,1.12)
                    vy=side*size*seed.uniform(.36,1.02)-size*.28
                    tint=tuple((ink*seed.uniform(.71,1.12)).astype(int))
                    d.line((x,y,x+vx,y+vy),fill=tint,width=int(size*.155)+2)
                    for part in range(8):
                        q=part/8.
                        ex,ey=x+q*vx,y+q*vy
                        d.line((ex,ey,ex+vx*.3,ey+vy*.25+seed.uniform(-.21,.28)*size),
                               fill=tint,width=int(size*.086)+1)
                    if k>19 and side<0:
                        d.line((x+vx*.65,y+vy*.65,x+vx,y+vy),fill=tuple((ink*1.42).astype(int)),width=3)
    canvas.resize((1024,1024),Image.Resampling.LANCZOS).save(OUT/'douglas.png')


if __name__=='__main__':
    tree()
    sky()
