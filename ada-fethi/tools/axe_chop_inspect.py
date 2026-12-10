import bpy
import json
import math
import os
from mathutils import Vector, Quaternion

ROOT = os.environ.get("GITHUB_WORKSPACE", os.getcwd())
MODEL = os.path.join(ROOT, "ada-fethi/assets/characters/erkek_baslangic/erkek_baslangic.glb")
OUT = os.path.join(ROOT, "dist/axe-qa")
os.makedirs(OUT, exist_ok=True)

def vec(v):
    return [round(float(x), 6) for x in v]

def classify_bone(name):
    n = "".join(c.lower() for c in name if c.isalnum())
    rules = [
        ("pelvis", ("pelvis", "hips", "root")),
        ("spine", ("spine", "chest", "torso")),
        ("neck_head", ("neck", "head", "jaw")),
        ("shoulder", ("shoulder", "clavicle")),
        ("upper_arm", ("upperarm", "uparm", "arm")),
        ("forearm", ("forearm", "lowerarm", "elbow")),
        ("hand", ("hand", "wrist", "palm")),
        ("finger", ("thumb", "index", "middle", "ring", "pinky", "little", "finger")),
        ("thigh", ("thigh", "upleg", "upperleg")),
        ("calf", ("calf", "lowerleg", "leg", "knee")),
        ("foot", ("foot", "ankle")),
        ("toe", ("toe",)),
    ]
    for label, tokens in rules:
        if any(token in n for token in tokens):
            return label
    return "other"

def side_of(name):
    n = name.lower()
    if any(x in n for x in (".l", "_l", "left", " l")):
        return "L"
    if any(x in n for x in (".r", "_r", "right", " r")):
        return "R"
    return "C"

bpy.ops.wm.read_factory_settings(use_empty=True)
if not os.path.isfile(MODEL):
    raise FileNotFoundError(MODEL)

bpy.ops.import_scene.gltf(filepath=MODEL)
scene = bpy.context.scene
armatures = [o for o in scene.objects if o.type == "ARMATURE"]
meshes = [o for o in scene.objects if o.type == "MESH"]

report = {
    "model": os.path.relpath(MODEL, ROOT),
    "blender_version": bpy.app.version_string,
    "armature_count": len(armatures),
    "mesh_count": len(meshes),
    "armatures": [],
    "meshes": [],
    "actions": [],
    "animation_data": {},
}
for arm in armatures:
    bones = []
    for b in arm.data.bones:
        bones.append({
            "name": b.name,
            "category": classify_bone(b.name),
            "side": side_of(b.name),
            "parent": b.parent.name if b.parent else None,
            "deform": bool(b.use_deform),
            "head": vec(b.head_local),
            "tail": vec(b.tail_local),
            "length": round(float(b.length), 6),
            "roll": round(float(b.matrix_local.to_3x3().to_euler().y), 6),
        })
    report["armatures"].append({
        "name": arm.name,
        "object_matrix": [vec(row) for row in arm.matrix_world],
        "bone_count": len(arm.data.bones),
        "deform_bone_count": sum(1 for b in arm.data.bones if b.use_deform),
        "bones": bones,
    })
    ad = arm.animation_data
    if ad:
        report["animation_data"][arm.name] = {
            "active_action": ad.action.name if ad.action else None,
            "nla_tracks": [
                {"name": track.name,
                 "strips": [{"name": strip.name, "action": strip.action.name if strip.action else None,
                             "frame_start": float(strip.frame_start), "frame_end": float(strip.frame_end)}
                            for strip in track.strips]}
                for track in ad.nla_tracks
            ]
        }

for obj in meshes:
    report["meshes"].append({
        "name": obj.name,
        "vertices": len(obj.data.vertices),
        "polygons": len(obj.data.polygons),
        "dimensions": vec(obj.dimensions),
        "vertex_groups": [g.name for g in obj.vertex_groups],
        "material_slots": [slot.material.name if slot.material else None for slot in obj.material_slots],
        "has_armature_modifier": any(m.type == "ARMATURE" for m in obj.modifiers),
    })

for action in bpy.data.actions:
    curves = list(action.fcurves) if hasattr(action, "fcurves") else []
    frames = [kp.co.x for fc in curves for kp in fc.keyframe_points]
    report["actions"].append({
        "name": action.name,
        "fcurve_count": len(curves),
        "keyframe_count": sum(len(fc.keyframe_points) for fc in curves),
        "frame_start": round(min(frames), 3) if frames else None,
        "frame_end": round(max(frames), 3) if frames else None,
        "channels": sorted(set(fc.data_path for fc in curves)),
    })

# Make a neutral studio setup for multi-angle inspection renders.
if meshes:
    bpy.context.view_layer.update()
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for obj in meshes:
        for corner in obj.bound_box:
            p = obj.matrix_world @ Vector(corner)
            mins.x = min(mins.x, p.x); mins.y = min(mins.y, p.y); mins.z = min(mins.z, p.z)
            maxs.x = max(maxs.x, p.x); maxs.y = max(maxs.y, p.y); maxs.z = max(maxs.z, p.z)
    center = (mins + maxs) * 0.5
    size = max((maxs - mins).length, 1.0)
else:
    center, size = Vector((0,0,1)), 3.0

world = bpy.data.worlds.new("Axe QA World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.16, 0.18, 0.21, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
try:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
except (TypeError, ValueError):
    scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 900
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.view_settings.view_transform = "Standard"

def add_area(name, loc, power, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.shape = "DISK"
    data.size = size
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (center - ob.location).to_track_quat("-Z", "Y").to_euler()
    return ob

add_area("Key", center + Vector((size*1.6, -size*2.0, size*1.6)), 1800, size*1.1)
add_area("Fill", center + Vector((-size*1.8, -size*0.7, size*0.7)), 1100, size*1.4)
add_area("Rim", center + Vector((size*0.2, size*1.8, size*1.4)), 2200, size*0.9)

camera_data = bpy.data.cameras.new("QA Camera")
camera = bpy.data.objects.new("QA Camera", camera_data)
scene.collection.objects.link(camera)
scene.camera = camera
camera.data.type = "ORTHO"
camera.data.ortho_scale = size * 1.55
camera.data.lens = 50

views = [
    ("front", Vector((0, -1, 0.10))),
    ("side", Vector((1, 0, 0.08))),
    ("rear", Vector((0, 1, 0.10))),
    ("three_quarter", Vector((1, -1, 0.12))),
]
for name, direction in views:
    camera.location = center + direction.normalized() * size * 2.6
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)

# Save native Blender inspection scene as CI artifact for follow-on animation work.
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "axe_chop_inspection.blend"))
with open(os.path.join(OUT, "rig_report.json"), "w", encoding="utf-8") as f:
    json.dump(report, f, ensure_ascii=False, indent=2)

print("AXE_QA_REPORT=" + json.dumps({
    "armature_count": report["armature_count"],
    "mesh_count": report["mesh_count"],
    "actions": [{"name": a["name"], "frame_start": a["frame_start"], "frame_end": a["frame_end"]} for a in report["actions"]],
    "armatures": [{"name": a["name"], "bone_count": a["bone_count"], "deform_bone_count": a["deform_bone_count"]} for a in report["armatures"]],
}, ensure_ascii=False))
