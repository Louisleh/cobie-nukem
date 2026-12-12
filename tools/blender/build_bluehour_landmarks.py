"""The signs of the coast. Four independent Blue Hour location models.

    DISABLE_TELEMETRY=true blender -b --factory-startup --python-exit-code 1 \
        --python tools/blender/build_bluehour_landmarks.py

Pass -- followed by any subset of slice, lodge, orbit, pier to build selectively.
The optional --draft flag skips the pigment bake, lettering and editable saves.
Original geometry and lettering only, using the Salmon Creek shop's own tools.
"""
from math import tau, pi, sin, cos
from pathlib import Path
from random import Random
import sys
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_bluehour_venue_maps as paint
from build_bluehour_venue_mesh import (X, Y, Z, V, Part, PARTS, PIVOTS, PIGMENTS,
                                       arc, steps, axes, export, ROOT)
from build_bluehour_venue import brass_paw, pennant, swag
from build_bluehour_landmarks_stations import LARGE, SMALL, board, lunar_extension, coastal_extension

# The finish indices are shared with the ballpark. A few mission-specific
# pigments extend the same bronze, glass, lamp and fired enamel materials.
for index, table in [
    (0,dict(lead="334653", slate="434d68", carbon="191836", subzero="738baa")),
    (1,dict(log="78402e", plank="a16548", walnut="54302a")),
    (3,dict(nickel="9da8bc", olive="76743a", sterling="d1d8e5", alloy="636599", rose="bb736b")),
    (4,dict(crust="db783b", toast="9a4834", cheese="ffbe44", pepper="b9271e", basil="5a964f",
            chili_oil="f55722", tomato="e63930", flour="ffe3b9", rescue="d92f2d", snow="dae8f6",
            whitecap="f5faff", shadowice="86accb", ceramic="e5dcee", violet="57498c",
            royal="49386e", coral="ff685c", shell="f9d8b0", surf="3fc2b8", citron="ffcc36",
            pink="e38398", tide="376287", drift="6f97ae", surfwhite="ffeacc")),
    (5,dict(windshield="2e4e65", blueglass="39718e")),
    (6,dict(tungsten="ff974b", cherry="e44a3c", frosted="8bd2eb", lilac="afa0ff",
            plum="665599", solar="5369a1", taffy="fc79a2", foam="88dfdc", candle="f6bf87")),
    (7,dict(bulb="ffe29e", neon="ff8652", frost="aff4ff", quartz="dfc0ff", lime="d0eb8d",
            dazzling="fff7ca", grapefruit="ff9084", aqua_tube="75fff3")),
]:
    for key, value in table.items():
        assert key not in PIGMENTS
        PIGMENTS[key] = index, tuple(v/255 for v in bytes.fromhex(value))


def lettering():
    """Twenty-four coordinated, individually drawn and weathered signboards."""
    signs = []
    entries = [
        ("942a25", "RAIN CITY SLICE", "ffeaba", "FROM OVEN TO UMBRELLA", "ffd765"),
        ("122e39", "OPEN LATE", "ffcf52", "DOGS EAT FIRST", "e6fdfa"),
        ("ffe4b3", "BY THE SLICE", "852b20", "HOT / EXTRA HOT", "b14a2c"),
        ("143642", "WATERFRONT", "bdf4e9", "LAST FERRY AT DUSK", "f9c067"),
        ("882925", "HOOD RESCUE", "fff4d1", "TIMBERLINE-ISH LODGE", "ffc172"),
        ("163147", "SUMMIT TRAM", "e3f8ff", "SNOW LINE / 1938", "f7bc68"),
        ("ffda97", "WARM PAWS", "702b2b", "LOST MITTENS INSIDE", "963821"),
        ("143446", "WHITEOUT", "e9f3f5", "LIFT HOUSE 04", "e7c084"),
        ("171736", "HOME SIGNAL", "befef2", "SALMON CREEK / EARTH", "ecc7ff"),
        ("e1dbf1", "RELAY 01", "34335a", "LUNAR ARRIVALS", "574266"),
        ("342258", "EARTHBOUND", "ecd2ff", "NEXT DEPARTURE / HOLD", "a4e7f4"),
        ("161938", "QUIET ZONE", "d6faff", "BARKS TRAVEL SLOWLY", "e4bafa"),
        ("143d52", "PELICAN PIER", "ffebc2", "VENTURA / PACIFIC", "94e2cd"),
        ("b0444c", "SALT WATER", "fff5e0", "TAFFY / ALL DAY", "ffda68"),
        ("ffe7bd", "LOW TIDE", "135065", "SURF CLUB", "ac4336"),
        ("1c4867", "LAST LIGHT", "bff6eb", "FERRY AND FISH", "ffcb60"),
        ("44396b", "LETTER HOME", "bffaf4", "NO POSTAGE DUE", "ffdb6c"),
        ("123842", "NIGHT SHIFT", "ffcb60", "AIR INCLUDED", "bffcf0"),
        ("4b4081", "HABITAT", "e2fbff", "OCCUPANCY 01", "ffd09a"),
        ("753829", "SILICA", "fff0dd", "SIFTER 03", "ffd176"),
        ("2c285b", "COLLECT CALL", "e8dbff", "SIGNAL LOST", "55e8e1"),
        ("163e4c", "SHELL PIER", "ffdb8d", "TIDE POOL TOURS", "83ffdb"),
        ("8e3722", "TIDE WORKS", "ffefc9", "CITY OF VENTURA", "ffcc5d"),
        ("eecdad", "EAST BERTH", "214054", "DOGS SAIL FREE", "993c2c"),
    ]
    for i,(ground,line,face,small,trim) in enumerate(entries):
        s = paint.Sign(ground)
        if i in (1,6,11,16,23):
            s.dog(67)
            inset, width = 142,336
        elif i in (3,8,15):
            s.fish()
            inset, width = 145,333
        else:
            inset, width = 25,448
        y = 23
        s.text(line,(inset,y,width,48),face,.158,6 if i in (0,1,2,12,13) else 0)
        s.text(small,(inset+6,91,width-12,16),trim,.159)
        if inset < 100:
            s.stroke([(27,82),(485,82)],1.5,trim)
            for x in [14,497]:
                for y in [13,112]:
                    s.seal(x,y,3.7,trim)
                    s.seal(x,y,1.6,ground)
        signs.append(s.im)
    broad = np.vstack([np.hstack([signs[j] for j in LARGE[i:i+2]]) for i in range(0,8,2)])
    narrow = np.vstack([np.hstack([signs[j] for j in SMALL[i:i+4]]) for i in range(0,16,4)])
    atlas = np.vstack((broad,.5*(narrow[:,0::2] + narrow[:,1::2])))
    y,x = np.indices(atlas.shape[:2])
    rng = np.random.default_rng(219)
    atlas *= (1 + rng.normal(0,.024,y.shape) + .02*np.cos(x*.086-y*.04))[...,None]
    paint.ROOT = ROOT / "assets/textures/bluehour_venue"
    paint.png("landmarks",atlas)


def ellipse(p,c,r,tone,u=X,v=Y,n=18):
    p.panel([c+u*r[0]*cos(t)+v*r[1]*sin(t) for t in steps(n)[:-1]],tone,u.cross(v))


def fan(p,c,r,width,h,tone,u=X,v=Y,n=24,start=0,sweep=tau):
    """A cut length of bent flat aluminium. Pivot at centre of curvature."""
    d = u.cross(v)
    def path(radius,z):
        return [c+arc(t,u,v)*radius+d*z for t in steps(n,start,sweep)]
    a,b = path(r-width*.5,-h*.5),path(r+width*.5,-h*.5)
    x,y = path(r-width*.5,h*.5),path(r+width*.5,h*.5)
    p.skin(a,x,tone,False,True)
    p.skin(b,y,tone,False)
    p.skin(y,x,tone,False)
    p.skin(a,b,tone,False)
    if sweep<tau:
        p.panel([a[0],b[0],y[0],x[0]],tone)
        p.panel([a[-1],x[-1],y[-1],b[-1]],tone)


