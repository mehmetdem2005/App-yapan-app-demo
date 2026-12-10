#!/usr/bin/env python3
"""Download CC0 Poly Haven grass model previews and build four lightweight alpha cards."""

from __future__ import annotations

import io
import json
import urllib.request
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "grass"
OUT.mkdir(parents=True, exist_ok=True)

SOURCES = {
    "medium_01_front": "https://cdn.polyhaven.com/asset_img/renders/grass_medium_01/orth_front.png?height=1024&quality=95",
    "medium_01_side": "https://cdn.polyhaven.com/asset_img/renders/grass_medium_01/orth_side.png?height=1024&quality=95",
    "medium_02_front": "https://cdn.polyhaven.com/asset_img/renders/grass_medium_02/orth_front.png?height=1024&quality=95",
    "medium_02_side": "https://cdn.polyhaven.com/asset_img/renders/grass_medium_02/orth_side.png?height=1024&quality=95",
}


def fetch(url: str) -> Image.Image:
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "AdaFethiGrassCards/1.0 (game asset build)"},
    )
    with urllib.request.urlopen(request, timeout=45) as response:
        payload = response.read()
    image = Image.open(io.BytesIO(payload)).convert("RGBA")
    if image.width < 256 or image.height < 256:
        raise RuntimeError(f"Unexpected source image size: {image.size} from {url}")
    return image


def ensure_alpha(image: Image.Image) -> Image.Image:
    alpha = image.getchannel("A")
    lo, hi = alpha.getextrema()
    if lo != hi:
        return image
    # Poly Haven preview thumbnails are normally transparent. If a CDN rendition
    # arrives flattened on black, remove only the near-black background pixels.
    rgb = image.convert("RGB")
    pixels = rgb.load()
    mask = Image.new("L", image.size, 0)
    mp = mask.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b = pixels[x, y]
            brightness = max(r, g, b)
            mp[x, y] = 0 if brightness < 9 else min(255, max(0, int((brightness - 9) * 5)))
    image.putalpha(mask)
    return image


def largest_tuft_bbox(alpha: Image.Image) -> tuple[int, int, int, int] | None:
    # Orthographic source renders can show several tufts across one ground strip.
    # Dilate the mask slightly so detached blade tips remain attached to their tuft,
    # then keep the largest individual cluster rather than baking the whole strip.
    mask = alpha
    width, height = mask.size
    pixels = mask.load()
    visited = bytearray(width * height)
    best_area = 0
    best_box = None
    for y in range(height):
        for x in range(width):
            start = y * width + x
            if visited[start] or pixels[x, y] <= 20:
                continue
            visited[start] = 1
            stack = [(x, y)]
            area = 0
            min_x = max_x = x
            min_y = max_y = y
            while stack:
                px, py = stack.pop()
                area += 1
                min_x = min(min_x, px)
                max_x = max(max_x, px)
                min_y = min(min_y, py)
                max_y = max(max_y, py)
                for oy in (-1, 0, 1):
                    ny = py + oy
                    if ny < 0 or ny >= height:
                        continue
                    for ox in (-1, 0, 1):
                        if ox == 0 and oy == 0:
                            continue
                        nx = px + ox
                        if nx < 0 or nx >= width:
                            continue
                        index = ny * width + nx
                        if not visited[index] and pixels[nx, ny] > 20:
                            visited[index] = 1
                            stack.append((nx, ny))
            if area > best_area:
                best_area = area
                best_box = (min_x, min_y, max_x + 1, max_y + 1)
    if best_box is None:
        return None
    x0, y0, x1, y1 = best_box
    pad = 14
    return (max(0, x0 - pad), max(0, y0 - pad), min(width, x1 + pad), min(height, y1 + pad))


def fit_card(source: Image.Image, dry: bool, flip: bool, angle: float, output: Path) -> None:
    image = ensure_alpha(source.copy())
    bbox = largest_tuft_bbox(image.getchannel("A"))
    if bbox is None:
        raise RuntimeError(f"Source grass image has no visible tuft: {output.name}")
    image = image.crop(bbox)
    if flip:
        image = ImageOps.mirror(image)
    rgb = Image.merge("RGB", image.split()[:3])
    if dry:
        hsv = rgb.convert("HSV")
        h, s, v = hsv.split()
        h = h.point(lambda p: (p + 18) % 256)
        s = s.point(lambda p: int(p * 0.70))
        v = v.point(lambda p: min(255, int(p * 0.92 + 7)))
        rgb = Image.merge("HSV", (h, s, v)).convert("RGB")
        rgb = ImageEnhance.Color(rgb).enhance(0.88)
        rgb = ImageEnhance.Brightness(rgb).enhance(1.16)
    else:
        rgb = ImageEnhance.Brightness(rgb).enhance(1.18)
        rgb = ImageEnhance.Color(rgb).enhance(1.08)
    image = Image.merge("RGBA", (*rgb.split(), image.getchannel("A")))
    if angle:
        image = image.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    # Keep the complete tuft visible with transparent breathing room for alpha mipmaps.
    image.thumbnail((440, 440), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((512 - image.width) // 2, (512 - image.height) // 2))
    canvas.save(output, optimize=True)


source_images = {key: fetch(url) for key, url in SOURCES.items()}
fit_card(source_images["medium_01_front"], False, False, -2, OUT / "grass_green_01.png")
fit_card(source_images["medium_01_side"], False, True, 3, OUT / "grass_green_02.png")
fit_card(source_images["medium_02_front"], True, False, -3, OUT / "grass_dry_01.png")
fit_card(source_images["medium_02_side"], True, True, 4, OUT / "grass_dry_02.png")

manifest = {
    "license": "CC0 1.0",
    "sources": [
        {
            "asset": "Grass Medium 01",
            "url": "https://polyhaven.com/a/grass_medium_01",
            "photography": "Rob Tuytel",
            "modeling": "Rico Cilliers",
        },
        {
            "asset": "Grass Medium 02",
            "url": "https://polyhaven.com/a/grass_medium_02",
            "creator": "Rico Cilliers",
        },
    ],
    "outputs": [
        "grass_green_01.png",
        "grass_green_02.png",
        "grass_dry_01.png",
        "grass_dry_02.png",
    ],
    "processing": "512x512 transparent alpha cards; largest individual tuft cropped from orthographic source renders; dry variants color-graded only.",
}
(OUT / "SOURCE.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")

# Contact sheet is a review aid only; the four transparent PNGs are runtime assets.
tiles = []
for name in manifest["outputs"]:
    tile = Image.new("RGBA", (256, 256), (105, 116, 120, 255))
    card = Image.open(OUT / name).convert("RGBA")
    card.thumbnail((236, 236), Image.Resampling.LANCZOS)
    tile.alpha_composite(card, ((256 - card.width) // 2, (256 - card.height) // 2))
    tiles.append(tile.convert("RGB"))
sheet = Image.new("RGB", (512, 512), (105, 116, 120))
for i, tile in enumerate(tiles):
    sheet.paste(tile, ((i % 2) * 256, (i // 2) * 256))
sheet.save(ROOT / "docs" / "previews" / "grass-cards-v01.jpg", quality=94)
print("Generated four 512x512 Poly Haven-derived grass cards.")
