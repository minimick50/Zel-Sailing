# Air Commodore Loft of the Redsail airship Overhang (see sdfkit.py).
#   blender -b --python make_loft.py
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone
from make_crew import brows
from make_goats import fur
from make_gear import HEAD
from sdfkit import _n


def loft_():
    """Eleven years in the air, and hasn't looked down once. Dressed for a much colder height."""
    m = person("loft", body_joints(sh=(0.300, 1.225), elbow=1.020, hand=0.765, wrist_x=0.345, hip=(0.140, 0.72), knee=0.40, neck=1.400, chest=0.95, hips=0.78,
                                  extra={"tail": ("hips", (0, 0.86, 0.16)), "scarf": ("chest", (0.12, 1.34, 0.14))}))
    # A flying coat with a stomach in it.
    rows = [(0.52, 0.318, 0.300, 0.020), (0.66, 0.312, 0.292, 0.006), (0.80, 0.312, 0.292, -0.014), (0.94, 0.316, 0.290, -0.026), (1.08, 0.304, 0.252, -0.016), (1.20, 0.286, 0.202, 0.0), (1.290, 0.226, 0.158, 0.010), (1.355, 0.130, 0.112, 0.014)]
    fold = lambda a, y: 0.010 * sm(0.86, 0.52, y) * np.cos(a * 7 + 0.4)
    solid = loft(rows, 0.02, 2.3, fold)
    gap = lambda y: 0.003 + 0.10 * sm(0.76, 0.52, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0] - 0.07) - gap(p[:, 1]), p[:, 2]))
    skirt = coat_skin(0.55, 0.55, 0.80, 0.52, (0.82, 0.96))
    creak = lambda p: -0.005 * np.sin(p[:, 1] * 52 + 3.0 * np.sin(p[:, 0] * 9)) * np.exp(-((p[:, 1] - 0.92) / 0.16) ** 2)
    m.add(cut(solid.shell(0.032), opening, 0.008).plus(creak), COAT, skirt, 0.0135, 2500, tone=tone(0.80, 1.08, 0.5, 1.25))
    wool = both(cut(solid.grow(0.026).shell(0.060), opening, 0.006), band(0.505, 0.565), k=0.01)
    m.add(fur(wool, 0.010, 70), TRIM, skirt, 0.0125, 1000, tone=tone(0.84, 1.05, 0.5, 0.58))
    edge = both(cut(solid.grow(0.016).shell(0.040), cut(opening, F(lambda p: -1 + 0 * p[:, 0])), 0.004), F(lambda p: np.maximum(np.abs(p[:, 0] - 0.07 - gap(p[:, 1]) - 0.020) - 0.018, np.maximum(p[:, 2], p[:, 1] - 1.24))), k=0.006)
    m.add(fur(edge, 0.007, 70), TRIM, skirt, 0.0115, 700)
    buttons(m, solid.grow(0.018), [(-0.030, y) for y in (1.18, 1.05, 0.92, 0.79)], 0.021)
    # Belt, and more harness than anybody could need.
    m.add(cut(both(solid.grow(0.026), band(0.842, 0.902), k=0.005), solid.grow(-0.01)), LEATHER, "hips", 0.0105, 640)
    buckle(m, solid.grow(0.026), 0.872, 0.052, 0.046)
    for s in (-1, 1):
        nrm = (s * 0.62, 1.0, 0.0)
        strap = both(both(solid.grow(0.040), strip(nrm, float(np.dot(_n(nrm), (0.0, 1.085, 0))), 0.024), k=0.004), band(0.88, 1.33))
        m.add(cut(strap, solid.grow(0.004)), LEATHER, "chest", 0.0100, 760, tone=flat(1.14))
    z = on(solid.grow(0.040), 0.0, 1.085)[2]
    m.add(tor((0, 1.085, z - 0.012), 0.046, 0.011, "z"), STEEL, "chest", 0.0068, 420)
    m.add(tor((0, 1.090, 0.290), 0.058, 0.012, "z"), STEEL, "chest", 0.0068, 420)
    for x, y, r in ((-0.250, 0.820, 0.030), (0.268, 0.826, 0.026)):
        q = on(solid.grow(0.026), x * 0.86, y)
        m.add(tor((q[0], y - 0.030, q[2] - 0.004), r, 0.008, "z", (0, -40 * np.sign(x), 0)), BRASS, "hips", 0.0062, 260)
    # Epaulettes, because rank is rank.
    sh = lambda p: {"chest": 0.5 + 0 * p[:, 0], "arm_r": 0.5 + 0 * p[:, 0]}
    m.add(ell((0.300, 1.292, 0.0), (0.108, 0.030, 0.092), (0, 0, -16)), BRASS, sh, 0.0092, 320, mirror=True)
    fr = rev((0.330, 1.262, 0.0), [(0.064, -0.058), (0.092, -0.062), (0.090, 0.006), (0.066, 0.006)], 0.004, (0, 0, -16))
    m.add(ripple(fr, (0.330, 0, 0), 22, 0.0042), BRASS, sh, 0.0076, 860, mirror=True, tone=flat(0.88))
    # Sheepskin at the neck, then the scarf somebody's mother knitted.
    ruff = tor((0, 1.325, 0.024), 0.166, 0.058, "y", (10, 0, 0), (1.08, 1.0))
    m.add(fur(ruff, 0.014, 60), TRIM, "chest", 0.0135, 1300, tone=tone(0.84, 1.08, 1.26, 1.40))
    m.add(tor((0, 1.395, 0.006), 0.112, 0.038, "y", (8, 0, 0), (1.06, 1.0)).plus(lambda p: -0.005 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 16)), ACCENT, "chest", 0.0098, 760)
    knit = lambda p: 0.74 + 0.34 * (np.sin(np.linalg.norm(p - np.array([0.08, 1.38, 0.05]), axis=1) * 42) > 0)
    m.ribbon([(0.070, 1.385, 0.110), (0.140, 1.350, 0.215), (0.165, 1.240, 0.300), (0.215, 1.100, 0.360), (0.205, 0.950, 0.410), (0.240, 0.800, 0.440)], [0.034, 0.064, 0.070, 0.072, 0.074, 0.070], (0.5, 0.4, 1), ACCENT, "scarf", 0.018, 24, tone=knit)
    m.ribbon([(0.050, 1.385, 0.120), (0.090, 1.330, 0.220), (0.080, 1.190, 0.300), (0.110, 1.060, 0.345)], [0.032, 0.056, 0.062, 0.060], (0.2, 0.4, 1), ACCENT, "scarf", 0.018, 18, tone=lambda p: knit(p) * 0.88)
    m.add(ell((0, 0.74, 0.0), (0.215, 0.130, 0.190)), PANTS, "hips", 0.016, 240)
    legs(m, 0.140, 0.40, 0.74, 0.136, 0.108, PANTS, 0.016, 0.34)
    boots(m, 0.142, 0.40, 1.02, 0.46, cuff=False, strap=True)
    m.add(fur(rev((0.142, 0, 0), [(0.080, 0.410), (0.128, 0.404), (0.134, 0.482), (0.084, 0.490)], 0.012), 0.009, 60), TRIM, "shin_r", 0.0118, 460, mirror=True)
    ax = 0.345
    arms(m, (0.300, 1.225), (0.330, 1.020), (ax, 0.905), (0.106, 0.090, 0.088), COAT, 600, 0.008)
    m.add(fur(rev((ax, 0, 0), [(0.056, 0.862), (0.106, 0.858), (0.114, 0.930), (0.062, 0.938)], 0.012), 0.010, 60), TRIM, "fore_r", 0.0115, 520, mirror=True, group="arm")
    hands(m, (ax, 0.768), right="fist", left="open", s=1.10, slot=LEATHER)
    # The face: large, kind of green, moustache doing most of the work.
    cy = 1.690
    add_head(m, head_shape(cy, w=1.04, jaw=1.10, chin=0.96, cheek=1.12, nose=1.24, nose_w=1.26, nose_up=0.006, neck=(1.34, 0.094)), cy, lo=1.34)
    mou = []
    for s in (-1, 1):
        for k in range(4):
            y = cy - 0.092 - 0.010 * k
            mou.append(lock([(s * 0.010, y + 0.014, -0.318), (s * (0.075 + 0.014 * k), y - 0.004 - 0.018 * k, -0.332), (s * (0.150 + 0.012 * k), y - 0.012 - 0.022 * k, -0.292), (s * (0.212 - 0.006 * k), y + 0.044 - 0.026 * k, -0.232)], [0.018, 0.038 - 0.003 * k, 0.030, 0.004], 0.85, (0, 0.2, -1), 14))
    m.add(U(*mou, k=0.004), HAIR, "head", 0.0086, 1500, tone=clumps(mou, 0.10, 4, 1.0), crease=50)
    brows(m, cy, 0.108, 0.118, 0.024, -0.052, -0.276)
    # Leather helmet, flaps down, goggles shoved up out of the way so he can keep his eyes shut properly.
    dome = ell((0, cy + 0.070, 0.030), (0.300, 0.276, 0.296))
    cap_ = cut(both(dome, U(above(cy + 0.118, (0, -0.30)), F(lambda p: np.maximum(0.060 - p[:, 2], cy - 0.150 - p[:, 1])), k=0.02), k=0.01), ell((0, cy + 0.06, 0.025), (0.262, 0.250, 0.262)))
    m.add(cap_, TOP, "head", 0.0120, 1700, tone=tone(0.84, 1.10, cy, cy + 0.32))
    m.add(both(dome.grow(0.008), F(lambda p: np.abs(p[:, 0]) - 0.014)) & above(cy + 0.135) , DARK, "head", 0.0090, 420)
    flap = both(ell((0.262, cy - 0.060, 0.010), (0.052, 0.170, 0.110), (0, 0, 8)), F(lambda p: cy - 0.215 - p[:, 1]))
    m.add(flap, TOP, "head", 0.0105, 460, mirror=True, tone=flat(0.92))
    m.add(fur(tor((0.284, cy - 0.060, 0.000), 0.078, 0.026, "x", (0, 0, 8), (1.0, 1.0)), 0.008, 60), TRIM, "head", 0.0105, 560, mirror=True)
    m.add(U(lock([(0.268, cy - 0.190, -0.030), (0.220, cy - 0.255, -0.140), (0.150, cy - 0.290, -0.200)], [0.013, 0.014, 0.008], 0.5, (0, 0.4, -1), 10)), LEATHER, "head", 0.0070, 220, mirror=True)
    gy = cy + 0.190
    m.add(cut(both(dome.grow(0.020), F(lambda p: np.abs(p[:, 1] - gy - 0.20 * (p[:, 2] + 0.22)) - 0.022)), dome.grow(-0.004)), LEATHER, "head", 0.0095, 620)
    for s in (-1, 1):
        c = (s * 0.094, gy, -0.268)
        rot = (22, -14 * s, 0)
        m.add(cyl(c, 0.082, 0.028, 0.010, "z", rot), BRASS, "head", 0.0080, 520)
        m.add(cyl((c[0] * 1.02, c[1] + 0.012, c[2] - 0.024), 0.060, 0.012, 0.006, "z", rot), EXTRA, "head", 0.0080, 260, tone=tone(0.85, 1.35, gy - 0.05, gy + 0.05))
    m.add(cap((-0.030, gy, -0.288), (0.030, gy, -0.288), 0.014), BRASS, "head", 0.0068, 120)
    m.bake().save()


