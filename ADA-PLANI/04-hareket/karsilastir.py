"""Summarize old/new pose samples. Standard library only."""
import csv
import math
import statistics
import sys
from pathlib import Path


def records(path):
    with path.open(encoding="utf-8", newline="") as stream:
        rows = [{k: float(v) for k, v in r.items()} for r in csv.DictReader(stream)]
    if not all(math.isfinite(v) for r in rows for v in r.values()):
        raise ValueError(f"Geçersiz örnek {path}")
    return rows


def report(samples, view, version, start, end):
    rows = samples[start-1:end]
    def span(field):
        return max(r[field] for r in rows)-min(r[field] for r in rows)
    inside = sum(all(0 <= r[k] <= 1 for k in ("left_x","left_y","right_x","right_y")) for r in rows)
    knee = statistics.mean(r[key] for r in rows for key in ("knee_left","knee_right"))
    hip = statistics.mean(r["hip_y"] for r in rows)*100
    print(f"{view} {version} {start}–{end} | {inside}/{len(rows)} | {hip:.2f} | {knee:.2f} | "
          f"{span('hip_x')*100:.2f} | {span('hip_yaw'):.2f} | {span('shoulder_yaw'):.2f} | "
          f"{span('left_z')*100:.2f}")
    if version=="new" and view in ("manual","first") and start in (36,72) and inside!=len(rows):
        raise ValueError("Yürüyüşte bilek kadraj dışında")


def compare(root):
    print("Kayıt | iki bilek | kalça cm | diz ° | yana cm | kalça ° | omuz ° | sol bilek ileri-geri cm")
    for view in ("manual","first","third"):
        before, after = [records(root/f"{prefix}-{view}.csv") for prefix in ("old","new")]
        length = 359 if view=="manual" else 1367
        if len(before)!=length or len(after)!=length:
            raise ValueError(f"Örnek sayısı {view}")
        for i,(a,b) in enumerate(zip(before,after),start=1):
            if a["tick"]!=i or any(abs(a[k]-b[k])>1e-5 for k in ("tick","x","y","z")):
                raise ValueError(f"Rota uyuşmazlığı {view} {i}")
        periods = [(72,143)] if view=="manual" else [(36,155),(750,869),(912,1031),(1248,1367)]
        for start,end in periods:
            report(before,view,"old",start,end)
            report(after,view,"new",start,end)


if __name__ == "__main__":
    compare(Path(sys.argv[1]))
