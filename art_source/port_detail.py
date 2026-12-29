"""East port set dressing. Rebuild using the Blender environment for port.py.
World axes, metres. Positive yaw goes from +X to +Z, as in port.block.
"""
import json
import random
import sys
from math import pi, tau, sin, cos, hypot
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from port import (box, block, blocks, run, lathe, loft, rect, rod, stem, finish, sprig,
                  ink, steel, blue, teal, jade, cream, white, sand, red, amber, brass,
                  orange, rubber, wine, wood, oak, walnut, glass, out, export, root)
from harbor_details import box as rounded, face, ring

rng = random.Random(833)
ivory, slate, rust, citron = 'f5ddb3', '304454', 'a94528', 'f4ad24'
fern, leaf, pink = '166057', '579044', 'db4474'
placements = {}
bulbs = []


def place(name, x, z, a=0, y=.18, scale=1):
    placements.setdefault(name, []).append([round(v, 4) for v in (x, y, z, a, scale)])


def cable(p, q, sag=.56, flags=False):
    a,b,c = p
    u,v,w = q
    n = max(4,round(hypot(a-u,c-w)/(.56 if flags else .9)))
    def pt(t):
        return (a+(u-a)*t,b+(v-b)*t-sag*4*t*(1-t),c+(w-c)*t)
    stem([pt(i/n) for i in range(n+1)], .016, ink, 5)
    for i in range(n):
        x,y,z = pt((i+.5)/n)
        if flags:
            rim = [pt((i+.1)/n), pt((i+.9)/n), (x+.06,y-.52,z+.063)]
            loft([rim, [(l+.009,h,k+.011) for l,h,k in rim]], (teal,white,orange,citron,red)[i%5])
        else:
            lathe(x,z,[(y-.15,.061),(y-.10,.055),(y-.09,.023),(y,.018)],ink,6)
            bulbs.append((x,y-.23,z))


def ring_xy(x,y,z,r,depth,c):
    for i in range(24):
        def point(j):
            return (x+r*cos(j*tau/24),y+r*sin(j*tau/24),z)
        rod(point(i),point(i+1),depth,white if i%6 in (0,1) else c,6)


def planter():
    # A single shared mesh for all timber troughs. Blossoms point above the rim.
    loft([rect(0,h,0,w,d,.07) for h,w,d in [(0,.89,.28),(.1,.93,.32),
          (.51,.96,.35),(.61,1,.385),(.62,.92,.31)]],[ink,wood,teal,walnut])
    for u in [-.84,0,.84]:
        box(u,.32,0,.062,.44,.71,oak)
    for j in range(6):
        sprig(-.79+j*.311,.6,rng.uniform(-.089,.09),rng.uniform(.45,.85),j%2==1)
    finish("BloomBox")


def hedge(x,z,a=0,scale=1):
    place("BloomBox",x,z,a,scale=scale)
    block(x,z,2*scale,.77*scale,.86*scale,a)


def forklift():
    # A compact counterbalanced lift. The tines run toward +X.
    loft([rect(-.12,y,0,w,d,.16) for y,w,d in [(.16,1.14,.54),(.29,1.19,.61),
          (.64,1.19,.61),(.66,1.17,.6)]],[ink,citron,steel])
    loft([rect(-.83,y,0,w,d,.18) for y,w,d in [(.38,.5,.63),(.69,.53,.635),
          (.97,.48,.62),(1.11,.44,.54)]],[citron,orange,citron])
    for s in [-1,1]:
        for x,r in [(-.83,.295),(.76,.38)]:
            for rad,z,c in [(r,.687,rubber),(.62*r,.703,slate),(.5*r,.718,amber),(.26*r,.73,ink)]:
                rod((x,r,.414*s),(x,r,s*z),rad,c,14)
            box(x,r*2+.055,.531*s,r*2+.16,.069,.355,citron)
        box(.027,.43,.614*s,.62,.201,.042,ink)
        box(.027,.335,.651*s,.665,.052,.118,steel)
        rod((-.52,.92,.478*s),(-.51,2.12,.508*s),.056,ink,7)
        rod((.84,.69,.473*s),(.56,2.12,.508*s),.054,slate,7)
        box(.57,2.02,.4*s,.187,.118,.171,ink)
        box(.675,2.02,.4*s,.021,.084,.151,white)
        # Nested mast channels, hydraulic rams and bent forks.
        box(1.07,1.19,.406*s,.164,2.36,.106,ink)
        box(1.152,1.11,.313*s,.083,2.16,.085,steel)
        rod((1.044,.24,s*.197),(1.044,1.99,s*.197),.049,slate,7)
        rod((1.044,1.78,s*.197),(1.044,2.27,s*.197),.036,white,7)
        box(1.277,.42,.37*s,.083,.716,.112,steel)
        box(1.876,.093,.37*s,1.23,.055,.123,steel)
        box(-.859,.84,.63*s,.49,.21,.028,cream)
        for i in [-1,0,1]:
            box(-.859+i*.116,.84,.648*s,.037,.145,.018,slate)
    for y in [.32,.85,2.31]:
        box(1.12,y,0,.148,.114,1.01,slate)
    for i in range(7):
        box(1.224,.683,(i-3)*.151,.044,.93,.029,ink)
    box(1.22,1.18,0,.076,.088,1.04,ink)
    rounded(.01,2.148,0,1.32,.124,1.22,citron,.093)
    for i in range(4):
        box(.037,2.222,.229*i-.35,.87,.03,.1,slate)
    lathe(-.45,.4,[(2.21,.097),(2.28,.093),(2.405,.072)],[ink,orange],9)
    rounded(-.243,.989,0,.52,.132,.63,rubber,.05)
    rounded(-.485,1.191,0,.116,.55,.59,ink,.048)
    rod((.61,.71,0),(.352,1.304,0),.045,steel)
    rod((.365,1.278,0),(.335,1.34,0),.188,ink,12)
    rod((-.93,1.211,-.44),(-.93,1.211,.44),.189,'cdd1c8',12)
    for i in [-1,1]:
        rod((-.93,1.211,i*.24),(-.93,1.211,i*.29),.2,steel,12)
        box(-1.293,.663,i*.388,.067,.136,.153,red)
    finish("Lift")


