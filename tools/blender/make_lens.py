# Lenswick: the observatory and what the lens-grinder left standing about it, and the gun
# made out of the big lens (see sdfkit.py). Scenery slots: 0 stone, 1 dark stone, 2 roof
# copper, 3 timber, 4 dark timber, 5 glow, 8 brass, 9 glass, 10 dark, 11 iron, 15 pale trim.
# The gun keeps to Gear's slots: grip round the origin, barrel along -z.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk
from make_finale import Raw
from sdfkit import _n

ST, DST, COP, TIM, DTIM, GLOW, BRS, GLASS, DRK, IRN, TRIM_ = 0, 1, 2, 3, 4, 5, 8, 9, 10, 11, 15


def ob_tower():
    """A round stone drum with a copper dome slit for a telescope. Door gap on -z, 2.0 wide, 2.7 high."""
    m = Model("ob_tower")
    A = dict(lo=(-4.2, -0.4, -4.2), hi=(4.2, 7.6, 4.2))
    g = np.random.default_rng(21)
    st = []
    R, n = 3.0, 22
    for k in range(9):
        y = 0.22 + k * 0.40
        for i in range(n):
            a = (i + 0.5 * (k % 2)) * 2 * math.pi / n
            x, z = math.sin(a) * R, math.cos(a) * R
            if z < 0 and abs(x) < 1.15 and y < 2.75:
                continue
            st.append(box((x, y, z), (0.415, 0.190, 0.26), 0.045, (0, math.degrees(a) + 2.0 * g.normal(), 1.2 * g.normal())))
    m.add(U(*st), ST, None, 0.055, 9000, tone=clumps(st, 0.16, 5, 0.96), **A)
    m.add(cut(cyl((0, 1.8, 0), 2.86, 1.80), cyl((0, 1.8, 0), 2.60, 2.2)) - box((0, 1.2, -3.0), (1.05, 1.5, 1.2)), DST, None, 0.070, 900, tone=flat(0.7), **A)
    # Door frame and a step.
    arch = cut(U(box((0, 1.30, -2.98), (1.34, 1.42, 0.34), 0.04), cyl((0, 2.62, -2.98), 1.34, 0.34, 0.04, "z"), k=0.02), U(box((0, 1.2, -3.0), (0.98, 1.45, 0.8)), cyl((0, 2.62, -3.0), 0.98, 0.8, 0.0, "z")), 0.02)
    m.add(both(arch, above(-0.1)), TRIM_, None, 0.045, 1200, tone=tone(0.8, 1.05, 0, 3), **A)
    m.add(box((0, 0.06, -3.55), (1.30, 0.09, 0.55), 0.03), ST, None, 0.045, 160, tone=flat(1.1), **A)
    # Cornice, then the dome: copper sheets in gores, gone green, with a slot over the door side.
    m.add(U(tor((0, 3.76, 0), 3.05, 0.17), tor((0, 3.98, 0), 2.92, 0.11)), TRIM_, None, 0.050, 1500, **A)
    dome = ell((0, 4.0, 0), (2.88, 2.55, 2.88))
    shell_ = both(dome.shell(0.10).plus(lambda p: -0.030 * np.maximum(np.cos(np.arctan2(p[:, 0], p[:, 2]) * 16), 0.72)), above(4.0))
    slot = both(F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.52, p[:, 2] + 0.15 - 0.0 * p[:, 1])), above(4.35))
    m.add(cut(shell_, slot, 0.0), COP, None, 0.058, 4200, tone=lambda p: 0.86 + 0.22 * sm(4.0, 6.5, p[:, 1]) + 0.05 * np.sin(p[:, 0] * 9 + p[:, 2] * 7), **A)
    m.add(cut(both(dome.grow(-0.09).shell(0.03), above(4.0)), slot.grow(-0.02)), DRK, None, 0.080, 900, **A)
    ribs = both(both(dome.grow(0.05), F(lambda p: np.abs(np.abs(p[:, 0]) - 0.56) - 0.055)), F(lambda p: np.maximum(p[:, 2] + 0.05, 4.30 - p[:, 1])))
    m.add(cut(ribs, dome.grow(-0.14)), BRS, None, 0.045, 900, **A)
    m.add(U(ell((0, 6.62, 0), (0.26, 0.16, 0.26)), ell((0, 6.86, 0), 0.13), cap((0, 6.9, 0), (0, 7.35, 0), 0.035, 0.010)), BRS, None, 0.040, 420, **A)
    # The telescope, still looking at whatever it was looking at.
    d = _n(np.array((0, 0.62, -0.78)))
    o = np.array((0, 4.55, 0.4))
    m.add(U(cap(tuple(o), tuple(o + d * 2.35), 0.30, 0.34), cap(tuple(o - d * 0.9), tuple(o), 0.20, 0.22)), BRS, None, 0.050, 900, tone=tone(0.75, 1.05, 4, 6.5), **A)
    for t_ in (0.05, 1.15, 2.30):
        q = o + d * t_
        m.add(cap(tuple(q - d * 0.07), tuple(q + d * 0.07), 0.395 if t_ > 1 else 0.355), COP, None, 0.045, 260, tone=flat(0.7), **A)
    m.add(cap(tuple(o + d * 2.42), tuple(o + d * 2.45), 0.315), GLASS, None, 0.050, 220, **A)
    # Two round windows with light in them.
    for a in (65, -65):
        r = math.radians(a)
        c = np.array((math.sin(r), 0, -math.cos(r)))
        face = lambda f, k: f.rot((0, -a, 0)).move(tuple(c * k + np.array((0, 2.15, 0))))
        m.add(face(cut(cyl((0, 0, 0), 0.52, 0.16, 0.03, "z"), cyl((0, 0, 0), 0.39, 0.4, 0.0, "z")), 3.24), TRIM_, None, 0.040, 420, **A)
        m.add(face(cyl((0, 0, 0), 0.41, 0.05, 0.01, "z"), 3.31), GLOW, None, 0.045, 200, tone=flat(1.0), **A)
        m.add(face(U(box((0, 0, 0), (0.026, 0.40, 0.05)), box((0, 0, 0), (0.40, 0.026, 0.05))), 3.37), IRN, None, 0.030, 200, **A)
    m.bake(reach=1.0, ground=0.0).save()


