"""Print Markdown from the raw paired session CSV. Unreached players stay in the denominator."""
import csv
import math
import sys
from collections import defaultdict


def quantile(values, probability):
    observed = sorted(x for x in values if x is not None)
    rank = math.ceil(len(values) * probability)
    return observed[rank-1] if 0 < rank <= len(observed) else None


def validate(rows):
    panels = defaultdict(set)
    for row in rows:
        key = (int(row['run']), int(row['players']))
        profile = (row['unit'], row['arm'], row['cohort'])
        if profile in panels[key]:
            raise ValueError('duplicate profile')
        panels[key].add(profile)
    runs = {run for run, _ in panels}
    if not runs or runs != set(range(1, len(runs)+1)) or len(panels) != 3*len(runs):
        raise ValueError('missing rooms or runs')
    for run in runs:
        for n in (4, 8, 12):
            profiles = panels[run, n]
            units = {unit for unit, _, _ in profiles}
            if len(units) != n or profiles != {(unit, arm, cohort) for unit in units
                                               for arm in ('base', 'A', 'B')
                                               for cohort in ('new', 'old')}:
                raise ValueError('incomplete pairing')
    for r in rows:
        spent = 4500 * bool(r['sword']) + 6500 * bool(r['bag'])
        if (int(r['net60']) != int(r['cash']) + spent or int(r['cash']) < 0
                or int(r['net30']) > int(r['net60']) or int(r['settled']) > int(r['net60'])
                or (r['bag'] and not (r['sword'] and float(r['sword']) <= float(r['bag']) < 3600))):
            raise ValueError('invalid wallet or purchase order')


def report(path):
    groups = defaultdict(list)
    with open(path) as f:
        sessions = list(csv.DictReader(f))
    validate(sessions)
    for r in sessions:
        groups[r['players'], r['cohort'], r['arm']].append(r)
    print('| Phòng | Nhóm | PA | Kiếm p50/p90 | Chưa | Túi p50/p90 | Chưa | 30′ p10/50/90 | 60′ p10/50/90 |')
    print('|---:|---|---|---:|---:|---:|---:|---:|---:|')
    details, ready = [], []
    for key, rows in groups.items():
        def vals(k):
            return [float(r[k]) if r[k] else None for r in rows]

        def dist(k, scale=60, digits=1, levels=(.5, .9)):
            def fmt(v):
                return '—' if v is None else f'{v/scale:.{digits}f}'
            return '/'.join(fmt(quantile(vals(k), q)) for q in levels)

        def total(k):
            return sum(vals(k))

        def per(k, d=1, factor=1):
            return f"{factor*total(k)/total('trips'):.{d}f}"

        income = [dist(k, 1, 0, (.1, .5, .9)) for k in ('net30', 'net60')]
        purchases = (*key, dist('sword'), vals('sword').count(None), dist('bag'),
                     vals('bag').count(None), *income)
        print('| ' + ' | '.join(map(str, purchases)) + ' |')
        ready.append((*key, dist('readySword'), dist('readyBag'), int(total('zero')),
                      int(total('trips')), per('zero', 1, 100)))
        details.append((*key, dist('firstOpen', 1, 0), dist('firstReturn'),
                        f"{total('trips')/len(rows):.1f}", per('settled', 0),
                        dist('wait'), per('packed', 2, 100), per('full', 2, 100),
                        per('losses', 1, 100), per('lost', 0), int(total('deaths'))))
    print('\n| Phòng | Nhóm | PA | Mở (s) | Về (phút) | Lượt | Ròng/lượt | Chờ (phút) | Kín % | Kẹt % | Rơi % | Mất/lượt | Chết |')
    print('|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
    for row in details:
        print('| ' + ' | '.join(map(str, row)) + ' |')
    print('\n| Phòng | Nhóm | PA | Đủ kiếm p50/p90 | Đủ túi p50/p90 | Lượt 0 xu | Tổng lượt | 0 xu % |')
    print('|---:|---|---|---:|---:|---:|---:|---:|')
    for row in ready:
        print('| ' + ' | '.join(map(str, row)) + ' |')


if __name__ == '__main__':
    report(sys.argv[1])
