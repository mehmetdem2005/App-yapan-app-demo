import bpy
import json
import math
import os
from collections import defaultdict
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = os.environ.get("GITHUB_WORKSPACE", os.getcwd())
MODEL = os.path.join(ROOT, "ada-fethi/assets/characters/erkek_baslangic/erkek_baslangic.glb")
OUT = os.path.join(ROOT, "dist/axe-qa/action-probe")
os.makedirs(OUT, exist_ok=True)

def v3(v):
    return [round(float(x), 5) for x in v]

def side_of(name):
    n = name.lower()
    if n.startswith("left") or ".l" in n or "_l" in n:
        return "L"
    if n.startswith("right") or ".r" in n or "_r" in n:
        return "R"
    return "C"

def body_region(name):
    n = name.lower()
    side = side_of(name)
    if "thumb" in n or "index" in n or "middle" in n or "ring" in n or "pinky" in n or "finger" in n:
        return "hand_" + side
    if "forearm" in n or "lowerarm" in n:
        return "forearm_" + side
    if "shoulder" in n or "clavicle" in n:
        return "shoulder_" + side
    if "upperarm" in n or n.endswith("arm") or "uparm" in n:
        return "upperarm_" + side
    if "hand" in n or "wrist" in n or "palm" in n:
        return "hand_" + side
    if "upleg" in n or "thigh" in n:
        return "thigh_" + side
    if "lowerleg" in n or n.endswith("leg") or "calf" in n:
        return "calf_" + side
    if "toe" in n:
        return "toe_" + side
    if "foot" in n or "ankle" in n:
        return "foot_" + side
    if "head" in n:
        return "head"
    if "neck" in n:
        return "neck"
    if any(x in n for x in ("hips", "pelvis", "spine", "chest", "torso")):
        return "torso"
    return "other"

def action_samples(action):
    a, b = action.frame_range
    values = [a, a + (b-a)*0.25, a + (b-a)*0.5, a + (b-a)*0.75, b]
    return sorted(set(int(round(x)) for x in values))

def world_pose_bone(arm, name):
    pb = arm.pose.bones.get(name)
    if not pb:
        return None
    mat = arm.matrix_world @ pb.matrix
    loc, rot, scale = mat.decompose()
    return {"location": v3(loc), "rotation_quaternion": [round(float(x), 6) for x in rot],
            "scale": v3(scale), "head": v3(arm.matrix_world @ pb.head), "tail": v3(arm.matrix_world @ pb.tail)}

bpy.ops.wm.read_factory_settings(use_empty=True)
if not os.path.isfile(MODEL):
    raise FileNotFoundError(MODEL)
bpy.ops.import_scene.gltf(filepath=MODEL)
scene = bpy.context.scene
armatures = [o for o in scene.objects if o.type == "ARMATURE"]
meshes = [o for o in scene.objects if o.type == "MESH"]
if len(armatures) != 1:
    raise RuntimeError(f"Expected one armature, found {len(armatures)}")
arm = armatures[0]
skinned_meshes = [o for o in meshes if any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
if not skinned_meshes:
    raise RuntimeError("No mesh with an Armature modifier was imported")
main_mesh = max(skinned_meshes, key=lambda o: len(o.data.vertices))

# The small unskinned Icosphere is a helper/proxy; keep it in the source copy,
# but exclude it from camera bounds and the body-surface collision analysis.
helper_objects = [o for o in meshes if o != main_mesh]
for obj in helper_objects:
    obj.hide_render = True

# Correct per-body-part bone inventory, retaining every hand/finger bone.
bone_regions = defaultdict(list)
for bone in arm.data.bones:
    bone_regions[body_region(bone.name)].append(bone.name)

# Use only the skinned character mesh to define camera framing.
bpy.context.view_layer.update()
points = [main_mesh.matrix_world @ Vector(c) for c in main_mesh.bound_box]
mins = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
maxs = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
center = (mins + maxs) * 0.5
height = max(float(maxs.z - mins.z), 1.0)

# Neutral studio.
scene.world = bpy.data.worlds.new("Axe Action Probe World")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.12, 0.14, 0.17, 1)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
try:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
except (TypeError, ValueError):
    scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 640