def parked_lift(x,z,a):
    place("Lift",x,z,a,y=.201)
    block(x+.565*cos(a),z+.565*sin(a),3.86,1.47,2.55,a)


def load():
    # Fork pockets, alternating cartons, parcel tape and dispatch labels.
    for z in (-.53,0,.53):
        box(0,.081,z,1.18,.136,.11,walnut)
    for j in range(6):
        box((j-2.5)*.201,.173,0,.179,.064,1.19,wood)
    for i in range(2):
        for j in range(2):
            for k in range(2 if i+j else 1):
                x,z,y = (i-.5)*.568,(j-.5)*.571,.449+k*.481
                box(x,y,z,.558,.47,.561,(sand,'c88645','c49867')[(i+j+k)%3])
                box(x,y,z,.092,.472,.565,ivory)
                box(x-.281,y+.041,z,.006,.104,.178,white)
                box(x-.287,y+.049,z,.006,.052,.119,ink)
    finish("DispatchLoad")


def stack(x,z,a=0):
    place("DispatchLoad",x,z,a,y=.199)
    block(x,z,1.22,1.22,1.37,a)


def yard():
    # Working awning above the three original lots. Its west face is open along
    # the bid aisle. Posts land behind the hazard line and between doors.
    for x in [105.65,110.37,116.0]:
        for z in [-7.82,9.82]:
            box(x,2.75,z,.174,5.07,.21,steel)
            box(x,.84,z,.379,1.29,.39,ink)
            for h in (.65,1.11,4.62):
                box(x,h,z,.388,.154,.406,amber)
            rod((x,3.37,z),(x,5.1,z+1.73*(1 if z<0 else -1)),.12,teal,6)
            block(x,z,.42,.432,5.5)
        box(x,5.02,1,.21,.22,18.86,ink)
        for s in [-1,1]:
            rod((x,7.04,1),(x,5.09,1+s*9.55),.128,ink,6)
            for j in range(5):
                z=1+s*j*1.8
                rod((x,5,z),(x,6.98-j*.365,z),.052,cream,5)
                rod((x,6.98-j*.365,z),(x,5.02,z+1.8*s),.052,brass,5)
    for s in [-1,1]:
        # Paired skylight bands with standing seams and exposed purlins.
        for j in range(21):
            x=104.35+j*.572
            w=.564
            for a,b in [(0,2.47),(2.47,3.95),(3.95,9.68)]:
                c=glass if a==2.47 and 1<j<19 else (rust if j%3 else red)
                loft([[(x+u,7.235-.207*t+h,1+s*t) for u,h in [(0,0),(w,0),(w,-.101),(0,-.101)]]
                      for t in (a,b)], c)
            rod((x,7.237,1),(x,5.23,1+s*9.68),.032,wine,5)
        for u in (2.42,3.96,6.78,9.53):
            box(110.35,7.06-.207*u,1+s*u,12.1,.152,.127,steel)
        box(110.33,5.133,1+s*9.672,12.26,.325,.194,teal)
        box(110.33,5.161,1+s*9.781,12.28,.088,.038,cream)
        rod((104.316,7.206,1),(104.316,5.204,1+s*9.77),.113,cream,7)
    box(110.36,7.259,1,12.25,.161,.317,wine)
    # Freight emblem with three visible faces of a crate.
    for r,x,c in [(1.02,104.241,teal),(.923,104.199,amber),(.846,104.146,ink)]:
        rod((104.42,6.01,1),(x,6.01,1),r,c,24)
    rim=[(104.115,6.01+.654*cos(i*pi/3),1+.654*sin(i*pi/3)) for i in range(7)]
    stem(rim,.051,cream,6)
    for pt in rim[1::2]:
        rod((104.115,6.01,1),pt,.05,amber,6)
    # Elevated service gallery at the back, with clerestory, louvres and pipes.
    for j in range(9):
        z=-7+j*2
        box(116.59,2.66,z,.55,4.92,1.984,teal)
        box(116.28,.716,z,.175,1.031,1.989,slate)
        box(116.23,3.876,z,.182,1.413,1.89,ink)
        for k in [-1,1]:
            box(116.124,3.878,z+k*.452,.065,1.26,.839,glass)
        box(116.06,3.17,z,.45,.129,2,brass)
        box(116.371,2,z+.933,.17,2.183,.093,jade)
    block(116.59,1,.72,18.14,5.32)
    for y in [1.3,1.53,2.87]:
        rod((116.15,y,-8.04),(116.15,y,10.04),.067,steel,7)
    for z in (-2,4):
        box(110.36,4.762,z,9.62,.063,.088,steel)
        for x in (106.34,110.34,114.34):
            lathe(x,z,[(4.14,.32),(4.21,.34),(4.43,.097),(4.77,.026)],[cream,teal,ink],10)
            bulbs.append((x,4.127,z))
    finish("LoadingHall")
    parked_lift(96.4,-1.36,.33)
    parked_lift(120.66,-30.85,2.62)
    stack(99.5,-.31,.32)
    stack(95.91,-4.69)
    stack(109.21,9.81)
    stack(112.065,9.81)
    stack(73.8,8.17)
    stack(73.83,9.5,.08)
    stack(121.20,22.93,-.11)
    stack(122.64,22.74)
    # Queue rail and cart parking paint; keep a through route to lot 02.
    for x in [100.16,102.48,104.78]:
        for z in (-5.19,-3.68,-2.17):
            lathe(x,z,[(.197,.162),(.264,.166),(.32,.055),(1.09,.047),(1.13,.086),(1.22,.077)],
                  [ink,brass,steel,teal,brass],8)
        for v in (-4.43,-2.928):
            box(x,1.017,v,.028,.091,1.51,red)
        block(x,-3.68,.23,3.12,1.27)
    for x in [94,99.21,102.07]:
        for i in range(5):
            box(x,.205,-1.36+i*.635,.14,.012,.397,ivory)
    for x in [91.59,105.57]:
        for z in (-7.89,10.03):
            if x<100:
                box(x,2.46,z,.154,4.55,.153,teal)
                block(x,z,.213,.219,4.9)
                lathe(x,z,[(4.69,.148),(4.86,.154),(5,.036)],brass,8)
    for z in (-7.89,10.03):
        cable((91.59,4.68,z),(105.57,4.68,z),.94,True)
    cable((91.59,4.64,-7.89),(91.59,4.64,10.03),1.01,True)
    finish("BidLanes")


