"""Build the Salmon Creek ballpark and municipal plant. No external assets.

    DISABLE_TELEMETRY=true blender -b --factory-startup --python-exit-code 1 \
        --python tools/blender/build_bluehour_venue.py

The optional -- --draft skips source/save, atlas rebuild and crevice baking.
Blender 5.2.0, metres. All placements use the existing fixed art footprints.
"""
from math import pi, tau, sin, cos, sqrt
from pathlib import Path
from random import Random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_bluehour_venue_mesh import X,Y,Z,O,V,Part,axes,steps,arc,export
from build_bluehour_venue_maps import main as paint


def marque(p,c,w,h,index,u=X,v=Y,tone="brass",depth=.126):
    normal = u.cross(v)
    p.raised(c, (w,h,depth), "ink", .048, u,v,tone)
    p.graphic(c+normal*(depth*.5+.006), w-.115,h-.105,index,u,v,"score" if index==4 else "sign")


def pennant(p,a,run,drop,tone,notch=.67):
    # Florid, shallow forked flags cut from three panels, not rigid triangles.
    along = run.normalized()
    cross = along.cross(Y)
    def at(t, k, side):
        length = 1-t*(1-notch)*abs(1.-k*2.)
        fold = .076*sin(t*7.2+k*.15)+.13*t*t
        return a + run*t*length - Y*(k*drop+.04*sin(t*pi)) + cross*(fold+side*.004)
    for side in [1,-1]:
        for start,end,col in [(0,.055,"canvas"), (.055,.145,tone), (.145,.71,tone),
                              (.71,.77,"canvas"), (.77,1.,tone)]:
            for low,high in [(0,.5),(.5,1)]:
                corners = [(start,low),(end,low),(end,high),(start,high)]
                p.panel([at(u,v,side) for u,v in corners],col,cross*side,
                        motion=[u for u,v in corners])


def salmon(p,c,span,u=X,v=Y):
    # Weathervane. The raised gilt ridge follows an arcing adult salmon.
    n = u.cross(v)
    def mark(z,shape):
        return [c+span*(u*x+v*y+n*z) for x,y in shape]
    body = [(-.49,.14),(-.3,.02),(-.21,.09),(-.05,.15),(-.08,.245),
            (.11,.163),(.28,.159),(.414,.136),(.5,.094),(.346,.067),(.48,.034),
            (.284,-.026),(.074,-.082),(-.021,-.197),(-.007,-.074),(-.226,-.058),
            (-.32,-.032),(-.458,-.17),(-.434,-.027)]
    p.extrude(mark(-.016,body), n*(span*.032),"brass")
    p.panel(mark(.019,[(-.36,-.006),(-.14,.095),(.067,.13),(.268,.127),(.191,.073),
                       (-.01,.052)]),"chili",n)
    p.panel(mark(.02,[(-.24,-.023),(.197,.044),(.085,-.039),(-.17,-.041)]),"enamel",n)
    p.disc(c+span*(u*.313+v*.104+n*.02),span*.027,"ink",8,u,v)
    p.disc(c+span*(u*.319+v*.11+n*.024),span*.011,"light",7,u,v)


def clock():
    # A diagonal station clock cantilevers from the old west terrace. Its face
    # sits to the left of the ball's entire flight, including the narrow 4:3 view.
    n = (.428*X+.904*Z).normalized()
    u = Y.cross(n)
    c = V((-13.56,10.34,-8.51))
    p = Part("Pavilion","West pavilion • enamel and spun bronze")
    p.spun(c,[(-.87,2.463,"navy"),(-.56,2.648,"patina"),(-.32,2.683,"roof"),
              (-.24,2.734,"brass"),(-.13,2.734,"copper"),(-.09,2.627,"gold"),
              (-.03,2.62,"navy"),(.016,2.49,"patina"),(.063,2.445,"bronze"),
              (.086,2.415,"brass"),(.086,2.316,"gold"),(.05,2.237,"bronze"),
              (-.002,2.236,"navy")],48,u,Y,True)
    rays = [arc(t,u,Y) for t in steps(48)[:-1]]
    p.panel([c+n*.013+2.241*d for d in rays],"dial",coords=[(.5+.5*d.dot(u),.5+.5*d.y) for d in rays])
    p.band(c+n*.024,1.912,1.942,"bronze",48,u)
    p.band(c+n*.025,2.082,2.153,"navy",48,u)
    p.band(c+n*.029,.319,.355,"copper",24,u)
    for i,t in enumerate(steps(60)[:-1]):
        d,tan = arc(t,u,Y),arc(t+pi*.5,u,Y)
        thick = .032
        if i%5 == 0:
            thick = .104
            # Tapered batons and enamel drops as on a station regulator.
            root = c+n*.059
            inner = 1.386 if i%15 == 0 else 1.591
            p.panel([root+d*inner,root+d*1.79+tan*.087,root+d*1.91+tan*.09,
                     root+d*1.91-tan*.09,root+d*1.79-tan*.087],"ink",n)
            p.disc(c+n*.105+d*2.37, .062, "navy", 7,u)
            p.disc(c+n*.108+d*2.37, .036, "gold", 6,u)
        p.plate(c+n*.062+d*2.012,.131,thick,"navy",d,tan)
    # Hour, minute and sprung red second hand share a physical hub. Long and
    # short hands advance by the same amount of game time as the escapement.
    for tag,y,length,w,co in [("Hour",.09,1.19,.147,"ink"),("Minute",.154,1.722,.105,"navy"),
                              ("Second",.212,1.882,.044,"chili")]:
        center = c+n*y
        hand = Part(tag, "Timekeeper • "+tag, center)
        shape = [(-.56,0),(-.39,-w),(.15,-.5*w),(.72*length,-w),(length,0),(.72*length,w),
                 (.15,.5*w),(-.39,w)]
        hand.extrude([center+Y*x+u*z for x,z in shape], n*.036, co)
        if tag != "Second":
            hand.plate(center+Y*(length*.544)+n*.04, w*.36,length*.571,"brass",u,Y)
        else:
            hand.band(center-Y*.37+n*.042,.101,.151,"brick",12,u,Y)
        hand.disc(center+n*.041,.172,co,12,u,Y)
    p.rod(c+n*.25,c+n*.31,.13,"brass",12)
    p.disc(c+n*.316,.075,"navy",12,u)
    # Clock tower cap with a bell, folded copper seams and fish vane.
    x = c-n*2.88
    a = x-Y*2.9
    h = Part("Pavilion","Scorekeepers • carved timber and canopy")
    h.box(x,(5.82,5.23,3.97),"bark",.33,u,Y)
    for side in [-1,1]:
        h.raised(c+u*side*2.825-n*.822,(.44,5.7,.5),"patina",.072,u,Y,"copper")
        for y in [-2.54,1.88,2.49]:
            h.box(c+u*side*2.825+Y*y-n*.817,(.6,.15,.61),"brass",.035,u,Y)
        h.rod(c+u*side*2.825+Y*2.58-n*.813,c+u*side*2.825+Y*3.275-n*.813,.087,"bronze")
        h.cone(c+u*side*2.825+Y*3.17-n*.813,c+u*side*2.825+Y*3.49-n*.813,.134,.016,"gold")
        for j in range(2):
            wall_n = n if j==0 else u*side
            right = Y.cross(wall_n)
            g = x + wall_n*(1.996 if j==0 else 2.93)
            if j == 0 and side == 1:
                continue
            for i in range(-2,3):
                panel = g + right*.698*i
                h.plate(panel,.62,3.817,"heart",right)
                h.plate(panel+wall_n*.017,.51,3.643,"sunset" if i%3 else "ember",right)
                for y in [-1.37,0.,1.48]:
                    h.plate(panel+wall_n*.031+Y*y,.52,.071,"tar",right)
    h.box(a+Y*.37,(6.73,.458,5.19),"navy",.172,u)
    h.box(a+Y*.464,(6.83,.121,5.27),"gold",.053,u)
    h.box(a-Y*.47,(6.07,1.53,4.32),"roof",.09,u)
    marque(h,a+n*2.903-Y*.635,6.837,1.872,4,u,depth=.257)
    for side in [-1,1]:
        h.box(a+n*2.94-Y*.628+u*3.451*side,(.178,2.031,.356),"patina",.059,u)
        h.box(a+n*2.941-Y*.612+u*3.449*side,(.089,1.751,.447),"window",.029,u)
    for i in [-1,1]:
        h.box(a+u*i*3.16-Y*.438+n*2.25,(.325,1.721,.5),"copper",.076,u)
        h.plate(a+u*i*3.16-Y*.418+n*2.506,.143,1.417,"lamp",u)
        h.beam(a+u*i*3.9-Y*1.31,a+u*i*2.945+Y*.37,.31,.31,"bronze",n)
    x0 = x+Y*2.628
    for dy,r,col in [(0,3.421,"navy"),(.132,3.562,"patina"),(.228,3.574,"copper")]:
        h.box(x0+Y*dy,(r*2,.154,r*1.46),col,.068,u)
    # Convex broken hipped roof, king posts and lantern.
    for wall,half,deep in [(n,3.54,2.57),(-n,3.54,2.57),(u,2.57,3.54),(-u,2.57,3.54)]:
        r = Y.cross(wall)
        def ridge(frac,spread,y):
            return x0 + wall*deep*spread + r*(frac*half*spread) + Y*y
        rails = [(1.,.283),(.715,.736),(.28,1.974)]
        for i in range(7):
            l,b = i/3.5-1,(i+1)/3.5-1
            for (s,y),(s1,y1) in zip(rails,rails[1:]):
                h.panel([ridge(l,s,y),ridge(b,s,y),ridge(b,s1,y1),ridge(l,s1,y1)],
                        "roof" if i%3 else "patina",wall)
            h.wire([ridge(l,s,y) for s,y in rails],.036,"oxidized",5,False)
    cup = x0+Y*1.921
    h.spun(cup,[(0,1.31,"navy"),(.13,1.33,"copper"),(.19,.91,"brass"),
                  (.46,.81,"patina"),(.53,.86,"copper"),(.67,.21,"roof"),(1.66,.048,"gold")],12)
    salmon(h,cup+Y*1.421,2.461,u)
    h.rod(cup+Y*.89-u*1.61,cup+Y*.89+u*1.56,.039,"gold",6)
    # The timekeeper's office has a wrap-around bay above the first terrace.
    h.box(a-Y*1.709,(6.46,.215,4.648),"navy",.078,u)
    h.box(a-Y*1.53,(6.621,.126,4.679),"copper",.048,u)
    h.box(a-Y*2.978,(6.0,2.36,4.29),"bark",.12,u)
    for i in range(-3,4):
        bay = a-Y*2.892+u*(i*.793)+n*2.18
        h.plate(bay,.724,1.78,"navy",u)
        for j in range(2):
            h.plate(bay+n*.01+Y*(.396-.681*j),.593,.574,"window" if (i+j)%3 else "ember",u)
    for sign in [-1,1]:
        for depth in [-1,1]:
            hub = a+u*sign*2.69+n*depth*1.86
            h.box(hub-Y*4.172,(.31,8.62,.31),"bark",.032,u)
            h.beam(hub-Y*3.706,hub-Y*1.584+u*sign*.57,.17,.22,"fir",n)


def tally():
    # Preserve the original scoreboard and its east-facing 3D caption.
    p = Part("Pavilion","Score slate • home zero, dogs one")
    c = V((-10.305,3.43,-12.5))
    u = -Z
    p.raised(c,(4.168,5.53,.175),"iron",.052,u,Y,"brass")
    p.plate(c+X*.096,3.891,1.042,"navy",u)
    marque(p,c+Y*1.721+X*.097,3.83,1.32,12,u)
    marque(p,c-Y*1.404+X*.109,3.828,1.531,4,u)
    p.plate(c-Y*2.456+X*.098,3.764,.343,"grille",u)
    p.box(c-Y*3.141,(4.295,.621,.223),"iron",.053,u)
    p.box(c-Y*2.888,(4.391,.137,.278),"roof",.037,u)
    for s in [-1,1]:
        stanchion = c+u*(s*2.115)
        p.box(stanchion-Y*.31-X*.086,(.202,6.22,.489),"patina",.045,u)
        p.plate(stanchion-Y*.339+X*.168,.078,5.99,"copper",u)
        for y in [-2.817,-1.426,0,1.642,2.582]:
            p.rod(stanchion+X*.16+Y*y,stanchion+X*.189+Y*y,.065,"brass",6)
        g = c+Y*2.944+u*1.41*s
        p.beam(g-X*.459,g+X*.11,.158,.128,"bronze")
        p.rod(g,g+Y*.389,.044,"ink")
        p.cone(g+Y*.247-X*.231,g+Y*.217+X*.24,.093,.209,"patina")
        p.disc(g+Y*.217+X*.248,.171,"light",12,u)
    p.box(c+Y*2.79,(4.615,.176,.81),"roof",.049,u)
    p.box(c+Y*2.707+X*.418,(4.56,.062,.058),"brass",0,u)
    # A sheltered scorebook rests in a steel-framed glazed niche on the side.
    c = V((-11.327,2.384,-10.278))
    p.box(c-Z*.48,(1.401,4.694,.96),"teal",.07)
    p.raised(c+Z*.049,(1.224,2.236,.13),"ink",.037,edge="brass")
    p.plate(c+Z*.125,1.11,2.101,"paper")
    for j in range(10):
        p.plate(c+Z*.132+Y*(.61-.15*j),.95,.027,"bark")
    for j in range(4):
        p.plate(c+Z*.138+X*(.436-.292*j)-Y*.052,.021,1.602,"bark")
    p.plate(c+Z*.14+Y*.856,.932,.17,"brick")
    p.box(c+Y*1.213,(1.361,.106,.711),"copper")
    p.plate(c+Y*1.88+Z*.012,1.061,.553,"grille")


def swag(p, a,b, drop=.62, bulbs=10, flags=False):
    """A wire catenary with festoons and individually stitched pennons."""
    def at(f):
        return a.lerp(b,f) - Y*(4*drop*f*(1-f))
    p.wire([at(i/bulbs) for i in range(bulbs+1)], .018, "tar", 4, False)
    right = (b-a).normalized()
    normal = right.cross(Y)
    for i in range(1,bulbs):
        edge = at(i/bulbs)
        if flags and i%3 != 0:
            col = ["saffron","cloth","petrol","cloth","canvas"][i%5]
            for side in [-1,1]:
                g = edge+normal*.003*side
                top_l,top_r = g-right*.276,g+right*.276
                bottom = g-Y*(.806+.044*(i%2))+normal*.148
                p.panel([top_l,top_r,bottom],col,side*normal,motion=[0.,0.,.95])
        else:
            p.rod(edge, edge-Y*.105, .038,"iron",5)
            p.cone(edge-Y*.072,edge-Y*.194,.063,.041,"light" if i%3 else "lamp",6)


