"""Build Ian's skinned mesh and three looping locomotion clips (Blender 5.2)."""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
random.seed(837)
pi, tau = math.pi, math.tau
sin, cos = math.sin, math.cos
scene = bpy.context.scene
scene.render.fps = 30
materials = {}
parts = []


def material(name, color, roughness=.78):
    rgb = [int(color[i:i+2],16)/255 for i in (0,2,4)]
    rgba = tuple(((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in rgb)+(1,)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = rgba
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=rgba
    bs.inputs["Roughness"].default_value=roughness
    materials[name]=mat


for k,v in {
    "skin":"c98d56","lip":"9f603e","crease":"644432","beard":"866244",
    "lid":"bc8051","bag":"aa7553","eye":"f1e6d3","iris":"41342e","pupil":"211e20",
    "hair":"2a242a","lock":"30282b","glint":"fff4df",
    "jersey":"4d5069","rib":"3e4056","hood":"45465d","seam":"56586f",
    "cord":"e7dac2","pants":"645d5b","hem":"554e4e","patch":"847a6d",
    "rubber":"c5b69d","canvas":"686560","lace":"e0d6bd","watch":"333137",
    "dial":"bab79d","shirt":"e4d6c1"
}.items():
    material(k,v,.32 if k in ("eye","iris","pupil","dial") else .8)


def tag(obj, name, mat, bind):
    obj.name=name
    obj.data.materials.append(materials[mat])
    for p in obj.data.polygons:p.use_smooth=True
    parts.append((obj,bind))
    return obj


def subdiv(obj,level):
    if level:
        mod=obj.modifiers.new("Contour","SUBSURF")
        mod.levels=level
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def geometry(name,vertices,faces,mat,bind,level=0):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return subdiv(tag(obj,name,mat,bind),level)


def surface(n,m,closed_ends=True):
    faces=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i)
           for j in range(m-1) for i in range(n)]
    if closed_ends: faces += [tuple(reversed(range(n))),tuple((m-1)*n+i for i in range(n))]
    return faces


def rings(name,rows,mat,bind,n=24,sub=1):
    # Each horizontal section has an offset centre and independent x/y radii.
    verts=[(x+rx*cos(tau*i/n),y+ry*sin(tau*i/n),z)
           for z,x,y,rx,ry in rows for i in range(n)]
    return geometry(name,verts,surface(n,len(rows)),mat,bind,sub)


def oval(name,where,radii,mat,bind,tilt=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=where)
    ob=bpy.context.object
    ob.scale=radii
    ob.rotation_euler.y=tilt
    return tag(ob,name,mat,bind)


def stroke(name,points,radii,mat,bind,n=8,sub=1):
    points=[Vector(p) for p in points]
    vs=[]
    for i,p in enumerate(points):
        d=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        side=d.cross(Vector((0,1,0)))
        if side.length<.01:side=d.cross(Vector((1,0,0)))
        side.normalize()
        normal=d.cross(side)
        r=radii[i]
        a,b=r if isinstance(r,tuple) else (r,r)
        for k in range(n):vs.append(p+side*(a*cos(tau*k/n))+normal*(b*sin(tau*k/n)))
    return geometry(name,vs,surface(n,len(points)),mat,bind,sub)


def band(name,rows,mat,bind,n=24,sub=1):
    return rings(name,[(z,0,y,xr,yr) for z,y,xr,yr in rows],mat,bind,n,sub)


def smooth_pair(z,base,tip,joint,span):
    u=max(0,min(1,(joint+span-z)/(2*span)))
    u=u*u*(3-2*u)
    return {base:1-u,tip:u}


def legbind(s):
    def weights(p):
        if p.z>.82:return smooth_pair(p.z,"pelvis","thigh"+s,.87,.055)
        return smooth_pair(p.z,"thigh"+s,"shin"+s,.48,.075)
    return weights


def armbind(s):
    def weights(p):
        if p.z>1.30:return smooth_pair(p.z,"spine","arm"+s,1.36,.04)
        return smooth_pair(p.z,"arm"+s,"fore"+s,1.10,.059)
    return weights