def ferry():
    # A sea-blue ticket hut, recessed counter, fanlight and copper hip roof.
    x,z = 99.79,-33.04
    for h,w,b,d,c in [(.38,3.12,.396,2.94,slate),(.889,2.98,1.047,2.81,blue),
                      (1.371,3.14,.13,2.94,cream),(2.24,2.83,1.61,2.72,glass),
                      (3.16,3.04,.36,2.865,teal),(3.398,3.44,.146,3.26,amber)]:
        rounded(x,h,z,w,b,d,c,.058)
    block(x,z,3.18,3.11,4.58)
    for s in [-1,1]:
        for i in range(-4,5):
            box(x+i*.334,.945,z+s*1.41,.057,.702,.083,teal)
            box(x+1.491*s,.945,z+i*.31,.077,.702,.062,teal)
        for j in range(-2,3):
            box(x+j*.726,2.20,z+s*1.36,.081,1.669,.118,ivory)
            box(x+1.435*s,2.20,z+j*.669,.097,1.669,.077,ivory)
        box(x,2.749,z+1.41*s,2.95,.071,.072,cream)
        box(x+1.491*s,2.749,z,.046,.071,2.73,cream)
        box(x,1.401,z+s*1.579,3.158,.116,.405,oak)
    for j in range(4):
        u=x-.836+j*.518
        box(u,3.126,z+1.453,.387,.176,.052,cream)
    # Service window, brass speaking grille and ticket books.
    box(x,1.97,z+1.425,1.323,1.062,.124,ink)
    box(x,1.521,z+1.633,.615,.11,.189,red)
    box(x,1.586,z+1.633,.58,.05,.181,cream)
    for j in range(4):
        box(x+.394,1.906+j*.075,z+1.503,.243,.028,.069,brass)
    loft([rect(x,y,z,w,d,.065) for y,w,d in [(3.42,1.837,1.738),(3.57,1.837,1.738),
          (4.41,.585,.48),(4.49,.578,.48)]],[ink,teal,brass])
    for i in [-1,1]:
        for j in [-1,1]:
            rod((x+i*1.793,3.568,z+j*1.72),(x+i*.562,4.442,z+j*.455),.055,brass,6)
    lathe(x,z,[(4.406,.128),(5.716,.044)],steel,8)
    loft([[(x,5.635,w),(x+.93,5.332,w+.128),(x,5.083,w)] for w in [z,z-.029]],red)
    for k in range(9):
        u=x+(k-4)*.382
        c=red if k%2 else cream
        loft([[(u+i,h,v) for i,h in [(-.192,y),(.192,y),(.192,y+.05),(-.192,y+.05)]]
              for v,y in [(z+1.48,3.01),(z+2.241,2.756)]],c)
        rounded(u,2.682,z+2.24,.382,.212,.073,c,.034)
    # The ferry crest frames the view of the water. Rescue rings and signal pennants.
    for side in [-1,1]:
        u=103+3.84*side
        for v in (-39.2,-44.3):
            box(u,.791,v,.392,1.19,.389,teal)
            box(u,1.333,v,.436,.118,.439,brass)
            rod((u,2.328,v),(u-side*1.36,3.693,v),.091,ivory,7)
            lathe(u,v,[(3.84,.136),(4.41,.13),(4.56,.045)],[teal,amber],9)
        ring_xy(u,1.901,-39.028,.423,.097,orange)
        box(u,1.26,-39.021,.359,.116,.312,ink)
        cable((u,4.378,-39.2),(u,4.378,-44.3),.475,True)
    for h in (3.559,3.857):
        box(103,h,-38.496,8.46,.067,.108,brass)
    for j in range(17):
        box(99+j*.5,3.409,-38.644,.438,.256,.124,cream if j%2 else teal)
    for r,v,c in [(.841,-38.37,teal),(.739,-38.33,brass),(.663,-38.279,ink)]:
        rod((103,3.722,-38.68),(103,3.722,v),r,c,24)
    # White ferry pictogram above waves.
    loft([[(103+s*w,h,v) for s,v in [(-1,-38.23),(1,-38.23),(1,-38.168),(-1,-38.168)]]
          for h,w in [(3.485,.291),(3.723,.49)]],cream)
    box(103,3.851,-38.208,.63,.212,.065,cream)
    box(103,4.036,-38.219,.367,.199,.056,orange)
    for j in (-1,0,1):
        box(103+j*.177,3.86,-38.162,.104,.099,.041,teal)
    stem([(102.6+.08*j,3.374+.029*cos(j*1.22),-38.21) for j in range(11)],.023,blue,6)
    cable((99.139,3.551,-44.98),(106.844,3.551,-44.98),.55)
    # Two low dock carts facing the arriving passengers.
    for x,z in [(105.64,-36.99),(100.549,-42.82)]:
        for s in (-1,1):
            for j in (-1,1):
                rod((x+s*.562,.348,z+j*.273),(x+s*.562,.348,z+j*.431),.147,ink,10)
            rod((x+.733,.432,z+s*.367),(x+.733,1.219,z+s*.367),.041,steel,7)
        rod((x+.733,1.219,z-.38),(x+.733,1.219,z+.38),.047,oak,7)
        rounded(x,.487,z,1.68,.147,.864,amber)
        for i,c in enumerate([wine,teal,wood]):
            u=x-.523+i*.493
            h=(.68,.812,.562)[i]
            rounded(u,.582+h/2,z,.446,h,.699,c,.069)
            for j in [-1,1]:
                rounded(u,.582+h/2,z+j*.224,.462,h+.035,.063,brass)
            rounded(u,.636+h,z,.089,.101,.261,walnut)
        block(x,z,1.719,.891,1.502)
    hedge(100.1,-30.166)
    hedge(106.119,-28.48,.21)
    finish("FerryStation")


