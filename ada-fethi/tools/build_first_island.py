"""Build the first island's terrain, heightmap and clay previews in Blender."""

import json
import math
import struct
import sys
import zlib
from pathlib import Path

import bpy
from mathutils import Vector, noise

PROJECT = Path(__file__).resolve().parents[1]
MAP = PROJECT / "maps" / "kirilmis_burun"
PREVIEWS = PROJECT / "docs" / "previews"
X_MIN, Y_MIN = -138, -96
WIDTH, HEIGHT = 277, 200
ISLAND_SCALE = 1.8
STEP = 1.0
SEA = 0.0
MIN_HEIGHT, MAX_HEIGHT = -9.0, 32.0

# South-facing pocket beach below a long ridge. The eastern headland
# breaks into two short spurs, while the lower western cape shelters the bay.
CONTROL = [
    (-65, -21), (-61, -25), (-53, -26), (-44, -21), (-36, -15),
    (-26, -11), (-17, -10), (-8, -12), (0, -15), (7, -20),
    (13, -27), (22, -32), (31, -34), (39, -31), (48, -24),
    (47, -18), (51, -15), (64, -13), (67, -8), (64, -3),
    (55, 0), (53, 6), (56, 12), (54, 17), (47, 21),
    (35, 24), (26, 30), (17, 34), (7, 31), (-3, 28),
    (-13, 29), (-21, 37), (-30, 40), (-39, 37), (-46, 31),
    (-53, 28), (-60, 21), (-61, 15), (-58, 10), (-63, 6),
    (-69, -5), (-69, -13),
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


def smooth_ramp(value, start, end):
    t = max(0.0, min(1.0, (value - start) / (end - start)))
    return t * t * (3 - 2 * t)


# Surveyed drainage lines in design metres. Branches join the main
# south-facing channel instead of producing isolated dips in the ridge.
CHANNELS = (
    ((-19, 22), (-12, 14), (-10, 6), (-14, -1), (-19, -11)),
    ((-37, 19), (-28, 15), (-20, 10), (-10, 6)),
    ((10, 21), (4, 16), (0, 9), (-6, 4), (-10, 6)),
    ((-35, 29), (-40, 33), (-44, 37)),
)


def channel_distance(x, y, path):
    distance_sq = float("inf")
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        dx, dy = bx - ax, by - ay
        along = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        distance_sq = min(distance_sq, (x - ax - dx * along) ** 2 + (y - ay - dy * along) ** 2)
    return math.sqrt(distance_sq)


def relief(x, y):
    beach_zone = mound(x, y, -20, -8, 34, 13, -0.15)
    headland = mound(x, y, 46, -9, 21, 11, 0.79)
    outer_coast = mound(x, y, -48, 25, 24, 14, -0.72)
    rock_strength = max(headland, outer_coast)
    breakup = noise.noise_vector(Vector((x * 0.18, y * 0.18, 7.2)))
    retreat = rock_strength * (1 - 0.75 * beach_zone)
    distance = signed_distance(x + 2.0 * breakup.x * retreat, y + 2.0 * breakup.y * retreat)
    if distance <= 0:
        slope = 0.21 + 0.19 * rock_strength - 0.13 * beach_zone
        return max(MIN_HEIGHT, distance * slope)

    broad_noise = noise.fractal(Vector((x * 0.055, y * 0.055, 21.5)), 1.05, 2.0, 3)
    detail = noise.noise(Vector(((x + 0.8 * y) * 0.37, y * 0.29, 9.1)))
    bank = min(distance, 16) * (0.13 - 0.08 * beach_zone)
    cape = 3.1 * mound(x, y, -59, -14, 15, 6, 0.27) * smooth_ramp(distance, 1, 13)
    ledges = (7.0 + 0.9 * detail) * headland * smooth_ramp(distance, 0.8, 7.5)
    ledges += (3.8 + 0.55 * detail) * outer_coast * smooth_ramp(distance, 0.6, 5.0)

    ridge = 11.6 * mound(x, y, -31, 20, 25, 11, -0.39)
    ridge += 6.8 * mound(x, y, -21, 19, 24, 10, -0.83)
    ridge += 7.2 * mound(x, y, 12, 18, 22, 9, 0.48)
    inland = smooth_ramp(distance, 1.5, 18)
    cuts = [depth * math.exp(-(channel_distance(x, y, path) / width) ** 2)
            for path, depth, width in zip(CHANNELS, (6.8, 4.9, 4.1, 2.4), (4.9, 3.3, 3.8, 2.7))]
    grain = (1.35 * broad_noise + 0.26 * detail) * (1 - 0.84 * beach_zone)
    height = bank + cape + ledges + (ridge - max(cuts) + grain) * inland
    return max(min(distance * 0.035, 0.35), height)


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
        ("kirilmis-burun", (145, -325, 206), 274),
        ("kirilmis-burun-kusbakisi", (0, 0, 415), 281),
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
    heights = [max(MIN_HEIGHT, relief((X_MIN + x * STEP) / ISLAND_SCALE,
                                      (Y_MIN + y * STEP) / ISLAND_SCALE) * 1.18)
               for y in range(HEIGHT) for x in range(WIDTH)]
    island = make_terrain(heights)
    bpy.context.view_layer.objects.active = island
    island.select_set(True)
    reduction = island.modifiers.new("Silhouette-preserving reduction", "DECIMATE")
    reduction.ratio = 13_000 / len(island.data.polygons)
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
            "sheltered_landing_godot_xz": [-32, 13],
            "future_rock_zones_godot_xz": [[-88, -43], [65, 34], [103, 14]],
            "future_forest_boundary_godot_xz": [[-89, -9], [-73, -33], [-39, -48],
                                                 [-16, -39], [-12, -19], [-27, -3],
                                                 [-62, 0]],
            "future_boar_clearing_godot_xz": [-53, -12],
            "future_squirrel_grove_godot_xz": [-55, -39],
        },
    }
    (MAP / "terrain.json").write_text(json.dumps(metadata, indent=2) + "\n")
    if "--preview" in sys.argv:
        preview(island)


if __name__ == "__main__":
    main()