scene.render.resolution_y = 640
scene.render.resolution_percentage = 80
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = False
scene.view_settings.view_transform = "Standard"
if hasattr(scene, "eevee"):
    scene.eevee.taa_render_samples = 16

def add_area(name, location, energy, size):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.shape = "DISK"
    ld.size = size
    ob = bpy.data.objects.new(name, ld)
    scene.collection.objects.link(ob)
    ob.location = location
    ob.rotation_euler = (center - ob.location).to_track_quat("-Z", "Y").to_euler()

add_area("Probe Key", center + Vector((2.5, -3.2, 2.8)), 1300, 2.2)
add_area("Probe Fill", center + Vector((-2.5, -1.5, 1.5)), 900, 2.5)
add_area("Probe Rim", center + Vector((0.2, 2.8, 2.6)), 1600, 1.8)

cam_data = bpy.data.cameras.new("Axe Probe Camera")
camera = bpy.data.objects.new("Axe Probe Camera", cam_data)
scene.collection.objects.link(camera)
scene.camera = camera
camera.data.clip_start = 0.01
camera.data.clip_end = 100.0

def set_third_person(target):
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = height * 1.24
    camera.location = target + Vector((height * 1.8, -height * 2.8, height * 0.85))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()

def set_first_person():
    camera.data.type = "PERSP"
    camera.data.lens = 30
    head = arm.pose.bones.get("Head")
    if head:
        eye = arm.matrix_world @ head.head
    else:
        eye = center + Vector((0, 0, height * 0.92))
    # The character faces local -Y (verified by the foot/toe rest-bone axes).
    camera.location = eye + Vector((0, -0.12, 0.045))
    direction = Vector((0, -1, -0.08))
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

def collision_test():
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = main_mesh.evaluated_get(depsgraph)
    eval_mesh = evaluated.to_mesh()
    try:
        vertices_world = [evaluated.matrix_world @ v.co for v in eval_mesh.vertices]
        region_faces = defaultdict(list)
        original_data = main_mesh.data
        group_by_index = {g.index: g.name for g in main_mesh.vertex_groups}
        for poly in eval_mesh.polygons:
            accum = defaultdict(float)
            for vid in poly.vertices:
                if vid >= len(original_data.vertices):
                    continue
                for membership in original_data.vertices[vid].groups:
                    gname = group_by_index.get(membership.group)
                    if not gname:
                        continue
                    region = body_region(gname)
                    if region != "other":
                        accum[region] += float(membership.weight) / max(1, len(poly.vertices))
            if accum:
                winner = max(accum.items(), key=lambda kv: kv[1])[0]
                region_faces[winner].append(tuple(poly.vertices))
        trees = {}
        face_counts = {}
        for region, faces in region_faces.items():
            if len(faces) >= 4:
                trees[region] = BVHTree.FromPolygons(vertices_world, faces, all_triangles=False)
                face_counts[region] = len(faces)
        # Non-adjacent body-part pairs. Immediate skeletal neighbours are
        # deliberately excluded because their shared joint seams are expected.
        pairs = [
            ("torso", "forearm_L"), ("torso", "forearm_R"),
            ("torso", "hand_L"), ("torso", "hand_R"),
            ("torso", "thigh_L"), ("torso", "thigh_R"),
            ("head", "upperarm_L"), ("head", "upperarm_R"),
            ("head", "forearm_L"), ("head", "forearm_R"),
            ("head", "hand_L"), ("head", "hand_R"),
            ("hand_L", "thigh_R"), ("hand_R", "thigh_L"),
            ("forearm_L", "thigh_R"), ("forearm_R", "thigh_L"),
            ("thigh_L", "thigh_R"), ("upperarm_L", "upperarm_R"),
            ("forearm_L", "forearm_R"),
        ]
        hits = {}
        for a, b in pairs:
            if a in trees and b in trees:
                overlaps = trees[a].overlap(trees[b])
                hits[a + "__" + b] = len(overlaps)
        return {"intersecting_triangle_pairs": hits,
                "region_face_counts": face_counts,
                "total_intersecting_pairs": sum(hits.values())}
    finally:
        evaluated.to_mesh_clear()

