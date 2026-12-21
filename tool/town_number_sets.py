"""Remakes the town's number sets (assets/town/data/content.json and
harvest.json) so that each band is harder than the one before it and every
size could be real.

  python3 tool/town_number_sets.py

The bands, for a piece whose biggest size is up to `hi` metres:
  A (age 6)   metres, every number up to 10 (a small thing: its smaller
              sizes).
  B (age 7)   metres, the biggest number 11 to 20 (crossing ten). A small
              thing (under 10 m) can't be that big: it gets the top half of
              A's sizes, or for a thing that can be under a metre, centimetres in
              tens (60 cm + 40 cm).
  C (age 8)   a long thing (40 m or more): metres, two-digit numbers.
              Anything shorter: centimetres in tens (450 cm + 320 cm).
  D (age 9-10) a long thing: metres, two-digit numbers that carry or
              borrow. Anything shorter: centimetres, any three-digit
              numbers that carry or borrow.

Every number in a set stays inside the piece's real size (REAL, below),
which is written into content.json as `real_size_m` for the content evals
to check. The same seed gives the same sets every time.
"""
import json
import math
import random
import re
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / 'assets' / 'town' / 'data'

# the biggest number in a question, in metres: as small and as big as the
# real thing could be
REAL = {
    'B01-P1': (2, 5), 'B01-P2': (1, 4), 'B01-P3': (2, 6),
    'B02-P1': (10, 80), 'B02-P2': (4, 40), 'B02-P3': (4, 9), 'B02-P4': (4, 40),
    'B03-P1': (4, 40), 'B03-P2': (4, 40), 'B03-P3': (4, 40), 'B03-P4': (4, 60),
    'B04-P1': (2, 6), 'B04-P2': (2, 6), 'B04-P3': (4, 12), 'B04-P4': (4, 12),
    'B04-P5': (6, 15),
    'B05-P1': (6, 60), 'B05-P2': (2, 8), 'B05-P3': (2, 8), 'B05-P4': (6, 60),
    'B06-P1': (8, 50), 'B06-P2': (2, 9), 'B06-P3': (8, 50), 'B06-P4': (0.6, 5),
    'B06-P5': (2, 30),
    'B07-P1': (5, 20), 'B07-P2': (8, 25), 'B07-P3': (3, 12), 'B07-P4': (8, 25),
    'B07-P5': (6, 25),
    'B08-P1': (4, 10), 'B08-P2': (0.6, 3), 'B08-P3': (0.6, 4), 'B08-P4': (0.6, 4),
    'B09-P1': (8, 60), 'B09-P2': (4, 40), 'B09-P3': (3, 30), 'B09-P4': (8, 100),
    'B09-P5': (8, 60), 'B09-P6': (2, 6),
    'B10a-P1': (2, 6), 'B10a-P2': (0.6, 3), 'B10a-P3': (3, 20), 'B10a-P4': (2, 6),
    'B10b-P1': (2, 6), 'B10b-P2': (1.5, 5), 'B10b-P3': (3, 8), 'B10b-P4': (2, 6),
    'B11a-P1': (6, 40), 'B11a-P2': (4, 40), 'B11a-P3': (4, 40),
    'B11b-P1': (4, 30), 'B11b-P2': (3, 30), 'B11b-P3': (3, 40),
    'B11c-P1': (2, 6), 'B11c-P2': (4, 40), 'B11c-P3': (4, 40),
    'B03-H1': (4, 40), 'B03-H2': (4, 60),
}

# a part's own size, in metres: a barn under a flag pole is a barn, a
# carousel floor is under a metre, a chimney or a flag pole a few metres
SLOT_MIN = {
    'B04-P5': {'a': 4},
    'B09-P6': {'a': 2},
}

SLOT_MAX = {
    'B01-P3': {'b': 2},
    'B04-P5': {'b': 5},
    'B09-P6': {'b': 2},
    'B10b-P1': {'a': 1},
    'B11c-P1': {'a': 3, 'b': 3},
}

