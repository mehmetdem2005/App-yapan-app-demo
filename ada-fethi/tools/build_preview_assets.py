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
        ("deep", (0.12, 0.27, 0.17)), ("mid", (0.20, 0.39, 0.23)),
        ("sun", (0.32, 0.48, 0.27)), ("olive", (0.23, 0.34, 0.18))]]
    # A wind-shaped Aleppo-pine silhouette: visible crooked trunk, exposed limbs and
    # irregular flattened clumps instead of a stack of identical cones.
    trunk_points = [(0, 0, 0), (0.03, 0.58, 0), (-0.06, 1.16, 0.02), (0.02, 1.78, 0.06),
                    (0.24, 2.32, 0.10), (0.41, 2.80, 0.13)]
    for i in range(len(trunk_points) - 1):
        cylinder_between("Trunk segment", trunk_points[i], trunk_points[i+1],
                         0.19 - i*0.022, 0.17 - i*0.022, bark, 8)
    branches = [((-0.02, 1.35, 0), (-0.72, 1.88, 0.12)), ((0.00, 1.58, 0.02), (0.78, 2.02, -0.05)),
                ((0.10, 1.82, 0.05), (-0.62, 2.36, 0.22)), ((0.18, 2.10, 0.08), (0.82, 2.52, 0.02)),
                ((0.25, 2.34, 0.1), (-0.30, 2.77, 0.18)), ((0.30, 2.48, 0.11), (0.74, 2.88, 0.08))]
    for i, (a,b) in enumerate(branches):
        cylinder_between("Low-poly branch", a, b, 0.075, 0.025, bark_light if i%3 == 0 else bark, 6)
    # Distinct pointed crown masses read as Mediterranean pine from a phone-sized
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


