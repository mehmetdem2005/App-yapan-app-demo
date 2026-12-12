#!/usr/bin/env bash
set -euo pipefail
cd "${1:?Path to shots}"
font=${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}
ff=(ffmpeg -v error -xerror -y -filter_complex_threads 1)
enc=(-threads 2 -c:v libx264 -crf 21 -preset veryfast -profile:v main -pix_fmt yuv420p -color_range tv -movflags +faststart)
inputs=()
for name in side03 side05 front05; do
    test -s "$name/0239.jpg"
    inputs+=(-threads 1 -framerate 30 -i "$name/%04d.jpg")
done
panel="crop=258:360,scale=384:536:in_range=full:out_range=tv,format=yuv420p,setsar=1"
"${ff[@]}" "${inputs[@]}" -filter_complex "
[0:v]$panel[a];[1:v]$panel[b];[2:v]$panel[c];
[a][b][c]hstack=inputs=3,pad=1152:640:0:56:color=0x0D1D24,
drawbox=x=382:y=56:w=4:h=536:color=0x0D1D24:t=fill,
drawbox=x=766:y=56:w=4:h=536:color=0x0D1D24:t=fill,
drawtext=fontfile=$font:text='03    Önceki yürüyüş':fontsize=22:x=18:y=17:fontcolor=0xDCE7ED,
drawtext=fontfile=$font:text='05    Yandan':fontsize=22:x=402:y=17:fontcolor=0x88EBC3,
drawtext=fontfile=$font:text='05    Önden':fontsize=22:x=786:y=17:fontcolor=0x88EBC3,
drawtext=fontfile=$font:text='ADA FETHİ     /     Kırılmış Burun':fontsize=17:x=18:y=607:fontcolor=0xC3D4E2,
drawtext=fontfile=$font:text='Yavaş yürüyüş':fontsize=18:x=402:y=607:fontcolor=white:enable='lt(n,45)',
drawtext=fontfile=$font:text='Normal yürüyüş':fontsize=18:x=402:y=607:fontcolor=white:enable='between(n,45,99)',
drawtext=fontfile=$font:text='Hızlı yürüyüş':fontsize=18:x=402:y=607:fontcolor=white:enable='between(n,100,151)',
drawtext=fontfile=$font:text='Hafif koşu':fontsize=18:x=402:y=607:fontcolor=white:enable='between(n,152,202)',
drawtext=fontfile=$font:text='Fren ve duruş':fontsize=18:x=402:y=607:fontcolor=white:enable='gte(n,203)',
split[r][s];[r]drawtext=fontfile=$font:text='Normal hız':fontsize=18:x=w-tw-20:y=607:fontcolor=white[m];
[s]setpts=2*PTS,fps=30,drawtext=fontfile=$font:text='Yarı hız':fontsize=18:x=w-tw-20:y=607:fontcolor=0x88EBC3[l];
[m][l]concat=n=2:v=1:a=0[out]" -map '[out]' -r 30 "${enc[@]}" Ada-05-Yuruyus.mp4
"${ff[@]}" -threads 1 -t 8 -i Ada-05-Yuruyus.mp4 -filter_complex \
    'fps=12,scale=576:320,split[a][b];[a]palettegen=max_colors=168[p];[b][p]paletteuse=dither=bayer:bayer_scale=4' -loop 0 Ada-05.gif
if [[ -s eye05/0239.jpg ]]; then
    "${ff[@]}" -framerate 30 -i eye05/%04d.jpg -vf scale=in_range=full:out_range=tv,format=yuv420p "${enc[@]}" Ada-05-Goz.mp4
fi