# stories that read two ways, or could not be real (the content evals and
# a teacher's read, 21 Dec)
STORY = {
    'B02-P4': {
        'bars': {'w': 'whole hedge', 'a': 'part planted', 'missing': 'part left'},
        'PM': 'The hedge must be {w} m long. {a} m is planted. How much is left to plant?',
    },
    'B04-P2': {
        'CE': 'The back hay pile is {a} m tall. The front pile is {b} m. How much taller must the front pile get to be the same?',
    },
    'B07-P1': {
        'bars': {'a': 'stone bottom', 'b': 'wood tower'},
        'CMm': "The mill's stone bottom is {a} m tall. The wood tower is {d} m taller than the stone bottom. How tall is the wood tower?",
    },
    # the arms of a windmill are all one length; the sail on an arm is not
    'B07-P3': {
        'piece': 'Sail',
        'bars': {'a': 'arm', 'b': 'sail'},
        'decide': 'Is the sail longer or shorter than the arm?',
        'CMl': 'The windmill arm is {a} m long. The sail on it is {d} m shorter than the arm. How long is the sail?',
    },
    'B07-P5': {
        'piece': 'Sail and arm',
        'bars': {'a': 'sail', 'b': 'arm', 'whole': 'sail and arm'},
        'decide': 'Is the arm longer or shorter than the sail?',
        'PW': 'The sail is {a} m long. The arm is {b} m long. How long are the sail and the arm together?',
        'CTm': 'The sail is {a} m long. The arm that holds it is {d} m longer. How long are the sail and the arm together?',
    },
    # the spokes of a wheel are all one length too
    'B09-P3': {
        'piece': 'Short ladder',
        'bars': {'a': 'long ladder', 'b': 'short ladder'},
        'decide': 'Which ladder is shorter?',
        'CMl': "The Ferris wheel's long ladder is {a} m long. The short ladder is {d} m shorter. How long is the short ladder?",
    },
    'B09-P5': {
        'bars': {'a': 'stand', 'b': 'wheel part', 'whole': 'whole ride'},
        'PW': 'The stand is {a} m tall. The wheel on top is {b} m tall. How tall is the whole ride, from the ground to the top?',
        'CTl': 'The stand is {a} m tall. The wheel on top is {d} m shorter than the stand. How tall is the whole ride, from the ground to the top?',
    },
    'B10b-P1': {
        'bars': {'a': 'floor', 'b': 'poles', 'whole': 'carousel'},
        'PW': 'The carousel floor is {a} m high. The poles on it are {b} m tall. How tall is the carousel up to its roof?',
    },
    'B11a-P3': {
        'bars': {'a': 'one side', 'b': 'other side', 'whole': 'flower edge'},
        'PW': 'Flowers grow along {a} m of one side of the pond and {b} m of the other side. How long is the flower edge in all?',
    },
    'B03-P3': {'decide': 'Which side is shorter?'},
    'B06-P5': {'decide': 'Which rope is shorter?'},
    'B09-P4': {
        'CTm': 'The lights on the stand are {a} m long. The lights on the wheel are {d} m longer. How long are all the lights together?',
    },
}

SETS = {'A': 8, 'B': 10, 'C': 16, 'D': 16}

# builds whose first-play sets are kept where their unit is (the story
# of the first hour, and the art made for it, use them)
KEEP_FIRST_PLAY = {'B01'}


def values(fam, t):
    """Every number a child sees or works out, the answer last."""
    a = t.get('a')
    if fam == 'PW':
        return [a, t['b'], a + t['b']]
    if fam == 'PM':
        return [t['w'], a, t['w'] - a]
    if fam == 'CMm':
        return [a, t['d'], a + t['d']]
    if fam == 'CMl':
        return [a, t['d'], a - t['d']]
    if fam == 'CE':
        return [a, t['b'], a - t['b']]
    if fam == 'CTm':
        return [a, t['d'], a + t['d'], 2 * a + t['d']]
    if fam == 'CTl':
        return [a, t['d'], a - t['d'], 2 * a - t['d']]
    raise ValueError(fam)


