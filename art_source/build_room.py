"""Model the prologue apartment in metres. Node and collider coordinates use Godot axes."""
import bpy, math, json, random
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(349)
mats={}
groups={}
colliders=[]
group="Apartment"
def world(v):return Vector((v[0],-v[2],v[1]))
for name,h in {"plaster":"ddd1b9","wash":"627d7e","trim":"899a92","wood":"a47e5d","oak":"8d6e56",
    "board":"b18c69","frame":"465653","iron":"414644","linen":"dac9a5","pillow":"ded5bd","quilt":"71868b",
    "quiltlight":"abb6a4","ink":"303a3d","crt":"c5bea4","screen":"263e40","glass":"6f9496",
    "green":"8fb398","rust":"a96145","paper":"e8d9af","gold":"d3a759","red":"a55645",
    "cream":"eee0b9","carton":"ae8963","tape":"d3b888","shadow":"766958","city":"8a9d9e",
    "far":"b3b8aa","brick":"a38979","violet":"827e8a","rug":"9b6252"}.items():
    rgb=[int(h[j:j+2],16)/255 for j in (0,2,4)]
    col=tuple(((v+.055)/1.055)**2.4 for v in rgb)+(1,)
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=col
    bs=m.node_tree.nodes.get("Principled BSDF");bs.inputs["Base Color"].default_value=col
    bs.inputs["Roughness"].default_value=.72
    mats[name]=m
def tag(o,name,mat):
    o.name=name;o.data.materials.append(mats[mat]);groups.setdefault(group,[]).append(o)
    return o
def box(name,p,size,mat,b=.014,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=world(p))
    o=bpy.context.object;o.dimensions=(size[0],size[2],size[1])
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if b:
        mod=o.modifiers.new("Soft edge","BEVEL");mod.width=min(b,min(size)*.44);mod.segments=3
        o.modifiers.new("Face normals","WEIGHTED_NORMAL")
    o.rotation_euler.z=angle
    return tag(o,name,mat)
def cylinder(name,a,b,r,mat,r2=None,n=24):
    delta=world(b)-world(a)
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=delta.length,location=(world(a)+world(b))/2)
    o=bpy.context.object;o.rotation_euler=delta.to_track_quat("Z","Y").to_euler()
    for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
    return tag(o,name,mat)
def letters(text,p,size,mat,align="CENTER"):
    c=bpy.data.curves.new("Letterpress","FONT");c.body=text;c.size=size;c.align_x=align
    o=bpy.data.objects.new(text,c);bpy.context.collection.objects.link(o);o.location=world(p);o.rotation_euler.x=math.pi/2
    return tag(o,text,mat)
def solid(name,p,size):colliders.append(dict(name=name,center=p,size=size))
def furniture(name,p,size,mat,b=.018):
    solid(name,p,size);return box(name,p,size,mat,b)
def bedcloth(name,cx,cz,width,depth,height,mat):
    nx,nz=31,41;vs=[];fs=[]
    for j in range(nz):
        t=j/(nz-1)
        for i in range(nx):
            u=2*i/(nx-1)-1
            x=cx+u*width/2;z=cz+(t-.5)*depth+.028*math.sin(u*4+t)
            sag=max(0,(abs(u)-.86)/.14)**1.3
            y=height-.105*sag+.028*math.sin(t*9+u*5)+.014*math.cos(t*17-u*8)
            vs.append(world((x,y,z)))
            if j and i:
                a=j*nx+i;fs.append((a,a-nx,a-nx-1,a-1))
    m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
    ob=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(ob)
    for f in m.polygons:f.use_smooth=True
    solidify=ob.modifiers.new("Turned hem","SOLIDIFY");solidify.thickness=.019
    tag(ob,name,mat)
# The rear window is an actual aperture and casts a moving-frame silhouette.
solid("Floor",(0,-.15,0),(9,.3,7.6))
for row in range(23):
    z=-3.65+row*.328
    shift=(row%3)*.59
    for j in range(6):
        a=max(-4.48,-6.20+j*1.87+shift);b=min(4.48,-6.20+(j+1)*1.87+shift)
        if b>a:box("Floorboard",((a+b)/2,-.038,z),(b-a-.005,.075,.323),random.choice(["wood","board","wood","oak"]),.003)
for name,pos,size in [("West",(-4.47,1.57,0),(.16,3.2,7.6)),("East",(4.47,1.57,0),(.16,3.2,7.6)),
        ("Entry wall",(0,1.57,3.78),(9,3.2,.14))]:
    furniture(name,pos,size,"plaster",0)
