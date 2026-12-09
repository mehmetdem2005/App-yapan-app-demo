"""Build the first island's terrain, heightmap and clay previews in Blender."""

import json
import math
import struct
import sys
import zlib
from pathlib import Path

import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parents[1]
MAP = PROJECT / "maps" / "kirilmis_burun"
PREVIEWS = PROJECT / "docs" / "previews"
X_MIN, Y_MIN = -76, -52
WIDTH, HEIGHT = 153, 111
STEP = 1.0
SEA = 0.0
MIN_HEIGHT, MAX_HEIGHT = -9.0, 32.0

# Clockwise shoreline. The sheltered eastern bay sits between two headlands.
CONTROL = [
    (-65, -7), (-63, -17), (-53, -27), (-42, -30), (-30, -34),
    (-19, -37), (-5, -38), (10, -35), (29, -31), (45, -24),
    (53, -15), (52, -8), (45, -10), (35, -9), (26, -7),
    (23, 0), (26, 8), (35, 14), (47, 16), (53, 21),
    (55, 29), (50, 36), (38, 39), (23, 36), (13, 37),
    (0, 43), (-14, 42), (-26, 36), (-37, 31), (-47, 28),
    (-56, 20), (-55, 14), (-61, 8), (-63, 2),
]


def coastline():
    points = []
    for i, b in enumerate(CONTROL):
        a, c, d = [CONTROL[j % len(CONTROL)] for j in (i - 1, i + 1, i + 2)]
        for step in range(4):
            t = step / 4
            points.append(tuple(
                0.5 * (2 * b[k] + (-a[k] + c[k]) * t
                       + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t
                       + (-a[k] + 3 * b[k] - 3 * c[k] + d[k]) * t * t * t)
                for k in range(2)
            ))
    return points


COAST = coastline()
SEGMENTS = list(zip(COAST, COAST[1:] + COAST[:1]))


def signed_distance(x, y):
    inside = False
    distance_sq = float("inf")
    for (ax, ay), (bx, by) in SEGMENTS:
        dx, dy = bx - ax, by - ay
        t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        distance_sq = min(distance_sq, (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2)
        if (ay > y) != (by > y) and x < ax + dx * (y - ay) / dy:
            inside = not inside
    return math.sqrt(distance_sq) * (1 if inside else -1)


def mound(x, y, cx, cy, length, width, angle):
    dx, dy = x - cx, y - cy
    u = (math.cos(angle) * dx + math.sin(angle) * dy) / length
    v = (-math.sin(angle) * dx + math.cos(angle) * dy) / width
    return math.exp(-(u * u + v * v))


def relief(x, y):
    distance = signed_distance(x, y)
    exposed = mound(x, y, -54, 16, 25, 13, 1.10)
    shelter = mound(x, y, 29, 0, 31, 27, 0.0)
    if distance <= 0:
        return max(MIN_HEIGHT, distance * (0.22 + 0.13 * exposed - 0.10 * shelter))
    ridge = 10.8 * mound(x, y, -25, 12, 30, 19, 0.54)
    inland_knoll = 3.6 * mound(x, y, -4, 22, 17, 11, 0.35)
    north_head = 3.6 * mound(x, y, 36, 27, 18, 10, 0.27)
    hollow = 2.7 * mound(x, y, -7, 0.13 * x - 8, 29, 7, 0.13)
    transition = min(distance / 22.0, 1.0)
    transition = transition * transition * (3.0 - 2.0 * transition)
    beach = min(distance, 14.0) * (0.15 - 0.075 * shelter)
    exposed_shoulder = exposed * min(distance, 14.0) * 0.16
    broad_rise = (ridge + inland_knoll + north_head - hollow) * transition
    relief_detail = math.sin(x * 0.155 + y * 0.09) * math.sin(y * 0.21) * 0.33 * transition
    return max(min(distance * 0.045, 0.4), beach + exposed_shoulder + broad_rise + relief_detail)



def write_heightmap(heights):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    rows = []
    for y in range(HEIGHT - 1, -1, -1):
        row = heights[y * WIDTH:(y + 1) * WIDTH]
        values = [round((h - MIN_HEIGHT) / (MAX_HEIGHT - MIN_HEIGHT) * 65535) for h in row]
        rows.append(b"\0" + struct.pack(f">{WIDTH}H", *values))
    header = struct.pack(">IIBBBBB", WIDTH, HEIGHT, 16, 0, 0, 0, 0)
    (MAP / "height.png").write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b"")
    )