band("Dropped shoulder fleece",[(.823,0,.185,.12),(.85,0,.230,.153),
     (.94,-.004,.229,.159),(1.08,.008,.204,.144),(1.28,.013,.218,.148),
     (1.353,.021,.207,.136),(1.40,.016,.143,.111),(1.418,.006,.084,.085)],"jersey","spine")
band("Waist rib",[(.812,0,.199,.133),(.823,0,.215,.142),(.857,0,.222,.149),(.866,0,.216,.148)],"rib","pelvis")
band("Cotton collar",[(1.335,0,.134,.103),(1.39,0,.12,.114),(1.423,0,.086,.085)],"shirt","spine")
band("Neck",[(1.377,.006,.065,.07),(1.44,0,.070,.067),(1.53,-.004,.080,.075),(1.58,-.006,.082,.080)],"skin","spine")
# Crescent hood rolls around the back; a split front frames the tee.
for side in (-1,1):
    stroke("Folded hood",[(0,.136,1.252),(side*.101,.12,1.29),(side*.159,.075,1.39),
        (side*.128,-.06,1.407),(side*.076,-.113,1.365),(0,-.136,1.307)],
        [(.078,.05),(.10,.057),(.071,.056),(.053,.049),(.030,.038),(.009,.015)],"hood","spine",14)
    x=side*.052
    stroke("Hood cord",[(x,-.144,1.332),(x*1.09,-.163,1.26),(x*1.14,-.159,1.18)],
           [.007,.006,.005],"cord","spine")
    oval("Cord knot",(x*1.14,-.160,1.179),(.010,.010,.012),"cord","spine")
# A broad pouch with sloped entries and visible twin-needle topstitching.
rings("Kangaroo pouch",[(.867,0,-.131,.128,.026),(.88,0,-.14,.164,.029),
    (.926,0,-.148,.162,.029),(.999,0,-.137,.103,.024),(1.008,0,-.131,.09,.019)],"hood","spine")
for k in (-1,1):
    stroke("Pocket welt",[(k*.155,-.157,.894),(k*.142,-.164,.938),(k*.102,-.151,.995)],
           [.005,.006,.004],"seam","spine")
band("Trouser seat",[(.776,.004,.160,.109),(.82,.005,.187,.125),(.89,.004,.18,.119)],"pants","pelvis")