def make_player():
    clear_scene()
    mats = {
        "skin": material("Skin | warm", (0.52,0.32,0.20)), "shirt": material("Shirt | sea sage", (0.24,0.40,0.34)),
        "shirt_light": material("Shirt | seams", (0.39,0.48,0.36)), "pants": material("Trousers | dark sand", (0.32,0.25,0.17)),
        "boots": material("Boots | leather", (0.19,0.13,0.09)), "hair": material("Hair | dark brown", (0.12,0.085,0.055)),
        "pack": material("Pack | ochre canvas", (0.50,0.31,0.13)), "eyes": material("Eyes", (0.08,0.065,0.05))}
    # Skeleton uses upright Blender Y. Character looks toward +Z; in Godot its forward
    # direction is rotated by the controller toward -Z.
    arm_data = bpy.data.armatures.new("SurvivorSkeleton")
    rig = bpy.data.objects.new("Survivor_Rig", arm_data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bones = {}
    def bone(name, head, tail, parent=None, connected=False):
        b = arm_data.edit_bones.new(name); b.head=head; b.tail=tail
        if parent: b.parent=arm_data.edit_bones[parent]; b.use_connect=connected
        bones[name]=b
    bone("root", (0,0.06,0), (0,0.82,0))
    bone("hips", (0,0.82,0), (0,1.08,0), "root", True)
    bone("spine", (0,1.08,0), (0,1.43,0), "hips", True)
    bone("chest", (0,1.43,0), (0,1.61,0), "spine", True)
    bone("head", (0,1.61,0), (0,1.89,0), "chest", True)
    for side, sign in (("L", -1), ("R", 1)):
        bone("thigh."+side, (sign*0.105,0.88,0), (sign*0.12,0.48,0), "hips")
        bone("shin."+side, (sign*0.12,0.48,0), (sign*0.12,0.12,0), "thigh."+side, True)
        bone("upper_arm."+side, (sign*0.22,1.54,0), (sign*0.40,1.29,0), "chest")
        bone("forearm."+side, (sign*0.40,1.29,0), (sign*0.48,1.08,0), "upper_arm."+side, True)
    bpy.ops.object.mode_set(mode='OBJECT')

    def weighted(obj, bone_name):
        group = obj.vertex_groups.new(name=bone_name)
        group.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
        mod = obj.modifiers.new("Armature", 'ARMATURE'); mod.object=rig
        obj.parent=rig
        obj.matrix_parent_inverse=rig.matrix_world.inverted()
        return obj
    def part_sphere(name, loc, scale, mat, bone_name, seg=10, rings=6):
        obj=ellipsoid(name, loc, scale, mat, seg, rings); return weighted(obj,bone_name)
    def part_capsule(name, a,b, r, mat, bone_name, verts=8):
        a,b=Vector(a),Vector(b); obj=ellipsoid(name,(a+b)*.5,(r,(b-a).length*.60,r),mat,verts,6)
        obj.rotation_mode='QUATERNION'; obj.rotation_quaternion=(b-a).to_track_quat('Y','Z')
        return weighted(obj,bone_name)

    # Compact, readable field clothes with separate articulated pieces.
    part_sphere("Shirt torso",(0,1.35,0),(0.30,0.35,0.20),mats["shirt"],"spine",10,7)
    part_sphere("Collar",(0,1.60,0),(0.135,0.075,0.135),mats["shirt_light"],"chest",8,5)
    part_sphere("Head",(0,1.78,0),(0.18,0.235,0.16),mats["skin"],"head",10,7)
    part_sphere("Hair cap",(0,1.93,-0.005),(0.184,0.115,0.165),mats["hair"],"head",9,5)
    for side,sign in (("L",-1),("R",1)):
        part_sphere("Ear",(sign*.18,1.78,0),(0.045,0.065,0.04),mats["skin"],"head",7,5)
        part_sphere("Eye",(sign*.071,1.81,0.146),(0.018,0.022,0.012),mats["eyes"],"head",6,4)
        # Trousers upper/lower pieces overlap at each knee for a clean moving silhouette.
        part_capsule("Trousers upper",(sign*.105,.87,0),(sign*.12,.49,0),.095,mats["pants"],"thigh."+side)
        part_capsule("Trousers lower",(sign*.12,.49,0),(sign*.12,.15,0),.073,mats["pants"],"shin."+side)
        part_capsule("Boot",(sign*.12,.13,0),(sign*.12,.055,.105),.088,mats["boots"],"shin."+side)
        part_capsule("Sleeve",(sign*.23,1.53,0),(sign*.40,1.29,0),.105,mats["shirt"],"upper_arm."+side)
        part_capsule("Forearm",(sign*.40,1.29,0),(sign*.48,1.08,0),.064,mats["skin"],"forearm."+side)
        part_sphere("Hand",(sign*.49,1.055,0),(0.065,0.08,0.06),mats["skin"],"forearm."+side,7,5)
    part_sphere("Backpack",(0,1.36,-.205),(0.19,0.24,0.12),mats["pack"],"spine",8,5)
    part_sphere("Pack flap",(0,1.48,-.301),(0.13,0.095,0.025),mats["shirt_light"],"spine",8,4)
    # Tiny scarf accent makes the neutral test rig read clearly against the foliage.
    part_sphere("Neck scarf",(0,1.60,0.025),(0.15,0.045,0.15),mats["pack"],"chest",8,4)

    bpy.context.scene.frame_start=1; bpy.context.scene.frame_end=24; bpy.context.scene.render.fps=24
    pose=rig.pose.bones
    def make_action(name, frames, keys):
        action=bpy.data.actions.new(name); rig.animation_data_create(); rig.animation_data.action=action
        for value_index, frame in enumerate(frames):
            t=(frame-1)/(frames[-1]-1)
            for bone_name, axis, values in keys:
                pb=pose[bone_name]; pb.rotation_mode='XYZ'; pb.rotation_euler[axis]=values[value_index]
                pb.keyframe_insert(data_path="rotation_euler", index=axis, frame=frame, group=bone_name)
        for fc in action.fcurves:
            for kp in fc.keyframe_points:
                kp.interpolation='BEZIER'
            fc.modifiers.new('CYCLES')
        action.use_fake_user=True
        track=rig.animation_data.nla_tracks.new(); track.name=name
        strip=track.strips.new(name, 1, action); strip.action_frame_start=frames[0]; strip.action_frame_end=frames[-1]
        rig.animation_data.action=None
    # Cyclic clips are exported as named glTF animation tracks.
    cycle=[1,7,13,19,25]
    def gait(name, amplitude, bounce):
        frames=[1,7,13,19,25]
        keys=[]
        for side,phase in (("L",0),("R",math.pi)):
            vals=[amplitude*math.sin(2*math.pi*(i/4)+phase) for i in range(5)]
            vals[-1]=vals[0]
            keys.extend([("thigh."+side,0,vals), ("shin."+side,0,[max(0,-v)*0.75 for v in vals])])
            keys.append(("upper_arm."+side,0,[-v*0.68 for v in vals]))
            keys.append(("forearm."+side,0,[0.08+max(0,v)*0.22 for v in vals]))
        keys.append(("spine",0,[0.02*math.sin(i*math.pi/2) for i in range(5)]))
        make_action(name,frames,keys)
    gait("Walk",0.42,0.035)
    gait("Run",0.76,0.065)
    make_action("Idle",[1,9,17,25],[("spine",0,[0,0.018,0,-0.018]),("head",0,[0,-0.015,0,0.015])])
    # Keep the test rig's authored Y-up skeleton upright in the Z-up Blender scene;
    # glTF export converts it to Y-up for Godot.
    rig.rotation_euler.x = math.radians(90)
    bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=os.path.join(ASSETS,"test_survivor.glb"),export_format='GLB',
        export_apply=True, export_animations=True, export_nla_strips=True, export_nla_strips_merged_animation_name='Survivor',
        export_skins=True, export_morph=False, export_materials='EXPORT', export_yup=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE,"test_survivor.blend"))


make_tree()
make_player()
