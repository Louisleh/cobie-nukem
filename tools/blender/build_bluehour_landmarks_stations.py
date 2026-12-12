"""Secondary destination scenery. Built by build_bluehour_landmarks.py.

Keep each assembly in the same coordinates and palette as the existing
landing pad, habitat cylinders, boardwalk and harbour platforms.
"""
from math import cos, sin, tau
from build_bluehour_venue_mesh import X, Y, Z, V, Part, arc, frame, steps
from build_bluehour_venue import brass_paw, pennant, swag

# The eight large signs keep the original 512 px canvas. The sixteen smaller
# ones only require 256 px in width, keeping the complete sheet to 1024².
LARGE = (0, 3, 4, 6, 8, 12, 13, 22)
SMALL = tuple(i for i in range(24) if i not in LARGE)


def board(p,c,w,h,index,u=X,v=Y,tone="brass",depth=.124):
    n = u.cross(v)
    p.raised(c,(w,h,depth),"ink",.04,u,v,tone)
    if index in LARGE:
        slot,cols,start = LARGE.index(index),2,0
    else:
        slot,cols,start = SMALL.index(index),4,4
    x,y = slot%cols,start+slot//cols
    uv = [((x+i)/cols,(8-y-j)/8)
          for i,j in [(.009,.973),(.991,.973),(.991,.027),(.009,.027)]]
    p.panel(frame(c+n*(depth*.5+.012),u,v,w-.118,h-.116),"sign",coords=uv)


def capsule():
    """A postal pod just back from Earth. Skin the hull and existing legs."""
    p = Part("Arrivals","Lunar • mail pod, shock boots and instrument pack")
    c = V((-8.5,2.,-8.))
    # The original vehicle carries a top deck at y=3.28, over four struts.
    for s in [-1,1]:
        for k in [-1,1]:
            q = c+X*1.8*s+Z*1.4*k-Y*2
            p.spun(q,[(0,.363,"carbon"),(.121,.352,"lead"),(.236,.261,"nickel"),
                      (.301,.174,"brass"),(.516,.167,"iron"),(.59,.236,"alloy"),
                      (.68,.238,"solar"),(.939,.297,"nickel")],8)
            p.beam(q+Y*.303,q-X*s*.934+Y*.913,.159,.129,"copper",Z,caps=False)
    for a,b,skin in [(1.049,.229,"lead"),(1.207,.089,"brass"),(2.768,.321,"violet"),
                     (2.962,.074,"sterling")]:
        p.box((c.x,a,c.z),(4.898,4.093,b),skin,.23,X,-Z)
    # Starboard equipment door with glass porthole, serial and telemetry.
    u,n = -Z,X
    a = c+n*2.41
    p.raised(a,(3.842,1.294,.16),"carbon",.083,u,Y,"nickel")
    q = a-u*1.047+n*.089
    p.disc(q,.578,"alloy",16,u)
    p.disc(q+n*.015,.489,"blueglass",16,u)
    p.band(q+n*.031,.411,.479,"copper",16,u)
    p.band(q+n*.047,.303,.39,"frosted",10,u,Y,.34,1.823)
    p.disc(q+n*.058+u*.193+Y*.174,.076,"quartz",8,u)
    q=a+u*.627+n*.096
    board(p,q+Y*.23,2.126,.695,16,u,Y,"brass")
    p.plate(q-Y*.298,1.987,.318,"violet",u)
    for i in range(7):
        p.plate(q-Y*.287+u*(i-3)*.276+n*.023,.194,.152,
                "tungsten" if i%4 else "lilac",u,Y,.031)
    for s in [-1,1]:
        # Two sculpted edges confine the old side windows. The outer shell
        # covers the same box, without adding a new footprint on the route.
        a = c+Z*s*2.017
        u,n = X*s,Z*s
        p.raised(a,(4.653,1.423,.16),"lead",.092,u,Y,"nickel")
        p.plate(a+n*.092,4.202,1.151,"night",u,Y,.129)
        for i in [-1,0,1]:
            q=a+u*i*1.354+n*.121
            p.plate(q,1.227,.898,"glass",u,Y,.139)
            p.plate(q+n*.013+Y*.228,1.128,.169,"lilac" if i else "frost",u,Y,.051)
            p.panel([q+u*x+Y*y+n*.017 for x,y in
                     [(-.53,-.11),(.503,.016),(.53,.114),(-.53,-.015)]],"solar",n)
        for k in [-1,1]:
            q=a+u*k*2.092+n*.132
            p.raised(q,(.361,1.538,.11),"alloy",.05,u,Y,"sterling")
            for h in [-.553,.566]:
                p.disc(q+Y*h+n*.072,.095,"tungsten",8,u)
        p.plate(a+n*.053+Y*.844,3.176,.088,"frost",u)
    # Copper thermal blanket and a raised nose. Keep the relay optic clear
    # in the gap above it when seen from the landing spot.
    a = c+Y*1.313
    p.box(a,(4.465,.161,3.646),"nickel",.071)
    p.box(a+Y*.126,(3.971,.17,3.21),"gold",.073)
    p.box(a+Y*.24,(2.941,.144,2.952),"violet",.057)
    p.box(a+Y*.313,(2.742,.079,2.629),"lead",.031)
    for i in [-1,0,1]:
        q=a+X*i*.837+Z*1.515
        p.plate(q+Y*.179,.679,.132,"frosted")
    for s in [-1,1]:
        a=c+X*2.774*s+Y*1.304
        p.plate(a,1.133,2.073,"carbon",X,-Z,.057)
        for i in range(5):
            p.plate(a+Y*.016+Z*(i-2)*.393,.954,.354,
                    "solar" if i%2 else "violet",X,-Z)
        q = c+X*1.514*s+Y*1.34+Z*1.571
        p.rod(q,q+Y*.267,.119,"bronze",8)
        p.rod(q+Y*.229,q+Y*.36,.131,"quartz",8)


