"""Blender 4.3 • blender -b -t 2 -P art_source/south_quay.py
South quay kit for Margin Bay. Y up, metres. The hall's loading bays face north.
"""
import random
import sys
from math import cos, sin, pi, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import V, box, lathe, rod, loft, rect, finish, export, out, glass
from market_walk import sprig, palm, stem

rng = random.Random(28)
ink, teal, green, jade = "193644", "125157", "247d76", "43ab94"
sand, cream, butter, brass, gold = "e5b680", "fff0d2", "fdd379", "bf7735", "ffbb4d"
wine, coral, tomato, sky = "a63630", "ef6941", "d84730", "498caa"
dark, oak, honey = "542e29", "975136", "cf8650"


def arc(x, z, y, r, n=8):
    return [(x+r*cos(a), y, z+r*sin(a)) for a in [(i+.5)*tau/n for i in range(n)]]


def fruit(x, z, color):
    box(x,1,z,.95,.16,.71,dark)
    for f in [-1,1]:
        for j in (0,1):
            box(x,1.09+.11*j,z+f*.341,.96,.092,.035,honey)
        box(x+f*.46,1.11,z,.052,.235,.69,oak)
    for i in range(-2,3):
        for j in range(-1,2):
            r = rng.uniform(.078,.098)
            h=1.24+rng.random()*.053
            lathe(x+i*.169,z+j*.183,[(h-r,.048),(h,r),(h+r*.7,r*.78),(h+r,.024)],
                  [color,color,rng.choice([color,"ffdf8c","87a349"])],7)


def stall(x, z, color, food):
    box(x,1.77,z-.6,3.96,3.31,.24,teal)
    for s in [-1,1]:
        box(x+s*1.78,1.78,z-.14,.165,3.27,.55,oak)
        box(x+s*1.78,.39,z-.14,.22,.45,.61,brass)
        rod((x+s*1.78,2.29,z),(x+s*1.78,2.98,z+1.17),.047,brass)
    box(x,.58,z,3.53,.88,.84,oak)
    for j in range(16):
        box(x+(j-7.5)*.21,.59,z+.427,.191,.74,.04,green if j%2 else teal)
    box(x,.947,z,3.73,.112,1.02,honey)
    for j in range(3):
        fruit(x+(j-1)*1.08,z,food[j])
    for y in (1.52,2.03):
        box(x,y,z-.365,3.41,.073,.32,honey)
        for i in range(-6,7):
            p = x+i*.237
            h = rng.choice([.233,.312,.28])
            lathe(p,z-.346,[(y+.04,.082),(y+h,.089),(y+h+.05,.046),(y+h+.12,.044)],
                  [rng.choice(food),cream,brass],7)
    for i in range(13):
        p=x+(i-6)*.29
        paint=color if i%2==0 else cream
        loft([[(p+dx,y+dy,z+dz) for dx,dy in [(-.145,0),(.145,0),(.145,-.034),(-.145,-.034)]]
              for y,dz in [(3.42,-.55),(3.32,.31),(3.11,1.05),(2.84,1.56)]],paint)
        loft([[(p+dx,y,z+dz) for dx,dz in [(-v,1.54),(v,1.54),(v,1.59),(-v,1.59)]]
              for y,v in [(2.84,.145),(2.69,.145),(2.61,.117),(2.571,.04)]],paint)
    rod((x-1.94,2.82,z+1.525),(x+1.94,2.82,z+1.525),.045,brass)


