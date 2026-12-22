# The hands who sail with you, and Admiral Crake of the Redsail home fleet (see sdfkit.py).
#   blender -b --python make_crew.py -- --only bex,pike
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp, stripes
from make_beasts import flat, tone
from make_foes import rags
from sdfkit import _n


def brows(m, cy, out=0.105, up=0.108, r=0.017, tilt=0.0, z=-0.270, slot=HAIR):
    m.add(U(*[lock([(s * 0.040, cy + 0.080 - tilt, z + 0.004), (s * out, cy + up, z), (s * (out + 0.070), cy + up - 0.020 + tilt * 0.5, z + 0.046)], [r * 0.75, r, 0.004], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), slot, "head", 0.0074, 340)


# ------------------------------------------------------------------ Bex Thorn
def bex():
    """Gunner. Powder-black hands, a red scarf she won't discuss, half her head shaved."""
    m = Model("bex", body_joints(sh=(0.232, 1.200), elbow=1.005, hand=0.750, wrist_x=0.280, hip=(0.118, 0.71), knee=0.40, neck=1.370,
                                 extra={"tail": ("hips", (0, 0.88, 0.12)), "scarf": ("chest", (0.10, 1.31, 0.10))}))
    rows = [(0.78, 0.220, 0.176, 0.004), (0.88, 0.196, 0.156, 0.0), (1.00, 0.204, 0.158), (1.12, 0.226, 0.170, -0.004), (1.20, 0.226, 0.154, 0.002), (1.270, 0.168, 0.124, 0.010), (1.325, 0.100, 0.090, 0.012)]
    trunk = loft(rows, 0.02, 2.2)
    m.add(trunk, SHIRT, "chest", 0.0125, 700, tone=tone(0.88, 1.04, 0.8, 1.25))
    jerkin = cut(both(trunk.grow(0.020), band(0.845, 1.262), k=0.008), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.030 - 0.10 * sm(0.98, 1.26, p[:, 1]), p[:, 2])), 0.008)
    jerkin = cut(jerkin, ell((0.262, 1.205, 0), (0.085, 0.115, 0.105)).sym(), 0.008)
    m.add(cut(jerkin, trunk.grow(-0.004)), COAT, "chest", 0.0105, 1500, tone=tone(0.84, 1.10, 0.85, 1.25))
    m.add(U(*[cap((x, y, on(trunk.grow(0.020), x, y)[2] - 0.004), (-x, y - 0.022, on(trunk.grow(0.020), -x, y - 0.022)[2] - 0.004), 0.006) for x, y in ((0.048, 1.105), (0.040, 1.045), (0.036, 0.985), (0.034, 0.925))]), TRIM, "chest", 0.0062, 360)
    # Bandolier of paper cartridges, wide belt, powder horn.
    nrm = (-0.66, 1.0, 0.0)
    off = float(np.dot(_n(nrm), (0.0, 1.060, 0)))
    strap = both(both(trunk.grow(0.036), strip(nrm, off, 0.030), k=0.005), band(0.86, 1.31))
    m.add(cut(strap, trunk.grow(0.004)), LEATHER, "chest", 0.0100, 760)
    pk = []
    for t in np.linspace(-0.13, 0.12, 6):
        x, y = t, 1.060 + 0.66 * t
        z = on(trunk.grow(0.036), x, y)[2] - 0.010
        pk.append(cap((x + 0.012, y - 0.020, z), (x - 0.012, y + 0.022, z), 0.0135))
    m.add(U(*pk), WHITE, "chest", 0.0062, 520, tone=lambda p: 0.90 + 0 * p[:, 0])
    m.add(cut(both(trunk.grow(0.024), band(0.792, 0.856), k=0.005), trunk.grow(-0.01)), LEATHER, "hips", 0.0105, 520)
    buckle(m, trunk.grow(0.024), 0.824, 0.046, 0.040)
    m.add(lock([(0.205, 0.800, -0.070), (0.262, 0.745, -0.060), (0.285, 0.670, -0.020), (0.268, 0.605, 0.030)], [0.046, 0.042, 0.028, 0.012], n=16), EXTRA2, "hips", 0.0085, 420, tone=tone(0.75, 1.15, 0.6, 0.8))
    m.add(ell((0.202, 0.806, -0.072), 0.048) | cap((0.268, 0.606, 0.030), (0.262, 0.584, 0.044), 0.014), BRASS, "hips", 0.0078, 260)
    m.add(ell((0, 0.765, 0.0), (0.190, 0.115, 0.150)), PANTS, "hips", 0.016, 240)
    legs(m, 0.118, 0.40, 0.74, 0.120, 0.098, PANTS, 0.014, 0.34)
    boots(m, 0.120, 0.40, 0.96, 0.45, cuff=True, strap=True)
    # Bare arms, one leather bracer, one bandaged forearm, black hands.
    ax = 0.280
    arm = U(ell((0.236, 1.202, 0.0), (0.078, 0.076, 0.076)), cap((0.238, 1.190, 0), (0.262, 1.010, 0), 0.062, 0.052), cap((0.262, 1.010, 0), (ax, 0.850, 0), 0.052, 0.040), k=0.03)
    m.add(arm, SKIN, bend("arm_r", "fore_r", 1.005, 0.05), 0.0115, 620, mirror=True, group="arm")
    m.add(both(arm.grow(0.013), band(0.862, 0.965), k=0.006), LEATHER, "fore_r", 0.0090, 360, group="arm")
    wrap = flip(both(arm.grow(0.009), band(0.855, 0.985), k=0.005).plus(lambda p: -0.0035 * np.sin(p[:, 1] * 180 + p[:, 2] * 40)))
    m.add(wrap, WHITE, "fore_l", 0.0085, 420, group="arm")
    hands(m, (ax, 0.752), right="fist", left="open", s=0.94, slot=DARK)
    m.add(tor((0, 1.325, 0.010), 0.106, 0.036, "y", (6, 0, 0), (1.04, 1.0)).plus(lambda p: -0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 70)), ACCENT, "chest", 0.0100, 560)
    m.ribbon([(0.080, 1.325, 0.080), (0.135, 1.280, 0.165), (0.150, 1.180, 0.225), (0.190, 1.070, 0.270), (0.175, 0.960, 0.300)], [0.026, 0.048, 0.056, 0.060, 0.050], (0.5, 0.4, 1), ACCENT, "scarf", 0.013, 16)
    m.ribbon([(0.050, 1.325, 0.100), (0.080, 1.260, 0.180), (0.070, 1.150, 0.215), (0.090, 1.060, 0.240)], [0.024, 0.040, 0.046, 0.036], (0.2, 0.4, 1), ACCENT, "scarf", 0.013, 13, tone=flat(0.84))
    # Head: shaved one side, swept over the other.
    cy = 1.640
    add_head(m, head_shape(cy, w=0.965, jaw=0.96, chin=1.02, cheek=1.0, nose=0.90, nose_up=0.004, neck=(1.30, 0.074)), cy)
    C, R = scalp(cy, 0.965)
    dome = ell(C, R)
    m.add(both(both(dome.grow(0.006), above(cy + 0.030, (0, -0.90)), k=0.015), F(lambda p: -p[:, 0] - 0.0)), HAIR, "head", 0.0115, 460, tone=flat(0.72))
    m.add(both(both(dome.grow(0.018), above(cy + 0.020, (0, -0.95)), k=0.02), F(lambda p: p[:, 0] - 0.05)), HAIR, "head", 0.0120, 460, tone=flat(0.78))
    S = lambda *r_, r, flat=0.55: strand(C, R, r_, r, flat)
    sw = [S((30 - k * 6, 60 - k * 1, 1.02), (-6 - k * 14, 58 - k * 3, 1.22), (-42 - k * 16, 34 - k * 4, 1.28), (-60 - k * 16, 2 - k * 7, 1.20), r=[0.034, 0.070, 0.056, 0.004]) for k in range(6)]
    sw += [S((-150 + k * 22, 40, 1.02), (-146 + k * 22, 12, 1.16), (-142 + k * 20, -22, 1.12), r=[0.040, 0.056, 0.006]) for k in range(3)]
    m.add(U(*sw, k=0.006), HAIR, "head", 0.0100, 2000, tone=clumps(sw, 0.10, 4, 1.02), crease=50)
    m.add(both(both(dome.grow(0.009), F(lambda p: np.minimum(np.abs(p[:, 1] - cy - 0.115 - 0.25 * p[:, 2]) - 0.0065, np.abs(p[:, 1] - cy - 0.155 - 0.25 * p[:, 2]) - 0.0065))), F(lambda p: 0.20 - p[:, 0])) & F(lambda p: np.abs(p[:, 2] - 0.03) - 0.10), SKIN, "head", 0.0065, 220)
    brows(m, cy, r=0.016, tilt=0.010)
    m.add(U(tor((0.276, cy - 0.070, 0.012), 0.017, 0.0055, "x"), tor((0.283, cy - 0.020, 0.024), 0.013, 0.0045, "x"), tor((0.286, cy + 0.018, 0.022), 0.012, 0.0045, "x")), BRASS, "head", 0.0050, 360)
    m.bake().save()