def pizza(p,c,u,n):
    # A single thick hand-tossed slice: irregular point, raised sauce line,
    # air bubbles in the crust, and two small cheese drips on the cut sides.
    def at(x,y,d=0.):
        return c+u*x+Y*y+n*d
    profile = [(-2.68,1.76),(-2.236,2.312),(-1.374,2.61),(-.406,2.758),(.38,2.727),
               (1.278,2.609),(2.137,2.253),(2.667,1.818),(.365,-2.449),(.033,-2.631),
               (-.282,-2.372)]
    p.extrude([at(x,y,-.254) for x,y in profile],n*.465,"crust")
    sauce = [(-2.551,1.751),(-2.101,2.157),(-1.175,2.396),(.081,2.423),
             (1.147,2.348),(1.95,2.012),(2.522,1.742),(.271,-2.329),(.024,-2.507)]
    p.panel([at(x,y,.224) for x,y in sauce],"pepper",n)
    cheese = [(-2.437,1.782),(-1.174,2.143),(.314,2.243),(1.432,2.042),(2.443,1.727),
              (1.726,.371),(1.693,-.314),(1.627,-.417),(1.534,-.427),(1.477,-.307),
              (1.444,-.114),(.808,-1.131),(.551,-1.623),(.076,-2.329),(-.548,-1.317),
              (-.606,-1.682),(-.703,-1.763),(-.82,-1.733),(-.873,-1.648),
              (-.916,-.72),(-1.135,-.223),(-1.893,.782)]
    p.extrude([at(x,y,.243) for x,y in cheese],n*.063,"sunset")
    # Warm white tube follows the two cuts and the curved belly of the crust.
    for s in [-1,1]:
        p.wire([at(2.527*s,1.731,.249),at(1.108*s,-.773,.247),at(.134*s,-2.429,.241)],
               .041,"light",5)
    path = [at(x,y,.364) for x,y in [(-2.464,1.881),(-2.02,2.147),(-1.38,2.327),
             (-.459,2.451),(.423,2.436),(1.327,2.29),(2.094,2.019),(2.476,1.763)]]
    p.wire(path,.276,"toast",8)
    p.wire([q+n*.141+Y*.049 for q in path],.201,"crust",7)
    p.wire([q+n*.279+Y*.146 for q in path],.052,"bulb",6)
    for i,(x,y,r) in enumerate([(-1.417,1.329,.439),(.216,1.467,.483),(1.423,.881,.416),
                               (.529,.051,.466),(-.641,.393,.406),(-.166,-1.036,.397)]):
        a = at(x,y,.324)
        p.disc(a,r,"pepper",16,u)
        p.disc(a+n*.017,r*.818,"tomato" if i%2 else "cherry",16,u)
        p.band(a+n*.024,r*.73,r*.811,"chili_oil",9,u,Y,.288,3.741)
        for j in range(3):
            p.disc(a+n*.031+arc(i*1.532+j*2.044,u,Y)*r*(.44+j*.038),r*.103,"pepper",6,u)
    for i,(x,y) in enumerate([(-1.977,1.566),(-.672,1.597),(.963,1.356),(-.047,.681),
                              (-.639,-.297),(.793,-.533),(.163,-1.623)]):
        ax = arc(.817+i*1.721,u,Y)
        ay = n.cross(ax)
        a = at(x,y,.387)
        p.panel([a+ax*x+ay*y for x,y in [(-.233,-.037),(-.136,.079),(.009,.123),
                 (.22,.083),(.167,-.014),(.097,-.073),(-.053,-.087)]],"basil",n)
        p.panel([a+ax*x+ay*y+n*.014 for x,y in [(-.229,-.029),(.168,.065),
                 (.078,-.052),(-.041,-.081)]],"jade",n)
    # Tiny pizza grease spots break the perfect graphic symmetry.
    rng = Random(445)
    spots = []
    for _ in range(90):
        y = rng.uniform(-2.,1.863)
        x = rng.uniform(-.485,.485)*(y+2.24)
        r = rng.uniform(.018,.056)
        if any((x-a)**2+(y-b)**2 < (r+rr+.012)**2 for a,b,rr in spots):
            continue
        spots.append((x,y,r))
        p.disc(at(x,y,.315),r,"tungsten",6,u)
        if len(spots)==49:
            break


