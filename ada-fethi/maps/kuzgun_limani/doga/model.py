# blender -b -t 2 -P model.py
import bpy, random, math, bmesh, os
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from math import pi, sin, cos
bpy.ops.wm.read_factory_settings(use_empty=True)
variant=int(os.getenv("KUZGUN_VARIANT","0"))
random.seed(211+variant*7919)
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
    for k,(i,j) in enumerate(zip(rim,rim[1:])):
        v=(a.z+.17)*2.3
        u=.17*k
        h=(b-a).length*2.3
        face(name,[a+i,a+j,b+j*.76,b+i*.76],[(u,v),(u+.17,v),(u+.17,v+h),(u,v+h)])
def leaf(name,p,az,l,slope):
    d=radial(az)
    # Anchor the photographed petiole, including its offset in the atlas.
    lateral=d.cross(up)
    axis=(d+up*slope).normalized()
    width=l*(.405 if name=='Rubus' else .33)
    offset=.59 if name=='Rubus' else .605
    roll=r(-.38,.38)
    def point(x,t):
        span=2*width*(x-offset)
        return p+axis*l*t+lateral*span+up*(l*.092*sin(pi*t)+span*roll)
    for y in [0,.5]:
        face(name,[point(u,v) for u,v in [(0,y),(1,y),(1,y+.5),(0,y+.5)]],
             [(0,y),(1,y),(1,y+.5),(0,y+.5)])
def berry(name,p):
    scale=r(.38,.44)
    rings=[]
    for z,w in [(-.028,.012),(-.014,.025),(.008,.026),(.023,.016)]:
        rings.append([p+(up*z+radial(i*pi/3)*w*r(.97,1.03))*scale for i in range(6)])
    for j in range(3):
        for i in range(6):
            a,b=rings[j],rings[j+1]
            u=0.12+i*.76/6
            face(name,[a[i],a[(i+1)%6],b[(i+1)%6],b[i]],[(u,j/3),(u+.76/6,j/3),(u+.76/6,(j+1)/3),(u,(j+1)/3)])
    face(name,rings[0][::-1])
    face(name,rings[-1])
# Each cane owns a sector; taper continuous rings along its centreline.
def cane(name,path,radius):
    last=None
    height=0.0
    start=r(0,1)
    for j,p in enumerate(path):
        axis=(path[min(j+1,len(path)-1)]-path[max(0,j-1)]).normalized()
        u=axis.cross(V((1,0,0))).normalized()
        v=axis.cross(u)
        w=radius*(1-.8*j/(len(path)-1))
        ring=[p+w*(u*cos(k*pi/2)+v*sin(k*pi/2)) for k in range(4)]
        if last:
            end=height+(p-path[j-1]).length*1.86
            for k in range(4):
                x=start+.085*k
                face(name,[last[k-1],last[k],ring[k],ring[k-1]],[(x,height),(x+.085,height),(x+.085,end),(x,end)])
            height=end
        last=ring

def crown(stem,count,phase):
    # One continuous fluted collar sunk below the terrain. Shared upper
    # junctions feed all the canes rather than parallel stems in the soil.
    rings=[]
    for z,width in [(-.115,.098),(.003,.064),(.055,.044),(.096,.029),(.119,.011)]:
        rings.append([radial(phase+pi*k/count)*width*(1+.12*cos(pi*k))+up*z for k in range(2*count)])
    for a,b in zip(rings,rings[1:]):
        for k in range(2*count):
            u=k/(2*count)
            v=(k+1)/(2*count)
            face(stem,[a[k-1],a[k],b[k],b[k-1]],[(u,a[k].z*2),(v,a[k].z*2),(v,b[k].z*2),(u,b[k].z*2)])
    face(stem,rings[-1])
    face(stem,rings[0][::-1])
    for k in range(5):
        d=radial(phase+k*2*pi/5)
        cane(stem,[d*.018+up*.047,d*.063+up*.007,d*.128-up*.063],.014)