for sign,s in [(1,".L"),(-1,".R")]:
    def sym(rows):return [(z,sign*x,y,rx,ry) for z,x,y,rx,ry in rows]
    rings("Denim"+s,sym([(.135,.123,.015,.071,.071),(.175,.124,.012,.093,.092),
      (.22,.128,.006,.105,.097),(.257,.122,.011,.089,.083),(.31,.123,.018,.095,.083),
      (.45,.120,-.008,.095,.088),(.53,.118,-.008,.09,.091),(.65,.112,.006,.106,.103),
      (.79,.109,.006,.106,.118),(.87,.097,.005,.101,.112)]),"pants",legbind(s))
    rings("Ankle cuff"+s,sym([(.124,.123,.01,.073,.065),(.14,.124,.008,.083,.078),
         (.177,.124,.01,.088,.080)]),"hem","shin"+s)
    rings("Sleeve"+s,sym([(.916,.248,-.018,.052,.053),(.955,.253,-.014,.072,.067),
      (.994,.254,-.004,.070,.068),(1.03,.25,.005,.080,.072),(1.09,.25,.018,.068,.069),
      (1.18,.239,.024,.066,.066),(1.27,.224,.026,.078,.077),(1.34,.206,.023,.079,.077),
      (1.373,.18,.025,.064,.065)]),"jersey",armbind(s))
    rings("Wrist rib"+s,sym([(.885,.25,-.022,.047,.047),(.89,.25,-.02,.055,.051),
                             (.94,.249,-.016,.056,.054)]),"rib","fore"+s)
    hand="hand"+s
    oval("Palm",(sign*.248,-.025,.828),(.044,.037,.067),"skin",hand,-sign*.10)
    for j in range(4):
        y=-.051+j*.018
        x=sign*(.254+j*.001)
        stroke("Finger",[(x,y,.814),(x+sign*.006,y,.775),(x-sign*.007,y-.004,.747+j*.004)],
               [.013,.013,.009],"skin",hand)
    stroke("Thumb",[(sign*.239,-.045,.846),(sign*.218,-.064,.815),(sign*.219,-.059,.788)],
           [.019,.014,.009],"skin",hand)
    if sign==1:
        rings("Watchband",sym([(.865,.248,-.024,.05,.043),(.882,.248,-.022,.05,.044)]),"watch",hand)
        oval("Watch face",(sign*.29,-.034,.872),(.009,.026,.023),"dial",hand)
    foot="foot"+s
    for name,mat,data in [
        ("Sole","rubber",[(.018,.123,-.033,.086,.145),(.025,.123,-.044,.095,.16),(.053,.123,-.044,.096,.16),(.059,.123,-.046,.092,.156)]),
        ("Canvas upper","canvas",[(.050,.123,-.045,.091,.152),(.071,.124,-.051,.091,.148),(.11,.123,-.032,.079,.126),(.155,.123,.012,.079,.079),(.167,.123,.01,.070,.069)])]:
        rings(name+s,sym(data),mat,foot)
    oval("Rubber toe",(sign*.123,-.14,.061),(.083,.065,.039),"rubber",foot)
    for j in range(3):
        y=-.101+j*.028
        z=.096+j*.014
        stroke("Cotton lace",[(sign*.123-.054,y,z-.005),(sign*.123,y-.012,z+.012),
              (sign*.123+.052,y+.003,z-.003)],[.005,.006,.005],"lace",foot)
    if sign==1:
        oval("Denim patch",(sign*.133,-.088,.55),(.057,.009,.068),"patch","thigh"+s)
        for i in range(4):
            stroke("Patch stitch",[(.092+i*.018,-.097,.584),(.101+i*.018,-.097,.584)],[.002,.002],"cord","thigh"+s)
    else:
        for j in range(3):
            stroke("Frayed knee",[(sign*.158,-.081,.46+j*.018),(sign*.125,-.101,.472+j*.017),
                (sign*.085,-.088,.477+j*.014)],[.002,.007,.002],"patch","shin"+s)

# Oval cranium tapers towards Ian's jaw; eye sockets sit on the broadest band.
band("Face",[(1.463,-.038,.048,.046),(1.48,-.044,.093,.083),(1.52,-.043,.134,.111),
    (1.59,-.025,.161,.132),(1.675,-.012,.188,.146),(1.77,-.008,.207,.152),
    (1.855,.003,.208,.16),(1.93,.018,.197,.157),(2.00,.018,.145,.127),
    (2.028,.018,.074,.061)],"skin","head",32,2)
for sign in (-1,1):
    x=sign*.091
    oval("Ear",(sign*.195,.0,1.69),(.045,.037,.074),"skin","head",sign*.12)
    oval("Ear fold",(sign*.215,-.025,1.692),(.021,.016,.045),"lid","head",sign*.15)
    oval("Under eye",(x,-.144,1.746),(.087,.040,.084),"bag","head",sign*.075)
    oval("Eye",(x,-.171,1.767),(.079,.048,.075),"eye","head")
    oval("Iris",(x+.006,-.2158,1.759),(.026,.007,.032),"iris","head")
    oval("Pupil",(x+.006,-.221,1.759),(.017,.004,.025),"pupil","head")
    oval("Catchlight",(x+.012,-.224,1.771),(.005,.002,.006),"glint","head")
    # Upper eyelids conform to the eyeball, leaving the lower white exposed.
    verts=[]
    for j in range(9):
        t=j/8
        angle=.10+(pi*.5-.10)*t
        for k in range(32):
            az=tau*k/32
            verts.append((x+.081*cos(angle)*cos(az),-.171+.050*cos(angle)*sin(az),
                          1.767+.076*sin(angle)+.008*cos(az)*sign))
    geometry("Heavy eyelid",verts,surface(32,9,False),"lid","head")
    stroke("Eyebrow",[(sign*.026,-.169,1.858),(sign*.058,-.175,1.865),
       (sign*.111,-.154,1.87),(sign*.164,-.126,1.85)],
       [(.014,.012),(.022,.013),(.023,.014),(.012,.010)],"hair","head",10)
    stroke("Tired crease",[(sign*.049,-.172,1.695),(sign*.096,-.170,1.683),
          (sign*.144,-.132,1.699)],[.001,.003,.001],"beard","head")
