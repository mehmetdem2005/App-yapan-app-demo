"""Bake landscape paint weights from each authored island's one-metre height grid."""

import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

PROJECT = Path(__file__).resolve().parents[1]
MAPS = PROJECT / "maps"
TERRAIN = PROJECT / "assets" / "terrain"


def smooth(lower, upper, values):
    t = np.clip((values - lower) / (upper - lower), 0, 1)
    return t * t * (3 - 2 * t)


def noise(shape, scale, rng):
    coarse = rng.random((int(shape[0] / scale) + 4, int(shape[1] / scale) + 4))
    y, x = np.indices(shape, dtype=float)
    return map_coordinates(coarse, [y / scale + 1, x / scale + 1], order=3, mode="reflect") - 0.5


def forest_mask(x, z, points):
    inside = np.zeros_like(x, dtype=bool)
    for (x0, z0), (x1, z1) in zip(points, points[1:] + points[:1]):
        if z0 != z1:
            inside ^= ((z0 > z) != (z1 > z)) & (x < x0 + (x1 - x0) * (z - z0) / (z1 - z0))
    return gaussian_filter(inside.astype(float), 5)


def paint(path, seed):
    meta = json.loads((path / "terrain.json").read_text())
    grid = meta["grid"]
    h = np.asarray(Image.open(path / "height.png"), dtype=float)
    lo, hi = grid["min_height_m"], grid["max_height_m"]
    h = lo + h * (hi - lo) / 65535
    z, x = np.indices(h.shape, dtype=float)
    x += grid["world_x_min_m"]
    z += grid["godot_z_first_row_m"]
    rng = np.random.default_rng(1439 + seed)
    broad = noise(h.shape, 21, rng)
    fine = noise(h.shape, 4.4, rng)
    dz, dx = np.gradient(gaussian_filter(h, 0.8), grid["spacing_m"])
    slope = np.hypot(dx, dz)

    markers = meta["landmarks"]
    anchor_x, anchor_z = markers["sheltered_landing_godot_xz"]
    landing = np.exp(-((x - anchor_x) ** 2 + (z - anchor_z) ** 2) / 650)
    forest = forest_mask(x, z, markers["future_forest_boundary_godot_xz"])
    outcrops = np.zeros_like(h)
    for rock_x, rock_z in markers.get("future_rock_zones_godot_xz", []):
        outcrops = np.maximum(outcrops, np.exp(-((x - rock_x) ** 2 + (z - rock_z) ** 2) / 125))

    rock = smooth(.33, .63, slope + broad * .19 + fine * .16 + .24 * outcrops)
    rock *= smooth(-.8, 2.7, h + .9 * outcrops) * (1 - .68 * landing)
    shore_distance = distance_transform_edt(h > .07, sampling=grid["spacing_m"])
    beach_width = 5.0 + 11.0 * landing + 5.2 * broad + 2.0 * fine - 4.0 * rock
    beach_height = 1.45 + 1.1 * landing + 1.2 * broad
    sand = (1 - rock) * (1 - smooth(beach_width - 2.0, beach_width + 3.8, shore_distance))
    sand *= 1 - smooth(beach_height - .4, beach_height + 1.35, h)
    inland = np.maximum(0, 1 - rock - sand)
    grass = inland * smooth(.30, .72, .70 - .62 * slope + .46 * broad + .18 * fine + .30 * forest)
    soil = np.maximum(0, inland - grass)
    rgb = np.stack((sand, soil, grass), axis=2)
    # Keep the omitted fourth weight nonnegative after quantization.
    Image.fromarray(np.floor(np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(path / "paint.png", optimize=True)


def rock_normal():
    tile = np.asarray(Image.open(TERRAIN / "kaya.png").convert("L"), dtype=float) / 255
    fine_relief = gaussian_filter(tile, .85, mode="wrap") - gaussian_filter(tile, 10, mode="wrap")
    dx = (np.roll(fine_relief, -1, 1) - np.roll(fine_relief, 1, 1)) * 1.3
    dz = (np.roll(fine_relief, -1, 0) - np.roll(fine_relief, 1, 0)) * 1.3
    normals = np.stack((-dx, -dz, np.ones_like(dx)), axis=2)
    normals /= np.linalg.norm(normals, axis=2, keepdims=True)
    Image.fromarray(np.rint((normals * .5 + .5) * 255).astype(np.uint8)).save(TERRAIN / "kaya_normal.png", optimize=True)


def main():
    ids = ["kirilmis_burun"] + [entry["id"] for entry in json.loads((MAPS / "ada-katalogu.json").read_text())]
    for i, island_id in enumerate(ids):
        paint(MAPS / island_id, i)
    rock_normal()


if __name__ == "__main__":
    main()