def rain_city():
    c = V((-2.634,16.443,-30.104))
    n = (.134*X+.991*Z).normalized()
    u = Y.cross(n)
    p = Part("Oven","Slice • spun oven sign and enamel chevrons")
    p.spun(c,[(-.922,3.637,"steel"),(-.847,3.963,"roof"),(-.553,4.071,"teal"),
              (-.217,4.037,"brick"),(-.114,4.012,"patina"),(-.091,3.942,"brass"),
              (-.078,3.615,"wine"),(-.055,3.578,"brass"),(-.011,3.519,"copper"),
              (-.009,3.303,"ink"),(-.031,3.223,"mint"),(-.044,3.131,"navy")],48,u,Y,True)
    p.band(c+n*.019,3.472,3.53,"neon",48,u,Y)
    p.band(c+n*.022,2.92,2.957,"haze",48,u,Y)
    # Returning from the waterfront, the reverse of the oven is the shop
    # stamp. Keep it clear of both braces at the outer edge of the casing.
    stamp = c-n*.96
    p.band(stamp,3.407,3.498,"candle",48,-u,Y)
    p.band(stamp,2.851,2.898,"copper",40,-u,Y)
    p.disc(stamp,2.566,"wine",36,-u)
    p.band(stamp-n*.019,2.438,2.5,"neon",36,-u,Y)
    brass_paw(p,stamp-n*.031,4.571,-u,Y)
    for t in steps(24)[:-1]:
        p.disc(stamp+arc(t,-u,Y)*3.144,.078,"brass",6,-u)
    # The little bulbs have constant luminance. A single low speed chase
    # travels on the wheel; it never flashes or switches a light on or off.
    ring = Part("Bulbs","Slice • rotating perimeter bulbs",c)
    for i,t in enumerate(steps(40)[:-1]):
        d=arc(t,u,Y)
        a = c+d*3.777-n*.043
        ring.disc(a,.152,"ink",9,u)
        ring.disc(a+n*.021,.113,["dazzling","candle","ember","ember","ember"][i%5],9,u)
    for i,t in enumerate(steps(24)[:-1]):
        d = arc(t,u,Y)
        q = c+d*4.046-n*.488
        p.rod(q-d*.211,q+d*(.517 if i%3==0 else .271),.106,"bronze",7)
        p.rod(q+d*.159,q+d*(.663 if i%3==0 else .385),.061,"tungsten",6)
    p.rod(c-n*.124,c+n*.418,.613,"bronze",16)
    slice_center = c+n*.469+Y*.085
    pizza(Part("Slice","Slice • pepperoni and basil",slice_center),slice_center,u,n)

    p = Part("Oven","Slice • double sided Rain City marquee")
    a = c-Y*5.503+n*.57
    p.raised(a-n*.571,(10.182,2.396,1.898),"teal",.22,u,Y,"bronze")
    board(p,a+n*.395,9.931,2.163,0,u,Y,"brass")
    board(p,a-n*1.545,9.892,2.177,0,-u,Y,"brass")
    for sign in [-1,1]:
        for y in [-1.143,1.161]:
            p.box(a+Y*y+n*(.961*sign-.571),(9.957,.119,.189),"copper",.039,u)
            p.plate(a+Y*y+n*(1.065*sign-.571),9.669,.067,"neon",u*sign)
        flank = a+u*sign*5.214-n*.571
        p.raised(flank,(.412,2.605,2.124),"roof",.094,u,Y,"brass")
        for j in range(5):
            q = flank+n*1.069+Y*(j-2)*.442
            p.disc(q,.11,"bulb" if j%2==0 else "neon",8,u)
        # Rod-and-angle bracing terminates at the roof. Keep the overhang
        # out of the original pizzeria's counter and route labels.
        q = c+u*2.019*sign-n*.729
        foot = V((-7.526+sign*1.215,6.85,-30.78))
        p.beam(q,q-Y*7.211,.244,.267,"cast",n)
        q2=c+u*.764*sign-n*.443
        p.beam(q2-Y*3.653,q2-Y*4.843,.281,.186,"bronze",n)
        p.beam(a+u*sign*4.752-n*.744,q+Y*2.719,.185,.231,"iron",n)
        p.beam(foot,a+u*(2.127*sign-1.837),.201,.214,"roof",n)
        p.beam(q-Y*3.35,q-Y*5.84+u*sign*2.233,.151,.127,"bronze",n)
        p.box(foot,(.839,.36,.651),"teal",.072)
    # A gantry carries the oven out from under the row of alley eaves.
    # The two legs register on the adjacent roofs, clear of the route.
    left,right = V((-7.763,9.219,-30.727)),V((10.571,9.219,-30.727))
    for q in [left,right]:
        for side in [-1,1]:
            r=q+Z*.579*side
            p.rod(r-Y*2.352,r+Y*1.219,.139,"lead",8)
            p.rod(r-Y*2.337,r-Y*1.839,.272,"bronze",8)
            p.rod(r+Y*.873,r+Y*1.206,.201,"lamp",8)
            p.beam(r-Y*1.877,r+X*1.907*(-1 if q==right else 1)+Y*.031,.123,.146,"copper",Z)
    for side in [-1,1]:
        root=left+Z*.576*side
        end=right+Z*.576*side
        p.beam(root,end,.246,.237,"roof",bevel=.041)
        p.beam(root+Y*.814,end+Y*.814,.22,.166,"teal")
        p.beam(root-Y*.133,end-Y*.133,.171,.054,"candle")
        for j in range(15):
            a=root.lerp(end,j/15)+Y*.814*(j%2)
            b=root.lerp(end,(j+1)/15)+Y*.814*((j+1)%2)
            p.beam(a,b,.111,.154,"bronze",Z,caps=False)
    for j in range(9):
        q=left.lerp(right,j/8)
        p.beam(q-Z*.692,q+Z*.692,.262,.253,"teal",bevel=.057)
    p.box((-7.624,6.998,-31.111),(5.342,.329,12.872),"ink",.106)
    p.box((-7.624,7.151,-31.111),(5.431,.147,12.972),"roof",.057)
    for z in [-25.18,-31.733,-37.159]:
        p.box((-7.577,7.131,z),(5.578,.218,.238),"bronze",.031)
    # Behind the marquee a tall oven flue and pair of vent turbines rise
    # above the low brick block. Raincaps sit on actual brackets.
    for j in range(3):
        q=V((-8.882,7.151,-33.868-j*1.421))
        h = [3.643,2.071,2.437][j]
        p.spun(q,[(0,.687,"cast"),(.203,.714,"patina"),(.252,.414,"bronze"),
                  (h-.151,.381,"copper"),(h,.461,"patina"),(h+.13,.442,"bronze"),
                  (h+.172,.305,"iron"),(h+.357,.302,"grille"),(h+.377,.629,"copper"),
                  (h+.652,.14,"roof")],12, caps=True)
        for t in steps(8)[:-1]:
            d = arc(t,X,-Z)
            p.rod(q+Y*h+d*.379,q+Y*(h+.417)+d*.379,.026,"iron",5,False)

    p = Part("Arcade","Slice • bakery deck, transom and hot counter")
    u,n=-Z,X
    c=V((-5.248,.716,-35.928))
    p.box(c+Y*5.892,(18.965,.698,.521),"roof",.086,u)
    p.box(c+Y*6.287,(19.071,.114,.633),"brass",.041,u)
    p.plate(c+Y*5.893+n*.269,18.571,.457,"grille",u)
    p.plate(c+Y*5.73+n*.281,18.435,.071,"grapefruit",u)
    for i in range(5):
        q = c+u*(i-2)*3.706
        p.box(q+Y*3.449+n*.386,(3.804,.138,1.142),"teal",.041,u)
        p.plate(q+Y*3.522+n*.858,3.711,.063,"copper",u)
        for j in [-1,1]:
            b = q+Y*4.553+u*.894*j+n*.088
            p.raised(b,(1.687,1.774,.188),"brick",.072,u,Y,"copper")
            p.plate(b+n*.102,1.501,1.51,"night",u,Y,.144)
            for k in [-1,1]:
                p.plate(b+n*.116+u*k*.37,.636,1.283,"ember" if (i+j+k)%3 else "window",u,Y,.074)
            p.plate(b+n*.134+Y*.238,1.452,.092,"heart",u)
        for j in range(6):
            p.disc(q+Y*5.956+n*.286+u*(j-2.5)*.598,.057,"lamp",6,u)
        q += u*1.802
        p.raised(q+Y*4.637+n*.193,(.131,1.98,.123),"bronze",.033,u,Y,"gold")
        p.beam(q+Y*4.296+n*.192,q+Y*3.446+n*.94,.121,.096,"copper",u)
    # Overhanging corner blade and a pair of upper hand-bills. Preserve the
    # authored storefront sign at (-4.3,3.35,-37) and the delivery window.
    for i in [-1,1]:
        q=c+u*i*7.329+Y*4.585+X*.224
        board(p,q,3.359,1.093,1 if i<0 else 2,u)
        p.box(q+Y*.593,(3.402,.07,.243),"bronze",.024,u)
    d=V((-3.702,4.633,-24.371))
    p.raised(d,(3.399,1.402,.347),"wine",.091,edge="copper")
    board(p,d+Z*.177,3.145,1.148,1)
    board(p,d-Z*.192,3.145,1.123,2,-X)
    for q in [d-X*1.267,d+X*1.202]:
        p.rod(q+Y*.681,q+Y*1.37,.057,"bronze")
    p.beam(d+Y*1.333-X*1.975,d+Y*1.333+X*1.575,.151,.162,"patina")
    p.beam(d+Y*1.321+X*.762,d+Y*2.129-X*1.798,.084,.113,"bronze")
    # A second, quieter blade catches the first turn out of the alley.
    q = V((2.673,4.861,-13.492))
    for h in [-.322,.348]:
        p.beam(q+X*1.614+Y*h,q+X*2.719+Y*h,.157,.117,"bronze")
        p.raised(q+X*2.489+Y*h,(.638,.454,.121),"iron",.052,Z,Y,"brass")
    p.raised(q,(3.387,1.232,.347),"teal",.096,edge="copper")
    board(p,q+Z*.18,3.215,1.051,3)
    board(p,q-Z*.17,3.215,1.05,3,-X)
    p.beam(q+X*1.899+Y*.761,q-X*1.625+Y*.761,.145,.119,"iron")
    for s in [-1,1]:
        p.rod(q+X*1.438*s+Y*.527,q+X*1.438*s+Y*.784,.062,"bronze",7)
    for j in range(11):
        p.disc(q+Y*.746+X*(j-5)*.305+Z*.091,.036,"aqua_tube",7)
    # A taut strand at roof height, no movement in the shooting lane.
    swag(p,V((-5.362,6.832,-27.516)),V((9.284,6.624,-28.098)),.977,18,True)


def snowcap(p,a,b,depth,width=.241,timber="plank"):
    # Square-edged beams with a broken blanket of thawing snow. Positive
    # depth runs across the beam. The purlin itself registers directly on it.
    p.beam(a,b,depth,width,timber,bevel=.053)
    top = axes((b-a).normalized())[1]
    along=(b-a).normalized()*.037
    p.beam(a+top*width*.69+along,b+top*width*.69-along,depth+.091,width*.49,"shadowice",bevel=.029)
    p.beam(a+top*width*.98-along,b+top*width*.98+along,depth+.114,width*.364,"snow",bevel=.029)


