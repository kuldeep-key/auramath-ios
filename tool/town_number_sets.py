"""Remakes the town's number sets (assets/town/data/content.json and
harvest.json) so that each band is harder than the one before it and every
size could be real.

  python3 tool/town_number_sets.py

The units are UNITS below, the one place they are set (Ashutosh's
decision D-2026-12-24-07 and doc 3's "Units"): 1st grade counts blocks,
never metres; 2nd to 4th grade count clay blocks in the mayor's house; 3rd
and 4th grade count things (nails, pebbles, tiles, seeds...) in every other
building, by doc 3b's table; no grade uses centimetres. A band that counts
things gets new words (count_template), and `unit` and `counts` on it.

The bands, for a piece whose biggest size is up to `hi` metres:
  A (grade 1) blocks, every number 2 to 10.
  B (grade 2) the mayor's house: clay blocks, the biggest number 36 to 81
              (doc 3). Elsewhere metres, the biggest number 11 to 20
              (crossing ten); a small thing (under 10 m) can't be that big:
              it gets the top half of the metres up to 10.
  C (grade 3) things, the biggest number 200 to 999, carrying or borrowing.
  D (grade 4) things, the biggest number 2,000 to 9,999, carrying or
              borrowing.

Every number in metres stays inside the piece's real size (REAL, below),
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

# What 3rd and 4th grade count in each piece (doc 3b's unit table; B01 to
# B03 from doc 3's first-play tables, the harvest's carrots our own).
COUNTED = {
    'B02-P1': 'nails', 'B02-P2': 'pebbles', 'B02-P3': 'tiles', 'B02-P4': 'seeds',
    'B03-P1': 'seeds', 'B03-P2': 'seeds', 'B03-P3': 'stones', 'B03-P4': 'seeds',
    'B03-H1': 'carrots', 'B03-H2': 'carrots',
    'B04-P1': 'bales', 'B04-P2': 'bales', 'B04-P3': 'blocks', 'B04-P4': 'tiles',
    'B04-P5': 'nails',
    'B05-P1': 'blossoms', 'B05-P2': 'blossoms', 'B05-P3': 'blossoms',
    'B05-P4': 'pebbles',
    'B06-P1': 'nails', 'B06-P2': 'nails', 'B06-P3': 'nails', 'B06-P4': 'nails',
    'B06-P5': 'nails',
    'B07-P1': 'blocks', 'B07-P2': 'blocks', 'B07-P3': 'nails', 'B07-P4': 'tiles',
    'B07-P5': 'nails',
    'B08-P1': 'bricks', 'B08-P2': 'bricks', 'B08-P3': 'buns', 'B08-P4': 'buns',
    'B09-P1': 'bolts', 'B09-P2': 'bolts', 'B09-P3': 'bolts', 'B09-P4': 'bulbs',
    'B09-P5': 'bolts', 'B09-P6': 'bolts',
    'B10a-P1': 'bolts', 'B10a-P2': 'bolts', 'B10a-P3': 'pebbles',
    'B10a-P4': 'bolts',
    'B10b-P1': 'bolts', 'B10b-P2': 'bolts', 'B10b-P3': 'bolts', 'B10b-P4': 'bolts',
    'B11a-P1': 'pebbles', 'B11a-P2': 'pebbles', 'B11a-P3': 'seeds',
    'B11b-P1': 'seeds', 'B11b-P2': 'pebbles', 'B11b-P3': 'seeds',
    'B11c-P1': 'nails', 'B11c-P2': 'pebbles', 'B11c-P3': 'nails',
}


def unit_for(pid, build, band):
    """The unit [band] uses for piece [pid]: the one place it is decided."""
    if band == 'A':
        return 'blocks'
    if build == 'B01':
        return 'blocks'
    if band == 'B':
        return 'm'
    return COUNTED[pid]


def counts(band, unit):
    """A band that counts things, not lengths (1st grade's blocks stand in
    a row like metres did: "4 blocks tall")."""
    return band != 'A' and unit != 'm'


# the mayor's house, the very first time (doc 3, "Mayor's house, first
# play"): each piece starts from the one before it
FIRST_PLAY = {
    ('B01-P1', 'B'): {'a': 24, 'b': 13}, ('B01-P2', 'B'): {'a': 37, 'b': 25},
    ('B01-P3', 'B'): {'a': 62, 'b': 9},
    ('B01-P1', 'C'): {'a': 264, 'b': 187}, ('B01-P2', 'C'): {'a': 451, 'b': 411},
    ('B01-P3', 'C'): {'a': 862, 'b': 84},
    ('B01-P1', 'D'): {'a': 2465, 'b': 1878}, ('B01-P2', 'D'): {'a': 4343, 'b': 4424},
    ('B01-P3', 'D'): {'a': 8767, 'b': 685},
}


def _plural(label):
    # "the part with stones" is one part
    head = label.split(' with ')[0]
    return not label.startswith('all ') and (
        ' and ' in head or label.startswith('both ') or head.endswith('s'))


def _the(label):
    return label if re.match(r'(all|both) ', label) else 'the ' + label


def _cap(s):
    return s[:1].upper() + s[1:]


def _has(label):
    return 'have' if _plural(label) else 'has'


def count_template(fam, bars, unit):
    """The words for a band that counts [unit] (doc 3b's sample rows: "The
    back hay pile has 763 bales. The new pile has 107. How many more bales
    does the new pile need to match?")."""
    a, b = bars.get('a', ''), bars.get('b', '')
    if fam == 'PW':
        w = bars.get('whole', 'whole')
        return (f'{_cap(_the(a))} {_has(a)} {{a}} {unit}. {_cap(_the(b))} '
                f'{_has(b)} {{b}}. How many {unit} {"do" if _plural(w) else "does"} '
                f'{_the(w)} have in all?')
    if fam == 'PM':
        w = bars.get('w') or bars.get('whole', 'whole')
        miss = bars.get('missing', 'part left')
        need = 'need' if _plural(w) else 'needs'
        return (f'{_cap(_the(w))} {need} {{w}} {unit} in all. {_cap(_the(a))} '
                f'{_has(a)} {{a}}. How many {unit} '
                f'{"do" if _plural(miss) else "does"} {_the(miss)} need?')
    if fam in ('CMm', 'CMl'):
        more = 'more' if fam == 'CMm' else 'fewer'
        return (f'{_cap(_the(a))} {_has(a)} {{a}} {unit}. {_cap(_the(b))} '
                f'{_has(b)} {{d}} {more}. How many {unit} '
                f'{"do" if _plural(b) else "does"} {_the(b)} have?')
    if fam == 'CE':
        return (f'{_cap(_the(a))} {_has(a)} {{a}} {unit}. {_cap(_the(b))} '
                f'{_has(b)} {{b}}. How many more {unit} '
                f'{"do" if _plural(b) else "does"} {_the(b)} need to match?')
    if fam in ('CTm', 'CTl'):
        more = 'more' if fam == 'CTm' else 'fewer'
        return (f'{_cap(_the(a))} {_has(a)} {{a}} {unit}. {_cap(_the(b))} '
                f'{_has(b)} {{d}} {more} than {_the(a)}. How many {unit} are '
                f'there in all?')
    raise ValueError(fam)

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


def band_rule(band, unit, lo, hi):
    """step, smallest number, the biggest number's range, carry?"""
    if band == 'A':
        # blocks: no number is 1 ("1 blocks"), none above 10
        return 1, 2, (4, 10), None
    if unit == 'blocks' and band == 'B':
        return 1, 5, (36, 81), None
    if band == 'B':
        small = hi < 10
        if not small and min(20, int(hi)) >= 11:
            return 1, 1, (11, min(20, int(hi))), None
        return 1, 1, (max(math.ceil(lo), math.ceil(min(10, hi) / 2) + 1), max(2, min(10, int(hi)))), None
    if band == 'C':
        return 1, 20, (200, 999), True
    return 1, 200, (2000, 9999), True


def make_sets(pid, band, fam, lo, hi, avoid, n, unit):
    step, least, (top_lo, top_hi), carry = band_rule(band, unit, lo, hi)
    if top_lo > top_hi:
        top_lo = top_hi
    # the caps and floors are in metres
    caps = SLOT_MAX.get(pid, {}) if unit == 'm' else {}
    floors = SLOT_MIN.get(pid, {}) if unit == 'm' else {}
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
        if min(v) < (2 if unit == 'blocks' and band == 'A' else 1):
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
        if carry and all(x % 10 == 0 for x in t.values()):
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
    return out


def unit_words(template, unit):
    out = re.sub(r'\} (?:cm|m|blocks)\b', '} ' + unit, template)
    # "4 m is up", but "4 blocks are up"
    return out.replace('} blocks is ', '} blocks are ') if unit == 'blocks' else out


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
        old_unit = b.get('unit') or re.search(r'\} (cm|m)\b', b['template'])[1]
        unit = unit_for(pid, problem['build'], band)
        if fam in story:
            b['template'] = story[fam]
        if 'bars' in story:
            b['bars'] = {k: v for k, v in story['bars'].items()
                         if k in b.get('bars', story['bars'])}
        sets = make_sets(pid, band, fam, lo, hi, used, SETS[band], unit)
        for t in sets:
            used.add(tuple(sorted(t.items())))
        if counts(band, unit):
            b['template'] = count_template(fam, b.get('bars') or problem['bars'], unit)
        else:
            b['template'] = unit_words(b['template'], unit)
        b['unit'] = unit
        b['counts'] = counts(band, unit)
        b['sets'] = sets
        # the first time: an easy one, not the easiest. The mayor's house
        # keeps its own where its unit stays (the first hour's story), and
        # takes doc 3's where it counts blocks.
        was = b.get('first_play')
        keep = (
            problem['build'] in KEEP_FIRST_PLAY
            and was
            and unit == old_unit
            and max(values(fam, was)) <= hi
        )
        fixed = FIRST_PLAY.get((pid, band))
        b['first_play'] = dict(fixed) if fixed else dict(was) if keep else dict(sets[len(sets) // 4])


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
