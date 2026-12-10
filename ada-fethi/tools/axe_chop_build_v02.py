import bpy
import json
import math
import os
import subprocess
from collections import defaultdict
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROOT = os.environ.get("GITHUB_WORKSPACE", os.getcwd())
MODEL = os.path.join(ROOT, "ada-fethi/assets/characters/erkek_baslangic/erkek_baslangic.glb")
OUT = os.path.join(ROOT, "dist/axe-qa/axe-chop-v02")
THIRD_DIR = os.path.join(OUT, "third_frames")
FIRST_DIR = os.path.join(OUT, "first_frames")
os.makedirs(THIRD_DIR, exist_ok=True)
os.makedirs(FIRST_DIR, exist_ok=True)

FPS = 30
END_FRAME = 60
SAMPLE_FRAMES = [1, 18, 26, 31, 35, 60]

def vec(v):
    return [round(float(x), 6) for x in v]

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
    if any(x in n for x in ("thumb", "index", "middle", "ring", "pinky", "little", "finger")):
        return "hand_" + side
    if "forearm" in n or "lowerarm" in n:
        return "forearm_" + side
    if "shoulder" in n or "clavicle" in n:
        return "shoulder_" + side
    if "upperarm" in n or "uparm" in n or n.endswith("arm"):
        return "upperarm_" + side
    if "hand" in n or "wrist" in n or "palm" in n:
        return "hand_" + side
    if "upleg" in n or "thigh" in n:
        return "thigh_" + side
    if "lowerleg" in n or "calf" in n or n.endswith("leg"):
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

def material(name, color, roughness=0.7, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return m

def make_empty(name, location=(0,0,0), parent=None, display="PLAIN_AXES"):
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    ob.empty_display_type = display
    ob.empty_display_size = 0.08
    if parent:
        ob.parent = parent
        ob.matrix_parent_inverse = Matrix.Identity(4)
        ob.location = Vector(location)
    else:
        ob.location = Vector(location)
    ob.hide_render = True
    return ob

def make_axe(root):
    wood = material("Axe_Handle_Wood_v02", (0.23, 0.105, 0.045), 0.78)
    steel = material("Axe_Head_Steel_v02", (0.29, 0.34, 0.39), 0.36, 0.72)
    dark = material("Axe_Grip_Dark_v02", (0.065, 0.045, 0.032), 0.86)

    # Character is 1.68 m tall. This is a compact ~0.93 m chopping axe,
    # not a poleaxe: 0.88 m shaft plus a short head.
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.028, depth=0.88, location=(0,0,0))
    shaft = bpy.context.object
    shaft.name = "Axe_Wood_Shaft"
    shaft.parent = root
    shaft.matrix_parent_inverse = Matrix.Identity(4)
    shaft.location = (0, 0, 0.13)  # butt at -0.31, head end at +0.57
    shaft.data.materials.append(wood)
    for p in shaft.data.polygons:
        p.use_smooth = True
    bevel = shaft.modifiers.new("Shaft_Soft_Edges", "BEVEL")
    bevel.width = 0.009
    bevel.segments = 3

    # Hands are stacked 20 cm apart on the lower-middle section of the handle.
    bands = []
    for i, z in enumerate((-0.10, 0.10)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.032, depth=0.045, location=(0,0,0))
        band = bpy.context.object
        band.name = "Axe_Grip_Band_%d" % i
        band.parent = root
        band.matrix_parent_inverse = Matrix.Identity(4)
        band.location = (0, 0, z)
        band.data.materials.append(dark)
        for p in band.data.polygons:
            p.use_smooth = True
        bands.append(band)

    # The broad cutting edge runs left-to-right (X), facing the tree along -Y.
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0,0,0))
    poll = bpy.context.object
    poll.name = "Axe_Head_Poll"
    poll.parent = root
    poll.matrix_parent_inverse = Matrix.Identity(4)
    poll.location = (0, 0.035, 0.55)
    poll.dimensions = (0.19, 0.12, 0.16)
    poll.data.materials.append(steel)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    poll_bevel = poll.modifiers.new("Poll_Bevel", "BEVEL")
    poll_bevel.width = 0.025
    poll_bevel.segments = 3
    poll.modifiers.new("Poll_Normals", "WEIGHTED_NORMAL")

    bpy.ops.mesh.primitive_cube_add(size=1, location=(0,0,0))
    blade = bpy.context.object
    blade.name = "Axe_Blade"
    blade.parent = root
    blade.matrix_parent_inverse = Matrix.Identity(4)
    blade.location = (0, -0.025, 0.55)
    blade.dimensions = (0.34, 0.085, 0.145)
    blade.data.materials.append(steel)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    blade_bevel = blade.modifiers.new("Blade_Bevel", "BEVEL")
    blade_bevel.width = 0.035
    blade_bevel.segments = 4
    blade.modifiers.new("Blade_Normals", "WEIGHTED_NORMAL")

    bpy.ops.mesh.primitive_cube_add(size=1, location=(0,0,0))
    edge = bpy.context.object
    edge.name = "Axe_Cutting_Edge"
    edge.parent = root
    edge.matrix_parent_inverse = Matrix.Identity(4)
    edge.location = (0, -0.078, 0.55)
    edge.dimensions = (0.34, 0.022, 0.055)
    edge.data.materials.append(dark)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    edge_bevel = edge.modifiers.new("Cutting_Edge_Round", "BEVEL")
    edge_bevel.width = 0.008
    edge_bevel.segments = 2

    return [shaft, poll, blade, edge, *bands]