def road_entrance():
    p = Part("Shelter","Hood • avalanche shelter and timber header")
    c = V((0.,0.,-17.))
    for s in [-1,1]:
        a=c+X*s*11.778
        # Broad stone feet disappear into the two existing snowbanks.
        p.box(a+Y*1.327,(1.414,3.17,1.817),"slate",.117)
        for j in range(4):
            p.raised(a+Y*(1.332+j*.378)+Z*.828,(1.303,.346,.411),
                     "subzero" if j%2 else "lead",.053,edge="nickel")
        p.box(a+Y*2.85,(1.69,.277,1.987),"snow",.096)
        for k in [-1,1]:
            q = a+Z*k*.511
            p.rod(q+Y*2.73,q+Y*6.715,.282,"log",10)
            p.rod(q+Y*5.857,q+Y*6.109,.322,"bronze",10)
            p.rod(q+Y*3.6,q+Y*3.904,.312,"iron",10)
            p.beam(q+Y*3.277,q-X*s*3.607+Y*6.971,.271,.261,"log",Z)
            p.beam(q+Y*3.422,q-X*s*3.622+Y*7.11,.139,.116,"plank",Z)
        # Light, air and the mountain summit remain visible under the truss.
        foot = a+X*s*1.386+Y*6.51
        peak = c+Y*12.74
        snowcap(p,foot,peak,2.227,.431,"walnut")
        p.beam(a+Y*5.907,c+Y*8.452,.524,.341,"log",bevel=.057)
        for j in range(9):
            t = 1-j/9.27
            bottom = c+X*s*11.697*t+Y*(8.436-2.523*t)
            top = c+X*s*11.697*t+Y*(12.357-5.46*t)
            p.beam(bottom,top,.191,.21,"plank",Z,caps=False)
            if j<8:
                p.beam(bottom,top-X*s*1.25+Y*.59,.139,.177,"log",Z,caps=False)
            p.box(bottom,(.441,.516,.618),"roof",.098)
            p.disc(bottom+Z*.327,.126,"brass",8)
            # Downward bulbs follow the crown of the road.
            p.cone(bottom-Y*.188,bottom-Y*.338,.121,.218,"bronze",8)
            p.rod(bottom-Y*.319,bottom-Y*.511,.132,"candle",8)
        for k in [-1,1]:
            low = c+Y*8.364+Z*.871*k
            p.beam(a+Y*5.863+Z*.871*k,low,.191,.176,"copper")
            q = a-X*s*5.702+Z*k*.931+Y*8.12
            p.raised(q,(1.739,1.93,.172),"rescue",.102,X*k,Y,"brass")
            p.disc(q+Z*.097*k,.687,"wine",16,X*k)
            brass_paw(p,q+Z*.134*k,1.303,X*k)
        # Small points of snow caught by the front fascia.
        rng = Random(84+s)
        for j in range(23):
            t = rng.uniform(.041,.981)
            q = foot.lerp(peak,t)+Z*1.192+Y*.391
            p.cone(q,q-Y*rng.uniform(.27,.625),rng.uniform(.029,.122),.008,
                   "snow" if j%3 else "frosted",5)
    # Deep projecting blade is seen from uphill and downhill. The lower
    # edge is over eight metres above the road, clear of the encounter gate.
    a = c+Y*9.384
    p.box(a,(9.727,2.776,2.309),"walnut",.158)
    for k in [-1,1]:
        board(p,a+Z*k*1.188,9.389,2.363,4 if k>0 else 7,X*k)
        p.box(a+Y*1.342+Z*k*1.173,(9.874,.269,.483),"snow",.083)
        p.plate(a-Y*1.281+Z*k*1.192,9.328,.091,"bronze",X*k)
    # Eagle-shaped iron kingpost terminating in a hollow summit circle.
    a=c+Y*12.157+Z*1.266
    p.disc(a,.89,"teal",24)
    p.band(a+Z*.038,.721,.843,"brass",24)
    p.panel([a+Z*.056+X*x+Y*y for x,y in
             [(-.629,-.243),(-.228,.274),(-.118,.11),(.102,.52),(.653,-.227)]],"snow",Z)
    p.rod(c+Y*12.72,c+Y*15.236,.077,"iron",8)
    p.cone(c+Y*15.223,c+Y*15.501,.137,.03,"gold",8)
    pennant(p,c+Y*15.158,X*2.884,1.181,"cloth")
    # An asymmetric long-distance pennant catches the crosswind.
    p.rod(c+Y*12.604,c+Y*13.548,.156,"cast",8)


def cabin(tag,a,u,n,tone):
    p = Part(tag,"Aerial rescue • "+tag,a)
    # Hanger and rocker travel with the wheel carriers. Build the suspension
    # at the cable datum, not the body, so its sway has a true pendulum pivot.
    for s in [-1,1]:
        b = a+u*s*.423
        p.rod(b-n*.177,b+n*.178,.202,"cast",10)
        p.disc(b+n*.186,.136,"brass",9,u)
        p.disc(b-n*.186,.136,"brass",9,-u)
        p.beam(b+n*s*.073,a-Y*.671+n*s*.073,.136,.116,"bronze",n,caps=False)
        p.beam(a-Y*.426+n*s*.043,a-Y*1.221+u*s*.924,.109,.118,"iron",n)
    p.box(a-Y*.228,(1.381,.187,.442),"lead",.046,u)
    p.rod(a-Y*.214,a-Y*1.397,.124,"copper",8)
    # Eight flat panes follow the clipped corners of the gondola.
    b = a-Y*2.558
    p.box(b,(3.613,2.736,2.391),tone,.397,u)
    p.box(b+Y*.248,(3.681,1.509,2.433),"windshield",.411,u)
    p.box(b-Y*.555,(3.754,.141,2.492),"cream",.422,u)
    p.box(b+Y*1.147,(3.777,.22,2.561),"ink",.432,u)
    p.box(b+Y*1.292,(3.851,.129,2.642),"snow",.447,u)
    p.box(b-Y*1.315,(3.747,.212,2.463),"cast",.442,u)
    p.box(b-Y*1.445,(2.694,.151,2.027),"navy",.268,u)
    for k in [-1,1]:
        d = b+n*1.229*k
        for j in [-2,-1,0,1,2]:
            q = d+u*j*.697
            p.box(q+Y*.32,(.078,1.586,.076),"nickel",.019,u)
            if j == 2:
                continue
            q += u*.344
            p.plate(q+Y*.379+n*.012*k,.597,1.126,"glass",u*k,Y,.061)
            p.plate(q+Y*.739+n*.031*k,.563,.249,"window",u*k)
            p.plate(q+Y*.581+n*.047*k,.563,.073,"bronze",u*k)
            # The low skyline reflection through raked glass.
            p.panel([q+u*x+Y*y+n*.044*k for x,y in
                     [(-.269,.104),(.263,.273),(.263,.367),(-.269,.18)]],"haze",n*k)
        p.disc(d-Y*.892,.313,"teal",16,u*k)
        brass_paw(p,d-Y*.896+n*k*.022,.524,u*k)
        for j in [-1,1]:
            p.plate(d-Y*.905+u*j*.853,.919,.081,"stripe",u*k)
            p.plate(d-Y*1.027+u*j*.949,.727,.041,"brass",u*k)
        e = b+u*1.851*k
        across = -n*k
        p.plate(e+Y*.273,1.497,1.388,"night",across,Y,.148)
        for j in [-1,1]:
            p.plate(e+Y*.313+n*j*.349+u*.026*k,.584,1.074,"sky",across,Y,.079)
            p.disc(e-Y*.924+n*j*.537,.117,"lamp" if k<0 else "cherry",10,across)
        p.plate(e-Y*.633,.794,.079,"brass",across)
    p.beam(b-u*1.662-Y*1.559,b+u*1.662-Y*1.559,.211,.089,"bronze")


