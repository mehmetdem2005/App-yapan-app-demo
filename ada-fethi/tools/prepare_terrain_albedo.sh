#!/usr/bin/env bash
# Convert four approved RGB source images into game-ready repeated albedo tiles.
set -euo pipefail
project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
input="${1:?Usage: prepare_terrain_albedo.sh <directory with kum.png, toprak.png, cimen.png, kaya.png>}"
output="$project/assets/terrain"
# Match opposing edges with a smooth correction that tapers into the tile.
horizontal='edgeleft=max(0,1-i/28); edgeright=max(0,1-(w-1-i)/28); u+0.5*(p{w-1,j}-p{0,j})*(edgeleft*edgeleft*(3-2*edgeleft)-edgeright*edgeright*(3-2*edgeright))'
vertical='edgeleft=max(0,1-j/28); edgeright=max(0,1-(h-1-j)/28); u+0.5*(p{i,h-1}-p{i,0})*(edgeleft*edgeleft*(3-2*edgeleft)-edgeright*edgeright*(3-2*edgeright))'
for id in kum toprak cimen kaya; do
  magick "$input/$id.png" -alpha off -colorspace sRGB \
    -resize '512x512^' -gravity center -extent 512x512 \
    -fx "$horizontal" -fx "$vertical" -depth 8 -strip "PNG24:$output/$id.png"
done
