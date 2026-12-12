#!/usr/bin/env bash
# Usage from anywhere: bash calistir.sh /absolute/new/output
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
out=${1:?Supply a NEW output directory}
mkdir -- "$out"
out=$(cd -- "$out" && pwd)
cd "$here/../../../ada-fethi"
for route in course island; do
    for variant in base frozen unlock plane unframe tempo trial; do
        name=$variant
        args=()
        if [[ $route == island ]]; then
            if [[ $variant == plane ]]; then continue; fi
            name="island-$variant"
            args+=(--island)
        fi
        ADA_CAPTURE="$out/$name" godot --headless --fixed-fps 60 -s "$here/kayit.gd" \
            -- "$variant" --adim03 "${args[@]}" >"$out/$name.log" 2>&1
        if grep -q 'ERROR:' "$out/$name.log" || ! grep -q ' OK ' "$out/$name.log"; then
            cat "$out/$name.log"
            exit 1
        fi
    done
done
python3 "$here/ozet.py" "$out"