def highland():
    road_entrance()
    p = Part("Ropeway","Hood • loggia and lower station")
    c = V((-5.,0.,-71.354))
    for s in [-1,1]:
        # A new gable frame preserves the round medallion and the entire
        # existing run of warm windows below.
        q = c+s*X*7.067
        snowcap(p,q+Y*5.102,c+Y*8.801,.586,.189)
        p.beam(q+Y*5.04,c+X*1.167*s+Y*5.04,.249,.218,"log")
        p.beam(q+Y*5.058-X*s*2.08,c+X*s*1.068+Y*7.69,.145,.154,"copper",Z)
        p.box(c+X*3.336*s+Y*.439,(5.31,.791,.582),"slate",.086)
        for j in range(8):
            for row in range(2):
                a=c+X*(.979+j*.667)*s+Y*(.232+row*.364)+Z*.336
                p.raised(a,(.637,.353,.217),"subzero" if (j+row)%3 else "lead",.041,edge="nickel")
        a=c+X*5.564*s+Y*3.109
        p.box(a,(.252,4.077,.526),"log",.059)
        p.box(a+Y*1.091,(.371,.219,.675),"bronze",.038)
        p.wire([a+Y*.962,a+Y*1.325+Z*.523,a+Y*1.284+Z*.756,a+Y*1.096+Z*.785],
               .056,"bronze",6)
        q=a+Y*1.145+Z*.786
        p.spun(q,[(0,.136,"iron"),(-.072,.321,"bronze"),(-.167,.308,"copper"),
                  (-.188,.203,"cast"),(-.54,.184,"lamp"),(-.605,.231,"bronze"),
                  (-.712,.061,"gold")],8,caps=True)
    # Bay window above the hearth, and a carved lodge ribbon under it.
    for side in [-1,1]:
        p.box(c+Y*4.406+X*3.097*side,(3.73,.188,.512),"heart",.037)
    board(p,c+Y*1.437+Z*.249,4.043,1.116,6)
    for x in [-8.75,-6.25,-3.75,-1.25]:
        a = V((x,0.,-71.461))
        p.box(a+Y*2.962,(.191,2.92,.417),"walnut",.045)
        p.plate(a+Y*2.939+Z*.217,.101,2.519,"plank")
        p.box(a+Y*2.018,(.266,.141,.484),"bronze",.021)
    # The cable hut straddles the existing ridge, clear of the chimney.
    hut = V((-4.532,0.,-80.891))
    p.box(hut+Y*9.173,(6.44,4.087,4.41),"log",.137)
    p.box(hut+Y*11.227,(6.923,.357,4.892),"lead",.061)
    p.box(hut+Y*11.416,(7.175,.197,5.114),"snow",.067)
    board(p,hut+Y*12.643+Z*2.268,5.693,1.302,5)
    p.box(hut+Y*13.365+Z*2.188,(5.802,.204,.527),"snow",.056)
    for k in [-1,1]:
        a = hut+X*2.368*k+Y*11.429+Z*2.151
        p.beam(a,a+Y*1.905,.153,.173,"bronze")
        p.beam(a+Y*1.637,a-Z*1.713,.143,.148,"plank",X)
    for s in [-1,1]:
        for k in [-1,1]:
            q = hut+X*2.747*s+Z*1.785*k
            p.rod(q+Y*7.274,q+Y*13.296,.184,"log",9)
            p.rod(q+Y*11.633,q+Y*11.891,.227,"bronze",8)
            p.beam(q+Y*11.331,q-X*1.745*s+Y*13.218,.292,.203,"plank",Z)
            b = hut+X*s*3.231
            p.plate(b+Y*9.625+Z*k*.977,1.606,1.867,"teal",-Z*s,Y,.083)
            for j in [-1,0,1]:
                p.plate(b+Y*9.681+Z*(k*.977+j*.501)+X*s*.013,.402,1.556,"window",-Z*s)
    # Two tensioned cables with matching gravity sag. The game samples the
    # identical curve in metres so the two cars cross in the middle.
    a,b = V((-3.065,15.877,-80.019)),V((24.981,26.379,-101.864))
    u = V((b.x-a.x,0.,b.z-a.z)).normalized()
    n = u.cross(Y)
    for k in [-1,1]:
        path = [a.lerp(b,t/32)+n*k*1.846-Y*(4*1.182*(t/32)*(1-t/32)) for t in range(33)]
        p.wire(path,.052,"iron",6,False)
        p.wire([q+Y*.811 for q in path],.032,"nickel",5,False)
        cabin("Ascent" if k==1 else "Descent",path[0],u,n,"rescue" if k==1 else "teal")
    # A timber frame takes the load at either end. Upper station sits
    # beyond the bank to the right of the service tunnel.
    p = Part("Ropeway","Hood • upper terminal and tension stations")
    for base,depth in [(a,4.97),(b,27.411)]:
        low = base-Y*depth
        for s in [-1,1]:
            h = base+n*1.851*s
            p.rod(h-u*.45,h+u*.452,.233,"bronze",10)
            p.disc(h+u*.467,.174,"iron",10,-n)
            p.rod(h+Y*.751-u*.37,h+Y*.751+u*.37,.176,"iron",8)
            p.rod(h-Y*.265,h+Y*1.146,.129,"cast",7)
            for k in [-1,1]:
                tip = base+n*s*1.614+u*k*.966
                foot = low+n*s*(1.627+depth*.042)+u*k*(1.126+depth*.042)
                p.beam(foot,tip,.298,.298,"log",n)
                last = foot
                for j in range(1,int(depth/4)+1):
                    cross = foot.lerp(tip,j/int(depth/4))
                    opp = cross-n*s*(3.228+depth*.083*(1-j/int(depth/4)))
                    p.beam(last,opp,.183,.179,"plank",u)
                    if s==1:
                        p.beam(cross,opp,.203,.186,"roof",u)
                    last=cross
        for y,w,tone in [(-.38,.411,"log"),(.467,.194,"rescue"),(1.318,.197,"bronze"),(1.597,.353,"snow")]:
            p.box(base+Y*y,(2.614,w,5.639),tone,.044,u)
    board(p,b-Y*2.221+n*2.283,3.697,1.18,7,u)
    p.rod(b+Y*1.641,b+Y*4.614,.083,"cast",8)
    pennant(p,b+Y*4.527,X*2.593,1.218,"cloth")
    p.rod(b+Y*4.614,b+Y*4.912,.119,"tungsten",8)


def shell(p,c,radii,u,v,n,profile,finish):
    """A doubly curved instrument lens from ellipsoidal sections."""
    width,height,depth = radii
    rings=[]
    for t in profile:
        y=sin(t)
        rings.append([c+n*depth*y+(u*width*cos(a)+v*height*sin(a))*cos(t)
                      for a in steps(28)[:-1]])
    for i,(lo,hi) in enumerate(zip(rings,rings[1:])):
        p.skin(lo,hi,finish[i])
    p.panel(rings[0][::-1],finish[0])
    p.panel(rings[-1],finish[-1])