# ------------------------------------------------------------------ Dunmore Pike
def pike():
    """Lookout. Two metres of nerves in a striped jersey, with a telescope to match."""
    m = Model("pike", body_joints(sh=(0.232, 1.420), elbow=1.175, hand=0.880, wrist_x=0.288, hip=(0.102, 0.90), knee=0.49, neck=1.580, chest=1.10, hips=0.94,
                                  extra={"tail": ("hips", (0, 1.00, 0.12)), "beard": ("head", (0, 1.80, -0.24)), "knot": ("head", (0.02, 2.13, 0.10))}))
    rows = [(0.84, 0.206, 0.168, 0.010), (0.96, 0.196, 0.156, 0.006), (1.10, 0.196, 0.152, 0.002), (1.26, 0.216, 0.158, 0.0), (1.40, 0.226, 0.150, 0.008), (1.48, 0.176, 0.124, 0.016), (1.545, 0.100, 0.090, 0.020)]
    trunk = loft(rows, 0.02, 2.2)
    w = lambda p: (lambda t: {"chest": t, "hips": 1 - t})(sm(0.98, 1.12, p[:, 1]))
    m.add(trunk, SHIRT, w, 0.0128, 900, tone=tone(0.88, 1.04, 0.85, 1.4))
    m.add(both(both(trunk.grow(0.0035), stripes(0.86, 0.082, 0.46)), band(0.87, 1.47)), COAT, w, 0.0088, 1600)
    m.add(both(trunk.grow(0.012), band(0.835, 0.895), k=0.006).plus(lambda p: -0.004 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 34)), COAT, "hips", 0.0095, 620, tone=flat(0.88))
    m.add(tor((0, 1.540, 0.018), 0.092, 0.030, "y", (8, 0, 0)).plus(lambda p: -0.004 * np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.018) * 26)), COAT, "chest", 0.0088, 560)
    m.add(ell((0, 0.90, 0), (0.172, 0.115, 0.140)), PANTS, "hips", 0.015, 240)
    legs(m, 0.102, 0.49, 0.90, 0.098, 0.078, PANTS, 0.010, 0.30)
    m.add(rev((0.102, 0, 0), [(0.066, 0.285), (0.092, 0.282), (0.096, 0.350), (0.068, 0.354)], 0.005), PANTS, "shin_r", 0.0090, 260, mirror=True, tone=flat(1.16))
    m.add(cap((0.102, 0.30, 0.004), (0.102, 0.13, 0.010), 0.050, 0.046), SKIN, "shin_r", 0.0105, 220, mirror=True)
    m.add(both(U(ell((0.106, 0.060, -0.075), (0.070, 0.060, 0.155)), cap((0.102, 0.150, 0.012), (0.102, 0.07, 0.012), 0.058, 0.066), k=0.03), above(0.0)), BOOT, "shin_r", 0.0110, 420, mirror=True)
    # Sleeves he never grew into.
    ax = 0.288
    arms(m, (0.232, 1.420), (0.262, 1.175), (ax, 0.945), (0.076, 0.064, 0.072), SHIRT, 520, 0.008)
    f = U(cap((0.232, 1.420, 0), (0.262, 1.187, 0), 0.076, 0.064), cap((0.262, 1.187, 0), (ax, 0.945, 0), 0.064, 0.072), k=0.03)
    m.add(both(both(f.grow(0.0035), stripes(0.945, 0.082, 0.46)), above(0.93)), COAT, bend("arm_r", "fore_r", 1.175, 0.05), 0.0085, 1000, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.050, 0.922), (0.082, 0.918), (0.084, 0.972), (0.052, 0.976)], 0.006), COAT, "fore_r", 0.0085, 300, mirror=True, group="arm", tone=flat(1.12))
    hands(m, (ax, 0.880), right="loose", left="open", s=1.02)
    # Telescope across his back on a cord.
    a, b = np.array((-0.225, 0.985, 0.215)), np.array((0.205, 1.560, 0.200))
    at = lambda t: tuple(a + (b - a) * t)
    m.add(U(cap(at(0.0), at(0.40), 0.044), cap(at(0.40), at(0.72), 0.036), cap(at(0.72), at(1.0), 0.029)), BRASS, "chest", 0.0088, 760, tone=lambda p: 0.92 + 0.12 * np.sign(np.sin((p[:, 1] - 0.98) * 34)))
    m.add(U(*[both(cap(at(t - 0.02), at(t + 0.02), r), F(lambda p: -1 + 0 * p[:, 0])) for t, r in ((0.02, 0.054), (0.40, 0.050), (0.72, 0.042), (0.97, 0.038))]), LEATHER, "chest", 0.0085, 760)
    m.add(both(both(trunk.grow(0.014), strip((0.72, -0.62, 0.0), float(np.dot(_n((0.72, -0.62, 0)), (0.0, 1.20, 0))), 0.014), k=0.004), band(0.98, 1.50)) - trunk.grow(-0.004), LEATHER, "chest", 0.0088, 560)
    # A long, worried face behind a very long moustache.
    cy = 1.860
    add_head(m, head_shape(cy, w=0.90, jaw=0.90, chin=0.96, cheek=0.84, nose=1.50, nose_w=0.84, nose_up=-0.006, neck=(1.50, 0.074), long=1.10), cy, lo=1.49)
    C, R = scalp(cy, 0.92)
    dome = ell(C, R)
    m.add(both(dome.grow(0.016), above(cy + 0.02, (0, -0.95)), k=0.02), HAIR, "head", 0.0120, 460, tone=flat(0.80))
    S = lambda *r_, r, flat=0.55: strand(C, R, r_, r, flat)
    tuft = [S((s * a_, 8, 1.03), (s * (a_ + 6), -10, 1.16), (s * (a_ + 16), -30, 1.24), r=[0.034, 0.046, 0.005]) for s in (-1, 1) for a_ in (78, 104, 132, 160)]
    m.add(U(*tuft, k=0.005), HAIR, "head", 0.0095, 900, tone=clumps(tuft, 0.12, 3, 1.0), crease=50)
    sway = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.9 * sm(cy - 0.10, cy - 0.26, p[:, 1]))
    tash = [lock([(s * 0.006, cy - 0.076, -0.310), (s * 0.072, cy - 0.092, -0.322), (s * 0.130, cy - 0.170, -0.292), (s * 0.150, cy - 0.285, -0.262), (s * 0.128, cy - 0.390, -0.250)], [0.020, 0.036, 0.034, 0.024, 0.004], 0.75, (0, 0.2, -1), 20) for s in (-1, 1)]
    m.add(U(*tash, k=0.004), HAIR, sway, 0.0088, 1000, tone=clumps(tash, 0.04, 2, 1.06), crease=50)
    m.add(U(*[lock([(s * 0.036, cy + 0.112, -0.258), (s * 0.096, cy + 0.104, -0.266), (s * 0.166, cy + 0.066, -0.222)], [0.012, 0.018, 0.004], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0072, 340)
    beanie = both(dome.grow(0.040), above(cy + 0.095, (0, -0.35)), k=0.02).plus(lambda p: -0.006 * np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.025) * 22))
    m.add(U(beanie, ell((0.0, cy + 0.32, 0.07), (0.12, 0.09, 0.12)), k=0.08), TOP, "head", 0.0112, 1200, tone=tone(0.88, 1.08, cy + 0.1, cy + 0.35))
    m.add(both(both(dome.grow(0.054), band(cy + 0.085, cy + 0.150, (0, -0.35)), k=0.008), dome.grow(0.02).plus(lambda p: -9 + 0 * p[:, 0]) if False else F(lambda p: -1 + 0 * p[:, 0])).plus(lambda p: -0.006 * np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.025) * 30)) - dome.grow(0.01), TOP, "head", 0.0100, 760, tone=flat(0.80))
    m.add(ell((0.02, cy + 0.405, 0.09), 0.058).plus(lambda p: -0.012 * np.sin(p[:, 0] * 95) * np.sin(p[:, 1] * 95) * np.sin(p[:, 2] * 95)), WHITE, "knot", 0.0085, 420)
    m.bake().save()


