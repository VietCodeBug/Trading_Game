"""Margin Bay, east port. Blender 4.3, Shapely 2.1+, Y-up metres.
Run blender -b -t 2 --python-exit-code 1 -P art_source/port.py
from the project root. Optional PORT_PYTHON points to Blender's Shapely site.
"""
import json
import os
from pathlib import Path
import random
import sys
from math import cos, sin, tau, pi, radians, degrees, atan2, hypot, ceil

sys.path.insert(0, str(Path(__file__).resolve().parent))
if os.getenv("PORT_PYTHON"):
    sys.path.append(os.environ["PORT_PYTHON"])
from shapely import constrained_delaunay_triangles
from shapely.geometry import Polygon, LineString, Point, box as bounds
from shapely.ops import unary_union
import bpy
from mathutils import noise
from harbor_details import V, rod, loft, lathe, rect, ring, face, finish, export, out, glass, verts
from market_walk import palm, sprig, stem

root = Path(__file__).resolve().parents[1]
plan = json.loads((root / "Docs/Margin-Bay/PortPlan/layout.json").read_text())
paths = plan["paths"]
C = Polygon(plan["outlines"]["C"])
rings = plan["roads"]["asphalt"]
road = Polygon(rings[0], rings[1:]).intersection(bounds(36, -48, 168, 40))
dock = LineString(paths['shore'][18:28]).buffer(1.64, join_style='mitre').intersection(
    bounds(33.91, 20, 60.5, 51))
rng = random.Random(731)
ink, steel, blue, teal, jade = "142e3b", "305669", "337e9c", "10605f", "329584"
cream, white, sand, gold, amber = "ffebc1", "fff6dd", "d1ae7e", "e09733", "ffc654"
wine, red, orange, brass, lime = "89322b", "cc4a32", "f2783c", "b47639", "adc254"
oak, wood, walnut, rubber = "a15a36", "c38950", "582f25", "222f36"
Y = .18
blocks = []
plants = []
lights = []

def block(x,z,w,d,h,a=0):
    blocks.append([round(n,4) for n in (x,z,w,d,h,a)])

