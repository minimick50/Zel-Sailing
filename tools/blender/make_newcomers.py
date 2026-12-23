# Wasps, snowmen, a drum, somewhere to sit down, and something to keep your ears warm.
# Slots: 0 main, 1 pale, 2 pattern, 3 wood or carrot, 4 accent, 7 light in the eye, 8 brass, 10 dark.
#   blender -b --python make_newcomers.py -- --only snowman
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone
from make_reef_beasts import eye
from make_fauna import woolly
from make_loft import HEAD
from sdfkit import _n

MAIN, PALE, MARK, WOOD_, ACC, SHINE, BRS, DRK = 0, 1, 2, 3, 4, 7, 8, 10


def wasp():
    """About as long as your thumb, and every bit of it cross. Made three times that so you can see it coming."""
    m = Model("wasp")
    ab = lock([(0, 0.0, -0.01), (0, -0.006, 0.05), (0, -0.018, 0.115)], [0.030, 0.034, 0.003], n=9)
    m.add(ab, MAIN, None, 0.0060, 130, tone=lambda p: 1.0 + 0 * p[:, 0])
    st = F(lambda p: np.abs((p[:, 2] + 0.004) % 0.030 - 0.015) - 0.0065)
    m.add(both(ab.grow(0.0025), both(st, F(lambda p: -0.008 - p[:, 2]))), DRK, None, 0.0050, 160)
    m.add(U(ell((0, 0.004, -0.030), (0.024, 0.023, 0.026)), ell((0, 0.000, -0.066), (0.021, 0.020, 0.018)), k=0.004), DRK, None, 0.0055, 120)
    m.add(ell((0.015, 0.006, -0.074), (0.009, 0.010, 0.009)), ACC, None, 0.0040, 40, mirror=True)
    m.add(lock([(0.012, 0.022, -0.025), (0.060, 0.050, 0.000), (0.105, 0.060, 0.030)], [0.008, 0.022, 0.006], 0.16, (0, 1, 0.2), 8), PALE, None, 0.0050, 60, mirror=True)
    m.bake(reach=0.05).save()


def wasp_nest():
    """Paper. They made it themselves, out of somebody's fence."""
    m = Model("wasp_nest")
    b = rev((0, 0.46, 0), [(0, -0.44), (0.10, -0.42), (0.27, -0.26), (0.35, -0.02), (0.33, 0.20), (0.20, 0.38), (0.07, 0.45), (0, 0.46)], 0.02)
    lay_ = b.plus(lambda p: -0.030 * np.abs(((p[:, 1] * 8.5 + 0.35 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 4 + p[:, 1] * 9)) % 1.0)) + 0.012)
    m.add(cut(lay_, ell((0.0, 0.18, -0.24), (0.075, 0.070, 0.12)), 0.02), MAIN, None, 0.0140, 1900, tone=lambda p: 0.78 + 0.34 * ((p[:, 1] * 8.5 + 0.35 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 4 + p[:, 1] * 9)) % 1.0))
    m.add(ell((0.0, 0.18, -0.165), (0.070, 0.066, 0.050)), DRK, None, 0.0110, 120)
    m.add(cap((0, 0.86, 0), (0, 1.20, 0), 0.045, 0.030), WOOD_, None, 0.0120, 120)
    m.bake(reach=0.2).save()


