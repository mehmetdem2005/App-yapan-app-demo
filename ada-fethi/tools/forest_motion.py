"""Blender 4.3, run with blender -b -P tools/forest_motion.py.
Editable motion controls are in Blender space. Values baked for Godot are Y-up.
The controls drive a runtime rig so the contact constraint can follow real trees.
"""
import bpy
import json
import math
from pathlib import Path
from mathutils import Vector, Matrix, Euler

OUT = Path(__file__).resolve().parents[1] / "assets/characters"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 60
scene.frame_start = 0
scene.frame_end = 96

def xyz(p):
    x,y,z = p
    return x,-z,y

def surface(name, hex_color, metal=0.0, rough=.5):
    mat = bpy.data.materials.new(name)
    rgb = tuple((x/255)**2.2 for x in bytes.fromhex(hex_color))
    mat.diffuse_color = (*rgb,1)
    mat.metallic = metal
    mat.roughness = rough
    return mat

wood = surface('Oiled ash','995232')
grain = surface('Ash stripes','ae6938')
leather = surface('Leather','502a20')
welt = surface('Seam','824730')
steel = surface('Forged','455060',.48,.33)
rim = surface('Highlight','cddae4',.64,.23)
brass = surface('Ferrule','bd874b',.42,.44)

def loft(name,rings,materials,indices,bevel=0):
    n=len(rings[0])
    vertices=[xyz(v) for r in rings for v in r]
    faces=[tuple(reversed(range(n)))]
    colors=[0]
    for row in range(len(rings)-1):
        for col in range(n):
            a=row*n+col
            b=row*n+(col+1)%n
            faces.append((a,b,b+n,a+n))
            colors.append(indices(row,col))
    faces.append(tuple(range(len(vertices)-n,len(vertices))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    for m in materials:
        mesh.materials.append(m)
    for poly,idx in zip(mesh.polygons,colors):
        poly.material_index=idx
    ob=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active=ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    if bevel:
        mod=ob.modifiers.new('Rounded silhouettes','BEVEL')
        mod.width=bevel
        mod.segments=3
        bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.select_set(False)
    return ob

def rings(points):
    return [[(r*math.cos(t),h,z+r*1.12*math.sin(t))
        for t in (2*math.pi*i/20 for i in range(20))] for h,r,z in points]

loft("Ash",rings([(-.218,.028,-.01),(-.20,.029,-.008),(-.17,.022,0),
     (.22,.020,0),(.39,.022,.007),(.49,.03,.002),(.62,.028,0)]),
     [wood,grain],lambda i,j:int(j in (2,3,8,11,13,18)),.002)
wrap=[]
for i in range(12):
    y=-.172+i*.027
    wrap.extend([(y,.022,0),(y+.002,.023,0),(y+.025,.023,0)])
loft('Wrap',rings(wrap),[leather,welt],lambda i,j:int(i%3==0))
for y,r in [(-.19,.028),(.16,.022),(.456,.03),(.472,.031)]:
    loft("Trim",rings([(y,r,0),(y+.009,r,0)]),[brass],lambda i,j:0,.001)
# Tapered silhouette and a narrow highlighted border.
profile=[(-.092,.035,.503,.602),(-.05,.036,.496,.606),(.026,.04,.494,.608),
         (.083,.027,.481,.618),(.145,.012,.435,.64),(.168,.004,.429,.642)]
loft("Head",[[(-r,a,z),(r,a,z),(r,b,z),(-r,b,z)] for z,r,a,b in profile],
     [steel,rim],lambda i,j:int(i==4),.004)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.join()
prop=bpy.context.object
prop.name='Forester'
bpy.ops.export_scene.gltf(filepath=str(OUT/'forester.glb'),export_animations=False)

def empty(name):
    ob=bpy.data.objects.new(name,None)
    ob.empty_display_type='SPHERE'
    ob.empty_display_size=.055
    scene.collection.objects.link(ob)
    return ob

# Grip, swing angles (pitch, yaw, roll, bank), hips, chest flexion/twist/side,
# right-hand slide, contact weight. Strike centre is retargeted in-engine.
READY=((-0.055,1.075,.325),(55,-12,9,40),(0,.944,-.025),(12,-8,0),.083,0)
clips=[]
for idx,(height,side,bank,twist,reach,delay) in enumerate([
    (1.44,-.228,79,-39,.13,0),
    (1.29,-.286,99,-48,.122,-4),
    (1.51,-.17,70,-30,.158,1),
    (1.38,-.247,87,-43,.137,-2)]):
    clip=[]
    helpers=[empty(f'{idx+1}.{n}') for n in ('Grip','Hips','Chest','Slide','Swing')]
    grip,hips,chest,slide,swing=helpers
    keys={
      0:READY,
      7:((-.067,1.038,.336),(64,-14,12,45),(.023,.92,-.039),(17,-3,2),.085,0),
      24+delay:((side*.9,height-.097,.312),(17,-12,27,bank*.58),(-.061,.956,-.063),(7,twist*.81,7),reach*.93,0),
      33+delay:((side,height,.265),(-14+idx*7,-10,24,bank*.65),(-.068,.97,-.057),(4,twist,8),reach,0),
      38+delay:((side-.018,height-.018,.307),(2+idx*6,-18,31,bank*.72),(-.038,.923,-.024),(14,twist*.89,6),reach,0),
      43:((side-.022,1.064,.429),(56,-28,31,bank*.86),(.008,.808,.01),(38,-23,3),.105,.13),
      46:((-.211,.825,.499),(98,-35,8,bank*.93),(.04,.724,.034),(53,-5,-2),.077,.49),
      48:((-.11,.72,.554),(123,-26,0,bank),(.06,.70,.042),(59,10,-4),.068,1),
      51:((-.105,.70,.55),(124,-25,0,bank+1),(.071,.678,.055),(62,14,-5),.068,1),
      55:((-.119,.742,.53),(119,-28,1,bank),(.058,.705,.042),(58,11,-4),.07,.88),
      61+idx:((-.155,.74,.47),(119,-32,2,bank-4),(.018,.725,.027),(52,3,-2),.071,.53),
      72+idx:((-.13,.89,.35),(93,-23,12,bank*.85),(-.035,.824,-.048),(36,-10,2),.082,0),
      88:((-.051,1.091,.329),(52,-11,8,39),(-.008,.94,-.028),(11,-9,0),.084,0),
      96:READY}
    for frame,(p,rot,h,body,hand,w) in keys.items():
        for obj,loc in zip(helpers,(xyz(p),xyz(h),body,(hand,w,rot[3]),rot[:3])):
            obj.location=loc
            obj.keyframe_insert(data_path='location',frame=frame)
    for ob in helpers:
        for fc in ob.animation_data.action.fcurves:
            for key in fc.keyframe_points:
                key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
    for frame in range(97):
        scene.frame_set(frame)
        x,z,y=grip.location
        hx,hz,hy=hips.location
        sample=[x,y,-z,*swing.location,slide.location.z,hx,hy,-hz,*chest.location,*slide.location[:2]]
        clip.append([round(v,6) for v in sample])
        # Each take occupies its own range on the Blender timeline for review.
        a,b,c,d=[math.radians(v) for v in sample[3:7]]
        rot=Euler((a,b,c),'ZXY').to_matrix()@Matrix.Rotation(d,3,'Y')
        basis=Matrix.Rotation(math.pi/2,3,'X')
        prop.location=grip.location
        prop.rotation_mode='QUATERNION'
        prop.rotation_quaternion=(basis@rot@basis.transposed()).to_quaternion()
        for path in ['location','rotation_quaternion']:
            prop.keyframe_insert(data_path=path,frame=frame+idx*100)
    clips.append(clip)
scene.frame_end=396
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/ada-controls.blend')
(OUT/'forest_motion.json').write_text(json.dumps(clips,separators=(',',':')))