def ob_door():
    m = Model("ob_door")
    leaf = both(U(box((0, 1.30, 0), (1.00, 1.42, 0.10), 0.02), cyl((0, 2.62, 0), 1.00, 0.10, 0.02, "z"), k=0.01), above(0.02))
    m.add(leaf.plus(lambda p: 0.014 * (np.abs(((p[:, 0] / 0.285) % 1) - 0.5) > 0.455)), DTIM, None, 0.034, 900, tone=lambda p: 0.85 + 0.18 * np.sin(np.floor(p[:, 0] / 0.285) * 2.3))
    m.add(U(*[box((0, y, -0.11), (0.97, 0.075, 0.030), 0.012) for y in (0.42, 2.30)]), IRN, None, 0.026, 320)
    # Three empty sockets for three lights, and a sun over them.
    m.add(U(*[tor((x, 1.42, -0.115), 0.170, 0.036, "z") for x in (-0.52, 0, 0.52)]), BRS, None, 0.022, 900)
    m.add(U(tor((0, 2.98, -0.115), 0.200, 0.030, "z"), *[cap((math.cos(a) * 0.27, 2.98 + math.sin(a) * 0.27, -0.115), (math.cos(a) * 0.40, 2.98 + math.sin(a) * 0.40, -0.115), 0.026, 0.008) for a in np.linspace(0.2, math.pi - 0.2, 5)]), BRS, None, 0.020, 620)
    m.bake(reach=0.4, ground=0.0).save()


