"""Blender ile sabit Kuzgun Limanı arazisini üret."""
import json
import struct
import zlib
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_island_collection as maps

SPEC = {
    "id": "kuzgun_limani", "name": "Kuzgun Limanı",
    "shape": "Batıda alçak burun, geniş kıyı düzlüğü ve yumuşak doğu sırtı",
    "coast": [
        (-132, 10), (-124, -4), (-121, -18), (-110, -26),
        (-98, -45), (-79, -55), (-65, -57), (-60, -53),
        (-64, -44), (-78, -35), (-77, -26), (-63, -19),
        (-43, -16), (-26, -17), (-6, -24), (14, -42),
        (36, -57), (57, -60), (72, -53), (73, -42), (81, -34),
        (103, -28), (120, -17), (124, -6), (112, 7), (109, 21),
        (96, 37), (74, 44), (57, 59), (33, 66), (9, 64),
        (-10, 55), (-26, 59), (-44, 71), (-68, 72), (-87, 62),
        (-94, 47), (-108, 37), (-124, 32),
    ],
    "ridges": [(-94,-18,31,22,1.1,3),(-63,39,38,29,.25,8),
               (-15,28,33,23,-.15,3),(37,21,46,32,-.47,13),
               (66,-12,34,23,-.56,5),(44,-36,25,17,.3,2)],
    "drainage": [([(-32,43),(-24,30),(-18,14),(-16,-13)],1.6,11)],
    "wood": [-52,28,37,21], "landing": [-32,-13],
}


def soften(heights):
    # Kıyı çevresinde keskin basamakları yumuşat. 1 m örnek aralığı.
    for _ in range(16):
        padded = np.pad(heights,1,mode="edge")
        heights = (4*heights + padded[1:-1,:-2] + padded[1:-1,2:]
                   + padded[2:,1:-1] + padded[:-2,1:-1])/8
    return heights