def flowering_branch(x,y,z,width,depth):
    # Loose sprays of bracts on a shadowed core, built once for all spans.
    for i in range(15):
        a=i*2.4
        u=x+width*cos(a)*rng.uniform(.27,.96)
        v=z+depth*sin(a)*rng.uniform(.18,.9)
        h=y+rng.uniform(-.21,.245)
        lathe(u,v,[(h-.192,.146),(h,.34),(h+.18,.17)],
              rng.choice(['195838','458434','78a53d',fern]),6)
        for j in range(3):
            k=a+j*2.4
            b=u+.237*cos(k)
            d=v+.24*sin(k)
            f=h+.102+rng.uniform(-.08,.155)
            lathe(b,d,[(f-.115,.043),(f,.135),(f+.086,.066)],
                  rng.choice([pink,'c93b6b','ff917f','eb6d89','9c365f']),5)
    for i in range(4):
        u=x+rng.uniform(-.57,.61)
        for j in range(i+2):
            v=z+depth+.072*sin(i+j)
            h=y-j*.132-.08
            lathe(u+.056*cos(i+j),v,[(h-.12,.028),(h,.135),(h+.098,.089)],
                  rng.choice([pink,leaf,fern]),5)


def promenade():
    flowering_branch(0,0,0,.84,.261)
    finish("Bougainvillea")
    # An open garden room beside the walk, facing the bay.
    for x in [98.64,101.72,104.8,107.88]:
        for z in (24.175,28.47):
            if x==101.72 and z<25:
                continue
            box(x,1.924,z,.19,3.49,.218,oak)
            block(x,z,.312,.322,3.76)
            box(x,.579,z,.317,.787,.33,teal)
            for y in (.846,3.239):
                box(x,y,z,.334,.099,.349,brass)
            for s in [-1,1]:
                if not ((x<99 and s<0) or (x>107 and s>0)):
                    rod((x,2.442,z),(x+s*.97,3.436,z),.081,wood,6)
            rod((x,2.518,z),(x,3.505,z+(.89 if z<25 else -.89)),.071,oak,6)
        box(x,3.47,26.31,.195,.263,5.211,oak)
    for z in (24.16,28.482):
        box(103.26,3.514,z,10.127,.263,.221,wood)
        box(103.26,3.634,z,10.231,.071,.254,amber)
        for j in range(7):
            if j in ([3] if z>25 else [2,4]):
                continue
            place("Bougainvillea",98.932+j*1.41,z,pi if z<25 else 0,3.785,rng.uniform(.89,1.23))
        cable((98.64,3.311,z),(103.26,3.367,z),.51)
        cable((103.26,3.367,z),(107.88,3.311,z),.51)
    for i in range(21):
        box(98.184+i*.51,3.759,26.325,.128,.162,5.547,wood if i%3 else oak)
    for x in (98.54,107.807):
        for j in range(3):
            place("Bougainvillea",x,24.895+j*1.506,pi/2,3.891,.945)
    # High-slung shade cloth over the second pair of café tables.
    for s in [-1,1]:
        loft([[(x,3.677-.373*sin(j*pi/10)+dy,z)
               for z,dy in [(24.31,0),(28.286,0),(28.286,-.039),(24.31,-.039)]]
               for j in range(11) for x in [103.271+s*(.24+j*.424)]],ivory)
    # Tavern benches along the garden's sunlit edge, with copper end caps.
    for x,z in [(105.841,26.11),(102.229,30.39),(110.537,18.29)]:
        for j in range(5):
            box(x,.674,z+(j-2)*.097,2.045,.085,.08,wood)
        for i in range(3):
            box(x,.836+i*.146,z-.241,2.048,.118,.074,oak)
        for s in (-1,1):
            box(x+.754*s,.398,z,.143,.459,.486,teal)
            box(x+.754*s,.852,z-.245,.072,.847,.092,brass)
        block(x,z,2.048,.636,1.2)
    for x,z,a in [(105.91,25.18,0),(103.15,28.42,0),(107.86,27.11,pi/2),
                  (97.53,22.41,.22),(110.51,17.49,-.08),(107.06,18.57,-.09),
                  (110.66,26.942,-.86),(109.88,32.06,-.32),(94.24,29.79,.27),
                  (84.62,14.115,.08),(89.85,15.21,.3),
                  (82.89,7.58,-.1),(88.53,7.681,.33),(126.97,19.197,.34),
                  (69.04,21.431,.1),(71.38,21.466,-.1)]:
        hedge(x,z,a)
    finish("Pergola")


