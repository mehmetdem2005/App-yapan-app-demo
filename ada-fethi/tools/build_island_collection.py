"""Build nine authored terrain studies and a Blender overview of the collection."""

import argparse
import json
import math
import struct
import sys
import zlib
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_first_island import material

PROJECT = Path(__file__).resolve().parents[1]
MAPS = PROJECT / "maps"
MIN_HEIGHT, MAX_HEIGHT = -14.0, 54.0
TRIANGLE_BUDGET = 5_800

# Each entry sets shoreline control points, ridge ellipses, drainage lines,
# a landing, and a woodland footprint in Blender metres.
ISLANDS = (
    {
        "id": "cift_sirt", "name": "Çift Sırt", "shape": "İki sırt arasında geçit",
        "coast": [(-139, 12), (-129, -24), (-94, -52), (-68, -62), (-40, -48),
                  (-19, -27), (11, -22), (40, -43), (66, -57), (100, -49), (132, -25),
                  (141, 4), (125, 30), (99, 44), (76, 40), (54, 26), (29, 22),
                  (1, 34), (-31, 51), (-66, 54), (-98, 46), (-120, 36)],
        "ridges": [(-77, 2, 43, 26, .22, 28), (77, -3, 38, 23, -.14, 23)],
        "drainage": [([(-73, 2), (-53, -17), (-29, -26)], 6, 11),
                     ([(85, 3), (64, 12), (39, 26)], 4, 10)],
        "landing": [-5, -19], "wood": [-76, 18, 34, 16],
    },
    {
        "id": "ince_dil", "name": "İnce Dil", "shape": "Alçak kum dili ve geniş iç kesim",
        "coast": [(-112, 21), (-103, -16), (-79, -47), (-49, -57), (-19, -46),
                  (8, -31), (33, -35), (59, -38), (89, -34), (116, -21), (137, -7),
                  (138, 1), (118, -3), (93, -12), (65, -15), (41, -9), (24, 9),
                  (16, 31), (-8, 49), (-41, 61), (-70, 52), (-97, 39)],
        "ridges": [(-59, 9, 47, 31, .37, 18), (-18, 20, 25, 17, .5, 9)],
        "drainage": [([(-57, 16), (-41, -8), (-20, -31)], 4, 13)],
        "landing": [57, -24], "wood": [-62, 16, 32, 22],
    },
    {
        "id": "uc_koy", "name": "Üç Koy", "shape": "Üç ayrı sığınak ve merkezde ormanlık sırt",
        "coast": [(-115, -2), (-105, -19), (-83, -13), (-72, -27), (-89, -45),
                  (-77, -55), (-54, -61), (-30, -76), (-3, -69), (4, -47),
                  (22, -39), (38, -47), (51, -64), (85, -58), (112, -36),
                  (117, -12), (102, 6), (86, 4), (72, 17), (78, 32), (93, 42),
                  (73, 61), (39, 70), (10, 64), (-10, 50), (-36, 55), (-65, 66),
                  (-101, 50), (-116, 24)],
        "ridges": [(-37, 26, 45, 22, .28, 26), (10, 16, 37, 23, -.65, 20)],
        "drainage": [([(-36, 17), (-59, 2), (-72, -23)], 6, 11),
                     ([(17, 18), (39, 4), (85, 12)], 5, 11),
                     ([(10, 13), (15, -9), (19, -36)], 8, 12)],
        "landing": [21, -34], "wood": [-35, 15, 30, 22],
    },
    {
        "id": "tek_yamac", "name": "Tek Yamaç", "shape": "Kuzeyde yükselen, güneyde denize yayılan ada",
        "coast": [(-125, 5), (-108, -30), (-83, -49), (-52, -58), (-14, -57),
                  (18, -65), (58, -63), (91, -55), (120, -39), (133, -15),
                  (121, 13), (98, 30), (59, 45), (41, 54), (11, 50),
                  (-17, 60), (-43, 54), (-68, 57), (-85, 47), (-111, 39)],
        "ridges": [(-43, 31, 55, 17, .08, 30), (18, 29, 39, 21, -.20, 20),
                   (66, 23, 35, 15, -.38, 17)],
        "drainage": [([(-30, 30), (-20, 8), (-12, -16), (6, -53)], 8, 12),
                     ([(51, 27), (50, 8), (67, -30)], 5, 11)],
        "landing": [45, -54], "wood": [-45, -3, 55, 21],
    },
    {
        "id": "ay_koyu", "name": "Ay Koyu", "shape": "Uzun batı burnunun koruduğu hilal koy",
        "coast": [(-144, -30), (-137, -54), (-109, -67), (-80, -64), (-48, -48),
                  (-21, -30), (7, -22), (36, -19), (57, -3), (66, 14), (79, 23),
                  (87, 15), (83, -9), (103, -16), (127, 4), (137, 28), (127, 52),
                  (103, 68), (69, 73), (30, 61), (12, 45), (-19, 38), (-45, 27),
                  (-64, 15), (-89, 8), (-113, -3), (-137, -14)],
        "ridges": [(-67, -26, 51, 14, .52, 16), (1, 12, 47, 17, .46, 22),
                   (80, 44, 36, 19, .02, 21)],
        "drainage": [([(-27, 7), (-13, -4), (-9, -21)], 7, 10),
                     ([(60, 52), (68, 39), (65, 15)], 5, 9)],
        "landing": [27, -13], "wood": [-34, 2, 38, 15],
    },
    {
        "id": "catalli_burun", "name": "Çatallı Burun", "shape": "İki kara uzantısı arasında dar deniz geçidi",
        "coast": [(-118, 14), (-105, -16), (-89, -37), (-58, -47), (-44, -60),
                  (-12, -57), (15, -47), (43, -60), (83, -68), (111, -59),
                  (117, -45), (100, -36), (72, -34), (47, -25), (28, -11),
                  (31, 7), (54, 17), (83, 21), (112, 23), (124, 44), (113, 59),
                  (87, 60), (55, 48), (25, 44), (-5, 48), (-31, 65), (-60, 56),
                  (-87, 44), (-111, 36)],
        "ridges": [(-53, 17, 45, 25, -.18, 25), (55, 33, 48, 12, .12, 15),
                   (58, -45, 41, 10, -.29, 12)],
        "drainage": [([(-56, 13), (-38, -3), (-15, -14), (29, -13)], 7, 12)],
        "landing": [21, -13], "wood": [-59, 14, 36, 25],
    },
    {
        "id": "daginik_sirt", "name": "Dağınık Sırt", "shape": "Düz batı ovası ve doğuda üç alçak yükselti",
        "coast": [(-135, -18), (-124, -44), (-100, -55), (-65, -63), (-37, -59),
                  (-7, -67), (21, -63), (39, -48), (64, -46), (94, -32), (123, -13),
                  (139, 12), (127, 35), (106, 46), (83, 43), (60, 56), (36, 62),
                  (15, 50), (-10, 52), (-39, 62), (-66, 53), (-94, 49), (-117, 35),
                  (-130, 13)],
        "ridges": [(41, 23, 29, 17, .6, 21), (86, 9, 29, 18, .22, 24),
                   (37, -30, 26, 16, -.55, 16), (-41, 11, 37, 20, -.15, 8)],
        "drainage": [([(56, 11), (39, 2), (20, -5), (-15, -24), (-67, -47)], 6, 13),
                     ([(47, 28), (33, 40), (17, 48)], 4, 9)],
        "landing": [-81, -44], "wood": [-63, 5, 53, 28],
    },
    {
        "id": "ters_fener", "name": "Ters Fener", "shape": "Kısa falez ve gölgeli kuzey koyu",
        "coast": [(-110, -16), (-94, -43), (-67, -62), (-41, -60), (-17, -72),
                  (12, -68), (30, -53), (58, -55), (91, -35), (121, -14), (126, 6),
                  (115, 28), (90, 32), (73, 25), (49, 27), (34, 43), (20, 58),
                  (-1, 66), (-22, 61), (-35, 44), (-29, 25), (-45, 14), (-68, 19),
                  (-79, 33), (-103, 30), (-115, 12)],
        "ridges": [(-46, -23, 47, 18, -.17, 24), (7, -11, 37, 15, .81, 21),
                   (79, -9, 32, 19, -.19, 13)],
        "drainage": [([(-24, -17), (-25, -2), (-34, 10), (-50, 15)], 8, 10),
                     ([(28, -22), (41, -10), (56, 18)], 4, 11)],
        "landing": [-51, 9], "wood": [-54, -13, 29, 19],
    },
    {
        "id": "yassi_ova", "name": "Yassı Ova", "shape": "Geniş kıyı ovası ve içeride aşınmış sırt",
        "coast": [(-146, -8), (-131, -27), (-101, -29), (-77, -45), (-45, -51),
                  (-12, -62), (23, -60), (59, -51), (88, -59), (114, -52),
                  (138, -39), (144, -15), (125, 7), (99, 19), (74, 23), (56, 40),
                  (30, 51), (4, 48), (-21, 55), (-49, 48), (-81, 37),
                  (-115, 35), (-136, 25), (-145, 9)],
        "ridges": [(-45, 21, 49, 20, .17, 12), (7, 21, 38, 19, -.14, 14),
                   (75, -22, 36, 15, -.27, 7)],
        "drainage": [([(-5, 28), (-3, 12), (-18, 1), (-30, -28), (-33, -47)], 7, 13),
                     ([(33, 21), (46, 10), (72, 13), (90, 18)], 4, 11)],
        "landing": [10, -52], "wood": [-79, 9, 45, 17],
    },
)


