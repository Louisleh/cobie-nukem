"""Appeals • Salmon Creek lab, secret dog park and Walker gantry, authored in metres.

Use Blender 5.2 LTS with the adjacent build_salmon_raincheck_facility.py:
  blender -b --factory-startup --disable-autoexec --python-exit-code 1 \
      -P tools/blender/build_salmon_raincheck_appeals.py -- --output /private/tmp/appeals

Static material batches have identity transforms and a world-origin pivot.
The six named moving meshes use local pivots defined in MOTION. Art only.
No gameplay configuration, collision, physics, lights or navigation data.
"""
from argparse import ArgumentParser
from math import cos, sin, tau, pi
from pathlib import Path
from random import Random
import sys
sys.dont_write_bytecode = True

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import (
    X,Y,Z,PALETTE,PIVOTS,SOURCE,BATCHES,Part,make_mesh,finish,paw,
)

NAME = "salmon_raincheck_appeals"
MOTION = {
    "RaincheckTicket":(-4.055,3.774,-107.70), # X rotation, 36 degrees per digit
    "RaincheckScanner":(0,1.91,-109.55),     # Y travel +/- .68
    "RaincheckLottery":(31.56,3.26,-103),    # X rotation
    "RaincheckWingWest":(-1.59,9.03,-147.41),# Z rotation to -.55
    "RaincheckWingEast":(1.59,9.03,-147.41), # Z rotation to +.55
    "RaincheckPennants":(0,6.93,-165.77),    # Y scale .05 to 1
}
PIVOTS.clear()
PIVOTS.update(MOTION)
PALETTE.update({
    "paper":"faebc3","slip":"d7c994","seal":"b9522e","park":"526e48",
    "forest":"223e3d","lichen":"618661","fern":"3b6757","canvas":"e8b95e",
    "mist":"82aaaa","blue":"395d72","amber":"eba332","rope":"afa073",
})


def bone(part,c,s,u=X,v=Y,color="paper"):
    c = Vector(c)
    w = u.cross(v)
    part.panel([c+u*s*x+v*s*y for x,y in [(-.65,-.18),(.65,-.18),(.65,.18),(-.65,.18)]],color,w)
    for a in [-1,1]:
        for b in [-1,1]:
            part.disc(c+u*.71*s*a+v*.159*s*b+w*(.005+.002*b),.229*s,color,10,u,v)


def digit(part,c,value,s,up=Y):
    """Seven inset enamel bars on a mechanical number roll."""
    normal = X.cross(up)
    for i,segment in enumerate(("abcdef","bc","abged","abgcd","fgbc",
                                "afgcd","afgecd","abc","abcdefg","abfgcd")):
        if i != value:
            continue
        for k,x,y in [("a",0,.44),("b",.234,.22),("c",.234,-.22),
                      ("d",0,-.44),("e",-.234,-.22),("f",-.234,.22),("g",0,0)]:
            if k not in segment:
                continue
            axis,side = (X,up) if k in "agd" else (up,X)
            center = c+s*(X*x+up*y)
            part.panel([center+s*(axis*a+side*b) for a,b in
                        [(-.21,0),(-.161,-.045),(.161,-.045),(.21,0),(.161,.045),(-.161,.045)]],
                       "paper",normal)


