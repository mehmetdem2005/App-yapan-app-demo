"""Compare one reference run and its isolated variants, using only Python 3."""
import csv
import math
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean, median


def require(test, why):
    if not test:
        raise ValueError(why)


def read(path):
    groups = defaultdict(list)
    with path.open(newline="") as stream:
        for src in csv.DictReader(stream):
            track = src.pop("track")
            r = {k: float(v) for k, v in src.items()}
            require(all(math.isfinite(v) for v in r.values()), path)
            groups[track, r["target"] if track != "island" else 0].append(r)
    counts = 1 if path.parent.name.startswith("island-") else 20
    require(len(groups) == counts, path)
    for (track, speed), rows in groups.items():
        ticks = range(30, 390) if track == "island" else range(35, 832)
        require([r["tick"] for r in rows] == list(ticks), (track, speed, path))
    return groups


def drift(rows):
    # Compare complete stances only, beginning with the phase wrap. The
    # heel itself rolls, so this is a proxy, not a measurement of friction.
    shifts = []
    for side, offset in [("L_", 0), ("R_", .5)]:
        start = None
        previous = (rows[0]["phase"] + offset) % 1
        for r in rows[1:]:
            phase = (r["phase"] + offset) % 1
            x, z = r[side+"heel_x"], r[side+"heel_z"]
            if phase < previous:
                start = (x, z)
                peak = 0
                count = 0
            previous = phase
            if start is None:
                continue
            if phase <= .8*r["support"]:
                peak = max(peak, math.hypot(x-start[0], z-start[1]))
                count += 1
            else:
                if count >= 3:
                    shifts.append(peak*100)
                start = None
    return [len(shifts), median(shifts), max(shifts)] if shifts else [0, "", ""]


def metrics(rows, island):
    test = rows if island else rows[95:695]  # [130,730)
    def column(k):
        return [r[k] for r in test]
    def step(k):
        v = column(k)
        return max(abs(b-a) for a,b in zip(v,v[1:]))
    phase = column("phase")
    bpm = 7200*mean((b-a) % 1 for a,b in zip(phase,phase[1:]))
    out = [len(test), sum(column("floor")), mean(column("horizontal")),
           mean(column("actual")), min(column("gap_mm")), max(column("gap_mm")),
           bpm if not island else ""]
    for k in ["hips","head","eye"]:
        out.extend([(max(column(k))-min(column(k)))*1000, step(k)*1000])
    for side in ["L_", "R_"]:
        for k in ["knee","elbow"]:
            v = column(side+k)
            out.extend([min(v),max(v),step(side+k)])
        out.append(max(column(side+"wrist_delta")))
        out.append(mean(r[side+"knee"] for r in rows[-20:]))
    # A heel can roll off while the forefoot is still planted. Track both
    # points on both feet and report a warning proxy, not a contact sensor.
    keys = ["L_heel_mm","L_fore_mm","R_heel_mm","R_fore_mm"]
    out.append(100*mean(min(r[k] for k in keys)>10 for r in test))
    brake = [r for r in test if 284 <= r["tick"] < 300] if island else []
    out.append(sum(min(r[k] for k in keys)>20 for r in brake) if brake else "")
    out.append(max(r["L_wrist_delta"] for r in brake) if brake else "")
    return out + drift([r for r in test if 75 <= r["tick"] < 290] if island else test)


def compare(base, other, label):
    require(base.keys() == other.keys(), label)
    keys = ["tick","target","x","y","z","floor","horizontal","actual","gap_mm"]
    if label in ("unframe", "trial"):
        keys += ["L_knee","R_knee","hips","head","eye","phase"]
    for key in base:
        for a,b in zip(base[key],other[key]):
            for k in keys:
                require(a[k] == b[k], (label,key,a["tick"],k,a[k],b[k]))


def main(root):
    columns = "mode track target n floor xz_mps actual_mps gap_min_mm gap_max_mm spm"
    for name in ["hips","head","eye"]:
        columns += f" {name}_range_mm {name}_step_mm"
    for side in ["L","R"]:
        for name in ["knee","elbow"]:
            columns += f" {side}_{name}_min {side}_{name}_max {side}_{name}_step"
        columns += f" {side}_wrist_step {side}_stop_knee"
    columns += " all_above_10mm_pct brake_above_20mm_ticks brake_left_hand_step stances heel_median_cm heel_max_cm"
    with (root/"summary.csv").open("w", newline="") as file:
        writer = csv.writer(file,lineterminator="\n")
        writer.writerow(columns.split())
        for prefix in ("","island-"):
            base = read(root/(prefix+"base")/"run.csv")
            for mode in ["base","frozen","unlock","plane","unframe","tempo","trial"]:
                if prefix and mode=="plane":
                    continue
                run = base if mode=="base" else read(root/(prefix+mode)/"run.csv")
                compare(tempo if mode=="trial" else base,run,mode)
                if mode=="tempo":
                    tempo = run
                for (track, speed), rows in run.items():
                    result = metrics(rows,track=="island")
                    writer.writerow([mode,track,speed]+[round(v,4) if isinstance(v,float) else v for v in result])
                print(prefix+mode, sum(map(len,run.values())), "OK")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