def coast_points(points):
    # Catmull-Rom curves interpolate the authored points without changing their placement.
    points = np.asarray(points, dtype=float)
    result = []
    for i, b in enumerate(points):
        a, c, d = points[(i - 1) % len(points)], points[(i + 1) % len(points)], points[(i + 2) % len(points)]
        for t in (0.0, 0.25, 0.5, 0.75):
            result.append(0.5 * (2*b + (-a+c)*t + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
    return result


def segment_distance(x, y, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x-a[0])*dx + (y-a[1])*dy)/(dx*dx + dy*dy), 0, 1)
    return (x-a[0]-t*dx)**2 + (y-a[1]-t*dy)**2


def signed_distance(x, y, points):
    inside = np.zeros_like(x, dtype=bool)
    distance = np.full_like(x, np.inf, dtype=float)
    for a, b in zip(points, points[1:] + points[:1]):
        distance = np.minimum(distance, segment_distance(x, y, a, b))
        if a[1] != b[1]:
            intersects = ((a[1] > y) != (b[1] > y)) & (x < a[0] + (b[0]-a[0])*(y-a[1])/(b[1]-a[1]))
            inside ^= intersects
    return np.where(inside, np.sqrt(distance), -np.sqrt(distance))


def ellipse(x, y, cx, cy, length, width, angle):
    dx, dy = x-cx, y-cy
    u = (math.cos(angle)*dx + math.sin(angle)*dy)/length
    v = (-math.sin(angle)*dx + math.cos(angle)*dy)/width
    return np.exp(-(u*u + v*v))