def ticket():
    # A four-slot cast counter, suspended beside the inspection portal. The
    # wheel is tucked between the brow and sill so only one number reads.
    p = Vector(MOTION["RaincheckTicket"])
    cabinet = Part("Claims","Number dispenser • perpetual queue")
    x,y,z = p
    cabinet.box((x-1.385,y,z-.16),(4.33,1.428,1.32),"teal")
    cabinet.box((x-1.385,y,z+.54),(4.182,1.28,.136),"ink")
    for j in [-1,1]:
        cabinet.box((x-1.385,y+j*.556,z+1.03),(4.299,.37,.935),"iron")
        cabinet.box((x-1.385,y+j*.542,z+1.504),(4.253,.204,.044),"edge")
        cabinet.box((x-1.385,y+j*.518,z+1.536),(3.748,.043,.026),"ice")
        for xx in [x-3.338,x+.57]:
            if j>0:
                cabinet.box((xx,y,z+1.023),(.319,1.209,.921),"hood")
            cabinet.tube((xx,y+j*.452,z+1.485),(xx,y+j*.452,z+1.564),.061,"brass",8)
    for xx in [x-3.053,x+.173]:
        cabinet.tube((xx,4.411,z),(xx,4.758,z),.083,"iron")
    for i in [1,2,3]:
        q = p-i*.878*X
        cabinet.box(q+Z*.928,(.826,.839,.526),"shadow")
        digit(cabinet,q+Z*1.204,0,.717)
        cabinet.box(q+X*.439+Z*1.167,(.057,.861,.622),"brass")
    # The return half of the wheel is fully enclosed in its axle housing.
    cabinet.box((x,y-.133,z-.057),(1.317,2.056,2.173),"teal")
    cabinet.box((x,y-.742,z+.986),(1.313,.778,.871),"iron")
    cabinet.box((x,y-1.102,z+.025),(1.44,.162,2.419),"edge")
    for j in range(4):
        cabinet.box((x,y-.679-.101*j,z+1.428),(.842,.058,.053),"hood")
    roll = Part("RaincheckTicket","Ten numbered facets")
    # Local positive X turns the next higher number toward the player.
    for i in range(10):
        a = i*tau/10
        n = Z*cos(a)+Y*sin(a)
        up = Y*cos(a)-Z*sin(a)
        q = p+n*1.079
        roll.panel([q+X*u+up*v for u,v in [(-.408,-.350),(.408,-.350),(.408,.350),(-.408,.350)]],"hood",n)
        digit(roll,q+n*.005,i,.598,up)
    # An endlessly unclaimed paper slip sags from a brass nip, well overhead.
    cabinet.box((x-2.935,y-.54,z+1.53),(.615,.151,.063),"ink")
    cabinet.panel([Vector((x-2.781,y-.51,z+1.58)),Vector((x-3.13,y-.51,z+1.58)),
                   Vector((x-3.13,y-.886,z+1.613)),Vector((x-2.781,y-.886,z+1.613))],"paper",Z)
    paw(cabinet,Vector((x-2.958,y-.723,z+1.625)),.128,"seal")