def bistro():
    # Timber tub chairs. Open the backs towards the middle of each table.
    for s in [-1,1]:
        for j in [-1,1]:
            rod((s*.205,0,j*.207),(s*.159,.473,j*.163),.027,oak,7)
        rod((s*.177,.411,.168),(s*.196,.833,.195),.023,teal,7)
    lathe(0,0,[(.414,.253),(.47,.268),(.517,.244)],[walnut,'de7150'],12)
    loft([[(r*sin(a),h,r*cos(a)) for r,h in [(.239,.661),(.282,.661),(.282,.853),(.239,.853)]]
          for a in [j*.282 for j in range(-4,5)]],teal)
    finish("CafeChair")

    for x,z in [(79.59,21),(79.59,25.34),(82.56,25.34)]:
        for j in (-1,1):
            a = (pi if j<0 else 0)+rng.uniform(-.17,.17)
            place("CafeChair",x,z+j*.872,a,y=.23)
            block(x,z+j*.872,.56,.56,1.06,a)
    # Fourth table by the entrance leaves a full passage along the door line.
    place("CafeChair",83.436,21,-pi/2,y=.23)
    block(83.436,21,.56,.56,1.06)
    for i,(x,z) in enumerate([(79.59,21),(79.59,25.34),(82.56,25.34),(82.56,21)]):
        lathe(x-.14,z,[(1.044,.083),(1.181,.115),(1.241,.059)], [teal,cream],9)
        sprig(x-.14,1.229,z,.262,True)
        u=x+.227
        lathe(u,z+.134,[(1.048,.149),(1.069,.163),(1.076,.087),(1.195,.105),(1.212,.085)],
              [brass,white,cream,walnut],14)
        rod((u+.12,1.112,z+.134),(u+.12,1.164,z+.134),.044,cream,8)
        if i%2==0:
            box(x+.09,1.05,z-.315,.365,.012,.174,cream,.27)
    # Staggered boards, threshold mat and wainscoting break up the flat walls.
    for j in range(31):
        z=19.228+j*.251
        box(84.5,.231,z,11.643,.008,.245,rng.choice(['995a38','95593b','a66940','995f3f']))
    for i,(w,d,c) in enumerate([(1.653,1.19,teal),(1.532,1.07,cream),(1.392,.93,jade)]):
        box(81.59,.241+i*.005,19.813,w,.007,d,c)
    for i in range(4):
        z=20+i*2
        box(78.83,2.006,z,.092,2.97,1.88,oak)
        box(78.882,2.101,z,.048,2.041,1.7,teal)
        box(78.919,2.09,z,.052,1.877,1.544,glass)
        box(78.98,2.151,z,.065,1.987,.054,cream)
        box(78.941,2.57,z,.118,.063,1.72,cream)
    for j in range(8):
        box(84.5,3.531,19.551+j,11.941,.186,.108,oak)
    # Roaster's bench and two-group espresso machine, with gauges and steam wand.
    rounded(87.176,.722,26.194,5.431,.987,.815,teal)
    block(87.176,26.194,5.44,.829,1.323)
    for i in range(7):
        x=84.904+i*.759
        rounded(x,.739,25.782,.714,.83,.032,wood,.038)
        box(x,1.012,25.738,.217,.044,.052,brass)
    box(87.174,1.25,26.192,5.554,.091,.934,ivory)
    x=86.91
    for y,h,w,z,d,c in [(1.35,.109,1.763,26.11,.676,steel),(1.652,.632,1.609,26.287,.326,red),
                        (1.916,.291,1.761,26.047,.694,wine),(2.07,.068,1.814,26.024,.738,brass)]:
        rounded(x,y,z,w,h,d,c,.061)
    for s in [-1,1]:
        u=x+.341*s
        lathe(u,25.932,[(1.66,.069),(1.74,.094),(1.825,.163)],steel,12)
        rod((u,1.729,25.945),(u+s*.104,1.759,25.517),.042,ink,8)
        rod((u,1.923,25.669),(u,1.923,25.645),.111,brass,14)
        rod((u,1.923,25.64),(u,1.923,25.613),.081,cream,14)
        lathe(u,25.95,[(1.408,.069),(1.524,.099)],cream,10)
        stem([(x+.753*s,1.886,25.864),(x+.863*s,1.644,25.681),
              (x+.972*s,1.521,25.811)],.023,steel)
        for i in range(3):
            lathe(x+s*(.156+i*.245),26,[(2.105,.091),(2.209,.076)],cream,9)
    for x in (88.404,89.112):
        lathe(x,26.14,[(1.301,.198),(1.41,.206),(1.53,.107),(1.87,.139),
              (1.974,.208),(2.294,.213),(2.324,.226)],[steel,ink,teal,brass,walnut,slate],12)
    # Bakery trays in a brass framed display on the open end of the counter.
    x=83.758
    box(x,.776,23.878,1.166,1.11,.91,teal)
    block(x,23.878,1.16,.92,1.91)
    for y in (1.327,1.604,1.89):
        rounded(x,y,23.878,1.216,.043,.968,wood)
        if y<1.8:
            for i in range(4):
                for j in range(3):
                    u,v=x-.421+i*.278,23.607+j*.271
                    lathe(u,v,[(y+.021,.097),(y+.092,.122),(y+.126,.107),(y+.152,.047)],
                          [rust,ivory if y<1.5 else 'ff9886',citron],10)
    for s in [-1,1]:
        for k in [-1,1]:
            rod((x+s*.574,1.23,23.877+k*.448),(x+s*.574,1.908,23.877+k*.448),.028,brass,6)
    finish("Roastery")