def sun_catcher():
    """Catches the sky and throws it out level, along -z, from a height of 1.35."""
    m = Model("sun_catcher")
    legs_ = [cap((math.sin(a) * 0.75, 0.02, math.cos(a) * 0.75), (math.sin(a) * 0.16, 1.25, math.cos(a) * 0.16), 0.052, 0.040) for a in np.radians((0, 120, 240))]
    m.add(U(*legs_), DTIM, None, 0.022, 700)
    m.add(U(*[ell((math.sin(a) * 0.76, 0.04, math.cos(a) * 0.76), (0.09, 0.05, 0.09)) for a in np.radians((0, 120, 240))], tor((0, 0.62, 0), 0.46, 0.022)), IRN, None, 0.018, 520)
    m.add(U(cyl((0, 1.35, 0.05), 0.24, 0.30, 0.04, "z"), rev((0, 1.35, -0.26), [(0.20, -0.05), (0.31, -0.05), (0.33, 0.06), (0.22, 0.08)], 0.01, (90, 0, 0))), BRS, None, 0.018, 1100)
    m.add(ell((0, 1.35, -0.28), (0.225, 0.225, 0.060)), GLASS, None, 0.018, 420)
    # The dish: a flower of mirrors looking up.
    pet = []
    for k in range(8):
        a = k * math.pi / 4
        c = np.array((math.sin(a) * 0.44, 1.92, 0.10 + math.cos(a) * 0.44))
        pet.append(ell(tuple(c), (0.215, 0.026, 0.30), (0, math.degrees(a), 0)).rot((0, 0, 0)))
    bowl = rev((0, 1.62, 0.10), [(0.0, 0.0), (0.16, 0.02), (0.44, 0.18), (0.74, 0.48), (0.78, 0.46), (0.48, 0.13), (0.18, -0.05), (0.0, -0.06)], 0.008, None, (1, 1), None).plus(lambda p: -0.015 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2] - 0.1) * 4)))
    m.add(bowl, COP, None, 0.020, 1500, tone=tone(0.8, 1.15, 1.6, 2.1))
    m.add(rev((0, 1.645, 0.10), [(0.0, 0.0), (0.16, 0.03), (0.43, 0.19), (0.70, 0.47), (0.69, 0.48), (0.42, 0.21), (0.15, 0.05), (0.0, 0.02)], 0.004), GLASS, None, 0.018, 900)
    m.add(U(cap((0, 1.55, 0.10), (0, 2.02, 0.10), 0.030, 0.018), ell((0, 2.06, 0.10), 0.085)), BRS, None, 0.016, 320)
    m.bake(reach=0.4, ground=0.0).save()


def mirror_stand():
    m = Model("mirror_stand")
    st = [chunk((0, 0.13, 0), (0.62, 0.15, 0.62), 5, 0.05, 0.03), chunk((0, 0.36, 0), (0.44, 0.13, 0.44), 6, 0.04, 0.03)]
    m.add(U(*st), ST, None, 0.030, 900, tone=clumps(st, 0.12, 3, 0.95))
    m.add(U(cyl((0, 0.62, 0), 0.115, 0.17, 0.02), rev((0, 0.80, 0), [(0, -0.05), (0.26, -0.05), (0.28, 0.0), (0.26, 0.03), (0, 0.03)], 0.01)), BRS, None, 0.018, 700)
    # Marks round the rim, so you can see which way you had it.
    m.add(U(*[box((math.sin(a) * 0.245, 0.835, math.cos(a) * 0.245), (0.010, 0.008, 0.028), 0.003, (0, math.degrees(a), 0)) for a in np.arange(16) * math.pi / 8]), DRK, None, 0.010, 420)
    m.bake(reach=0.4, ground=0.0).save()


def mirror_frame():
    """Turns on the stand: silvered both sides, normal along z, middle at the beam's height above the stand's foot."""
    m = Model("mirror_frame")
    y = 1.35
    m.add(ell((0, y, 0), (0.50, 0.50, 0.022)), GLASS, None, 0.016, 700)
    m.add(tor((0, y, 0), 0.515, 0.050, "z"), BRS, None, 0.018, 1100)
    m.add(U(lock([(-0.56, y, 0), (-0.60, 1.02, 0), (-0.30, 0.80, 0), (0, 0.78, 0), (0.30, 0.80, 0), (0.60, 1.02, 0), (0.56, y, 0)], [0.042, 0.044, 0.046, 0.055, 0.046, 0.044, 0.042], n=34), ell((-0.58, y, 0), 0.075), ell((0.58, y, 0), 0.075)), COP, None, 0.018, 900, tone=flat(0.8))
    m.add(U(*[cap((math.cos(a) * 0.54, y + math.sin(a) * 0.54, 0), (math.cos(a) * 0.66, y + math.sin(a) * 0.66, 0), 0.030, 0.008) for a in np.linspace(math.radians(35), math.radians(145), 5)]), BRS, None, 0.014, 420)
    m.add(U(cap((0.30, 0.84, 0), (0.30, 0.84, 0.34), 0.020), ell((0.30, 0.84, 0.37), 0.050)), DTIM, None, 0.014, 200)
    m.bake(reach=0.3).save()