def lab():
    ticket()
    carriage = Part("RaincheckScanner","Paired inductive scanner shoes")
    for s in [-1,1]:
        head = Part("Claims","Check-in inductors")
        x = s*2.75
        # The existing scanner uprights and sign remain the registration keys.
        head.box((x,1.872,-109.573),(.433,2.404,.068),"ink")
        head.box((x,1.87,-109.528),(.142,2.277,.035),"ice")
        for j in range(9):
            y = .803+j*.267
            head.box((x+s*.131,y,-109.498),(.093,.044,.069),"porcelain")
        for y in [.238,.488,3.301,3.563,3.816]:
            head.box((x,y,-110),(.68,.122,.832),"teal")
            head.box((x,y,-109.557),(.614,.052,.072),"safety")
        for j in range(6):
            y = .822+j*.427
            head.box((x+s*.275,y,-110.04),(.094,.265,.548),"iron")
            head.box((x+s*.334,y,-110.04),(.042,.126,.493),"jade")
        head.beam((x,3.261,-109.847),(s*1.917,3.91,-109.847),.257,.153,"edge",Z)
        head.beam((x,3.241,-109.69),(s*1.917,3.89,-109.69),.065,.049,"ice",Z)
        carriage.box((x,1.91,-109.394),(.482,.333,.118),"safety")
        carriage.box((x,1.91,-109.318),(.367,.222,.073),"shadow")
        carriage.box((x,1.91,-109.264),(.127,.126,.042),"glint")
        carriage.box((x,1.91,-109.23),(.089,.075,.041),"paper")
        line = Part("Claims","Pneumatic files and traveling forms")
        line.tube((s*4.24,4.455,-84.07),(s*4.24,4.455,-120.804),.112,"teal",10)
        for i in range(9):
            z = -86.7-i*3.994
            line.tube((s*4.24,4.455,z-.095),(s*4.24,4.455,z+.095),.175,"brass",10)
            line.box((s*4.24,4.626,z),(.116,.251,.121),"edge")
            if i in (5,6):
                continue
            # Down-facing chute lips and clipped, alternating carbon-copy forms.
            x = s*4.24
            line.box((x,4.256,z),(.74,.15,.193),"ink")
            line.box((x,4.212,z+.076),(.591,.103,.058),"amber")
            line.box((x,3.911,z),(.474,.544,.028),"paper" if i%2 else "slip")
            for j in range(3):
                line.box((x-.021,4.041-.078*j,z+.025),(.304,.026,.019),"iron")
            line.box((x+.089,3.752,z+.025),(.143,.074,.019),"seal")
        for i,z in enumerate([-87,-93,-99,-105,-111,-117]):
            if s>0 and i in (2,3):
                continue
            filebay = Part("Claims","Evidence bins • lab bay %s/%s"%(s,i))
            for bank in [-1,1]:
                zz = z+bank*.844
                for j in range(3):
                    y = 1.454+.604*j
                    color = ["teal","edge","blue","teal","jade"][(i+j+bank)%5]
                    filebay.box((11.224*s,y,zz),(.088,.534,1.41),color)
                    filebay.box((11.168*s,y+.047,zz-.186),(.041,.191,.611),"ink")
                    filebay.box((11.129*s,y+.055,zz-.186),(.041,.114,.491),"slip")
                    filebay.box((11.162*s,y-.146,zz),(.093,.06,.429),"iron")
                    if (i+j+bank)%3 == 0:
                        paw(filebay,(11.17*s,y+.013,zz+.424),.189,"paper",s*Z,Y)
            filebay.box((s*11.143,3.147,z),(.148,.31,3.15),"hood")
            for j in range(i+1):
                filebay.box((s*11.033,3.148,z+(j-.5*i)*.293),(.053,.136,.171),"ice")
        # Side-edge infill behind the existing low barrier. Guard the central
        # view of the gantry and the route to the lab release terminal.
        side = Part("Claims","Windowed isolation wall")
        side.box((s*8.52,.69,-122.247),(6.994,1.409,.205),"hood")
        side.box((s*8.52,4.275,-122.247),(6.994,1.003,.205),"teal")
        for i in range(5):
            x = s*(5.092+1.69*i)
            side.box((x,2.598,-122.236),(.134,2.515,.162),"edge")
            side.box((x,1.513,-122.123),(.171,.236,.088),"amber")
        side.box((s*8.52,1.421,-122.111),(6.974,.104,.09),"brass")
        side.box((s*8.52,3.787,-122.111),(6.974,.138,.09),"iron")
        side.box((s*8.52,3.986,-122.088),(4.314,.082,.126),"ice")
    lane = Part("Claims","Metered approach")
    for s in [-1,1]:
        for i in range(10):
            z = -89-i*2.64
            lane.box((s*1.519,.009,z),(.042,.012,2.419),"jade")
            for j in range(3):
                lane.box((s*1.776,.009,z-.145*j),(.27-.053*j,.014,.06),"mist")
    # A few muddy footprints break ranks for the secret dog park. No mesh
    # projects across the lab opening or follows the removable secret panel.
    for i in range(6):
        paw(lane,(5.26+i*.972,.014,-103.11+(-1)**i*.182),.243,"slip",-Z,-X)
    lane.box((0,4.255,-119.586),(5.812,.522,.084),"shadow")
    for end in [-1,1]:
        lane.box((end*2.797,4.562,-119.586),(.118,.39,.103),"edge")
    for j in [-1,1]:
        lane.box((j*1.917,3.739,-109.602),(.831,.054,.09),"ice")


def spruce(a,x,z,h,rng):
    """Asymmetric umbrellas of fir around the hollow, outside the floor."""
    a.tube((x,-.4,z),(x,.54*h,z),.14,"bark",7)
    for tier in range(4):
        y = h*(.19+.176*tier)
        peak = Vector((x+.12,y+h*.338,z-.044))
        radius = h*(.271-.042*tier)
        outline = []
        for i in range(8):
            t = tau*i/8 + tier*.4
            r = radius*rng.uniform(.71,1.08)
            outline.append(Vector((x+r*cos(t),y+rng.uniform(-.27,.19),z+r*sin(t))))
        for i in range(8):
            a.panel([outline[i-1],outline[i],peak],["forest","fern","park","lichen"][tier],Y)
        a.panel(outline,"forest",-Y)