for name,p,size in [("Back left",(-3.35,1.58,-3.77),(2.31,3.2,.16)),("Back right",(2.55,1.58,-3.77),(3.9,3.2,.16)),
    ("Spandrel",(-.8,.58,-3.77),(2.80,1.16,.16)),("Lintel",(-.8,2.955,-3.77),(2.80,.47,.16))]:
    box(name,p,size,"plaster",0)
solid("Window wall",(0,1.55,-3.77),(9,3.14,.16))
for x in [-4.373,4.373]:
    box("Painted dado",(x,.53,0),(.025,1.06,7.52),"wash")
    box("Rail",(x,.99,0),(.045,.045,7.52),"trim")
    box("Skirting",(x,.074,0),(.052,.145,7.52),"frame")
for z in [-3.666,3.68]:
    box("Painted dado",(0,.52,z),(8.90,1.04,.025),"wash")
    box("Rail",(0,1.024,z),(8.90,.049,.055),"trim")
    box("Skirting",(0,.074,z),(8.90,.145,.052),"frame")
for x in [-2.20,-.80,.60]:
    box("Mullion",(x,1.94,-3.73),(.064,1.60,.10),"cream")
for y in [1.16,1.98,2.72]:
    box("Sash",(-.8,y,-3.73),(2.88,.066,.11),"cream")
box("Windowsill",(-.8,1.105,-3.61),(3.02,.094,.39),"wood",.025)
cylinder("Curtain rod",(-2.37,2.84,-3.52),(.77,2.84,-3.52),.021,"iron")
for j in range(7):
    x=-2.21+j*.081
    box("Pleated curtain",(x,2.00,-3.49+.035*math.sin(j*1.6)),(.095,1.54+.035*math.sin(j*2),.08),"linen",.035)
box("Ceiling",(0,3.26,0),(9.1,.16,7.7),"plaster",0)
group="Across the lane"
for i in range(13):
    x=-16+i*2.45
    top=random.uniform(1.5,4.6);z=-10-i%3*2
    box("Walk-up",(x,(top-3)/2,z),(2.35,top+3,2.1),random.choice(["far","brick","city"]),.014)
    box("Parapet",(x,top,z),(2.39,.11,2.19),"far")
    for col in range(4):
        for row in range(6):
            box("Window",(x+(col-1.5)*.48,top-.38-row*.62,z+1.06),(.25,.33,.012),"glass" if (col+row+i)%4 else "linen",0)

group="Second-hand bed"
solid("Bed",(-3.28,.39,-2.16),(1.60,.78,2.56))
box("Bed frame",(-3.28,.32,-2.16),(1.59,.12,2.53),"oak",.028)
for x in (-3.98,-2.58):
    for z in (-3.29,-1.0):box("Bed foot",(x,.16,z),(.086,.32,.086),"frame")
box("Mattress",(-3.28,.495,-2.16),(1.51,.24,2.44),"pillow",.096)
box("Wood headboard",(-3.28,.6,-3.42),(1.63,.81,.09),"oak",.045)
box("Pillow",(-3.28,.682,-2.96),(.99,.157,.59),"linen",.075,-.07)
bedcloth("Creased duvet",-3.28,-1.91,1.64,1.94,.654,"quilt")
bedcloth("Turn-down",-3.28,-2.65,1.63,.34,.687,"quiltlight")
group="Attic desk"
solid("Desk",(-.58,.43,-3.0),(1.62,.86,.79))
box("Desk",(-.58,.84,-3.01),(1.66,.08,.80),"wood",.036)
for x in (-1.31,.15):
    for z in (-3.29,-2.75):box("Leg",(x,.41,z),(.07,.82,.07),"frame")
box("PC tower",(.0,.31,-3.04),(.23,.58,.42),"iron",.025)
box("Floppy drive",(.0,.49,-2.822),(.17,.031,.012),"shadow")
box("Monitor",(-.72,1.16,-3.14),(.66,.48,.44),"crt",.064)
box("CRT bezel",(-.72,1.18,-2.922),(.57,.37,.042),"frame",.019)
box("Curved glass",(-.72,1.18,-2.896),(.51,.32,.021),"screen",.016)
letters("PAPER / FX",(-.72,1.23,-2.88),.057,"green")
for j in range(19):
    x=-.929+j*.023
    y=1.105+.032*math.sin(j*.56)+.003*j
    box("Phosphor price",(x,y,-2.881),(.013,.018+.015*(j%3),.002),"green",0)
box("Keyboard",(-.75,.902,-2.75),(.56,.028,.17),"crt")
for r in range(4):
    for c in range(13):
        box("Key",(-.997+c*.04,.922,-2.813+r*.039),(.033,.014,.031),"shadow",.003)