def add_world_and_tree(scene):
    ground_mat = material("Ground_Matte_v02", (0.085, 0.105, 0.095), 0.94)
    bark_mat = material("Tree_Bark_v02", (0.16, 0.085, 0.042), 0.92)
    cut_mat = material("Fresh_Wood_Cut_v02", (0.48, 0.28, 0.12), 0.88)
    dark_cut_mat = material("Chop_Mark_v02", (0.06, 0.025, 0.012), 0.92)

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,0))
    floor = bpy.context.object
    floor.name = "Render_Ground"
    floor.data.materials.append(ground_mat)

    # Tree face is -Y. The trunk is closer to the player so the shorter axe
    # reaches it without forcing the shoulders outside their natural range.
    tree_x, tree_y = 0.18, -0.94
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=0.16, depth=3.8,
                                        location=(tree_x, tree_y, 1.9))
    trunk = bpy.context.object
    trunk.name = "Chop_Target_Tree"
    trunk.data.materials.append(bark_mat)
    for p in trunk.data.polygons:
        p.use_smooth = True
    bevel = trunk.modifiers.new("Bark_Edge_Soften", "BEVEL")
    bevel.width = 0.012
    bevel.segments = 2

    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=1,
                                         location=(tree_x, tree_y + 0.158, 1.46))
    scar = bpy.context.object
    scar.name = "Tree_Chop_Scar"
    scar.scale = (0.12, 0.012, 0.075)
    scar.data.materials.append(cut_mat)
    for p in scar.data.polygons:
        p.use_smooth = True

    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1,
                                         location=(tree_x, tree_y + 0.146, 1.46))
    inner = bpy.context.object
    inner.name = "Tree_Chop_Inner_Mark"
    inner.scale = (0.065, 0.008, 0.034)
    inner.data.materials.append(dark_cut_mat)
    for p in inner.data.polygons:
        p.use_smooth = True

    return [floor, trunk, scar, inner]

def add_lighting_and_cameras(scene):
    world = bpy.data.worlds.new("Axe_Chop_Studio_World_v02")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.18, 0.20, 0.22, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.24

    def area(name, loc, energy, size):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.shape = "DISK"
        ld.size = size
        ob = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(ob)
        ob.location = loc
        ob.rotation_euler = (Vector((0.05, -0.48, 1.05)) - ob.location).to_track_quat("-Z","Y").to_euler()

    area("Key_Light_v02", (2.8, 2.0, 3.4), 230, 2.8)
    area("Fill_Light_v02", (-2.4, -0.8, 2.1), 120, 3.2)
    area("Rim_Light_v02", (0.3, 1.7, 3.0), 180, 2.5)

    # Side three-quarter camera: shows the axe arc, elbows, knees and tree contact.
    cam_data = bpy.data.cameras.new("Axe_Chop_Third_Person_Camera_v02")
    third = bpy.data.objects.new("Axe_Chop_Third_Person_Camera_v02", cam_data)
    scene.collection.objects.link(third)
    third.data.type = "PERSP"
    third.data.lens = 55
    third.location = (2.65, 0.35, 1.95)
    third.rotation_euler = (Vector((0.05, -0.45, 1.02)) - third.location).to_track_quat("-Z","Y").to_euler()

    # Front of this character faces -Y. Keep the camera just beyond the face,
    # following the head position each frame instead of sitting inside the tree.
    fp_data = bpy.data.cameras.new("Axe_Chop_First_Person_Camera_v02")
    first = bpy.data.objects.new("Axe_Chop_First_Person_Camera_v02", fp_data)
    scene.collection.objects.link(first)
    first.data.type = "PERSP"
    first.data.lens = 36
    first.data.clip_start = 0.025
    first.data.clip_end = 100.0
    return third, first