# ------------------------------------------------------------------ Mags Underhill
def mags():
    """Bosun. Sixty-one, five foot nothing, a voice that carries to the horizon."""
    m = Model("mags", body_joints(sh=(0.272, 0.985), elbow=0.800, hand=0.575, wrist_x=0.325, hip=(0.122, 0.50), knee=0.28, neck=1.120, chest=0.74, hips=0.56,
                                  extra={"tail": ("hips", (0, 0.62, 0.15)), "whistle": ("chest", (0.02, 0.88, -0.24))}))
    fold = lambda a, y: 0.014 * sm(0.62, 0.32, y) * np.cos(a * 8)
    rows = [(0.32, 0.322, 0.288, 0.030), (0.44, 0.306, 0.270, 0.018), (0.56, 0.286, 0.246, 0.002), (0.70, 0.288, 0.246, -0.012), (0.84, 0.292, 0.240, -0.010), (0.96, 0.266, 0.192, 0.0), (1.04, 0.194, 0.146, 0.010), (1.090, 0.110, 0.102, 0.014)]
    solid = loft(rows, 0.02, 2.15, fold)
    gap = lambda y: 0.030 + 0.085 * sm(0.70, 1.02, y) + 0.10 * sm(0.58, 0.32, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    skirt = coat_skin(0.42, 0.55, 0.62, 0.34, (0.60, 0.74))
    m.add(cut(solid.shell(0.030), opening, 0.010), COAT, skirt, 0.0128, 1900, tone=tone(0.82, 1.06, 0.3, 0.95))
    m.add(both(cut(solid.grow(0.007).shell(0.042), opening, 0.006), F(lambda p: np.minimum(np.abs(p[:, 1] - 0.345) - 0.020, np.maximum(np.abs(np.abs(p[:, 0]) - gap(p[:, 1]) - 0.018) - 0.016, p[:, 2])))), TRIM, skirt, 0.0100, 1300)
    m.add(both(cut(solid.grow(-0.022).shell(0.020), opening, 0.006), below(0.60)), DARK, skirt, 0.0130, 360)
    buttons(m, solid.grow(0.004), [(s * (gap(y) + 0.050), y) for s in (-1, 1) for y in (0.88, 0.79, 0.70)], 0.020)
    inner = loft([(0.50, 0.246, 0.222, -0.010), (0.70, 0.258, 0.232, -0.016), (0.84, 0.262, 0.226, -0.014), (0.96, 0.226, 0.172, -0.004), (1.05, 0.120, 0.112, 0.010)], 0.02, 2.1)
    m.add(inner, SHIRT, "chest", 0.0135, 560)
    m.add(both(both(inner.grow(0.004), stripes(0.52, 0.066, 0.46)), front(0.0)), EXTRA, "chest", 0.0088, 900)
    m.add(cut(both(inner.grow(0.022), band(0.545, 0.605), k=0.006), inner.grow(-0.01)), LEATHER, "hips", 0.0105, 420)
    buckle(m, inner.grow(0.022), 0.575, 0.050, 0.042)
    # Bosun's whistle on a chain.
    m.add(U(*[lock([(s * 0.095, 1.045, -0.090), (s * 0.070, 0.960, -0.205), (0.018, 0.885, -0.248)], [0.0048] * 3, n=14) for s in (-1, 1)]), BRASS, "chest", 0.0052, 360)
    m.add(U(cap((0.018, 0.880, -0.252), (0.018, 0.815, -0.262), 0.0105, 0.0085), ell((0.018, 0.800, -0.264), 0.020)), STEEL, "whistle", 0.0062, 220)
    legs(m, 0.122, 0.28, 0.52, 0.128, 0.112, PANTS, 0.010, 0.24)
    boots(m, 0.126, 0.28, 0.92, 0.270, cuff=True, strap=False)
    # Sleeves shoved up past the elbow, forearms like belaying pins, an anchor on each.
    ax = 0.325
    up = cap((0.272, 0.985, 0), (0.302, 0.800, 0), 0.094, 0.082)
    m.add(up.plus(lambda p: -0.006 * np.sin(p[:, 1] * 80 + p[:, 2] * 20)), COAT, "arm_r", 0.0118, 460, mirror=True, group="arm")
    m.add(rev((0.302, 0.800, 0), [(0.060, -0.030), (0.100, -0.034), (0.106, 0.026), (0.064, 0.030)], 0.008, (0, 0, 8)), COAT, "arm_r", 0.0095, 300, mirror=True, group="arm", tone=flat(1.16))
    fo = U(cap((0.302, 0.800, 0), (ax, 0.655, 0), 0.072, 0.050), ell((0.310, 0.748, -0.004), (0.078, 0.070, 0.076)), k=0.03)
    m.add(fo, SKIN, bend("arm_r", "fore_r", 0.800, 0.04), 0.0112, 420, mirror=True, group="arm")
    anchor = U(cap((0.9, 0.775, 0), (0.9, 0.715, 0), 0.0065), cap((0.9, 0.760, -0.020), (0.9, 0.760, 0.020), 0.0055), lock([(0.9, 0.735, -0.032), (0.9, 0.714, -0.018), (0.9, 0.710, 0), (0.9, 0.714, 0.018), (0.9, 0.735, 0.032)], [0.005, 0.0065, 0.0065, 0.0065, 0.005], n=12))
    m.add(both(both(fo.grow(0.003), F(lambda p: anchor(np.stack((np.full(len(p), 0.9), p[:, 1], p[:, 2]), 1)))), F(lambda p: 0.31 - p[:, 0])), EXTRA, "fore_r", 0.0055, 360, mirror=True, group="arm")
    hands(m, (ax, 0.575), right="fist", left="loose", s=1.08)
    # A face like a good loaf, and hair that has seen weather.
    cy = 1.390
    add_head(m, head_shape(cy, w=1.04, jaw=1.10, chin=0.96, cheek=1.24, nose=1.00, nose_w=1.24, nose_up=0.004, neck=(1.05, 0.092)), cy, lo=1.05)
    C, R = scalp(cy, 1.04)
    dome = ell(C, R)
    m.add(both(dome.grow(0.018), above(cy + 0.02, (0, -0.95)), k=0.02), HAIR, "head", 0.0125, 520, tone=flat(0.78))
    curls = []
    for k in range(54):
        a = k * 137.5 % 360 - 180
        el = 62 - 82 * ((k * 0.7549 + 0.13) % 1)
        if el < 34 and abs(a) < 64:
            continue
        d = np.array([math.sin(math.radians(a)) * math.cos(math.radians(el)), math.sin(math.radians(el)), -math.cos(math.radians(a)) * math.cos(math.radians(el))])
        c = np.array(C) + d * np.array(R) * 1.08
        curls.append(ell(tuple(c), 0.066 + 0.016 * math.sin(k * 5)).plus(lambda p, c=c: -0.010 * np.sin(np.arctan2(p[:, 1] - c[1], p[:, 0] - c[0]) * 3 + np.hypot(p[:, 0] - c[0], p[:, 1] - c[1]) * 120)))
    m.add(U(*curls, k=0.012), HAIR, "head", 0.0108, 2600, tone=clumps(curls, 0.13, 5, 1.0), crease=50)
    bun = ell((0, cy + 0.385, 0.090), (0.130, 0.105, 0.125)).plus(lambda p: -0.012 * np.sin(np.arctan2(p[:, 0], p[:, 2] - 0.09) * 3 + (p[:, 1] - cy) * 60))
    m.add(bun, HAIR, "head", 0.0108, 620, tone=flat(1.08), crease=50)
    m.add(cap((-0.215, cy + 0.335, 0.075), (0.215, cy + 0.445, 0.105), 0.017, 0.004), STEEL, "head", 0.0075, 220)
    m.add(ell((-0.222, cy + 0.333, 0.074), 0.024), LEATHER, "head", 0.0075, 120)
    brows(m, cy, 0.108, 0.112, 0.019, -0.030, -0.276)
    m.add(tor((0.300, cy - 0.080, 0.012), 0.030, 0.0075, "x"), BRASS, "head", 0.0062, 200, mirror=True)
    m.bake().save()


# ------------------------------------------------------------------ Pudding
def pudding():
    """Cook. The size of a door, gentle as one that's been left open for you."""
    m = Model("pudding", body_joints(sh=(0.420, 1.390), elbow=1.115, hand=0.810, wrist_x=0.515, hip=(0.165, 0.70), knee=0.38, neck=1.545, chest=1.02, hips=0.78,
                                     extra={"tail": ("hips", (0, 0.86, 0.26)), "ladle": ("hips", (0.36, 0.86, 0.02))}))
    rows = [(0.62, 0.385, 0.360, 0.0), (0.76, 0.412, 0.402, -0.020), (0.92, 0.428, 0.426, -0.034), (1.08, 0.424, 0.396, -0.026), (1.24, 0.420, 0.332, -0.008), (1.37, 0.388, 0.254, 0.008), (1.47, 0.268, 0.186, 0.016), (1.535, 0.150, 0.134, 0.018)]
    trunk = loft(rows, 0.03, 2.15)
    w = lambda p: (lambda t: {"chest": t, "hips": 1 - t})(sm(0.90, 1.08, p[:, 1]))
    m.add(trunk, SHIRT, w, 0.0165, 1500, tone=tone(0.86, 1.05, 0.65, 1.4))
    m.add(both(both(trunk.grow(0.0045), stripes(0.64, 0.115, 0.42)), band(0.66, 1.50)), COAT, w, 0.0110, 2000)
    bib = outline([(-0.36, 0.40), (0.36, 0.40), (0.400, 0.96), (0.235, 1.03), (0.205, 1.365), (-0.205, 1.365), (-0.235, 1.03), (-0.400, 0.96)])
    lower = loft([(0.38, 0.372, 0.360, -0.020)] + [(y, a + 0.040, b + 0.040, c) for y, a, b, c in rows], 0.02, 2.15, lambda a, y: 0.014 * sm(0.72, 0.4, y) * np.cos(a * 11))
    skirt = coat_skin(0.5, 0.0, 0.74, 0.44, (0.76, 0.90))
    m.add(both(both(lower.shell(0.022), bib, k=0.008), front(0.02)), TOP, skirt, 0.0135, 1700, tone=tone(0.84, 1.06, 0.4, 1.3))
    st = [ell((x, y, on(lower, x, y)[2] - 0.001), (r, r * 0.8, 0.007)) for x, y, r in ((-0.13, 0.86, 0.040), (0.10, 0.74, 0.030), (0.20, 0.98, 0.024), (-0.06, 1.14, 0.020), (-0.21, 0.66, 0.026))]
    m.add(U(*st), EXTRA2, skirt, 0.0085, 420)
    m.add(cut(both(lower.grow(0.010), band(0.905, 0.945), k=0.005), lower.grow(-0.036)), TOP, "hips", 0.0115, 620, tone=flat(0.88))
    m.add(U(*[lock([(s * 0.185, 1.355, -0.262), (s * 0.235, 1.470, -0.130), (s * 0.160, 1.520, 0.05), (s * 0.05, 1.36, 0.27)], [0.026] * 4, 0.45, (0, 0.7, -0.7), 14) for s in (-1, 1)]), TOP, "chest", 0.0115, 460, tone=flat(0.90))
    m.add(both(both(lower.grow(0.014).shell(0.022), outline([(-0.17, 0.60), (0.17, 0.60), (0.18, 0.78), (-0.18, 0.78)]), k=0.006), front(0.0)), TOP, skirt, 0.0110, 420, tone=flat(0.84), crease=30)
    m.add(U(cap((0.400, 0.965, 0.0), (0.385, 0.640, 0.04), 0.013), ell((0.383, 0.600, 0.045), (0.052, 0.046, 0.052))), STEEL, "ladle", 0.0090, 420)
    m.add(ell((0, 0.68, 0.0), (0.335, 0.170, 0.300)), PANTS, "hips", 0.0180, 320)
    legs(m, 0.165, 0.38, 0.70, 0.190, 0.158, PANTS, 0.012, 0.30)
    boots(m, 0.170, 0.38, 1.24, 0.34, cuff=False, strap=False)
    ax = 0.515
    arm = U(ell((0.420, 1.385, 0.0), (0.140, 0.132, 0.140)), cap((0.424, 1.360, 0), (0.480, 1.120, 0), 0.126, 0.108), cap((0.480, 1.120, 0), (ax, 0.935, 0), 0.108, 0.074), k=0.06)
    m.add(arm, SKIN, bend("arm_r", "fore_r", 1.115, 0.06), 0.0145, 760, mirror=True, group="arm")
    m.add(both(arm.grow(0.016), above(1.175), k=0.012).plus(lambda p: -0.006 * np.sin(p[:, 1] * 70 + p[:, 2] * 18)), SHIRT, "arm_r", 0.0130, 560, mirror=True, group="arm")
    m.add(both(arm.grow(0.030), band(1.150, 1.205), k=0.012), SHIRT, "arm_r", 0.0110, 360, mirror=True, group="arm", tone=flat(1.10))
    hands(m, (ax, 0.812), right="fist", left="open", s=1.36)
    # Small kind features in the middle of a great deal of face.
    cy = 1.830
    add_head(m, head_shape(cy, w=1.12, jaw=1.24, chin=1.22, cheek=1.34, nose=0.86, nose_w=1.30, nose_up=0.004, neck=(1.47, 0.136)), cy, lo=1.47)
    m.add(ell((0, cy - 0.250, -0.120), (0.185, 0.075, 0.130)), SKIN, "head", 0.0130, 320, tone=flat(0.97))
    C, R = scalp(cy, 1.12)
    dome = ell(C, R)
    m.add(both(dome.grow(0.030), above(cy + 0.110, (0, -0.42)), k=0.012).plus(lambda p: -0.004 * np.sin(p[:, 2] * 60 + p[:, 1] * 40)), ACCENT, "head", 0.0122, 900, tone=tone(0.86, 1.08, cy, cy + 0.34))
    m.add(both(both(dome.grow(0.040), band(cy + 0.108, cy + 0.150, (0, -0.42))), F(lambda p: -1 + 0 * p[:, 0])) - dome.grow(0.01), WHITE, "head", 0.0105, 560)
    m.add(ell((0.05, cy + 0.02, 0.335), (0.055, 0.042, 0.036)), ACCENT, "head", 0.0100, 180)
    m.add(U(lock([(0.05, cy + 0.02, 0.35), (0.12, cy - 0.06, 0.385), (0.13, cy - 0.16, 0.375)], [0.018, 0.046, 0.012], 0.35, (0.3, 0.3, 1), 9), lock([(0.04, cy + 0.02, 0.35), (-0.02, cy - 0.07, 0.380), (-0.04, cy - 0.15, 0.370)], [0.018, 0.042, 0.012], 0.35, (-0.2, 0.3, 1), 9)), ACCENT, "head", 0.0100, 420)
    brows(m, cy, 0.112, 0.112, 0.018, -0.046, -0.272)
    m.add(U(*[lock([(s * 0.004, cy - 0.086, -0.302), (s * 0.055, cy - 0.080, -0.306), (s * 0.110, cy - 0.100, -0.284)], [0.012, 0.022, 0.004], 0.8, (0, 0.2, -1), 10) for s in (-1, 1)], k=0.003), HAIR, "head", 0.0080, 360)
    m.bake().save()


# ------------------------------------------------------------------ Ines Quayle
def ines():
    """Surgeon and diver. Steady hands, copper collar, looks at the water a second too long."""
    m = Model("ines", body_joints(sh=(0.226, 1.245), elbow=1.040, hand=0.778, wrist_x=0.272, hip=(0.112, 0.75), knee=0.42, neck=1.420, chest=0.97, hips=0.80,
                                  extra={"tail": ("hips", (0, 0.92, 0.12)), "braid": ("head", (0, 1.62, 0.27))}))
    fold = lambda a, y: 0.018 * sm(0.86, 0.45, y) * np.cos(a * 7 + 0.6)
    rows = [(0.46, 0.300, 0.272, 0.040), (0.62, 0.272, 0.240, 0.028), (0.78, 0.232, 0.194, 0.012), (0.92, 0.196, 0.154, 0.002), (1.05, 0.204, 0.158, 0.0), (1.17, 0.226, 0.164, 0.0), (1.245, 0.220, 0.148, 0.004), (1.315, 0.164, 0.122, 0.010), (1.365, 0.102, 0.092, 0.014)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: np.where(y > 0.92, 0.014 + 0.050 * sm(1.05, 1.32, y), 0.014 + 0.13 * sm(0.90, 0.46, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0] + 0.03) - gap(p[:, 1]), p[:, 2]))
    skirt = coat_skin(0.6, 0.6, 0.90, 0.52, (0.84, 0.98))
    m.add(cut(solid.shell(0.028), opening, 0.010), COAT, skirt, 0.0125, 2100, tone=tone(0.82, 1.06, 0.45, 1.2))
    m.add(both(cut(solid.grow(0.006).shell(0.038), opening, 0.006), band(0.480, 0.512), k=0.003), TRIM, skirt, 0.0100, 520)
    m.add(both(cut(solid.grow(-0.020).shell(0.018), opening, 0.006), below(0.88)), DARK, skirt, 0.0125, 380)
    m.add(loft([(0.84, 0.178, 0.140), (1.00, 0.184, 0.144), (1.16, 0.200, 0.146), (1.26, 0.18, 0.126, 0.006), (1.35, 0.100, 0.088, 0.012)], 0.02, 2.2), SHIRT, "chest", 0.0135, 360)
    buttons(m, solid.grow(0.004), [(0.055, y) for y in (1.19, 1.11, 1.03, 0.95)], 0.0165)
    m.add(cut(both(solid.grow(0.020), band(0.868, 0.918), k=0.005), solid.grow(-0.01)), LEATHER, "hips", 0.0105, 520)
    buckle(m, solid.grow(0.020), 0.893, 0.042, 0.036)
    bag = box((-0.262, 0.780, 0.030), (0.052, 0.092, 0.100), 0.030, (0, 0, -6))
    m.add(bag, LEATHER, "hips", 0.0110, 420, tone=flat(1.10))
    m.add(both(bag.grow(0.009), above(0.775, (-0.10, 0)), k=0.006), BOOT, "hips", 0.0100, 320, tone=flat(1.2))
    m.add(U(box((-0.322, 0.800, 0.030), (0.006, 0.030, 0.010), 0.003, (0, 0, -6)), box((-0.322, 0.800, 0.030), (0.006, 0.010, 0.030), 0.003, (0, 0, -6))), WHITE, "hips", 0.0058, 160)
    # The copper collar from her diving dress, worn like other people wear pearls.
    coll = rev((0, 0, 0.010), [(0.108, 1.330), (0.186, 1.296), (0.206, 1.312), (0.196, 1.338), (0.150, 1.368), (0.140, 1.396), (0.118, 1.396)], 0.006)
    m.add(coll, BRASS, "chest", 0.0088, 1000, tone=tone(0.86, 1.10, 1.29, 1.40))
    m.add(U(*[ell((math.sin(a) * 0.186, 1.330, 0.010 - math.cos(a) * 0.186), 0.0135) for a in np.linspace(0, math.tau, 13)[:-1]]), STEEL, "chest", 0.0060, 560)
    m.add(ell((0, 0.80, 0.0), (0.176, 0.115, 0.142)), PANTS, "hips", 0.015, 220)
    legs(m, 0.112, 0.42, 0.78, 0.108, 0.088, PANTS, 0.010, 0.34)
    boots(m, 0.114, 0.42, 0.93, 0.46, cuff=False, strap=True)
    ax = 0.272
    arms(m, (0.226, 1.245), (0.252, 1.040), (ax, 0.905), (0.080, 0.066, 0.066), COAT, 520, 0.007)
    m.add(rev((ax, 0, 0), [(0.050, 0.872), (0.078, 0.866), (0.086, 0.940), (0.076, 0.948), (0.054, 0.940)], 0.005), TRIM, "fore_r", 0.0088, 320, mirror=True, group="arm")
    hands(m, (ax, 0.780), right="loose", left="open", s=0.92)
    cy = 1.690
    add_head(m, head_shape(cy, w=0.955, jaw=0.92, chin=0.98, cheek=0.96, nose=0.92, nose_up=0.002, neck=(1.35, 0.072)), cy, lo=1.34)
    spectacles(m, cy, 0.104, 0.058, 0.0068, -0.288, BRASS, -0.006, 860)
    C, R = scalp(cy, 0.955)
    dome = ell(C, R)
    m.add(both(dome.grow(0.018), above(cy + 0.02, (0, -0.95)), k=0.02), HAIR, "head", 0.0122, 520, tone=flat(0.78))
    S = lambda *r_, r, flat=0.55: strand(C, R, r_, r, flat)
    back = [S((s * a, 58 - a * 0.30, 1.03), (s * (a + 34), 40 - a * 0.22, 1.12), (s * min(a + 78, 176), 8 - a * 0.08, 1.12), (178, -14, 1.10), r=[0.022, 0.060, 0.058, 0.036]) for s in (-1, 1) for a in (8, 34, 60, 86, 112, 138)]
    m.add(U(*back, k=0.006), HAIR, "head", 0.0100, 1900, tone=clumps(back, 0.09, 5, 1.0), crease=50)
    sway = lambda p: (lambda t: {"braid": t, "head": 1 - t})(0.92 * sm(1.60, 1.44, p[:, 1]))
    br = braid([(0, 1.620, 0.300), (0.02, 1.470, 0.330), (0.05, 1.290, 0.290), (0.04, 1.110, 0.285), (0.06, 0.960, 0.300)], 0.066, 12, (1, 0, 0), 0.70)
    m.add(U(*br, k=0.006), HAIR, sway, 0.0098, 1000, tone=clumps(br, 0.10, 3, 1.05), crease=50)
    m.add(tor((0.058, 0.945, 0.300), 0.034, 0.013, "y"), ACCENT, "braid", 0.0070, 220)
    m.add(lock([(0.058, 0.935, 0.300), (0.066, 0.880, 0.304), (0.060, 0.820, 0.300)], [0.026, 0.034, 0.004], n=8), HAIR, "braid", 0.0085, 180)
    brows(m, cy, 0.098, 0.116, 0.012, -0.022)
    m.bake().save()