def plaza():
    # A small compass mosaic at the café forecourt, flush with the promenade.
    x,z=83.43,10.977
    for i,(r,c) in enumerate([(2.615,oak),(2.51,ivory),(2.437,teal),(2.166,sand),(2.084,ivory)]):
        y=.193+i*.0025
        lathe(x,z,[(y-.003,r),(y,r)],c,64)
    for i in range(32):
        a=i*tau/32
        box(x+cos(a)*2.304,.202,z+sin(a)*2.304,.189 if i%4==0 else .082,.004,.046,
            amber if i%4==0 else cream,a)
    for i in range(8):
        a=i*pi/4
        r=1.99 if i%2==0 else 1.275
        for s in (-1,1):
            loft([[(x,y,z),(x+cos(a)*r,y,z+sin(a)*r),
                   (x+cos(a+s*pi/8)*.47,y,z+sin(a+s*pi/8)*.47)] for y in (.205,.209)],
                 teal if s>0 else brass)
    lathe(x,z,[(.207,.255),(.211,.255),(.213,.17)],[ink,brass],24)

    # Pier direction cues, gullies and paired wheel guides.
    for x in [102.51,103.41]:
        for i in range(10):
            box(x,.199,-25.36-i*1.151,.097,.008,.553,brass)
    for z in (-27.59,-32.36,-36.51):
        for s in [-1,1]:
            run(103,z-.157,103+s*.367,z+.168,.207,.094,.011,teal)
    for x,z in [(87.18,.24),(91.673,1.53),(91.673,6.3),(104.2,-24.35),
                (74.15,6.01),(74.15,14.636),(119.51,6.79)]:
        box(x,.201,z,.372,.014,1.248,slate)
        for j in range(11):
            box(x,.212,z+(j-5)*.112,.324,.014,.046,ink)
    for z in [1.255,6.43]:
        for i in range(8):
            box(92.953+i*1.656,.208,z,.991,.008,.063,ivory)
    # Ipe deck and brass trim below the pergola.
    for j in range(26):
        box(103.266,.207,23.944+j*.191,9.98,.018,.181,rng.choice([wood,'b77142','c99158']))
    for x in (98.221,108.31):
        box(x,.207,26.324,.117,.023,4.955,oak)
    for z in (23.834,28.818):
        box(103.271,.207,z,10.21,.023,.117,oak)
    finish("PortInsets")

    # Shaded seating on the inside of the promenade, well clear of the GPS path.
    lathe(0,0,[(0,1.16),(.132,1.19),(.451,1.16),(.546,1.24),(.572,1.073)],
          [slate,teal,ivory,walnut],20)
    for i in range(9):
        a=i*tau/9
        sprig(cos(a)*.85,.57,sin(a)*.85,.696,i%3==0)
    rod((0,.5,0),(.037,2.286,-.08),.147,walnut,9,.104)
    foliage = random.Random(834)
    for i in range(8):
        a=i*2.4
        x,z=cos(a),sin(a)
        r=.133 if not i else rng.uniform(.931,1.389)
        h=rng.uniform(3.106,3.648)+(i==0)*.588
        stem([(.011,1.64,-.044),(.327*x,2.371,.327*z),(x*r,h,z*r)],.074,oak,7)
        for j in range(9):
            u=x*r+.459*sin(j*2.4)
            v=z*r+.447*cos(j*2.4)
            b=h+rng.uniform(-.339,.423)
            lathe(u,v,[(b-.314,.137),(b,.579),(b+.342,.419),(b+.505,.152)],
                  [fern,rng.choice([leaf,'36814f','608d3c']),rng.choice(['8dac49','58923f','4e9451'])],6)
            for k in range(4):
                ang=2.4*j+.537*k
                w=u+.452*sin(ang)
                d=v+.48*cos(ang)
                y=b+rng.uniform(-.193,.337)
                r=foliage.uniform(.071,.115)
                lathe(w,d,[(y-r,r*.43),(y,r),(y+r,r*.49)],
                      rng.choice(['d86833','f0a51d','7da246','5b9231']),7)
            # Folded leaves soften the contour without any alpha blending.
            for k in range(12):
                ang=k*2.4+foliage.uniform(-.31,.31)
                cs,sn=cos(ang),sin(ang)
                reach=foliage.uniform(.55,.793)
                height=b+foliage.uniform(-.146,.375)
                tip=height+foliage.uniform(-.09,.18)
                mid=(reach+.29)*.5
                points=[(u+.291*cs,height,v+.291*sn),
                        (u+mid*cs-.118*sn,height+.095,v+mid*sn+.118*cs),
                        (u+reach*cs,tip,v+reach*sn),
                        (u+mid*cs+.118*sn,height+.058,v+mid*sn-.118*cs)]
                col=foliage.choice(['458844','809f32','92b942','609438','326434','307444'])
                face(ring(points),col)
                face(ring(points[::-1]),col)
    finish("OrangeTree")
    for x,z,a in [(79.665,14.20,.45),(88.127,10.131,1.8),(112.47,21.47,.4),
                  (94.716,-29.494,1.68),(126.7,16.87,-.76)]:
        place("OrangeTree",x,z,a)
        block(x,z,2.23,2.23,.76)