box("Mouse",(-.28,.906,-2.76),(.065,.035,.10),"crt")
solid("Stool",(-.55,.24,-2.12),(.49,.48,.48))
cylinder("Stool",(-.55,.445,-2.12),(-.55,.51,-2.12),.25,"oak")
for dx,dz in [(-.15,.13),(.16,.10),(0,-.17)]:
    cylinder("Stool leg",(-.55+dx*1.3,.03,-2.12+dz*1.3),(-.55+dx,.46,-2.12+dz),.031,"frame")

group="Kitchenette"
furniture("Little fridge",(3.60,.68,-2.95),(.88,1.36,.86),"crt",.067)
for y,h in [(.50,.86),(1.122,.341)]:
    box("Enamel door",(3.60,y,-2.497),(.854,h,.062),"cream",.028)
    box("Fridge handle",(3.28,y+.11,-2.446),(.055,.153,.038),"iron",.018)
box("Rent slip",(3.69,1.085,-2.458),(.218,.268,.008),"paper",.001)
letters("RENT",(3.69,1.12,-2.45),.052,"red")
cylinder("Magnet",(3.68,1.195,-2.452),(3.68,1.195,-2.44),.026,"red")
furniture("Counter",(2.28,.425,-3.22),(1.57,.85,.80),"wash")
box("Countertop",(2.28,.9,-3.21),(1.62,.085,.84),"linen",.025)
for x in [1.90,2.67]:
    box("Door panel",(x,.45,-2.811),(.70,.70,.034),"trim",.015)
    cylinder("Handle",(x-.08,.703,-2.777),(x+.08,.703,-2.777),.012,"iron")
box("Hob",(2.34,.957,-3.16),(.57,.025,.47),"frame")
for x in (2.19,2.49):
    cylinder("Hotplate",(x,.973,-3.16),(x,.982,-3.16),.10,"ink")
for i in range(3):
    box("Noodle carton",(1.67+i*.12,.997,-3.4),(.11,.13,.09),["red","paper","gold"][i])
group="Door and notices"
box("Door frame",(2.24,1.07,3.65),(1.15,2.14,.10),"oak",.012)
box("Door",(2.24,1.035,3.567),(1.0,2.065,.08),"wash",.012)
cylinder("Doorknob",(2.62,.96,3.515),(2.62,.96,3.462),.046,"gold")
box("Notice rail",(1.13,1.84,-3.63),(.65,.85,.055),"wood")
box("Job flyer",(1.13,1.84,-3.588),(.53,.73,.018),"paper")
letters("HELP",(1.13,2.02,-3.576),.120,"ink")
letters("WANTED",(1.13,1.89,-3.576),.103,"ink")
letters("DAY SHIFTS",(1.13,1.67,-3.575),.046,"rust")
box("Tear-off line",(1.13,1.61,-3.574),(.37,.008,.004),"rust")
group="Rag rug"
box("Rug",(0,.013,-.14),(2.58,.021,1.73),"rug",.009)
for x in [-1.21,-1.17,1.17,1.21]:
    box("Selvedge",(x,.025,-.14),(.014,.001,1.69),"linen",0)
for z in [-.94,-.90,.62,.66]:
    box("End stripe",(0,.025,z),(2.50,.001,.013),"linen",0)
for i in range(64):
    for z in [-1.035,.758]:
        box("Fringe",(-1.24+i*.039,.014,z),(.012,.009,.066),"linen",0)
for j in range(5):
    x=(j-2)*.44
    for flip in (-1,1):
        for side in (-1,1):
            o=box("Woven motif",(x+side*.049,.026,-.14+flip*.045),(.13,.002,.012),"gold",0)
            o.rotation_euler.z=side*flip*math.pi/4
group="Packing boxes"
for x,z,w,h,d in [(-3.71,1.10,.69,.47,.60),(-3.60,1.71,.64,.66,.55),(-3.66,1.11,.52,.32,.48)]:
    y=.47+h/2 if h==.32 else h/2
    furniture("Box",(x,y,z),(w,h,d),"carton")
    box("Tape",(x,y+h/2+.002,z),(.071,.004,d*.99),"tape",0)
    box("Tape tab",(x,y+h/2-.073,z+d/2+.002),(.071,.15,.005),"tape",0)
group="Pendant"
cylinder("Flex",(0,3.18,-.71),(0,2.85,-.71),.01,"ink")
cylinder("Shade",(0,2.69,-.71),(0,2.85,-.71),.23,"wash",.064)
cylinder("Diffuser",(0,2.684,-.71),(0,2.690,-.71),.21,"cream")
for name,obs in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.context.object.name=name
out=root/"game/room";out.mkdir(parents=True,exist_ok=True)
(out/"collision.json").write_text(json.dumps(colliders,indent=2))
bpy.ops.export_scene.gltf(filepath=str(out/"apartment.glb"),export_format="GLB",export_yup=True)