oval("Nose bridge",(0,-.151,1.716),(.032,.039,.066),"skin","head")
oval("Nose tip",(0,-.174,1.692),(.039,.041,.035),"skin","head")
stroke("Resting mouth",[(-.066,-.155,1.583),(-.032,-.167,1.589),
        (.008,-.172,1.59),(.044,-.163,1.587),(.066,-.150,1.578)],
        [.002,.004,.004,.003,.001],"crease","head")
for j in range(33):
    a=random.uniform(-1.2,1.2)
    z=random.uniform(1.506,1.562)
    w=.11+(z-1.50)*.68
    x=w*sin(a)
    y=-.043-(.10+(z-1.50)*.48)*cos(a)
    stroke("Stubble",[(x,y-.002,z),(x+.002,y-.004,z+.007)],[.0014,.001],"beard","head",5,0)

# Asymmetric cap with a low nape and layered, directional forelocks.
verts=[]
for j in range(11):
    for i in range(40):
        a=tau*i/40
        edge=1.67+.59*sin(a)
        t=.018+(edge-.018)*j/10
        verts.append((.219*cos(a)*sin(t),.013+.178*sin(a)*sin(t),1.814+.231*cos(t)))
mesh=geometry("Hair cap",verts,[tuple(reversed(f)) for f in surface(40,11)],"hair","head",1)
for j in range(16):
    a=tau*j/16
    if sin(a)<-.48:continue
    top=(.132*cos(a-.36),.018+.11*sin(a-.36),1.992)
    mid=(.211*cos(a-.16),.016+.17*sin(a-.16),1.905)
    end=(.221*cos(a+.15),.02+.173*sin(a+.15),1.70+.052*max(0,-sin(a))+.032*cos(3*a))
    stroke("Nape lock",[top,mid,end],[(.040,.036),(.068,.055),(.004,.004)],"lock" if j%3==0 else "hair","head",12,2)
for idx,(p,q,r) in enumerate([
    ((.052,-.02,2.031),(-.046,-.122,2.006),(-.169,-.138,1.86)),
    ((.079,-.018,2.036),(.008,-.128,2.014),(-.078,-.186,1.892)),
    ((.083,-.021,2.037),(.148,-.104,1.998),(.208,-.096,1.872)),
    ((-.004,.038,2.033),(-.118,-.070,2.010),(-.232,-.060,1.920)),
    ((-.057,.045,2.028),(-.161,-.044,1.947),(-.222,-.042,1.796)),
    ((.045,.046,2.029),(.105,.040,2.105),(.042,-.003,2.153)),
    ((.073,.047,2.023),(.124,.075,2.090),(.161,.05,2.104))
]):
    stroke("Swept forelock",[p,q,r],[(.042,.032),(.068,.049),(.003,.003)],
           "lock" if idx in (1,4,6) else "hair","head",14,2)