def hall():
    # Twin steel trusses and a high clerestory over the enclosed van turning area.
    for s in (-1,1):
        box(s*5.54,2.28,34.45,3.52,4.29,8.8,sand)
        box(s*5.53,.48,34.4,3.66,.8,8.89,teal)
        box(s*5.55,2.41,29.97,2.4,2.29,.18,green)
        for j in range(8):
            box(s*5.55,1.51+j*.25,29.865,2.34,.094,.07,teal)
        for z in (30.38,33.1,35.81,38.61):
            box(s*7.3,2.25,z,.2,4.45,.28,cream)
        for z in (31.72,34.47,37.15):
            box(s*7.34,2.49,z,.108,2.04,2.19,ink)
            for j in range(-1,2):
                box(s*7.41,2.5,z+j*.688,.062,1.9,.611,glass)
    box(0,2.17,38.48,14.56,4.32,.65,sand)
    box(0,2.1,37.97,7.8,4.22,.41,ink)
    box(0,4.14,34.48,14.9,.61,9.04,teal)
    for z,sign in [(29.93,-1),(38.93,1)]:
        for x in (-7.12,-3.82,0,3.82,7.12):
            w=.236 if x else .21
            box(x,2.21,z,w,4.27,.29,green)
            box(x,.57,z,w+.079,.92,.36,ink)
            box(x,3.81,z,w+.23,.22,.42,brass)
        box(0,4.45,z,15,.22,.33,cream)
        for i in range(-13,14):
            box(i*.52,4.094,z+sign*.13,.45,.365,.094,glass)
        # Sunburst fanlights on both ends of the barrel roof.
        for k in range(-24,25):
            x=k*.304
            h=2.17*(max(.0,1-(x/7.58)**2))**.65
            box(x,4.5+h*.5,z,.31,h,.167,glass if k%2 else "32687b")
        for k in range(-9,10):
            a=k*pi/19
            rod((0,4.5,z+.13*sign),(7.52*sin(a),4.5+2.15*cos(a)**1.3,z+.13*sign),.056,cream,7)
        for y,r,t in ((4.85,.56,ink),(4.85,.47,brass),(4.85,.39,butter)):
            rod((0,y,z),(0,y,z+sign*(.23+(1-r)*.21)),r,t,24)
    def rib(i,z):
        a = i*pi/32
        return (7.69*sin(a),4.47+2.34*max(0,cos(a))**1.3,z)
    for k in range(-16,16):
        loft([[rib(i,z) for z in [29.49,39.39]]+[(x,y-.12,z) for x,y,z in [rib(i,39.39),rib(i,29.49)]] for i in [k,k+1]],
             green if k%2 else "24736c")
    for i in range(9):
        stem([rib(k,29.45+i*1.25) for k in range(-16,17)],.108 if i%4==0 else .042,brass if i%4==0 else teal)
    box(0,6.91,34.42,2.32,.66,8.92,ink)
    for s in [-1,1]:
        for i in range(-6,7):
            box(s*1.16,6.95,34.42+i*.66,.05,.38,.57,glass)
    box(0,7.38,34.42,2.76,.22,9.31,green)
    box(0,7.23,34.42,2.68,.12,9.25,butter)
    stall(-4.47,39.17,tomato,[coral,"83aa36",gold])
    stall(0,39.17,green,["94be5a",tomato,"e69b25"])
    stall(4.47,39.17,sky,["b84d32",gold,"76ad50"])
    finish("Exchange")


def pavilion():
    for i,(x,_,z) in enumerate(arc(0,0,0,3.43)):
        for y,h,w,c in [(.41,.54,.25,teal),(.709,.069,.21,brass),(2.048,2.72,.127,green),(3.34,.18,.197,brass)]:
            lathe(x,z,[(y-h*.5,w),(y+h*.5,w)],c,10)
        next_p=V(arc(0,0,3.44,3.43)[(i+1)%8])
        p=V((x,3.44,z))
        rod(p,next_p,.11,cream)
        rod((x,2.73,z),p.lerp(next_p,.27),.083,honey)
        rod(next_p-V((0,.71,0)),next_p.lerp(p,.27),.083,honey)
        rod((x,3.61,z),(0,5.32,0),.122,oak)
    profile=[(3.53,4.25),(3.66,4.3),(3.76,4.28),(3.91,3.46),(4.49,2.16),(5.51,.76),(5.61,.77)]
    loft([arc(0,0,y,r) for y,r in profile],[teal,brass,"338e85",green,"16766e",gold])
    for i in range(8):
        stem([arc(0,0,y,r)[i] for y,r in profile],.055,butter)
    lathe(0,0,[(5.6,.57),(6.07,.57),(6.14,.84),(6.68,.18),(7.26,.034)],[butter,teal,green,brass],8)
    lathe(0,0,[(2.46,.19),(2.68,.42),(3.085,.33),(3.2,.10),(5.4,.046)],[brass,cream,brass,oak],16)
    finish("Bandstand")


def fountain():
    lathe(0,0,[(.14,2.65),(.29,2.65),(.34,2.51),(.61,2.51),(.64,2.66),(.75,2.66),(.75,2.34),(.53,2.34)],
          [teal,cream,green,brass,cream,sand,teal],48)
    for i,(x,y,z) in enumerate(arc(0,0,.473,2.49,42)):
        lathe(x,z,[(y-.071,.081),(y+.071,.081)],gold if i%2 else cream,6)
    for y,r in [(0,1.14),(1.11,.75)]:
        lathe(0,0,[(.52+y,r*.51),(.82+y,r*.411),(1.22+y,r*.22),(1.42+y,r*.92),
                   (1.58+y,r),(1.64+y,r+.043),(1.66+y,r*.8),(1.6+y,r*.8)],
              [teal,green,sand,teal,gold,butter,glass],32)
    lathe(0,0,[(2.71,.21),(2.92,.31),(3.26,.22),(3.4,.03)],[brass,gold,brass],16)
    finish("Font")
    palm(0,0,4.62,1)
    lathe(0,0,[(.14,.69),(.48,.78),(.56,.83),(.62,.83),(.62,.68),(.579,.68)],[teal,brass,cream,sand,dark],18)
    for x,y,z in arc(0,0,.57,.47,9):
        sprig(x,y,z,rng.uniform(.39,.64),True)
    finish("FlowerPalm")


