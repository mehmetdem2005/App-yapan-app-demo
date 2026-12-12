"""Compare the two samples on identical movement, view and work inputs."""
import csv
import math
import sys
from pathlib import Path


def read(path, count):
    with path.open(encoding='utf-8') as stream:
        rows = [{k: v if k == 'side' else float(v) for k, v in r.items()}
                for r in csv.DictReader(stream)]
    if len(rows) != 2*count:
        raise ValueError(f'{path} örnek sayısı')
    for i, r in enumerate(rows):
        if r['tick'] != 30+i//2 or r['side'] != ('Left','Right')[i%2]:
            raise ValueError(f'{path} örnek sırası {i}')
        if not all(math.isfinite(v) for k,v in r.items() if k != 'side'):
            raise ValueError(f'{path} sonlu olmayan değer')
    return rows


def peak(rows, field):
    return max(abs(r[field]) for r in rows)


def compare(root, mode):
    n = 800 if mode == "camp" else 360
    before, after = (read(root/f'{mode}-{v}'/'run.csv',n) for v in ('02','03'))
    for a,b in zip(before, after):
        if any(abs(a[k]-b[k]) > 1e-5 for k in ('x','y','z','yaw','pace','view','hits','state','cut')):
            raise ValueError(f"{mode} rota veya olay değişti {b['tick']}")
    for name, rows in (('02',before),('03',after)):
        left = rows[::2]
        right = rows[1::2]
        print(f"{mode} {name} | sol burulma {peak(left,'roll'):.2f}° | "
              f"sol bükülme {peak(left,'flex'):.2f}° | sol yön farkı {peak(left,'turn'):.2f}°")
        if mode == 'camp':
            engaged = [r for r in rows if r['cut'] >= 0]
            if peak(rows,'hits') != 4 or peak(engaged,'gap') > 0.001:
                raise ValueError('Çalışma teması')
            if name == '03' and (peak(left,'flex')>16 or peak(rows,'roll')>6):
                raise ValueError('Çalışma sırasında bilek sınırı')
            if name == '03' and peak(left,'turn') > 15.0:
                raise ValueError('İlk dört çalışma pozunda sol el çok hızlı yön değiştirdi')
            continue
        steps = [r for r in left if 130<=r['tick']<175]
        freq = sum((b['phase']-a['phase'])%1 for a,b in zip(steps,steps[1:]))/(len(steps)-1)
        moving = [r for r in left if 130<=r['tick']<262]
        change = max(abs(a['hip_y']-b['hip_y']) for a,b in zip(moving,moving[1:]))
        print(f"  {freq*60*120:.1f} adım/dk | en büyük kalça farkı {change*100:.2f} cm | "
              f"serbest sol el {sum(r['loose']>0.99 for r in steps)}/{len(steps)}")
        if name == '02':
            continue
        if not 175 <= freq*7200 <= 225 or change>0.065:
            raise ValueError('Koşu evresi veya kalça yüksekliği')
        if min(r['loose'] for r in moving)<0.999 or min(r['gap'] for r in moving)<0.12:
            raise ValueError('Sol el koşu sırasında kilitlendi')
        if peak(right,'gap')>0.001 or peak(rows,'foot_error')>0.002:
            raise ValueError('Temas hatası')
        if peak(rows,'roll')>3 or peak(rows,'flex')>19 or peak(rows,'turn')>18:
            raise ValueError('Koşu sırasında bilek sınırı')


if __name__ == "__main__":
    for scene in ('first','third','switch','camp'):
        compare(Path(sys.argv[1]),scene)
