"""Check the four contact markers on the in-game GLB, without saving changes."""
from pathlib import Path
import bpy
from mathutils import Vector

source = Path(__file__).resolve().parents[3] / "ada-fethi/assets/characters/woodcutter.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
body = next(obj for obj in bpy.context.scene.objects if obj.type == "MESH" and obj.name == "model")
rig = body.find_armature()
print("Rig",rig.name,"bones",len(rig.data.bones),"mesh vertices",len(body.data.vertices))
# Find by rest coordinates since the two importers number vertices differently.
for key, x, y, z in [
    ("Left heel",0.147725,0,-0.087680),
    ("Left fore",0.188335,0.000708,0.077486),
    ("Right heel",-0.147914,0,-0.087680),
    ("Right fore",-0.188524,0.000708,0.077486),
]:
    target = Vector((x,-z,y))
    vertex = min(body.data.vertices, key=lambda v: (v.co-target).length_squared)
    error = (vertex.co-target).length
    if error > .0001:
        raise ValueError(f"{key} rest marker mismatch {error:.6f} m")
    weights = [(body.vertex_groups[g.group].name,round(g.weight,5)) for g in vertex.groups]
    print(key,vertex.index,weights)
