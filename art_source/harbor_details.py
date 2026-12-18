"""Rebuild the quay kit with Blender 4.3: blender -b -t 2 -P art_source/harbor_details.py
Coordinates below are Godot Y up, metres. One shared vertex-colour material.
"""
import random
from math import cos, sin, pi, tau, radians
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector as V, noise

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1] / "game/assets/harbor/quay.glb"
verts, faces, paint = [], [], []
navy, blue, white, brass = "112838", "176187", "ffefcd", "d79941"
red, teak, glass, green = "d44529", "97502e", "428199", "207066"


def ring(points):
    start = len(verts)
    verts.extend((x, -z, y) for x, y, z in points)
    return list(range(start, len(verts)))


def face(points, color):
    faces.append(points)
    paint.append(color)


def loft(rings, colors, caps=True):
    """Connect corresponding sections. Cap colors follow first and last bands."""
    rows = [ring(section) for section in rings]
    if isinstance(colors, str):
        colors = [colors] * (len(rows) - 1)
    if caps:
        face(rows[0][::-1], colors[0])
        face(rows[-1], colors[-1])
    for a, b, color in zip(rows, rows[1:], colors):
        for j in range(len(a)):
            face([a[j-1], a[j], b[j], b[j-1]], color)


def circle(center, u, v, n):
    return [V(center) + u*cos(t*tau/n) + v*sin(t*tau/n) for t in range(n)]


def rod(a, b, r, color, n=10, end=None):
    axis = (V(b)-V(a)).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    s = r if end is None else end
    loft([circle(a, r*u, r*v, n), circle(b, s*u, s*v, n)], color)


def lathe(x, z, sections, colors, n=36):
    loft([circle((x, y, z), V((r, 0, 0)), V((0, 0, r)), n) for y, r in sections], colors)