def pavilion_canopy():
    g = Part("Grandstand","Canopy • curved standing seam cornice and spandrels")
    # High eave of the east stand, aligned with the old timber benches.
    x = V((12.79,7.56,-9.0))
    for dx,y,w,h,co in [(.12,.198,.35,.332,"roof"),(-.02,.287,.157,.138,"copper"),
                         (-.019,.012,.164,.077,"brass"),(.036,-.19,.33,.28,"patina"),
                         (-.041,-.362,.192,.112,"navy"),(-.052,-.433,.161,.073,"lamp")]:
        g.box(x+Y*y+X*dx,(w,h,18.38),co)
    # The pressed copper canopy curves up above its shopfront eave. Gutter
    # has a visible undercut and a narrow steady filament at each curved rib.
    def curve(z,t):
        return x + Z*z - X*.135 + X*(5.38*t) + Y*(.296+1.324*sin(t*pi*.91)-.208*t)
    for z in [-8.99,-4.5,0.,4.5,8.99]:
        g.wire([curve(z,t/9) for t in range(10)],.123,"copper",6,False)
        g.box(x+Z*z-X*.028-Y*1.416,(.251,3.337,.211),"patina",.031)
        for y in [-2.932,-1.968,-.561,.225]:
            g.box(x+Z*z-X*.04+Y*y,(.306,.185,.312),"bronze")
        for s in [-1,1]:
            if abs(z+s*2.25) > 9:
                continue
            arc_points = []
            for t in steps(6,0,pi/2):
                p = x+Z*(z+s*(1.721-1.721*cos(t)))-X*.083-Y*(1.963-1.39*sin(t))
                arc_points.append(p)
            g.wire(arc_points,.079,"brass",6,False)
            g.wire([p+X*.149+Y*.096 for p in arc_points],.101,"patina",5,False)
            g.band(x+Z*(z+s*.363)-Y*.823-X*.11,.112,.227,"copper",12,Z)
            g.disc(x+Z*(z+s*.363)-Y*.823-X*.116,.095,"lamp",8,Z)
    for side in [-1,1]:
        end = side*8.987
        for i in range(9):
            a,b = i/9.,(i+1)/9.
            p0,p1 = curve(end,a),curve(end,b)
            g.panel([p0,p1,V((p1.x,7.27,p1.z)),V((p0.x,7.27,p0.z))],"roof",Z*side)
            if i%2==0:
                g.beam(p1,V((p1.x,7.21,p1.z)),.077,.072,"copper",Z)
    for j in range(4):
        z = j*4.5-9
        for i in range(8):
            p0,p1 = i/8.,(i+1)/8.
            g.panel([curve(z,p0),curve(z,p1),curve(z+4.5,p1),curve(z+4.5,p0)],
                    "roof" if j%2 else "patina",Y)
        center = x+Z*(z+2.25)-Y*2.093+X*.348
        g.plate(center,4.41,.446,"navy",Z)
        for i in range(8):
            mark = center+Z*(i*.545-1.908)-Y*.658
            g.plate(mark,.472,.708,["patina","copper","navy","marine"][(i+j)%4],Z,bevel=.091)
            g.plate(mark-X*.012+Y*.216,.369,.064,"brass",Z)
        for offset in [-1.44,-.72,0,.72,1.44]:
            g.plate(center+offset*Z-X*.021,.38,.098,"window",Z)
        c = x+Z*(z+2.25)-Y*.64
        g.rod(c,c-Y*.381,.043,"brass",6)
        g.cone(c-Y*.355,c-Y*.444,.108,.283,"bronze",10)
        g.cone(c-Y*.444,c-Y*.537,.235,.173,"lamp",10)
        g.box(c+X*1.281-Y*1.176,(.297,2.812,.204),"iron")
        g.beam(c+X*1.264-Y*.277,c-X*.042-Y*.018,.146,.139,"bronze")
    # Paned radio booth with a striped hoist and wind sail.
    p = Part("Grandstand","K-SC radio • bay windows, call tubes and wind sail")
    x = V((14.385,9.506,-13.66))
    for direction in [-X,Z]:
        right = Y.cross(direction)
        bay = x if direction.x else x+V((1.416,0,3.017))
        width = 5.57 if direction.x else 2.56
        p.raised(bay,(width,1.599,.17),"navy",.065,right,Y,"copper")
        count = 6 if direction.x else 3
        for i in range(count):
            col = bay+right*((i+.5)/count-.5)*(width-.163)+direction*.097
            p.plate(col,width/count-.115,1.268,"ember" if i%3==2 else "window",right)
            p.plate(col+direction*.021+Y*.342,width/count-.084,.092,"tar",right)
            p.plate(col+direction*.03-Y*.466,width/count-.084,.202,"bark",right)
    p.box(x+Y*.854+X*1.204,(3.8,.179,6.588),"bronze",.06)
    p.box(x+Y*1.076+X*1.204,(3.53,.273,6.371),"patina",.07)
    mast = x+V((1.262,1.09,.57))
    p.cone(mast,mast+Y*3.137,.094,.048,"copper",10)
    p.cone(mast+Y*3.135,mast+Y*3.378,.104,.011,"brass")
    pennant(p,mast+Y*3.016,(Z+.13*X)*2.939,1.045,"cloth")
    for z in [-8.84,-3.29]:
        b = V((13.221,8.246,z))
        p.rod(b-Y*.638,b+Y*2.725,.052,"iron")
        p.cone(b+Y*2.697,b+Y*2.87,.082,.025,"gold")
        pennant(p,b+Y*2.613,(Z+.205*X)*1.972,.826,"petrol" if z<-6 else "saffron")
    # A complementary open gallery alongside the clock, paper pennants facing east.
    q = Part("Bleachers","West terrace • bent stays and tangerine seats")
    for z in [-15.832,-11.844,-7.856,-3.868,.12]:
        c = V((-13.06,4.088,z))
        q.rod(c,c+Y*1.376,.047,"brass")
        q.beam(c+Y*1.297,c+Y*2.556-X*3.456,.077,.075,"bronze")
        q.rod(c+Y*2.51-X*3.456,c-X*3.456,.042,"rail")
        if z < 0:
            q.rod(c+Y*1.278,c+Y*1.278+Z*3.98,.061,"patina")
            q.rod(c+Y*.71,c+Y*.71+Z*3.98,.035,"gold",5)
        for seat in range(6):
            if z>0:
                continue
            h = c + Z*(seat*.64+.213)+Y*.542-X*.202
            tone = ["teal","teal","sun","brick","teal","marine"][seat]
            q.plate(h,.543,.632,tone,-Z,Y,.083)
            q.plate(h+Y*.181+X*.014,.216,.06,"tar",-Z)
    for z in [3.1,8.9,14.27]:
        pole = V((-13.341,3.945,z))
        q.rod(pole,pole+Y*4.652,.052,"copper")
        q.cone(pole+Y*4.582,pole+Y*4.849,.107,.031,"gold")
        pennant(q,pole+Y*4.311,(Z+.32*X)*2.165,.911,"cloth" if z<8 else "petrol")
    swag(q,V((-13.34,7.11,3.1)),V((-13.34,7.11,14.27)),1.02,13,True)
    end = V((-16.118,8.49,-8.496))
    swag(q,V((-13.34,7.11,3.1)),end,1.28,11,True)