def pressure_link():
    """Diagonal bridges connect all three pressure vessels above the passage."""
    p=Part("Laboratory","Habitat • linked pressure chambers and heat pipes")
    c=V((0.,9.35,-42.))
    for end in [-1,1]:
        # A rolled flange fitted to the original cylinder. Leave its window
        # clear. The pressed silver faces have a large hollow centre.
        a = c+Z*4.442*end
        u,n=X*end,Z*end
        p.spun(a,[(-.21,3.198,"iron"),(-.104,3.317,"nickel"),
                  (.139,3.31,"violet"),(.233,3.167,"sterling"),
                  (.229,2.893,"alloy"),(.021,2.819,"carbon")],24,u,Y)
        p.band(a+n*.251,3.021,3.139,"quartz",24,u)
        p.band(a+n*.249,1.891,2.763,"violet",24,u)
        for j in range(10):
            p.band(a+n*.259,2.118,2.668,"nickel" if j%3 else "tungsten",3,u,Y,
                   (.125+j)*tau/10,.433)
        p.box(a+n*.107,(4.103,1.773,.148),"lead",.067,u)
        p.plate(a+n*.194,3.817,1.641,"brass",u,Y,.21)
        p.plate(a+n*.207,3.682,1.521,"night",u,Y,.176)
        for j in range(5):
            q=a+u*(j-2)*.693+n*.222
            p.plate(q,.601,1.227,"window" if end>0 else "solar",u,Y,.118)
            p.plate(q+n*.025+Y*.335,.597,.135,"bulb" if end>0 else "lilac",u)
        board(p,a+Y*1.419+n*.327,3.846,1.047,18 if end>0 else 20,u,Y,"alloy")
        for y in [-1.229,-1.457,-1.68]:
            p.plate(a+Y*y+n*.223,2.358,.109,"steel",u)
    for z in [-2.167,.02,2.22]:
        a=c+Z*z
        p.spun(a,[(-.158,3.09,"cast"),(-.11,3.284,"alloy"),
                  (.074,3.291,"lead"),(.143,3.13,"nickel")],24,X,Y)
    for s in [-1,1]:
        q=c+X*s*2.056-Y*2.596
        p.rod(q-Z*4.478,q+Z*4.518,.158,"copper",8)
        for x in [1.106,1.574]:
            a=c+X*s*x-Y*(3.289-.211*x)
            p.rod(a-Z*4.147,a+Z*4.156,.121,"alloy",8)
        for k in [-1,1]:
            # The links occlude only the sky above the old pressure hulls.
            a = c+X*1.927*s+Z*k*2.768
            b = V((s*10.604,4.774,a.z))
            p.beam(a,b,1.876,1.973,"alloy",Z,.271,False)
            d=(b-a).normalized()
            across=Z.cross(d)
            for j in range(6):
                m=a.lerp(b,.123+.149*j)
                p.beam(m,m+d*.242,1.991,2.127,"nickel" if j%3 else "bronze",Z,.177)
                t=m+Z*1.09*k
                p.plate(t,.102,1.442,"frosted" if j%3 else "tungsten",d*k,across)
            a+=Y*1.276
            b+=Y*1.276
            p.beam(a,b,.338,1.431,"solar",Z,caps=False)
            p.beam(a+Z*.757*k,b+Z*.757*k,.174,.096,"frost",Z,caps=False)
        # Armoured lower landing flange and exhaust manifold.
        q = V((s*11.36,2.4,-37.5))
        p.spun(q,[(-.267,3.143,"cast"),(-.13,3.304,"lead"),
                  (.208,3.303,"alloy"),(.298,3.126,"sterling"),
                  (.281,2.799,"violet"),(-.02,2.671,"lead")],24,X,Y)
        p.band(q+Z*.333,2.989,3.094,"frosted",24)
        p.box(q+Y*.269+Z*.103,(3.892,1.716,.147),"carbon",.059)
        for j in range(5):
            a=q+X*(j-2)*.691+Y*.264+Z*.219
            p.plate(a,.602,1.38,"window" if j!=3 else "ember",X,Y,.098)
            p.plate(a+Y*.403+Z*.022,.594,.133,"bulb")
        for j in range(3):
            a=q+X*(j-1)*1.092+Y*4.352-Z*4.097
            p.spun(a,[(-1.409,.405,"lead"),(-.293,.463,"royal"),(-.147,.467,"nickel"),
                      (.033,.378,"bronze"),(.142,.373,"solar"),(.186,.254,"sterling")],
                   8,caps=True)
    # Light pools along the belly. A hatchway above each, hung from straps.
    for i in range(4):
        a=c+Z*(i-1.5)*1.879-Y*3.251
        p.box(a,(1.688,.19,1.666),"lead",.068)
        p.plate(a-Y*.11,1.236,1.161,"nickel",X,Z,.172)
        p.plate(a-Y*.121,1.141,.963,"glass",X,Z,.143)
        for k in [-1,1]:
            p.plate(a-Y*.144+Z*k*.317,.992,.124,"frost",X,Z)
    # The existing bright panel is left luminous in strips. A plated
    # greenhouse bay breaks the broad rectangle into six walk-by windows.
    p=Part("Laboratory","Habitat • greenhouse gallery and heat exchanger")
    a=V((-8.121,2.575,-47.))
    u,n=-Z,X
    p.box(a,(10.134,3.382,.117),"carbon",.054,u)
    for i in range(6):
        q=a+u*(i-2.5)*1.656+n*.077
        p.raised(q,(1.592,3.206,.19),"alloy",.107,u,Y,"nickel")
        p.plate(q+n*.104+Y*.223,1.398,2.294,"navy",u,Y,.172)
        p.plate(q+n*.119+Y*.209,1.221,2.057,"ember" if i%3 else "window",u,Y,.144)
        p.plate(q+n*.143+Y*.872,1.185,.457,"lamp",u,Y,.115)
        for j in range(2):
            p.plate(q+n*.161+Y*(.181+.596*j),1.401,.092,"bronze",u)
        p.plate(q+n*.162-Y*1.216,1.216,.353,"grille",u,Y,.042)
        p.plate(q+n*.167-Y*1.22,1.144,.067,"nickel",u)
        # Seedlings in silhouette. Conserve a small reminder of Earth.
        for k in [-1,1]:
            root=q+n*.141+u*.277*k-Y*.776
            height=.327+.089*sin(i*1.91+k)
            tip=root+Y*height
            p.plate(root+Y*(height*.5),.042,height+.03,"teal",u)
            # The two leaves part at the stem. Their alternating profiles
            # leave a small notch of orange sky between the tips.
            for sign in [-1,1]:
                d=u*.254*sign
                v=Y*(.311+.088*sign*k+.031*cos(i*1.36))
                origin=tip+n*(.011 if sign<0 else .021)-Y*.019
                p.panel([origin+d*x+v*y for x,y in
                         [(0.,.011),(.398,.071),(.788,.244),(1.,.74),(.952,.969),
                          (.482,.851),(.109,.589),(-.014,.287)]],
                        "teal" if sign*k<0 else "patina",n)
            pot=root+n*.019
            p.panel([pot+u*x+Y*y for x,y in [(-.105,-.021),(.105,-.021),(.163,.116),
                     (-.163,.116)]],"walnut",n)
            p.plate(pot+n*.009+Y*.134,.347,.055,"toast",u)
    for y in [1.689,-1.723]:
        q=a+Y*y
        p.box(q,(10.28,.217,.718),"lead",.061,u)
        p.plate(q+n*.371,9.913,.096,"lilac",u)
    a+=Y*2.404+u*1.16
    board(p,a,4.133,1.266,17,u,Y,"nickel")
    for k in [-1,1]:
        q=a+u*k*1.744
        p.beam(q-Y*.671,q+Y*.311,.144,.189,"alloy",u)