def box(x,y,z,w,h,d,c,a=0):
    # Most small architectural pieces need crisp square arrises.
    ca,sa=cos(a),sin(a)
    loft([[(x+u*ca-v*sa,b,z+u*sa+v*ca) for u,v in
           [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
          for b in [y-h/2,y+h/2]],c)

def run(x1,z1,x2,z2,y,w,h,c,solid=False):
    a=atan2(z2-z1,x2-x1)
    x,z=(x1+x2)*.5,(z1+z2)*.5
    length=hypot(x2-x1,z2-z1)
    box(x,y,z,length+.015,h,w,c,a)
    if solid:
        block(x,z,length+.08,w,3.9,a)

def panel(poly,c,height=Y):
    for t in constrained_delaunay_triangles(poly).geoms:
        points=list(t.exterior.coords)[:3]
        if t.exterior.is_ccw:
            points.reverse()
        face(ring([(x,height(x,z) if callable(height) else height,z) for x,z in points]),c)

def finish_surface(name):
    # Open triangle islands have no volume. Blender's closed-shell normal
    # recalculation can flip them independently, leaving holes from above.
    finish(name)
    mesh = bpy.data.objects[name].data
    for f in mesh.polygons:
        if f.normal.z < 0:
            f.flip()
    mesh.update()

def stripe(p,q,width,c):
    dx,dz=q[0]-p[0],q[1]-p[1]
    r=width/(2*hypot(dx,dz))
    face(ring([(x-s*dz*r,deck_y(x,z)+.021,z+s*dx*r)
          for (x,z),s in [(p,-1),(p,1),(q,1),(q,-1)]]),c)

def deck_y(x,z):
    return min(1,max(0,(x-36)/24.5))*(Y-.013)+.013

def dashes(line,c,step=3.0):
    for j in range(int(line.length/step)):
        p=line.interpolate(.35+j*step)
        q=line.interpolate(1.75+j*step)
        if max(p.x,q.x)<36 or min(abs(p.x-126.5)+abs(p.y+16),abs(q.x-126.5)+abs(q.y+16))<5:
            continue
        stripe((p.x,p.y),(q.x,q.y),.118,c)

def fence(a,b,timber=False):
    x,z=a
    u,v=b
    n=ceil(hypot(x-u,z-v)/2.38)
    run(x,z,u,v,-.34,.31,1.12,wood if timber else steel,True)
    for y,t in [(.59,.045),(.91,.045),(1.28,.104)]:
        run(x,z,u,v,y,t,t,wood if y>1 else ink)
    for i in range(n+1):
        k=i/n
        px,pz=x+(u-x)*k,z+(v-z)*k
        box(px,.71,pz,.108,1.27,.108,ink)
        box(px,1.36,pz,.146,.074,.146,amber)
        if i%3==0:
            box(px,.04,pz,.28,1.13,.28,walnut if timber else rubber)

def ground():
    # One cut through the shoreline for each of the two real entrances.
    panel(C.difference(road),'bfaf92')
    finish_surface("PortPaving")
    # Split at the bridge ends so triangles never span different gradients.
    for a,b in [(36,60.5),(60.5,168)]:
        panel(road.intersection(bounds(a,-48,b,45)), "4c5661",lambda x,z: deck_y(x,z)+.008)
    finish_surface("PortRoad")
    deck=bounds(36,-4.33,60.5,4.33)
    panel(deck.difference(road),steel,deck_y)
    finish_surface("BridgeLanes")
    for side in [-1,1]:
        z=4.26*side
        for y in [-.18,.51,.91,1.3]:
            rod((36,y,z),(60.5,y+.16,z),.066 if y>0 else .265,steel,8)
        for i in range(13):
            x=36+i*2.04
            box(x,.61,z,.107,1.53,.109,teal)
            box(x,1.393,z,.133,.11,.133,amber)
        for x in (39.9,53.2):
            box(x,2.96,z,.56,6.55,.56,teal)
            box(x,.71,z,.63,1.38,.67,steel)
            for y in (1.45,5.63,6.18):
                box(x,y,z,.66,.12,.65,brass)
            box(x,6.39,z,.32,.32,.32,amber)
        box(46.55,5.94,z,13.8,.36,.37,teal)
        for k in range(6):
            x=39.9+k*13.3/6
            rod((x,1.27 if k%2 else 5.97,z),(x+13.3/6,5.97 if k%2 else 1.27,z),.137,steel,6)
    for x in [39.9,53.2]:
        box(x,5.98,0,.49,.33,8.64,teal)
        for j in [-1,1]:
            rod((x,4.2,4.22*j),(x,5.9,2.39*j),.145,teal)
    finish("IronBridge")
    panel(dock,'b67d4e',.161)
    panel(bounds(98,-46,108,-35),'a3734f',Y+.014)
    finish_surface("Boardwalk")
    for p,q in zip(list(dock.exterior.coords),list(dock.exterior.coords)[1:]):
        if not (p[0]==q[0] and (p[0]<34 or p[0]>=60.49)):
            fence(p,q,True)
    coast=list(C.exterior.coords)
    for p,q in zip(coast,coast[1:]):
        if p[0]==q[0]==60.5:
            for lo,hi in [(-8.7,-4.25),(4.25,22.20),(25.56,26)]:
                fence((60.5,lo),(60.5,hi))
        else:
            fence(p,q)
    finish("Seawall")
    # Light aggregate walkways and a separate ochre court.
    sections=plan['roads']['sections']
    for group in ('a_c','c_north','c_dock'):
        dashes(LineString(sections[group]),amber)
    for edge in [road.exterior,*road.interiors]:
        line=LineString(edge.coords).simplify(.075)
        for p,q in zip(line.coords,list(line.coords)[1:]):
            if min(p[0],q[0])>60.6 or p[0]!=q[0] and max(p[0],q[0])<60.51:
                stripe(p,q,.094,cream)
    finish_surface("EdgeLines")
    for z in range(-19,-12):
        box(103,.203,z,2.36,.013,.42,cream)
    for x,z,w,d in [(118,-14.4,.29,2.61),(134.45,-17.56,.29,2.67),(128,-8.3,2.64,.28),(125,-23.7,2.71,.28)]:
        box(x,.204,z,w,.012,d,cream)
    finish("LaneMarkings")
    yard=bounds(92,-8.65,118,11.35)
    panel(yard,'b68a63',Y+.009)
    walk=[LineString(paths[key]).buffer(1.43) for key in ('yard','loop','promenade','west_lane','cafe','ferry')]
    walk.append(LineString(paths['shore'][26:]).buffer(1.42))
    pavement=unary_union(walk).intersection(C).difference(road.buffer(.12)).difference(yard).difference(bounds(98,-46,108,-35))
    panel(pavement.simplify(.042),'e0c9a1',Y+.007)
    finish_surface('PortWalk')
    for p,q in zip(list(yard.exterior.coords),list(yard.exterior.coords)[1:]):
        run(*p,*q,.204,.138,.01,cream)
    for x,z,*_ in plan['crates_x_z_width_depth_deg']:
        for side in (-1,1):
            box(x,.204,z+side*1.78,7.28,.014,.077,cream)
            for i in range(8):
                box(x-3.63,.206,z+(i-3.5)*.436,.46,.013,.23,amber,-.47)
    finish('CourtPaint')


def freight_box(x,z,c,y=.2,scale=1,detail=True):
    # Ribbed steel skin, corner castings and two separately dogged doors, facing west.
    w,d,h=6*scale,2.45*scale,2.5*scale
    box(x,y+h/2,z,w,h,d,c)
    for side in [-1,1]:
        s=z+side*d/2
        for i in range(20 if detail else 10):
            n=20 if detail else 10
            u=x-w*.46+(i+.5)*w*.92/n
            box(u,y+h/2,s,w*.44/n,h-.23,.086,c)
        for sy in (y+.056,y+h-.056):
            box(x,sy,s,w+.05,.123,.112,ink if detail else c)
        for xx in [x-w/2,x+w/2]:
            box(xx,y+h/2,s,.12,h,.12,c)
            if detail:
                for sy in [y+.122,y+h-.122]:
                    box(xx,sy,s,.16,.17,.148,amber)
        if detail:
            u=x-w/2
            box(u-.034,y+h/2,z+side*.588,.075,h-.14,1.13,ink)
            box(u-.081,y+h/2,z+side*.588,.06,h-.21,1.05,c)
            for s1 in (side*.24,side*.94):
                rod((u-.159,y+.12,z+s1),(u-.159,y+h-.12,z+s1),.028,"b0b1a4",8)
                for k in (.4,1.2,2.1):
                    box(u-.16,y+k,z+s1,.102,.079,.124,steel)
                box(u-.19,y+.87,z+s1+.15*side,.074,.05,.37,white)
            for a in (.22,1.01,2.2):
                box(u-.13,y+a,z+side*1.132,.092,.102,.234,steel)
            box(u-.124,y+1.77,z+side*.565,.017,.25,.39,cream if side>0 else gold)
            for i in range(3):
                box(u-.137,y+1.704+.065*i,z+side*.565,.014,.029,.29,ink)
    if detail:
        for i in range(21):
            box(x-2.7+i*.27,y+h+.025,z,.105,.05,d-.14,c)

def pallet(x,z,y=.2,rows=1):
    for j in range(rows):
        b=y+j*1.078
        box(x,b+.12,z,1.1,.209,1.02,oak)
        for s in [-1,1]:
            box(x,b+.1,z+s*.249,1.114,.112,.28,ink)
        box(x,b+.64,z,1,.84,.94,wood)
        for i in range(-2,3):
            box(x+i*.191,b+.638,z,.024,.8,.964,oak)
        for n in [-1,1]:
            box(x+n*.438,b+.641,z,.072,.858,1.03,walnut)
            box(x,b+.64+n*.35,z,1.071,.102,1.02,oak)
        box(x-.54,b+.67,z,.028,.238,.31,cream)
    block(x,z,1.12,1.05,rows*1.078)

def ship():
    # Flared bow, chine, waterline, fo'c'sle, tiered wheelhouse.
    def section(y,b,l):
        return [(148+x*l,y,-3+side*w*b) for side in (-1,1)
                for x,w in ([(-12,.69),(-11,.96),(-9,1),(7,1),(10,.87),(12.45,.46),(13.6,.03)]
                            if side==-1 else [(13.6,.03),(12.45,.46),(10,.87),(7,1),(-9,1),(-11,.96),(-12,.69)])]
    loft([section(y,b,l) for y,b,l in [(-.9,2.5,.94),(.8,3.23,.98),(1.02,3.32,.99),
         (2.7,3.56,1),(2.92,3.61,1),(3.07,3.53,1),(3.25,3.42,.99)]],
         [wine,red,ink,cream,steel,wood])
    for y in (3.51,3.98):
        rim=section(y,3.39,.986)
        stem(rim+[rim[0]],.039,white)
    for x,_,z in section(3.3,3.39,.986):
        rod((x,3.1,z),(x,3.98,z),.042,white,7)
    for x in range(138,156,2):
        for s in [-1,1]:
            z=-3+s*3.39
            rod((x,3.18,z),(x,3.98,z),.032,cream,6)
            rod((x,2.39,z),(x,2.39,z+s*.22),.155,brass,14)
            rod((x,2.39,z),(x,2.39,z+s*.246),.108,ink,14)
    for y,w,h,d,c in [(4.5,4.36,2.51,5.35,cream),(5.8,4.9,.24,6.24,orange),(6.5,4.36,1.19,5.5,glass),
                      (7.23,4.94,.31,6.19,white),(7.48,4.74,.22,5.92,teal)]:
        box(139,y,-3,w,h,d,c)
    for s in [-1,1]:
        for i in range(-2,3):
            box(139+i*.87,6.47,-3+s*2.76,.092,1.37,.15,cream)
            box(139+i*.77,4.76,-3+s*2.69,.49,.64,.085,glass)
            box(139+s*2.19,6.48,-3+i*1.13,.11,1.31,.126,cream)
    for z in (-4,-2):
        lathe(137.46,z,[(7.45,.42),(8.25,.42),(8.54,.42),(8.91,.42)],[red,cream,ink],12)
    rod((139,7.44,-3),(139,11.81,-3),.095,white)
    rod((139,10.49,-4.52),(139,10.49,-1.48),.087,cream)
    lathe(139,-3,[(11.67,.153),(11.96,.153)],orange,10)
    for j in range(3):
        for i in range(3):
            for k in range(2 if j!=1 else 1):
                freight_box(143.95+5.01*j,-3+(i-1)*2,
                    (red,blue,gold,teal,cream,wine)[(2*j+i+3*k)%6],3.24+2.01*k,.8,False)
    lathe(158,-3,[(3.21,.65),(3.49,.67),(3.56,.38),(3.74,.42)],steel,12)
    finish("Freighter")

def crane(x,z,side):
    # Portal gantry, tapered lattice jib, trolley and hanging spreader.
    for s in (-1,1):
        for k in (-1,1):
            u,v=x+s*1.75,z+k*.92
            box(u,.56,v,.91,.78,.74,ink)
            rod((u,.88,v),(x+s*.93,5.34,z+k*.56),.31,gold,6)
            for y in (1.08,1.42):
                box(u,y,v,.57,.137,.53,ink)
        rod((x+s*1.61,1.21,z),(x-s*.76,4.64,z),.113,orange,7)
    box(x,5.25,z,5.99,.42,3.23,steel)
    lathe(x,z,[(5.44,1.21),(5.95,1.22),(6.08,1.16)],[gold,ink],16)
    box(x,6.46,z,3.15,.76,6.2,gold)
    box(x,7.27,z-2.28*side,3.3,.98,2.19,wine)
    box(x-1.26,7.58,z+1.66*side,1.63,1.6,2.21,orange)
    box(x-1.26,7.81,z+1.67*side,1.67,.84,2.25,glass)
    box(x-1.26,8.45,z+1.66*side,1.86,.19,2.41,cream)
    for sx in (-1,1):
        u=x+sx*.82
        peak=(u,15.51,z-1.22*side)
        rod((u,6.68,z-2.12*side),peak,.183,gold)
        rod((u,6.69,z+1.41*side),peak,.156,orange)
        rod(peak,(u,10.43,z+8.3*side),.043,ink)
        rod(peak,(u,7.29,z-3.87*side),.065,ink)
        for top in (0,1):
            rod((u,8.1+top,z-4*side),(u,9.97+top,z+10.6*side),.124,gold,7)
        for i in range(12):
            a=(u,8.1+i*.156+i%2,z+side*(-4+i*1.216))
            b=(u,8.1+(i+1)*.156+(i+1)%2,z+side*(-4+(i+1)*1.216))
            rod(a,b,.081,orange,6)
            rod(a,(x-sx*.82,a[1],a[2]),.047,brass,6)
        rod((u,9.72,z+side*9.3),(u,7.56,z+side*9.3),.035,ink)
    box(x,15.51,z-1.22*side,2.05,.46,.62,red)
    box(x,7.54,z+side*9.3,4.91,.32,1.8,gold)
    block(x,z,4.5,2.68,5.5)

def cargo():
    ship()
    crane(135.25,-10.84,1)
    crane(138,5.78,-1)
    finish("GantryPair")
    for i,(x,z,w,d,_) in enumerate(plan['crates_x_z_width_depth_deg']):
        freight_box(x,z,[wine,teal,gold][i])
        block(x,z,w+.34,d+.12,2.61)
    for x,z in [(131.9,18.35),(139,18.35),(111.84,-34),(111.84,-30.9),(111.84,-27.8)]:
        for k in range(2 if z in (18.35,-30.9) else 1):
            freight_box(x,z,rng.choice([blue,orange,teal,red]),.21+2.53*k,1,False)
        block(x,z,6.13,2.59,5.23)
    finish("Containers")
    for i in range(5):
        for j in range(4):
            box(135.65,.4+j*.428,-25.4+i*1.05,5.9,.394,.94,wood if j%2 else oak)
            for u in [134,137]:
                box(u,.4+j*.428,-25.4+i*1.05,.086,.401,.96,steel)
    for i in range(5):
        for j in range(4-i):
            z=-25.6+j*1.14+i*.57
            y=.76+i*.98
            rod((139.6,y,z),(145.3,y,z),.56,"938d7e",16)
            rod((139.5,y,z),(145.37,y,z),.425,ink,16)
    block(139,-23.25,13,6,4)
    for x,z,n in [(94,-6,2),(95.2,-6,1),(94,-4.77,1),(114,9.31,2),(115.2,9.31,1),
                  (71.6,18.16,2),(70.46,18.16,1),(116.8,-29,2),(116.8,-30.2,1)]:
        pallet(x,z,rows=n)
    finish("Stores")

def canopy(x,z,y,w,d,c):
    for i in range(19):
        a=w/19
        p=x+(i-9)*a
        tint=cream if i%2 else c
        loft([[(p+dx,v+dy,z+u) for dx,dy in [(-a/2,0),(a/2,0),(a/2,-.05),(-a/2,-.05)]]
              for v,u in [(y,0),(y-.11,-d*.53),(y-.45,-d)]],tint)
        loft([[(p+dx,v,z-d+dz) for dx,dz in [(-b,0),(b,0),(b,.046),(-b,.046)]]
              for v,b in [(y-.43,a/2),(y-.63,a/2),(y-.716,a*.31),(y-.749,a*.06)]],tint)
    for s in (-1,1):
        u=x+s*w*.472
        rod((u,y-1.12,z),(u,y-.46,z-d+.09),.034,brass,7)
    box(x,y-.423,z-d+.024,w+.092,.061,.095,walnut)

def bench(x,z,a=0):
    ca,sa=cos(a),sin(a)
    for i in range(5):
        w=(i-2)*.106
        box(x-w*sa,.64,z+w*ca,1.87,.068,.095,wood,a)
    for i in range(3):
        box(x-.26*sa,.85+i*.128,z+.26*ca,1.87,.108,.075,oak,a)
    for s in [-1,1]:
        u,v=x+ca*s*.72,z+sa*s*.72
        for b in [-.19,.23]:
            box(u-sa*b,.403,v+ca*b,.072,.47,.071,ink)
        rod((u-.23*sa,.46,v+.23*ca),(u-.28*sa,1.18,v+.28*ca),.044,teal)
    block(x,z,1.87,.64,1.18,a)

def parasol(x,z,c):
    lathe(x,z,[(.19,.29),(.27,.29),(.28,.043),(3.08,.043)],walnut,10)
    lathe(x,z,[(.97,.47),(1.08,.51)],wood,16)
    for i in range(12):
        def slice_at(j):
            a=j*tau/12
            return [(x+r*cos(a),y,z+r*sin(a)) for r,y in [(.018,3.29),(.92,3.046),
                    (1.61,2.661),(1.61,2.54),(1.56,2.533),(.9,2.989),(.018,3.18)]]
        loft([slice_at(i),slice_at(i+1)],cream if i%2 else c)
        rod((x,2.417,z),slice_at(i)[2],.017,brass,6)
    lathe(x,z,[(3.26,.076),(3.39,.054)],brass,8)
    for s in [-1,1]:
        lathe(x+s*.92,z,[(.18,.199),(.29,.19),(.32,.066),(.62,.071),(.68,.285),(.76,.288)],[teal,ink,teal,brass,wood],10)
    block(x,z,2.31,.83,1.2)

def coffeebar():
    # Open double entry, low counter, roastery and a covered colonnade on the bay.
    x=84.5
    box(x,.204,23,12,.043,8,wood)
    for s in (-1,1):
        u=x+s*5.88
        box(u,1.96,23,.24,3.62,8.01,sand)
        box(u,.55,23,.28,.71,8.09,teal)
        block(u,23,.27,8,4)
        for j in range(4):
            z=20+j*2
            box(u+s*.166,2.12,z,.129,2.34,1.87,ink)
            box(u+s*.237,2.12,z,.038,2.19,1.72,steel)
            box(u+s*.28,2.42,z,.095,.065,1.79,cream)
            box(u+s*.28,2.12,z,.072,2.21,.062,cream)
            box(u+s*.27,.94,z,.35,.121,1.99,oak)
    for j in range(7):
        u=x+(j-3)*1.94
        for z in [19,27]:
            box(u,1.88,z,.175,3.48,.211,teal)
            box(u,.56,z,.27,.78,.278,ink)
            box(u,3.42,z,.31,.21,.335,brass)
        if j<6 and j!=1:
            box(u+.964,.61,19,1.88,.83,.19,teal)

            box(u+.966,2.04,19,.061,2.25,.194,cream)
            box(u+.967,2.67,19,1.93,.06,.187,cream)
            box(u+.953,.97,19,2,.088,.354,wood)
    for u,w in [(79.67,2.13),(86.43,7.98)]:
        block(u,19,w,.29,3.5)
    block(84.5,27,11.97,.28,3.5)
    for j in range(11):
        box(79.2+j*1.071,.608,27,.984,.61,.136,oak)
    box(84.5,1.037,27,12,.106,.348,wood)
    box(87.14,.735,23.88,5.29,1.117,.842,teal)
    for i in range(29):
        box(84.65+i*.176,.73,23.434,.128,1,.071,wood)
    box(87.14,1.316,23.88,5.48,.123,1.066,walnut)
    block(87.14,23.88,5.5,1.1,1.36)
    for j in range(4):
        u=85+j*1.2
        lathe(u,22.54,[(.21,.269),(.28,.255),(.29,.069),(.91,.068),(.92,.305),(1.014,.31)],[ink,brass,steel,brass,red],14)
        block(u,22.54,.55,.55,1)
        for k in (0,1,2):
            lathe(u+.211*k,23.96,[(1.38,.084),(1.59,.113),(1.64,.117)],[cream,brass],10)
        rod((u,3.68,23.56),(u,2.87,23.56),.018,ink,6)
        lathe(u,23.56,[(2.61,.146),(2.7,.171),(2.725,.32),(2.91,.07)],[amber,cream,teal],12)
    for s in (-1,1):
        for v in (21,25.34):
            u=79.59 if s<0 else 82.56
            lathe(u,v,[(.2,.283),(.31,.21),(.34,.082),(.91,.081),(.93,.62),(1.04,.63)],[steel,ink,steel,wood,oak],20)
            block(u,v,1,1,1.05)
    # Barrel vault with copper ribs and clerestory.
    for z in [18.7,27.29]:
        for i in range(-19,20):
            u=x+i*.309
            h=1.82*max(0,1-((u-x)/6.24)**2)**.68
            box(u,3.78+h*.5,z,.317,h,.26,teal)
        for i in range(-6,7):
            a=pi*i/13
            rod((x,3.74,z-.174),(x+6.1*sin(a),3.74+1.87*cos(a)**1.36,z-.174),.059,brass)
    def arc(i,z,t=0):
        a=i*pi/36
        return (x+6.41*sin(a),3.78+1.96*cos(a)**1.36+t,z)
    for i in range(-18,18):
        loft([[arc(j,z,t) for z,t in [(18.22,0),(27.8,0),(27.8,-.097),(18.22,-.097)]] for j in [i,i+1]],
             "237775" if i%2==0 else "297e77")
    for j in range(9):
        stem([arc(i,18.22+1.19*j,.034) for i in range(-18,19)],.092 if j%4==0 else .042,brass)
    for z in [18.69,27.26]:
        box(x,3.575,z,12.63,.49,.81,ink)
        box(x,3.803,z,12.86,.122,.86,amber)
    box(x,4.083,18.14,7.6,1.072,.224,brass)
    box(x,4.083,18,7.46,.945,.086,teal)
    # Brass espresso cup and two arcs of steam on the fascia.
    for i in (-1,1):
        u=x+i*3.27
        rod((u,3.97,17.925),(u,4.22,17.925),.128,white,10,.204)
        box(u,3.915,17.925,.57,.044,.091,amber)
        for k in (-1,1):
            stem([(u+.064*k+.029*sin(j*1.4),4.26+j*.035,17.92) for j in range(7)],.015,white)
    canopy(x,18.98,3.414,11.99,1.47,teal)
    for u,z in [(92.88,18.5),(92.61,22),(96.38,25.58),(101.31,26.23)]:
        parasol(u,z,red if z<23 else teal)
    for u in (86,89):
        box(u,.464,18.42,2.05,.61,.68,oak)
        block(u,18.42,2.1,.71,.93)
        for j in range(5):
            sprig(u-.81+j*.4,.72,18.42,.68,True)
    lights.extend([(81,3.27,20),(87,3.2,23)])
    # Timber rails and hanging cups give the window real depth, even at night.
    for i in range(6):
        if i==1:
            continue
        u=79.647+i*1.94
        for k in range(3):
            x0=u-.54+k*.54
            lathe(x0,19.244,[(1.014,.12),(1.24,.157),(1.28,.173)],[wine,cream],8)
            sprig(x0,1.27,19.24,.52,i%2==0)
        box(u,1.007,19.235,1.83,.095,.373,oak)
    for j in range(4):
        box(90.09,1.06+j*.51,21.38,.36,.075,3.63,walnut)
        for i in range(12):
            lathe(90.06,19.84+i*.277,[(1.1+j*.51,.097),(1.39+j*.51,.09),(1.45+j*.51,.075)],
                  [rng.choice([jade,red,white,amber]),brass],9)
    block(90.08,21.38,.41,3.64,3)
    finish("Liquidity")
    for j in [0,2,3,4,5]:
        box(79.647+j*1.94,2.073,19,1.794,2.101,.043,glass)
    finish("CafeWindows")

def kiosk():
    x,z=85.55,-2.85
    start=len(verts)
    loft([rect(x,y,z,a,d,r) for y,a,d,r in [(.46,2.22,.98,.24),(.62,2.49,1.16,.24),
        (1.28,2.49,1.16,.24),(1.41,2.49,1.16,.24),(2.61,2.49,1.16,.24),(2.89,2.22,.96,.23)]],
        [ink,red,amber,cream,red])
    for i in [-1,1]:
        for s in [-1,1]:
            for r,w,c in [(.43,1.24,rubber),(.281,1.26,cream),(.177,1.28,red)]:
                rod((x+1.65*i,.62,z+s*.99),(x+i*1.65,.62,z+w*s),r,c,15)
        box(x+1.969,2,z+i*1.166,.785,.94,.06,glass)
    box(x-.45,1.94,z+1.171,3.38,1.12,.05,ink)
    box(x-.45,1.398,z+1.261,3.53,.118,.447,wood)
    for i in range(11):
        box(x-1.987+i*.307,2.464,z+1.442,.309,.098,.61,red if i%2 else cream)
        box(x-1.987+i*.307,2.339,z+1.72,.309,.244,.047,red if i%2 else cream)
        lathe(x-1.87+i*.285,z+1.252,[(1.47,.065),(1.65,.077),(1.69,.031),(1.75,.033)],
              [rng.choice([red,jade,gold]),white,red],8)
    # Service hatch, bumper, indicators and inspection stripe on the rear.
    for k in [-1,1]:
        box(x-2.51,1.95,z+k*.45,.064,.893,.77,teal)
        box(x-2.56,1.91,z+k*.45,.053,.638,.65,glass)
        box(x-2.545,.956,z+k*.77,.079,.335,.196,amber)
        box(x-2.58,.91,z+k*.77,.072,.182,.168,wine)
    box(x-2.55,.663,z,.21,.161,2.07,steel)
    box(x-2.55,1.003,z,.072,.23,.65,cream)
    box(x+2.48,1.98,z,.081,.88,1.84,glass)
    a=radians(-14)
    for i in range(start,len(verts)):
        u,v,h=verts[i]
        u,v=u-x,-v-z
        verts[i]=(x+u*cos(a)-v*sin(a),-(z+u*sin(a)+v*cos(a)),h)
    block(x,z,5,2.53,2.92,a)
    finish("Rita")
    # Patch's open workshop: timber racks, compressor, offcuts, rims.
    box(89.5,1.78,-26.34,11.42,3.2,2.1,steel)
    for x in (84,87.67,91.33,95):
        box(x,1.99,-22.45,.23,3.64,.26,wood)
        rod((x,2.59,-22.45),(x,3.47,-23.45),.094,oak)
        box(x,.68,-22.45,.34,1,.34,walnut)
    for j in range(27):
        box(83.71+.444*j,3.68,-24.72,.439,.214,6.07,red if j%2 else wine)
    for y in (1.2,1.95,2.7):
        box(89.4,y,-25.12,11,.089,.52,wood)
        for j in range(19):
            box(84.23+j*.572,y+.211,-25.08,.45,.39,.38,rng.choice([jade,ink,red,oak,brass]))
    for j in range(7):
        lathe(85.42,-23.18,[(.2+j*.24,.427),(.41+j*.24,.46)],rubber,14)
    for j in range(5):
        rod((87+j*.91,.695,-23.8),(87+j*.91,.695,-22.94),.45,teal if j%2 else walnut,16)
        rod((87+j*.91,.695,-23.8),(87+j*.91,.695,-22.93),.251,brass,14)
    block(89.46,-24.89,11.56,5.37,3.9)
    finish("Workshop")

def terminal():
    # Gate on the pedestrian spur with a raised central medallion, not across traffic.
    for z in (.26,6.12):
        box(79.55,2.61,z,.41,4.92,.4,teal)
        for y,w,h,c in [(.62,.63,1,ink),(1.12,.71,.098,brass),(4.7,.59,.19,sand),(5.14,.52,.237,amber)]:
            box(79.55,y,z,w,h,w,c)
        rod((79.55,3.35,z),(79.55,4.55,2.915),.11,brass,7)
        block(79.55,z,.615,.615,5)
    box(79.55,4.85,2.915,.51,.654,7.12,teal)
    for i in range(2):
        box(79.55,4.49+i*.71,2.915,.62,.105,7.22,brass)
    for s in (-1,1):
        for r,w,c in [(.928,.39,ink),(.831,.431,amber),(.729,.485,teal)]:
            rod((79.55,4.9,2.915),(79.55+s*w,4.9,2.915),r,c,28)
        u=79.55+s*.52
        rod((u,4.43,2.915),(u,5.33,2.915),.062,white)
        rod((u,5.14,2.685),(u,5.14,3.145),.064,white)
        stem([(u,4.9-.453*cos(i*pi/16),2.915+.495*sin(i*pi/16)) for i in range(-7,8)],.064,white)
    # Warehouse rear elevation extends the existing PortShed shell.
    for z in [4.53,8.62,12.77,16.82]:
        box(72.558,2.79,z,.31,5.27,.235,steel)
        box(72.61,.66,z,.46,.94,.341,ink)
    for z in (6.58,10.67,14.79):
        box(72.6,2.213,z,.27,3.9,3.67,ink)
        for k in range(16):
            box(72.756,.41+k*.212,z,.106,.188,3.27,teal)
        for j in range(4):
            box(72.74,4.65,z-.96+j*.64,.066,.89,.61,glass)
        box(73,4.093,z,1.19,.144,3.97,steel)
        box(73.61,4.08,z,.142,.18,3.99,amber)
    for z in [4.27,17.13]:
        box(67.9,.71,z,9.34,1.14,.33,ink)
        for i in range(10):
            box(63.76+i*.91,3.869,z,.864,1.8,.291,glass)
    block(67.88,10.78,9.95,12.88,6.13)
    block(65,-5.1,1.4,1.41,11)
    for side in [-1,1]:
        x=65+side*.52
        rod((x,.19,-5.11),(65,9.21,-5.11),.143,brass)
        for j in range(9):
            y=1+j*.82
            rod((x,y,-5.1),(65-side*.52,y+.82,-5.1),.058,gold,5)
    box(65,8.92,-5.1,1.72,1.32,1.81,teal)
    box(65,9.11,-5.1,1.81,.62,1.87,glass)
    stem([(60.8,7.71,-5.1),(60.8,7.24,-5.1),(61,7.23,-5.1),(61.07,7.4,-5.1)],.068,orange)
    finish("Customs")
    # Ferry ticket shelter and floating landing.
    for x in (99.16,106.86):
        for z in (-44.3,-39.2):
            box(x,1.98,z,.189,3.59,.19,teal)
            block(x,z,.22,.22,3.7)
        bench(x,-42,pi/2)
    for i in range(14):
        box(99.16+i*.59,3.817,-41.79,.596,.15,6.26,cream if i%2 else blue)
    for z in [-38.61,-44.99]:
        box(103,3.702,z,8.4,.26,.181,teal)
    bench(99,34)
    bench(106,33.45,-.28)
    bench(116.68,26.73,-.58)
    bench(124.78,23.8)
    bench(65,-8.1,-.65)
    # Auction shelter and bidding rail tucked into the NW corner of the court.
    for x in [100,105]:
        box(x,1.96,-6.47,.162,3.6,.17,steel)
        rod((x,2.589,-6.47),(x,3.64,-5.33),.074,gold)
    box(102.5,.788,-6.52,5.21,1.22,.783,oak)
    box(102.5,1.41,-6.52,5.29,.102,1,wood)
    box(102.5,3.66,-6.47,5.93,.216,2.62,teal)
    box(102.5,3.58,-5.15,6.03,.19,.087,amber)
    block(102.5,-6.47,5.39,1.05,3.65)
    for i in range(16):
        box(100.19+i*.308,.83,-6.1,.273,.95,.064,teal if i%2 else jade)
    for y in (.29,1.29):
        box(102.5,y,-6.04,5.36,.078,.072,brass)
    for i in (-1,0,1):
        box(102.5+i*1.68,3.48,-5.10,1.55,.55,.113,ink)
        for j in range(4):
            box(102.5+i*1.68-.48+j*.33,3.53,-5.028,.21,.089,.041,cream if j<2 else amber)
        u=102.5+i*1.67
        rod((u,3.67,-6.34),(u,2.84,-6.34),.016,steel)
        lathe(u,-6.34,[(2.65,.117),(2.739,.131),(2.76,.233),(2.859,.044)],[amber,white,ink],12)
        # Auction catalogue and raised brass hand bell.
        box(u,1.51,-6.53,.77,.092,.52,cream)
        for j in range(3):
            box(u,1.56,-6.68+j*.114,.58,.017,.03,ink)
        lathe(u+.58,-6.53,[(1.47,.112),(1.54,.117),(1.64,.064),(1.688,.027)],[walnut,brass,brass],12)
    for x in [95.4,98.53,101.66,104.79]:
        for z in (7.97,9.98):
            if x<100:
                run(x,z,x+2.07,z,.195,.086,.009,cream)
    for x in [95,100.36]:
        bench(x+1.21,8.96)
    # Handling bay around the court. Keep the central bidding aisle open.
    for x in (92.48,117.52):
        for j in range(18):
            box(x,.203,-8.18+j*1.05,.71,.014,.28,amber if j%2 else ink,.39)
    finish("Terminals")

def streets():
    for x,z in [(73.41,12.4),(94,13.3),(116,12.91),(68,26.72),(96,29.1),
                (124,-29.5),(97,-23.41),(132,15.85),(115.74,-9.96),(105.6,-32.3)]:
        lathe(x,z,[(.18,.239),(.68,.23),(.82,.114),(4.75,.074),(4.92,.198)],
              [steel,brass,teal,brass],10)
        lathe(x,z,[(4.86,.235),(5.41,.303),(5.47,.444),(5.76,.111),(5.98,.063)],
              ["ffe09a",ink,teal,brass],10)
        block(x,z,.36,.36,5.4)
        lights.append((x,4.71,z))
    for x,z in [(66,20),(73,19.37),(79,7.76),(86,7.87),(94,24),(96,19.77),(109.8,25.48),
                (117,18.43),(127,23.99),(95,34.15),(103,35.52),(90.41,27.27),(77.54,26.56),
                (75,-21.94),(72,-14.56),(98,-29.53),(116,-23.66),(106.47,-35.09),(119.96,-32.89)]:
        lathe(x,z,[(.175,.756),(.437,.801),(.504,.852),(.545,.721)],[teal,brass,walnut],12)
        plants.append((x,z,round(rng.uniform(.76,1.18),3)))
        block(x,z,1.174,1.174,1)
    for x,z,r in [(152,12.5,3.04),(72,-12.1,3.63),(77.9,-20.3,2.55),(117.8,-25.89,2.19),(103.3,21,2.3)]:
        lathe(x,z,[(.17,r),(.48,r),(.59,r-.09),(.58,r-.21),(.52,r-.22)],[steel,cream,sand,"61844c"],24)
        block(x,z,r*1.51,r*1.51,.59)
        for i in range(14):
            angle=tau*i/14
            sprig(x+cos(angle)*r*.81,.53,z+sin(angle)*r*.81,rng.uniform(.49,.96),i%3==1)
    # Dock fenders, mooring bollards and striped warnings on the working edge.
    for z in [-9.51,3.46]:
        for i in range(26):
            box(132.6+i,.232,z,.83,.049,.59,amber if i%2 else ink,.15)
        for x in (133,141,145,151,156):
            lathe(x,z,[(.19,.27),(.31,.33),(.36,.162),(.69,.16),(.75,.242),(.84,.221)],
                  [steel,ink,amber,ink,amber],12)
    # Painted chevrons follow the one-way dock turning bulb.
    for a in (pi/2,0,-pi/2):
        x,z=152+5.8*cos(a),12.5+5.8*sin(a)
        for side in [-1,1]:
            run(x+sin(a),z-cos(a),x-.81*sin(a)+.69*side*cos(a),z+.81*cos(a)+.69*side*sin(a),.202,.27,.013,cream)
    # Bird's-eye orientation marks and curved steel coping at the turning islands.
    for x,z,r in [(152,12.5,3.04),(72,-12.1,3.63),(77.9,-20.3,2.55),(117.8,-25.89,2.19),(103.3,21,2.3)]:
        for j in range(9):
            a=tau*j/9
            lathe(x+.39*r*cos(a),z+.39*r*sin(a),[(.47,.42),(.74,.61),(1.02,.47),(1.18,.18)],
                  [teal,"497739","83a951"],7)
    finish("Lampposts")
    palm(0,0,4.75,-1)
    finish("PortPalm")

def headlands():
    noise.seed_set(513)
    for x,z,w,h,depth,rot in [(13,-112,104,17,24,False),(120,-149,132,27,28,False),
            (170,-95,53,9,19,False),(269,5,132,22,39,True),(246,48,43,8,14,True)]:
        ridge=[]
        for i in range(114):
            t=i/113
            u=(2*t-1)*w
            top=h*sin(t*pi)**.68*(.73+.22*sin(21*t)+.094*cos(46*t))
            row=[]
            for j in range(12):
                r=j/11
                v=(2*r-1)*depth+sin(u*.13)*2.6
                n=noise.fractal(V((u*.115,r*4.2,z)),1,2.1,4)
                y=top*(sin(r*pi)**.88)*(.93+.28*n)-.75
                row.append((x+v if rot else x+u,y,z+u if rot else z+v))
            ridge.append(row)
        loft(ridge,"497264" if w<105 else "517689")
    # Patchy trees among the rocky outcrops, away from the sightline to the pier.
    for x,z,r in [(76,-57,7),(233,7,10),(190,-55,8.5)]:
        lathe(x,z,[(-1,r*1.24),(1.31,r),(2.64,r*.7)],["61594e","647946"],15)
        for j in range(43):
            a=rng.uniform(0,tau)
            d=rng.uniform(.45,1.19)
            u,v=x+cos(a)*d*r,z+sin(a)*d*r
            h=rng.uniform(1.2,2.4)*(1.68-d)
            lathe(u,v,[(-.4,1.7),(.34*h,1.74),(.91*h,1.13),(h,.49)],rng.choice(["6e706b","55636b","898170"]),7)
        for j in range(11):
            u=x+r*rng.uniform(-.5,.5)
            v=z+r*rng.uniform(-.5,.5)
            h=rng.uniform(3.56,6.71)
            rod((u,1.4,v),(u-.56,h,v),.133,walnut,6)
            for k in range(4):
                b=u+rng.uniform(-1.6,.61)
                d=v+rng.uniform(-.79,.79)
                lathe(b,d,[(h-.74,.85),(h,1.53),(h+.49,1.32),(h+.91,.59)],
                      ["2b5541","39744b",rng.choice(["638841","4f8047"])],8)
    finish("FarCoast")


def generate():
    ground()
    cargo()
    coffeebar()
    kiosk()
    terminal()
    streets()
    headlands()
    export(out.with_name('east_port.glb'))
    lead=plan['roads']['test_drive']
    start=lead.index([36.3,1.4])
    stop=lead.index([36.3,-1.4],start)
    line=LineString(lead[start:stop+1]).simplify(.035)
    runtime={
        'coast':plan['outlines']['C'],'link':[[round(x,4),round(z,4)] for x,z in list(dock.exterior.coords)[:-1]],
        'obstacles':blocks,'trees':plants,'lights':lights,
        'streets':[list(LineString(pts).simplify(.14).coords) for k,pts in plan['roads']['sections'].items()
                   if k.startswith('c_')]+[list(LineString(plan['roads']['sections']['a_c'][1:]).simplify(.14).coords)],
        'drive':list(line.coords),'bridge':paths['bridge'][-6:],'shore':paths['shore'][17:],
        **{k:paths[k] for k in ('loop','yard','cafe','promenade','ferry','west_lane')}}
    fields = [f'  "{name}": [\n    ' + ',\n    '.join(map(json.dumps, values)) + '\n  ]'
              for name, values in runtime.items()]
    (root/'game/city/east_port.json').write_text('{\n'+',\n'.join(fields)+'\n}\n')

if __name__ == '__main__':
    generate()