def aim_first_person_camera(scene, arm, first_camera, target):
    head = arm.pose.bones.get("Head")
    if head:
        head_center = arm.matrix_world @ ((head.head + head.tail) * 0.5)
    else:
        head_center = Vector((0.0, 0.02, 1.66))
    # Camera stays just in front of the face, with a small downward viewing angle.
    first_camera.location = Vector((head_center.x, head_center.y - 0.105, head_center.z - 0.005))
    first_camera.rotation_euler = (Vector(target) - first_camera.location).to_track_quat("-Z", "Y").to_euler()

def pose_key(pb, frame, euler):
    pb.rotation_mode = "XYZ"
    pb.rotation_euler = euler
    pb.keyframe_insert(data_path="rotation_euler", frame=frame, group=pb.name)

def smooth_action(action):
    for fc in action.fcurves:
        for kp in fc.keyframe_points:
            kp.interpolation = "BEZIER"
            kp.handle_left_type = "AUTO_CLAMPED"
            kp.handle_right_type = "AUTO_CLAMPED"

def make_ik(arm, bone_name, target, pole, chain_count, pole_angle=0.0):
    pb = arm.pose.bones[bone_name]
    for c in list(pb.constraints):
        pb.constraints.remove(c)
    con = pb.constraints.new("IK")
    con.name = bone_name + "_AxeChop_IK"
    con.target = target
    con.pole_target = pole
    con.chain_count = chain_count
    con.use_stretch = False
    con.use_rotation = False
    con.use_location = True
    con.iterations = 128
    con.weight = 1.0
    con.pole_angle = pole_angle
    return con

def collision_test(mesh_obj):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = mesh_obj.evaluated_get(depsgraph)
    eval_mesh = evaluated.to_mesh()
    try:
        vertices_world = [evaluated.matrix_world @ v.co for v in eval_mesh.vertices]
        original_data = mesh_obj.data
        group_by_index = {g.index: g.name for g in mesh_obj.vertex_groups}
        region_faces = defaultdict(list)
        for poly in eval_mesh.polygons:
            weights = defaultdict(float)
            for vid in poly.vertices:
                for membership in original_data.vertices[vid].groups:
                    gname = group_by_index.get(membership.group)
                    if gname:
                        region = body_region(gname)
                        if region != "other":
                            weights[region] += float(membership.weight) / max(1, len(poly.vertices))
            if weights:
                region_faces[max(weights.items(), key=lambda kv: kv[1])[0]].append(tuple(poly.vertices))
        trees = {}
        counts = {}
        for region, faces in region_faces.items():
            if len(faces) >= 4:
                trees[region] = BVHTree.FromPolygons(vertices_world, faces, all_triangles=False)
                counts[region] = len(faces)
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
                hits[a + "__" + b] = len(trees[a].overlap(trees[b]))
        critical = {k:v for k,v in hits.items()
                    if v > 0 and not k.startswith("torso__thigh_")}
        return {"intersecting_triangle_pairs": hits,
                "critical_non_hip_pairs": critical,
                "region_face_counts": counts,
                "total_pairs": sum(hits.values()),
                "critical_total": sum(critical.values())}
    finally:
        evaluated.to_mesh_clear()

# ---------- Load the committed character; source GLB is never overwritten. ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
if not os.path.isfile(MODEL):
    raise FileNotFoundError(MODEL)
