#!/usr/bin/env bash
# Run from the repository after importing the game. Use a fresh output directory.
set -euo pipefail
if [[ $# != 1 || -e $1 ]]; then
    echo 'Kullanım  bash calistir.sh YENI_SONUC_DIZINI' >&2
    exit 2
fi
mkdir -p "$1"
dest=$(cd "$1" && pwd)
tools=$(cd "$(dirname "$0")" && pwd)
cd "$tools/../../../ada-fethi"
godot --version | tee "$dest/godot.txt"
run_godot() {
    local log="$1"
    shift
    godot "$@" > "$log" 2>&1 || { cat "$log" >&2; return 1; }
    if grep -E 'SCRIPT ERROR:|ERROR:' "$log" >&2; then return 1; fi
}
for test in smoke observer chop; do
    run_godot "$dest/ada-test-$test.log" --headless --fixed-fps 60 -s "tests/$test.gd"
done

# Isolate timing. Never sample the mesh or write images during these six runs.
window=(--fixed-fps 60 --audio-driver Dummy --disable-vsync --resolution 1280x720)
for mode in cpu screen; do
    args=(--headless --fixed-fps 60 --audio-driver Dummy)
    if [[ $mode = screen ]]; then args=("${window[@]}"); fi
    for i in 1 2 3; do
        echo "Ölçüm $mode $i"
        ADA_TIMING="$dest/ada-$mode-$i.csv" run_godot "$dest/ada-$mode-$i.log" \
            "${args[@]}" -s "$tools/sure.gd"
    done
done
for name in auto manual flat; do
    opts=()
    if [[ $name != auto ]]; then opts+=(--manual); fi
    if [[ $name = flat ]]; then opts+=(--flat); fi
    ADA_TRACE="$dest/ada-$name.csv" run_godot "$dest/ada-$name.log" \
        --headless --fixed-fps 60 -s "$tools/temas.gd" -- "${opts[@]}"
done
for hz in 30 60 120; do
    for name in replay player; do
        opts=()
        if [[ $name = player ]]; then opts+=(--manual); fi
        ADA_REPLAY="$dest/ada-$name-$hz.csv" run_godot "$dest/ada-$name-$hz.log" \
            --headless --fixed-fps "$hz" -s "$tools/tekrar.gd" -- "${opts[@]}"
    done
done
for view in third first pivot; do
    rate=30
    script=kayit
    if [[ $view = pivot ]]; then rate=15; script=donus; fi
    echo "Çekim $view"
    ADA_CAPTURE="$dest/ada-$view" ADA_TRACE="$dest/ada-manual.csv" \
        run_godot "$dest/ada-$view.log" "${window[@]}" -s "$tools/$script.gd" -- "--$view"
    ffmpeg -nostdin -v error -framerate "$rate" -i "$dest/ada-$view/%04d.jpg" \
        -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,fps=30' \
        -color_range tv -colorspace bt709 -color_trc bt709 -color_primaries bt709 \
        -c:v libx264 -profile:v main -level:v 3.1 -preset veryfast -b:v 3800k \
        -maxrate 5500k -bufsize 8M -movflags +faststart "$dest/$view.mp4"
done
python3 "$tools/ozet.py" "$dest" | tee "$dest/ada-ozet.txt"
