# The other two things you can swing: a boarding axe and a whale lance. Same rules as
# the cutlass in make_gear.py: the grip sits at the origin and the business end is
# along -z, edge down. Slots are Gear's: 0 wood, 7 leather, 8 brass, 9 accent, 11 steel, 15 edge.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n
from make_people import sm, BRASS, STEEL, DARK, LEATHER, WHITE, ACCENT
from make_gear import curve, blade_of, WOOD, WOOD2


def wrap(a, b, r, turns):
    """Cord round a shaft."""
    return cap(a, b, r).plus(lambda p: -0.0028 * np.sin(p[:, 2] * turns + np.arctan2(p[:, 1], p[:, 0])))


def tails(z, y=-0.02):
    return lock([(0, y, z), (0.016, y - 0.05, z + 0.03), (0.008, y - 0.12, z + 0.045), (0.026, y - 0.18, z + 0.06)], [0.006, 0.016, 0.016, 0.006], 0.25, (1, 0, 0.6), 12) \
        | lock([(0, y, z), (-0.018, y - 0.04, z + 0.02), (-0.020, y - 0.10, z + 0.03), (-0.010, y - 0.145, z + 0.045)], [0.006, 0.014, 0.014, 0.005], 0.25, (-1, 0, 0.6), 12)


def axe():
    m = Model("arm_axe")
    # A shaft with a little belly to it, swelling at the butt so it can't slip.
    spine = [(0, 0.012, 0.36), (0, -0.006, 0.18), (0, 0.004, -0.10), (0, 0.010, -0.45), (0, 0.0, -0.86)]
    m.add(U(lock(spine, [0.024, 0.0205, 0.0205, 0.022, 0.021], n=26), ell((0, 0.014, 0.375), (0.028, 0.034, 0.030)), k=0.012), WOOD, vox=0.0062, tris=520, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 2] * 31 + p[:, 1] * 40))
    m.add(wrap((0, 0.0, 0.17), (0, 0.002, -0.10), 0.0265, 210), LEATHER, vox=0.0055, tris=520)
    # The head: a bearded blade one way, a boarding spike the other.
    top = [(-0.905, -0.030), (-0.940, -0.13), (-0.990, -0.255)]
    cut = [(-0.990, -0.255), (-0.880, -0.300), (-0.740, -0.292), (-0.600, -0.222)]
    back = [(-0.600, -0.222), (-0.690, -0.170), (-0.735, -0.095), (-0.742, -0.030)]
    poly = curve(top, 14) + curve(cut, 26)[1:] + curve(back, 16)[1:-1]
    flat_ = outline(poly, "x")

    def body(p):
        d = flat_(p)
        t = 0.020 * np.clip((p[:, 1] + 0.305) / 0.26, 0.04, 1) ** 0.8
        return np.maximum(d, np.abs(p[:, 0]) - t)
    m.add(F(body), STEEL, vox=0.0062, tris=900, crease=28, tone=lambda p: 0.80 + 0.22 * sm(-0.24, -0.06, p[:, 1]))
    rim = outline(curve(cut, 26) + [(-0.60, -0.45), (-1.02, -0.45)], "x")
    m.add(both(F(body).grow(0.0016), rim.grow(0.026)), WHITE, vox=0.0055, tris=560, crease=28)
    spike = lock([(0, 0.020, -0.825), (0, 0.105, -0.832), (0, 0.185, -0.805), (0, 0.235, -0.752)], [0.026, 0.021, 0.013, 0.003], 0.75, (1, 0, 0), 18)
    m.add(U(spike, box((0, 0.0, -0.825), (0.034, 0.045, 0.085), 0.012), k=0.012), STEEL, vox=0.0060, tris=560, tone=lambda p: 0.78 + 0.16 * sm(0.0, 0.2, p[:, 1]))
    m.add(U(rev((0, 0, -0.735), [(0, -0.014), (0.031, -0.012), (0.033, 0.012), (0, 0.014)], 0.003, (-90, 0, 0)), rev((0, 0, -0.915), [(0, -0.012), (0.029, -0.010), (0.024, 0.016), (0, 0.022)], 0.003, (-90, 0, 0)),
            rev((0, 0.012, 0.325), [(0, -0.012), (0.031, -0.010), (0.031, 0.010), (0, 0.012)], 0.003, (-90, 0, 0))), BRASS, vox=0.0052, tris=620)
    m.add(tails(0.335), ACCENT, vox=0.0058, tris=360)
    m.bake(reach=0.18).save()