def berth():
    # The stern faces the court. Give the blank bulkhead a companionway, eyelets,
    # aft windows, engine vent and rolled rescue ladder, without a floating sign.
    for i in range(5):
        z=-3+(i-2)*1.023
        box(136.799,6.506,z,.084,.896,.959,ink)
        box(136.745,6.495,z,.043,.747,.848,glass)
        box(136.683,6.073,z,.247,.094,.991,brass)
    box(136.806,4.39,-3.04,.109,2.083,.942,slate)
    box(136.729,4.39,-3.04,.081,1.957,.793,teal)
    for r,x,c in [(.258,136.643,ivory),(.209,136.61,glass)]:
        rod((136.743,4.87,-3.04),(x,4.87,-3.04),r,c,14)
    box(136.632,4.242,-2.79,.12,.067,.217,brass)
    box(136.762,4.626,-4.623,.22,1.195,1.129,steel)
    for i in range(8):
        box(136.597,4.135+i*.139,-4.623,.246,.059,1.073,cream)
    for z in (-1.94,-1.217):
        rod((136.463,3.235,z),(136.463,6.035,z),.044,brass,7)
    for i in range(9):
        rod((136.46,3.544+i*.281,-1.932),(136.46,3.544+i*.281,-1.227),.034,steel,6)
    for s in (-1,1):
        # Crossed stern lines and bow springs lead down to the existing bollards.
        for x,q in [(136.21,133),(138.4,141),(156.95,151)]:
            stem([(x+(q-x)*t,3.54-2.96*t-.353*sin(pi*t),
                   -3+s*(2.364+4.081*t)) for t in [i/9 for i in range(10)]],.061,oak,7)
        for i in range(7):
            z=-3+s*(.68+.228*i)
            rod((136.28,2.224,z),(135.971,2.224,z),.08,brass,8)
        for i in range(5):
            box(135.989,.257+i*.367,-3+s*1.24,.097,.086,.466 if i%2 else .752,cream)
    # Rubber pile guards, striped edges and rescue stations on the fixed quay.
    for z in [-8.32,-6.125,-3,.125,2.32]:
        box(132.138,.02,z,.331,1.383,.611,rubber)
        box(132.138,.651,z,.366,.124,.671,amber)
    for z in [-6.955,.955]:
        for j in range(6):
            box(131.528,.203,z+(j-2.5)*.407,.566,.012,.261,amber if j%2 else ink,-.216)
        for i in range(24):
            def pt(j):
                return (131.731,1.243+.421*sin(j*tau/24),z+.421*cos(j*tau/24))
            rod(pt(i),pt(i+1),.104,cream if i%6 in [0,1] else orange,6)
    finish("Stern")