# Mute NLA strips while each action is independently sampled, so clips are not
# unintentionally stacked over one another.
anim = arm.animation_data
if anim:
    anim.use_nla = False
    for track in anim.nla_tracks:
        track.mute = True

report = {
    "blender_version": bpy.app.version_string,
    "source_model": os.path.relpath(MODEL, ROOT),
    "main_mesh": {"name": main_mesh.name, "vertices": len(main_mesh.data.vertices),
                  "polygons": len(main_mesh.data.polygons), "height": round(height, 5)},
    "helper_meshes_excluded_from_framing": [
        {"name": o.name, "vertices": len(o.data.vertices), "hide_render": bool(o.hide_render),
         "dimensions": v3(o.dimensions)} for o in helper_objects],
    "armature": {"name": arm.name, "bone_count": len(arm.data.bones),
                 "body_regions": dict(bone_regions)},
    "facing_axis": "-Y",
    "actions": [],
    "samples": [],
}
actions = list(bpy.data.actions)
if not actions:
    raise RuntimeError("No imported animation actions were found")

for action in actions:
    arm.animation_data.action = action
    scene.frame_start = int(math.floor(action.frame_range[0]))
    scene.frame_end = int(math.ceil(action.frame_range[1]))
    frames = action_samples(action)
    action_entry = {"name": action.name, "frame_start": float(action.frame_range[0]),
                    "frame_end": float(action.frame_range[1]), "sample_frames": frames}
    report["actions"].append(action_entry)
    for frame in frames:
        scene.frame_set(frame)
        bpy.context.view_layer.update()
        pose = {}
        for name in ("Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
                     "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
                     "RightShoulder", "RightArm", "RightForeArm", "RightHand",
                     "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"):
            item = world_pose_bone(arm, name)
            if item:
                pose[name] = item
        collision = collision_test()
        target = arm.matrix_world @ arm.pose.bones["Hips"].head if arm.pose.bones.get("Hips") else center
        set_third_person(target)
        scene.render.filepath = os.path.join(OUT, f"{action.name}_{frame:04d}_third.png")
        bpy.ops.render.render(write_still=True)
        report["samples"].append({"action": action.name, "frame": frame, "view": "third_person",
                                  "render": os.path.basename(scene.render.filepath), "pose": pose,
                                  "collision": collision})
        set_first_person()
        scene.render.filepath = os.path.join(OUT, f"{action.name}_{frame:04d}_first.png")
        bpy.ops.render.render(write_still=True)
        report["samples"].append({"action": action.name, "frame": frame, "view": "first_person",
                                  "render": os.path.basename(scene.render.filepath), "pose": pose,
                                  "collision": collision})

# Restore imported source state and save a reviewable native scene copy.
if anim:
    anim.action = actions[0]
    anim.use_nla = False
scene.frame_set(0)
set_third_person(center)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "axe_chop_action_probe.blend"))
with open(os.path.join(OUT, "action_probe_report.json"), "w", encoding="utf-8") as f:
    json.dump(report, f, ensure_ascii=False, indent=2)

print("AXE_ACTION_PROBE=" + json.dumps({
    "blender": report["blender_version"],
    "bone_count": report["armature"]["bone_count"],
    "mesh_vertices": report["main_mesh"]["vertices"],
    "actions": [{"name": a["name"], "frames": a["sample_frames"]} for a in report["actions"]],
    "sample_count": len(report["samples"]),
    "collision_total": sum(x["collision"]["total_intersecting_pairs"] for x in report["samples"] if x["view"] == "third_person")
}, ensure_ascii=False))