def ramp(value, lower, upper):
    t = np.clip((value-lower)/(upper-lower), 0, 1)
    return t*t*(3-2*t)


def terrain(spec):
    coast = coast_points(spec["coast"])
    raw = np.asarray(coast)
    x0, y0 = (np.floor(raw.min(axis=0)).astype(int) // 2 * 2) - 16
    xmax, ymax = ((np.ceil(raw.max(axis=0)).astype(int) + 1) // 2 * 2) + 16
    x, y = np.meshgrid(np.arange(x0, xmax+1), np.arange(y0, ymax+1))
    flat = ellipse(x, y, *spec["landing"], 43, 31, 0)
    # Break up the more exposed headlands at a shorter wavelength than the beaches.
    phase = (spec["coast"][0][0] % 27) * 0.41
    detail_x = np.sin(y*.112+phase)*np.cos(x*.16-y*.03) + .32*np.sin(x*.34+y*.19)
    detail_y = np.sin(x*.123-phase)*np.cos(y*.14+x*.05) + .33*np.sin(y*.29-x*.23)
    distance = signed_distance(x + detail_x*(1.8-flat), y + detail_y*(1.8-flat), coast)

    bulk = np.zeros_like(distance)
    for cx, cy, length, width, angle, z in spec["ridges"]:
        bulk += z * ellipse(x + 3*detail_x, y + 3*detail_y, cx, cy, length, width, angle)
    valleys = np.zeros_like(distance)
    for path, depth, width in spec["drainage"]:
        nearest = np.minimum.reduce([segment_distance(x, y, a, b) for a, b in zip(path, path[1:])])
        valleys = np.maximum(valleys, depth*np.exp(-nearest/(width*width)))

    coast_grade = .15-.10*flat
    inland = ramp(distance, 2, 25+8*flat)
    weathering = (detail_x*.62 + detail_y*.44) * (1-.84*flat) * inland
    bank = np.minimum(np.maximum(distance, 0), 21) * coast_grade
    surface = np.maximum(np.minimum(distance*.04, .45), bank + (bulk-valleys)*inland + weathering)
    seabed = distance*(.22-.105*flat)
    heights = np.clip(np.where(distance > 0, surface, seabed), MIN_HEIGHT, MAX_HEIGHT)
    return (int(x0), int(y0)), heights


def create_mesh(name, origin, heights):
    x0, y0 = origin
    reduced = heights[::2, ::2]
    height, width = reduced.shape
    vertices = [(x0+x*2, y0+y*2, float(reduced[y, x])) for y in range(height) for x in range(width)]
    faces = []
    for y in range(height-1):
        for x in range(width-1):
            i = y*width+x
            faces.extend(((i, i+1, i+width+1), (i, i+width+1, i+width)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    for face in mesh.polygons:
        face.use_smooth = True
    island = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(island)
    bpy.context.view_layer.objects.active = island
    island.select_set(True)
    if len(faces) > TRIANGLE_BUDGET:
        reduction = island.modifiers.new("Terrain reduction", "DECIMATE")
        reduction.ratio = TRIANGLE_BUDGET / len(faces)
        bpy.ops.object.modifier_apply(modifier=reduction.name)
    return island


def write_heightmap(path, heights):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))

    height, width = heights.shape
    samples = np.rint((heights[::-1]-MIN_HEIGHT)/(MAX_HEIGHT-MIN_HEIGHT)*65535).astype(">u2")
    scanlines = b"".join(b"\0"+row.tobytes() for row in samples)
    header = struct.pack(">IIBBBBB", width, height, 16, 0, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+chunk(b"IDAT",zlib.compress(scanlines,9))+chunk(b"IEND",b""))


def write_map(spec, folder, origin, heights, island):
    x0, y0 = origin
    height, width = heights.shape
    land_y, land_x = np.where(heights > .03)
    cx, cy, rx, ry = spec["wood"]
    forest = [[round(cx+rx*math.cos(i*math.tau/10)), round(-cy+ry*math.sin(i*math.tau/10))] for i in range(10)]
    metadata = {
        "id": spec["id"], "name": spec["name"], "shape": spec["shape"], "sea_level_m": 0,
        "land_extent_m": [int(np.ptp(land_x)), int(np.ptp(land_y))],
        "highest_point_m": round(float(heights.max()), 2),
        "grid": {"width": width, "height": height, "spacing_m": 1,
                 "world_x_min_m": x0, "godot_z_first_row_m": -(y0+height-1),
                 "min_height_m": MIN_HEIGHT, "max_height_m": MAX_HEIGHT},
        "terrain_triangles": len(island.data.polygons),
        "landmarks": {"sheltered_landing_godot_xz": [spec["landing"][0], -spec["landing"][1]],
                      "future_forest_boundary_godot_xz": forest},
    }
    (folder/"terrain.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2)+"\n")
    write_heightmap(folder/"height.png", heights)
    template = (MAPS/"kirilmis_burun/preview.tscn").read_text()
    scene = template.replace("kirilmis_burun/island.glb", f'{spec["id"]}/island.glb')
    scene = scene.replace('name="KirilmisBurun"', f'name="{spec["id"]}"')
    (folder/"preview.tscn").write_text(scene)
    return metadata


def render_previews(islands, target):
    target.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    clay = material("Clay preview", (.63,.53,.39), .90)
    bpy.ops.mesh.primitive_plane_add(size=6000)
    bpy.context.object.data.materials.append(material("Sea level", (.055,.21,.27), .88))
    bpy.ops.object.light_add(type="SUN", rotation=(.7,-.72,-.30))
    bpy.context.object.data.energy = 2.4
    bpy.context.object.data.angle = .13
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = .35
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 322
    camera.data.clip_end = 1500
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 14
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 630
    scene.render.resolution_y = 430
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 91
    for island, spec in zip(islands, ISLANDS):
        island.data.materials.append(clay)
        aim = island.location.copy()
        camera.location = aim + Vector((129, -290, 325))
        camera.rotation_euler = (aim-camera.location).to_track_quat("-Z","Y").to_euler()
        scene.render.filepath = str(target/f'{spec["id"]}.jpg')
        bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview-directory", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    overview = []
    islands = []
    for spec in ISLANDS:
        bpy.ops.object.select_all(action="DESELECT")
        folder = MAPS/spec["id"]
        folder.mkdir(exist_ok=True)
        origin, heights = terrain(spec)
        island = create_mesh(spec["name"], origin, heights)
        overview.append(write_map(spec, folder, origin, heights, island))
        bpy.ops.export_scene.gltf(filepath=str(folder/"island.glb"), use_selection=True, export_materials="NONE")
        islands.append(island)
    for i, island in enumerate(islands):
        island.location = ((i % 3 - 1)*420, (1-i//3)*390, 0)
    source = MAPS/"source"
    source.mkdir(exist_ok=True)
    (source/".gdignore").touch()
    bpy.ops.wm.save_as_mainfile(filepath=str(source/"dokuz-ada.blend"), compress=True)
    (MAPS/"ada-katalogu.json").write_text(json.dumps(overview,ensure_ascii=False,indent=2)+"\n")
    if args.preview_directory:
        render_previews(islands,args.preview_directory)


if __name__ == "__main__":
    main()