def moon():
    lunar_extension()
    c = V((-37.2,20.54,-41.5))
    n = V((.594,-.232,.77)).normalized()
    u = Y.cross(n).normalized()
    v = n.cross(u)
    p = Part("Receiver","Lunar • observatory and orbital bearing")
    # A real cutout at the centre of the moon dial leaves the star field in
    # view. Rotation happens on two bearings, each coaxial with its own axis.
    fan(p,c-n*.637,10.041,.573,1.129,"lead",u,v,64)
    fan(p,c-n*.65,8.29,.427,1.012,"royal",u,v,64)
    p.band(c-n*.036,9.963,10.234,"lilac",64,u,v)
    p.band(c-n*.033,8.115,8.307,"frost",64,u,v)
    # Twelve self-contained pressurized radio housings on a purple chassis.
    for i in range(12):
        t = i*tau/12
        ray = arc(t,u,v)
        tangent = n.cross(ray)
        def sector(r,h,opening,segments=6):
            return [c+arc(a,u,v)*r+n*h for a in steps(segments,t-opening/2,opening)]
        def face(layer0,layer1,color,normal):
            for j in range(len(layer0)-1):
                p.panel([layer0[j],layer0[j+1],layer1[j+1],layer1[j]],color,normal)
        # Seven creases on a rounded cowl follow arcs of unequal pitch.
        profile = [(8.354,-.928,.418),(8.131,-.466,.451),(8.198,.199,.463),
                   (8.533,.658,.436),(9.691,.713,.422),(10.299,.352,.449),
                   (10.417,-.668,.466),(9.912,-1.147,.422),(8.688,-1.137,.416)]
        layers = [sector(*r) for r in profile]
        hull = "ceramic" if i%3 else "nickel"
        for j,(a,b) in enumerate(zip(layers,layers[1:]+layers[:1])):
            # A cut through the ring is traversed clockwise from the back.
            p.skin(a,b,["lead","alloy","nickel",hull,"sterling","violet",
                        "alloy","lead","carbon"][j],False,True)
        for j,k in [(0,-1),(-1,1)]:
            p.panel([a[j] for a in layers],"royal",tangent*k)
        face(sector(8.693,.744,.342),sector(9.491,.744,.342),"navy",n)
        face(sector(9.223,.773,.314),sector(9.39,.773,.314),"frosted" if i%3 else "tungsten",n)
        face(sector(8.884,.771,.298),sector(9.055,.771,.298),"solar",n)
        # Captive hinges and a moving-index mark at the three phase keys.
        for sign in [-1,1]:
            q=c+arc(t+.188*sign,u,v)*9.094+n*.728
            p.disc(q,.169,"alloy",8,u,v)
            p.disc(q+n*.021,.077,"quartz",7,u,v)
        q = c+arc(t+pi/12,u,v)*9.207
        d=arc(t+pi/12,u,v)
        p.box(q-n*.37,(.289,2.047,.58),"nickel",.073,-n.cross(d),d)
        if i%3==0:
            d = c+ray*10.136
            p.beam(d,d+ray*2.546,.472,.418,"sterling",n)
            p.beam(d+ray*1.039,d+ray*1.218,1.143,.986,"violet",n)
            p.rod(d+ray*1.853,d+ray*3.461,.117,"nickel",7)
            p.rod(d+ray*3.031,d+ray*3.62,.154,"aqua_tube",8)
    # Counterweight and a circular bearing seat at the top of a slotted fork.
    hub = c-n*3.03
    foot = V((hub.x,-3.,hub.z))
    p.spun(foot,[(0.,5.301,"lead"),(4.9,5.192,"subzero"),(5.6,4.169,"alloy"),
                 (7.308,4.147,"royal"),(7.83,3.232,"nickel"),(8.299,3.169,"violet"),
                 (9.077,2.749,"lead")],12,caps=True)
    for k in [-1,1]:
        q = foot+u*2.144*k+Y*7.922
        top = hub+u*k*1.447
        p.beam(q,top,1.298,1.364,"alloy",n,.163)
        p.beam(q+n*.688,top+n*.688,.261,.152,"lilac",n)
        ankle = c+arc(-pi/2+k*.638,u,v)*9.313-n*1.322
        p.beam(q,ankle,1.112,.933,"nickel",n,.119)
        p.beam(q+Y*4.041,ankle,1.013,.524,"violet",n)
        p.rod(q+Y*3.074,q+Y*3.428,1.031,"solar",10)
    p.rod(hub-n*1.94,c-n*.667,2.357,"lead",28)
    p.rod(hub-n*1.223,hub-n*.661,2.614,"nickel",28)
    p.rod(c-n*1.139,c-n*.833,2.546,"frosted",28)
    # A slow collector iris with real open spokes, radiators and weighted pods.
    g = Part("Rotor","Lunar • synchronous five-arm receiver",c)
    fan(g,c-n*.172,6.388,.209,.341,"alloy",u,v,40)
    g.band(c+n*.118,6.338,6.443,"lilac",48,u,v)
    for i in range(5):
        angle=i*tau/5+.354
        d=arc(angle,u,v)
        t=n.cross(d)
        a=c+d*1.661
        b=c+d*7.312
        g.beam(a,b,.697,.517,"royal",n,.082)
        g.beam(a+n*.264,b+n*.264,.186,.106,"nickel",n,caps=False)
        g.beam(a+n*.338,b+n*.338,.072,.079,"frost",n,caps=False)
        for k in [-1,1]:
            # Chordwise radiator plates, each in a silver frame.
            q = c+d*4.68+t*k*.989
            g.raised(q,(1.226,2.418,.237),"alloy",.068,-t,d,"sterling")
            g.plate(q+n*.135,1.056,2.211,"carbon",-t,d)
            for j in range(6):
                g.plate(q+n*.146+d*((j-2.5)*.343),.993,.302,
                        "violet" if (i+j+k)%3 else "solar",-t,d)
                g.plate(q+n*.152+d*((j-2.5)*.343+.057),.977,.031,"lilac",-t,d)
        q=c+d*6.784
        g.rod(q-n*.523,q+n*.383,.642,"steel",12)
        g.cone(q+n*.374,q+n*.62,.671,.518,"nickel",12)
        g.disc(q+n*.628,.429,"violet",12,u,v)
        g.disc(q+n*.642,.283,"quartz" if i else "neon",12,u,v)
    # Lens bubbles and inner barrels. Its smaller index turns backwards.
    p = Part("Receiver","Lunar • concentric telemetry lens")
    p.spun(c,[(-.827,2.437,"iron"),(-.41,2.804,"violet"),(.133,2.846,"alloy"),
              (.531,2.628,"sterling"),(.617,2.461,"lilac"),(.752,2.221,"royal"),
              (.763,2.034,"frost"),(.942,1.887,"carbon")],40,u,v)
    shell(p,c+n*.894,(1.988,1.988,1.479),u,v,n,
          [-.139,.157,.266,.563,.824,1.062,1.119,1.391],
          ["glass","solar","blueglass","teal","mint","frost","ice"])
    h = Part("Focus","Lunar • instrument index",c)
    for i in range(3):
        a = .221+i*tau/3
        h.band(c+n*.919,2.223,2.467,"quartz",8,u,v,a,.751)
        q=arc(a,u,v)
        h.rod(c+n*.855+q*2.359,c+n*1.389+q*2.359,.107,"nickel",8)
        h.disc(c+n*1.399+q*2.359,.091,"window",9,u,v)
    # Low signals on the existing left landing rail give the remote dish
    # a point of contact with the player. The Earth aperture stays open.
    p = Part("Arrivals","Lunar • arrivals kiosk and Earth transmission stamps")
    a = V((-11.496,0.,6.238))
    u,n=-Z,X
    for i in range(2):
        q=a+u*(i*6.558)
        p.raised(q+Y*1.32,(3.441,2.612,.382),"alloy",.156,u,Y,"nickel")
        p.plate(q+Y*1.302+n*.205,3.148,2.254,"royal",u,Y,.131)
        p.box(q+Y*2.723,(3.71,.212,.683),"lead",.073,u)
        p.plate(q+Y*2.728+n*.354,3.162,.092,"quartz",u)
        for s in [-1,1]:
            p.box(q+Y*.297+u*1.257*s,(.411,.759,.451),"lead",.127,u)
            p.disc(q+Y*.337+u*1.256*s+n*.238,.113,"tungsten",9,u)
        board(p,q+Y*1.83+n*.219,2.939,.91,8 if i==0 else 9,u,Y,"sterling")
        p.panel([q+Y*.871+n*.236+u*x+Y*y for x,y in
                 [(-1.113,-.286),(1.113,-.286),(1.113,.286),(-1.113,.286)]],"scope",
                coords=[(0,0),(1,0),(1,1),(0,1)])
    a = V((-9.803,0.,-13.104))
    p.box(a+Y*4.618,(1.201,1.713,.71),"violet",.119)
    p.plate(a+Y*4.628+Z*.368,.945,1.396,"carbon",X,Y,.083)
    for j in range(4):
        p.plate(a+Y*(4.168+j*.284)+Z*.382,.691,.173,"lilac" if j%3 else "frost")
    # Leave the camera room for a full low-gravity jump under the panel.
    q = V((-5.711,6.751,-13.531))
    p.beam(a+Y*5.089+Z*.512,q-X*2.401-Y*.517,.189,.171,"nickel")
    p.raised(q-Z*.5715,(5.113,1.493,1.51),"alloy",.092,edge="sterling")
    board(p,q+Z*.189,4.84,1.25,8,tone="nickel")
    board(p,q-Z*1.342,4.84,1.25,10,-X,Y,"nickel")
    p.box(q-Z*1.306,(5.016,1.451,.067),"lead",.037)
    for i in [-1,1]:
        x = q.x+i*2.11
        p.rod((x,7.279,-13.611),(x,7.561,-13.611),.092,"lead",8)
        p.beam(V((x,7.494,-13.611)),V((x,7.562,-13.762)),.137,.18,"alloy")
    for z,legend in [(-19.754,11),(-24.416,10)]:
        q=V((-11.448,1.917,z))
        p.raised(q,(3.493,1.761,.212),"nickel",.078,-Z,Y,"violet")
        board(p,q+X*.134,3.318,1.154,legend,-Z,Y,"sterling")
        p.plate(q+X*.149-Y*.69,2.833,.087,"lilac",-Z)