def rect(x, y, z, a, b, bevel=.025):
    r = min(a*.4, b*.4, bevel)
    return [(x+u, y, z+v) for u, v in [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
                                       (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]]


def box(x, y, z, a, h, b, color, bevel=.025):
    loft([rect(x, y+d*h/2, z, a/2, b/2, bevel) for d in (-1, 1)], color)


def finish(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    attr = mesh.color_attributes.new(name='Tint', type='BYTE_COLOR', domain='CORNER')
    lut = {c: [i/255 for i in bytes.fromhex(c)]+[1.] for c in set(paint)}
    for f, color in zip(mesh.polygons, paint):
        for idx in f.loop_indices:
            attr.data[idx].color_srgb = lut[color]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    for polygon in bm.faces:
        polygon.smooth = True
    for edge in bm.edges:
        edge.smooth = edge.calc_face_angle(pi) < radians(39)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    verts.clear()
    faces.clear()
    paint.clear()


def gunwale(t, side, h, width):
    return (-2.34+t*(4.96+h*.73), h+.24*t**6+.05*(1-t)**5,
            side*width*(.83+.17*sin(t*pi))*(1-t**6))


def launch():
    # Raked stem, flared hull, painted boot stripe, rubbing strake and deck.
    hull = []
    for y, w in [(-.54,.42),(-.21,.75),(-.066,.84),(.012,.866),(.067,.885),
                 (.295,.943),(.346,.958),(.395,.976),(.422,.966),(.442,.887)]:
        hull.append([gunwale(t/32, s, y, w) for s in (1,-1) for t in
                     (range(33) if s == 1 else reversed(range(32)))])
    loft(hull, [red, navy, white, red, blue, white, navy, brass, teak], False)
    # Split the cambered foredeck lengthwise to avoid a concave n-gon.
    for i in range(32):
        j = 64-i
        face(ring([hull[-1][i], hull[-1][i+1], hull[-1][j-1], hull[-1][j]]
                  if i < 31 else [hull[-1][31], hull[-1][32], hull[-1][33]]), teak)
    loft([rect(-.16,.431,0,1.14,.698,.125), rect(-.16,.9,0,1.05,.668,.108)], white)
    # Pilothouse fascia and inset windows with raked front glass.
    loft([rect(-.26,.9,0,.948,.606,.095), rect(-.38,1.578,0,.807,.565,.08)], glass)
    for side in (-1,1):
        for x, shift in [(-1.135,0),(-.54,0),(.04,-.055),(.62,-.238)]:
            rod((x,.87,.60*side),(x+shift,1.595,.56*side),.036,white)
        for x in (-1.0,-.63,-.26):
            rod((x,.685,.65*side),(x,.685,.705*side),.089,brass,20)
            rod((x,.685,.70*side),(x,.685,.712*side),.067,navy,20)
        for x, t in [(-1.73,.12),(1.32,.69)]:
            z = gunwale(t,side,.4,.98)[2]
            rod((x,.48,z),(x-.06,.14,z*1.09),.078,white,14)
            rod((x,.5,z),(x,.56,z*.8),.013,navy)
        # Curved stainless steel bow rail and aft safety rail.
        for start, stop in [(0,6), (19,32)]:
            last = None
            for i in range(start,stop+1):
                x,y,z = gunwale(i/32,side,.421,.908)
                head = (x,y+.304,z)
                if i == start or i == stop or i % 4 == 0:
                    rod((x,y,z),head,.016,white,8)
                if last:
                    rod(last,head,.016,white,8)
                last = head
        # Quartered lifebuoy.
        for i in range(40):
            coords = [(.476+.218*cos(tau*j/40),.79+.218*sin(tau*j/40),side*.73)
                      for j in (i,i+1)]
            rod(*coords,.058,white if i%10 < 2 else red,10)
    rod((.702,.88,0),(.44,1.585,0),.038,white)
    loft([rect(-.367,y,0,w,d,.153) for y,w,d in
          [(1.55,1.069,.73),(1.592,1.084,.74),(1.65,1.04,.708),(1.70,.872,.532)]],
         [navy,red,white])
    lathe(-.32,0,[(1.69,.132),(1.82,.132),(1.82,.042),(2.775,.026)], [navy,brass,white],16)
    rod((-.52,2.28,0),(.06,2.28,0),.025,navy)
    rod((-.32,2.65,0),(1.72,.54,0),.006,brass,6)
    rod((-.32,2.65,0),(-2.27,.54,0),.006,brass,6)
    lathe(-.83,0,[(1.7,.093),(1.96,.093),(2.01,.076),(2.05,.077)], [navy,white,red],16)
    lathe(-.32,0,[(2.77,.059),(2.864,.048),(2.88,.012)], [brass,white],12)
    # Pennant and rolled canvas on the aft deck.
    loft([[(-.35,2.71,z),(-.35,2.40,z),(-.94,2.51,z+.08)] for z in (0,.012)],red)
    box(-1.8,.568,0,.55,.233,1.21,navy)
    box(-1.8,.712,0,.57,.072,1.23,teak)
    for x in (-2.2,1.86):
        rod((x,.45,0),(x,.64,0),.042,navy)
        rod((x,.638,-.127),(x,.638,.127),.028,white)
    finish("PilotBoat")


def export(path=out):
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', export_materials='NONE',
                              export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True)


def breakwater():
    rng = random.Random(851)
    noise.seed_set(851)
    # Layered headlands at different ranges to give the haze a depth cue.
    for x,z,w,h,tone in [(177,211,128,23,"86a7b7"), (-123,232,149,26,"86a7b7"),
                         (111,145,68,12,"56818d"), (-65,130,54,14,"537989")]:
        ridge = []
        for i in range(241):
            t = i/240
            amp = (.66+.14*sin(t*24)+.17*cos(t*13)+.036*cos(52*t))
            y = h*(sin(t*pi)**.65)*amp
            p = x+(t*2-1)*w
            row = []
            for k in range(15):
                r = k/14
                n = noise.fractal(V((p/14, k*.28,z)), 1, 2.1, 5)
                height = y*((sin(pi*r)**.87)*(.95+.36*n))-.68
                row.append((p+sin(r*9)*.47, height, z+(r-.5)*w*.49))
            ridge.append(row)
        loft(ridge, tone)
    # Reef and wind-bent trees. Stagger the trunks along the rock shelf.
    x,z = 59,96
    lathe(x,z,[(-1,9),(1,7),(3.9,5.9),(4.16,5.4)],["434e56","797567","657348"],32)
    for i in range(155):
        t = rng.uniform(0,tau)
        r = rng.uniform(4,14)
        a,b = x+r*cos(t), z+r*.97*sin(t)
        h = max(.35,(14-r)*rng.uniform(.29,.54))
        w = rng.uniform(1.15,2.75)
        rock = []
        for layer,scale in [(-.85,1),(.67,.94),(.92,.73),(1.,.38)]:
            rock.append([(a+w*scale*cos(j*pi/5)*rng.uniform(.75,1.28),
                         layer*h*rng.uniform(.84,1.09),
                         b+w*scale*sin(j*pi/5)*rng.uniform(.78,1.17)) for j in range(10)])
        loft(rock, rng.choice(["716e65","454950","454e55","68675e","8c8271"]))
        if r < 9 and (cos(t) > .42 or sin(t) > .29):
            base = max(3.1,h)
            height = rng.uniform(1.7,4.3)
            rod((a,base-1,b),(a-.4,base+height*.8,b),.124,teak,6)
            for j in range(5):
                y = base+height*(.53+.077*j)
                off = rng.uniform(-1.2,.9)
                radius = rng.uniform(.65,1.2)
                lathe(a+off,b+rng.uniform(-.82,.82),
                      [(y-.57,radius*.41),(y,radius),(y+.62,radius*.64),(y+.8,.12)],
                      rng.choice(["426842","547f31","5e853e","306648","748f39"]),7)
    lathe(x,z,[(4,1.84),(4.65,1.84),(4.84,1.56),(7.17,1.45),(9.7,1.32),
               (12.4,1.18),(12.71,1.67),(12.98,1.67),(13.12,1.06),(14.63,1.06),
               (14.75,1.32),(15.54,.24),(16.8,.05)],
          [navy,teak,white,red,white,navy,red,navy,"fdd580",navy,red,brass])
    for i in range(12):
        t = i*tau/12
        for radius,base,h in [(1.05,13.03,1.6),(1.6,12.97,.79)]:
            a,b = x+radius*sin(t),z+radius*cos(t)
            rod((a,base,b),(a,base+h,b),.056,navy,6)
    lathe(x,z,[(13.71,1.65),(13.78,1.65)],navy)
    for i in range(3):
        box(x,6.24+2.49*i,z-1.5+i*.134,.47,.94,.24,navy)
    finish("Headlands")


def clock_tower():
    # Limestone shaft, recessed louvers, fluted corner pilasters and brass bands.
    stone, ash, shadow = "d8b188","ebd8b2","975e3e"
    box(0,2.32,0,1.4,3.94,1.4,stone,.125)
    for y,w,h,color in [(.16,2.04,.32,shadow),(.36,1.94,.08,ash),(.59,1.75,.38,stone),
                        (.84,1.88,.12,ash),(.94,1.69,.08,brass),(3.76,1.68,.16,ash),
                        (3.88,1.82,.08,shadow),(4.,1.97,.16,ash),(4.93,1.77,1.7,stone),
                        (5.86,1.92,.16,ash),(6.,1.98,.12,brass),(6.1,2.13,.12,green)]:
        box(0,y,0,w,h,w,color,.133)
    for i in range(4):
        t = i*tau/4
        u = V((sin(t),0,cos(t)))
        v = V((cos(t),0,-sin(t)))
        c = (u+v)*.674
        lathe(c.x,c.z,[(.97,.127),(1.09,.127),(1.16,.091),(3.53,.091),
                         (3.58,.135),(3.73,.14)], [shadow,ash,ash,brass,ash],16)
        p = u*.711
        a,b = (.594,.054) if not i%2 else (.054,.594)
        box(p.x,2.35,p.z,a,1.82,b,navy)
        for k in range(13):
            box(p.x*1.053,1.52+k*.136,p.z,a,.055,b,green)
        for j in (-1,1):
            p = u*.704+v*.325*j
            rod((p.x,1.34,p.z),(p.x,3.28,p.z),.047,ash)
        for j in range(16):
            pair = [u*.706+v*(.325*cos(pi*k/16))+V((0,3.28+.325*sin(pi*k/16),0))
                    for k in (j,j+1)]
            rod(*pair,.048,ash)
        rod(u*.877+V((0,4.93,0)),u*.946+V((0,4.93,0)),.828,brass,48)
    # Ribbed verdigris cupola with a lantern and weather vane.
    dome = [(6.15,1.174),(6.27,1.067),(6.39,.983),(6.58,.928),(6.81,.81),
            (6.99,.641),(7.124,.456),(7.192,.27)]
    lathe(0,0,dome,["123f3a","277168","2e7164","398373","448571","408170","316e5e"],48)
    for j in range(16):
        t = j*tau/16
        points = [(r*cos(t),y,r*sin(t)) for y,r in dome]
        for a,b in zip(points,points[1:]):
            rod(a,b,.021,"9f9a65",6)
    lathe(0,0,[(7.18,.31),(7.31,.31),(7.32,.228),(7.61,.228),(7.72,.31),
               (7.97,.076),(8.54,.021)],[brass,navy,white,brass,green,brass])
    rod((-.34,8.28,0),(.34,8.28,0),.026,brass)
    rod((.22,8.28,0),(.45,8.28,0),.122,brass,6,.005)
    finish("ClockTower")


if __name__ == "__main__":
    launch()
    breakwater()
    clock_tower()
    export()
