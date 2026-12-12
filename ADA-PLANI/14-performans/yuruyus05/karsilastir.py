"""Compare animation revisions against identical physics and the skinned feet."""
import csv
import math
from collections import defaultdict
from pathlib import Path
from statistics import mean
import sys


def read(folder, name='run.csv'):
    with (folder / name).open(encoding='utf-8') as stream:
        rows = [{k: (v if k in ('track','side') else float(v)) for k,v in r.items()}
                for r in csv.DictReader(stream)]
    if any(not math.isfinite(v) for r in rows for k,v in r.items() if k not in ('track','side')):
        raise ValueError(folder)
    return rows


def identical_path(old, new, count):
    if len(old) != count or len(new) != count:
        raise ValueError(f'Expected {count} samples')
    keys = ('track','target','tick','x','y','z','horizontal','actual','floor','slope','gap_mm')
    for a,b in zip(old,new):
        for k in keys:
            if a[k]!=b[k]:
                raise ValueError((k,a['track'],a['tick'],a[k],b[k]))


def step(rows, key):
    return max(abs(a[key]-b[key]) for a,b in zip(rows,rows[1:]))


def stats(rows):
    rate = 7200*mean((b['phase']-a['phase'])%1 for a,b in zip(rows,rows[1:]))
    middle = [r[s+'_knee'] for s,offset in [('L',0),('R',.5)] for r in rows
              if .35 <= ((r['phase']+offset)%1)/r['support'] <= .65]
    return [rate,mean(middle) if middle else '',max(step(rows,s+'_knee') for s in 'LR'),
            step(rows,'L_elbow'),step(rows,'R_elbow'),step(rows,'hips')*1000]


def groups(folder):
    data = defaultdict(list)
    rows = read(folder)
    tips = read(folder,'taban.csv')
    if len(tips)!=len(rows):
        raise ValueError('Missing surface samples')
    for row, toes in zip(rows,tips):
        if any(row[k]!=toes[k] for k in ('target','track','tick')):
            raise ValueError('Surface sample out of order')
        row.update(toes)
        data[row['track'],row['target']].append(row)
    return data


def write(writer, values):
    writer.writerow([round(v,4) if isinstance(v,float) else v for v in values])


def main(root):
    for name,count in [('course',15940),('brake',2336),('side',480)]:
        identical_path(read(root/(name+'03')),read(root/(name+'05')),count)
    if (root/'front05').exists():
        if read(root/'side05') != read(root/'front05'):
            raise ValueError('Mismatched side and front poses')
    if (root/'eye05').exists():
        identical_path(read(root/'eye03'),read(root/'eye05'),480)
    with (root/'summary.csv').open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow('version track target spm mid_knee_deg peak_knee_delta left_elbow_delta right_elbow_delta hips_delta_mm lowest_mm both_above_10mm_pct'.split())
        for version in ['03','05']:
            for (track,speed), full in groups(root/('course'+version)).items():
                rows = [r for r in full if 130<=r['tick']<730]
                if len(rows)!=600 or any(r['floor']!=1 for r in rows):
                    raise ValueError((track,speed))
                bottom = [min(r['L_min_mm'],r['R_min_mm']) for r in rows]
                write(w,[version,track,speed,*stats(rows),min(bottom),100*mean(x>10 for x in bottom)])
            walk = read(root/('side'+version))
            mesh = read(root/("side"+version),"near.csv")
            motion = [r for r in mesh if 48<=r["tick"]<436]
            if len(motion)!=388: raise ValueError("Need two feet at 194 sample times")
            deep = {r["tick"] for r in motion if r["minmm"]< -10}
            print(version,"island frames >10 mm",len(deep),"of 194, deepest mm",round(min(r["minmm"] for r in motion),2))
            for lo,hi in [(60,120),(140,230),(250,334),(350,436)]:
                rows = [r for r in walk if lo<=r['tick']<hi]
                write(w,[version,'island',rows[0]['target'],*stats(rows),'',''])
            print(version,'stopped L/R knee',*[round(mean(r[s+'_knee'] for r in walk[-20:]),2) for s in 'LR'])
            ready = [r for r in walk if 436<=r['tick']<485]
            print(version,'ready L/R elbow delta',*[round(step(ready,s+'_elbow'),2) for s in 'LR'])
    with (root/'stops.csv').open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow('trial speed phase heel_mm fore_mm peak_knee_delta'.split())
        for (trial,speed), rows in groups(root/'brake05').items():
            at = next(i for i,r in enumerate(rows) if r['horizontal']<.72)
            zero = next(i for i,r in enumerate(rows) if r['horizontal']<.001)
            p = rows[at-1]['phase']
            mid = .5*rows[at]['support']
            first = 'L' if abs(p-mid)<abs((p+.5)%1-mid) else 'R'
            second = 'R' if first=='L' else 'L'
            moves = defaultdict(list)
            for side, period in [(first,rows[zero:at+12]),(second,rows[at+13:at+25])]:
                for marker in ['heel','fore']:
                    x,z = [side+'_'+marker+'_'+axis for axis in ('x','z')]
                    moves[marker].extend(math.hypot(r[x]-period[0][x],r[z]-period[0][z])*1000 for r in period)
            write(w,[trial,speed,p,max(moves['heel']),max(moves['fore']),
                     max(step(rows[at-1:at+26],s+'_knee') for s in 'LR')])
    print('Identical motion, height and floor data in all three tests.')


if __name__=='__main__':
    main(Path(sys.argv[1]))
