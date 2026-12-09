"""Build four seamless colour textures and their contact sheet."""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, map_coordinates

PROJECT = Path(__file__).resolve().parents[1]
OUTPUT = PROJECT / "assets" / "terrain"
SIZE = 512
Y, X = np.mgrid[:SIZE, :SIZE]
DETAILS = (
    ("kum", "Kum", "Kıyı ve sığ plaj"),
    ("toprak", "Toprak", "Patikalar ve kazılabilir zemin"),
    ("cimen", "Çimenli zemin", "Çayır ve orman açıklığı"),
    ("kaya", "Kaya", "Falez ve açık taş yüzeyi"),
)


def standardize(values):
    return (values - values.mean()) / values.std()


def noise(rng, cells):
    lattice = rng.random((cells, cells))
    scale = cells / SIZE
    values = map_coordinates(lattice, [Y * scale, X * scale], order=3, mode="grid-wrap")
    return standardize(values)


def blend(first, second, weight):
    weight = np.clip(weight, 0, 1)[..., None]
    return np.asarray(first) * (1 - weight) + np.asarray(second) * weight


def shade(rgb, amount):
    return rgb + amount[..., None] * np.array([1.00, 0.96, 0.88])


def specks(rng, count, sigma):
    scatter = np.zeros((SIZE, SIZE))
    row, col = rng.integers(0, SIZE, size=(2, count))
    np.add.at(scatter, (row, col), rng.uniform(.3, 1.0, count))
    return np.clip(gaussian_filter(scatter, sigma, mode="wrap") * (2 * np.pi * np.prod(sigma)), 0, 1)


def sand(rng):
    broad, grain = noise(rng, 5), noise(rng, 128)
    fine = rng.uniform(-1, 1, (SIZE, SIZE))
    phase = 2 * np.pi * (4 * X + 6 * Y) / SIZE + 0.48 * noise(rng, 6)
    ripple = np.sin(phase) * np.clip(0.35 + 0.18 * noise(rng, 7), 0.0, 0.75)
    base = blend([218, 191, 146], [184, 154, 113], 0.36 + 0.09 * broad)
    rgb = shade(base, 2.0 * grain + 2.7 * fine + 3.3 * ripple)
    rgb = blend(rgb, [160, 133, 101], 0.55 * specks(rng, 410, (.7, 1.0)))
    return blend(rgb, [235, 210, 168], 0.65 * specks(rng, 340, (1.0, .6)))


def soil(rng):
    broad, clumps = noise(rng, 7), noise(rng, 24)
    base = blend([100, 74, 52], [153, 119, 84], 0.52 + 0.15 * broad + 0.09 * clumps)
    ridge = np.clip(noise(rng, 50) + 0.55 * clumps, 0, 2.8)
    rgb = shade(base, 2.3 * noise(rng, 150) + 2.3 * ridge)
    grit = specks(rng, 1400, (.8, 1.05))
    rgb = blend(rgb, [182, 153, 110], grit * 0.55)
    return blend(rgb, [70, 53, 38], 0.5 * specks(rng, 840, (1.2, 1.0)))


def grass(rng):
    base = soil(rng)
    clusters, patches = noise(rng, 10), noise(rng, 29)
    green = blend([82, 104, 52], [130, 139, 74], 0.48 + 0.18 * noise(rng, 12))
    coverage = np.clip(0.72 + 0.19 * clusters + 0.105 * patches, 0.17, .96)
    rgb = blend(base, green, coverage)
    blades = specks(rng, 3000, (1.8, .46))
    leaning = np.roll(blades, 1, axis=1)
    rgb = blend(rgb, [151, 151, 81], 0.55 * leaning * coverage)
    rgb = blend(rgb, [57, 78, 44], 0.46 * blades * coverage)
    return shade(rgb, 2.8 * noise(rng, 88))


def rock(rng):
    broad, broken = noise(rng, 6), noise(rng, 24)
    phase = 2 * np.pi * (2 * X + 7 * Y) / SIZE + 1.05 * noise(rng, 5)
    sediment = np.sin(phase)
    fissures = np.clip((np.cos(phase + 0.31 * broken) - 0.81) * 4.8, 0, 1)
    fissures *= np.clip(0.45 + 0.24 * noise(rng, 10), 0.03, 0.72)
    base = blend([119, 116, 103], [169, 161, 138], 0.47 + 0.19 * broad + 0.09 * broken)
    rgb = shade(base, sediment * 5.0 + 2.6 * noise(rng, 91))
    rgb = blend(rgb, [97, 92, 77], fissures * .54)
    return blend(rgb, [187, 176, 151], .35 * specks(rng, 510, (.7, 1.2)))


def make_contact_sheet(tiles):
    board = Image.new("RGB", (1088, 1260), "#152328")
    draw = ImageDraw.Draw(board)
    bold = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    regular = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    try:
        title = ImageFont.truetype(bold, 37)
        label = ImageFont.truetype(bold, 25)
        small = ImageFont.truetype(regular, 18)
    except OSError:
        title = label = small = ImageFont.load_default()
    draw.text((38, 29), "Ada Fethi / Arazi dokuları", font=title, fill="#f4ebd7")
    draw.text((40, 82), "Renk dokuları · Tekrar eden yüzey örnekleri", font=small, fill="#b4c3bf")
    for i, ((_, name, use), tile) in enumerate(zip(DETAILS, tiles)):
        x, y = 40 + (i % 2) * 520, 125 + (i // 2) * 550
        board.paste(tile.resize((480, 465), Image.Resampling.LANCZOS), (x, y))
        draw.text((x, y + 480), name, font=label, fill="#f4ebd7")
        draw.text((x, y + 515), use, font=small, fill="#b4c3bf")
    board.save(PROJECT / "docs" / "previews" / "arazi-dokulari.jpg", quality=92, optimize=True)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    tiles = []
    for (key, _, _), make in zip(DETAILS, (sand, soil, grass, rock)):
        rng = np.random.default_rng(8221 + len(tiles) * 41)
        texture = Image.fromarray(np.clip(np.rint(make(rng)), 0, 255).astype(np.uint8))
        texture.save(OUTPUT / f"{key}.png", optimize=True)
        tiles.append(texture)
    make_contact_sheet(tiles)


if __name__ == "__main__":
    main()
