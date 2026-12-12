#!/usr/bin/env bash
# Run from a Godot 4.7.2 checkout after the project import.
set -euo pipefail
output=${1:?Yeni bir çıktı klasörü belirtin}
mkdir "$output"
output=$(realpath "$output")
cd "$(dirname "$0")/../../ada-fethi"

check() {
    local name=$1
    shift
    godot --headless --fixed-fps 60 -s "$@" 2>&1 | tee "$output/$name.log"
    if grep -q 'ERROR:' "$output/$name.log"; then exit 1; fi
}

check gecis ../ADA-PLANI/08-goz-kamerasi/gecis.gd
check bakis ../ADA-PLANI/08-goz-kamerasi/bakis.gd -- --adim02
for version in old new; do
    options=()
    if [[ $version == new ]]; then options+=(--adim02); fi
    for mode in first third manual; do
        view=(--"$mode")
        if [[ $mode == manual ]]; then view+=(--first); fi
        export ADA_POSE="$output/$version-$mode.csv"
        check "$version-$mode" ../ADA-PLANI/04-hareket/denetim.gd -- "${options[@]}" "${view[@]}"
    done
    for test in chop observer smoke; do
        check "$version-$test" "tests/$test.gd" -- "${options[@]}"
    done
done
python3 ../ADA-PLANI/04-hareket/karsilastir.py "$output" | tee "$output/rapor.txt"