# ------------------------------------------------------------------ Admiral Crake
def crake():
    """Isaura Crake: white coat, not a thread loose, a sword she keeps for paperwork."""
    m = Model("crake", body_joints(sh=(0.258, 1.330), elbow=1.110, hand=0.828, wrist_x=0.300, hip=(0.118, 0.81), knee=0.45, neck=1.510, chest=1.04, hips=0.86,
                                   extra={"tail": ("hips", (0, 0.96, 0.12)), "knot": ("head", (0, 1.70, 0.28)), "cape": ("chest", (-0.20, 1.40, 0.08))}))
    fold = lambda a, y: 0.020 * sm(0.92, 0.40, y) * np.cos(a * 6 + 0.3)
    rows = [(0.34, 0.352, 0.330, 0.060), (0.54, 0.312, 0.284, 0.042), (0.76, 0.260, 0.222, 0.018), (0.94, 0.210, 0.166, 0.002), (1.08, 0.220, 0.170, 0.0), (1.22, 0.250, 0.180, 0.0), (1.325, 0.252, 0.164, 0.004), (1.400, 0.190, 0.136, 0.012), (1.460, 0.108, 0.098, 0.016)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: 0.004 + 0.21 * sm(0.94, 0.34, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.05 * sm(0.86, 0.4, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.86)))
    skirt = coat_skin(0.60, 0.64, 0.94, 0.48, (0.90, 1.04))
    m.add(cut(cut(solid.shell(0.030), opening, 0.008), vent, 0.008), COAT, skirt, 0.0135, 2500, tone=tone(0.84, 1.05, 0.35, 1.3))
    edge = cut(cut(solid.grow(0.008).shell(0.044), opening, 0.005), vent, 0.005)
    m.add(both(edge, F(lambda p: np.minimum(np.abs(p[:, 1] - 0.375) - 0.018, np.maximum(np.maximum(np.abs(np.abs(p[:, 0]) - gap(p[:, 1]) - 0.018) - 0.016, p[:, 2]), p[:, 1] - 0.95)))), TRIM, skirt, 0.0108, 1300)
    m.add(both(cut(cut(solid.grow(-0.024).shell(0.020), opening, 0.006), vent, 0.006), below(0.92)), ACCENT, skirt, 0.0135, 620)
    # Double-breasted front: red facings, two rows of gold.
    face_ = both(both(solid.grow(0.021), outline([(-0.115, 1.000), (0.115, 1.000), (0.175, 1.330), (0.085, 1.400), (-0.085, 1.400), (-0.175, 1.330)]), k=0.004), front(-0.02))
    m.add(cut(face_, solid.grow(-0.01)), ACCENT, "chest", 0.0095, 760, crease=30)
    buttons(m, solid.grow(0.023), [(s * (0.078 + 0.055 * k / 4), 1.045 + 0.072 * k) for s in (-1, 1) for k in range(5)], 0.0165)
    m.add(U(*[lock([(-(0.078 + 0.055 * k / 4), 1.045 + 0.072 * k, on(solid.grow(0.024), -(0.078 + 0.055 * k / 4), 1.045 + 0.072 * k)[2] - 0.004), (0, 1.032 + 0.072 * k, on(solid.grow(0.024), 0, 1.032 + 0.072 * k)[2] - 0.006), ((0.078 + 0.055 * k / 4), 1.045 + 0.072 * k, on(solid.grow(0.024), 0.078 + 0.055 * k / 4, 1.045 + 0.072 * k)[2] - 0.004)], [0.0058] * 3, n=12) for k in range(5)]), BRASS, "chest", 0.0058, 760)
    st = star((-0.150, 1.205, on(solid.grow(0.013), -0.150, 1.205)[2] - 0.006), 0.036, 0.007, 8, 0.45, 0, (0, 22, 0))
    m.add(st, BRASS, "chest", 0.0055, 300)
    sash = both(both(solid.grow(0.030), strip((0.60, 1.0, 0.0), float(np.dot(_n((0.60, 1.0, 0)), (0.0, 1.165, 0))), 0.036), k=0.005), band(0.95, 1.40))
    m.add(cut(sash, solid.grow(-0.01)), EXTRA, "chest", 0.0105, 760)
    m.add(cut(both(solid.grow(0.026), band(0.905, 0.962), k=0.005), solid.grow(-0.01)), WHITE, "hips", 0.0105, 560)
    buckle(m, solid.grow(0.026), 0.933, 0.048, 0.042)
    col = loft([(1.405, 0.150, 0.124, 0.014), (1.470, 0.128, 0.116, 0.018), (1.540, 0.136, 0.126, 0.024)], 0.004, 2.0)
    m.add(cut(col.shell(0.026), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.030, p[:, 2])), 0.006), ACCENT, "chest", 0.0098, 460)
    m.add(both(cut(col.grow(0.005).shell(0.036), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.026, p[:, 2])), 0.006), above(1.518)), BRASS, "chest", 0.0085, 420)
    # Epaulettes, and a half-cape off one shoulder.
    sh = lambda p: {"chest": 0.5 + 0 * p[:, 0], "arm_r": 0.5 + 0 * p[:, 0]}
    m.add(ell((0.268, 1.408, 0.0), (0.112, 0.034, 0.096), (0, 0, -12)), BRASS, sh, 0.0092, 320, mirror=True)
    fr = rev((0.298, 1.380, 0.0), [(0.066, -0.072), (0.098, -0.076), (0.094, 0.006), (0.068, 0.006)], 0.004, (0, 0, -14))
    m.add(ripple(fr, (0.298, 0, 0), 24, 0.0042), BRASS, sh, 0.0074, 1000, mirror=True, tone=flat(0.88))
    cp = [(-0.095, 1.420, 0.130), (-0.215, 1.300, 0.215), (-0.265, 1.080, 0.290), (-0.305, 0.840, 0.345), (-0.335, 0.620, 0.380)]
    m.ribbon(cp, [0.075, 0.150, 0.185, 0.205, 0.200], (-0.55, 0.12, 1), ACCENT, "cape", 0.016, 18, tone=lambda p: 0.82 + 0.20 * np.abs(np.sin((p[:, 0] - p[:, 2] * 0.6) * 24)))
    m.add(ell((0, 0.86, 0.0), (0.184, 0.120, 0.150)), PANTS, "hips", 0.015, 220)
    legs(m, 0.118, 0.45, 0.84, 0.112, 0.092, PANTS, 0.006, 0.40)
    boots(m, 0.120, 0.45, 1.00, 0.52, cuff=True, strap=False)
    ax = 0.300
    arms(m, (0.258, 1.330), (0.284, 1.110), (ax, 0.970), (0.086, 0.070, 0.072), COAT, 560, 0.005)
    m.add(rev((ax, 0, 0), [(0.054, 0.925), (0.088, 0.918), (0.106, 1.030), (0.094, 1.038), (0.066, 1.020)], 0.005), ACCENT, "fore_r", 0.0092, 360, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.100, 1.004), (0.110, 1.006), (0.112, 1.030), (0.102, 1.034)], 0.003), BRASS, "fore_r", 0.0072, 420, mirror=True, group="arm")
    hands(m, (ax, 0.830), right="fist", left="open", s=0.96, slot=WHITE)
    # Head: high cheekbones, one monocle, hair pulled tight enough to hurt.
    cy = 1.790
    add_head(m, head_shape(cy, w=0.92, jaw=0.88, chin=1.06, cheek=0.90, nose=1.16, nose_w=0.78, nose_up=-0.004, neck=(1.45, 0.074), long=1.06), cy, lo=1.44)
    C, R = scalp(cy, 0.92)
    dome = ell(C, R)
    m.add(both(dome.grow(0.020), above(cy + 0.035, (0, -0.90)), k=0.012).plus(lambda p: -0.005 * np.sin(np.arctan2(p[:, 0], p[:, 1] - cy) * 26)), HAIR, "head", 0.0112, 1100, tone=tone(0.84, 1.08, cy, cy + 0.32))
    m.add(tor((0, cy - 0.075, 0.300), 0.038, 0.015, "y", (28, 0, 0)), ACCENT, "head", 0.0080, 260)
    q = [lock([(0, cy - 0.060, 0.285), (0, cy - 0.170, 0.340), (0.01, cy - 0.320, 0.330), (0, cy - 0.440, 0.335)], [0.036, 0.044, 0.036, 0.005], n=14)]
    m.add(U(*q), HAIR, lambda p: (lambda t: {"knot": t, "head": 1 - t})(0.9 * sm(cy - 0.08, cy - 0.2, p[:, 1])), 0.0092, 420, crease=50)
    m.add(tor((0.100, cy - 0.002, -0.286), 0.056, 0.0080, "z", (0, -14, 0)), BRASS, "head", 0.0062, 420)
    m.add(lock([(0.156, cy - 0.010, -0.268), (0.190, cy - 0.100, -0.245), (0.170, cy - 0.190, -0.200), (0.130, 1.500, -0.150)], [0.0034] * 4, n=16), BRASS, "head", 0.0042, 220)
    m.add(U(*[lock([(s * 0.036, cy + 0.080, -0.264), (s * 0.100, cy + 0.122, -0.266), (s * 0.168, cy + 0.098, -0.214)], [0.009, 0.013, 0.003], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0066, 320, tone=flat(0.6))
    # A bicorne, worn athwart.
    by = cy + 0.150
    hat = both(F(lambda p: np.maximum(_bic(p[:, 0], p[:, 1] - by), np.abs(p[:, 2] - 0.015 - 0.0) - (0.322 - 0.86 * np.maximum(p[:, 1] - by, 0.0)) * np.sqrt(np.clip(1 - (p[:, 0] / 0.47) ** 2, 0.02, 1)))), F(lambda p: -1 + 0 * p[:, 0]))
    hat = cut(hat, ell((0, by - 0.08, 0.02), (0.250, 0.200, 0.255)), 0.01)
    m.add(hat, TOP, "head", 0.0120, 1700, lo=(-0.55, by - 0.08, -0.32), hi=(0.55, by + 0.40, 0.36), tone=tone(0.84, 1.12, by, by + 0.3))
    m.add(both(hat.grow(0.009), F(lambda p: np.abs(_bic(p[:, 0], p[:, 1] - by) + 0.006) - 0.012)) & F(lambda p: by + 0.03 - p[:, 1]), BRASS, "head", 0.0085, 1100, lo=(-0.56, by - 0.05, -0.33), hi=(0.56, by + 0.41, 0.37))
    m.add(cyl((0.115, by + 0.155, -0.200), 0.046, 0.012, 0.005, "z", (-32, 0, 0)), ACCENT, "head", 0.0075, 260)
    m.add(cyl((0.115, by + 0.158, -0.210), 0.022, 0.010, 0.005, "z", (-32, 0, 0)), WHITE, "head", 0.0062, 140)
    m.bake().save()


def _bic(x, y):
    """Outline of the hat seen from the front: a low boat with a peak."""
    top = 0.265 * np.sqrt(np.clip(1 - (np.abs(x) / 0.50) ** 1.7, 0, 1)) + 0.02
    bot = 0.055 * (np.abs(x) / 0.45) ** 2
    return np.maximum(np.maximum(y - top, bot - y) * 0.75, np.abs(x) - 0.47)


CAST = (bex, pike, mags, pudding, ines, crake)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("CREW DONE")