def snowman():
    J = {"base": (None, (0, 0, 0)), "mid": ("base", (0, 0.72, 0)), "head": ("mid", (0, 1.28, 0)), "arm_r": ("mid", (0.30, 1.06, 0)), "arm_l": ("mid", (-0.30, 1.06, 0))}
    m = Model("snowman", J)
    lump = lambda f, a: f.plus(lambda p: a * np.sin(p[:, 0] * 9 + 1) * np.sin(p[:, 1] * 8) * np.sin(p[:, 2] * 9.5 + 0.6))
    m.add(both(lump(ell((0, 0.40, 0), (0.47, 0.44, 0.46)), 0.020), above(0.0)), MAIN, "base", 0.0230, 900, tone=tone(0.84, 1.05, 0.0, 0.6))
    m.add(lump(ell((0, 0.98, 0), (0.345, 0.330, 0.335)), 0.016), MAIN, "mid", 0.0190, 760, tone=tone(0.90, 1.05, 0.7, 1.2))
    m.add(lump(ell((0, 1.48, 0), (0.245, 0.235, 0.240)), 0.010), MAIN, "head", 0.0150, 640)
    coal = lambda c, r: ell(c, (r, r * 0.9, r * 0.7)).plus(lambda p: 0.004 * np.sin(p[:, 0] * 160) * np.sin(p[:, 1] * 150))
    m.add(U(coal((0, 1.12, -0.305), 0.030), coal((0.008, 1.00, -0.338), 0.032), coal((-0.004, 0.87, -0.318), 0.030)), DRK, "mid", 0.0090, 220)
    m.add(coal((0.088, 1.545, -0.205), 0.036), DRK, "head", 0.0085, 130, mirror=True)
    m.add(ell((0.090, 1.560, -0.232), (0.010, 0.010, 0.006)), SHINE, "head", 0.0042, 50, mirror=True)
    # The mouth goes on a bit further round than it ought to.
    th = [coal((0.215 * math.sin(a) * 0.86, 1.405 + 0.060 * (abs(a) / 0.95) ** 2, -0.215 * math.cos(a)), 0.019) for a in np.linspace(-0.95, 0.95, 9)]
    m.add(U(*th), DRK, "head", 0.0075, 420)
    m.add(lock([(0, 1.485, -0.215), (0.01, 1.480, -0.33), (-0.01, 1.455, -0.46)], [0.040, 0.028, 0.004], n=10).plus(lambda p: 0.003 * np.sin(p[:, 2] * 120)), WOOD_, "head", 0.0095, 200)
    tw = lambda s: U(lock([(s * 0.29, 1.06, 0), (s * 0.52, 1.18, -0.03), (s * 0.76, 1.30, -0.10)], [0.022, 0.017, 0.011], n=9), *[lock([(s * 0.70, 1.27, -0.08), (s * (0.80 + dx), 1.34 + dy, -0.13 - dz)], [0.010, 0.004], n=4) for dx, dy, dz in ((0.03, 0.10, 0.0), (0.10, 0.03, 0.02), (0.05, -0.05, 0.08))], lock([(s * 0.46, 1.15, -0.02), (s * 0.53, 1.27, 0.03)], [0.010, 0.004], n=4), k=0.006)
    m.add(tw(1), MARK, "arm_r", 0.0090, 420)
    m.add(tw(-1), MARK, "arm_l", 0.0090, 420)
    sc = tor((0, 1.285, 0), 0.215, 0.048, "y", (6, 0, 3))
    m.add(woolly(sc, 0.010, 60), ACC, "head", 0.0125, 620, tone=lambda p: 0.82 + 0.30 * (np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9) > 0))
    m.add(lock([(0.12, 1.27, -0.215), (0.16, 1.12, -0.345), (0.15, 0.96, -0.375)], [0.050, 0.055, 0.050], 0.35, (0.2, 0, -1), 10), ACC, "mid", 0.0110, 260, tone=lambda p: 0.82 + 0.30 * (np.sin(p[:, 1] * 60) > 0))
    m.add(U(cyl((0, 1.685, 0.01), 0.262, 0.016, 0.010, "y", (-5, 0, 4)), cyl((0.008, 1.835, 0.018), 0.165, 0.150, 0.018, "y", (-5, 0, 4), rad2=0.180), k=0.01), DRK, "head", 0.0130, 620)
    m.add(cyl((0.002, 1.740, 0.014), 0.176, 0.026, 0.006, "y", (-5, 0, 4)), ACC, "head", 0.0110, 220)
    m.bake(reach=0.35).save()


def drum():
    """It goes in front, on a strap, and it goes on, and on."""
    m = Model("drum")
    m.add(cyl((0, 0, 0), 0.215, 0.135, 0.008), MAIN, None, 0.0120, 480)
    m.add(U(tor((0, 0.135, 0), 0.215, 0.022), tor((0, -0.135, 0), 0.215, 0.022)), BRS, None, 0.0100, 520)
    m.add(U(cyl((0, 0.142, 0), 0.200, 0.010, 0.004), cyl((0, -0.142, 0), 0.200, 0.010, 0.004)), PALE, None, 0.0100, 240, tone=flat(1.06))
    z = []
    for k in range(16):
        a, b = k * math.tau / 16, (k + 1) * math.tau / 16
        y0, y1 = (0.12, -0.12) if k % 2 else (-0.12, 0.12)
        z.append(cap((0.224 * math.sin(a), y0, 0.224 * math.cos(a)), (0.224 * math.sin(b), y1, 0.224 * math.cos(b)), 0.0075, 0.0075))
    m.add(U(*z), PALE, None, 0.0075, 900)
    m.bake(reach=0.15).save()