def parts(fam, t):
    """The numbers that are sizes of things (not a difference)."""
    v = values(fam, t)
    return {'PW': v[:2], 'PM': [v[1], v[2]], 'CMm': [v[0], v[2]],
            'CMl': [v[0], v[2]], 'CE': v[:2], 'CTm': [v[0], v[2]],
            'CTl': [v[0], v[2]]}[fam]


def regroups(fam, t):
    """Does working it out carry a ten, or borrow one?"""
    a = t.get('a')
    if fam == 'PW':
        return a % 10 + t['b'] % 10 >= 10
    if fam == 'PM':
        return a % 10 > t['w'] % 10
    if fam == 'CMm':
        return a % 10 + t['d'] % 10 >= 10
    if fam in ('CMl',):
        return t['d'] % 10 > a % 10
    if fam == 'CE':
        return t['b'] % 10 > a % 10
    if fam == 'CTm':
        return a % 10 + (a + t['d']) % 10 >= 10 or a % 10 + t['d'] % 10 >= 10
    if fam == 'CTl':
        return t['d'] % 10 > a % 10 or a % 10 + (a - t['d']) % 10 >= 10
    return False


def slots_of(fam):
    return {'PW': 'ab', 'PM': 'wa', 'CE': 'ab'}.get(fam, 'ad')


def band_rule(band, lo, hi):
    """unit, step, smallest part, the biggest number's range, carry?"""
    long_, small = hi >= 40, hi < 10
    if band == 'A':
        if small:
            # the smaller sizes: B gets the bigger ones
            return 'm', 1, 1, (max(2, math.ceil(lo)), max(math.ceil(lo) + 2, math.ceil(hi * 0.6))), None
        return 'm', 1, 1, (max(2, math.ceil(lo)), min(10, int(hi))), None
    if band == 'B':
        if not small and min(20, int(hi)) >= 11:
            return 'm', 1, 1, (11, min(20, int(hi))), None
        if lo < 1:
            return 'cm', 10, 20, (60, min(100, int(hi * 100))), None
        return 'm', 1, 1, (max(math.ceil(lo), math.ceil(min(10, hi) / 2) + 1), min(10, int(hi))), None
    if band == 'C':
        if long_:
            return 'm', 1, 10, (20, min(60, int(hi))), None
        return 'cm', 10, 30, (max(110, int(lo * 100)), min(990, int(hi * 100))), None
    if long_:
        return 'm', 1, 10, (30, min(99, int(hi))), True
    return 'cm', 1, 30, (max(120, int(lo * 100)), min(999, int(hi * 100))), True