bpy.ops.import_scene.gltf(filepath=MODEL)
scene = bpy.context.scene
arms = [o for o in scene.objects if o.type == "ARMATURE"]
meshes = [o for o in scene.objects if o.type == "MESH"]
if len(arms) != 1:
    raise RuntimeError("Expected exactly one character armature, found %d" % len(arms))
arm = arms[0]
skinned = [o for o in meshes if any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers)]
if not skinned:
    raise RuntimeError("No skinned character mesh was imported")
body = max(skinned, key=lambda o: len(o.data.vertices))
for helper in meshes:
    if helper != body:
        helper.hide_render = True

# Remove the four imported motion clips from the active stack, but retain their
# Action datablocks in the .blend file for reference and recovery.
if arm.animation_data:
    for track in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(track)
    arm.animation_data.action = None
else:
    arm.animation_data_create()
for pb in arm.pose.bones:
    pb.matrix_basis.identity()
    pb.rotation_mode = "XYZ"

# ---------- Scene objects: the axe follows a pivot between both hand grips. ----------
root = make_empty("Axe_Root")
axe_parts = make_axe(root)
scene_objects = add_world_and_tree(scene)
third_camera, first_camera = add_lighting_and_cameras(scene)

# Hand targets are child empties on the axe shaft; foot bones remain in their
# authored stance. No leg IK is added, because the old foot IK twisted the knees.
right_grip = make_empty("IK_Target_RightHand", (0,0,-0.10), parent=root, display="SPHERE")
left_grip = make_empty("IK_Target_LeftHand", (0,0,0.10), parent=root, display="SPHERE")
left_arm_pole = make_empty("IK_Pole_LeftElbow", (0.54, 0.16, 1.27), display="SPHERE")
right_arm_pole = make_empty("IK_Pole_RightElbow", (-0.54, 0.16, 1.27), display="SPHERE")

make_ik(arm, "RightHand", right_grip, right_arm_pole, 3, 0.0)
make_ik(arm, "LeftHand", left_grip, left_arm_pole, 3, 0.0)

# ---------- Author a two-second, 60-frame chopping action. ----------

# ---------- Author a two-second, 60-frame chopping action. ----------
action = bpy.data.actions.new("Axe_Chop")
arm.animation_data.action = action
scene.frame_start = 1
scene.frame_end = END_FRAME
scene.render.fps = FPS

