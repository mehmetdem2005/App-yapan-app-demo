#!/usr/bin/env bash
# Supply a directory containing side03, side04, eye03, eye04. Requires ffmpeg with drawtext.
set -euo pipefail
cd "${1:?Path to recorded shots}"
font=${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}
ff=(ffmpeg -hide_banner -v error -xerror -y -filter_complex_threads 1)
inputs=()
for shot in side03 side04 eye03 eye04; do
    test -s "$shot/0179.jpg"
    inputs+=(-threads 1 -framerate 30 -i "$shot/%04d.jpg")
done
enc=(-c:v libx264 -threads 2 -preset veryfast -crf 23 -color_range tv -profile:v main -pix_fmt yuv420p -movflags +faststart)
"${ff[@]}" "${inputs[@]}" -filter_complex "
[0:v]scale=640:360:in_range=full:out_range=tv,format=yuv420p,setsar=1[a];
[1:v]scale=640:360:in_range=full:out_range=tv,format=yuv420p,setsar=1[b];
[2:v]scale=640:360:in_range=full:out_range=tv,format=yuv420p,setsar=1[c];
[3:v]scale=640:360:in_range=full:out_range=tv,format=yuv420p,setsar=1[d];
[a][b][c][d]xstack=inputs=4:layout=0_0|640_0|0_360|640_360,
pad=1280:800:0:46:color=0x101B22,
drawbox=x=638:y=46:w=4:h=720:color=0x101B22:t=fill,
drawbox=x=0:y=404:w=1280:h=4:color=0x101B22:t=fill,
drawtext=fontfile=$font:text='03   /   Mevcut hareket':fontsize=23:fontcolor=0xE9EEF2:x=18:y=12,
drawtext=fontfile=$font:text='04   /   Ritim ve sol dirsek denemesi':fontsize=23:fontcolor=0x7AE1C1:x=658:y=12,
drawtext=fontfile=$font:text='ADA FETHİ     /     Kırılmış Burun      •      Aynı rota ve hız girdisi':fontsize=16:fontcolor=0xB7CAD4:x=18:y=774,
split=2[real][slow];
[real]drawtext=fontfile=$font:text='Normal hız':fontsize=17:fontcolor=white:x=w-tw-20:y=774[n];
[slow]setpts=2*PTS,fps=30,drawtext=fontfile=$font:text='Yarı hız':fontsize=17:fontcolor=0x7AE1C1:x=w-tw-20:y=774[s];
[n][s]concat=n=2:v=1:a=0,format=yuv420p[out]" -map '[out]' -r 30 "${enc[@]}" Ada-04-Karsilastirma.mp4
"${ff[@]}" -threads 1 -framerate 30 -i eye04/%04d.jpg -vf scale=in_range=full:out_range=tv,format=yuv420p "${enc[@]}" Ada-04-Goz.mp4
"${ff[@]}" -threads 1 -framerate 30 -i side04/%04d.jpg -vf scale=in_range=full:out_range=tv,format=yuv420p "${enc[@]}" Ada-04-Yan.mp4
"${ff[@]}" "${inputs[@]:0:12}" -filter_complex "
[0:v]fps=12,scale=512:288,crop=260:288[a];
[1:v]fps=12,scale=512:288,crop=260:288[b];
[a][b]hstack,pad=520:322:0:34:color=0x101B22,
drawbox=x=259:y=34:w=2:h=288:color=0x101B22:t=fill,
drawtext=fontfile=$font:text='03  /  Mevcut':fontsize=16:fontcolor=white:x=12:y=8,
drawtext=fontfile=$font:text='04  /  Deneme':fontsize=16:fontcolor=0x7AE1C1:x=272:y=8,
split[v1][v2];[v1]palettegen=max_colors=144[p];[v2][p]paletteuse=dither=bayer:bayer_scale=4" -loop 0 Ada-04.gif
