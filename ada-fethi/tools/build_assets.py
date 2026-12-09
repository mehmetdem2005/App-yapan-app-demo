"""Build the game's small GLB library with Blender in background mode."""

import math
from pathlib import Path

import bpy


OUTPUT = Path(__file__).resolve().parents[1] / "assets"
OUTPUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    result.use_nodes = True
    result.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1)
    result.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = 0.87
    return result


wood = material("Teak", (0.31, 0.13, 0.062))
wood_light = material("Cut wood", (0.58, 0.31, 0.13))
leaf = material("Palm", (0.055, 0.30, 0.16))
leaf_light = material("Palm sun", (0.14, 0.44, 0.19))
metal = material("Iron", (0.09, 0.14, 0.17))
canvas = material("Canvas", (0.93, 0.76, 0.49))
stripe = material("Red paint", (0.52, 0.10, 0.056))


def mesh(name, vertices, faces, mats, alternate=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for mat in mats:
        data.materials.append(mat)
    for polygon in data.polygons:
        polygon.material_index = polygon.index % len(mats) if alternate else 0
    return obj


def box(name, position, size, mat, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=position, rotation=(0, 0, angle))
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    obj.data.materials.append(mat)
    return obj


def pole(name, start, end, base, tip, mat):
    from mathutils import Vector

    direction = Vector(end) - Vector(start)
    bpy.ops.mesh.primitive_cone_add(
        vertices=7, radius1=base, radius2=tip, depth=direction.length,
        location=(Vector(start) + Vector(end)) / 2,
    )
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = next(iter(bpy.context.selected_objects))
    bpy.ops.object.join()
    model = bpy.context.object
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    model.name = name
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


pole("Base", (0, 0, 0), (0.18, 0.05, 1.65), 0.23, 0.18, wood)
pole("Crown stem", (0.18, 0.05, 1.63), (0.43, 0.08, 3.45), 0.18, 0.115, wood_light)
for ring in range(6):
    height = 0.36 + ring * 0.43
    x = height * 0.123
    pole("Growth ring", (x, height * 0.025, height), (x + 0.009, height * 0.025, height + 0.07),
         0.222 - ring * 0.015, 0.221 - ring * 0.015, wood)
export("palm_trunk")

for index in range(7):
    angle = index * math.tau / 7
    reach = 2.2 + 0.24 * math.sin(index * 2.3)
    axis = (math.cos(angle), math.sin(angle))
    side = (-axis[1], axis[0])
    vertices = []
    for distance, width, height in [(0, 0.025, 0), (0.26, 0.24, 0.39), (0.56, 0.35, 0.40),
                                    (0.82, 0.22, 0.13), (1, 0.02, -0.32)]:
        for offset in [-width, 0, width]:
            vertices.append((0.43 + axis[0] * distance * reach + side[0] * offset,
                             0.08 + axis[1] * distance * reach + side[1] * offset,
                             3.43 + height + (0.065 if offset == 0 else 0)))
    faces = []
    for step in range(4):
        for side_index in range(2):
            vertex = step * 3 + side_index
            face = (vertex, vertex + 3, vertex + 4, vertex + 1)
            faces.extend([face, tuple(reversed(face))])
    mesh("Frond", vertices, faces, [leaf_light if index % 2 else leaf])
export("palm_crown")

for tier, name in enumerate(["rowboat", "sailboat", "cannon_ship"]):
    half_length = [1.48, 2.06, 2.48][tier]
    half_width = [0.56, 0.75, 0.98][tier]
    outline = [(0, 1), (-0.76, 0.55), (-1, 0.06), (-0.85, -0.73), (-0.46, -0.95),
               (0.46, -0.95), (0.85, -0.73), (1, 0.06), (0.76, 0.55)]
    vertices = [(x * half_width * scale, y * half_length * scale, height)
                for scale, height in [(0.64, -0.12), (1, 0.43), (0.88, 0.38), (0.68, 0.05)]
                for x, y in outline]
    count = len(outline)
    faces = []
    for ring in range(3):
        for i in range(count):
            j = (i + 1) % count
            faces.append((ring * count + j, ring * count + i, (ring + 1) * count + i,
                          (ring + 1) * count + j))
    faces.append(tuple(reversed(range(3 * count, 4 * count))))
    mesh("Planked hull", vertices, faces, [wood, wood_light], alternate=True)
    for y in [-0.7, 0.04, 0.57]:
        box("Crossbench", (0, y * half_length, 0.25), (half_width * 1.55, 0.16, 0.095), wood_light)
    if tier == 0:
        for side_sign in (-1, 1):
            pole("Oar", (side_sign * 0.18, -0.18, 0.54), (side_sign * 1.03, -0.55, 0.18), 0.036, 0.031, wood_light)
            box("Blade", (side_sign * 1.10, -0.58, 0.18), (0.26, 0.14, 0.06), wood_light)
    else:
        pole("Mast", (0, 0.19, 0.23), (0, 0.19, 3.15), 0.065, 0.047, wood_light)
        pole("Yard", (-0.82, 0.16, 2.8), (0.82, 0.16, 2.8), 0.035, 0.035, wood_light)
        sail = [(-0.79, 0.17, 2.76), (0.79, 0.17, 2.76), (0.85, 0.2, 1.37),
                (-0.85, 0.2, 1.37), (0, 0.52, 2.04)]
        faces = [(i, (i + 1) % 4, 4) for i in range(4)]
        mesh("Sail", sail, faces + [tuple(reversed(face)) for face in faces],
             [stripe if tier == 2 else canvas])
    if tier == 2:
        for direction in (-1, 1):
            pole("Cannon", (direction * 0.31, -0.7, 0.51), (direction * 1.26, -0.7, 0.54),
                 0.16, 0.10, metal)
    export(name)