def yacht():
    hull=[]
    for y,w in [(-.5,.55),(-.029,.96),(.04,1.04),(.16,1.08),(.54,1.21),(.613,1.19),(.63,1.11)]:
        hull.append([((t-0.5)*7.21,y+.29*t**4+.097*(1-t)**3,w*s*(.69+.36*sin(t*pi))*(1-.994*t**5))
                    for s in [-1,1] for t in [i/20 for i in (range(21) if s==1 else range(20,-1,-1))]])
    loft(hull,[wine,coral,ink,cream,honey,teal])
    loft([rect(0,.61,0,1.78,.83,.32),rect(0,1.1,0,1.42,.71,.23),rect(0,1.18,0,1.45,.76,.22)],[cream,oak])
    for s in [-1,1]:
        for i in [-1,0,1]:
            rod((i*.73,.91,s*.72),(i*.73,.91,s*.81),.13,ink,14)
            rod((i*.73,.91,s*.72),(i*.73,.91,s*.82),.089,glass,14)
    rod((.49,.78,0),(.49,9.58,0),.072,ink,10,.039)
    rod((.49,1.53,0),(-3,1.53,0),.079,honey)
    for side,tip,height in [(-1,3.36,9.16),(1,2.86,7.67)]:
        rod((.49,height+.12,0),(.49+tip*side,.79,0),.018,ink,6)
        for k in range(17):
            def cut(t):
                length=tip*(1.-.997*t)
                return [(.49+side*(.098+length*j/6),1.64+t*(height-1.64)+j*.031*(1.-t),
                         .128*length*sin(pi*j/6)+sz*.013) for sz in (1,-1)
                        for j in (range(7) if sz>0 else range(6,-1,-1))]
            loft([cut(k/17),cut((k+1)/17)], (tomato if side==1 else jade) if k in [1,3,4,14] else cream)
    finish("Sloop")


def bench():
    for x in [-.79,.79]:
        for z in [-.21,.21]:
            rod((x,.14,z),(x,.58,z),.055,teal)
        rod((x,.42,-.21),(x,1.13,-.34),.05,teal)
        rod((x,.51,-.28),(x,.51,.28),.053,ink)
    for i in range(5):
        box(0,.568,i*.112-.22,2.07,.07,.097,honey)
    for i in range(3):
        box(0,.79+i*.142,-.216-i*.024,2.07,.127,.085,oak)
    finish("SlattedBench")
    for i in range(5):
        box(0,.233+i*.09,0,3.74,.086,.81,teal)
    box(0,.683,0,3.89,.106,.92,cream)
    box(0,.75,0,3.74,.05,.83,dark)
    for i in range(12):
        sprig(i*.29-1.62,.75,rng.uniform(-.13,.13),rng.uniform(.44,.91),True)
    finish("Border")


def arcade():
    # Mirrored rows can be dressed with existing apartment balconies above.
    box(0,1.88,-2.04,4.17,3.58,4.12,"e1bb92")
    box(0,.39,-2.04,4.24,.53,4.18,teal)
    for z,s in ((0,1),(-4.12,-1)):
        box(0,1.5,z,3.64,2.71,.163,ink)
        for i in (-1,0,1):
            box(i*1.14,1.56,z+.11*s,1.043,2.24,.04,glass)
            box(i*1.14,.58,z+.15*s,1.06,.68,.05,green)
            box(i*1.14,2.39,z+.15*s,1.06,.046,.056,cream)
        for i in (-1,1):
            box(i*1.878,1.85,z,.24,3.48,.33,cream)
            box(i*1.878,.43,z,.32,.55,.4,teal)
            rod((i*1.68,2.36,z),(i*1.68,2.98,z+1.01*s),.052,brass,8)
        box(0,2.99,z+.53*s,4.01,.15,1.39,teal)
        box(0,2.88,z+1.21*s,4.06,.145,.081,brass)
        box(0,3.49,z+.162*s,4.19,.087,.122,cream)
    finish("Arcade")


if __name__ == "__main__":
    arcade()
    hall()
    pavilion()
    fountain()
    yacht()
    bench()
    export(out.with_name("south_quay.glb"))