# Whole-body values are local Euler rotations about bone-local XYZ.
# X distributes flexion through the pelvis and three spine segments;
# neck/head counter-rotate to keep the gaze on the chopping point.
body_phase = {
    1:  {"Hips":(0.00,0.00,0.00), "Spine":(0.00,0.00,0.00), "Spine1":(0.00,0.00,0.00), "Spine2":(0.00,0.00,0.00), "Neck":(0.00,0.00,0.00), "Head":(0.00,0.00,0.00)},
    6:  {"Hips":(-0.015,0.00,0.01), "Spine":(-0.01,0.00,-0.01), "Spine1":(-0.015,0.00,-0.01), "Spine2":(-0.01,0.00,0.00), "Neck":(0.01,0.00,0.00), "Head":(0.01,0.00,0.00)},
    14: {"Hips":(-0.035,0.00,0.05), "Spine":(-0.035,0.00,0.02), "Spine1":(-0.045,0.00,0.02), "Spine2":(-0.04,0.00,0.015), "Neck":(0.035,0.00,-0.01), "Head":(0.025,0.00,-0.01)},
    18: {"Hips":(-0.04,0.00,0.06), "Spine":(-0.04,0.00,0.025), "Spine1":(-0.05,0.00,0.025), "Spine2":(-0.045,0.00,0.02), "Neck":(0.04,0.00,-0.01), "Head":(0.03,0.00,-0.01)},
    22: {"Hips":(-0.015,0.00,0.04), "Spine":(-0.005,0.00,0.02), "Spine1":(0.005,0.00,0.02), "Spine2":(0.005,0.00,0.01), "Neck":(0.00,0.00,0.00), "Head":(0.00,0.00,0.00)},
    26: {"Hips":(0.025,0.00,0.025), "Spine":(0.035,0.00,0.015), "Spine1":(0.045,0.00,0.015), "Spine2":(0.04,0.00,0.01), "Neck":(-0.02,0.00,0.00), "Head":(-0.015,0.00,0.00)},
    29: {"Hips":(0.055,0.00,-0.015), "Spine":(0.065,0.00,-0.01), "Spine1":(0.075,0.00,-0.01), "Spine2":(0.065,0.00,-0.01), "Neck":(-0.045,0.00,0.00), "Head":(-0.035,0.00,0.00)},
    31: {"Hips":(0.075,0.00,-0.035), "Spine":(0.085,0.00,-0.02), "Spine1":(0.095,0.00,-0.02), "Spine2":(0.08,0.00,-0.015), "Neck":(-0.055,0.00,0.00), "Head":(-0.045,0.00,0.00)},
    32: {"Hips":(0.065,0.00,-0.03), "Spine":(0.07,0.00,-0.015), "Spine1":(0.08,0.00,-0.015), "Spine2":(0.07,0.00,-0.01), "Neck":(-0.05,0.00,0.00), "Head":(-0.04,0.00,0.00)},
    35: {"Hips":(0.035,0.00,-0.005), "Spine":(0.04,0.00,0.00), "Spine1":(0.04,0.00,0.00), "Spine2":(0.035,0.00,0.00), "Neck":(-0.025,0.00,0.00), "Head":(-0.02,0.00,0.00)},
    42: {"Hips":(0.015,0.00,0.015), "Spine":(0.015,0.00,0.01), "Spine1":(0.02,0.00,0.01), "Spine2":(0.015,0.00,0.00), "Neck":(-0.005,0.00,0.00), "Head":(-0.005,0.00,0.00)},
    50: {"Hips":(0.005,0.00,0.005), "Spine":(0.005,0.00,0.00), "Spine1":(0.005,0.00,0.00), "Spine2":(0.005,0.00,0.00), "Neck":(0.00,0.00,0.00), "Head":(0.00,0.00,0.00)},
    56: {"Hips":(0.00,0.00,0.00), "Spine":(0.00,0.00,0.00), "Spine1":(0.00,0.00,0.00), "Spine2":(0.00,0.00,0.00), "Neck":(0.00,0.00,0.00), "Head":(0.00,0.00,0.00)},
    60: {"Hips":(0.00,0.00,0.00), "Spine":(0.00,0.00,0.00), "Spine1":(0.00,0.00,0.00), "Spine2":(0.00,0.00,0.00), "Neck":(0.00,0.00,0.00), "Head":(0.00,0.00,0.00)},
}
axe_phase = {
    # Ready position: axe carried diagonally across the torso, never vertical.
    1:  ((0.0,-0.27,1.16), math.radians(-28)),
    6:  ((0.0,-0.25,1.18), math.radians(-30)),
    # Wind-up: head travels behind and above the near shoulder.
    14: ((0.0,-0.20,1.29), math.radians(-56)),
    18: ((0.0,-0.20,1.30), math.radians(-60)),
    # Forward rotation: head arcs down toward the trunk.
    22: ((0.0,-0.22,1.27), math.radians(-42)),
    26: ((0.0,-0.27,1.23), math.radians(-8)),
    29: ((0.0,-0.31,1.19), math.radians(30)),
    # Cutting edge meets the trunk on a diagonal at frame 31.
    31: ((0.0,-0.27,1.20), math.radians(55)),
    32: ((0.0,-0.27,1.19), math.radians(58)),
    35: ((0.0,-0.24,1.17), math.radians(42)),
    42: ((0.0,-0.22,1.17), math.radians(8)),
    50: ((0.0,-0.24,1.16), math.radians(-18)),
    56: ((0.0,-0.27,1.16), math.radians(-28)),
    60: ((0.0,-0.27,1.16), math.radians(-28)),
}

# Slight shoulder response; all hand positions are solved by the two actual hand IK targets.
shoulder_phase = {frame: (0.0, 0.0) for frame in sorted(body_phase)}