def lance():
    m = Model("arm_lance")
    m.add(lock([(0, 0.0, 0.62), (0, 0.004, 0.2), (0, -0.002, -0.4), (0, 0.0, -1.10)], [0.017, 0.0205, 0.0205, 0.0175], n=30), WOOD, vox=0.0062, tris=520, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 2] * 27 + p[:, 1] * 50))
    m.add(U(wrap((0, 0, 0.15), (0, 0, -0.14), 0.0255, 215), wrap((0, 0, -0.80), (0, 0, -0.94), 0.0235, 230)), LEATHER, vox=0.0055, tris=760)
    # A long iron socket and a leaf blade with a rib down the middle.
    m.add(lock([(0, 0, -1.02), (0, 0, -1.16), (0, 0, -1.34)], [0.0255, 0.0205, 0.0115], n=14), STEEL, vox=0.0058, tris=360, tone=lambda p: 0.72 + 0 * p[:, 0])
    leaf = outline(curve([(-1.26, 0.0), (-1.335, 0.046), (-1.42, 0.058), (-1.54, 0.034), (-1.69, 0.0)], 30) + curve([(-1.69, 0.0), (-1.54, -0.034), (-1.42, -0.058), (-1.335, -0.046), (-1.26, 0.0)], 30)[1:-1], "x")

    def fn(p):
        d = leaf(p)
        t = 0.0125 * np.clip(-d / 0.050, 0, 1) ** 0.85 + 0.004 * np.exp(-(p[:, 1] / 0.010) ** 2)
        return np.maximum(d, np.abs(p[:, 0]) - t - 0.0010)
    m.add(F(fn), STEEL, vox=0.0052, tris=820, crease=28, tone=lambda p: 0.92 + 0.10 * np.exp(-(p[:, 1] / 0.012) ** 2))
    core = outline(curve([(-1.255, 0.0), (-1.34, 0.032), (-1.42, 0.043), (-1.53, 0.022), (-1.645, 0.0)], 30) + curve([(-1.645, 0.0), (-1.53, -0.022), (-1.42, -0.043), (-1.34, -0.032), (-1.255, 0.0)], 30)[1:-1], "x")
    m.add(both(F(fn).grow(0.0016), F(lambda p: -core(p))), WHITE, vox=0.0048, tris=620, crease=28)
    # Barbs that catch, a brass collar, a butt cap, and a pennon somebody tied on.
    m.add(U(lock([(0, 0.012, -1.17), (0, 0.055, -1.135), (0, 0.082, -1.085)], [0.010, 0.0085, 0.003], n=10), lock([(0, -0.012, -1.17), (0, -0.055, -1.135), (0, -0.082, -1.085)], [0.010, 0.0085, 0.003], n=10)), STEEL, vox=0.0050, tris=360)
    m.add(U(rev((0, 0, -1.01), [(0, -0.016), (0.029, -0.013), (0.029, 0.013), (0, 0.016)], 0.003, (-90, 0, 0)), ell((0, 0, 0.632), (0.023, 0.023, 0.032)), rev((0, 0, 0.595), [(0, -0.012), (0.024, -0.010), (0.024, 0.010), (0, 0.012)], 0.002, (-90, 0, 0))), BRASS, vox=0.0052, tris=560)
    m.add(tails(-0.985, -0.016), ACCENT, vox=0.0058, tris=360)
    m.bake(reach=0.18).save()


CAST = (axe, lance)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("ARMS DONE")