def touchline():
    for s in [-1,1]:
        p = Part("Bleachers" if s<0 else "Grandstand","Rain guard • recessed mesh and sponsor boards")
        n=-X*s
        u=Z*s
        for i in range(9):
            wall=V((12.4*s,2.976,15.81-3.96*i))
            if i%2==0 and not(s<0 and i==8):
                label = ([1,0,2,3,0] if s>0 else [3,2,0,1,3])[i//2]
                marque(p,wall+n*.069,3.742,1.427,label,u,Y,"copper",.161)
                p.box(wall+Y*.809,(3.886,.086,.336),"roof",.034,u)
                p.plate(wall+Y*.728+n*.129,3.38,.051,"window",u)
            f = wall-Y*1.906
            p.plate(f,3.948,1.906,"fence",u)
            p.plate(f+n*.01-Y*.811,3.944,.277,"fir",u)
            q = wall+u*1.948
            p.raised(q-Y*.884,(.238,4.085,.199),"roof",.034,u,Y,"bronze")
            p.box(q+Y*1.206,(.296,.153,.269),"brass",.034,u)
            for y in [-2.598,-1.103,.59]:
                p.disc(q+Y*y+n*.116,.061,"gold",7,u)
        # A supporting curb and lamp housings cast a thin bottom reveal.
        p.box((s*12.254,.093,0),(.185,.186,35.84),"ink",.019)
        for z in [-14,-5.364,3.554,12.43]:
            c = V((s*12.26,.485,z))
            p.raised(c,(.665,.312,.152),"ink",.038,u,Y,"copper")
            p.plate(c+n*.08,.474,.104,"orange",u)
            p.box(c+Y*.136,(.684,.053,.261),"roof",0,u)
    b = Part("Grandstand","Touchline bench • timber and an abandoned scarf")
    for i in range(4):
        c = V((9.5,.34+i*.42,5.4+i*.72))
        b.box(c+Y*.069,(4.797,.073,.582),"grain",.018)
        b.box(c-Z*.294,(4.832,.175,.049),"fir",.017)
        for x in [-2.109,-.69,.69,2.109]:
            b.plate(c+X*x-Z*.324,.108,.172,"bronze",-X)
            b.disc(c+X*x-Z*.327,.03,"gold",6,-X)
        # Tail board of each rise, including the face visible from the field
        # entrance when looking back. Hide none of the seating surface.
        h = c.y
        a = V((9.5,h*.5,5.704+.72*i))
        b.plate(a,4.513,h,"heart")
        for j in range(i+1):
            b.plate(a+Z*.009+Y*((j+.5)*h/(i+1)-h*.5),4.47,h/(i+1)-.034,"fir")
        for k in [-1,0,1]:
            q = a+X*k*2.007+Z*.032
            b.box(q,(.148,h+.024,.064),"patina",.016)
            b.disc(q+Y*(h*.5-.133)+Z*.039,.041,"brass",6)
    a = V((9.5,.843,7.976))
    marque(b,a,3.407,.983,2)
    for k in [-1,1]:
        b.box(a+X*1.828*k,(.116,1.213,.179),"roof",.029)
        b.plate(a+X*1.828*k+Z*.098,.033,1.063,"copper")
    scarf = V((8.12,1.724,7.56))
    for j in range(5):
        a = scarf-Z*.297-Y*(j*.098)
        b.plate(a-Z*(.037+.017*j),.355,.102,"cloth" if j%3 else "canvas",-X)
    b.plate(scarf,.371,.672,"burgundy",X,-Z)
    # Preserve the positions of all five cones. Add retroreflective bands.
    r = Part("Bleachers","Touchline • drain slots and reflective bands")
    for i in range(5):
        c = V((-9+1.15*i,0,7.5))
        r.box(c+Y*.035,(.501,.075,.501),"bark",.032)
        r.cone(c+Y*.078,c+Y*.551,.239,.082,"chili",8)
        r.cone(c+Y*.256,c+Y*.349,.195,.169,"enamel",8)
        r.disc(c+Y*.555,.048,"ink",8,X,-Z)
    for x in [-9.65,9.65]:
        for z in [-10.,0.,10.]:
            c=V((x,.049,z))
            r.plate(c,1.233,.368,"grille",X,-Z)
            for i in range(8):
                r.plate(c+X*(.148*(i-3.5))+Y*.004,.069,.282,"shadow",X,-Z)


def waterworks():
    # A municipal water tank on crossed steel legs rises behind the right gable.
    p = Part("Waterworks","Cedar stave tank • riveted keeper bands")
    c = V((10.974,11.434,-33.18))
    for i in range(6):
        a,b = tau*i/6, tau*(i+1)/6
        top = c + arc(a,X,-Z)*2.17
        base = c + arc(a,X,-Z)*3.02-Y*12.471
        p.beam(base,top,.271,.271,"roof")
        p.beam(top,c+arc(b,X,-Z)*3.02-Y*12.471,.082,.116,"bronze")
        p.beam(base,c+arc(b,X,-Z)*2.17,.082,.11,"bronze")
        p.cone(base,base+Y*2.118,.49,.397,"cast",7)
    p.rod(c-Y*12.351,c,.387,"iron",10)
    p.spun(c,[(-.796,1.361,"patina"),(-.31,2.765,"roof"),(-.178,3.161,"bronze"),
               (.144,3.161,"navy"),(.299,2.873,"brass"),(5.348,2.873,"fir"),
               (5.419,3.179,"copper"),(5.665,3.25,"bronze"),(6.869,.371,"roof"),
               (7.13,.25,"copper"),(7.25,.045,"gold")],24,caps=True)
    for i in range(28):
        d = arc(i*tau/28,X,-Z)
        r = Y.cross(d)
        p.plate(c+Y*2.873+d*2.881,.622,5.12,["grain","fir","heart","oak"][i%4],r)
        p.beam(c+Y*5.647+d*3.238,c+Y*6.869+d*.375,.057,.061,"patina")
    for y in [.642,1.16,4.76,5.238]:
        p.rod(c+Y*y,c+Y*(y+.127),2.934,"bronze",28,False)
    p.rod(c+Y*1.682,c+Y*4.309,2.941,"teal",28,False)
    n = (Z-.24*X).normalized()
    marque(p,c+Y*2.976+n*2.936,4.83,1.782,3,Y.cross(n))
    p.rod(c+Y*6.907,c+Y*8.015,.054,"iron")
    p.rod(c+Y*7.89,c+Y*8.083,.121,"orange")
    for sign in [-1,1]:
        p.rod(c+X*2.871+Z*sign*.309-Y*10.65,c+X*2.871+Z*sign*.309+Y*5.71,.048,"brass",6)
    for i in range(24):
        center = c+X*2.894+Y*(i*.608-9.131)
        p.rod(center-Z*.322,center+Z*.322,.033,"bronze",5,False)
    # Squat pump shacks, board piling and wharves stand beyond the playing edge.
    for s in [-1,1]:
        h = Part("Gatehouse","Stores • intake works and edge of the basin")
        g = V((s*11.789,1.96,-23.443))
        h.box(g,(7.926,5.832,5.963),"deep")
        h.box(g+Y*3.12,(8.234,.313,6.492),"roof")
        h.box(g+Y*3.338,(8.316,.141,6.574),"copper")
        face = g+Z*3.026
        for i in range(4):
            pane = face+X*((i-1.5)*1.859)
            h.box(pane,(1.76,5.03,.15),"heart",.05)
            h.raised(pane+Y*.486+Z*.084,(1.421,2.13,.123),"navy",.05,edge="copper")
            for j in range(2):
                for k in range(2):
                    h.plate(pane+Y*(.04+.92*j)+X*(k-.5)*.621+Z*.158,.555,.826,
                            ["window","ember","glass","shade"][(i+k+2*j)%4])
            h.box(pane+Y*1.738,(1.476,.174,.786),"fir")
            h.rod(pane+X*.912-Y*2.901,pane+X*.912+Y*3.21,.101,"bronze")
            h.plate(pane-Y*1.133+Z*.086,1.25,.621,"grille")
        pier = g-Y*1.96+Z*3.714
        h.box(pier,(7.663,.327,1.13),"oak")
        for i in range(6):
            post = pier+Z*.616+X*(i-2.5)*1.471
            h.rod(post-Y*1.228,post+Y*.776,.081,"cast")
            h.rod(post+Y*.748,post+Y*.833,.087,"brass")
        h.rod(pier+Z*.61+Y*.736-X*3.821,pier+Z*.61+Y*.736+X*3.821,.047,"bronze")
        h.box(g+Y*3.78+X*2.72*s,(1.282,1.4,1.719),"patina",.111)
        for j in range(3):
            h.plate(g+Y*(3.655+.277*j)+X*2.72*s+Z*.876,1.09,.112,"ink")
        for i in range(4):
            xx = s*(8.301+i*1.311)
            h.rod((xx,-1.1,-18.862),(xx,.119,-18.862),.104,"iron")
            h.rod((xx,.047,-18.862),(xx,.227,-18.862),.122,"brass")
        h.box((s*10.186,-.326,-18.381),(5.256,.45,.534),"bark")
        h.box((s*10.186,-.101,-18.381),(5.289,.112,.531),"copper")
        h.plate((s*10.186,-.689,-18.084),5.191,.365,"grille")


def gable():
    p = Part("Gatehouse","Rain shelter • millwork, glazed fan and rafter shoes")
    c = V((0,6.24,-17.769))
    # The existing paw remains the brightest detail. Fine bronze spokes join
    # the roundel to the stained transom without drawing over the glass icon.
    p.band(c,1.273,1.411,"bronze",40)
    p.band(c+Z*.009,1.333,1.398,"brass",40)
    for i in range(16):
        d = arc(tau*i/16)
        p.disc(c+d*1.333+Z*.017,.034,"enamel",6)
    for s in [-1,1]:
        # Sawtooth fillets and an enamel drip return beneath the bargeboards.
        p.beam((0,8.308,-17.399),(s*8.282,4.995,-17.399),.175,.129,"bronze")
        p.beam((0,8.431,-17.415),(s*8.282,5.118,-17.415),.206,.121,"brass")
        p.beam((0,8.463,-17.55),(s*8.334,5.131,-17.55),.321,.117,"patina")
        for i in range(12):
            x = .41+i*.649
            where = V((s*x,8.076-.40*x,-17.436))
            p.rod(where-Z*.21,where+Z*.074,.051,"brass",6)
        for i in range(3):
            a = c+X*(1.235*s)+Y*(.2-i*.338)-Z*.39
            b = V(((2.281+i*1.028)*s,7.201-i*.454,-18.159))
            p.beam(a,b,.094,.067,"bronze")
        for x in [4.013,4.571,5.145,5.695,6.269,6.818,7.367]:
            y = 7.977-x*.405
            if y>5.03:
                p.beam((x*s,5.018,-18.246),(x*s,y,-18.246),.068,.054,"bark",Z)
        for y in [5.081,5.325]:
            p.box((s*4.109,y,-18.198),(5.113,.066,.078),"bronze")
        p.box((s*5.765,3.601,-18.363),(2.572,.159,.516),"patina",.039)
        p.box((s*5.765,3.528,-18.311),(2.611,.065,.533),"brass")
        p.box((s*5.66,1.443,-18.556),(2.927,.188,.543),"bark",.041)
        for i in range(4):
            x = s*(4.536+i*.799)
            p.raised((x,.696,-18.645),(.714,1.236,.24),"roof",.057,edge="jade")
            p.plate((x,.659,-18.517),.503,.958,"fir")
        for i in range(7):
            x = s*(4.526+i*.411)
            p.box((x,2.539,-18.634),(.077,1.862,.206),"bark")
        for y in [1.86,2.795,3.232]:
            p.box((s*5.811,y,-18.622),(2.527,.072,.123),"oak")
        p.raised((s*7.224,2.349,-18.452),(.282,4.35,.196),"heart",.041,edge="grain")
        p.raised((s*7.224,.568,-18.33),(.414,1.066,.206),"patina",.041,edge="bronze")
        for y in [.224,.941,3.474,4.241]:
            p.disc((s*7.224,y,-18.218),.064,"brass",7)
        for side in [-1,1]:
            p.beam((s*7.16,3.565,-18.41),(s*7.16+.916*side,4.48,-18.174),.171,.173,"fir")
        for y in [4.407,4.714]:
            p.box((s*7.204,y,-18.177),(2.132,.14,.424),"iron")
        # Diverging rain leaders occupy the existing post, clear of the gate.
        drain = V((s*7.816,.41,-18.306))
        p.wire([drain-Z*.412-Y*.557, drain+Y*.216, drain+Y*3.502,
                drain+Y*3.963+X*(.212*s),drain+Y*4.343+X*(.212*s)],.093,"copper",10)
        for y in [.269,1.871,3.412]:
            p.rod(drain+Y*y,drain+Y*(y+.093),.138,"patina")
        p.plate((s*4.215,2.846,-18.425),.268,.645,"bronze")
        for y in [2.604,3.09]:
            p.disc((s*4.215,y,-18.418),.048,"gold",7)
        # An angled flared speaker and service wires under the canopy.
        axis=(Z-X*s*.44-Y*.32).normalized()
        hub=V((s*5.826,4.08,-18.371))
        p.rod(hub,hub+Y*.495,.041,"bronze")
        p.cone(hub,hub+axis*.499,.079,.263,"patina",12)
        p.cone(hub+axis*.488,hub+axis*.548,.252,.283,"brass",12)
        tx,ty=axes(axis)
        p.disc(hub+axis*.554,.239,"grille",12,tx,ty)
        p.disc(hub+axis*.56,.088,"cast",10,tx,ty)
        swag(p,V((s*7.968,5.04,-18.03)), V((s*10.704,7.687,-17.402)),.452,6)
        swag(p,V((s*10.704,7.687,-17.402)),V((s*12.98,6.659,-10.448)),1.119,10,True)
    # Text at y=4.32, z=-18.84 is still owned by the original sign.
    p.box((0,4.32,-18.997),(6.215,.683,.192),"navy",.078)
    p.rod((0,8.421,-18.107),(0,9.308,-18.107),.072,"patina")
    p.cone((0,9.162,-18.107),(0,9.538,-18.107),.135,.021,"brass",10)
    for s in [-1,1]:
        x = V((10.701*s,9.315,-17.412))
        # Individual rain hoods, junction trunk and wire loop on each flood unit.
        p.raised(x+Y*.681,(2.747,.232,.669),"roof",.057,edge="copper")
        p.box(x-Y*.65,(2.584,.132,.348),"navy")
        p.plate(x-Y*.654+Z*.184,2.339,.041,"brass")
        for d in [-1,1]:
            p.box(x+X*1.261*d,(.096,1.176,.476),"bronze")
        p.wire([x+X*.927-Y*.592,x+X*.841-Y*1.017,x+X*.366-Y*1.364,
                x+X*.227-Y*1.324,x+X*.13-Y*1.236],.034,"tar")
        p.box(x-Y*1.664,(.683,.706,.253),"iron",.075)
        p.plate(x-Y*1.659+Z*.143,.531,.459,"grille")
        for h in [2.131,4.277,6.877]:
            p.box(x-Y*h,(.744,.185,.273),"copper")
        p.cone(x-Y*9.429,x-Y*8.923,.367,.27,"iron",10)
        p.rod(x-Y*9.002,x-Y*8.907,.331,"brass",10)


def concessions():
    p = Part("Outfield","Turnstiles • storm shutters, concessions and guest entry")
    for s in [-1,1]:
        c = V((s*7.182,0,20.754))
        u = -X
        p.box(c+Y*1.937,(9.436,5.652,2.91),"bark",.204,u)
        face = c-Z*1.519
        for y,h,co in [(.271,.343,"roof"),(.996,.128,"copper"),(3.122,.186,"brass"),
                       (3.283,.247,"navy"),(4.848,.246,"patina")]:
            p.box(face+Y*y,(9.462,h,.467),co,.035,u)
        for b in [-1,0,1]:
            panel = face+u*(2.907*b)
            p.raised(panel+Y*2.037,(2.69,1.988,.17),"iron",.033,u,Y,"bronze")
            p.plate(panel+Y*2.048-Z*.095,2.439,1.776,"grille",u)
            for k in range(7):
                p.plate(panel+Y*(1.161+.207*k)-Z*.118,2.476,.067,"roof",u)
            for j in range(4):
                p.plate(panel+Y*2.811-Z*.121+u*((j-1.5)*.614),.553,.291,
                        "window" if (b+j)%3 else "ember",u)
            p.box(panel+Y*1.02,(2.826,.104,.829),"fir",.021,u)
            for i in [-1,1]:
                p.box(panel+u*1.384*i+Y*2.093,(.193,4.617,.21),"roof",.049,u)
            # The shutters just came down. A two-pot counter, torn order
            # chits and a cup are still out on the ledge of the west stand.
            a = panel+Y*1.077-Z*.282
            p.box(a+Y*.031,(1.884,.064,.225),"patina",.017,u)
            p.plate(a-Z*.153-Y*.059,2.351,.029,"bronze",u)
            p.plate(a-Z*.066-Y*.343,2.344,.324,"roof",u,Y,.069)
            if s<0:
                for i in range(2):
                    d = a+u*(.612+i*.175)+Y*.055
                    ink = "brick" if i==0 else "saffron"
                    p.spun(d,[(0,.067,"bronze"),(.061,.072,ink),(.163,.073,"paper"),
                              (.239,.071,ink),(.254,.061,ink),(.271,.034,"enamel"),
                              (.314,.014,ink)],8)
                if b==0:
                    d = a-u*.647+Y*.065
                    p.spun(d,[(0,.05,"enamel"),(.064,.072,"brick"),(.147,.083,"enamel"),
                              (.223,.092,"brick"),(.242,.105,"paper"),(.254,.101,"enamel")],10,caps=True)
                    p.rod(d+Y*.247,d+Y*.38+u*.041,.008,"cloth",5)
            else:
                for side in [-1,1]:
                    d = a+Y*.062+u*(side*.537)
                    p.box(d+Y*.11,(.389,.224,.154),"teal",.037,u)
                    p.plate(d+Y*.125-Z*.082,.329,.084,"paper",u)
                    p.plate(d+Y*.132-Z*.087,.237,.037,"bark",u)
                    p.box(d+Y*.263,(.319,.087,.082),"cream",.017,u)
            # A curled ticket with hand-set horizontal rules.
            if b==0:
                d = panel+Y*1.994-Z*.14
                p.raised(d,(.682,.913,.067),"bark",.033,u,Y,"brass")
                p.plate(d-Z*.043,.561,.761,"enamel",u)
                p.plate(d-Z*.051+Y*.247,.472,.084,"brick",u)
                for j in range(4):
                    p.plate(d-Z*.051+Y*(.109-j*.091),.444-.061*(j%2),.033,"ink",u)
                p.box(d-Z*.07+Y*.372,(.169,.082,.087),"bronze",.017,u)
                continue
            p.plate(panel+Y*4.04,2.669,1.06,"patina",u)
            for i in range(5):
                p.plate(panel+Y*4.031-Z*.021+u*(i-.2*10)*.393,.143,.857,
                        "brass",u)
        marque(p,face+Y*4.036-Z*.127,4.112,1.227,1 if s<0 else 0,u)
        # Striped awning with scalloped valence and projecting eave.
        v = (Y*.416+Z*.909).normalized()
        for i in range(19):
            d = u*((i-9)*.521)
            tint = "canvas" if i%2 else ("petrol" if s<0 else "cloth")
            p.box(face+Y*3.24-Z*.494+d,(.517,1.147,.083),tint,0,u,v)
            p.plate(face+Y*2.913-Z*1.036+d,.517,.269,tint,u,Y,.071)
        for side in [-1,1]:
            p.rod(face+u*side*4.761+Y*2.801,face+u*side*4.761+Y*3.321-Z*1.044,.052,"bronze")
    p.box((0,2.061,19.428),(5.423,5.81,.271),"navy")
    for i in range(9):
        p.box((i*.61-2.44,2.326,19.139),(.545,4.665,.338),"teal",.069,-X)
        p.plate((i*.61-2.44,2.3,18.96),.083,2.919,"brass",-X)
    marque(p,V((0,4.384,18.943)),4.568,1.166,3,-X)
    for x in [-11.369,-2.22,2.22,11.369]:
        p.rod((x,-.849,18.799),(x,7.89,18.799),.093,"patina",8)
        p.rod((x,7.896,18.799),(x,8.084,18.799),.112,"lamp",8)
    swag(p,V((-11.369,7.737,18.799)),V((-2.22,7.737,18.799)),.984,11,True)
    swag(p,V((11.369,7.737,18.799)),V((2.22,7.737,18.799)),.984,11,True)
    p.box((0,-.704,19.361),(26.183,1.114,2.87),"iron")
    for s in [-1,1]:
        # Return cheeks meet the side walls and close the view below the
        # tree skirts. The middle of the entrance is free of new geometry.
        a = V((12.31*s,0.,18.842))
        p.box(a+Y*1.911,(1.296,5.136,1.736),"bark",.097,-X)
        p.box(a+Y*4.488,(1.403,.192,1.866),"copper",.041,-X)
        p.raised(a+Y*2.293-Z*.859,(1.087,3.984,.143),"roof",.066,-X,Y,"bronze")
        p.plate(a+Y*2.286-Z*.938,.814,3.818,"grille",-X)
        for j in range(8):
            p.plate(a+Y*(.613+j*.459)-Z*.948,.637,.117,"teal",-X)
        p.plate(a+Y*3.852-Z*.958,.569,.093,"window",-X)
        p.plate(a+Y*2.213-X*s*.658,.986,3.988,"fir",Z*s,Y,.073)
        for j in range(4):
            p.plate(a+Y*(.619+j*.861)-X*s*.672,.876,.077,"bronze",Z*s)


def pendant(p,c,weight=1.0):
    """A caged work lamp. Aligned to the hanging eye at c."""
    k = weight
    p.spun(c,[(0,.047,"ink"),(-.124,.056,"cast"),(-.177,.141,"bronze"),
              (-.226,.262,"roof"),(-.292,.274,"copper"),(-.302,.223,"gold"),
              (-.319,.141,"ink"),(-.463,.126,"lamp"),(-.518,.077,"light"),
              (-.533,.069,"bronze")],10)
    for i in range(5):
        n = arc(tau*i/5.,X,-Z)
        p.wire([c-Y*.3+n*.172, c-Y*.471+n*.152, c-Y*.541+n*.057], .013*k,"iron",4,False)
    p.rod(c-Y*.531,c-Y*.559,.082,"brass",8)


def wheel(p,c,r,u=X,v=Y):
    # The web is recessed inside a turned rim and tied to a keyed hub.
    n = u.cross(v)
    p.spun(c,[(0,.748*r,"cast"),(0,r,"cast"),(.109*r,r,"bronze"),(.165*r,.955*r,"copper"),
              (.165*r,.806*r,"brass"),(.128*r,.751*r,"bronze"),(0,.748*r,"iron")],24,u,v)
    for i in range(6):
        q = arc(tau*i/6,u,v)
        d = c + n*.081*r
        p.beam(d+q*.127*r,d+q*.831*r,.121*r,.093*r,"patina",n,caps=False)
        p.disc(d+q*.888*r+n*.093*r,r*.048,"tar",7,u,v)
    p.rod(c,c+n*.181*r,.207*r,"bronze",10)
    p.rod(c+n*.181*r,c+n*.229*r,.112*r,"brass",6)


def rafters():
    p = Part("Rafters","King trusses • beams, spring hangers and drain conduit")
    for z in [-24.,-30.,-36.,-42.]:
        # Wrapped end grain and steel capitals on the existing posts.
        for s in [-1,1]:
            c = V((s*6.5,0,z))
            p.raised(c+Y*1.897+Z*.177,(.318,3.63,.078),"grain",.034,edge="fir")
            p.raised(c+Y*.324+Z*.039,(.422,.648,.445),"roof",.061)
            p.box(c+Y*.568,(.463,.077,.491),"copper")
            for y in [.288,.509,3.217,3.893]:
                p.disc(c+Z*.273+Y*y,.051,"brass",6)
            p.box(c+Y*3.237,(.482,.355,.493),"iron",.047)
            p.plate(c+Z*.24+Y*2.431,.166,1.17,"window")
            p.beam(c+Y*3.23+Z*.183,c+Y*4.117+Z*.183-X*(s*1.361),.139,.207,"fir",Z)
            p.box(c+Y*3.99-X*(s*1.053),(1.128,.278,.475),"heart",.045)
            p.plate(c+Y*4.002+Z*.249-X*(s*1.061),.334,.286,"bronze",bevel=.045)
            for x in [.997,1.135]:
                p.disc(c+Y*4.002+Z*.258-X*(s*x),.045,"gold",6)
    for z in [-27.,-33.,-39.]:
        center=V((0,3.445 if z>-39 else 3.731,z))
        p.box(center-Y*.088,(12.711,.073,.266),"fir",.029)
        p.box(center+Y*.073,(12.662,.055,.185),"brass")
        for s in [-1,1]:
            # Low, bent lamination beneath a straight Warren truss. The curve
            # passes over the centre line and sweeps into the wall bracket.
            def curve(t,h):
                return center+X*s*(2.86+2.987*cos(t))+Y*(h-.723*(1.-sin(t)))
            for i in range(6):
                a,b = i*pi/12,(i+1)*pi/12
                for h,depth,col in [(-.061,-.186,"fir"),(-.186,-.208,"brass")]:
                    contour = [curve(a,h),curve(b,h),curve(b,depth),curve(a,depth)]
                    p.panel([q+Z*.109 for q in contour],col,Z)
                    p.panel([q-Z*.109 for q in contour],col,-Z)
                p.panel([curve(a,-.208)-Z*.109,curve(b,-.208)-Z*.109,
                         curve(b,-.208)+Z*.109,curve(a,-.208)+Z*.109],"bark",-Y)
            p.beam(center-X*s*(-5.841)-Y*.68,center+X*s*6.89-Y*.68,.227,.107,"fir")
            p.box(center+X*s*5.838-Y*.701,(.294,.206,.249),"roof",.042)
            for x in [2.,4.,5.8]:
                anchor=center+X*x*s
                p.raised(anchor+Z*.121,(.262,.229,.085),"bronze",.029,edge="brass")
                p.disc(anchor+Z*.174,.051,"silver",6)
            anchor = center+X*4.39*s+Z*.367
            p.rod(anchor+Y*.635,anchor,.026,"iron",6)
            pendant(p,anchor)
            # Loose copper-wrapped service leads between successive ceramic eyes.
            lead = V((5.23*s,3.812,z))
            if z>-39:
                path = [lead-Z*(i*.75)-Y*(.423*sin(pi*i/8.)) for i in range(9)]
                p.wire(path,.037,"bronze",5)
                p.wire([q-X*.124*s+Y*.071 for q in path],.029,"tar",5)
        # Anchor the existing centre Warren plate. No decoration descends below 3 m.
        p.raised(center+Z*.136+Y*.082,(.502,.322,.074),"iron",.039,edge="brass")
        p.disc(center+Z*.186+Y*.09,.104,"copper",12)
        p.disc(center+Z*.192+Y*.09,.046,"gold",6)
        if z>-39:
            p.wire([center-X*2.08+Y*.08,center-X*1.307-Y*.278,
                    center-Y*.352,center+X*1.307-Y*.278,center+X*2.08+Y*.08],.027,"bronze",5)
    # A narrow backing seats the existing scripted shed notice.
    a = V((-2.,3.155,-34.882))
    p.raised(a,(2.411,.424,.097),"ink",.036,edge="copper")
    for s in [-1,1]:
        p.rod(a+X*s*1.01,a+X*s*1.01+Y*1.102,.026,"brass",6)
        for z in [-23.81,-29.84,-35.88,-41.912]:
            t = V((2.72*s,3.832,z))
            # Folded sheet shade around the existing four bars of warm light.
            for dx in [-.148,.148]:
                p.box(t+X*dx,(.072,.243,3.909),"bronze",.02)
            for dz in [-1.903,1.903]:
                p.box(t+Z*dz,(.374,.281,.081),"cast",.027)
    # The front intake board is separately labelled by the real switch state.
    c = V((0,3.484,-42.766))
    for s in [-1,1]:
        p.box(c+X*2.192*s,(.119,1.144,.151),"bronze",.029)
        p.plate(c+X*2.195*s+Z*.086,.049,.914,"gold")
        p.box(c+X*2.824*s,(1.142,.867,.256),"roof",.09)
        p.plate(c+X*2.821*s+Z*.134,.973,.661,"grille")
        for dy in [-.221,0,.221]:
            p.box(c+X*2.821*s+Z*.171+Y*dy,(.93,.044,.103),"copper")
        p.box(c+Y*.541*s,(4.388,.076,.139),"roof")
        p.plate(c+Y*.534*s+Z*.08,4.186,.024,"brass")


def gear_room():
    p = Part("KitRoom","Quartermaster • cooler, vent shutters and field stores")
    c = V((2.897,0,-34.))
    for y,h in [(.152,.194),(2.699,.211)]:
        p.raised(c+Y*y,(4.17,h,.118),"patina",.046,Z,Y,"brass")
        p.plate(c+Y*y-X*.066,3.953,.036,"copper",Z)
    for i,z in enumerate([-2.,-.668,.668,2.]):
        a = c+Z*z
        p.raised(a+Y*1.406,(.128,2.652,.154),"roof",.039,Z,Y,"copper")
        for y in [.313,1.32,2.458]:
            p.disc(a+Y*y-X*.083,.037,"gold",7,Z)
    for offset in [-1.328,0.,1.328]:
        a = c+Z*offset
        p.plate(a+Y*1.364+X*.035,1.191,1.911,"grille",Z)
        for i in range(5):
            p.box(a+Y*(.741+i*.303)+X*.026,(1.213,.058,.066),"cast",.02,Z)
    # Preserve the brass paw and prohibited symbol at x=2.85. Frame it.
    c = V((2.834,1.479,-33.98))
    p.band(c,.582,.655,"copper",26,Z)
    p.band(c-X*.01,.558,.602,"brass",26,Z)
    for s in [-1,1]:
        a = c+Z*(s*1.336)
        p.raised(a+X*.034+Y*.04,(.639,.334,.096),"iron",.038,Z,Y,"bronze")
        p.plate(a-X*.022+Y*.078,.471,.133,"enamel",Z)
        for i in range(3):
            p.plate(a-X*.026+Y*.077+Z*(i-1)*.121,.062,.083,"teal",Z)
    c = V((4.604,0.,-31.595))
    p.box(c+Y*2.701,(3.064,.198,.162),"roof",.048)
    p.box(c+Y*.174,(3.074,.197,.132),"copper",.032)
    # Pressed corners over the existing shutter. Keep the cones and ball visible.
    for dx in [-1.493,1.493]:
        p.raised(c+X*dx+Y*1.417,(.102,2.686,.105),"roof",.042,edge="brass")
        for y in [.24,1.379,2.433]:
            p.disc(c+X*dx+Y*y+Z*.063,.037,"gold",6)
    # The cooler sits on the front rail, clear of the big lamp.
    a = V((3.614,2.796,-32.298))
    p.spun(a,[(0,.239,"wine"),(.042,.284,"navy"),(.104,.286,"enamel"),(.472,.275,"brick"),
              (.52,.306,"enamel"),(.61,.292,"paper"),(.634,.108,"cream")],14,caps=True)
    p.rod(a+Y*.196+Z*.219,a+Y*.196+Z*.351,.048,"silver")
    p.box(a+Y*.252+Z*.332,(.107,.045,.066),"teal",.012)
    for dx in [-.26,.26]:
        p.wire([a+X*dx+Y*.457,a+X*(dx*1.306)+Y*.431,a+X*(dx*1.306)+Y*.352,
                a+X*dx+Y*.311],.034,"enamel",5)
    for i in range(4):
        u = a+X*(.511+i*.138)
        p.cone(u,u+Y*(.163+.08*(i%2)),.047,.062,"paper",8)
    # A second vented tray spans the west door only.
    for i in range(5):
        c = V((-6.702,0.,-24.9-i*.955))
        p.plate(c+Y*.45,.701,.191,"grille",-Z)
        p.plate(c+Y*2.413,.673,.069,"copper",-Z)
        p.plate(c+Y*1.066+Z*.304,.055,.381,"gold",-Z)
        for j in range(2):
            p.disc(c+Y*(1.098+.302*j)-Z*.34,.036,"brass",6,-Z)
    # Custom Lost / Fetched sign and a scroll of handwritten player forms.
    marque(p,V((-6.644,2.636,-32.686)),3.591,.704,5,-Z)
    marque(p,V((6.738,2.286,-22.811)),3.102,.948,13,Z)
    p.box((-6.675,.273,-33.01),(.102,.154,5.012),"bronze")
    for z in [-33.1,-34.925]:
        c = V((-6.617,1.31,z))
        p.raised(c,(.539,.798,.127),"bark",.048,-Z,Y,"fir")
        p.plate(c+X*.074,.463,.657,"paper",-Z)
        for i in range(7):
            p.plate(c+X*.079+Y*(.225-i*.072),.348-.027*(i%3),.021,"bark",-Z)
        p.box(c+X*.091+Y*.331,(.067,.062,.243),"brass")
    p = Part("KitRoom","Ground crew • copper boiler return and narrow-belt drive")
    for i,x in enumerate([-5.4,-4.4,-3.4]):
        a = V((x,0,-36.5))
        p.cone(a+Y*1.809,a+Y*2.597,.168,.144,"bronze",10)
        for y in [1.834,2.567,2.772]:
            p.rod(a+Y*y,a+Y*(y+.061),.182,"brass",10)
        p.wire([a+Y*3.22,a+Y*3.496,a+Y*3.631-Z*.233,a+Y*3.631-Z*1.824,
                a+Y*3.851-Z*2.063,a+Y*4.204-Z*2.063],.147,"iron",8)
        p.rod(a+Y*3.631-Z*1.252,a+Y*3.631-Z*1.338,.184,"copper")
    # The small flywheel, housing and return are on the upper deck of the boiler.
    a = V((-4.892,2.104,-36.058))
    p.rod(a-Z*.103,a+Z*.043,.427,"ink",24)
    p.rod(a-Z*.279,a-Z*.091,.341,"roof",12)
    p.beam(a-Y*.54,a,.246,.358,"cast",Z)
    p.box(a-Y*.463,(.73,.109,.464),"bronze",.048)
    p.rod(a,a+Z*.163,.057,"cast",8)
    wheel(Part("Governor","Governor • flywheel",a),a+Z*.058,.387)
    # Curled return line and ball-check housing under the gauge.
    p.wire([V((-3.359,2.78,-36.417)),V((-3.253,2.446,-36.234)),V((-3.237,1.819,-35.997)),
            V((-3.24,1.538,-35.812)),V((-3.201,.407,-35.827)),V((-3.785,.308,-35.782))],.054,"copper",7)
    for y in [.36,1.189,1.568]:
        a=V((-3.213,y,-35.84))
        p.rod(a,a+Y*.072,.109,"brass",7)
    # Frame both active fans without covering their rotating blades.
    for s in [-1,1]:
        a = V((5.93*s,2.42,-44.206))
        # A turned intake lip and a louvered cheek meet the real tunnel
        # wall which cuts through the inner side of each older housing.
        p.spun(a,[(0.,.971,"iron"),(.034,.934,"brass"),(.156,.894,"roof"),
                  (.257,.902,"iron"),(.272,.862,"bronze")],28,-X,Y,inside=True)
        p.band(a,.971,1.065,"bronze",28)
        p.band(a+Z*.007,1.02,1.038,"brass",28)
        p.panel([a+Z*.017-X*s*.962*cos(t)+Y*.962*sin(t)
                 for t in steps(12,-1.037,2.074)],"grille",Z)
        for j in [-2,-1,0,1,2]:
            y=j*.244
            width=sqrt(.881-y*y)-.512
            p.plate(a+Y*y+Z*.027-X*s*(.518+width*.5),width,.064,"patina")
        p.box(a-X*s*.525+Z*.031,(.073,1.674,.074),"bronze",.012)
        p.plate(a-X*s*.525+Z*.078,.031,1.519,"brass")
        for i in range(12):
            p.disc(a+Z*.012+arc(i*tau/12)*1.019,.042,"steel",6)
        for y in [.309,.614,.919]:
            p.plate(a+Z*.021+Y*(y-a.y),1.62,.148,"grille")


def pressure_meter(p,c,r,tag,u=X,v=Y):
    n=u.cross(v)
    p.rod(c-n*.26,c,r*1.164,"roof",24)
    p.spun(c,[(0,r*1.194,"navy"),(r*.13,r*1.193,"bronze"),(.17*r,r*1.116,"gold"),
              (.17*r,r*1.054,"brass"),(.12*r,.99*r,"ink")],24,u,v)
    center = c+n*.138*r
    p.disc(center,r,"light",24,u,v)
    p.band(center+n*.005,r*.695,r*.869,"brick",8,u,v,-.397,.963)
    for i in range(17):
        angle = -.3927+i*3.927/16
        d = arc(angle,u,v)
        length = .28 if i%4 == 0 else .161
        p.plate(center+n*.009+d*(r*(.881-.5*length)),length*r,.055*r,"navy",d,n.cross(d))
    axle = center+n*.018
    p.disc(axle,.168*r,"bronze",12,u,v)
    pointer = Part(tag,"Line pressure • balanced needle",axle)
    pointer.panel([axle+n*.007+u*r*x+v*r*y for x,y in
                   [(-.098,-.27),(.101,-.27),(.042,.36),(0,.823),(-.042,.36)]],"brick",n)
    pointer.disc(axle+n*.012,.106*r,"navy",8,u,v)


def arches():
    # Elliptical groins bolt onto each of the rectangular ribs. Their inner
    # spandrels leave the original centre luminaires and contact strip open.
    for z in [-50,-55,-60,-65,-70,-75,-80]:
        p = Part("Concourse","Collector %d • flanged steel and key bricks" % (-z))
        for s in [-1,1]:
            def spring(t,d):
                return V((s*(1.066+(3.487-d)*cos(t)),2.481+(1.431-d)*sin(t),z))
            for i in range(6):
                a,b = i*pi/12,(i+1)*pi/12
                a0,a1,b0,b1 = spring(a,0),spring(a,.297),spring(b,0),spring(b,.297)
                near,far = Z*.179,-Z*.179
                p.panel([a0+near,b0+near,b1+near,a1+near],"roof" if i%2==0 else "patina",Z)
                p.panel([a0+far,b0+far,b1+far,a1+far],"roof",-Z)
                p.panel([a1+near,a1+far,b1+far,b1+near],"iron",-Y-X*s)
                p.panel([a0+near,a0+far,b0+far,b0+near],"iron",Y+X*s)
                p.panel([spring(a,.184)+Z*.187,spring(a,.242)+Z*.187,
                         spring(b,.242)+Z*.187,spring(b,.184)+Z*.187],"copper",Z)
                p.disc(spring((a+b)*.5,.091)+Z*.19,.043,"brass",6)
            p.box((4.435*s,2.51,z),(.323,.184,.49),"iron",.053)
            p.raised((4.419*s,2.273,z+.235),(.285,.603,.093),"bronze",.038)
            p.plate((4.427*s,2.28,z+.286),.094,.414,"sky")
            p.raised((1.158*s,3.619,z+.04),(.232,.289,.651),"iron",.035,edge="copper")
            p.plate((1.163*s,3.631,z+.377),.089,.191,"window")
            if z in (-50,-65,-80):
                for x in [1.51,1.865,2.221]:
                    center = V((x*s,3.55-(x-1.52)*.12,z+.189))
                    p.plate(center,.23,.114,"wash",bevel=.037)
                a = V((s*3.635,3.519,z))
                p.rod(a,a-Z*.46,.154,"cast")
        # Bezel and return around the game's cool central bar.
        p.box((0.,3.714,z+.493),(2.447,.183,.445),"ink",.031)
        p.box((0.,3.664,z+.727),(2.33,.084,.058),"patina",.014)
        p.plate((0.,3.612,z+.765),2.142,.033,"mint")
        for x in [-.959,.959]:
            p.box((x,3.621,z+.536),(.049,.219,.411),"bronze")
    p = Part("Concourse","Intake • lacing and suspended tray")
    for x,r,tone in [(-2.799,.072,"patina"),(-2.48,.118,"copper"),(-2.206,.071,"bronze")]:
        p.rod((x,3.624,-47),(x,3.624,-81.251),r,tone,8)
    for z in [-47.49,-52.55,-57.66,-62.49,-67.52,-72.551,-77.462]:
        p.box((-2.521,3.462,z),(.923,.061,.081),"cast")
        for x in [-2.929,-2.087]:
            p.rod((x,3.457,z),(x,3.949,z),.032,"iron",5)
    for i,z in enumerate([-50.6,-56.013,-60.612,-66.141,-70.486,-75.66]):
        h = V((3.897,2.601,z))
        p.rod(h-Z*.073,h+Z*.073,.237,"cast",10)
        p.rod(h-Z*.036,h+Z*.026,.258,"bronze",10)
        p.beam(h+Y*.211,h+Y*.964,.067,.094,"bronze")
        # Cable on standoff eyes dipping from the left tray toward the inlet.
        if i+1 < 6:
            start = V((-2.019,3.547,z))
            cable = [start+Z*(.611*i)-Y*(.393*sin(pi*i/8)) for i in range(9)]
            p.wire(cable,.032,"tar",5,False)
    # Ceiling signs hang on fixed clips and keep 3 m of clearance throughout.
    marque(p,V((0,3.281,-48.174)),3.019,.581,6)
    for x in [-1.217,1.217]:
        p.rod((x,3.38,-48.178),(x,3.963,-48.178),.037,"bronze",6)


def dewatering():
    p = Part("Circulation","Low service • exposed steam manifold and sight glass")
    # A warm pressure instrument hangs beside the fork. The gauge needle and
    # gooseneck return come into view before the lower pump wheel.
    c = V((-3.543,3.131,-66.763))
    p.raised(c-Z*.197,(1.584,1.338,.246),"roof",.071,edge="copper")
    p.plate(c-Z*.059,1.41,1.167,"grille",bevel=.068)
    pressure_meter(p,c,.409,"Needle")
    for s in [-1,1]:
        a = c+X*s*.635
        p.wire([a-Y*.582,a+Y*.456,a+Y*.628-Z*.183,a+Y*.628-Z*2.214,
                a+Y*.793-Z*2.425],.077,"copper",7)
        for y in [-.404,.326]:
            p.rod(a+Y*y,a+Y*(y+.083),.116,"brass")
    p.wire([c-Y*.43,c-Y*.689,c-Y*.843-X*.18,c-Y*.843-X*.754,
            c-Y*.966-X*.956,c-Y*2.176-X*.956],.091,"bronze",8)
    # Thickened volute behind the existing six-spoke hand wheel. The new rim
    # echoes its thirty-eight degree yaw. Do not obscure the original spokes.
    face = (.731*X+.681*Z).normalized()
    u = Y.cross(face)
    q = V((-4.051,1.417,-64.971))
    p.band(q+face*.203,.711,.892,"bronze",28,u,Y)
    p.band(q+face*.213,.751,.815,"copper",28,u,Y)
    for i in range(10):
        p.disc(q+face*.226+arc(i*tau/10,u,Y)*.777,.052,"pin",6,u,Y)
    for x in [-4.286,-3.909]:
        p.rod((x,.266,-64.908),(x,.912,-64.908),.112,"iron")
    p.box((-4.11,.146,-65.067),(1.032,.245,1.657),"iron",.069)
    p.raised((-4.183,1.273,-66.964),(1.566,1.874,.168),"iron",.053,-Z,Y,"bronze")
    p.plate((-4.087,1.265,-66.964),1.333,1.589,"grille",-Z)
    marque(p,V((-4.029,1.599,-66.964)),1.23,.473,10,-Z)
    for s in [-1,1]:
        for i in range(4):
            c = V((-4.017,.846+s*.111,-66.558-.253*i))
            p.plate(c,.171,.116,"mint" if i<3 and s>0 else "steel",-Z)
    for z in [-68.21,-73.94,-78.89]:
        # Pipe unions and a continuous return on the wall side of the path.
        c = V((-4.197,3.374,z))
        p.rod(c-Z*.093,c+Z*.093,.309,"bronze",10)
        p.rod(c-Z*.049,c+Z*.038,.341,"brass",10)
    p.wire([V((-4.194,3.37,-76.102)),V((-4.194,3.37,-79.611)),
            V((-4.194,3.074,-80.162)),V((-4.194,.716,-80.162)),
            V((-4.194,.317,-80.467)),V((-4.194,-.127,-80.467))],.181,"roof",9)
    p = Part("Circulation","High service • main pipe struts and expansion chamber")
    # The canted cylinder bridges the otherwise disconnected yellow pipe ends.
    for z in [-46.041,-79.974]:
        d = 1. if z>-50 else -1.
        p.wire([V((3.91,2.594,z)),V((3.907,2.594,z+d*.381)),
                V((4.167,2.594,z+d*.729)),V((4.647,2.594,z+d*.733))],.174,"bronze",10)
        p.rod((4.416,2.594,z+d*.733),(4.544,2.594,z+d*.733),.303,"copper",10)
    # A pair of anti-vibration joints break up the long conduit. The
    # previously plain spans now have short flexible boots and hanger eyes.
    for z in [-51.26,-55.33,-60.816,-63.341,-70.466,-76.376]:
        a = V((3.901,2.602,z))
        p.rod(a-Z*.172,a+Z*.172,.187,"roof",12)
        p.rod(a-Z*.084,a+Z*.084,.209,"copper",12)
        for k in [-1,1]:
            p.rod(a+Z*(.072*k),a+Z*(.116*k),.234,"bronze",12)
            p.disc(a-Z*.126*k+Y*.198,.026,"gold",6,-X*k)
        p.beam(a+Y*.174,a+Y*.653+X*.419,.088,.088,"patina")
        p.box(a+Y*.681+X*.426,(.255,.205,.376),"bronze",.043)
        for d in [-1,1]:
            c = V((3.899,2.602,z+d*.165))
            p.rod(c-Z*.026,c+Z*.026,.198,"navy",10,False)
        c = V((4.417,.693,z))
        if z>=-60.9 or z<=-74.:
            p.raised(c,(1.487,.694,.127),"bronze",.054,Z,Y,"patina")
            p.plate(c-X*.071,1.292,.522,"grille",Z)
    # Flush cast kick rail just below the divider cap and inset guide studs.
    for s in [-1,1]:
        p.box((1.55+s*.253,1.297,-65.),(.035,.079,5.572),"iron")
        p.box((1.55+s*.253,.227,-65.),(.035,.154,5.527),"roof")
        for i in range(4):
            z = -62.647-i*1.563
            for y in [.391,1.176]:
                p.disc((1.55+s*.269,y,z),.034,"copper",6,-Z*s)
    for x in [1.37,1.72]:
        p.rod((x,.067,-62.146),(x,1.249,-62.146),.051,"patina")
    p.plate((1.55,.694,-62.18),.226,.93,"grille")
    for y in [.377,.632,.887]:
        p.plate((1.55,y,-62.174),.128,.098,"orange")
    for side in [-1,1]:
        # Beacon hoses occupy the outside section of the cast pier.
        c = V((side*4.313,1.861,-82.196))
        p.raised(c,(.298,3.72,.156),"roof",.046,edge="bronze")
        p.plate(c+Z*.082,.123,3.387,"iron")
        for j in range(6):
            p.plate(c+Y*(j-2.5)*.504+Z*.087,.073,.274,"mint" if j>3 else "patina")
        p.wire([c-X*side*.064+Y*.941,c-X*side*.218+Y*1.409,
                c-X*side*1.113+Y*1.838,c-X*side*2.164+Y*1.838],.046,"brass",6)
    # Heavy side louvers reflect light in brief rows rather than a flat tile.
    for s in [-1,1]:
        u = Z*s
        n = X*-s
        slots = [-49.717,-54.68,-75.473] if s<0 else [-49.713,-56.74,-62.714,-72.601,-78.744]
        for z in slots:
            c=V((4.447*s,1.786,z))
            p.raised(c,(1.432,1.447,.087),"steel",.031,u,Y,"cast")
            p.plate(c+n*.049,1.296,1.305,"grille",u)
            for j in range(5):
                p.box(c+n*.073+Y*(j*.231-.462),(1.19,.056,.077),"patina",0,u)
        for z in [-48.,-54.,-68.,-73.,-78.]:
            top = V((s*4.251,2.924,z))
            p.raised(top+Y*.126,(1.244,.184,.393),"iron",.034,u,Y,"bronze")
            p.plate(top+n*.155,1.052,.086,"tube",u)


def scanner():
    # Ceramic scanning ring. The carriage at z=-110 remains a separate,
    # progression-owned device. Everything moving here stays above the arch.
    p = Part("Laboratory","Inspection hall • vitreous porcelain gantry")
    # Leave sightlines to the real header clear from the lab threshold.
    c = V((0,4.413,-102.724))
    p.spun(c,[(.303,2.31,"navy"),(.23,2.611,"steel"),(.192,2.71,"roof"),
              (.128,2.73,"brass"),(.04,2.696,"enamel"),(-.115,2.646,"enamel"),
              (-.169,2.526,"iron"),(-.193,2.48,"bronze"),(-.192,2.349,"mint"),
              (-.141,2.248,"roof"),(.042,2.243,"navy"),(.206,2.31,"iron")],56)
    # Fan ribs and feed channels register the ring with the ceiling lamps.
    for i in range(12):
        d = arc(i*tau/12,X,-Z)
        tang = Y.cross(d)
        h = c+d*2.545
        p.box(h+Y*.214,(.214,.495,.268),"cast",.041,tang)
        p.plate(h+d*.148+Y*.093,.147,.167,"bronze",tang)
        p.box(h-Y*.157,(.138,.084,.257),"iron",.024,tang)
        p.disc(h-Y*.211,.048,"gold",7,tang,d)
        if i%3==0:
            p.wire([h+Y*.129,h+Y*.316-d*.277,h+Y*.34-d*1.636,
                    h+Y*.143-d*1.873],.114,"iron",7)
    core = c+Y*.046
    p.spun(core,[(.512,.327,"brass"),(.27,.453,"iron"),(.139,.883,"roof"),
                 (.024,.902,"teal"),(-.058,.873,"enamel"),(-.119,.791,"silver"),
                 (-.122,.683,"mint"),(-.089,.611,"iron"),(.024,.587,"grille")],24,caps=True)
    p.rod(core-Y*.116,core-Y*.334,.248,"teal",16)
    p.cone(core-Y*.339,core-Y*.434,.216,.153,"mint",14)
    p.disc(core-Y*.439,.142,"tube",14,X,Z)
    g = Part("Carousel","Inspection hall • rotating optical gates",c)
    g.band(c-Y*.019,.971,2.186,"grille",40,X,Z)
    g.band(c-Y*.032,1.891,2.063,"patina",36,X,Z)
    for i in range(6):
        d = arc(i*tau/6,X,Z)
        t = Y.cross(d)
        g.band(c-Y*.043,1.146,1.756,"sky" if i%2 else "navy",6,X,Z,i*tau/6+.052,.566)
        g.box(c+d*1.539-Y*.092,(.143,.17,1.216),"enamel",.031,t)
        g.rod(c+d*1.986-Y*.163,c+d*1.986-Y*.295,.157,"bronze",10)
        g.disc(c+d*1.986-Y*.301,.113,"tube" if i%3 else "lamp",10,t,d)
    # Angled pairs of fixtures flanking the actual scanner entrance.
    for side in [-1,1]:
        q = V((side*2.753,0,-109.616))
        for y in [.27,.68,3.295,3.716]:
            p.raised(q+Y*y+X*.351*side,(.23,.243,.406),"patina",.038,edge="copper")
        p.rod(q+Y*.293+X*.437*side-Z*.095,q+Y*3.817+X*.437*side-Z*.095,.076,"cast")
        for y in [1.19,2.56,3.681]:
            a = q+Y*y+X*.432*side-Z*.102
            p.rod(a,a+Y*.126,.121,"silver",7)
        p.wire([q+Y*3.81+X*.437*side-Z*.095,q+Y*4.22+X*.517*side-Z*.094,
                q+Y*4.44+X*.949*side,q+Y*4.44+X*2.493*side,q+Y*4.73+X*2.789*side],
               .109,"teal",8)
        # Pale faceted inspection hood wrapped around the old gate silhouette.
        p.panel([q+X*side*x+Y*y+Z*.168 for x,y in
                 [(.274,3.716),(.858,4.194),(.858,4.404),(.054,4.404),(-.569,4.207),
                  (-.29,3.969),(.186,3.969)]],"enamel",Z)
        p.band(q+Y*3.978+X*side*.464+Z*.181,.122,.209,"bronze",16)
        p.disc(q+Y*3.978+X*side*.464+Z*.187,.113,"glass",16)
    # Fixed backings let the original queue digits, header and status read.
    ticket = V((-5.443,3.767,-106.103))
    for dy in [-.676,.696]:
        p.box(ticket+Y*dy,(4.37,.125,.469),"roof",.035)
        p.plate(ticket+Y*dy+Z*.244,4.162,.056,"copper")
    for side in [-1,1]:
        a = ticket+X*side*2.151
        p.raised(a,(.17,1.189,.273),"cast",.05,edge="silver")
        p.plate(a+Z*.147,.072,.929,"bronze")
        p.box(a+Y*.796-Z*.806,(.188,.338,1.915),"teal",.053)
    marque(p,ticket+Y*.83+Z*.171,2.326,.322,15)
    # A lightbox faces the aisle while an oscilloscope needle tracks the
    # physiological result of an overwhelmingly joyful checkup.
    p = Part("Laboratory","Joy meter • cathode tube and clipped record cards")
    c = V((6.533,3.716,-107.438))
    u = (.783*X+.622*Z).normalized()
    n = u.cross(Y)
    p.raised(c,(4.168,1.597,.563),"teal",.146,u,Y,"silver")
    p.raised(c+n*.278,(3.894,1.339,.169),"ink",.071,u,Y,"patina")
    marque(p,c+n*.362+Y*.341,3.031,.582,7,u,Y,"brass",.064)
    p.panel([c+n*.375+x*u+Y*y for x,y in [(-1.461,-.577),(1.464,-.577),(1.464,-.019),(-1.461,-.019)]],
            "scope",coords=[(0,0),(1,0),(1,1),(0,1)])
    for s in [-1,1]:
        a = c+u*s*1.682
        p.rod(a+Y*.551,a+Y*1.035,.083,"iron")
        p.rod(a+Y*.858,a+Y*.951,.124,"bronze")
        for j in range(4):
            lamp = a+n*.372+Y*(j*.298-.439)
            p.disc(lamp,.092,"cast",10,u)
            p.disc(lamp+n*.009,.062,"mint" if j%3 else "orange",8,u)
    # The articulated umbilical goes over the lab doors, not through the sign.
    p.wire([c+u*1.897,c+u*2.124+Y*.239,c+u*2.139+Y*.572,
            V((9.34,4.302,-106.277)),V((9.79,4.302,-106.811)),
            V((9.79,4.302,-111.589)),V((9.38,4.081,-112.22)),V((9.38,3.006,-112.22))],
           .103,"roof",8)
    for y in [3.273,3.912]:
        p.rod((9.38,y,-112.22),(9.38,y+.104,-112.22),.136,"brass")
    # A thin animated chart over the existing instrument bank.
    c=V((9.052,1.632,-112.646))
    p.raised(c,(1.713,.367,.121),"navy",.033,Z,Y,"copper")
    p.panel([c-X*.071+Z*x+Y*y for x,y in [(-.731,-.121),(.731,-.121),(.731,.121),(-.731,.121)]],
            "scope",coords=[(0,0),(1,0),(1,1),(0,1)])


def records():
    p = Part("Registry","Records hall • raked glass and a numbered files arcade")
    # Wedge-shaped roof margins and riveted spandrels transform the repeated
    # cabinet banks into a gallery. Stay out of the real wall opening.
    for s in [-1,1]:
        n = X*-s
        u = Z*s
        edge = V((s*10.966,0.,-102.896))
        for close,height,width,thick,tint in [(.216,4.112,.36,.331,"teal"),
                (.487,4.284,.277,.38,"enamel"),(.681,4.473,.17,.445,"cast"),
                (.632,4.136,.14,.126,"bronze"),(.326,3.886,.205,.088,"tube")]:
            p.box(edge+n*close+Y*height,(37.287,thick,width),tint,.027,u)
        # Vertical buttresses. The central east bay belongs to the dog park.
        for z in [-84.221,-89.994,-96.,-102.,-108.,-114.,-119.82]:
            if s>0 and z==-102:
                continue
            a = V((11.063*s,0,z))
            p.raised(a+Y*2.081,(.236,3.386,.349),"enamel",.042,u,Y,"silver")
            p.plate(a+Y*2.271+n*.187,.13,2.701,"teal",u)
            p.beam(a+Y*3.339,a+n*.831+Y*4.309,.176,.143,"silver",u)
            for y in [.627,1.015,3.327,3.673]:
                p.box(a+Y*y,(.352,.119,.48),"roof",.028,u)
                p.plate(a+Y*y+n*.244,.186,.072,"brass",u)
        for z in [-87.,-93.,-99.,-105.,-111.,-117.]:
            if s>0 and z in (-99.,-105.):
                continue
            a = V((11.117*s,0,z))
            for dy,tone in [(.485,"navy"),(.69,"patina"),(.874,"cast")]:
                p.plate(a+Y*dy,5.341,.122,tone,u)
            p.plate(a+Y*3.516,5.142,.183,"glass",u)
            for side in [-1,1]:
                end = a+u*side*2.18
                p.raised(end+Y*2.196,(.656,1.915,.153),"roof",.053,u,Y,"patina")
                p.plate(end+Y*2.153+n*.088,.45,1.634,"grille",u)
                for y in [1.705,2.204,2.686]:
                    p.plate(end+Y*y+n*.093,.283,.086,"haze",u)
            for dy in [1.176,1.784,2.388,2.957]:
                p.plate(a+Y*dy+n*.112,3.124,.047,"bronze",u)
        # Four case-light housings around the existing transverse lamps.
        for z in [-87.997,-96.018,-105.951,-116.029]:
            a = V((s*2.958,4.577,z))
            p.box(a,(.163,.219,.599),"bronze",.034)
            p.box(a-X*1.427*s+Z*.22,(2.976,.116,.091),"patina")
            p.box(a-X*1.427*s-Z*.22,(2.976,.116,.091),"roof")
            p.box(a+X*.486*s,(.762,.148,.337),"cast",.046)
            if z > -105.:
                p.beam(a+X*.317*s,a+X*7.503*s,.174,.166,"roof")
    # These return walls are beyond the lab slab at z=-84. A right-angle turn
    # no longer exposes the underside of the neighbouring room or its trees.
    for s in [-1,1]:
        c = V((s*8.44,2.17,-83.745))
        p.box(c,(7.011,5.563,.289),"teal",.072,-X)
        for i in [-1,0,1]:
            a = c+X*i*2.294-Z*.159
            p.raised(a,(2.148,3.851,.191),"patina",.069,-X,Y,"silver")
            p.plate(a-Z*.107,1.942,3.274,"night",-X)
            for row in range(5):
                panel = a+Y*(row-2)*.617-Z*.112
                p.plate(panel,1.806,.539,"teal" if (i+row)%3 else "roof",-X,Y,.048)
                p.plate(panel-Z*.009,.757,.161,"ink",-X)
                p.plate(panel-Z*.017,.645,.096,"cream" if (i+row)%4 else "sky",-X)
            p.box(a+Y*1.903,(1.813,.106,.443),"bronze",.034,-X)
        p.box(c+Y*2.003-Z*.234,(7.237,.455,.376),"roof",.096,-X)
        p.plate(c+Y*1.961-Z*.429,5.727,.123,"mint",-X)
    p.box((0,4.348,-83.925),(10.22,.789,.172),"roof",.067,-X)
    p.plate((0,4.412,-84.024),7.834,.053,"copper",-X)
    # Frame the hidden panel and claim hatch while leaving the whole east
    # passage visible once opened. Seal exterior gaps where the slabs meet.
    for z in [-99.786,-105.714]:
        c=V((11.736,0,z))
        p.raised(c+Y*1.914,(.339,3.869,.273),"teal",.036,Z,Y,"silver")
        for dy in [.475,.891,3.186,3.561]:
            p.box(c+Y*dy,(.371,.142,.482),"bronze",.021,Z)
    c = V((11.723,3.634,-102.736))
    p.raised(c,(6.143,.791,.289),"navy",.059,Z,Y,"patina")
    p.plate(c-X*.152,5.537,.078,"mint",Z)
    for z,w in [(-96.,7.874),(-109.937,8.746)]:
        p.box((12.317,1.938,z),(.356,4.33,w),"roof")


def off_leash():
    p = Part("Clearing","Jury box • pitched canopies and carved dog sign")
    c = V((31.724,0,-103.))
    for s in [-1,1]:
        a = c+Z*7.392*s
        p.box(a+Y*4.176,(6.84,.169,.742),"patina",.043,Z)
        p.box(a+Y*4.294,(6.934,.115,.847),"copper",.031,Z)
        p.plate(a+Y*4.133-X*.393,6.609,.071,"window",Z)
        for i in [-1,0,1]:
            b = a+Z*1.996*i
            p.plate(b+Y*.917-X*.094,1.74,1.091,"fir",Z)
            p.plate(b+Y*.923-X*.116,1.59,.876,"teal",Z,Y,.096)
            p.box(b+Y*1.62,(1.991,.137,.428),"bronze",.031,Z)
            p.rod(b+Y*3.763-X*.156,b+Y*4.097-X*.156,.039,"brass",6)
            p.cone(b+Y*3.717-X*.156,b+Y*3.827-X*.156,.23,.093,"bronze",8)
            p.disc(b+Y*3.712-X*.156,.144,"lamp",10,X,Z)
        marque(p,a-X*.184+Y*.967,3.567,.907,11 if s>0 else 8,Z)
        eave = Z*s*4.42-Y*2.682
        ridge = c+Y*7.813-X*.779
        p.beam(ridge,ridge+eave,.36,.116,"brass",X)
        for i in range(1,8):
            p.disc(ridge+eave*(i/8)-X*.069,.073,"lamp",8,Z)
        # A low fence leaves the open sky legible and stands outside the grass.
        for i in range(6):
            a = V((14.494+i*2.998,.704,-103+s*11.293))
            p.box(a,(2.952,.902,.136),"heart",.052)
            p.plate(a-Z*s*.079,2.794,.686,"fir",-X*s)
            p.box(a+Y*.507,(2.983,.119,.201),"bronze")
            p.box(a-Y*.437,(2.983,.074,.191),"iron")
            p.box(a+X*1.474,(.157,1.366,.149),"patina",.036)
            for j in [-1,1]:
                p.disc(a+Y*.009+X*j*1.29-Z*s*.084,.053,"brass",6,-X*s)
        p.box((22.,-.412,-103.+11.323*s),(18.105,1.274,.67),"deep")
        # Stitched line of tiny lanterns passes above the spectators, outside the play lane.
        high = V((31.517,6.86,-103+10.671*s))
        p.rod(high-Y*3.14,high,.079,"patina")
        pennant(p,high,Z*s*1.814,.673,"saffron")
        swag(p,high,c-X*.179+Y*7.378,1.523,14)
        p.rod(c+Y*5.313+Z*(3.413*s)-X*.381,c+Y*6.341+Z*(3.413*s)-X*.381,.07,"copper")
    p.box((31.617,-.44,-103.),(1.245,1.109,22.186),"bark")
    # Cutout doghouse dormer atop the wheel house.
    a = c+Y*7.336-X*.466
    p.rod(a,a+Y*1.719,.059,"bronze")
    p.cone(a+Y*1.711,a+Y*1.984,.114,.034,"brass")
    pennant(p,a+Y*1.702,Z*2.073,.762,"cloth")
    p.plate(c-X*.47+Y*4.867,6.817,.082,"lamp",Z)


def rotunda():
    # At the end of play the little clubhouse salmon comes back, now on
    # the roof of an absurdly opulent county archives and its night court.
    p = Part("Rotunda","Court • clockmaker's opal drum")
    c = V((0.,0.,-172.))
    p.spun(c,[(9.18,4.99,"ink"),(9.53,5.13,"teal"),(9.58,5.66,"bronze"),(9.687,5.79,"brass"),
              (9.944,5.772,"roof"),(10.17,5.389,"patina"),(10.241,5.114,"bronze"),
              (12.491,5.114,"night"),(12.613,5.291,"brass"),(12.749,5.521,"roof"),
              (12.809,5.829,"copper"),(13.122,5.864,"navy"),(13.214,5.945,"gold"),
              (13.396,5.889,"bronze"),(13.704,5.304,"roof")],32)
    for i in range(16):
        angle = tau*i/16
        d = arc(angle,X,-Z)
        u = Y.cross(d)
        a = c+d*5.152+Y*10.275
        # Arcade glazing sits on the chord between two bronze piers.
        def arch(width,base,crown):
            return [a-u*width+Y*base,a+u*width+Y*base] + [
                a+width*u*cos(t)+Y*(crown+width*sin(t)) for t in steps(8,0,pi)]
        p.panel(arch(.881,-.02,1.276),"patina",d)
        p.panel([q+d*.039 for q in arch(.754,.129,1.276)],"bronze",d)
        p.panel([q+d*.067 for q in arch(.702,.187,1.276)],"haze" if i%3 else "window",d)
        p.plate(a+d*.086+Y*1.18,1.499,.186,"teal",u)
        for s in [-1,1]:
            p.plate(a+d*.093+Y*1.044+u*.27*s,.094,1.732,"roof",u)
            p.plate(a+d*.092+Y*.274+u*.518*s,.268,.039,"light" if i%3==0 else "sky",u)
        pier = c+arc(angle+pi/16,X,-Z)*5.236
        p.rod(pier+Y*10.109,pier+Y*12.807,.161,"copper",8,False)
        p.rod(pier+Y*12.279,pier+Y*12.551,.239,"brass",8)
    p = Part("Rotunda","Court • ribbed mint glass dome and lantern")
    # A pointed ovoid with flared skirt and raised copper seams.
    profile = [(13.589,5.304),(14.137,5.119),(14.833,4.954),(15.477,4.657),
               (16.072,4.244),(16.612,3.69),(17.091,2.974),(17.438,2.16),(17.66,1.327)]
    for i in range(16):
        angle = tau*i/16
        d = arc(angle,X,-Z)
        rib = [c+d*(r+.077)+Y*y for y,r in profile]
        p.wire(rib,.088,"brass" if i%2==0 else "copper",5,False)
        for j in range(3):
            lo = arc(angle+j*tau/48,X,-Z)
            hi = arc(angle+(j+1)*tau/48,X,-Z)
            for k,((y,r),(yb,rb)) in enumerate(zip(profile,profile[1:])):
                tone = ["roof","patina","roof"][j] if k not in (1,6) else ["jade","glass","jade"][j]
                p.panel([c+Y*y+lo*r,c+Y*y+hi*r,c+Y*yb+hi*rb,c+Y*yb+lo*rb],tone,d)
    for y,r in [(14.811,5.),(16.605,3.72)]:
        p.spun(c,[(y-.079,r,"bronze"),(y+.017,r+.071,"bronze"),(y+.063,r+.029,"brass"),
                  (y+.119,r-.146,"bronze")],32)
    p.spun(c,[(17.492,1.639,"navy"),(17.598,1.722,"bronze"),(17.841,1.669,"brass"),
              (18.002,1.171,"roof"),(19.167,1.16,"window"),(19.411,1.741,"copper"),
              (19.509,1.761,"brass"),(19.636,1.181,"patina"),(19.828,.74,"roof"),
              (20.117,.424,"teal"),(20.717,.279,"copper"),(21.427,.072,"gold")],16)
    for t in steps(8)[:-1]:
        edge = c+arc(t,X,-Z)*1.173
        p.rod(edge+Y*17.954,edge+Y*19.328,.132,"bronze",6,False)
    p.rod(c+Y*20.781,c+Y*22.394,.074,"brass",8)
    p.beam(c+Y*21.393-X*2.526,c+Y*21.393+X*2.525,.097,.103,"copper")
    salmon(p,c+Y*22.114,4.594)
    # Copper ribs return down the existing four-stack filing towers. Keep
    # the two roll-down banners, rear slogan and clerk balcony exposed.
    p = Part("Rotunda","Court • archivist towers and impound hatch")
    for side in [-1,1]:
        for i,h in enumerate([10.4,12.93,10.74,8.64]):
            a = V((side*(5.765+3.376*i),0,-168.548-.61*(i%2)))
            for t in [-1,1]:
                q = a+X*t*1.487
                p.box(q+Y*(3.53+h/2),(.132,h-6.786,.317),"patina")
                p.plate(q+Z*.167+Y*(3.53+h/2),.068,h-6.86,"copper")
                p.box(q+Y*(h-.105),(.287,.239,.494),"bronze",.04)
            p.raised(a+Y*(h+.082),(3.616,.232,.594),"roof",.048,edge="copper")
            p.plate(a+Y*(h+.099)+Z*.308,3.263,.068,"brass")
        a = V((side*5.158,0,-165.886))
        p.box(a+Y*3.357,(.854,6.873,.465),"roof",.087)
        p.plate(a+Y*3.239+Z*.24,.546,5.233,"grille")
        for h in [.397,1.069,5.875,6.516]:
            p.raised(a+Y*h,(1.126,.263,.864),"patina",.045,edge="copper")
            p.plate(a+Y*h+Z*.438,.664,.088,"brass")
        p.wire([a+Y*1.019+Z*.301,a+Y*4.934+Z*.305,a+Y*5.739-X*side*.481+Z*.291],
               .066,"bronze",7)
        p.raised(a+Y*6.707-X*side*.807,(1.938,.494,.659),"patina",.081,edge="copper")
        p.plate(a+Y*6.688-X*side*.83+Z*.337,1.329,.17,"haze",X,Y,.071)
    p.box((0,6.616,-166.133),(8.532,.264,.641),"patina",.066)
    p.plate((0,6.601,-165.803),8.067,.097,"bronze")


def tribunal():
    for s in [-1,1]:
        p = Part("Tribunal","Gallery • scalloped shelter and reeded wall")
        u,n = Z*s,-X*s
        for i in range(6):
            z = -129.5-i*6.42
            a = V((s*17.59,0,z-.239))
            # Barrel roofs sit over the clerks, clear of their civic pennants.
            def hoop(x,y,r,h):
                return [a+n*x+Y*(y+sin(t)*h)+u*(cos(t)*r) for t in steps(10,0,pi)]
            path = hoop(.84,7.173,3.051,1.492)
            p.skin(hoop(-3.312,7.173,3.051,1.492),path,"roof",False)
            p.skin(hoop(.841,7.09,3.01,1.481),path,"copper",False,True)
            p.skin(hoop(.842,6.922,2.97,1.455),hoop(.841,7.09,3.01,1.481),"bronze",False,True)
            p.skin(hoop(.838,6.843,2.908,1.444),hoop(.842,6.922,2.97,1.455),"brass",False,True)
            p.skin(hoop(.838,6.843,2.908,1.444),hoop(-.32,6.843,2.908,1.444),"deep",False)
            p.panel(hoop(-.174,7.133,3.017,1.491),"patina",n)
            peak = a+n*.189+Y*8.112
            p.plate(peak,2.971,.201,"grille",u,Y,.049)
            for j in [-2,-1,0,1,2]:
                p.plate(peak+n*.012+u*.535*j,.354,.067,"window" if i%3==0 else "sky",u)
            # Rain catchers hug the junctions of the arches.
            q = a+n*.687+Z*3.199
            p.box(q+Y*5.821,(.263,2.423,.267),"patina",.059,u)
            p.raised(q+Y*6.88,(.535,.415,.47),"roof",.048,u,Y,"brass")
            p.plate(q+n*.241+Y*6.891,.137,.182,"window",u,Y,.052)
            p.beam(q+Y*4.587-n*.521,q+Y*5.035,.183,.187,"bronze",u,0,False)
            # Match the 6.42 m gallery module on the solid collision wall.
            base = a+n*.168
            p.plate(base+Y*2.723,5.671,1.714,"steel",u,Y,.092)
            p.plate(base+Y*2.753+n*.016,5.468,1.384,"grille",u,Y,.091)
            for j in [-2,-1,0,1,2]:
                sill = base+Y*2.722+u*1.076*j+n*.035
                p.plate(sill,.971,1.177,"navy",u,Y,.086)
                for k in [-1,0,1]:
                    p.plate(sill+n*.016+Y*(k*.247),.832,.087,"steel",u)
            for y,tone in [(.491,"patina"),(1.558,"copper"),(3.64,"bronze")]:
                p.box(base+Y*y,(5.836,.132,.112),tone,.025,u,back=False)
        # Fix existing floodlight feet about three metres inboard of the
        # galleries. The game inherits no extra lamps or shadow primitives.
        p = Part("Tribunal","Gallery • floodlight outriggers")
        for z in [-137,-157]:
            c = V((14.68*s,5.849,z))
            p.box(c-n*1.016,(1.228,.212,4.097),"roof",.063,u)
            p.plate(c+n*1.039,1.042,.103,"brass",u)
            p.plate(c-Y*.111-n*1.019,3.961,.829,"grille",n,-u)
            for k in [-1,1]:
                foot = c+u*.491*k
                root = foot-n*2.517-Y*1.716
                p.beam(root,foot+n*.789,.124,.163,"copper",caps=False)
                p.beam(root,foot-n*1.973,.107,.136,"bronze",caps=False)
                p.beam(foot-n*2.578,foot+n*1.012,.152,.257,"cast",Y,.027)
                p.box(root,(.311,.469,.287),"patina",.067,u)
                a = c+Y*4.427+n*1.937*k
                p.box(a,(.421,2.177,.152),"bronze",.057,u)
                p.wire([c+Y*3.427+u*.172*k,c+Y*2.457+u*.421*k,c+u*.421*k,
                        c-n*2.416+u*.421*k],.039,"ink",6,False)
            p.box(c+Y*5.562,(4.159,.172,.727),"patina",.064)
            p.plate(c+Y*5.542+Z*.367,3.816,.071,"copper")
            p.plate(c+Y*5.542-Z*.367,3.816,.071,"copper",-X)
            p.rod(c+Y*5.64,c+Y*6.568,.064,"copper",8)
            pennant(p,c+Y*6.545,1.877*X,.724,"cloth" if z==-137 else "saffron")


def crossing():
    # Portal on the reverse sightline, with a slot for the existing rising gate.
    # The columns sit beyond the low bridge rail. From the lab, the clear
    # opening is as wide as the real gate and the rear view of the sky survives.
    p = Part("Crossing","Court • high-water gate and elevated return bridge")
    c = V((0.,0.,-124.))
    for s in [-1,1]:
        a = c+X*5.607*s
        p.box(a+Y*2.484,(.964,6.628,1.203),"roof",.063)
        p.box(a+Y*5.353,(1.289,.916,1.481),"patina",.156)
        for h,tint in [(.376,"cast"),(1.522,"copper"),(4.169,"patina"),(4.736,"bronze"),(5.786,"gold")]:
            p.box(a+Y*h,(1.211,.167,1.494),tint,.034)
        for k in [-1,1]:
            q = a+Z*.637*k
            p.plate(q+Y*2.831,.733,2.276,"grille",X*k,Y,.064)
            for j in [-1,0,1]:
                p.plate(q+Y*2.858+Z*.012*k+X*j*.226,.123,2.018,"bronze",X*k,Y,.039)
                p.plate(q+Y*2.858+Z*.021*k+X*j*.226,.063,1.794,"sky",X*k)
            p.beam(q+Y*4.132-Z*.056*k,q+Y*5.019-X*s*.983,.179,.183,"bronze",Z)
        b = a+Y*5.919
        p.cone(b,b+Y*.364,.425,.25,"bronze",8)
        p.rod(b+Y*.363,b+Y*1.042,.214,"window",8)
        p.cone(b+Y*1.036,b+Y*1.343,.419,.12,"roof",8)
        p.rod(b+Y*1.311,b+Y*2.712,.047,"copper",7)
        pennant(p,b+Y*2.625,X*1.732,.759,"saffron")
        # The entry bridge is on the water. Ribbing and the dark batter run
        # under the surface, with cap plates on its existing side guards.
        p.box(c+X*5.188*s-Y*.474,(.422,1.293,7.825),"ink")
        for z in [-121.608,-124.,-126.412]:
            q = V((4.98*s,.659,z))
            p.plate(q,2.053,.917,"teal",Z*s,Y,.057)
            p.plate(q-X*.009*s,1.92,.759,"grille",Z*s,Y,.041)
            p.plate(q-X*.015*s,1.739,.143,"bronze",Z*s,Y,.043)
            for k in [-1,1]:
                p.disc(q-X*.023*s+Z*.845*k,.083,"gold",8,Z*s)
            p.plate(q-X*.016*s,.391,.053,"haze",Z*s)
        for z in [-122.759,-124.759,-126.759]:
            p.box((s*5.196,.653,z),(.433,1.101,.087),"iron",.029)
    # An openwork arch straddles the slot left for the disappearing door.
    def bridge(width,foot,rise,depth):
        return [c+Y*(foot+sin(t)*rise)+X*(cos(t)*width)+Z*depth for t in steps(20,0,pi)]
    for k in [-1,1]:
        def half(h,x):
            return bridge(5.327,h,1.747,x*k)
        arch = half(4.336,.588)
        p.skin(arch,half(4.835,.592),"patina",False,k==1)
        p.skin(half(4.835,.592),half(4.961,.607),"copper",False,k==1)
        p.skin(half(4.265,.604),arch,"brass",False,k==1)
        p.skin(half(4.265,.378),half(4.265,.604),"deep",False,k==1)
        for j,q in enumerate(arch):
            if j in (0,20):
                continue
            p.disc(q+Z*k*.033+Y*.244,.091,"brass" if j%2 else "lamp",8,X*k)
        p.box(c+Y*4.219+Z*.509*k,(11.111,.293,.261),"roof",.051)
        p.plate(c+Y*4.205+Z*.644*k,10.641,.089,"brass",X*k)
        for x in [2.933,3.684,4.331,4.987]:
            for s in [-1,1]:
                high = sqrt(1.-(x/5.327)**2)*1.803
                p.box(c+X*s*x+Z*.482*k+Y*(4.318+high*.5),(.104,high,.186),"copper")
    p.skin(bridge(5.327,4.961,1.747,-.607),bridge(5.327,4.961,1.747,.607),"roof",False)
    a = c+Y*5.209-Z*.568
    p.raised(a,(5.389,1.718,.274),"patina",.119,-X,Y,"copper")
    marque(p,a-Z*.149,5.147,1.494,9,-X)
    # Glazed lab bays overlook the basin through the existing mullions.
    p = Part("Crossing","Court • brick piers and timber piling returns")
    for s in [-1,1]:
        c = V((8.511*s,0.,-122.43))
        p.box(c+Y*4.873,(7.397,.627,.414),"roof",.09,-X)
        p.box(c+Y*5.234,(7.823,.153,.694),"bronze",.033,-X)
        p.plate(c+Y*4.958-Z*.225,7.,.167,"patina",-X)
        p.box(c-Y*.503,(7.235,1.571,.959),"ink")
        for i in range(4):
            q = c+X*s*(i-1.5)*1.69
            p.plate(q+Y*2.584,1.621,2.471,"glass",X)
            p.plate(q+Y*2.584-Z*.037,1.621,2.471,"night",-X)
            for k in [-1,1]:
                p.plate(q+Y*3.432+Z*.044*k,1.534,.063,"patina",X*k)
                p.plate(q+Y*3.592+Z*.044*k,1.534,.113,"sky",X*k)
            p.raised(q+Y*4.144,(1.537,.394,.613),"teal",.058,-X,Y,"copper")
            p.plate(q+Y*4.133-Z*.318,1.324,.162,"grille",-X)
            q += X*s*.816
            p.box(q+Y*2.247,(.139,4.933,.342),"patina",.028)
            p.plate(q+Y*2.209-Z*.187,.062,2.997,"copper",-X)
        # An embankment in the gap behind the arena. Storage piers and sluices
        # double as a silhouette break where the galleries meet the lower lab.
        t = V((14.819*s,0.,-123.691))
        p.box(t+Y*1.584,(5.958,5.242,5.237),"roof",.177,-X)
        p.raised(t+Y*4.01,(6.181,.470,5.626),"patina",.117,-X,Y,"copper")
        p.plate(t+Y*4.019-Z*2.826,5.763,.092,"brass",-X)
        p.plate(t+Y*1.807-Z*2.627,5.461,3.568,"navy",-X,Y,.187)
        p.plate(t+Y*1.969-Z*2.641,5.066,2.905,"grille",-X,Y,.239)
        for j in range(7):
            p.plate(t+Y*(.884+j*.351)-Z*2.657,4.873,.161,"steel",-X)
        for k in [-1,1]:
            q = t+X*2.638*k-Z*2.571
            p.rod(q-Y*.731,q+Y*3.874,.154,"patina",8)
            for y in [.581,1.821,3.014]:
                p.rod(q+Y*y,q+Y*(y+.136),.216,"bronze",8)
        q = t+Y*4.227-X*s*.867
        p.spun(q,[(0.,1.478,"navy"),(.184,1.451,"copper"),(.264,1.208,"brass"),
                  (2.736,1.204,"grille"),(2.814,1.327,"bronze"),(3.026,1.327,"copper"),
                  (3.094,1.379,"gold"),(3.456,.712,"roof"),(3.741,.311,"patina"),
                  (4.476,.043,"gold")],12)
        for angle in steps(12)[:-1]:
            d = arc(angle,X,-Z)
            p.rod(q+d*1.191+Y*.192,q+d*1.191+Y*2.859,.044,"copper",6,False)
            q1 = q+d*1.223
            p.plate(q1+Y*2.331,.513,.311,"window",Y.cross(d))
            p.plate(q1+Y*1.917,.513,.299,"glass",Y.cross(d))
        for y in [.67,1.549]:
            p.spun(q,[(y,1.184,"roof"),(y+.034,1.227,"bronze"),(y+.184,1.225,"teal"),
                      (y+.213,1.19,"bronze")],12)
        line = t+X*s*1.364+Y*3.933
        p.wire([line,line+Y*1.62,line+Y*1.982-X*s*.431,line+Y*1.982-X*s*1.131],
               .157,"copper",7)
        p.box((8.59*s,-.648,-126.294),(7.204,1.187,1.811),"ink")
        for i in range(5):
            q = V(((6.093+i*1.397)*s,-.927,-126.63))
            p.rod(q,q+Y*1.041,.165,"cast",8)
            p.rod(q+Y*1.026,q+Y*1.115,.184,"bronze",8)


def gantry():
    p = Part("Gantry","Hearing • verdict machine and double-fall winch")
    c = V((-8.1,4.7,-147.65))
    for s in [-1,1]:
        # The existing line-changing verdict display remains the face.
        p.box(c+Y*.419*s,(9.461,.102,.281),"patina",.027)
        p.plate(c+Y*.425*s+Z*.151,8.942,.036,"copper")
        a = c+X*4.604*s
        p.raised(a,(.302,1.013,.351),"teal",.041,edge="brass")
        p.plate(a+Z*.187,.124,.653,"grille")
        for k in [-1,0,1]:
            p.disc(a+Z*.192+Y*.24*k,.047,"lamp",7)
        q = c+X*3.8*s
        p.rod(q+Y*.396,q+Y*2.61,.065,"patina",8,False)
        p.rod(q+Y*.549,q+Y*.782,.129,"bronze",8)
        p.rod(q+Y*2.242,q+Y*2.494,.129,"bronze",8)
        p.rod(q+Y*.458,q+Y*.538,.152,"cast",8)
        p.beam(q+Y*1.609,q+Y*2.614-X*s*1.438,.062,.068,"copper",caps=False)
        q = V((14.*s,0.,-148.))
        # The retractors and pipe runs are inset into the crane footprint.
        for d in [-1,1]:
            a = q+X*.207*s+Z*d*.537
            p.rod(a+Y*.559,a+Y*7.776,.091,"bronze",8)
            for h in [1.601,3.311,5.011,6.719]:
                p.box(q+Y*h+Z*d*.537,(1.131,.174,.145),"cast",.032)
                p.plate(q+Y*h+Z*d*.619,.943,.067,"copper",X*d)
                p.disc(a+Y*h+Z*.101*d,.079,"brass",8,X*d)
            p.box(q+Y*.334+Z*d*1.144,(1.891,.521,.127),"cast",.048)
            p.plate(q+Y*.329+Z*1.217*d,1.647,.316,"grille",X*d,Y,.08)
            for t in [-1,1]:
                p.disc(q+Y*.328+X*t*.709+Z*1.226*d,.066,"bronze",6,X*d)
        p.rod(q+Y*.724-X*s*.311-Z*.517,q+Y*6.923-X*s*.311-Z*.517,.072,"roof",8)
        p.box(q+Y*8.05-Z*.51,(1.011,1.374,2.068),"iron",.117)
        p.raised(q+Y*8.054+Z*.522,(.918,1.171,.341),"patina",.083,edge="brass")
        p.disc(q+Y*8.037+Z*.707,.323,"grille",14)
        p.disc(q+Y*8.037+Z*.726,.213,"bronze",12)
        p.disc(q+Y*8.037+Z*.735,.113,"gold",8)
        p.beam(q+Y*6.659-Z*.137,q-X*s*1.289+Y*7.479-Z*.849,.16,.156,"bronze")
        p.rod(q+Y*8.632,q+Y*9.524,.122,"bronze",8)
        p.cone(q+Y*9.319,q+Y*9.436,.373,.245,"patina",8)
        p.rod(q+Y*9.44,q+Y*9.797,.201,"orange",8)
        p.cone(q+Y*9.792,q+Y*9.956,.274,.084,"bronze",8)
        # A lined track on the rear of the crane is visible from the vault.
        for j in range(4):
            a = V((s*(1.773+j*3.441),7.358,-149.299))
            p.box(a,(3.417,.241,.197),"roof",.057,-X)
            p.plate(a-Z*.111,3.046,.098,"bronze",-X)
            p.plate(a-Z*.124,.657,.084,"haze",-X)
            p.beam(a-X*1.599*s+Y*.097,a+X*1.537*s+Y*1.133,.096,.093,"patina",caps=False)
        # Preserve the bottom edge of the original magnet and its clearance.
        a = V((s*.651,5.176,-148.))
        p.rod(a,a+Y*2.132,.058,"cast",6,False)
        p.rod(a+Y*.081,a+Y*.372,.117,"bronze",8)
        p.rod(a+Y*1.881,a+Y*2.11,.117,"patina",8)
        for d in [-1,1]:
            q = a-Y*.159+Z*.504*d
            p.plate(q,1.116,.246,"grille",X*d,Y,.032)
            p.plate(q+Z*.012*d,.917,.043,"patina",X*d)
            for k in [-1,1]:
                p.disc(q+Z*.024*d+X*.486*k,.051,"brass",7,X*d)
    # Louvered ends leave the original cover badges unobscured. Metal keeper
    # panels and a replaceable grip sheet on top follow the old cap precisely.
    p = Part("Gantry","Hearing • vented storage lockers")
    for side in [-1,1]:
        for z in [-140,-156]:
            c = V((10.*side,1.,z))
            p.plate(c+Y*1.081,2.699,2.651,"grille",Z,X,.192)
            p.plate(c+Y*1.088,2.351,2.327,"navy",Z,X,.136)
            for k in [-1,1]:
                u = -Z*k
                n = X*k
                a = c+n*1.506
                p.plate(a,2.534,1.471,"roof",u,Y,.156)
                p.plate(a+n*.008,2.376,1.293,"grille",u,Y,.125)
                p.plate(a+n*.013,2.193,1.072,"ink",u,Y,.097)
                for j in [-2,-1,0,1,2]:
                    q = a+n*.016+Y*j*.193
                    # A bent edge catches the light above the dark recess.
                    p.panel([q+u*x+n*t+Y*y for x,t,y in
                             [(-.995,.025,-.052),(.995,.025,-.052),(.965,0,.056),(-.965,0,.056)]],
                            "steel",n)
                    p.plate(q+n*.029-Y*.04,1.981,.026,"rail",u)
                for t in [-1,1]:
                    for j in [-1,1]:
                        q = a+u*t*1.15+Y*j*.579+n*.025
                        p.disc(q,.056,"iron",8,u)
                        p.disc(q+n*.01,.032,"silver",6,u)
                    q = c+n*1.28+Z*1.28*t+Y*1.087
                    p.disc(q,.107,"bronze",8,Z,X)
                    p.disc(q+Y*.005,.063,"iron",6,Z,X)
                    q = c+Z*k*1.531+X*t*1.141
                    p.plate(q,.14,1.419,"patina",X*k,Y,.036)
                    p.plate(q+Z*.009*k,.056,1.146,"bronze",X*k)


def brass_paw(p,c,span,u=X,v=Y):
    # Four slightly staggered toe pads and a soft trilobed heel.
    n = u.cross(v)
    for x,y,r in [(-.342,.108,.129),(-.135,.313,.118),(.122,.318,.119),(.342,.112,.119)]:
        p.disc(c+span*(x*u+y*v),span*r,"gold",8,u,v)
    p.panel([c+span*(x*u+y*v) for x,y in
             [(-.332,-.271),(-.318,-.158),(-.172,.024),(-.066,.097),
              (.056,.101),(.164,.077),(.296,-.103),(.334,-.198),(.306,-.294),
              (.213,-.354),(.046,-.31),(-.128,-.348),(-.239,-.352)]],"brass",n)


def free_pass():
    # Return side of the dog park. On the lab side all of this sits behind
    # the hatch. Keep 5.08 m clear at ground level, including after release.
    p = Part("Clearing","Jury box • covered walk back to records")
    c = V((12.633,0,-103.))
    u,n = -Z,X
    for side in [-1,1]:
        q = c+u*side*6.89
        # The original windows belong to the records room. This lean-to is
        # fitted around the back of the lab, outside the entire playing slab.
        p.box(q+Y*3.738-X*.103,(8.197,.497,.636),"fir",.088,u)
        p.box(q+Y*3.51-X*.006,(8.178,.113,.565),"bronze",.043,u)
        p.plate(q+Y*3.737+X*.229,7.741,.212,"grille",u)
        p.box(q+Y*.211-X*.156,(8.377,.41,.427),"deep",.063,u)
        p.box(q+Y*.634-X*.084,(8.297,.113,.45),"patina",.035,u)
        p.box(q+Y*1.367-X*.038,(8.238,.142,.656),"fir",.039,u)
        for i in [-1,0,1]:
            bay = q+u*(2.59*i)
            p.raised(bay-X*.123+Y*2.446,(2.453,2.178,.316),"teal",.074,u,Y,"copper")
            p.plate(bay+X*.063+Y*2.447,2.267,1.893,"navy",u,Y,.067)
            for j in [-1,0,1]:
                for k in [-1,0,1]:
                    t = bay+X*.078+Y*(2.485+j*.604)+u*k*.714
                    p.plate(t,.612,.53,
                            ["glass","night","glass","window","ember"][(i*2+j*7+k+side)%5],u)
            p.plate(bay+X*.019+Y*.997,2.372,.554,"fir",u,Y,.062)
            p.plate(bay+X*.039+Y*.998,2.164,.389,"heart",u,Y,.046)
            for k in [-1,0,1]:
                p.plate(bay+X*.061+u*k*.626+Y*1.002,.457,.116,"bronze",u)
            if i==0:
                # An old claim ticket over one dark glazed bay.
                for t in [-1,1]:
                    p.rod(bay+X*.222+u*t*.766+Y*2.728,bay+X*.222+u*t*.766+Y*3.543,.021,"brass",5)
                marque(p,bay+X*.209+Y*2.385,2.067,.869,5 if side<0 else 1,u)
            else:
                b = bay+X*.161+Y*2.439
                p.disc(b,.661,"roof",16,u)
                p.band(b+X*.011,.592,.641,"copper",16,u,Y)
                brass_paw(p,b+X*.033,.984,u)
        for j in range(4):
            a = q+u*(j-1.5)*2.585
            p.box(a+Y*2.11,(.217,4.268,.373),"roof",.047,u)
            p.plate(a+X*.195+Y*2.162,.121,3.666,"bronze",u)
            for y in [.758,1.269,3.271]:
                p.box(a+Y*y,(.304,.119,.471),"cast",.027,u)
                p.disc(a+Y*y+X*.244,.036,"brass",6,u)
            p.beam(a+Y*3.028,a+Y*3.836+X*.805,.086,.123,"copper",u)
        # Single sloping copper sheet and a folded brass gutter.
        lean = (X*1.536-Y*.657).normalized()
        p.box(q+Y*4.238-X*.009,(8.411,1.936,.152),"roof",0,u,lean)
        for j in range(9):
            p.box(q+Y*4.295+u*(j-4)*.946,(.067,1.953,.116),"patina",0,u,lean)
        p.box(q+Y*3.873+X*.863,(8.413,.156,.193),"bronze",.032,u)
        p.plate(q+Y*3.859+X*.966,8.198,.067,"brass",u)
        a = c+u*2.777*side-X*.107
        p.box(a+Y*2.032,(.461,4.359,.413),"roof",.052,u)
        p.plate(a+Y*2.027+X*.217,.287,3.714,"copper",u)
        for y in [.231,.715,3.327,3.838]:
            p.raised(a+Y*y,(.514,.153,.619),"teal",.042,u,Y,"brass")
        b = a+Y*4.641
        p.rod(b-Y*.588,b+Y*1.011,.071,"bronze",7)
        p.rod(b+Y*.609,b+Y*1.163,.159,"window",8)
        p.cone(b+Y*1.118,b+Y*1.339,.272,.043,"copper",8)
    # A pressed copper plate shaped like an admission ticket.
    ticket = c+Y*4.384
    p.raised(ticket,(6.044,1.992,.569),"teal",.149,u,Y,"copper")
    marque(p,ticket+X*.288,5.507,1.603,0,u)
    p.box(ticket+Y*1.001,(6.191,.18,.881),"roof",.058,u)
    p.box(ticket+Y*1.134,(6.316,.109,.928),"brass",.042,u)
    p.box(ticket-Y*1.066,(5.791,.166,.559),"patina",.048,u)
    for i in [-1,0,1]:
        p.box(ticket-Y*1.158+u*1.572*i,(.949,.061,.156),"window",.017,u)
    for k in [-1,1]:
        a = c+u*10.844*k
        b = c+u*3.142*k
        p.rod(a+Y*3.859,a+Y*5.306,.046,"iron",6)
        swag(p,a+Y*5.306,b+Y*5.287,.917,10,True)


def reverse_court():
    # A reverse reading, after passing under the moving seal. Keep this
    # backplate behind both the fixed truss and the actuated brass wings.
    p = Part("Gantry","Hearing • back of the official seal")
    c = V((0,9.371,-149.462))
    p.rod(c+Z*1.514,c+Z*.17,1.786,"navy",32,False)
    p.spun(c,[(-.184,1.81,"teal"),(-.137,1.922,"bronze"),(-.052,1.913,"copper"),
              (-.013,1.689,"gold"),(.023,1.56,"roof"),(.033,1.439,"brass")],32,-X,Y)
    p.disc(c-Z*.034,1.439,"teal",32,-X)
    p.band(c-Z*.043,1.267,1.303,"copper",32,-X,Y)
    brass_paw(p,c-Z*.052,2.213,-X)
    for theta in steps(12)[:-1]:
        a = c+arc(theta,-X,Y)*1.629-Z*.052
        p.disc(a,.069,"bronze",7,-X)
        p.disc(a-Z*.012,.044,"window",7,-X)
    # The flip side of the verdict sign is a letter from the commissioners.
    c = V((-8.1,4.7,-147.835))
    p.plate(c,8.841,.771,"teal",-X)
    marque(p,c-Z*.016,3.39,.844,8,-X)
    for s in [-1,1]:
        for j in [-1,0,1]:
            a = c+Y*.187*j+X*3.043*s-Z*.018
            p.plate(a,2.133-.367*abs(j),.064,"copper" if j else "brass",-X)
    p = Part("Crossing","Court • river side of the floodgate")
    for s in [-1,1]:
        # Dark copper observation windows and small number lights on the bank.
        for i in range(3):
            q = V(((7.191+1.69*i)*s,2.512,-122.552))
            p.raised(q,(1.452,1.862,.192),"roof",.087,-X,Y,"bronze")
            p.plate(q-Z*.107,1.288,1.634,"glass",-X,Y,.118)
            p.plate(q-Z*.119+Y*.571,1.17,.211,"haze" if i else "sky",-X)
            p.plate(q-Z*.119-Y*.519,1.17,.316,"navy",-X,Y,.063)
            p.plate(q-Z*.132-Y*.511,.773,.091,"grille",-X)
            for t in [-1,1]:
                p.plate(q-Z*.142+X*.227*t+Y*.155,.064,1.153,"teal",-X)
            p.box(q-Y*1.021,(1.489,.166,.403),"patina",.027,-X)
            p.plate(q-Y*1.024-Z*.209,.713,.057,"brass",-X)
        # Pump station flanks face inward over the strip of water.
        a = V((11.711*s,0,-123.716))
        u,n = Z*s,-X*s
        p.raised(a+Y*1.866,(4.976,3.634,.317),"roof",.143,u,Y,"copper")
        for t in [-1,0,1]:
            c = a+Y*1.836+u*t*1.499+X*-s*.166
            p.plate(c,1.403,2.956,"grille",u,Y,.106)
            for i in range(4):
                p.plate(c+Y*(i-1.5)*.589+n*.021,1.199,.456,"navy",u,Y,.064)
                p.plate(c+Y*(i-1.5)*.589+n*.034,.763,.077,"bronze",u)
            p.box(c+Y*1.629,(1.314,.196,.168),"patina",.022,u)
            p.plate(c+Y*1.613+n*.097,.973,.087,"window",u)
        q = V((14.819*s,1.973,-126.408))
        # A boiler-house hatch beneath the streetlight.
        p.box(q,(4.703,.819,.218),"iron",.051,-X)
        p.plate(q-Z*.118,4.584,.676,"grille",-X)
        if s>0:
            marque(p,q-Z*.134,2.983,.817,10,-X)
        else:
            marque(p,q-Z*.134,3.149,.817,6,-X)
        for k in [-1,1]:
            h = q+X*k*1.991-Z*.263
            p.disc(h,.182,"patina",12,-X)
            p.disc(h-Z*.016,.099,"orange",10,-X)
        p.box(q+Y*1.671,(4.994,.117,.613),"bronze",.042,-X)
        p.plate(q+Y*1.656-Z*.312,4.83,.049,"copper",-X)


def main():
    draft = "--draft" in sys.argv
    if not draft:
        paint()
    clock()
    tally()
    pavilion_canopy()
    touchline()
    waterworks()
    gable()
    concessions()
    rafters()
    gear_room()
    arches()
    dewatering()
    scanner()
    records()
    off_leash()
    free_pass()
    rotunda()
    tribunal()
    crossing()
    gantry()
    reverse_court()
    export(draft=draft)


if __name__ == "__main__":
    main()