def pelican(c,u,n):
    p=Part("Vane","Ventura • the pelican on the crown",c)
    # An enamel vane shaped like a resting brown pelican. Its folded wing
    # has five primaries. A second setting on the back reads from offshore.
    for k in [-1,1]:
        leg=c+u*.137*k+n*.214*k
        p.wire([leg+Y*1.27,leg+Y*.72-u*.091,leg+Y*.243,leg+Y*.207+u*.351],.063,"gold",7)
    p.rod(c+Y*.224-u*1.119,c+Y*.224+u*1.231,.103,"bronze",8)
    p.rod(c-Y*.197,c+Y*1.191,.095,"copper",8)
    # Ellipsoids are built with true cross sections and the rounded spine
    # runs into a separate curved neck along a rounded bridge.
    shell(p,c+Y*1.108-u*.284,(1.287,.678,.599),u,Y,n,
          [-1.49,-1.18,-.77,-.41,0,.385,.781,1.136,1.49],["surfwhite"]*8)
    p.wire([c+u*.311+Y*1.261,c+u*.598+Y*1.682,c+u*.456+Y*2.107,
            c+u*.379+Y*2.422,c+u*.692+Y*2.716],.249,"surfwhite",10)
    shell(p,c+Y*2.751+u*.802,(.526,.461,.41),u,Y,n,
          [-1.48,-.934,-.545,0,.537,.96,1.47],["cream","surfwhite","surfwhite","surfwhite","surfwhite","cream"])
    # The long turned bill comes to a pronounced downward hook.
    beak=[(.941,2.889),(1.396,2.833),(2.517,2.364),(2.751,2.199),(2.742,2.059),
          (2.645,1.998),(2.651,2.119),(1.488,1.929),(1.132,2.013),(.881,2.536)]
    p.extrude([c+x*u+y*Y-n*.133 for x,y in beak],n*.266,"brass")
    for s in [-1,1]:
        d = c+n*.139*s
        p.panel([d+x*u+y*Y for x,y in [(1.07,2.57),(2.59,2.168),(1.544,1.987),(1.19,2.09)]],
                "coral",n*s)
        p.wire([d+u*.993+Y*2.612,d+u*2.027+Y*2.336,d+u*2.663+Y*2.136],.021,"wine",5)
        eye=c+Y*2.823+u*.973+n*.411*s
        p.disc(eye,.149,"gold",10,u*s)
        p.disc(eye+n*.017*s,.091,"ink",9,u*s)
        p.disc(eye+n*.025*s+u*.021+Y*.019,.027,"dazzling",7,u*s)
        a=c+Y*1.331-u*.413+n*.529*s
        ellipse(p,a,(.92,.449),"teal",u*s,Y)
        for i in range(5):
            start=a+u*.093+Y*(.26-i*.089)+n*s*(.016+i*.018)
            p.panel([start+u*x+Y*y for x,y in [(0.,0.),(-.232,.113),
                     (-1.654+i*.174,.311-i*.136),(-1.428+i*.16,.125-i*.149),
                     (-.546,-.093)]],"tide" if i%2 else "drift",n*s)
        p.rod(a+n*s*.123-u*.361,a+n*s*.123+u*.161,.027,"silver",6)
    p.rod(c+u*.307+Y*2.489,c+u*.175+Y*2.663,.054,"gold",6)