def sifter():
    """Suspended separator and its counter-braced processing station."""
    c=V((-8.325,13.89,-83.965))
    n=(.288*X+.958*Z).normalized()
    u=Y.cross(n)
    g=Part("Sifter","Rift • centrifugal separator and twelve screen cassettes",c)
    g.spun(c,[(-.391,2.901,"carbon"),(-.456,3.097,"lead"),(-.291,3.271,"bronze"),
              (.288,3.291,"royal"),(.438,3.032,"nickel"),(.433,2.673,"alloy"),
              (-.397,2.681,"carbon"),(-.391,2.901,"lead")],36,u,Y)
    g.band(c+n*.455,2.741,2.843,"tungsten",36,u)
    for j in range(12):
        t=(j+.126)*tau/12
        d=arc(t,u,Y)
        tangent=n.cross(d)
        a=c+d*3.351
        b=a+tangent*.158
        # Bronze basket with an open top. The leading lip tips inwards.
        sides=[(.496,-.303),(.54,.256),(.272,.513),(-.483,.103),(-.484,-.297)]
        path=[b+tangent*x+d*y for x,y in sides]
        f=[q+n*.572 for q in path]
        h=[q-n*.594 for q in path]
        g.skin(h,f,"alloy" if j%3 else "sterling")
        g.panel(f,"bronze",n)
        g.panel(h,"royal",-n)
        g.plate(b+n*.587,.736,.312,"grille",tangent,-d)
        g.plate(b+n*.599,.628,.079,"lamp" if j%3 else "frost",tangent,-d)
        g.disc(c+n*.471+d*3.038,.109,"carbon",7,u)
        if j%2==0:
            g.beam(c+d*.623,c+d*2.887,.342,.383,"nickel",n,.053,False)
            g.beam(c+d*.772+n*.218,c+d*2.623+n*.218,.114,.071,"solar",n,caps=False)
            g.beam(c+d*1.811,c+arc(t+.379,u,Y)*2.739,.144,.277,"alloy",n,caps=False)
    g.spun(c,[(-.567,.817,"bronze"),(-.179,1.014,"alloy"),(.219,1.039,"royal"),
              (.323,1.074,"sterling"),(.457,.916,"gold"),(.569,.829,"carbon")],20,u,Y,True)
    g.band(c+n*.591,.556,.711,"frosted",20,u)
    for j in range(4):
        a=.134+j*tau/4
        g.band(c+n*.61,.237,.552,"tungsten" if j else "lamp",4,u,Y,a,1.016)
    p=Part("Rift","Rift • cantilevered conveyor, collection silo and signal mast")
    hub=c-n*1.828
    p.rod(c-n*2.713,c-n*.418,.673,"lead",16)
    p.rod(hub-n*.86,hub-n*.131,1.011,"violet",16)
    p.rod(hub-n*.55,hub-n*.324,1.084,"frosted",16)
    # Columns and braces above and behind the left crater edge.
    base=V((-18.997,-1.21,-88.198))
    top=base+Y*20.014
    p.spun(base,[(0,3.217,"carbon"),(5.087,3.167,"lead"),(5.845,3.059,"alloy"),
                 (6.411,2.192,"copper"),(6.597,2.293,"brass"),(6.852,2.313,"royal"),
                 (7.402,2.021,"nickel"),(13.063,2.013,"violet"),(13.381,2.28,"sterling"),
                 (14.511,2.284,"copper"),(15.038,1.777,"gold"),(15.929,.726,"bronze"),
                 (19.791,.671,"lead"),(20.133,.719,"nickel")],16,caps=True)
    for i in range(9):
        d=arc(i*tau/9,X,-Z)
        a=base+d*2.023
        p.rod(a+Y*7.351,a+Y*13.579,.188,"alloy",7,False)
        p.plate(a+Y*10.517+d*.211,.156,4.174,"lilac",Y.cross(d))
    a=base+Y*9.518
    p.beam(a,hub,1.916,1.488,"alloy",Z,.219)
    for k in [-1,1]:
        q=hub+n*.614*k
        b=a+Z*.661*k
        p.beam(b-Y*1.112,q-Y*.717,.312,.256,"bronze",n)
        p.beam(b+Y*1.033,q+Y*.719,.231,.355,"nickel",n)
        for j in range(7):
            mid=b.lerp(q,.13+.111*j)
            p.beam(mid-Y*.821,mid+Y*.977,.147,.211,"violet",n)
        p.rod(top+n*.51*k,q+Y*.446,.073,"sterling",7)
        p.rod(top+n*.52*k,base-X*6.352+Y*2.357+n*2.531*k,.098,"lead",7)
    p.rod(top,top+Y*1.469,.131,"sterling",8)
    p.rod(top+Y*1.483,top+Y*1.916,.167,"tungsten",8)
    a=base+Y*11.895+n*2.378
    board(p,a,4.881,1.427,19,u,Y,"bronze")
    for k in [-1,1]:
        q=a+u*1.694*k-n*.289
        p.beam(q+n*.246,q-n*1.417,.353,.382,"lead")
    # Recess the light along the gauge tube instead of hiding the old light.
    a=V((-7.,0.,-82.))
    for y in [3.371,4.608,5.534]:
        p.spun(a,[(y-.163,.567,"alloy"),(y-.119,.814,"bronze"),
                  (y+.131,.792,"nickel"),(y+.183,.53,"royal")],12)
    for i in range(5):
        q=a+arc(i*tau/5,X,-Z)*.631
        p.rod(q+Y*3.267,q+Y*5.74,.062,"lead",6)
    p.rod(a+Y*5.674,a+Y*5.863,.672,"royal",12)
    a=V((9.15,5.5,-82.))
    p.spun(a,[(-.151,1.434,"lead"),(-.148,1.729,"violet"),
              (.124,1.726,"nickel"),(.161,1.477,"brass")],20,X,Y)
    for s in [-1,1]:
        q=a+X*1.671*s
        p.beam(q,q+X*.866*s,.589,.252,"sterling")
        p.rod(q+X*.762*s-Y*.553,q+X*.762*s+Y*1.334,.084,"lead",8)
        p.rod(q+X*.762*s+Y*1.209,q+X*.762*s+Y*1.578,.122,"quartz",8)
    # Five-panel solar sail above the ridge. Leave the array's two existing
    # tracking dishes free to turn at the far end of the trench.
    a=V((19.366,10.781,-98.554))
    u=V((.847,0.,.532)).normalized()
    v=V((-.11,.978,.176)).normalized()
    n=u.cross(v).normalized()
    v=n.cross(u)
    for s in [-1,1]:
        q=a+u*s*5.72
        p.beam(q,q-Y*12.283,.561,.513,"nickel",u)
        p.beam(q,q-Y*9.329-u*s*5.227,.387,.275,"alloy",n)
        p.beam(q-v*3.416,q+v*3.264,.266,.284,"brass",n)
    for i in range(5):
        q=a+u*(i-2)*3.071
        p.box(q,(3.014,6.113,.343),"alloy",.127,u,v)
        p.plate(q+n*.185,2.826,5.849,"carbon",u,v)
        for j in range(7):
            for s in [-1,1]:
                t=q+n*.199+u*.685*s+v*(j-3)*.794
                p.plate(t,1.285,.74,"solar" if j%3 else "violet",u,v)
                p.plate(t+n*.021+v*.187,1.219,.077,"lilac",u,v)