def validate():
    # The rendered mesh is a separate add-on. Fail before exporting if an edit
    # would intrude on the original through routes or overlap a solid prop.
    from port import C, road, LineString
    from shapely.affinity import rotate
    from shapely.geometry import box as footprint
    base=json.loads((root/"game/city/east_port.json").read_text())
    routes=[LineString(base[key]) for key in ("bridge","shore","yard","loop","cafe",
                                            "promenade","ferry","west_lane")]
    def shape(p):
        x,z,w,d,_,a=p
        return rotate(footprint(x-w/2,z-d/2,x+w/2,z+d/2),a,use_radians=True)
    solids=[shape(p) for p in base["obstacles"]]
    for placement in blocks:
        area=shape(placement)
        if not C.covers(area) or area.intersects(road) or min(area.distance(path) for path in routes)<.9:
            raise ValueError(f"Check walk or vehicle clearance at {placement}")
        if any(area.intersects(other) and area.intersection(other).area>.002 for other in solids):
            raise ValueError(f"Overlapping furniture at {placement}")
        solids.append(area)


def build():
    planter()
    forklift()
    load()
    yard()
    ferry()
    promenade()
    bistro()
    plaza()
    berth()
    validate()
    lathe(0,0,[(-.084,.029),(-.052,.085),(.025,.088),(.082,.044)],cream,8)
    finish("Festoon")
    for x,y,z in bulbs:
        place("Festoon",x,z,y=y)
    export(out.with_name("port_detail.glb"))
    def rows(items):
        return ",\n      ".join(json.dumps(p) for p in items)
    batches = ",\n    ".join(f'"{k}": [\n      {rows(v)}\n    ]' for k,v in placements.items())
    data = '{\n  "batches": {\n    ' + batches + '\n  },\n  "obstacles": [\n      ' + rows(blocks) + '\n  ]\n}\n'
    (root/"game/city/port_detail.json").write_text(data)


if __name__ == '__main__':
    build()