def spectator(a,c,ear,fur):
    # Rounded spectator cut-outs, with a different expression in every bay.
    a.tube(c+X*.126-Y*1.003,c+X*.126-Y*.139,.31,fur,9)
    a.tube(c+X*.126-Y*.478,c+X*.126-Y*.338,.327,"brick",9)
    a.tube(c+X*.14,c-X*.13,.419,fur,12)
    for side in [-1,1]:
        q = c+Z*side*.38+Y*.093
        a.extrusion([q+u*Z*side+v*Y for u,v in
                     [(-.071,.175),(.156,.244),(.233,ear),(.087,ear-.086),(-.043,-.061)]],-X*.187,"bark")
        a.disc(c-X*.15+Z*side*.153+Y*.053,.055,"coal",8,Z,Y)
        a.disc(c-X*.158+Z*side*.153+Y*.069,.014,"paper",6,Z,Y)
    a.tube(c-.143*X-Y*.154,c-.256*X-Y*.154,.188,"paper",10)
    a.disc(c-.267*X-Y*.071,.079,"ink",8,Z,Y)
    a.box(c-X*.263-Y*.245,(.022,.102,.118),"brick")


def dogpark():
    # X=13..31, Z=-114..-92 is the playable field. All freestanding scenery
    # stands beyond those edges. Open space remains around the actual return.
    rng = Random(788)
    trees = Part("OffLeash","Secret clearing • fir hollow")
    for x in [15,19,23,27,31,35]:
        for z in [-88.8,-117.2]:
            spruce(trees,x+rng.uniform(-.8,.8),z+rng.uniform(-1,1),rng.uniform(5.74,9.71),rng)
    for i,z in enumerate(range(-114,-91,4)):
        spruce(trees,37+rng.uniform(0,1),z,rng.uniform(7.92,11.25),rng)
    facade = Part("OffLeash","Unauthorized bark pavilion")
    # A pitched roof, brass boss and rotating municipal prize wheel.
    facade.box((33.098,2.584,-103),(2.563,5.39,7.487),"cedar")
    facade.extrusion([(31.789,5.231,-106.737),(31.789,5.231,-99.263),
                      (31.789,7.631,-103)],X*2.572,"bark")
    for j in range(8):
        facade.box((31.766,.34+j*.653,-103),(.142,.612,7.443),"oak" if j%2 else "cedar")
    for side in [-1,1]:
        a = (33.102,7.734,-103)
        b = (33.102,4.984,-103+side*4.426)
        facade.beam(a,b,3.906,.19,"teal",Y)
        facade.beam((31.112,7.714,-103),(31.112,4.974,-103+side*4.426),.25,.24,"paper",X)
        facade.box((31.558,2.577,-103+side*3.52),(.421,5.198,.219),"teal")
        facade.box((31.319,2.627,-103+side*3.52),(.112,4.961,.067),"wool")
        for i in range(3):
            facade.box((31.504,.445+.33*i,-103+side*3.52),(.546,.119,.327),"brass")
    facade.box((31.61,5.026,-103),(.406,.23,7.602),"bark")
    facade.box((31.604,5.89,-103),(.317,1.12,3.536),"teal")
    bone(facade,(31.401,5.898,-103),1.357,Z,Y)
    wheel = Part("RaincheckLottery","Fetch adjudicator")
    p = Vector(MOTION["RaincheckLottery"])
    facade.tube(p+.19*X,p+.068*X,2.028,"ink",40)
    facade.band(p-X*.061,1.709,1.955,"brass",40,u=Z,v=Y)
    facade.band(p-X*.078,1.813,1.889,"paper",40,u=Z,v=Y)
    for i in range(24):
        a = i*tau/24
        facade.disc(p-X*.109+1.854*(cos(a)*Z+sin(a)*Y),.056,"lamp",7,Z,Y)
    wheel.disc(p,1.728,"ink",40,Z,Y)
    for i in range(8):
        a = tau*i/8
        wheel.band(p-X*.012,.433,1.697,["teal","brick","blue","fern"][i%4],5,
                   a-.358,.716,Z,Y)
        d = cos(a)*Z + sin(a)*Y
        u = -sin(a)*Z + cos(a)*Y
        q = p-X*.037+d*1.141
        if i%2:
            bone(wheel,q,.419,-u,d)
        else:
            paw(wheel,q,.409,"paper",-u,d)
    facade.tube(p-X*.049,p-X*.259,.428,"teal",20)
    paw(facade,p-X*.271,.374,"safety",Z,Y)
    facade.extrusion([p-X*.18+Y*y+Z*z for y,z in [(1.317,0),(1.941,-.179),(1.941,.179)]],-X*.071,"brick")
    for side in [-1,1]:
        box = Part("OffLeash","Canine review committee")
        z = -103+side*7.38
        box.box((32.91,.791,z),(1.62,1.96,6.223),"teal")
        box.box((32.042,1.772,z),(.446,.257,6.343),"wool")
        box.box((32.895,3.996,z),(2.132,.161,6.563),"teal")
        box.box((31.866,3.981,z),(.222,.263,6.611),"oak")
        for i in [-1,0,1]:
            zz = z+i*1.997
            box.box((32.056,.834,zz),(.146,1.411,1.774),"jade")
            box.box((32.176,2.764,zz-.968),(.182,2.379,.122),"oak")
            spectator(box,Vector((32.502,2.367+(i+1)*.182,zz)),.479 if i==side else -.36,
                      ["oak","slip","wool"][i+1])
            for sidepaw in [-1,1]:
                box.tube((32.204,1.924,zz+.263*sidepaw),(31.826,1.924,zz+.263*sidepaw),.118,"wool",8)
            for t in range(3):
                box.box((31.962,.61+.198*t,zz),(.048,.076,1.121),"teal")
        box.box((32.176,2.764,z+2.976),(.182,2.379,.122),"oak")
        flags = Part("OffLeash","Sagging pennant string")
        z = -103+side*11.497
        for x in [13.959,22.936,31.934]:
            flags.tube((x,-.4,z),(x,4.301,z),.069,"oak",8)
            flags.tube((x,4.301,z),(x,4.539,z),.129,"brass",8)
        for x in [13.959,22.939]:
            def line(t):
                return Vector((x+8.98*t,4.28-3.86*t*(1-t),z))
            for n in range(10):
                a,b = line(n*.1),line((n+1)*.1)
                flags.tube(a,b,.029,"rope",5)
                flags.extrusion([a+.128*X,b-.128*X,(a+b)*.5-.614*Y],side*Z*.022,
                                ["brick","wool","teal","jade"][n%4])
    grass = Part("OffLeash","Practice park • a very official rule circle")
    for row in [-1,1]:
        grass.box((22,.011,-103+row*10.617),(17.5,.015,.134),"wool")
        grass.box((30.633,.011,-103+row*5.229),(.132,.015,10.536),"wool")
    for i in range(4):
        grass.band((21.83,.018,-103),3.947,4.063,"paper",16,i*pi/2+.113,pi/2-.226,Z,X)
    for j in range(4):
        paw(grass,(15.48+j*1.233,.021,-103.41-j*.79+(-1)**j*.171),.293,"wool",-Z,-X)
    c = Vector((25,.017,-108))
    for i in range(6):
        grass.band(c,1.33,1.475,"amber",6,i*tau/6+.09,.833,Z,X)
    for i in range(3):
        x = 22.59-i*.693
        grass.panel([(x+.427,.019,-108),(x,.019,-108.299),(x,.019,-107.701)],"paper",Y)



