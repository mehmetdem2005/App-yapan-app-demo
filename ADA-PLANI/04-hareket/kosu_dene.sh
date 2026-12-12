#!/usr/bin/env bash
set -euo pipefail
out=${1:?Yeni bir çıktı klasörü belirtin}
mkdir "$out"
out=$(realpath "$out")
cd "$(dirname "$0")/../../ada-fethi"
for mode in first third switch camp; do
    case "$mode" in
        first) options=(--first);;
        third) options=(--third);;
        switch) options=(--first --switch);;
        camp) options=(--first --camp);;
    esac
    for version in 02 03; do
        export ADA_CAPTURE="$out/$mode-$version"
        godot --headless --fixed-fps 60 -s ../ADA-PLANI/04-hareket/kosu_olcum.gd -- \
            "--adim$version" "${options[@]}" 2>&1 | tee "$ADA_CAPTURE.log"
        if grep -q 'ERROR:' "$ADA_CAPTURE.log"; then exit 1; fi
    done
done
python3 ../ADA-PLANI/04-hareket/kosu_kontrol.py "$out" | tee "$out/sonuc.txt"