def eclipse():
    """The exchange beyond the crater glows at the rim of the night sky."""
    p=Part("Rift","Lunar • eclipse exchange, waveguides and collector fingers")
    # Seat the exchange forward of the original 19 m transmitter at -188.
    c=V((0.,14.11,-182.813))
    # Warm eclipse and notched ceramic gnomons on a dark support ring.
    p.spun(c,[(-1.017,4.639,"lead"),(-1.312,5.331,"violet"),
              (-.823,5.712,"nickel"),(.21,5.723,"alloy"),
              (.397,5.411,"sterling"),(.583,5.236,"royal"),
              (.596,4.981,"plum"),(.331,4.647,"bronze")],32,X,Y)
    p.band(c+Z*.62,5.041,5.211,"tungsten",40)
    p.disc(c+Z*.411,4.889,"carbon",40)
    p.band(c+Z*.447,4.361,4.632,"solar",40)
    p.band(c+Z*.448,3.827,3.984,"lilac",40)
    brass_paw(p,c+Z*.468,6.231)
    for i in range(24):
        a=tau/24*(i+.5)
        d=arc(a,X,Y)
        t=Z.cross(d)
        height=1.144 if i%3 else 2.417
        q=c+d*5.436
        ps=[q+t*x+d*y-Z*.437 for x,y in [(-.327,-.686),(.346,-.641),
                (.618,height-.246),(.361,height+.059),(-.138,height+.081),(-.571,height-.177)]]
        p.extrude(ps,Z*.671,"alloy" if i%3 else "sterling")
        p.plate(q+d*(height*.417)+Z*.257,.226,height*.849,"lilac" if i%3 else "tungsten",-t,d)
        p.disc(c+d*4.502+Z*.492,.089,"frost",7)
    # Six ridged towers in a shallow concave crescent. No post lies over the
    # floor. From below, the silhouettes echo the two enclosing crater walls.
    for s in [-1,1]:
        hub=c+X*s*5.679-Z*.843
        for j in range(3):
            root=V((s*(4.424+4.725*j),-2.151,-184.761+2.894*j))
            height=[12.191,19.661,16.664][j]
            p.spun(root,[(0,2.37,"carbon"),(7.91,2.296,"lead"),(8.259,2.382,"alloy"),
               (8.402,2.337,"lilac"),(8.938,1.855,"nickel"),(height-1.593,1.81,"violet"),
               (height-1.247,2.034,"alloy"),(height-.264,2.03,"sterling"),(height,1.684,"bronze"),
               (height+.373,1.423,"tungsten"),(height+.448,1.168,"lead")],10,caps=True)
            top=root+Y*height
            p.beam(hub,top-Y*1.974,1.21,.972,"alloy",Z,.174,False)
            for x in [-1,1]:
                b=root+X*.862*x+Z*1.43
                p.beam(b+Y*8.803,b+Y*(height-1.582),.316,.461,"sterling")
                p.beam(b+Y*9.078+Z*.233,b+Y*(height-1.724)+Z*.233,
                       .131,.125,"quartz",caps=False)
            if j:
                tip=top+Y*(4.793 if j==1 else 2.669)
                p.cone(top,tip,.753,.113,"nickel",8)
                p.rod(tip-Y*.683,tip+Y*.583,.126,"frost",8)
        # Support the existing four thin spires without widening their base.
        for z in ([-152.,-160.,-168.] if s>0 else [-160.]):
            a=V((s*10.4,0.,z))
            p.spun(a,[(3.412,.517,"royal"),(3.563,.827,"alloy"),
                      (3.963,.886,"sterling"),(4.079,.651,"plum"),(5.88,.643,"lead"),
                      (6.013,.821,"nickel"),(6.219,.781,"copper"),(6.381,.496,"solar")],10)
            for j in range(5):
                d=arc(tau*j/5,X,-Z)
                p.plate(a+Y*4.969+d*.662,.188,1.394,"lilac" if j else "tungsten",Y.cross(d))
        for j in range(2):
            a=V((s*16.36,7.663,-154.664-j*11.008))
            p.box(a-Y*4.146,(3.816,9.309,4.774),"lead",.459)
            p.box(a+Y*.422,(4.331,.819,5.129),"alloy",.207)
            p.rod(a+Y*.632,a+Y*6.032,.513,"nickel",10)
            p.rod(a+Y*3.845,a+Y*4.153,1.183,"violet",12)
            for k in [-1,1]:
                q=a+Z*k*1.879
                p.beam(q+Y*.518,q+Y*3.946-Z*k*1.657,.243,.257,"bronze",X)
        p.rod(V((s*16.36,13.615,-154.664)),V((s*16.36,13.615,-165.672)),.286,"solar",8)
    # A collar and ceramic crown for the original blue-lit end beacon.
    a=V((0.,8.,-176.))
    p.spun(a,[(-1.218,1.173,"alloy"),(-1.137,1.49,"nickel"),(-.449,1.437,"lead"),
              (-.363,1.606,"brass"),(.278,1.614,"royal"),(.363,1.282,"sterling")],16)
    for t in steps(6)[:-1]:
        q=a+arc(t,X,-Z)*1.448
        p.box(q,(.257,1.76,.247),"alloy",.041)
        p.rod(q+Y*.801,q+Y*1.323,.131,"frost",7)
    p=Part("Rift","Lunar • long-distance exchange and collection box")
    # Outbound, over the left shoulder at the satellite array.
    u,n=-Z,X
    q=V((-13.371,4.541,-125.836))
    p.box(q-X*2.684-Y*.714,(9.924,8.587,5.217),"alloy",.413,u)
    p.raised(q,(9.751,7.521,.531),"lead",.327,u,Y,"nickel")
    p.plate(q+n*.286,9.114,6.728,"carbon",u,Y,.273)
    board(p,q+n*.413+Y*1.673,7.819,2.191,20,u,Y,"nickel")
    for i in [-1,0,1]:
        a=q+u*3.165*i-Y*1.279+n*.367
        p.raised(a,(2.604,3.094,.217),"violet",.124,u,Y,"alloy")
        p.plate(a+n*.119,2.293,2.678,"solar",u,Y,.217)
        # Three waveforms are etched into each repeater face.
        for j in range(3):
            b=a+n*.143+Y*(j-1)*.789
            p.panel([b+u*x+Y*y for x,y in
                     [(-1.035,-.337),(1.035,-.337),(1.035,.337),(-1.035,.337)]],
                    "scope",coords=[(0,0),(1,0),(1,1),(0,1)])
    for s in [-1,1]:
        a=q+u*s*3.851-X*.79
        p.rod(a+Y*3.454,a+Y*6.187,.124,"lead",8)
        p.rod(a+Y*5.911,a+Y*6.493,.174,"quartz",8)