def arena():
    # A parody of a civic seal. The folded brass feathers swing up as a pair
    # and the ribbons of the rear archive fall free at the end of the fight.
    seal = Part("Verdict","Office of final appeal • raised brass seal")
    c = Vector((0,9.371,-146.968))
    seal.tube(c-Z*1.043,c,1.873,"ink",40)
    seal.band(c+Z*.016,1.47,1.839,"brass",40)
    seal.band(c+Z*.023,1.722,1.776,"lamp",40)
    seal.band(c+Z*.028,1.428,1.55,"canvas",40)
    seal.disc(c+Z*.032,1.376,"teal",40)
    paw(seal,c+Z*.049,1.404,"safety")
    for i in range(16):
        a = tau*i/16
        q = c+1.637*(cos(a)*X+sin(a)*Y)
        seal.disc(q+Z*.049,.054,"paper",7)
        q = c+1.934*(cos(a)*X+sin(a)*Y)
        seal.beam(q-Z*.697,q-Z*.092,.342,.242,"brass",cos(a)*X+sin(a)*Y)
    ribbons = Part("RaincheckPennants","Adjudication ribbons")
    for s,side in [(-1,"West"),(1,"East")]:
        key = "RaincheckWing"+side
        wing = Part(key,"Counterweighted feathers • "+side)
        p = Vector(MOTION[key])
        wing.tube(p-.413*Z,p+.183*Z,.536,"iron",16)
        for i in range(3):
            length = 4.916-i*.767
            root = p-Y*(i*.339)+Z*(.044*i)
            tip = .877-i*.278
            profile = [(0,.195),(length,tip+.357),(length-.464,tip-.176),
                       (length-1.069,tip-.422),(.31,-.314),(0,-.196)]
            wing.extrusion([root+s*u*X+v*Y for u,v in profile],Z*.139,["safety","brass","canvas"][i])
            wing.panel([root+s*u*X+v*Y+Z*.148 for u,v in
                       [(.457,.108),(length-.358,tip+.251),(length-.566,tip+.092),(.457,-.059)]],"wool",Z)
            wing.beam(root+s*.34*X-Z*.156,root+s*(length-.373)*X+tip*Y-Z*.12,.163,.193,"ink",Z)
        # Files rise behind the roofline in staggered stacks. Their cut corners
        # and backlit drawer tabs rhyme with the filing cabinets in the lab.
        wall = Part("Verdict","Archive skyline • "+side)
        for i,h in enumerate([10.4,12.93,10.74,8.64]):
            x = s*(5.765+i*3.376)
            z = -170.876-.61*(i%2)
            wall.box((x,h*.5,z),(3.201,h,4.073),"hood")
            wall.box((x,h,z),(3.393,.258,4.316),"edge")
            wall.box((x,h-.287,z+2.066),(3.141,.113,.103),"brass")
            for j in range(int((h-7.02)//.923)):
                y = h-.985-j*.923
                wall.box((x,y,z+2.067),(2.748,.701,.187),"iron")
                wall.box((x,y,z+2.183),(1.215,.284,.083),"ink")
                wall.box((x,y+.039,z+2.253),(.921,.103,.076),"ice" if (i+j)%3==1 else "edge")
            if i==1:
                wall.tube((x,h,z),(x,h+1.44,z),.119,"iron")
                wall.tube((x,h+1.44,z),(x,h+1.932,z),.243,"lamp")
        x = s*11.68
        wall.box((x,7.098,-165.967),(5.329,.449,.921),"ink")
        wall.box((x,7.123,-165.467),(4.925,.136,.154),"lamp")
        for j in [-1,1]:
            wall.tube((x+j*2.531,7.023,-166.401),(x+j*2.531,7.023,-165.371),.286,"brass")
        q = Vector((x,6.93,-165.77))
        for width,top,base,cut,tint,d in [(2.211,.017,5.363,4.428,"safety",0),
                                           (2.013,.071,5.014,4.186,"teal",.028)]:
            ribbons.panel([q+u*X-v*Y+d*Z for u,v in
                           [(-width,top),(width,top),(width,base),(0,cut),(-width,base)]],tint,Z)
        paw(ribbons,q-Y*1.729+.073*Z,1.569,"paper")
        bone(ribbons,q-Y*3.568+.082*Z,1.301)
        # Inspection galleries beyond the side walls. No freestanding elements
        # are placed on the arena floor or between the player and the boss.
        gallery = Part("Verdict","High-side inspection gallery • "+side)
        for i in range(3):
            z = -133.153-13.192*i
            x = s*19.423
            gallery.box((x,3.752,z),(2.808,7.553,11.714),"hood")
            gallery.box((x,7.661,z),(3.372,.269,12.317),"edge")
            gallery.box((x-s*1.499,4.469,z),(.336,.267,12.017),"brass")
            for j in range(6):
                zz = z+(j-2.5)*1.883
                gallery.box((x-s*1.46,5.841,zz),(.183,2.048,1.674),"glass")
                gallery.box((x-s*1.573,6.594,zz),(.067,.189,1.533),
                            "ice" if (i+j)%4==0 else "mist")
                gallery.box((x-s*1.594,5.411,zz),(.091,.094,1.777),"iron")
            for end in [-1,1]:
                zz = z+end*5.832
                gallery.box((x-s*1.596,5.696,zz),(.194,3.657,.216),"iron")
                gallery.beam((x-s*1.512,5.456,zz),(x-s*1.995,7.606,zz),.181,.206,"edge",Z)
        hoist = Part("Verdict","Overhead cable drums • "+side)
        for j in [0,1]:
            q = Vector((s*(8.12+j*3.768),8.246,-147.667))
            hoist.tube(q-Z*.616,q+Z*.353,.794,"ink",18)
            hoist.band(q+Z*.375,.449,.732,"safety",18)
            hoist.tube(q+.373*Z,q+Z*.579,.331,"iron",10)
            for k in range(6):
                a = tau*k/6
                hoist.disc(q+Z*.401+.577*(cos(a)*X+sin(a)*Y),.083,"ink",8)
            hoist.box(q-Y*.942,(1.829,.297,.594),"iron")
            hoist.box(q-Y*1.126,(1.39,.113,.501),"lamp")
        for k in [0,1]:
            a = Vector((s*1.453,8.965+k*.29,-148.141))
            for j in range(8):
                t = (j+1)/8
                b = Vector((s*(1.453+10.444*t),8.965+k*.29-5.22*t*(1-t),-148.141))
                hoist.tube(a,b,.061,"rubber",6)
                a = b
    paint = Part("Verdict","Impound inventory seal • painted apron")
    q = Vector((0,.019,-146))
    for i in range(12):
        a = i*tau/12
        paint.band(q,2.626,2.744,"canvas",5,a+.028,tau/12-.056,Z,X)
        paint.band(q,2.144,2.518,"brass",3,a+.09,.114,Z,X)
    for i in range(4):
        paint.band(q,1.896,1.988,"edge",12,i*tau/4+.093,tau/4-.186,Z,X)


def main():
    parser = ArgumentParser()
    parser.add_argument("--output", type=Path, required=True, help="Output directory for .blend and .glb")
    directory = parser.parse_args(sys.argv[sys.argv.index("--")+1:]).output.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    finish("Enamel",.16,.495)
    finish("Amber",.04,.58,(.96,.385,.086),.82)
    finish("Mint",.04,.59,(.36,.81,.733),.71)
    lab()
    dogpark()
    arena()
    editable = bpy.data.collections.new("Raincheck • office of final appeal")
    scene.collection.children.link(editable)
    for part in SOURCE:
        part.assemble(editable)
    count = len(editable.objects)
    bpy.ops.wm.save_as_mainfile(filepath=str(directory/(NAME+".blend")),compress=True)
    # The file on disk retains the editable modules. Consolidate only the GLB.
    scene.collection.children.unlink(editable)
    group = bpy.data.collections.new("Raincheck")
    scene.collection.children.link(group)
    tris = 0
    for (name,mat),(v,f,c) in BATCHES.items():
        pivot = Vector(PIVOTS.get(name,(0,0,0)))
        obj = make_mesh(name,v,f,c,mat,group,pivot)
        obj.data.calc_loop_triangles()
        t = len(obj.data.loop_triangles)
        assert all(triangle.area>1.e-9 for triangle in obj.data.loop_triangles), name
        tris += t
        print(f"RAIN {name}: triangles={t} pivot={tuple(pivot)}")
    assert len(BATCHES)<=15 and tris < 28000
    assert all(p in group.objects for p in PIVOTS)
    target = directory/(NAME+".glb")
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",export_yup=True,
        export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False, export_tangents=False, export_normals=True)
    print(f"RAINCHECK: source modules={count} surfaces={len(BATCHES)} triangles={tris} bytes={target.stat().st_size}")


if __name__=="__main__":
    main()
