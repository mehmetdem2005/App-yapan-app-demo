"""Summarize the standalone probes. No third-party packages or game imports."""
import argparse
import csv
import math
from pathlib import Path
from statistics import median


def read(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return [{k: v if k == "side" else float(v) for k, v in row.items()}
                for row in csv.DictReader(stream)]


def check(value, message):
    if not value:
        raise ValueError(message)


def percentile(values, percent):
    return sorted(values)[math.ceil(len(values) * percent / 100) - 1]


def distance(a, b, prefix):
    return math.hypot(a[prefix+"x"] - b[prefix+"x"], a[prefix+"z"] - b[prefix+"z"])


def excursion(group, prefix):
    return max(distance(group[0], row, prefix) for row in group) * 100


def support(row, pivot):
    # Compare the central part of stance, before the release fades in.
    return (row["gait"] > .3 if pivot else row["gait"] >= .85) and (
        row["slope"] >= 0 and row["plant"] < .1 and row["phase"] <= .43)


def groups(rows, pivot=False):
    for side in ("Left", "Right"):
        part = []
        for row in rows:
            if row["side"] != side:
                continue
            if part and (row["tick"] != part[-1]["tick"]+1
                         or row["phase"] < part[-1]["phase"] or not support(row, pivot)):
                yield part
                part = []
            if support(row, pivot):
                part.append(row)
        if part:
            yield part


def summarize(label, rows, pivot=False):
    # Exclude interrupted or partial stances at the edges of a sample.
    runs = [g for g in groups(rows, pivot) if len(g) >= 6
            and g[0]["phase"] <= .05 and g[-1]["phase"] >= .38]
    if not runs:
        print(label, "Tam basış yok")
        return
    heel = [excursion(g, "heel_") for g in runs]
    fore = [excursion(g, "fore_") for g in runs]
    rigid = [excursion(g, "rigid_") for g in runs]
    gaps = [100*abs(r[k]) for g in runs for r in g for k in ("heel_gap", "fore_gap")]
    worst = runs[heel.index(max(heel))]
    print(f"{label} | {len(runs)} | {median(heel):.2f} | {max(heel):.2f} | "
          f"{max(fore):.2f} | {max(rigid):.2f} | {percentile(gaps, 95):.2f} | {max(gaps):.2f} | "
          f"{worst[0]['side']} {worst[0]['tick']:.0f}–{worst[-1]['tick']:.0f}")
    if pivot:
        root = excursion(worst, "")
        yaw = sum(math.remainder(b["yaw"]-a["yaw"], 2*math.pi)
                  for a,b in zip(rows[::2],rows[2::2]))
        print(f"  Dönüş {math.degrees(yaw):.2f}°, basışta gövde XZ {root:.4f} cm, "
              f"en yüksek yürüme ağırlığı {max(r['gait'] for r in worst):.3f}")


def traces(folder):
    data = {}
    for name, size in [("auto", 6163), ("manual", 359), ("flat", 359)]:
        rows = read(folder / f"ada-{name}.csv")
        check(len(rows) == size*2, name+" uzunluğu")
        for index, row in enumerate(rows):
            check(row["tick"] == index//2+1 and row["side"] == ("Left", "Right")[index%2],
                  name+" ayak örnek sırası")
            check(all(math.isfinite(v) for k,v in row.items() if k != "side"), name+" eksik değer")
        data[name] = rows
    check(all(r["slope"] == 0 for r in data["flat"] if r["tick"]>=60), "Kontrol düz değil")
    print("Rota | n | topuk ortanca | topuk en çok | ön en çok | kemik en çok | düşey p95 | düşey en çok | en çok kayan topuk (cm)")
    auto = data["auto"]
    for key in ("flat","manual"):
        rows = data[key]
        summarize(key+" yürüyüş", rows)
        summarize(key+" dönüş", [r for r in rows if 157 <= r["tick"] < 206], True)
    summarize("Otonom", auto)
    for label, mode in (("Ağaca gidiş", 1), ("Yükle dönüş", 4)):
        summarize(label, [r for r in auto if r["mode"] == mode])
    for start in [36,750,912,1248]:
        segment = [r for r in auto if start <= r["tick"] < start+120]
        summarize(str(start), segment)
        print("  Eğim, diz aralığı, ayak ve el bileği değişimi (°)")
        for field in ("slope","knee","ankle_delta","wrist_delta"):
            values = [r[field] for r in segment]
            print(f"  {field} {min(values):.2f}–{max(values):.2f}")
    for key in ("ankle_delta","wrist_delta","hand_world_delta","forearm_world_delta",
                "hand_target_error","ankle_error"):
        row = max(auto, key=lambda r:r[key])
        print(f"{key} {row[key]:.7f} @ {row['tick']:.0f} {row['side']} mod {row['mode']:.0f}")
        if key == "wrist_delta":
            print(f"  Aynı anda el {row['hand_world_delta']:.2f}°, ön kol {row['forearm_world_delta']:.2f}°")
    return auto, data["manual"]


def performance(folder):
    for mode, count in [("cpu", 6044),("screen",120)]:
        for number in range(1,4):
            path = folder / f"ada-{mode}-{number}.csv"
            durations = [r["us"]/1000 for r in read(path)]
            check(len(durations)==count and min(durations)>0, str(path))
            print(f"{mode} {number} | {count} | {median(durations):.3f} | "
                  f"{percentile(durations,95):.3f} | {percentile(durations,99):.3f} | "
                  f"{max(durations):.3f} ms")


def playback(folder, auto, manual):
    inputs = [folder/f"ada-player-{hz}.csv" for hz in (30,60,120)]
    check(len({path.read_bytes() for path in inputs})==1, "Manuel rota değişti")
    player = read(inputs[1])
    check(len(player)==359, "Manuel tekrar uzunluğu")
    for row, pose in zip(player, manual[::2]):
        check(all(abs(row[k]-pose[k])<.000001 for k in ("tick","x","y","z","stride","hits","mode")),
              f"Manuel tekrar uyuşmuyor {row['tick']}")
    print("30/60/120 manuel tekrar eşleşti. Toplam XZ",round(sum(r["speed"]/60 for r in player),3),"m")
    paths = [folder/f"ada-replay-{hz}.csv" for hz in (30,60,120)]
    check(len({path.read_bytes() for path in paths})==1, "Farklı kare hızlarında rota değişti")
    rows = read(paths[1])
    check(len(rows)==6163 and rows[-1]["hits"]==16 and rows[-1]["deliveries"]==4,"Eksik teslim")
    for row, pose in zip(rows, auto[::2]):
        check(all(abs(row[k]-pose[k])<.000001 for k in ("tick","x","y","z","stride","hits","mode")),
              f"Tekrar uyuşmuyor {row['tick']}")
    print("30/60/120 tekrar eşleşti. Toplam XZ",round(sum(r["speed"]/60 for r in rows),3),"m")
    first, third = [folder / ("ada-"+side) / "route.csv" for side in ("first","third")]
    check(first.read_bytes()==third.read_bytes(), "Kamera rotaları farklı")
    frames = read(first)
    check(len(frames)==240,"Kare kaybı")
    for index, frame in enumerate(frames):
        tick = [36,750,912,1248][index//60]+2*(index%60)
        check(frame["tick"]==tick and frame["frame"]==index, "Çekim sırası")
        check(all(abs(rows[tick-1][k]-frame[k])<.000001 for k in ("x","y","z","stride","mode","yaw")),
              f"Rota farkı {tick}")
    print("İki kamera ve tekrar eşleşti. 240 kare.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    samples = traces(args.directory)
    performance(args.directory)
    playback(args.directory, *samples)