def bench():
    """Somebody's put a bench here. Somebody always has."""
    m = Model("bench")
    for y, z, h, w, rot in ((0.45, -0.17, 0.020, 0.075, 0), (0.45, 0.00, 0.020, 0.075, 0), (0.45, 0.17, 0.020, 0.075, 0), (0.70, 0.285, 0.070, 0.018, -12), (0.90, 0.330, 0.070, 0.018, -12)):
        f = box((0, y, z), (0.86, h, w), 0.010, (rot, 0, 0)).plus(lambda p: 0.003 * np.sin(p[:, 0] * 11) * np.sin(p[:, 2] * 60 + p[:, 1] * 70))
        m.add(f, WOOD_, None, 0.0150, 240, tone=lambda p, y=y: 0.88 + 0.10 * np.sin(p[:, 0] * 3 + y * 20) + 0.05 * np.sin(p[:, 0] * 31))
    for s in (1,):
        x = 0.68
        leg = U(box((x, 0.215, -0.17), (0.045, 0.215, 0.040), 0.012), box((x, 0.215, 0.20), (0.045, 0.215, 0.040), 0.012), lock([(x, 0.40, 0.22), (x, 0.72, 0.325), (x, 1.00, 0.385)], [0.045, 0.040, 0.034], n=8), box((x, 0.40, 0.01), (0.040, 0.030, 0.24), 0.010), k=0.012)
        m.add(leg, DRK, None, 0.0140, 620, mirror=True)
        m.add(lock([(x, 0.62, 0.27), (x, 0.68, 0.00), (x, 0.655, -0.20)], [0.030, 0.034, 0.036], n=9), WOOD_, None, 0.0120, 240, mirror=True, tone=flat(0.94))
        m.add(cap((x, 0.45, -0.17), (x, 0.65, -0.17), 0.026, 0.024), DRK, None, 0.0110, 110, mirror=True)
    m.add(box((0, 0.905, 0.302), (0.15, 0.040, 0.007), 0.004, (-12, 0, 0)), BRS, None, 0.0080, 140)
    m.bake(reach=0.3, ground=0.0).save()


def hat_woolly():
    """There's a bit of everybody in it."""
    m = Model("hat_woolly", origin=HEAD)
    cy = 1.70
    dome = ell((0, cy + 0.085, 0.020), (0.318, 0.325, 0.325))
    rib = dome.plus(lambda p: 0.007 * np.sin(np.arctan2(p[:, 0], p[:, 2] - 0.02) * 26))
    lim = F(lambda p: cy + 0.150 - 0.34 * (p[:, 2]) - p[:, 1])
    shell = cut(both(rib, lim, k=0.01), ell((0, cy + 0.06, 0.020), (0.284, 0.274, 0.286)))
    m.add(shell, MAIN, None, 0.0125, 1700, tone=lambda p: 0.84 + 0.22 * (np.sin(p[:, 1] * 62) > 0.1))
    zig = lambda p: np.abs(p[:, 1] - (cy + 0.255 - 0.30 * p[:, 2] + 0.022 * np.abs(((np.arctan2(p[:, 0], p[:, 2]) * 7 / math.tau * 2) % 1.0) * 2 - 1))) - 0.018
    m.add(cut(both(rib.grow(0.007), F(zig)), dome.grow(-0.004)), PALE, None, 0.0110, 760)
    brim = both(dome.grow(0.030), F(lambda p: np.abs(p[:, 1] - (cy + 0.165 - 0.34 * p[:, 2])) - 0.042), k=0.012)
    m.add(woolly(cut(brim, dome.grow(-0.012)), 0.010, 70), PALE, None, 0.0120, 1200, tone=flat(1.04))
    m.add(woolly(ell((0, cy + 0.455, 0.035), (0.105, 0.098, 0.105)), 0.030, 42), ACC, None, 0.0120, 620)
    m.bake(reach=0.2).save()


ALL = (wasp, wasp_nest, snowman, drum, bench, hat_woolly)
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for f in ([globals()[n] for n in sys.argv[sys.argv.index("--only") + 1].split(",")] if "--only" in sys.argv else ALL):
        f()