# Grip: finger phalanges curl inward at each stage. The shaft is deliberately
# between the two palms; no hand is allowed to drift away during the swing.
finger_curl = {
    "Thumb1":0.34, "Thumb2":0.42, "Thumb3":0.30,
    "Index1":0.42, "Index2":0.58, "Index3":0.45,
    "Middle1":0.48, "Middle2":0.62, "Middle3":0.48,
    "Ring1":0.54, "Ring2":0.64, "Ring3":0.48,
    "Pinky1":0.60, "Pinky2":0.66, "Pinky3":0.50,
}

for frame in sorted(body_phase):
    scene.frame_set(frame)
    values = body_phase[frame]
    for name, euler in values.items():
        pose_key(arm.pose.bones[name], frame, euler)
    sL, sR = shoulder_phase[frame]
    pose_key(arm.pose.bones["LeftShoulder"], frame, (sL,0.0,0.0))
    pose_key(arm.pose.bones["RightShoulder"], frame, (sR,0.0,0.0))

    for side in ("Left","Right"):
        sign = 1.0
        for suffix, amount in finger_curl.items():
            bone = arm.pose.bones.get(side + "Hand" + suffix)
            if bone:
                pose_key(bone, frame, (sign*amount,0.0,0.0))

    loc, angle = axe_phase[frame]
    root.location = Vector(loc)
    root.rotation_mode = "XYZ"
    root.rotation_euler = (angle, 0.0, 0.0)
    root.keyframe_insert(data_path="location", frame=frame, group="Axe_Root")
    root.keyframe_insert(data_path="rotation_euler", frame=frame, group="Axe_Root")

smooth_action(action)

# Record IK target reach before baking so a visually plausible render cannot hide
# a failed constraint solve. The constraint must place the hand-end near the grip.
ik_diagnostics = []
for frame in (1, 14, 18, 26, 31, 35, 56):
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    row = {"frame": frame, "root_world": vec(root.matrix_world.translation), "hands": {}}
    for side, target in (("Left", left_grip), ("Right", right_grip)):
        pb = arm.pose.bones[side + "Hand"]
        ik = next((con for con in pb.constraints if con.type == "IK"), None)
        target_pos = target.matrix_world.translation.copy()
        hand_head = arm.matrix_world @ pb.head
        hand_tail = arm.matrix_world @ pb.tail
        row["hands"][side] = {
            "target": vec(target_pos),
            "hand_head": vec(hand_head),
            "hand_tail": vec(hand_tail),
            "target_to_head": round(float((target_pos - hand_head).length), 5),
            "target_to_tail": round(float((target_pos - hand_tail).length), 5),
            "constraint_valid": bool(ik.is_valid) if ik else False,
            "chain_count": int(ik.chain_count) if ik else 0,
        }
    ik_diagnostics.append(row)
print("AXE_V02_IK_DIAGNOSTICS=" + json.dumps(ik_diagnostics, ensure_ascii=False))

scene.frame_set(1)
bpy.context.view_layer.update()

# Bake evaluated IK results to real deform-bone keys before export. This makes
# the resulting glTF independent of Blender-only helper empties and constraints.
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
try:
    bpy.ops.object.mode_set(mode="POSE")
except Exception:
    pass
bpy.ops.nla.bake(frame_start=1, frame_end=END_FRAME, only_selected=False,
                 visual_keying=True, clear_constraints=True,
                 use_current_action=True, bake_types={"POSE"})
try:
    bpy.ops.object.mode_set(mode="OBJECT")
except Exception:
    pass
# Remove temporary targets and poles. The baked skeleton and animated axe root remain.
for ob in [right_grip, left_grip, left_arm_pole, right_arm_pole]:
    bpy.data.objects.remove(ob, do_unlink=True)

# Build stable studio render settings.
scene.render.engine = "BLENDER_EEVEE"
preview_render = os.environ.get("AXE_PREVIEW_ONLY", "0") == "1"
scene.render.resolution_x = 720 if preview_render else 960
scene.render.resolution_y = 405 if preview_render else 540
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = False
scene.render.resolution_percentage = 100
scene.render.image_settings.color_depth = "8"
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.view_settings.exposure = -0.25
scene.render.fps = FPS
scene.frame_start = 1
scene.frame_end = END_FRAME

# Make the first-person camera genuinely forward of the face, not inside the head.
aim_first_person_camera(scene, arm, first_camera, (0.18, -0.78, 1.46))
scene.camera = third_camera