def make_terrain(heights):
    vertices = [(X_MIN + x * STEP, Y_MIN + y * STEP, heights[y * WIDTH + x])
                for y in range(HEIGHT) for x in range(WIDTH)]
    faces = []
    for y in range(HEIGHT - 1):
        for x in range(WIDTH - 1):
            i = y * WIDTH + x
            faces.append((i, i + 1, i + 1 + WIDTH))
            faces.append((i, i + 1 + WIDTH, i + WIDTH))
    mesh = bpy.data.meshes.new("Ada, 1 m yükseklik ağı")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    for face in mesh.polygons:
        face.use_smooth = True
    island = bpy.data.objects.new("Kırılmış Burun", mesh)
    bpy.context.collection.objects.link(island)
    return island


def material(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


def preview(island):
    scene = bpy.context.scene
    island.data.materials.append(material("Clay preview", (0.67, 0.58, 0.43), 0.89))
    bpy.ops.mesh.primitive_plane_add(size=1600, location=(0, 0, SEA))
    bpy.context.object.name = "Preview water"
    bpy.context.object.data.materials.append(material("Preview water", (0.06, 0.25, 0.31), 0.9))

    bpy.ops.object.light_add(type="SUN", rotation=(0.90, -0.75, -0.45))
    bpy.context.object.data.energy = 2.1
    bpy.context.object.data.angle = 0.14
    scene.world = bpy.data.worlds.new("Preview sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs["Color"].default_value = (0.55, 0.64, 0.72, 1)
    scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.38
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1200
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 820
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88
    for name, location, scale in [
        ("kirilmis-burun", (125, -190, 65), 155),
        ("kirilmis-burun-kusbakisi", (0, 0, 230), 156),
    ]:
        camera.location = location
        camera.data.ortho_scale = scale
        camera.rotation_euler = (Vector((0, 2, 0)) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(PREVIEWS / f"{name}.jpg")
        bpy.ops.render.render(write_still=True)


def main():
    (MAP / "source").mkdir(parents=True, exist_ok=True)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    heights = [relief(X_MIN + x * STEP, Y_MIN + y * STEP)
               for y in range(HEIGHT) for x in range(WIDTH)]
    island = make_terrain(heights)
    bpy.context.view_layer.objects.active = island
    island.select_set(True)
    reduction = island.modifiers.new("Silhouette-preserving reduction", "DECIMATE")
    reduction.ratio = 0.32
    bpy.ops.object.modifier_apply(modifier=reduction.name)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(MAP / "source" / "island.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(MAP / "island.glb"), use_selection=True, export_materials="NONE")
    write_heightmap(heights)
    metadata = {
        "sea_level_m": SEA,
        "grid": {"width": WIDTH, "height": HEIGHT, "spacing_m": STEP,
                 "world_x_min_m": X_MIN, "godot_z_first_row_m": -(Y_MIN + HEIGHT - 1),
                 "min_height_m": MIN_HEIGHT, "max_height_m": MAX_HEIGHT},
        "terrain_triangles": len(island.data.polygons),
        "landmarks": {
            "sheltered_landing_godot_xz": [19, -5],
            "future_rock_zones_godot_xz": [[-51, -17], [-48, 13], [55, -29]],
        },
    }
    (MAP / "terrain.json").write_text(json.dumps(metadata, indent=2) + "\n")
    if "--preview" in sys.argv:
        preview(island)


if __name__ == "__main__":
    main()