for bramble in [True,False]:
    kind='Rubus' if bramble else 'Ageratina'
    stem=kind+'Stem'
    count=(7+variant%3) if bramble else (8+variant%4)
    bearing=[int(k*count/5) for k in range(5)]
    phase=r(-.45,.45)
    crown(stem,count,phase)
    for i in range(count):
        az=2*pi*i/count+r(-.105,.105)+phase
        d=radial(az)
        h=(r(.97,1.29) if i in bearing else r(.60,.86)) if bramble else r(.88,1.32)
        spread=r(.73,1.03) if bramble else r(.42,.68)
        bend=r(-.09,.09)
        arch=r(2.07,2.49)
        path=[]
        for j in range(13):
            t=(j+r(-.19,.19))/12 if 0<j<12 else j/12
            arc=sin(t*arch) if bramble else t
            q=radial(az+1.57)*bend*t*t+d*(.014+spread*(t**1.22))+up*(h*arc+.072)
            path.append(q)
        cane(stem,path,.013 if bramble else .011)
        for j in range(1,13):
            q=path[j]
            # Alternate on Rubus, opposite decussate pairs on Ageratina.
            age=1.0-.34*max(0,(j-9)/3)
            slope=r(-.21,.52)+.35*(j/12)**3
            if bramble:
                side=az+(-1 if j%2 else 1)*r(.72,1.25)
                shoot=q+radial(side)*r(.039,.068)+up*.033
                twig(stem,q,shoot,.0022)
                leaf(kind,shoot,side,r(.148,.194)*age,slope)
                if j in (2,4,6,8,10):
                    fork=q+radial(az)*.067+up*r(.075,.123)
                    twig(stem,q,fork,.0026)
                    for turn in (-.94,.81):
                        leaf(kind,fork,az+turn,r(.126,.176),r(.22,.82))
                elif j<12:
                    leaf(kind,q,az+r(-.3,.3),r(.135,.172),slope-.26)
            else:
                side=az+(j%2)*pi/2+r(-.135,.135)
                for a in [side,side+pi]:
                    leaf(kind,q,a,r(.094,.137)*age,slope+.22)
                if j in (2,4,6,8,10):
                    tip=q+radial(az)*.105+up*.145
                    twig(stem,q,tip,.003)
                    for a in [az-.85,az+.85]:
                        leaf(kind,tip,a,r(.096,.126),r(.25,.71))
        # Basal laterals fill the lower skirt without enlarging leaves.
        branch_rng=random.Random(6403+variant*107+i)
        for j in (2,5):
            angle=az+(.26 if j==2 else -.21)
            length=branch_rng.uniform(.28,.44) if j==2 else branch_rng.uniform(.19,.29)
            base=path[j]
            side_path=[base+radial(angle)*length*u+up*(.11*u+.06*sin(u*pi)) for u in (0,.33,.66,1)]
            cane(stem,side_path,.0047)
            for m,point in enumerate(side_path[1:]):
                for sign in (-1,1):
                    direction=angle+sign*(1.18-m*.27)
                    size=(.152 if bramble else .116)*branch_rng.uniform(.83,1.04)
                    leaf(kind,point,direction,size,branch_rng.uniform(-.28,.66))
        if bramble and i in bearing:
            end=path[-1]+d*.084-up*.045
            twig(stem,path[-1],end,.0023)
            group='Fruit'+str(bearing.index(i))
            for k in range(4):
                fruit=end+radial(k*2.4)*.017-up*(.018+k*.011)
                twig(group,end,fruit+up*.009,.0011)
                berry(group,fruit)

# Length, breadth, height, corner roundness, taper, shear.
forms=[(.125,.048,.031,1,.22,.35),(.091,.083,.024,.83,.11,0),
       (.099,.063,.071,.57,.32,-.44),(.123,.077,.023,.45,.14,.22),
       (.073,.065,.056,1,.08,.05),(.119,.057,.046,.67,-.49,.3),
       (.086,.078,.064,.47,-.23,-.2),(.111,.039,.038,.79,.36,-.25)]
for i,(l,b,h,power,taper,shear) in enumerate(forms if not variant else []):
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1)
    for v in bm.verts:
        x,y,z=[math.copysign(abs(a)**power,a) for a in v.co]
        if i in (2,5,6):z=min(z,.64+x*.34-y*.18)
        if i in (3,6,7):x=min(x,.65-y*.36)
        v.co=V((l*(x+shear*y),b*y*(1+taper*x),h*z))*r(.91,1.07)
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
        if name.endswith('Stem'):
            young=min(1,max(0,p.z*1.3))
            color.data[i].color=(f*(.84-.24*young),f*(.75+.23*young),f*(.65-.14*young),1)
        else:
            color.data[i].color=(f,f,f,1)
# Godot assigns the scanned materials separately. Pack them in the editable scene.
from pathlib import Path
import os
base=Path(__file__).resolve().parent
out=Path(os.getenv('KUZGUN_OUTPUT',str(base)))
bpy.ops.export_scene.gltf(filepath=str(out/('doga.glb' if not variant else f'varyant{variant}.glb')),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE')
bpy.data.texts.load(str(base/'KAYNAKLAR.md'))
for obj in bpy.context.scene.objects:
    key=obj.name
    filename={'Rubus':'rubus.png','Ageratina':'ageratina.png'}.get(key)
    if key.startswith('Stone'):
        filename='tas.jpg'
        obj.location=V(((int(key[-1])%4)*.34-.45,-1.24-.28*(int(key[-1])//4),.04))
    elif key.startswith('Ageratina'):obj.location.x=1.15
    else:obj.location.x=-1.05
    if key.startswith('Fruit'):filename='yemis.jpg'
    if key.endswith('Stem'):filename='kabuk.jpg'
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/f'Kuzgun-Doga{variant}.blend'))
