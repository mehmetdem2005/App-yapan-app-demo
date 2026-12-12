"""Audit the committed Ada Fethi character GLB in Blender CI.

This is deliberately an inspection-only first pass: it never overwrites the
source GLB. It inventories the rig, animation actions, mesh objects and
vertex-group coverage, then renders sampled frames from external and
first-person-style cameras when an action exists.
"""
import bpy
import json
import math
import os
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "characters" / "erkek_baslangic" / "erkek_baslangic.glb"
OUT = ROOT / "dist" / "axe-rig-audit"
OUT.mkdir(parents=True, exist_ok=True)
REPORT = OUT / "rig-audit.json"
if not SOURCE.is_file():
    raise SystemExit(f"Character GLB missing: {SOURCE}")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SOURCE))

scene = bpy.context.scene
# Headless GitHub runners use Blender 4.0 without a display.
scene.render.engine = "CYCLES"
scene.cycles.samples = 2
scene.cycles.max_bounces = 2
scene.cycles.use_denoising = False
scene.render.resolution_x = 640
scene.render.resolution_y = 640
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.render.resolution_percentage = 70
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.color_mode = "RGBA"

armatures = [o for o in bpy.data.objects if o.type == "ARMATURE"]
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
actions = list(bpy.data.actions)

def v3(v):
    return [round(float(x), 5) for x in v]

rigs = []
for arm in armatures:
    bones = []
    for b in arm.data.bones:
        bones.append({
            "name": b.name,
            "parent": b.parent.name if b.parent else None,
            "head_local": v3(b.head_local),
            "tail_local": v3(b.tail_local),
            "length": round(float(b.length), 5),
            "deform": bool(b.use_deform),
        })
    rigs.append({"object": arm.name, "bone_count": len(bones), "bones": bones})

mesh_info = []
for obj in meshes:
    groups = [g.name for g in obj.vertex_groups]
    mesh_info.append({
        "object": obj.name,
        "vertices": len(obj.data.vertices),
        "polygons": len(obj.data.polygons),
        "vertex_groups": groups,
        "armature_modifiers": [m.object.name for m in obj.modifiers
                               if m.type == "ARMATURE" and m.object],
        "world_bounds": {
            "min": v3([min((obj.matrix_world @ Vector(c))[i] for c in obj.bound_box)
                       for i in range(3)]),
            "max": v3([max((obj.matrix_world @ Vector(c))[i] for c in obj.bound_box)
                       for i in range(3)]),
        }
    })

action_info = []
for action in actions:
    action_info.append({
        "name": action.name,
        "frame_start": int(math.floor(action.frame_range[0])),
        "frame_end": int(math.ceil(action.frame_range[1])),
        "fcurves": len(action.fcurves) if hasattr(action, "fcurves") else None,
    })

# Compute an overall character bound for framing.
depsgraph = bpy.context.evaluated_depsgraph_get()
all_points = []
for obj in meshes:
    for corner in obj.bound_box:
        all_points.append(obj.matrix_world @ Vector(corner))
if not all_points:
    raise SystemExit("No mesh geometry found in imported character GLB.")
mins = Vector((min(p.x for p in all_points), min(p.y for p in all_points), min(p.z for p in all_points)))
maxs = Vector((max(p.x for p in all_points), max(p.y for p in all_points), max(p.z for p in all_points)))
center = (mins + maxs) * 0.5
size = max(maxs - mins)
if size <= 0:
    size = 2.0

def aim(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

def make_camera(name, location, target, lens=50):
    data = bpy.data.cameras.new(name)
    cam = bpy.data.objects.new(name, data)
    scene.collection.objects.link(cam)
    cam.location = location
    cam.data.lens = lens
    aim(cam, target)
    return cam

external = make_camera("QA_ThirdPerson", center + Vector((size * 2.4, -size * 3.0, size * 1.3)), center)
# A first-person inspection camera is placed near the upper torso, looking
# forward along the model's local +Y axis; orientation is explicitly reported
# as an assumption and must be validated against the character's forward axis.
first_person = make_camera("QA_FirstPerson", center + Vector((0, -size * 0.08, size * 0.12)),
                           center + Vector((0, size * 2.0, size * 0.12)), lens=28)

scene.camera = external
scene.render.image_settings.file_format = "PNG"

def frame_samples(start, end):
    if end <= start:
        return [start]
    return sorted({round(start + (end-start)*i/11) for i in range(12)})

rendered = []
for action in actions:
    start = int(math.floor(action.frame_range[0]))
    end = int(math.ceil(action.frame_range[1]))
    samples = frame_samples(start, end)
    # Attach the action to every armature that has an animation data slot.
    for arm in armatures:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = action
    for frame in samples:
        scene.frame_set(frame)
        for view_name, camera in (("third_person", external), ("first_person", first_person)):
            scene.camera = camera
            scene.render.filepath = str(OUT / f"{action.name}_{frame:04d}_{view_name}.png")
            bpy.ops.render.render(write_still=True)
            rendered.append({"action": action.name, "frame": frame, "view": view_name,
                             "file": Path(scene.render.filepath).name})

# Restore default pose and save a copy of the imported scene for inspection.
scene.camera = external
scene.frame_set(scene.frame_start)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "source-inspection-copy.blend"))

report = {
    "source": str(SOURCE.relative_to(ROOT)),
    "source_unchanged": True,
    "armatures": rigs,
    "meshes": mesh_info,
    "actions": action_info,
    "rendered_frames": rendered,
    "bounds_world": {"min": v3(mins), "max": v3(maxs), "center": v3(center), "size": round(float(size), 5)},
    "first_person_camera_forward_axis_assumption": "local +Y; validate before trusting first-person framing",
    "checks": {
        "has_armature": bool(armatures),
        "has_mesh": bool(meshes),
        "has_actions": bool(actions),
        "all_meshes_have_armature_modifier": all(any(m.type == "ARMATURE" for m in o.modifiers) for o in meshes) if armatures else False,
    },
    "note": "This first CI pass inventories and renders the committed GLB. It does not alter weights or claim self-intersection repair."
}
REPORT.write_text(json.dumps(report, indent=2), encoding="utf-8")
print(json.dumps({"report": str(REPORT), "armatures": len(armatures), "meshes": len(meshes),
                  "actions": len(actions), "renders": len(rendered)}, indent=2))