def lunar_extension():
    eclipse()
    sifter()
    pressure_link()
    capsule()


def tide_wheel():
    """The final pier looks out over a tidal generating station."""
    c=V((-.841,10.923,-166.552))
    g=Part("Turbine","Ventura • overshot wheel and plank buckets",c)
    # Two open steel tyres, bridged by sixteen timber paddles. The enamel
    # vanes share a central pivot. Everything else is part of the pier.
    for s in [-1,1]:
        q=c+Z*.998*s
        g.spun(q,[(-.144,5.827,"tide"),(-.151,6.467,"teal"),(.104,6.473,"bronze"),
                  (.156,5.82,"surf"),(-.144,5.827,"roof")],32,X,Y)
        if s==1:
            g.band(q+Z*.193,6.184,6.348,"bulb",32)
    for j in range(16):
        t=(j+.11)*tau/16
        d=arc(t,X,Y)
        k=Z.cross(d)
        a=c+d*6.437
        # The basket is slightly cupped. Taper its trailing edge.
        profile=[(-.381,-.239),(.398,-.11),(.722,.463),(.638,1.057),
                 (.364,1.011),(.512,.461),(.251,.127),(-.417,-.018)]
        g.extrude([a+k*x+d*y-Z*1.391 for x,y in profile],Z*2.814,
                  "brass" if j%4 else "sterling")
        q=c+d*6.066
        g.disc(q+Z*1.203,.247,"tide",9)
        g.disc(q+Z*1.213,.136,"lamp" if j%4 else "tungsten",8)
        if j%2==0:
            g.beam(c+d*1.013,c+d*6.493,.547,1.318,"teal",Z,.131,False)
            g.beam(c+d*1.295+Z*.683,c+d*5.97+Z*.683,.251,.132,"sterling",Z,caps=False)
            g.beam(c+d*4.081,c+arc(t+.53,X,Y)*6.127,.248,.546,"bronze",Z,caps=False)
            g.beam(c+d*4.079,c+arc(t-.524,X,Y)*6.124,.244,.573,"bronze",Z,caps=False)
    g.spun(c,[(-1.986,.962,"lead"),(-1.101,1.613,"bronze"),(.899,1.813,"teal"),
              (1.182,1.927,"copper"),(1.242,1.686,"tide"),(1.772,1.387,"brass")],
           20,X,Y,True)
    g.disc(c+Z*1.804,1.217,"tide",20)
    g.band(c+Z*1.819,.677,1.101,"surf",20)
    for j in range(6):
        d=arc(j*tau/6,X,Y)
        g.disc(c+Z*1.832+d*.884,.161,"window",9)
    g.disc(c+Z*1.844,.546,"brass",14)
    # Supports register behind the rotating assembly, leaving sky visible
    # through the wheel and the gap below the canopy.
    p=Part("Tideworks","Ventura • tide-house catwalk and cable towers")
    a=c-Z*3.671
    p.rod(a-Z*2.914,c-Z*1.129,1.213,"lead",20)
    p.box(a,(4.352,4.118,3.007),"tide",.467)
    for s in [-1,1]:
        foot=a-Y*12.353+X*7.431*s
        p.beam(foot,a,1.232,1.184,"surf",Z,.196)
        p.beam(a,a+X*11.414*s,.793,.717,"tide",Z,caps=False)
        p.beam(foot+Y*4.096,a-X*1.914*s,.307,.698,"brass",Z,caps=False)
        p.beam(foot+Y*6.472,foot+Y*12.26,.447,.33,"bronze",Z)
        # A braced pair of marine legs rises on each side of the sluice.
        base=V((c.x+s*11.143,-3.,c.z))
        for k in [-1,1]:
            q=base+Z*3.207*k
            p.spun(q,[(0,1.082,"roof"),(4.231,1.149,"navy"),(4.687,1.134,"tide"),
                      (5.11,1.257,"brass"),(5.312,.778,"bronze"),
                      (22.13,.611,"teal")],8,caps=False)
            p.rod(q+Y*18.826,q+Y*20.17,.801,"bronze",8)
            for x in range(4):
                b=q+Y*(5.317+x*3.631)
                p.beam(b,b+Y*3.61-Z*k*6.401,.319,.356,"plank",X,caps=False)
                if k==1:
                    p.beam(b,b-Z*6.373,.419,.411,"navy",X,caps=False)
        # A round bay on the pier, with a flared cap, light and flag.
        q=base+Y*11.386
        p.box(q,(5.341,6.476,7.919),"teal",.622)
        p.box(q+Y*2.693,(5.498,.508,8.152),"brass",.213)
        p.box(q+Y*3.319,(6.277,.841,8.973),"surf",.233)
        for j in range(3):
            b=q+X*1.481*(j-1)+Z*4.003
            p.plate(b,1.391,3.969,"tide",X,Y,.197)
            for k in [-1,1]:
                p.plate(b+Z*.012+Y*.979*k,1.126,1.707,
                        "ember" if j and k<0 else "window",X,Y,.117)
        p.box(base+Y*21.909,(4.742,.651,9.407),"surf",.217)
        p.box(base+Y*22.452,(3.939,.437,8.71),"roof",.113)
        q=base+Y*22.614+Z*2.312
        p.rod(q,q+Y*4.918,.167,"bronze",8)
        p.rod(q+Y*4.531,q+Y*5.097,.247,"lamp",8)
        pennant(p,q+Y*4.46,X*3.676,1.321,"saffron" if s>0 else "cloth")
        # Outboard tidal housings and their return conduits.
        a2=base+X*5.671*s
        p.spun(a2,[(0,2.081,"tide"),(7.143,2.026,"teal"),(7.56,2.363,"brass"),
                   (7.841,2.236,"bronze"),(8.267,1.818,"roof"),(13.529,1.817,"coral"),
                   (13.916,2.109,"shell"),(14.383,2.087,"brass"),
                   (15.312,.956,"roof")],12,caps=True)
        p.rod(a2+Y*7.153,a2+Y*14.462,.497,"lead",8)
        p.rod(a2+Y*5.416,base+Y*5.416,.42,"copper",8)
        q=a2+X*s*6.417+Y*4.239
        p.beam(base+Y*4.357,q,.837,.798,"roof")
        p.rod(q-Y*4.941,q+Y*2.178,.462,"tide",8)
        p.rod(q+Y*1.908,q+Y*2.577,.462,"tungsten",8)
        p.rod(q+Y*.626,base+Y*22.27,.127,"bronze",7)
    a=c+Y*9.451+Z*.324
    p.box(a,(22.664,2.932,1.484),"teal",.373)
    p.box(a+Y*1.482,(22.917,.317,1.928),"surf",.133)
    p.box(a-Y*1.362,(22.537,.382,1.821),"bronze",.109)
    board(p,a+Z*.768,12.253,2.61,22,X,Y,"gold",.246)
    for s in [-1,1]:
        q=a+X*8.137*s+Z*.764
        p.disc(q,1.278,"brass",14)
        p.disc(q+Z*.023,1.149,"tide",14)
        brass_paw(p,q+Z*.041,1.804)
        for i in [-1,1]:
            b=a+X*11.071*s+Z*.481*i-Y*2.696
            p.beam(b,b-X*s*2.056+Y*2.696,.247,.212,"bronze",Z)
    # A flood gate behind the deck edge. Its flat roof is below eye height.
    a=c-Y*10.331-Z*.534
    p.box(a,(31.927,1.741,7.022),"teal",.509)
    p.box(a+Y*.795,(32.341,.548,7.322),"tide",.133)
    for j in range(14):
        b=a+X*(j-6.5)*2.173+Z*3.649
        p.rod(b-Y*2.37,b+Y*1.859,.272,"bronze",7)
        p.rod(b+Y*1.776,b+Y*2.056,.296,"lamp" if j%4 else "surfwhite",7)
        if j<13:
            p.beam(b+Y*1.523,b+Y*1.523+X*2.173,.127,.138,"nickel",caps=False)


