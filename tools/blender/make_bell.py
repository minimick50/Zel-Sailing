# The Grudge Bell (gb_*): a drum of a buoy, four whale ribs, and a bell off something that
# sank. See sdfkit.py. y = 0 is the waterline. The bell and its clapper hang from (0, 5.1, 0)
# and are made round that point, so they can swing. Slots: 1 verdigris, 2 rope, 3 timber,
# 5 glow, 6 weed, 7 paint, 8 bronze, 11 iron, 12 bone, 15 barnacle.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, barnacle, moss_on

VERD, ROPE, TIM, GLOW, WEED, RED, BRZ, IRON, BONE, SHELL = 1, 2, 3, 5, 6, 7, 8, 11, 12, 15
A4 = np.radians((45, 135, 225, 315))


def on(a, r, y):
    return (math.sin(a) * r, y, math.cos(a) * r)


def gb_buoy():
    m = Model("gb_buoy")
    A = dict(lo=(-3.4, -1.6, -3.4), hi=(3.4, 7.4, 3.4))
    B = dict(lo=(-3.4, -1.6, -3.4), hi=(3.4, 2.4, 3.4))
    drum = rev((0, 0, 0), [(0, -1.35), (1.8, -1.30), (2.55, -0.75), (2.86, -0.05), (2.82, 0.45), (2.62, 0.78), (2.40, 0.86), (0, 0.86)], 0.06)
    band = F(lambda p: np.abs(p[:, 1] - 0.28) - 0.24)
    m.add(cut(drum, band), IRON, None, 0.070, 1500, tone=tone(0.72, 1.12, -0.8, 0.8), **B)
    m.add(both(drum, band), RED, None, 0.070, 900, tone=lambda p: 0.92 + 0.14 * np.sin(p[:, 0] * 3.1 + p[:, 2] * 2.3) * np.sin(p[:, 2] * 4.7), **B)
    m.add(U(tor((0, 0.54, 0), 2.80, 0.075), tor((0, 0.02, 0), 2.87, 0.075), *[ell(on(a, 2.88, 0.54), 0.085) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)], *[ell(on(a + 0.16, 2.94, 0.02), 0.085) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)]), IRON, None, 0.045, 2200, tone=flat(1.15), **B)
    # Decked with what was to hand.
    seam = F(lambda p: np.minimum((p[:, 0] + 2.6) % 0.52, 0.52 - (p[:, 0] + 2.6) % 0.52) - 0.022)
    m.add(cut(cyl((0, 0.92, 0), 2.40, 0.075, 0.03), both(seam, above(0.95)), 0.0), TIM, None, 0.045, 1700, tone=lambda p: 0.86 + 0.26 * (np.sin(np.floor((p[:, 0] + 2.6) / 0.52) * 2.7) * 0.5 + 0.5), **B)
    # Four ribs of something that didn't mind lending them.
    ribs = [lock([on(a, 2.12, 0.80), on(a, 2.66, 2.20), on(a, 2.46, 3.80), on(a, 1.62, 5.05), on(a, 0.52, 5.62)], [0.25, 0.21, 0.19, 0.17, 0.13], n=30) for a in A4]
    m.add(U(*ribs), BONE, None, 0.060, 2300, tone=lambda p: 0.80 + 0.28 * sm(0.8, 4.5, p[:, 1]), **A)
    m.add(U(*[ell(on(a, 2.14, 0.98), (0.40, 0.20, 0.40)) for a in A4], cap((-1.36, 5.10, 0), (1.36, 5.10, 0), 0.105), *[ell((q * 1.36, 5.10, 0), 0.17) for q in (-1, 1)],
            tor((0, 5.62, 0), 0.55, 0.085), cyl((0, 5.66, 0), 0.50, 0.05, 0.02)), IRON, None, 0.045, 1500, tone=flat(0.95), **A)
    # Lashings, where the ribs meet the yoke and each other.
    wraps = []
    for a in A4:
        for k in range(4):
            wraps.append(tor((0, 0, 0), 0.205, 0.045).rot((math.degrees(0.58), 0, 0)).rot((0, math.degrees(a), 0)).move(on(a, 1.62 - 0.055 * k, 4.98 + 0.075 * k)))
    side = [lock([(q * 1.34, 5.10, 0), (q * 1.36, 5.02, 0.55), on(q * math.pi / 4, 1.66, 4.98)], [0.050, 0.050, 0.050], n=12) for q in (-1, 1)]
    side += [lock([(q * 1.34, 5.10, 0), (q * 1.36, 5.02, -0.55), on(q * 3 * math.pi / 4, 1.66, 4.98)], [0.050, 0.050, 0.050], n=12) for q in (-1, 1)]
    m.add(U(*wraps, *side), ROPE, None, 0.032, 2100, tone=flat(1.0), **A)
    # A lamp on top, in a cage.
    m.add(U(cap((0, 5.66, 0), (0, 6.05, 0), 0.055), cyl((0, 6.08, 0), 0.24, 0.035, 0.01), cyl((0, 6.72, 0), 0.25, 0.03, 0.01, rad2=0.20), rev((0, 6.74, 0), [(0, 0), (0.30, 0), (0.12, 0.20), (0.05, 0.32), (0, 0.34)], 0.01),
            *[cap(on(a, 0.215, 6.08), on(a, 0.215, 6.72), 0.022) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)]), IRON, None, 0.024, 1300, tone=flat(1.0), **A)
    m.add(ell((0, 6.38, 0), (0.155, 0.23, 0.155)), GLOW, None, 0.030, 220, tone=flat(1.0), **A)
    # One post on each side for a small lamp apiece: the game lights those.
    posts = []
    for a in np.radians((0, 90, 180, 270)):
        posts += [cap(on(a, 2.36, 0.90), on(a, 2.44, 1.52), 0.050), rev(on(a, 2.45, 1.52), [(0, 0), (0.09, 0), (0.17, 0.09), (0.13, 0.10), (0, 0.05)], 0.01), ell(on(a, 2.36, 0.98), (0.13, 0.06, 0.13))]
    m.add(U(*posts), IRON, None, 0.026, 1000, tone=flat(1.05), **B)
    # It has been out here a good while.
    g = np.random.default_rng(12)
    bs = []
    for _ in range(26):
        a, y = g.random() * 2 * math.pi, -0.55 + 0.42 * g.random()
        r = float(np.interp(y, (-0.75, -0.05), (2.55, 2.86)))
        bs.append(barnacle(on(a, r - 0.02, y), on(a, 1, -0.25), 0.10 + 0.11 * g.random()))
    m.add(U(*bs), SHELL, None, 0.042, 2200, tone=flat(1.0), **B)
    wd = []
    for a in (0.5, 1.9, 2.3, 3.7, 4.1, 5.6):
        n = 0.5 + 0.4 * g.random()
        wd.append(lock([on(a, 2.62, 0.80), on(a + 0.03, 2.98, 0.42), on(a - 0.05, 3.00, 0.42 - n), on(a + 0.05, 2.90, 0.10 - n)], [0.10, 0.13, 0.11, 0.03], flat=0.35, face=on(a, 1, 0), n=16))
    m.add(U(*wd), WEED, None, 0.040, 1100, tone=tone(0.8, 1.15, -0.9, 0.6), **B)
    m.bake(reach=1.0).save()