def light_post():
    """A crystal in a claw, middle at 1.35."""
    m = Model("light_post")
    st = [chunk((0, 0.12, 0), (0.52, 0.14, 0.52), 15, 0.05, 0.03), chunk((0, 0.34, 0), (0.36, 0.12, 0.36), 16, 0.04, 0.03)]
    m.add(U(*st), ST, None, 0.030, 800, tone=clumps(st, 0.12, 3, 0.95))
    m.add(U(cap((0, 0.42, 0), (0, 0.84, 0), 0.085, 0.060), *[lock([(math.sin(a) * 0.05, 0.80, math.cos(a) * 0.05), (math.sin(a) * 0.27, 0.95, math.cos(a) * 0.27), (math.sin(a) * 0.30, 1.22, math.cos(a) * 0.30), (math.sin(a) * 0.19, 1.42, math.cos(a) * 0.19)], [0.045, 0.036, 0.028, 0.010], n=16) for a in np.radians((45, 135, 225, 315))]), BRS, None, 0.017, 1500)
    gem = F(lambda p: np.max(np.stack([np.abs((p[:, 0] * math.cos(a) + p[:, 2] * math.sin(a))) * 0.93 + np.abs(p[:, 1] - 1.35) * 0.44 - 0.232 for a in np.arange(3) * math.pi / 3]), 0) * 0.9)
    m.add(gem, GLOW, None, 0.018, 420, crease=20, tone=lambda p: 0.9 + 0.3 * np.abs(np.sin(p[:, 1] * 4 + p[:, 0] * 3)))
    m.bake(reach=0.4, ground=0.0).save()


def burning_glass():
    """A brass telescope with a pistol grip and a lens it shouldn't have. Gear's slots."""
    m = Model("burning_glass")
    W, W2, GL, CL, _4, GS, _6, LE, BR, AC, DK, SL = range(12)
    y = 0.085
    m.add(lock([(0, 0.055, 0.03), (0, 0.0, 0.055), (0, -0.075, 0.085), (0, -0.115, 0.080)], [0.030, 0.031, 0.034, 0.026], 0.72, (1, 0, 0), n=16), W, vox=0.0062, tris=420)
    m.add(U(cyl((0, y, 0.02), 0.047, 0.105, 0.006, "z"), cyl((0, y, -0.20), 0.056, 0.125, 0.006, "z"), rev((0, y, -0.40), [(0.050, -0.075), (0.086, -0.070), (0.108, 0.060), (0.100, 0.082), (0.050, 0.080)], 0.004, (90, 0, 0))), BR, vox=0.0068, tris=1500, tone=lambda p: 0.85 + 0.2 * sm(-0.1, 0.2, p[:, 1]))
    m.add(U(*[tor((0, y, z), r, 0.0095, "z") for z, r in ((0.115, 0.048), (-0.082, 0.055), (-0.205, 0.058), (-0.322, 0.060), (-0.478, 0.104))]), SL, vox=0.0058, tris=1100, tone=lambda p: 0.75 + 0 * p[:, 0])
    m.add(ell((0, y, -0.470), (0.094, 0.094, 0.034)), GL, vox=0.0068, tris=420)
    m.add(ell((0, y, 0.126), (0.036, 0.036, 0.012)), GS, vox=0.0056, tris=160)
    # A ring of little burnished vanes to carry off the heat, and a coil that glows when it doesn't.
    m.add(U(*[box((math.sin(a) * 0.078, y + math.cos(a) * 0.078, -0.145), (0.0035, 0.024, 0.052), 0.001, (0, 0, -math.degrees(a))) for a in np.arange(10) * math.pi / 5]), BR, vox=0.0050, tris=900, tone=lambda p: 1.1 + 0 * p[:, 0])
    m.add(lock([(math.sin(t) * 0.064, y + math.cos(t) * 0.064, -0.225 - 0.0125 * t / 1.6) for t in np.linspace(0, 16, 60)], [0.0060] * 60, n=120), GL, vox=0.0052, tris=900, tone=lambda p: 0.8 + 0 * p[:, 0])
    m.add(U(lock([(0, 0.034, 0.005), (0, 0.004, -0.012), (0, 0.012, -0.050), (0, 0.044, -0.056)], [0.0055] * 4, n=12), cap((0, 0.040, -0.014), (0, 0.016, -0.020), 0.0065)), BR, vox=0.0045, tris=260)
    m.bake(reach=0.12).save()


CAST = (ob_tower, ob_door, sun_catcher, mirror_stand, mirror_frame, light_post, burning_glass)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("LENS DONE")
