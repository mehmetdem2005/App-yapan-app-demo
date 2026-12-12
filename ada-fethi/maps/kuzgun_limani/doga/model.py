# blender -b -t 2 -P model.py
import bpy, random, math, bmesh
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from math import pi, sin, cos
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(211)
r=random.uniform
up=V((0,0,1))
def radial(a):return V((cos(a),sin(a),0))
parts={}
def face(name,vs,uv=None):
    verts,faces,tex=parts.setdefault(name,([],[],[]))
    faces.append(list(range(len(verts),len(verts)+len(vs))))
    verts.extend(vs)
    tex.extend(uv or [(p.x+p.z*.4,p.y+p.z*.7) for p in vs])
def twig(name,a,b,w):
    d=(b-a).normalized()
    u=d.orthogonal().normalized()*w
    v=d.cross(u)
    rim=[u*cos(i*pi/2)+v*sin(i*pi/2) for i in range(5)]
    for i,j in zip(rim,rim[1:]):face(name,[a+i,a+j,b+j*.76,b+i*.76])
def leaf(name,p,az,l,slope):
    d=radial(az)
    w=d.cross(up)*l*(.39 if name=='Rubus' else .32)
    tip=p+(d+up*slope).normalized()*l
    mid=(p+tip)*.5+up*l*.14
    for a,b,c,e,y in [(p,mid,.48,1,0),(mid,tip,1,.73,.5)]:
        # full rectangular UV, curved midrib
        face(name,[a-w,a+w,b+w,b-w],[(0,y),(1,y),(1,y+.5),(0,y+.5)])
def berry(name,p):
    rings=[]
    for z,w in [(-.028,.012),(-.014,.025),(.008,.026),(.023,.016)]:
        rings.append([p+up*z+radial(i*pi/3)*w*r(.94,1.06) for i in range(6)])
    for j in range(3):
        for i in range(6):
            a,b=rings[j],rings[j+1]
            u=0.12+i*.76/6
            face(name,[a[i],a[(i+1)%6],b[(i+1)%6],b[i]],[(u,j/3),(u+.76/6,j/3),(u+.76/6,(j+1)/3),(u,(j+1)/3)])
    face(name,rings[0][::-1])
    face(name,rings[-1])
for bramble in [True,False]:
    kind='Rubus' if bramble else 'Ageratina'
    stem=kind+'Stem'
    for i in range(10 if bramble else 13):
        az=i*2.4+r(-.25,.25)
        d=radial(az)
        h=(r(.41,.68) if i%2 else r(.86,1.23)) if bramble else r(.46,.98)
        spread=r(.54,.94) if bramble else r(.23,.6)
        p=d*.05-up*.07
        for j in range(1,7):
            t=j/6
            q=d*spread*(t**1.35)+up*h*(sin(t*2.45) if bramble else t)+radial(az+1.57)*sin(t*4)*.055
            twig(stem,p,q,.012-.007*t)
            p=q
            if j<2 and i%2==0:continue
            side=az+(1 if j%2 else -1)*1.24
            if bramble:
                shoot=q+radial(side)*.12+up*.10
                twig(stem,q,shoot,.005)
                leaf(kind,shoot,side,r(.28,.38),r(-.98,.78))
                leaf(kind,q,side+pi,r(.23,.33),r(-.9,.45))
                leaf(kind,shoot,side+1.35,r(.19,.29),r(-.7,.9))
                if i%2==0 and j==5:
                    end=q+d*.19-up*.03
                    twig(stem,q,end,.004)
                    for k in range(4):
                        fruit=end+radial(k*2.4)*.034-up*(.028+k*.018)
                        twig(stem,end,fruit,.002)
                        berry('Fruit'+str(i//2),fruit)
            else:
                shoot=q+radial(side)*.115+up*.08
                twig(stem,q,shoot,.004)
                for a in [side,side+pi]:
                    leaf(kind,q,a,r(.165,.25),r(-.6,.52))
                    leaf(kind,shoot,a+1.57,r(.14,.21),r(-.27,.8))
for i in range(4):
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1)
    for v in bm.verts:
        v.co*=r(.83,1.12)
        v.co.x*=.105
        v.co.y*=.067+i*.007
        v.co.z*=.038+i*.007
        v.co.x+=v.co.z*.3
    for f in bm.faces:
        face('Stone'+str(i),[v.co.copy() for v in f.verts],[(v.co.x*2.2+.21*i,v.co.y*2.2+.5) for v in f.verts])
    bm.free()
for name,(vs,fs,uv) in parts.items():
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vs,[],fs)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    layer=mesh.uv_layers.new()
    for loop in mesh.loops:layer.data[loop.index].uv=uv[loop.vertex_index]
    color=mesh.color_attributes.new(name='AO',type='FLOAT_COLOR',domain='POINT')
    tree=BVHTree.FromPolygons(vs,fs)
    rays=[(radial(i*2.4)+up*(.15+i/8)).normalized() for i in range(12)]
    for i,p in enumerate(vs):
        occlusion=sum(tree.ray_cast(p+d*.002,d,.28)[0]!=None for d in rays)/len(rays)
        f=1-.54*occlusion
        if name.startswith('Stone'): f*=max(.4,min(1,.79+p.z*6))
        color.data[i].color=(f,f,f,1)
# Godot assigns the scanned materials separately. Pack them in the editable scene.
from pathlib import Path
import os
base=Path(__file__).resolve().parent
out=Path(os.getenv('KUZGUN_OUTPUT',str(base)))
bpy.ops.export_scene.gltf(filepath=str(out/'doga.glb'),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE')
bpy.data.texts.load(str(base/'KAYNAKLAR.md'))
for obj in bpy.context.scene.objects:
    key=obj.name
    filename={'Rubus':'rubus.png','Ageratina':'ageratina.png'}.get(key)
    if key.startswith('Stone'):
        filename='tas.jpg'
        obj.location=V((int(key[-1])*.34-.45,-1.24,.04))
    elif key.startswith('Ageratina'):obj.location.x=1.15
    else:obj.location.x=-1.05
    if key.startswith('Fruit'):filename='yemis.jpg'
    mat=bpy.data.materials.new(key)
    mat.use_nodes=True
    graph=mat.node_tree
    bs=graph.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(.15,.085,.039,1)
    if filename:
        tex=graph.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(base/filename),check_existing=True)
        tex.location=(-700,200)
        ao=graph.nodes.new('ShaderNodeVertexColor')
        ao.layer_name='AO'
        ao.location=(-700,-180)
        mul=graph.nodes.new('ShaderNodeMixRGB')
        mul.blend_type='MULTIPLY'
        mul.inputs[0].default_value=1
        mul.location=(-290,200)
        graph.links.new(tex.outputs[0],mul.inputs[1])
        graph.links.new(ao.outputs[0],mul.inputs[2])
        graph.links.new(mul.outputs[0],bs.inputs['Base Color'])
        if filename.endswith('.png'):graph.links.new(tex.outputs[1],bs.inputs['Alpha'])
    obj.data.materials.append(mat)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Kuzgun-Doga.blend'))