def write_coast_distance(folder, island, grid):
    """Store horizontal metres to the exported shoreline at half-metre intervals."""
    x0, z0 = grid["world_x_min_m"], grid["godot_z_first_row_m"]
    width, height = grid["width"]*2, grid["height"]*2
    distances = np.full((height, width), 16.0)
    vertices = np.array([tuple(v.co) for v in island.data.vertices])
    for face in island.data.polygons:
        tri = vertices[list(face.vertices)]
        crossings = []
        for a, b in zip(tri, np.roll(tri, -1, axis=0)):
            if (a[2] > 0) != (b[2] > 0):
                hit = a + (b-a)*a[2]/(a[2]-b[2])
                crossings.append(np.array([hit[0]-x0, -hit[1]-z0])*2)
        if len(crossings) != 2:
            continue
        a, b = crossings
        edge = b-a
        if edge @ edge < 1e-10:
            continue
        left, top = np.maximum(0, np.floor(np.minimum(a,b))-32).astype(int)
        right, bottom = np.minimum([width,height], np.ceil(np.maximum(a,b))+33).astype(int)
        z, x = np.mgrid[top:bottom, left:right]
        t = np.clip(((x-a[0])*edge[0]+(z-a[1])*edge[1])/(edge @ edge), 0, 1)
        dist = np.hypot(x-a[0]-t*edge[0], z-a[1]-t*edge[1])*0.5
        region = distances[top:bottom, left:right]
        np.minimum(region, dist, out=region)

    def chunk(tag, data):
        return struct.pack(">I", len(data))+tag+data+struct.pack(">I", zlib.crc32(tag+data))

    samples = np.rint(distances*255/16).astype("uint8")
    rows = b"".join(b"\0" + row.tobytes() for row in samples)
    header = struct.pack(">IIBBBBB", width, height, 8, 0, 0, 0, 0)
    (folder/"kiyi/mesafe.png").write_bytes(
        b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR", header)+chunk(b"IDAT", zlib.compress(rows,9))+chunk(b"IEND", b""))


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    folder = maps.MAPS / SPEC["id"]
    source = folder / "source"
    source.mkdir(exist_ok=True, parents=True)
    (source / ".gdignore").touch()
    origin, heights = maps.terrain(SPEC)
    x, y = np.meshgrid(np.arange(heights.shape[1])+origin[0], np.arange(heights.shape[0])+origin[1])
    # Kıyıdan geçide, ardından sırtın batı omzuna çıkan kademeli patika.
    route = [(-32,-13,.26),(-33,0,1.35),(-42,10,2.9),(-53,19,5.1),
             (-59,28,7.1),(-59,39,9.4)]
    best = np.full_like(heights, np.inf)
    grade = heights.copy()
    for (ax,ay,az),(bx,by,bz) in zip(route, route[1:]):
        dx, dy = bx-ax, by-ay
        t = np.clip(((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy),0,1)
        distance = np.hypot(x-ax-t*dx,y-ay-t*dy)
        grade = np.where(distance<best,az+t*(bz-az),grade)
        best = np.minimum(best,distance)
    weight = (1-maps.ramp(best,2.2,10))*maps.ramp(heights,0.05,0.35)
    heights += (grade-heights)*weight
    # 32 × 18 m iç teras, yaklaşık yüzde iki boyuna eğim.
    terrace = (1-maps.ramp(abs(x+31),16,29))*(1-maps.ramp(abs(y-2),9,21))
    heights += (1.68 + .02*(y-2)-heights)*terrace
    # Tüm yönlerde eğimi sınırlayarak sivri tepeleri törpüle.
    for _ in range(48):
        pad = np.pad(heights,1,mode="edge")
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)]:
            neighbor = pad[1+dy:1+dy+heights.shape[0],1+dx:1+dx+heights.shape[1]]
            np.minimum(heights,neighbor+.35*np.hypot(dx,dy),out=heights)
    heights = soften(heights)
    island = maps.create_mesh(SPEC["name"],origin,heights)
    island.data.materials.append(maps.material("Kuzgun • Kil", (.34, .285, .19), .98))
    meta = maps.write_map(SPEC,folder,origin,heights,island)
    meta["landmarks"]["terrace_center_godot_xz"] = [-31,-2]
    meta["landmarks"]["ridge_route_godot_xz"] = [[a,-b] for a,b,_ in route]
    meta["landmarks"]["future_rock_zones_godot_xz"] = [[37,-21],[66,12],[-63,-39]]
    (folder/"terrain.json").write_text(json.dumps(meta,ensure_ascii=False,indent=2)+"\n")
    scene = (maps.MAPS/"kirilmis_burun/preview.tscn").read_text()
    scene = scene.replace("kirilmis_burun/", "kuzgun_limani/").replace("KirilmisBurun","KuzgunLimani")
    grid = meta["grid"]
    write_coast_distance(folder, island, grid)
    bounds = (grid["world_x_min_m"],grid["godot_z_first_row_m"],grid["width"],grid["height"])
    scene = "\n".join(line for line in scene.splitlines() if "paint" not in line)
    scene = scene.replace('[sub_resource type="StandardMaterial3D"', '[ext_resource type="ShaderMaterial" path="res://maps/kuzgun_limani/kiyi/kiyi.tres" id="3_coast"]\n\n[sub_resource type="StandardMaterial3D"',1)
    scene = scene.replace('script = ExtResource("2_surface")', 'script = ExtResource("2_surface")\ncoast_material = ExtResource("3_coast")\npaint_bounds = Vector4%s' % (bounds,))
    scene = scene.replace('size = 220.0','size = 177.0')
    (folder/"preview.tscn").write_text(scene+"\n")
    template = (maps.MAPS/"kirilmis_burun/demo.tscn").read_text()
    (folder/"demo.tscn").write_text(template.replace("kirilmis_burun/", "kuzgun_limani/"))
    bpy.ops.wm.save_as_mainfile(filepath=str(source/"island.blend"),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(folder/"island.glb"),use_selection=True,export_materials="EXPORT")


if __name__ == "__main__":
    build()