# A single deform skeleton and one merged skinned mesh. Rigid facial details
# share the head bone; sleeves and trousers blend across their joints.
arm=bpy.data.armatures.new("Ian skeleton")
rig=bpy.data.objects.new("Ian",arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
def bone(name,head,tail,parent=None):
    b=arm.edit_bones.new(name);b.head=head;b.tail=tail
    if parent:b.parent=arm.edit_bones[parent]
bone("pelvis",(0,0,.85),(0,0,1.0))
bone("spine",(0,0,1.0),(0,.012,1.44),"pelvis")
bone("head",(0,.012,1.44),(0,0,1.98),"spine")
for sign,s in [(1,".L"),(-1,".R")]:
    def at(x,y,z):return (x*sign,y,z)
    bone("thigh"+s,at(.11,0,.85),at(.12,-.012,.47),"pelvis")
    bone("shin"+s,at(.12,-.012,.47),at(.123,.012,.143),"thigh"+s)
    bone("foot"+s,at(.123,.012,.143),at(.123,-.14,.06),"shin"+s)
    bone("arm"+s,at(.179,.019,1.358),at(.252,.016,1.09),"spine")
    bone("fore"+s,at(.252,.016,1.09),at(.249,-.022,.89),"arm"+s)
    bone("hand"+s,at(.249,-.022,.89),at(.251,-.026,.759),"fore"+s)
bpy.ops.object.mode_set(mode="OBJECT")
for ob,bind in parts:
    groups={}
    def vg(name):
        if name not in groups:groups[name]=ob.vertex_groups.new(name=name)
        return groups[name]
    if isinstance(bind,str):vg(bind).add(list(range(len(ob.data.vertices))),1,"REPLACE")
    else:
        for v in ob.data.vertices:
            for b,w in bind(ob.matrix_world@v.co).items():
                if w>0:vg(b).add([v.index],w,"REPLACE")
bpy.ops.object.select_all(action="DESELECT")
for o,_ in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0][0]
bpy.ops.object.join()
body=bpy.context.object
body.name="Ian skin and clothing"
body.parent=rig
mod=body.modifiers.new("Skeleton","ARMATURE");mod.object=rig
rig.animation_data_create()
# Rotate about anatomical axes in armature space, independent of each bone's roll.
from mathutils import Quaternion
def pose(name,pitch=0,roll=0,twist=0):
    b=rig.pose.bones[name]
    rest=b.bone.matrix_local.to_quaternion()
    q=Quaternion((1,0,0),pitch) @ Quaternion((0,1,0),roll) @ Quaternion((0,0,1),twist)
    b.rotation_quaternion=rest.inverted()@q@rest
    b.keyframe_insert(data_path="rotation_quaternion",frame=frame)
def translate(name,offset):
    b=rig.pose.bones[name]
    b.location=b.bone.matrix_local.to_quaternion().inverted()@Vector(offset)
    b.keyframe_insert(data_path="location",frame=frame)
for clip,length in [("Idle",90),("Walk",30),("Run",21)]:
    run=clip=="Run"
    move=clip!="Idle"
    action=bpy.data.actions.new(clip)
    rig.animation_data.action=action
    for frame in range(1,length+2):
        a=tau*(frame-1)/length
        stride=(.67 if run else .46) if move else 0
        translate("pelvis",(.011*cos(a) if move else 0,0,(.028 if run else .016)*(1-cos(2*a)) if move else .004*sin(a)))
        pose("pelvis",0,.025*cos(a) if move else 0,.045*sin(a) if move else 0)
        pose("spine",.11 if run else .025+.014*cos(a),0,-.065*sin(a) if move else 0)
        pose("head",-.055 if run else -.014*cos(a),.013*cos(a),.019*sin(a))
        for sign,s in [(1,".L"),(-1,".R")]:
            phase=a+(pi if sign<0 else 0)
            thigh=-stride*cos(phase)
            knee=(.16+(.91 if run else .49)*max(0,-sin(phase))) if move else .034
            pose("thigh"+s,thigh)
            pose("shin"+s,knee)
            pose("foot"+s,-.72*(thigh+knee) if move else -.034)
            pose("arm"+s,-.79*thigh if move else .018*sin(a),sign*.03)
            pose("fore"+s,(-.75 if run else -.20)-.10*sin(phase) if move else -.085)
            pose("hand"+s,.045*sin(phase) if move else 0)
    track=rig.animation_data.nla_tracks.new();track.name=clip
    track.strips.new(clip,1,action)
    track.mute=True
    rig.animation_data.action=None
for track in rig.animation_data.nla_tracks:track.mute=False
scene.frame_set(1)
out=root/"game/ian";out.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out/"ian.glb"),export_format="GLB",
    export_yup=True,export_animation_mode="NLA_TRACKS",export_force_sampling=True)