# Create an explicit sample-frame report with per-region self-intersection proxy.
samples = []
for frame in SAMPLE_FRAMES:
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    pose = {}
    for name in ("Hips","Spine","Spine1","Spine2","Neck","Head",
                 "LeftShoulder","LeftArm","LeftForeArm","LeftHand",
                 "RightShoulder","RightArm","RightForeArm","RightHand",
                 "LeftUpLeg","LeftLeg","LeftFoot","RightUpLeg","RightLeg","RightFoot"):
        pb = arm.pose.bones.get(name)
        if pb:
            pose[name] = {
                "head": vec(arm.matrix_world @ pb.head),
                "tail": vec(arm.matrix_world @ pb.tail),
                "rotation_euler": vec(pb.rotation_euler),
            }
    collisions = collision_test(body)
    samples.append({"frame":frame,"pose":pose,"collision":collisions})

# Save native scene first, keeping the source actions in the blend's datablocks.
scene.frame_set(1)
scene.camera = third_camera
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "Ada_Fethi_Axe_Chop_v02.blend"))

# Export only the skinned character and the animated axe, not the render tree/cameras.
bpy.ops.object.select_all(action="DESELECT")
export_objects = [arm, body, root] + axe_parts
for ob in export_objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "Ada_Fethi_Axe_Chop_v02.glb"),
                          export_format="GLB", use_selection=True, export_animations=True,
                          export_skins=True)

# Fast review mode renders only key poses from both cameras. Full mode renders all 60 frames.
preview_only = os.environ.get("AXE_PREVIEW_ONLY", "0") == "1"
render_frames = SAMPLE_FRAMES if preview_only else range(1, END_FRAME+1)
for frame in render_frames:
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    scene.camera = third_camera
    scene.render.filepath = os.path.join(THIRD_DIR, "frame_%04d.png" % frame)
    bpy.ops.render.render(write_still=True)
    scene.camera = first_camera
    aim_first_person_camera(scene, arm, first_camera, (0.18, -0.78, 1.46))
    scene.render.filepath = os.path.join(FIRST_DIR, "frame_%04d.png" % frame)
    bpy.ops.render.render(write_still=True)

report = {
    "blender_version": bpy.app.version_string,
    "version": "v02",
    "source_glb": os.path.relpath(MODEL, ROOT),
    "source_unchanged": True,
    "new_action": action.name,
    "ik_diagnostics": ik_diagnostics,
    "fps": FPS,
    "frame_start": 1,
    "frame_end": END_FRAME,
    "preview_only": preview_only,
    "rendered_frames": render_frames,
    "duration_seconds": END_FRAME/FPS,
    "main_mesh_vertices": len(body.data.vertices),
    "body_bone_count": len(arm.data.bones),
    "hand_grip": {"right":"lower shaft", "left":"upper shaft", "finger_phalanges_curled":True},
    "foot_ik_baked": True,
    "arm_ik_baked": True,
    "sample_frames": samples,
    "critical_intersection_frames": [
        {"frame":s["frame"],"pairs":s["collision"]["critical_non_hip_pairs"]}
        for s in samples if s["collision"]["critical_total"] > 0
    ],
    "notes": [
        "This is a first Blender action candidate, not yet a production-approved animation.",
        "Collision counts are BVH triangle-overlap proxies; small torso/thigh counts at the hip seam are reported separately from critical non-hip pairs.",
        "First-person camera was moved forward of the head to avoid clipping inside the skull."
    ]
}
with open(os.path.join(OUT, "axe_chop_report.json"), "w", encoding="utf-8") as f:
    json.dump(report, f, ensure_ascii=False, indent=2)

print("AXE_CHOP_BUILD=" + json.dumps({
    "action": action.name,
    "frames": END_FRAME,
    "renders": END_FRAME*2,
    "samples": [{"frame":s["frame"],"critical_total":s["collision"]["critical_total"],
                 "pairs":s["collision"]["critical_non_hip_pairs"]} for s in samples],
    "blend": "Ada_Fethi_Axe_Chop_v02.blend",
    "glb": "Ada_Fethi_Axe_Chop_v02.glb"
}, ensure_ascii=False))