def loading_crane():
    """Real pivot, collars and sheaves around the existing offshore jib."""
    p=Part("Tideworks","Ventura • wharf crane and capstan")
    c=V((7.,0.,-136.))
    u=V((.978,0.,.208)).normalized()
    n=u.cross(Y)
    # The original mast begins one metre off the deck. Continue its support
    # directly down to the floor and taper the narrow protective collar.
    p.spun(c,[(0,.584,"lead"),(.173,.576,"tide"),(.271,.47,"brass"),
              (1.284,.444,"navy"),(1.491,.514,"teal"),(1.623,.502,"bronze"),
              (1.784,.292,"lead")],10)
    p.spun(c,[(3.122,.283,"lead"),(3.193,.483,"teal"),(3.472,.463,"bronze"),
              (3.561,.359,"tide"),(7.621,.364,"surf"),(7.802,.47,"bronze"),
              (8.071,.526,"brass"),(8.319,.853,"teal"),(8.628,.862,"tide"),
              (8.726,.415,"gold")],12)
    # Short grated platform and operator's bay, entirely above head height.
    a=c+Y*8.811
    p.box(a,(4.576,.312,2.872),"lead",.13,u)
    p.box(a+Y*.147,(4.727,.093,2.996),"tide",.031,u)
    q=a+u*.959+Y*1.147+n*.131
    p.box(q,(1.649,1.927,2.469),"citron",.221,u)
    p.box(q+Y*.123,(1.747,1.027,2.573),"night",.21,u)
    p.box(q+Y*.983,(1.821,.159,2.711),"coral",.062,u)
    for s in [-1,1]:
        b=q+n*1.306*s
        p.plate(b+Y*.174,1.427,.793,"glass",u*s,Y,.096)
        p.plate(b+Y*.414+n*.013*s,1.314,.157,"window",u*s)
        b=a-u*1.767+n*1.366*s
        p.rod(b,b+Y*.936,.063,"bronze",6)
        p.beam(b+Y*.873,b+Y*.873+u*1.671,.07,.073,"brass")
    # Follow the authored, slightly skewed wooden boom exactly.
    end=V((-2.067,10.,-136.992))
    heel=V((7.267,10.,-135.009))
    summit=c+Y*13.566
    p.rod(c+Y*10.532,summit,.241,"lead",10)
    p.rod(summit-Y*.781,summit,.309,"bronze",8)
    p.rod(summit,summit+Y*.353,.207,"lamp",8)
    for k in [-1,1]:
        p.rod(end+n*.291*k,summit+n*.163*k,.047,"roof",6)
        p.rod(summit+n*.222*k,heel+u*1.69+n*.879*k,.05,"bronze",6)
        p.beam(end+n*.313*k,heel+n*.313*k,.137,.473,"tide",Y,.049)
    for i in range(12):
        q=end.lerp(heel,(i+.12)/12)
        p.beam(q-Y*.271,q+Y*.267,.163,.817,"brass" if i%3 else "shell",n)
    for i in range(2):
        a=end+u*i*.814
        p.rod(a-n*.413,a+n*.413,.371,"teal",12)
        p.disc(a+n*.426,.269,"bronze",10,u)
        p.disc(a+n*.456,.151,"gold",9,u)
        p.rod(a-Y*.166,a-Y*2.301,.036,"iron",6)
    q=end-Y*2.437+u*.416
    p.box(q,(1.197,.663,.681),"citron",.139,u)
    p.plate(q+n*.359,.913,.228,"teal",u,Y,.049)
    p.disc(q+n*.372,.094,"lamp",8,u)
    # Return line comes around a lower purchase. The unloaded loop hangs
    # safely above the console and the centre of the boss floor stays open.
    p.wire([q+Y*y+u*x for x,y in [(-.134,-.23),(-.21,-.474),(-.119,-.729),
            (.089,-.76),(.224,-.559),(.166,-.286)]],.082,"bronze",7)
    # Port authority signal and rooftop bridle on the other bank.
    a=V((-10.4,5.651,-135.))
    board(p,a+Y*1.043+Z*3.123,4.731,1.429,23,X,Y,"bronze")
    for s in [-1,1]:
        q=a+X*1.918*s+Z*2.97
        p.beam(q,q+Y*1.937,.142,.173,"roof")
        p.beam(q+Y*1.707,q-Z*2.197,.117,.129,"bronze",X)
    q=a-X*.39-Y*.279-Z*.897
    p.spun(q,[(0,.989,"teal"),(.485,.997,"lead"),(.563,.757,"brass"),
              (1.467,.729,"tide"),(1.633,.648,"surf"),(1.728,.419,"roof")],10,caps=True)
    p.rod(q+Y*1.634,q+Y*5.634,.107,"bronze",7)
    for i in range(3):
        b=q+Y*(4.889-i*.569)
        p.beam(b-Z*(.92+.137*i),b+Z*(.92+.137*i),.109,.086,"tide")
    p.rod(q+Y*5.438,q+Y*5.896,.133,"tungsten",8)