def gb_bell():
    m = Model("gb_bell")
    A = dict(lo=(-1.5, -2.6, -1.5), hi=(1.5, 0.4, 1.5))
    shell = rev((0, 0, 0), [(0, -0.36), (0.44, -0.38), (0.68, -0.54), (0.78, -0.90), (0.86, -1.36), (1.00, -1.76), (1.24, -2.06), (1.27, -2.18), (1.14, -2.20), (0.92, -1.84), (0.76, -1.38), (0.68, -0.92), (0.58, -0.62), (0, -0.54)], 0.02)
    # A piece out of the lip, from whatever sank it.
    chip = U(ell((0.98, -2.24, 0.78), (0.20, 0.24, 0.20)), ell((0.80, -2.28, 0.96), (0.15, 0.18, 0.15)), k=0.05)
    bands = U(tor((0, -0.74, 0), 0.755, 0.030), tor((0, -0.82, 0), 0.772, 0.022), tor((0, -1.62, 0), 0.945, 0.028), tor((0, -1.71, 0), 0.985, 0.034), tor((0, -2.10, 0), 1.245, 0.045))
    m.add(cut(U(shell, bands, k=0.02), chip, 0.03), BRZ, None, 0.030, 4200, tone=lambda p: 0.82 + 0.30 * sm(-2.2, -0.6, p[:, 1]) - 0.12 * (np.hypot(p[:, 0], p[:, 2]) < np.interp(p[:, 1], (-2.2, -1.8, -0.6), (1.16, 0.95, 0.60))), **A)
    m.add(both(moss_on(shell, -0.62, 0.030, 0.34, 3.0), above(-1.9)), VERD, None, 0.034, 1300, tone=flat(1.0), **A)
    # Four faces, one to a side, for the four it was cast to keep an eye on.
    eyes = []
    for a in np.radians((0, 90, 180, 270)):
        c = on(a, 0.835, -1.20)
        disc = cyl((0, 0, 0), 0.225, 0.045, 0.012, "z").rot((-9, 0, 0)).rot((0, math.degrees(a), 0)).move(c)
        eyes += [disc, tor((0, 0, 0), 0.215, 0.024, "z").rot((-9, 0, 0)).rot((0, math.degrees(a), 0)).move(on(a, 0.875, -1.195)), ell((0, 0, 0), (0.12, 0.07, 0.045)).rot((-9, 0, 0)).rot((0, math.degrees(a), 0)).move(on(a, 0.885, -1.20))]
    m.add(U(*eyes), BRZ, None, 0.020, 1900, tone=flat(1.18), **A)
    m.add(U(tor((0, -0.16, 0), 0.21, 0.060, "z"), tor((0, -0.16, 0), 0.21, 0.060, "x"), cap((-0.24, 0, 0), (0.24, 0, 0), 0.135), ell((0, -0.36, 0), (0.34, 0.07, 0.34))), IRON, None, 0.028, 1000, tone=flat(0.95), **A)
    m.bake(reach=0.7).save()


def gb_clap():
    m = Model("gb_clap")
    A = dict(lo=(-0.5, -3.0, -0.5), hi=(0.5, 0.0, 0.5))
    m.add(U(cap((0, -0.50, 0), (0, -1.92, 0), 0.050, 0.065), ell((0, -2.06, 0), (0.22, 0.25, 0.22)), cap((0, -2.2, 0), (0, -2.42, 0), 0.06, 0.05)), IRON, None, 0.028, 560, tone=flat(1.0), **A)
    m.add(U(tor((0, -2.40, 0), 0.075, 0.032), lock([(0, -2.42, 0), (0.03, -2.62, 0.02), (-0.02, -2.86, 0)], [0.040, 0.036, 0.055], n=10)), ROPE, None, 0.022, 260, tone=flat(1.0), **A)
    m.bake(reach=0.4).save()


CAST = (gb_buoy, gb_bell, gb_clap)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else [f.__name__ for f in CAST]:
        globals()[name]()
    print("BELL DONE")