def make_sets(pid, band, fam, lo, hi, avoid, n):
    unit, step, least, (top_lo, top_hi), carry = band_rule(band, lo, hi)
    if top_lo > top_hi:
        top_lo = top_hi
    scale = 100 if unit == 'cm' else 1
    caps = {k: v * scale for k, v in SLOT_MAX.get(pid, {}).items()}
    floors = {k: v * scale for k, v in SLOT_MIN.get(pid, {}).items()}
    rnd = random.Random(f'{pid}/{band}/{fam}')
    keys = slots_of(fam)
    seen, out, again = set(), [], []
    for _ in range(60000):
        t = {k: rnd.randrange(least, top_hi + 1, step) if step == 1 else
             rnd.randrange(max(step, least // step * step), top_hi + 1, step) for k in keys}
        if fam in ('PM',):
            t['a'] = rnd.randrange(least, max(least + 1, t['w']), step)
        if fam in ('CMl', 'CE', 'CTl') or fam in ('CMm', 'CTm'):
            # the difference is smaller than the thing it is a difference of
            other = 'b' if fam == 'CE' else 'd'
            t[other] = rnd.randrange(step, max(step + 1, t['a']), step)
        v = values(fam, t)
        if min(v) < (step if unit == 'cm' else 1):
            continue
        if fam in ('PM', 'CMl', 'CTl') and v[2] < least:
            continue
        if fam == 'CE' and (v[2] < step or t['b'] < least):
            continue
        if fam == 'PW' and min(t['a'], t['b']) < least:
            continue
        if not top_lo <= max(v) <= top_hi:
            continue
        if any(t.get(k, 0) > c for k, c in caps.items()):
            continue
        if any(t.get(k, 0) < c for k, c in floors.items()):
            continue
        # no part tiny next to the whole: a 1 m barn under a 5 m flag pole
        if min(parts(fam, t)) * 5 < max(v):
            continue
        ans = v[-1]
        if ans in t.values():
            continue  # the child could copy it
        if carry and not regroups(fam, t):
            continue
        if carry and unit == 'cm' and all(x % 10 == 0 for x in t.values()):
            continue
        key = tuple(sorted(t.items()))
        if key in seen:
            continue
        seen.add(key)
        (again if key in avoid else out).append(t)
    # a set the band below has, only to make up the number
    out = out + again[: max(0, n - len(out))]
    if not out:
        sys.exit(f'{pid} {band} {fam}: no set fits {unit} {top_lo}-{top_hi}')
    # spread over the sizes: sort by the answer, take evenly
    out.sort(key=lambda t: (values(fam, t)[-1], tuple(sorted(t.items()))))
    if len(out) > n:
        out = [out[round(k * (len(out) - 1) / (n - 1))] for k in range(n)]
    return unit, out


def unit_words(template, unit):
    return re.sub(r'\} (?:cm|m)\b', '} ' + unit, template)


def remake(problem, used):
    pid = problem['id']
    lo, hi = REAL[pid]
    story = STORY.get(pid, {})
    if 'piece' in story:
        problem['piece'] = story['piece']
    if 'bars' in story:
        problem['bars'] = dict(story['bars'])
    if 'decide' in story:
        problem['decide_prompt'] = story['decide']
    problem['real_size_m'] = [lo, hi]
    for band, b in problem['bands'].items():
        fam = b.get('family', problem['family'])
        old_unit = re.search(r'\} (cm|m)\b', b['template'])[1]
        if fam in story:
            b['template'] = story[fam]
        if 'bars' in story:
            b['bars'] = {k: v for k, v in story['bars'].items()
                         if k in b.get('bars', story['bars'])}
        unit, sets = make_sets(pid, band, fam, lo, hi, used, SETS[band])
        for t in sets:
            used.add(tuple(sorted(t.items())))
        b['template'] = unit_words(b['template'], unit)
        b['sets'] = sets
        # the first time: an easy one, not the easiest. The mayor's house
        # keeps its own: it is the first hour's story (1 m + 2 m walls).
        was = b.get('first_play')
        keep = (
            problem['build'] in KEEP_FIRST_PLAY
            and was
            and re.search(r'\} (cm|m)\b', b['template'])[1] == old_unit
            and max(values(fam, was)) <= hi * (100 if unit == 'cm' else 1)
        )
        b['first_play'] = dict(was) if keep else dict(sets[len(sets) // 4])


def main():
    content = json.loads((DATA / 'content.json').read_text())
    for p in content['problems']:
        remake(p, set())
    content['number_sets'] = 'tool/town_number_sets.py (21 Dec 2026): each band harder than the one before, every size real'
    (DATA / 'content.json').write_text(json.dumps(content, ensure_ascii=False, separators=(',', ':')))
    harvest = json.loads((DATA / 'harvest.json').read_text())
    pieces = {p['id']: p for p in content['problems']}
    # a crop's questions must not be a piece's questions again
    twin = {'B03-H1': 'B03-P1', 'B03-H2': 'B03-P4'}
    for crop in harvest['crops']:
        used = set()
        for p in crop['problems']:
            other = pieces.get(twin.get(p['id'], ''))
            if other:
                for b in other['bands'].values():
                    used |= {tuple(sorted(t.items())) for t in b['sets']}
        # (and not each other's either: remake adds what it makes to used)
        for p in crop['problems']:
            remake(p, used)
    (DATA / 'harvest.json').write_text(json.dumps(harvest, indent=1, ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
