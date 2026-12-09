Warning: truncated output (original token count: 1269)
Total output lines: 108

import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
SOURCE = os.path.join(ASSETS, "source")
os.makedirs(SOURCE, exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.materials, bpy.data.meshes, bpy.data.armatures, bpy.data.actions):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)


def material(name, color, roughness=0.82):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def ellipsoid(name, location, scale, mat, segments=10, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    return obj


def cylinder_between(name, a, b, radius_a, radius_b, mat, vertices=7):
    a, b = Vector(a), Vector(b)
    vec = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius_a, radius2=radius_b,
                                     depth=vec.length, location=(a + b) * 0.5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = 'QUATERNION'
    obj.rotation_quaternion = vec.to_track_quat('Z', 'Y')
    obj.data.materials.append(mat)
    return obj


def make_tree():
    clear_scene()
    bark = material("Bark | warm island pine", (0.23, 0.14, 0.075))
    bark_light = material("Bark | sunlit ridges", (0.36, 0.23, 0.12))
    greens = [material("Pine | " + label, color) for label, color in [
        ("deep", (0.12, 0.27,…269 tokens truncated…es read as Mediterranean pine from a phone-sized
    # screen; each is a short hexagonal cone with an offset crown, not round blobs.
    crowns = [((-0.70,2.16,0.15),1.15,0.56,(-0.36,1.0,0.10)),
              ((0.75,2.30,-0.05),1.12,0.55,(0.37,1.0,-0.08)),
              ((-0.55,2.55,0.24),1.05,0.53,(-0.25,1.0,0.18)),
              ((0.70,2.72,0.08),1.03,0.51,(0.28,1.0,0.05)),
              ((-0.16,2.88,-0.18),0.96,0.52,(-0.06,1.0,-0.12)),
              ((0.26,3.17,0.12),0.78,0.43,(0.08,1.0,0.04)),
              ((-0.02,3.47,0.05),0.72,0.38,(0.0,1.0,0.0))]
    for i, (center,height,radius,direction) in enumerate(crowns):
        bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=radius, radius2=0.045,
                                       depth=height, location=center)
        obj=bpy.context.object; obj.name="Aleppo pine needle crown"
        obj.data.materials.append(greens[[1,0,2,1,3,2,2][i]])
        obj.rotation_mode='QUATERNION'
        obj.rotation_quaternion=Vector(direction).to_track_quat('Z','Y')
    # Join the tree into one mesh so the demo uses one draw call per tree type.
    bpy.ops.object.select_all(action='DESELECT')
    for obj in bpy.context.scene.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
    bpy.ops.object.join()
    tree = bpy.context.object
    tree.name = "AleppoPine_LowPoly"
    tree.location = (0, 0, 0)
    # Blender's native vertical axis is Z; the generator shapes its tree along Y.
    # Bake that quarter-turn before glTF export so Godot receives an upright trunk.
    tree.rotation_euler.x = math.radians(90)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ASSETS, "aleppo_pine.glb"), export_format='GLB',
                              export_apply=True, export_yup=True, export_materials='EXPORT')
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE, "aleppo_pine.blend"))



make_tree()
