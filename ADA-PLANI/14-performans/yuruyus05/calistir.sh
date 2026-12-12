#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
out=${1:?Provide a new folder}
mkdir -- "$out"
out=$(cd -- "$out" && pwd)
cd "$here/../../../ada-fethi"
capture() {
    local view=$1 id=$2 script=$3
    shift 3
    local opts=(--headless)
    if [[ " $* " == *" --film "* ]]; then
        opts=(--disable-vsync --audio-driver Dummy --resolution 640x360)
    fi
    local name=$out/$view$id
    ADA_CAPTURE=$name godot "${opts[@]}" --fixed-fps 60 -s "$here/$script.gd" \
        -- "$id" "--adim$id" "$@" >"$name.log" 2>&1
    if grep -q 'ERROR:' "$name.log" || ! grep -q ' OK ' "$name.log"; then
        cat "$name.log"
        exit 1
    fi
}
film=()
if [[ ${2:-} == --film ]]; then film=(--film); fi
for ver in 03 05; do
    capture course "$ver" taban
    capture brake "$ver" taban --brake
    capture side "$ver" ada_taban --walk --side "${film[@]}"
done
capture eye 03 dene --walk --eye
for view in front eye; do capture "$view" 05 dene --walk "--$view" "${film[@]}"; done
python3 "$here/karsilastir.py" "$out"
if (( ${#film[@]} )); then bash "$here/film.sh" "$out"; fi