def ocean():
    coastal_extension()
    c=V((28.8,0.,-50.717))
    n=(-.709*X+.704*Z).normalized()
    u=Y.cross(n)
    p=Part("Lantern","Ventura • spiral cape and round windows")
    p.spun(c,[(-2.996,5.09,"slate"),(-.636,5.223,"iron"),(.533,4.976,"roof"),
              (1.059,4.812,"nickel"),(1.316,4.962,"teal"),(1.428,4.913,"brass"),
              (1.841,4.356,"navy"),(1.982,4.311,"bronze"),(3.093,4.31,"shell"),
              (3.208,4.437,"drift"),(3.317,4.317,"tide"),(3.404,4.214,"brass")],32)
    # Twisting strips follow a taper, not a cylinder. The two screens of
    # coral and warm white refer back to the striped shop canopies.
    def radius(y):
        return 4.214-(y-3.396)*.113
    for j in range(15):
        low=3.395+j*.934
        high=low+.934
        def at(i,y):
            return c+Y*y+arc(i*tau/32+(y-3.395)*.196,X,-Z)*radius(y)
        for i in range(32):
            hue = "shell" if (i//8)%2 else "coral"
            if i%8==0:
                hue="grapefruit" if (i//8)%2 else "surfwhite"
            p.panel([at(i,low),at(i+1,low),at(i+1,high),at(i,high)],hue,at(i,low)-c-Y*low)
    for i in range(12):
        height=5.033+3.319*(i//3)
        d=arc(i*tau/3+.446*(i//3)+pi*.813,X,-Z)
        across=Y.cross(d)
        a=c+Y*height+d*(radius(height)-.022)
        p.rod(a-d*.171,a+d*.196,.603,"tide",16)
        p.band(a+d*.212,.461,.564,"brass",18,across,Y)
        p.disc(a+d*.221,.459,"window" if i%3 else "glass",18,across)
        p.plate(a+d*.23,.921,.084,"teal",across)
        p.plate(a+d*.249,.091,.928,"teal",across)
        p.box(a-Y*.571+d*.071,(1.35,.143,.943),"surfwhite",.041,across)
    p.spun(c,[(17.272,2.681,"tide"),(17.429,2.731,"drift"),(17.826,3.119,"tide"),
              (18.531,3.911,"teal"),(18.712,4.112,"brass"),(19.046,4.117,"navy"),
              (19.144,4.082,"copper"),(19.236,2.619,"teal"),(19.631,2.617,"tide"),
              (19.704,2.698,"brass"),(19.887,2.686,"roof")],32)
    for t in steps(16)[:-1]:
        d=arc(t,X,-Z)
        a=c+d*3.832+Y*19.131
        p.rod(a,a+Y*.943,.049,"bronze",6)
        p.beam(a-Y*.374-d*.116,a-Y*2.594-d*1.286,.132,.131,"bronze",caps=False)
        p.rod(a-Y*.286,a-Y*.156,.111,"bulb",7)
    for h,tone in [(19.586,"copper"),(20.016,"brass")]:
        p.wire([c+Y*h+arc(t,X,-Z)*3.827 for t in steps(24)],.059,tone,5,False)
    # Tall rotating Fresnel carriage, visible through a real open lantern.
    # The exposed segments have continuous luminance and no simulated flash.
    p=Part("Lantern","Ventura • lantern cage and bell cap")
    p.spun(c,[(23.081,2.513,"iron"),(23.223,3.358,"bronze"),(23.432,3.417,"copper"),
              (23.539,3.266,"gold"),(23.704,2.709,"tide"),(24.236,2.497,"patina"),
              (24.816,2.016,"roof"),(25.221,1.342,"tide"),(25.461,.376,"patina"),
              (25.622,.35,"bronze"),(25.701,.154,"gold")],24)
    for t in steps(8)[:-1]:
        d=arc(t,X,-Z)
        a=c+d*2.419
        p.rod(a+Y*19.693,a+Y*23.296,.103,"cast",8)
        for y in [19.98,22.851]:
            p.rod(a+Y*y,a+Y*(y+.184),.161,"bronze",8)
        p.wire([c+d*r+Y*h for r,h in [(2.727,23.696),(2.534,24.264),(2.057,24.84),
                (1.341,25.261),(.303,25.531)]],.064,"brass",5,False)
    a=c+Y*21.429
    g=Part("Optic","Ventura • four-sided Fresnel optic",a)
    g.spun(a,[(-1.874,.472,"navy"),(-1.24,.611,"bronze"),(-1.143,1.117,"brass"),
              (-.987,.925,"orange"),(-.441,1.057,"bulb"),(.436,1.057,"dazzling"),
              (.996,.933,"bulb"),(1.186,1.235,"copper"),(1.323,.749,"tide"),
              (1.729,.327,"iron")],18)
    for i in range(4):
        d=arc(i*pi/2,X,-Z)
        ax=Y.cross(d)
        lens=a+d*1.373
        g.box(lens,(2.135,2.847,.453),"bronze",.283,ax)
        g.disc(lens+d*.241,1.068,"tide",24,ax)
        g.disc(lens+d*.257,.964,"bulb" if i%2 else "ice",24,ax)
        for j in range(6):
            r=1.-j*.161
            g.band(lens+d*(.281+j*.082),r-.058,r,"window" if i%2 else "sky",20,ax,Y)
        for k in [-1,1]:
            g.plate(lens+Y*1.219*k+d*.244,1.433,.072,"teal",ax)
    pelican(c+Y*25.774,u,n)
    pier_shops(c)


def pier_shops(c):
    p=Part("Boardwalk","Ventura • fenders and raised service walk")
    # A pile-supported crescent on the water. Everything is outside the
    # existing marina rails and the playable pier remains the only path.
    a=c-X*1.23
    p.box(a+Y*.608,(15.714,.527,24.843),"roof",.211)
    p.plate(a+Y*.884,15.504,24.634,"plank",X,-Z)
    for i in range(10):
        q=a-X*7.813+Z*(i-4.5)*2.647
        p.rod(q-Y*3.17,q+Y*1.757,.219,"walnut",8)
        p.rod(q+Y*1.628,q+Y*1.822,.248,"roof",8)
        p.rod(q+Y*1.821,q+Y*1.918,.209,"surfwhite",8)
        p.box(q+Y*.449,(.467,.171,.734),"bronze",.027,Z)
        if i < 9:
            p.beam(q+Y*1.373,q+Y*1.373+Z*2.647,.091,.124,"heart",caps=False)
            p.beam(q-Y*.397,q+Y*.759+Z*2.647,.135,.116,"heart")
    for i in range(8):
        for k in [-1,1]:
            q=a+X*(i-3.5)*2.139+Z*k*12.267
            p.rod(q-Y*3.053,q+Y*1.469,.177,"log",8)
            p.rod(q+Y*1.414,q+Y*1.686,.197,"surf",8)
            if i<7:
                p.beam(q+Y*1.263,q+Y*1.263+X*2.139,.103,.121,"plank",caps=False)
    a=c-X*4.647
    u=Z
    # Seen from water level: sunburst ticket sign, string bulbs and a
    # wing of closed pastel kiosks either side of the lighthouse.
    board(p,a+Y*6.237,9.97,2.513,12,u,Y,"gold",.316)
    p.box(a+Y*4.992,(10.37,.381,.483),"tide",.092,u)
    p.box(a+Y*7.499,(10.419,.352,.522),"surf",.061,u)
    p.plate(a+Y*7.539-X*.276,10.037,.169,"taffy",u)
    for side in [-1,1]:
        q=a+Z*side*4.172
        p.rod(q+Y*.514,q+Y*7.67,.171,"bronze",8)
        p.rod(q+Y*7.641,q+Y*8.337,.132,"lamp",8)
        p.beam(q+Y*2.347,q+Y*5.01-Z*side*1.68,.156,.179,"teal")
    for j in range(4):
        side=-1 if j<2 else 1
        q=c-X*3.281+Z*side*(6.237+3.681*(j%2))
        tint=["surf","coral","pink","citron"][j]
        p.box(q+Y*2.468,(3.656,3.249,4.817),tint,.134,u)
        q-=X*2.429
        p.raised(q+Y*2.308,(3.138,2.302,.227),"tide",.063,u,Y,"bronze")
        p.plate(q+Y*2.362-X*.126,2.843,1.943,"glass",u)
        for k in [-1,1]:
            p.plate(q+Y*2.448+Z*k*.702-X*.141,1.22,1.684,"night",u)
            p.plate(q+Y*3.111+Z*k*.702-X*.161,1.166,.253,"window",u)
        board(p,q+Y*4.347,3.453,1.074,[14,13,15,13][j],u)
        p.box(q+Y*1.789-X*.321,(3.441,.186,.741),"plank",.038,u)
        for k in range(8):
            b=q+Y*3.638-X*.481+Z*(k-3.5)*.461
            skin="shell" if k%2 else tint
            p.box(b,(.448,.991,.139),skin,0,u,(-X-.367*Y).normalized())
            p.plate(b-X*.477-Y*.263,.447,.307,skin,u,Y,.079)
    for s in [-1,1]:
        a=c+Z*11.827*s-X*6.382
        p.rod(a+Y*.843,a+Y*7.227,.064,"teal",7)
        swag(p,a+Y*7.121,c-X*4.617+Z*4.17*s+Y*8.018,1.414,14,True)
    # Coral blade immediately overhead at the boardwalk entrance, in the
    # corner above the original striped shutters. No text in the play lane.
    q=V((5.362,4.728,1.298))
    p.raised(q,(3.749,1.474,.342),"coral",.088,edge="brass")
    board(p,q+Z*.199,3.446,1.184,13)
    board(p,q-Z*.206,3.446,1.184,14,-X)
    for s in [-1,1]:
        p.box(q+Y*s*.689,(3.603,.116,.504),"shell",.052)
        p.plate(q+Y*s*.702+Z*.268,3.394,.054,"grapefruit")
    for y in [-.376,.362]:
        p.beam(q+X*1.798+Y*y,q+X*2.105+Y*y,.136,.151,"bronze")
        p.raised(q+X*1.913+Y*y,(.493,.386,.125),"tide",.045,Z,Y,"brass")
    p.beam(q+X*1.548-Y*.411,q+X*1.57-Y*1.56,.167,.132,"tide")
    p.beam(q+X*.148-Y*.522,q+X*1.722-Y*1.627,.121,.141,"bronze")


def main():
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    draft = "--draft" in args
    if not draft:
        lettering()
    requested = {a for a in args if not a.startswith("-")}
    for name,build in [("slice",rain_city),("lodge",highland),("orbit",moon),("pier",ocean)]:
        if requested and name not in requested:
            continue
        PARTS.clear()
        PIVOTS.clear()
        build()
        export(name="bluehour_landmarks_"+name,draft=draft)


if __name__ == "__main__":
    main()