def pier_walk():
    """Hold the two free-standing shade roofs out from the seaward rail."""
    p=Part("Tideworks","Ventura • shell pavilion and catenary walk")
    for i,z in enumerate([-87.,-101.]):
        tower=V((14.173,0.,z))
        for k in [-1,1]:
            a=tower+Z*1.773*k
            p.rod(a-Y*2.974,a+Y*6.14,.193,"tide",8)
            p.rod(a+Y*5.873,a+Y*6.268,.221,"brass",8)
            p.rod(a+Y*6.135,a+Y*6.611,.133,"lamp",8)
            b=a-X*5.882+Y*3.849
            p.beam(b,a+Y*3.821,.204,.263,"teal",Y)
            p.beam(a+Y*6.124,b,.133,.161,"bronze",Z)
            p.beam(a+Y*1.512,b+X*3.517,.187,.171,"roof",Z)
        for k in [-1,1]:
            q=V((10.*k+(.489 if k>0 else 0.),4.534,z+2.215))
            board(p,q,3.803,1.238,[[21,14],[15,13]][i][int(k>0)],X,Y,"gold")
            for s in [-1,1]:
                a=q+X*1.468*s-Z*.136
                p.beam(a-Y*.838,a+Y*.817,.123,.148,"teal")
                p.beam(a+Y*.721,a-Y*.773-Z*1.223,.098,.112,"bronze",X)
            p.box(q+Y*.648,(4.117,.147,.606),"surf",.051)
            # Paper scallops fall from the front of each striped roof.
            for j in range(7):
                b=q+X*(j-3)*.581+Z*.311-Y*.859
                p.plate(b,.572,.331,"shell" if j%2 else ("coral" if k>0 else "surf"),X,Y,.107)
    a=V((-14.191,9.087,-96.21))
    b=V((14.191,9.087,-96.21))
    for q in [a,b]:
        p.rod(q-Y*12.017,q+Y*.786,.152,"tide",7)
        p.rod(q+Y*.631,q+Y*1.089,.209,"lamp",7)
        p.rod(q-Y*8.773+Z*5.,q,.071,"bronze",6)
    swag(p,a,b,1.766,21,True)


def coastal_extension():
    pier_walk()
    loading_crane()
    tide_wheel()