def hat_flyer():
    """His helmet, for anybody else. He won't be needing it in a cellar."""
    m = Model("hat_flyer", origin=HEAD)
    cy = 1.70
    dome = ell((0, cy + 0.075, 0.030), (0.318, 0.300, 0.322))
    shell = cut(both(dome, U(above(cy + 0.112, (0, -0.34)), F(lambda p: np.maximum(0.070 - p[:, 2], cy - 0.150 - p[:, 1])), k=0.02), k=0.01), ell((0, cy + 0.06, 0.025), (0.284, 0.274, 0.286)))
    m.add(shell, LEATHER, vox=0.0115, tris=1700, tone=tone(0.84, 1.10, cy, cy + 0.34))
    m.add(both(both(dome.grow(0.008), F(lambda p: np.abs(p[:, 0]) - 0.015)), above(cy + 0.155)), DARK, vox=0.0085, tris=420)
    flap = both(ell((0.286, cy - 0.050, 0.010), (0.050, 0.165, 0.110), (0, 0, 8)), F(lambda p: cy - 0.215 - p[:, 1])).sym()
    m.add(flap, LEATHER, vox=0.0100, tris=760, tone=flat(0.92))
    m.add(fur(tor((0.300, cy - 0.050, 0.000), 0.080, 0.028, "x", (0, 0, 8)).sym(), 0.008, 60), TRIM, vox=0.0100, tris=900)
    gy = cy + 0.215
    m.add(cut(both(dome.grow(0.020), F(lambda p: np.abs(p[:, 1] - gy - 0.20 * (p[:, 2] + 0.22)) - 0.022)), dome.grow(-0.004)), DARK, vox=0.0092, tris=620)
    for s in (-1, 1):
        c, rot = (s * 0.098, gy, -0.282), (24, -14 * s, 0)
        m.add(cyl(c, 0.086, 0.030, 0.010, "z", rot), BRASS, vox=0.0080, tris=520)
        m.add(cyl((c[0] * 1.02, c[1] + 0.013, c[2] - 0.026), 0.063, 0.012, 0.006, "z", rot), PANTS, vox=0.0080, tris=260, tone=tone(0.85, 1.35, gy - 0.05, gy + 0.05))
    m.add(cap((-0.030, gy, -0.302), (0.030, gy, -0.302), 0.014), BRASS, vox=0.0068, tris=120)
    m.bake(reach=0.2).save()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    loft_()
    hat_flyer()
    print("LOFT DONE")
