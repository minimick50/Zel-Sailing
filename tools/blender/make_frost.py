# Rimehold, the frozen north (see sdfkit.py). Buildings are quarter size.
#   blender -b --python make_frost.py -- --only jarl,rimewolf
# Scenery slots: 0 ice, 1 deep ice, 2 snow, 3 wood, 4 dark wood, 5 glow,
# 6 needles, 7 shingle, 8 gold, 9 paint, 10 dark, 11 iron, 12 stone, 15 white.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp, stripes
from make_foes import rags
from make_beasts import eyeball, chunk, moss_on, flat, tone, crust
from make_gear import curve, lock_works, guard_loop, WOOD, WOOD2, GLOW, CLOTH, CLOTH2, GLASS
from make_nature import weather, noise
from sdfkit import _n

ICE, DEEP, SNOW, TIMBER, TIMBER2, LIT, NEEDLE, SHINGLE, GOLD, PAINT, DARK_, IRON, STONE = range(13)


def fur(f, amp=0.012, scale=58.0, seed=0.0):
    """Shaggy pelt: ragged tufts hanging down."""
    return f.plus(lambda p: -amp * np.abs(np.sin(p[:, 0] * scale + seed + 1.7 * np.sin(p[:, 1] * scale * 0.45))) * (0.5 + 0.5 * np.sin(p[:, 1] * scale * 0.62 + p[:, 2] * scale * 0.8)))


def tufts(f, y, n, ln, r, seed=1, up=1.0, jitter=0.02, radius=1.2, flat_=0.5):
    """A fringe of fur locks hanging from a body at height y."""
    g = np.random.default_rng(seed)
    out = []
    for k in range(n):
        a = k * math.tau / n + g.random() * 0.1
        o = np.array([math.sin(a), 0, -math.cos(a)])
        q = hit(f, np.array((0, y + (g.random() - 0.5) * jitter, 0)) + o * radius, -o)
        l = ln * (0.8 + 0.4 * g.random())
        out.append(lock([tuple(q - o * 0.02 + (0, 0.02, 0)), tuple(q + o * 0.022 + (0, -l * 0.5, 0)), tuple(q + o * 0.012 + (0, -l, 0))], [r * 0.8, r, 0.003], flat_, tuple(o), 8))
    return out


# ------------------------------------------------------------------ Halla
def halla():
    """Harpooner of the north: wolf fur, war paint, a braid like a mooring rope."""
    m = person("halla", body_joints(sh=(0.262, 1.235), elbow=1.035, hand=0.780, wrist_x=0.298, neck=1.405,
                                   extra={"tail": ("hips", (0, 0.88, 0.12)), "braid": ("head", (-0.12, 1.56, 0.18)), "pike": (None, (0.42, 0.0, -0.26))}))
    fold = lambda a, y: 0.016 * sm(0.9, 0.55, y) * np.cos(a * 8)
    rows = [(0.56, 0.308, 0.275, 0.020), (0.72, 0.270, 0.230, 0.010), (0.86, 0.226, 0.180, 0.0), (0.98, 0.230, 0.174), (1.12, 0.254, 0.184), (1.22, 0.256, 0.170, 0.004), (1.295, 0.190, 0.136, 0.010), (1.350, 0.110, 0.096, 0.012)]
    solid = loft(rows, 0.02, 2.2, fold)
    skirt = coat_skin(leg=0.45, tail=0.45, top=0.86, low=0.58, up=(0.82, 0.94))
    m.add(solid, COAT, skirt, 0.0130, 1500, tone=lambda p: 0.86 + 0.16 * sm(0.55, 1.15, p[:, 1]))
    m.add(both(solid.grow(0.008).shell(0.03), band(0.578, 0.640)), TRIM, skirt, 0.0110, 620)
    zig = F(lambda p: np.abs(p[:, 1] - 0.609 - 0.018 * (np.abs(((np.arctan2(p[:, 0], p[:, 2]) * 11 / math.pi) % 2) - 1) * 2 - 1)) - 0.0055)
    m.add(both(both(solid.grow(0.011), zig), band(0.58, 0.64)), ACCENT, skirt, 0.0080, 900)
    # Lamellar chest guard.
    pl = []
    for r in range(4):
        for k in range(-3, 4):
            x, y = k * 0.056 + (0.028 if r % 2 else 0), 1.17 - r * 0.062
            if abs(x) > 0.20:
                continue
            q = on(solid.grow(0.012), x, y)
            pl.append(box(tuple(q), (0.026, 0.036, 0.008), 0.007, (0, -x * 190, 0)))
    m.add(U(*pl), STEEL, "chest", 0.0075, 1500, tone=clumps(pl, 0.12, 3, 0.95))
    m.add(cut(both(solid.grow(0.024), band(0.868, 0.932), k=0.005), solid.grow(-0.01)), LEATHER, "hips", 0.0110, 560)
    buckle(m, solid.grow(0.024), 0.900, 0.048, 0.042)
    m.add(box((-0.250, 0.830, -0.050), (0.044, 0.062, 0.052), 0.018, (0, 0, -6)), LEATHER, "hips", 0.0100, 260, tone=flat(1.2))
    m.add(lock([(0.245, 0.900, -0.070), (0.270, 0.820, -0.085), (0.250, 0.735, -0.115), (0.205, 0.690, -0.150)], [0.014, 0.036, 0.030, 0.008], n=12), WHITE, "hips", 0.0085, 300, tone=flat(0.92))
    # Wolf pelt over the shoulders.
    man = loft([(1.12, 0.330, 0.268, 0.010), (1.22, 0.330, 0.250, 0.010), (1.32, 0.262, 0.205, 0.016), (1.42, 0.178, 0.164, 0.024)], 0.02, 2.1)
    arm_part = lambda p: (lambda t: {"arm_r": t * (p[:, 0] > 0), "arm_l": t * (p[:, 0] <= 0), "chest": 1 - t})(0.45 * sm(0.18, 0.30, np.abs(p[:, 0])) * sm(1.36, 1.14, p[:, 1]))
    fringe_ = tufts(man, 1.17, 26, 0.150, 0.040, 4) + tufts(man, 1.27, 22, 0.130, 0.040, 5) + tufts(man, 1.36, 18, 0.110, 0.036, 6)
    m.add(U(cut(man, cap((0, 1.1, 0.0), (0, 1.6, 0.03), 0.105, 0.135)), *fringe_, k=0.014), TOP, arm_part, 0.0112, 3200, tone=clumps(fringe_, 0.13, 6, 0.98), crease=50)
    m.add(ell((0.0, 1.262, -0.232), (0.040, 0.040, 0.020)), BRASS, "chest", 0.0075, 180)
    # Trousers wrapped in thongs, fur boots.
    legs(m)
    boots(m, s=1.0, top=0.40, cuff=False, strap=False)
    bt = rev((0.13, 0, 0), [(0.080, 0.330), (0.112, 0.330), (0.128, 0.420), (0.118, 0.445), (0.080, 0.440)], 0.010)
    tf = [lock([(0.13 + math.sin(a) * 0.112, 0.425, -math.cos(a) * 0.112), (0.13 + math.sin(a) * 0.140, 0.375, -math.cos(a) * 0.140), (0.13 + math.sin(a) * 0.128, 0.305, -math.cos(a) * 0.128)], [0.024, 0.032, 0.003], 0.5, (math.sin(a), 0, -math.cos(a)), 7) for a in np.linspace(0, math.tau, 15)[:-1]]
    m.add(U(bt, *tf, k=0.010), TOP, "shin_r", 0.0105, 900, mirror=True, tone=clumps(tf, 0.12, 4, 0.98))
    ax = 0.298
    arms(m, slot=SHIRT)
    m.add(rev((ax, 0, 0), [(0.050, 0.852), (0.074, 0.848), (0.086, 0.985), (0.060, 0.990)], 0.005).plus(lambda p: -0.0035 * np.sin(p[:, 1] * 150 + p[:, 0] * 50)), LEATHER, "fore_r", 0.0090, 520, mirror=True, group="arm")
    m.add(tor((ax, 0.985, 0), 0.080, 0.012, "y"), TOP, "fore_r", 0.0085, 240, mirror=True, group="arm")
    hands(m, (ax, 0.782), right="loose", left="loose")
    # Head.
    cy = 1.680
    add_head(m, head_shape(cy, w=0.985, jaw=0.98, cheek=1.02, nose=1.02, nose_w=0.95, neck=(1.33, 0.078)), cy)
    C, R = scalp(cy, 0.985)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.018), above(1.68, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 560, tone=flat(0.74))
    up = []
    for k, a in enumerate((-58, -36, -14, 10, 32, 54, 78, 104, 130, 156, 182, 208, 234, 260, 284)):
        aa = a if a <= 180 else a - 360
        e0 = 50 if abs(aa) < 60 else (18 if abs(aa) < 112 else -16)
        up.append(S((aa, e0, 1.02), (aa * 1.12, e0 + 16, 1.13), (aa * 1.4 if abs(aa) < 90 else aa, 48, 1.14), (-168, 14, 1.12), r=[0.022, 0.062, 0.058, 0.036]))
    m.add(U(*up, k=0.006), HAIR, "head", 0.0108, 2000, tone=clumps(up, 0.09, 5, 0.97), crease=50)
    m.add(both(dome.grow(0.046), above(1.90, (0, -0.10)), k=0.03).plus(lambda p: 0.006 * np.sin(p[:, 0] * 70)), HAIR, "head", 0.0115, 420, tone=flat(1.0))
    side = [S((s_ * 62, 34, 1.04), (s_ * 72, 12, 1.15), (s_ * 74, -14, 1.13), (s_ * 66, -40, 1.14), r=[0.022, 0.036, 0.026, 0.004]) for s_ in (1, -1)]
    m.add(U(*side), HAIR, "head", 0.0090, 420, tone=flat(1.05))
    band_ = both(dome.grow(0.040), band(1.815, 1.850, (0, -0.16)), k=0.005)
    m.add(cut(band_, dome.grow(-0.01)), LEATHER, "head", 0.0095, 560)
    m.add(ell(tuple(on(dome.grow(0.040), 0.0, 1.875)), (0.024, 0.024, 0.012)), BRASS, "head", 0.0060, 120)
    path = [(-0.08, 1.560, 0.255), (-0.175, 1.475, 0.200), (-0.240, 1.395, 0.030), (-0.225, 1.300, -0.170), (-0.180, 1.180, -0.262), (-0.165, 1.040, -0.258), (-0.165, 0.930, -0.245)]
    br = braid(path, 0.082, 16, (1, 0, 0), 0.72)
    sw = lambda p: (lambda t: {"braid": t, "head": 1 - t})(sm(1.56, 1.32, p[:, 1]))
    m.add(U(*br, k=0.006), HAIR, sw, 0.0102, 1900, tone=clumps(br, 0.09, 4, 1.02), crease=50)
    m.add(U(*[tor((x, y, z), 0.044, 0.012, "y") for x, y, z in ((-0.165, 0.915, -0.243), (-0.178, 1.170, -0.262))]), BRASS, "braid", 0.0075, 420)
    m.add(ell((-0.165, 0.870, -0.240), (0.032, 0.050, 0.028)), HAIR, "braid", 0.0090, 160)
    # War paint across the eyes.
    face_ = head_shape(cy, w=0.985, jaw=0.98, nose=1.02, nose_w=0.95, neck=None)
    stripe_ = F(lambda p: np.maximum(np.abs(p[:, 1] - (cy - 0.082) - 0.10 * np.abs(p[:, 0]) + 0.004 * np.sin(p[:, 0] * 90)) - 0.0105, np.maximum(np.abs(np.abs(p[:, 0]) - 0.135) - 0.060, p[:, 2] + 0.05)))
    m.add(both(face_.grow(0.0028), stripe_), EXTRA, "head", 0.0055, 520)
    # The harpoon stands by itself.
    px, pz = 0.42, -0.26
    m.add(cap((px, 0.0, pz), (px, 1.78, pz), 0.020, 0.0175), EXTRA2, "pike", 0.0085, 420)
    tip = ext((px, 1.89, pz), [(0, 0.200), (0.052, 0.010), (0.060, -0.060), (0.018, -0.022), (0.016, -0.130), (-0.016, -0.130), (-0.018, -0.022), (-0.060, -0.060), (-0.052, 0.010)], 0.013, 0.004)
    m.add(tip, STEEL, "pike", 0.0075, 320, crease=30)
    m.add(U(*[tor((px, 1.74 - 0.022 * k, pz), 0.024, 0.009, "y") for k in range(5)]), LEATHER, "pike", 0.0068, 520)
    coil = lock([(px + 0.025, 1.66, pz), (px + 0.075, 1.52, pz + 0.01), (px + 0.03, 1.40, pz), (px + 0.09, 1.28, pz + 0.01), (px + 0.03, 1.16, pz)], [0.009] * 5, n=26)
    m.add(coil, TRIM, "pike", 0.0068, 320)
    m.ribbon([(px, 1.70, pz), (px - 0.06, 1.60, pz + 0.05), (px - 0.075, 1.46, pz + 0.06)], [0.018, 0.034, 0.010], (0, 0.2, -1), ACCENT, "pike", 0.010, 9)
    m.bake().save()


# ------------------------------------------------------------------ the Rime Jarl
def jarl():
    """A drowned warlord grown huge in the ice. Shown at about twice life size."""
    m = person("jarl", body_joints(sh=(0.400, 1.300), elbow=1.040, hand=0.765, wrist_x=0.490, hip=(0.150, 0.72), knee=0.40, neck=1.430, chest=1.00, hips=0.80,
                                  extra={"tail": ("hips", (0, 0.86, 0.16)), "beard": ("head", (0, 1.60, -0.22)), "mane": ("chest", (0, 1.36, 0.20))}))
    rows = [(0.78, 0.292, 0.238, 0.0), (0.92, 0.306, 0.246, -0.004), (1.06, 0.348, 0.266), (1.20, 0.386, 0.272), (1.31, 0.374, 0.242, 0.008), (1.39, 0.270, 0.180, 0.016), (1.445, 0.150, 0.124, 0.018)]
    body = loft(rows, 0.02, 2.25)
    # Mail: rows of rings.
    mail = body.plus(lambda p: -0.0055 * np.abs(np.sin(p[:, 1] * 95)) * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 34 + (np.floor(p[:, 1] * 95 / math.pi) % 2) * 1.57)))
    m.add(mail, STEEL, "chest", 0.0125, 3000, tone=tone(0.66, 0.92, 0.8, 1.35))
    kilt = loft([(0.44, 0.372, 0.330, 0.020), (0.60, 0.338, 0.292, 0.012), (0.76, 0.302, 0.250, 0.004), (0.88, 0.300, 0.244)], 0.014, 2.2, lambda a, y: 0.014 * np.cos(a * 9))
    skirt = coat_skin(leg=0.60, tail=0.60, top=0.84, low=0.50, up=(0.88, 1.0))
    m.add(both(cut(kilt, kilt.grow(-0.030)), rags(0.47, 0.085, 9)), COAT, skirt, 0.0130, 1500, tone=tone(0.70, 1.0, 0.45, 0.85))
    tas = [both(both(kilt.grow(0.020), box((math.sin(a) * 0.32, 0.70, -math.cos(a) * 0.28), (0.062, 0.120, 0.12), 0.01, (0, -math.degrees(a), 0))), below(0.84)) for a in (-1.35, -0.80, -0.28, 0.28, 0.80, 1.35)]
    m.add(cut(U(*tas), kilt.grow(-0.008)), LEATHER, skirt, 0.0110, 1100, crease=30)
    m.add(U(*[ell(tuple(hit(kilt.grow(0.020), np.array((math.sin(a), 0.77, -math.cos(a))), np.array((-math.sin(a), 0, math.cos(a))))), 0.019) for a in (-1.35, -0.80, -0.28, 0.28, 0.80, 1.35)]), BRASS, skirt, 0.0075, 420)
    belt = both(body.grow(0.030), band(0.840, 0.925), k=0.006)
    m.add(cut(belt, body.grow(-0.01)), LEATHER, "hips", 0.0115, 560, tone=flat(0.8))
    zc = on(belt, 0.0, 0.882)[2]
    m.add(cyl((0, 0.882, zc - 0.004), 0.094, 0.016, 0.008, "z"), BRASS, "hips", 0.0085, 420)
    kn = U(tor((0, 0.920, zc - 0.022), 0.028, 0.0085, "z"), tor((-0.033, 0.862, zc - 0.022), 0.028, 0.0085, "z"), tor((0.033, 0.862, zc - 0.022), 0.028, 0.0085, "z"))
    m.add(kn, DARK, "hips", 0.0060, 620)
    # Ice has grown through the armour.
    shard = lambda c, d, ln, r: lock([tuple(np.array(c)), tuple(np.array(c) + _n(d) * ln * 0.45), tuple(np.array(c) + _n(d) * ln)], [r, r * 0.82, 0.003], n=5)
    g = np.random.default_rng(7)
    sp = []
    for k in range(9):
        x = 0.30 + 0.20 * g.random()
        z = -0.13 + 0.26 * g.random()
        sp.append(shard((x, 1.36, z), (0.35 + 0.5 * (x - 0.4) * 4, 1, z * 1.6), 0.18 + 0.20 * g.random(), 0.048))
    m.add(U(*sp, k=0.006), EXTRA, lambda p: {"chest": 0.5 + 0 * p[:, 0], "arm_r": 0.5 + 0 * p[:, 0]}, 0.0110, 1500, crease=24, tone=tone(0.80, 1.25, 1.35, 1.7))
    m.add(U(*[shard((x, y, -0.255), (x * 1.5, 0.4, -1), 0.10 + 0.06 * g.random(), 0.032) for (x, y) in ((-0.20, 1.10), (-0.24, 1.02), (-0.15, 1.02), (0.22, 0.98))], k=0.006), EXTRA, "chest", 0.0100, 620, crease=24)
    # Bear pelt over the back and left shoulder.
    man = loft([(1.12, 0.440, 0.310, 0.050), (1.24, 0.432, 0.290, 0.040), (1.36, 0.330, 0.230, 0.036), (1.47, 0.200, 0.180, 0.038)], 0.02, 2.1)
    fr = tufts(man, 1.17, 28, 0.200, 0.052, 4) + tufts(man, 1.28, 24, 0.170, 0.052, 5) + tufts(man, 1.38, 18, 0.140, 0.046, 6)
    pel = lambda p: (lambda t: {"arm_r": t * (p[:, 0] > 0), "arm_l": t * (p[:, 0] <= 0), "chest": 1 - t})(0.45 * sm(0.24, 0.42, np.abs(p[:, 0])) * sm(1.40, 1.16, p[:, 1]))
    m.add(U(cut(man, cap((0, 1.1, 0.0), (0, 1.7, 0.04), 0.13, 0.16)), *fr, k=0.016), TOP, pel, 0.0135, 3200, tone=clumps(fr, 0.14, 6, 0.96), crease=50)
    cp = loft([(0.42, 0.330, 0.080, 0.330), (0.70, 0.320, 0.075, 0.300), (1.00, 0.330, 0.070, 0.268), (1.28, 0.300, 0.080, 0.215)], 0.02, 2.4, lambda a, y: 0.018 * np.cos(a * 11))
    cw = lambda p: (lambda t: {"tail": t, "chest": 1 - t})(0.85 * sm(1.10, 0.50, p[:, 1]))
    m.add(both(cp, rags(0.44, 0.13, 8, 0.4)), TOP, cw, 0.0145, 1300, tone=tone(0.70, 0.98, 0.45, 1.2))
    # Legs in wrapped plate.
    m.add(ell((0, 0.80, 0.0), (0.270, 0.140, 0.222)), PANTS, "hips", 0.0165, 260)
    legs(m, 0.150, 0.40, 0.76, 0.158, 0.130)
    boots(m, 0.150, 0.40, 1.20, top=0.46, cuff=False, strap=True)
    m.add(both(both(cap((0.150, 0.52, 0), (0.150, 0.16, 0.0), 0.150, 0.118), front(-0.045), k=0.01), band(0.16, 0.50), k=0.008), STEEL, "shin_r", 0.0110, 460, mirror=True)
    m.add(ell((0.150, 0.500, -0.112), (0.070, 0.066, 0.058)), BRASS, "shin_r", 0.0100, 200, mirror=True, tone=flat(0.85))
    # Arms.
    ax, el = 0.490, 1.040
    arm = U(ell((0.408, 1.300, 0.0), (0.140, 0.132, 0.135)), cap((0.414, 1.280, 0), (0.462, el + 0.02, 0), 0.120, 0.102), cap((0.462, el + 0.02, 0), (ax, 0.865, 0), 0.102, 0.074), ell((0.474, 0.985, -0.004), (0.110, 0.100, 0.106)), k=0.05)
    m.add(arm, SKIN, bend("arm_r", "fore_r", el, 0.055), 0.0135, 900, mirror=True, group="arm")
    m.add(rev((ax - 0.004, 0, 0), [(0.060, 0.846), (0.096, 0.842), (0.120, 1.000), (0.066, 1.004)], 0.006), STEEL, "fore_r", 0.0100, 460, mirror=True, group="arm")
    m.add(tor((ax - 0.004, 0.862, 0), 0.098, 0.014, "y") | tor((ax - 0.004, 0.985, 0), 0.118, 0.014, "y"), BRASS, "fore_r", 0.0090, 560, mirror=True, group="arm", tone=flat(0.85))
    m.add(tor((0.432, 1.170, 0), 0.118, 0.019, "y", (0, 0, 10)), BRASS, "arm_r", 0.0100, 320, mirror=True, group="arm", tone=flat(0.85))
    hands(m, (ax, 0.770), right="fist", left="loose", s=1.34)
    # Head: drowned blue, eyes like lamps, ice in the beard.
    cy = 1.715
    add_head(m, head_shape(cy, w=1.0, jaw=1.12, chin=1.25, cheek=0.92, nose=1.40, nose_w=1.05, neck=(1.36, 0.116)), cy, lo=1.35)
    sway = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.9 * sm(1.64, 1.42, p[:, 1]))
    bd = [ell((0, 1.545, -0.180), (0.205, 0.120, 0.110))]
    for k, x in enumerate((-0.205, -0.148, -0.092, -0.034, 0.034, 0.092, 0.148, 0.205)):
        e = abs(x)
        bd.append(lock([(x, 1.600, -0.236 + e * 0.40), (x * 1.18, 1.490, -0.300 + e * 0.48), (x * 1.10, 1.350, -0.315 + e * 0.42), (x * 0.80 + 0.014 * (-1) ** k, 1.175 + e * 0.60, -0.300 + e * 0.35)], [0.042, 0.062, 0.046, 0.004], 0.62, (x * 2.2, 0, -1), 13))
    m.add(U(*bd, k=0.008), HAIR, sway, 0.0112, 2000, tone=clumps(bd, 0.10, 4, 0.98), crease=50)
    ic = [lock([(x, 1.36 + abs(x) * 0.7, -0.345 + abs(x) * 0.45), (x * 1.02, 1.24 + abs(x) * 0.7, -0.352 + abs(x) * 0.45), (x * 1.0, 1.10 + abs(x) * 0.75, -0.345 + abs(x) * 0.45)], [0.026, 0.019, 0.003], n=6) for x in (-0.15, -0.075, 0.0, 0.080, 0.155)]
    m.add(U(*ic), EXTRA, "beard", 0.0085, 620, tone=flat(1.15))
    tash = [lock([(s_ * 0.006, 1.638, -0.316), (s_ * 0.072, 1.632, -0.332), (s_ * 0.150, 1.575, -0.300), (s_ * 0.205, 1.480, -0.262)], [0.022, 0.040, 0.032, 0.005], 0.8, (0, 0.2, -1), 14) for s_ in (-1, 1)]
    m.add(U(*tash, k=0.004), HAIR, "head", 0.0090, 760, tone=flat(1.10))
    m.add(U(*[lock([(s_ * 0.032, cy + 0.058, -0.272), (s_ * 0.105, cy + 0.092, -0.276), (s_ * 0.188, cy + 0.098, -0.222)], [0.020, 0.026, 0.006], 0.8, (0, 0, -1), 10) for s_ in (-1, 1)]), HAIR, "head", 0.0080, 420, tone=flat(0.9))
    C0, R0 = scalp(cy)
    back_ = [strand(C0, R0, ((a, 6, 1.0), (a, -18, 1.14), (a, -42, 1.26), (a + 3, -62, 1.62)), [0.050, 0.082, 0.064, 0.004]) for a in (84, 108, 132, 156, 180, 204, 228, 252, 276)]
    m.add(U(*back_, k=0.008), HAIR, "head", 0.0118, 1000, tone=clumps(back_, 0.10, 4, 0.92), crease=50)
    # Helm with a nasal, a gold rim and great horns.
    C, R = scalp(cy)
    dome = ell(C, R)
    helm = both(dome.grow(0.052), above(cy + 0.112, (0, -0.10)), k=0.01)
    m.add(cut(helm, dome.grow(0.018)), STEEL, "head", 0.0110, 1100, tone=tone(0.80, 1.08, 1.8, 2.05))
    m.add(cut(both(dome.grow(0.064), band(cy + 0.106, cy + 0.150, (0, -0.10)), k=0.005), dome.grow(0.02)), BRASS, "head", 0.0098, 560, tone=flat(0.9))
    m.add(cut(both(dome.grow(0.064), F(lambda p: np.abs(p[:, 0]) - 0.024)) & above(cy + 0.12), dome.grow(0.02)), BRASS, "head", 0.0098, 460, tone=flat(0.9))
    zz = on(dome.grow(0.052), 0.0, cy + 0.13)[2]
    m.add(ext((0, cy + 0.040, zz - 0.010), [(-0.034, 0.090), (0.034, 0.090), (0.022, -0.045), (0, -0.070), (-0.022, -0.045)], 0.012, 0.005), BRASS, "head", 0.0070, 200, crease=30, tone=flat(0.9))
    horn = lock([(0.270, cy + 0.170, 0.020), (0.430, cy + 0.205, 0.000), (0.530, cy + 0.345, -0.040), (0.520, cy + 0.530, -0.110)], [0.074, 0.066, 0.044, 0.004], n=18).plus(lambda p: 0.005 * np.cos((p[:, 0] + p[:, 1] * 1.4) * 70))
    m.add(horn, WHITE, "head", 0.0110, 620, mirror=True, tone=lambda p: 0.62 + 0.45 * sm(cy + 0.18, cy + 0.50, p[:, 1]))
    m.add(tor((0.285, cy + 0.172, 0.018), 0.070, 0.015, "x", (0, 0, 10)), BRASS, "head", 0.0088, 260, mirror=True, tone=flat(0.9))
    m.bake().save()


def jarl_axe():
    """Grip at the origin, head far along -z, edge down."""
    m = Model("jarl_axe")
    m.add(lock([(0, 0.0, 0.34), (0, 0.006, 0.0), (0, 0.0, -0.45), (0, 0.010, -0.95)], [0.024, 0.021, 0.021, 0.026], n=18).plus(lambda p: -0.0016 * np.sin(p[:, 2] * 60)), WOOD, vox=0.0085, tris=460)
    m.add(U(*[tor((0, 0.002, z), 0.025, 0.0085, "z") for z in np.linspace(-0.12, 0.10, 9)]), LEATHER, vox=0.0070, tris=760)
    head = outline(curve([(-0.74, 0.050), (-0.78, -0.050), (-0.70, -0.200), (-0.545, -0.330)]) + curve([(-0.545, -0.330), (-0.78, -0.375), (-1.02, -0.345), (-1.16, -0.250)])[1:] + curve([(-1.16, -0.250), (-1.02, -0.150), (-0.965, -0.030), (-0.97, 0.050)])[1:], "x")
    edge = F(lambda p: np.maximum(head(p), np.abs(p[:, 0]) - 0.006 - 0.026 * np.clip((p[:, 1] + 0.37) / 0.36, 0, 1) ** 0.8))
    m.add(edge, STEEL, vox=0.0085, tris=900, crease=30, tone=tone(0.80, 1.05, -0.38, 0.05))
    m.add(both(edge.grow(0.003), F(lambda p: p[:, 1] + 0.262 + 0.12 * (p[:, 2] + 0.86) ** 2 * 6)), WHITE, vox=0.0085, tris=420, crease=30)
    back_ = ext((0, 0.0, -0.86), [(-0.10, 0.045), (0.10, 0.045), (0.075, 0.150), (0.02, 0.235), (-0.045, 0.150)], 0.022, 0.006, "x")
    m.add(back_, STEEL, vox=0.0090, tris=300, crease=30, tone=flat(0.85))
    m.add(box((0, 0.004, -0.86), (0.036, 0.056, 0.115), 0.012), BRASS, vox=0.0085, tris=320, tone=flat(0.88))
    rune = [ext((x, -0.120, -0.86), [(-0.050, 0.060), (-0.030, 0.060), (0.0, 0.0), (0.030, 0.060), (0.050, 0.060), (0.010, -0.010), (0.010, -0.080), (-0.010, -0.080), (-0.010, -0.010)], 0.004, 0.001, "x") for x in (0.024, -0.024)]
    m.add(U(*rune), GLOW, vox=0.0055, tris=420)
    g = np.random.default_rng(3)
    ice = [lock([(0, 0.02, z), (0.02 * (g.random() - 0.5) * 4, 0.07 + 0.05 * g.random(), z - 0.02), (0.03 * (g.random() - 0.5) * 4, 0.13 + 0.09 * g.random(), z - 0.03)], [0.034, 0.024, 0.002], n=5) for z in (-0.70, -0.765, -0.98, -1.03)]
    m.add(U(*ice), GLASS, vox=0.0085, tris=520, crease=24, tone=flat(1.15))
    m.bake(reach=0.2).save()


# ------------------------------------------------------------------ rimewolf
def rimewolf():
    J = {"body": (None, (0, 0.62, 0.05)), "head": ("body", (0, 0.86, -0.46)), "jaw": ("head", (0, 0.84, -0.66)), "tail": ("body", (0, 0.72, 0.56)), "tail2": ("tail", (0, 0.66, 0.82))}
    for s, x in (("r", 1), ("l", -1)):
        J["fore_" + s] = ("body", (x * 0.14, 0.58, -0.30))
        J["paw_" + s] = ("fore_" + s, (x * 0.145, 0.30, -0.28))
        J["hind_" + s] = ("body", (x * 0.14, 0.62, 0.40))
        J["hock_" + s] = ("hind_" + s, (x * 0.15, 0.30, 0.50))
    m = Model("rimewolf", J)
    trunk = U(ell((0, 0.70, -0.24), (0.235, 0.275, 0.310)), ell((0, 0.70, 0.12), (0.190, 0.210, 0.330)), ell((0, 0.69, 0.40), (0.190, 0.215, 0.215)), k=0.12)
    neck = lock([(0, 0.76, -0.30), (0, 0.88, -0.46), (0, 0.95, -0.56)], [0.225, 0.185, 0.150], n=10)
    nk = lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(-0.40, -0.56, p[:, 2]) * sm(0.60, 0.78, p[:, 1]))
    m.add(fur(U(trunk, neck, k=0.09), 0.010, 46), 0, nk, 0.0150, 2300, tone=tone(0.80, 1.05, 0.45, 0.95))
    # Ruff and back fur in shaggy locks.
    ruff = []
    for r, (zc, yc, rx, ry, ln, n) in enumerate(((-0.47, 0.895, 0.185, 0.185, 0.20, 13), (-0.36, 0.82, 0.225, 0.235, 0.22, 15), (-0.24, 0.74, 0.240, 0.285, 0.22, 16))):
        for k in range(n):
            a = k * math.tau / n + r * 0.2
            o = np.array([math.sin(a), math.cos(a), 0])
            q = np.array([math.sin(a) * rx, yc + math.cos(a) * ry, zc])
            ruff.append(lock([tuple(q - o * 0.02), tuple(q + o * 0.040 + (0, 0, ln * 0.5)), tuple(q + o * 0.020 + (0, -0.02, ln))], [0.036, 0.050, 0.004], 0.5, tuple(o), 8))
    m.add(U(*ruff, k=0.008), 2, nk, 0.0125, 3200, tone=clumps(ruff, 0.13, 6, 0.98), crease=50)
    ridge = [lock([(0.02 * (-1) ** k, 0.93 - 0.02 * k, -0.06 + 0.10 * k), (0.03 * (-1) ** k, 0.985 - 0.02 * k, 0.03 + 0.10 * k), (0.0, 0.965 - 0.025 * k, 0.15 + 0.10 * k)], [0.045, 0.045, 0.004], 0.5, (0, 1, 0), 8) for k in range(6)]
    m.add(U(*ridge, k=0.008), 2, "body", 0.0125, 760, tone=flat(1.05))
    # Head.
    sk = U(ell((0, 0.970, -0.615), (0.150, 0.135, 0.150)), lock([(0, 0.945, -0.68), (0, 0.920, -0.82), (0, 0.905, -0.905)], [0.102, 0.078, 0.052], n=8), k=0.05)
    cheek = ell((0.095, 0.930, -0.590), (0.070, 0.085, 0.090)).sym()
    top = both(U(sk, cheek, k=0.04), above(0.878, (0, 0.03)), k=0.015)
    m.add(top, 0, "head", 0.0105, 900, tone=tone(0.90, 1.06, 0.88, 1.05))
    m.add(both(lock([(0, 0.878, -0.60), (0, 0.862, -0.74), (0, 0.862, -0.87)], [0.082, 0.064, 0.034], 0.7, (0, 1, 0), 9), below(0.884, (0, 0.03))), 1, "jaw", 0.0100, 360)
    m.add(both(U(sk, cheek, k=0.04).grow(0.005), F(lambda p: np.maximum(p[:, 1] - 0.930 + 0.10 * np.abs(p[:, 0]) * 4, p[:, 2] + 0.60))) & above(0.880, (0, 0.03)), 1, "head", 0.0090, 420)
    m.add(ell((0, 0.935, -0.950), (0.034, 0.027, 0.026)), 10, "head", 0.0070, 140)
    th = [cap((s_ * x, 0.888, z), (s_ * x, 0.845, z - 0.006), 0.011, 0.002) for s_ in (1, -1) for x, z in ((0.036, -0.900), (0.052, -0.860), (0.060, -0.815), (0.066, -0.770))]
    m.add(U(*th), 15, "head", 0.0055, 420)
    ear = cut(lock([(0.075, 1.060, -0.565), (0.105, 1.170, -0.545), (0.120, 1.255, -0.520)], [0.056, 0.044, 0.004], 0.5, (0, 0, -1), 9), lock([(0.080, 1.085, -0.600), (0.106, 1.165, -0.575), (0.118, 1.215, -0.550)], [0.034, 0.024, 0.003], 0.5, (0, 0, -1), 7), k=0.008)
    m.add(ear, 0, "head", 0.0085, 260, mirror=True, tone=flat(0.9))
    eyeball(m, (0.078, 0.992, -0.728), 0.040, "head", (0.50, 0.05, -1), "s", 0.20, 2, -22, vox=0.0045)
    # Ice along the spine and brow.
    g = np.random.default_rng(5)
    sp = [lock([(0, 0.92 - 0.012 * k, -0.30 + 0.115 * k), (0.02 * (g.random() - 0.5), 1.02 - 0.012 * k, -0.27 + 0.115 * k), (0.05 * (g.random() - 0.5), 1.08 + 0.10 * g.random() - 0.016 * k, -0.21 + 0.115 * k)], [0.040, 0.030, 0.002], n=6) for k in range(7)]
    m.add(U(*sp), 4, "body", 0.0105, 900, crease=24, tone=tone(0.85, 1.25, 0.9, 1.15))
    # Legs.
    f1 = U(ell((0.145, 0.560, -0.300), (0.085, 0.160, 0.115)), cap((0.150, 0.50, -0.30), (0.150, 0.30, -0.275), 0.066, 0.046), k=0.03)
    m.add(fur(f1, 0.006, 60), 0, "fore_r", 0.0115, 420, mirror=True)
    m.add(U(cap((0.150, 0.31, -0.275), (0.150, 0.075, -0.300), 0.046, 0.040), ell((0.150, 0.042, -0.335), (0.056, 0.042, 0.082)), k=0.03), 0, "paw_r", 0.0110, 360, mirror=True, tone=flat(0.86))
    h1 = U(ell((0.140, 0.590, 0.400), (0.100, 0.185, 0.155)), cap((0.150, 0.470, 0.370), (0.152, 0.300, 0.490), 0.076, 0.046), k=0.04)
    m.add(fur(h1, 0.006, 60), 0, "hind_r", 0.0118, 460, mirror=True)
    m.add(U(cap((0.152, 0.305, 0.490), (0.152, 0.080, 0.430), 0.044, 0.040), ell((0.152, 0.042, 0.390), (0.054, 0.042, 0.082)), k=0.03), 0, "hock_r", 0.0110, 360, mirror=True, tone=flat(0.86))
    claws = [cap((0.150 + dx, 0.034, z), (0.150 + dx, 0.012, z - 0.036), 0.011, 0.003) for dx in (-0.028, 0.0, 0.028) for z in (-0.405,)]
    m.add(U(*claws), 10, "paw_r", 0.0060, 160, mirror=True)
    tl = lock([(0, 0.76, 0.54), (0, 0.72, 0.70), (0, 0.62, 0.86), (0, 0.50, 0.98), (0, 0.42, 1.10)], [0.055, 0.092, 0.112, 0.085, 0.006], n=18)
    m.add(fur(tl, 0.018, 40), 2, lambda p: (lambda t: {"tail2": t, "tail": 1 - t})(sm(0.74, 0.92, p[:, 2])), 0.0125, 620)
    m.bake(reach=0.35).save()


# ------------------------------------------------------------------ scenery
def crystal(c, d, ln, r, seed, sides=6):
    """One faceted ice crystal standing along d."""
    d = _n(d)
    g = np.random.default_rng(seed)
    a = _n(np.cross(d, (0.3, 0.1, 1.0)))
    b = np.cross(d, a)
    c = np.array(c, float)
    pl = []
    for k in range(sides):
        t = k * math.tau / sides + 0.25 * g.random()
        n = a * math.cos(t) + b * math.sin(t)
        pl.append((n, r * (0.80 + 0.35 * g.random())))
        pl.append((_n(n * 0.62 + d * 0.78), ln * 0.78 * (0.80 + 0.22 * g.random()) + r * 0.15))

    def fn(p):
        q = p - c
        v = -(q @ d) - r
        for n, h in pl:
            v = np.maximum(v, q @ n - h)
        return v
    return F(fn)


def snowcap(f, y, depth=0.05, wob=0.05):
    return both(f.grow(depth), F(lambda p: y + wob * np.sin(p[:, 0] * 7 + 1) * np.sin(p[:, 2] * 6) - p[:, 1]), k=0.03)


def berg(name, specs, snow):
    """Icebergs: a clutch of leaning crystals, snow lying on their shoulders."""
    m = Model(name)
    parts = [crystal(*s) for s in specs]
    whole = U(*parts, k=0.02)
    # It's been afloat a while: split along its winters, and bits have come off.
    body, bed, r = weather(lambda p: whole(p), len(name) + ord(name[-1]), 7, 4, 16, 1.15, 0.010, (0.06, 0.20), 0.26)
    winters = r.uniform(0.90, 1.08, 8)
    m.add(both(body, above(-0.7)), ICE, None, 0.021, 7000, crease=26, tone=lambda p: tone(0.62, 1.12, -0.5, 1.0)(p) * winters[bed(p)[1]])
    tips = []
    for q in specs:
        d = _n(q[1])
        t = np.array(q[0], float) + d * q[2] * 0.80
        tips.append(ell((t[0], t[1] + 0.10, t[2]), (q[3] * 0.92, 0.20, q[3] * 0.92)))
    drift = F(lambda p: -0.030 * np.sin(p[:, 0] * 9 + 1) * np.sin(p[:, 2] * 8) - 0.016 * np.sin(p[:, 0] * 21 + p[:, 2] * 5) * np.sin(p[:, 2] * 19 + 2))
    m.add(both(cut(whole.grow(0.060), whole.grow(-0.05)), U(*tips, *[ell(c, r) for c, r in snow]), k=0.05).plus(drift), SNOW, None, 0.018, 4800, tone=lambda p: 0.80 + 0.10 * np.sin(p[:, 0] * 5) * np.sin(p[:, 2] * 6 + 1))
    m.bake(reach=0.7).save()


def berg_a():
    berg("berg_a", [((0, 0, 0), (0.10, 1, 0.05), 1.75, 0.52, 1), ((0.55, -0.1, 0.18), (0.40, 1, 0.10), 1.05, 0.40, 2), ((-0.55, -0.1, 0.05), (-0.36, 1, -0.12), 1.15, 0.42, 3), ((0.10, -0.1, -0.55), (0.05, 1, -0.45), 0.85, 0.42, 4), ((-0.15, -0.1, 0.62), (-0.12, 1, 0.5), 0.62, 0.40, 5)],
         [])


def berg_b():
    berg("berg_b", [((0, -0.1, 0), (0.05, 1, 0.0), 0.62, 0.95, 11, 7), ((0.55, 0.0, 0.25), (0.25, 1, 0.12), 1.15, 0.34, 12), ((-0.62, -0.1, -0.30), (-0.30, 1, -0.20), 0.85, 0.44, 13), ((-0.10, 0, 0.68), (0.0, 1, 0.35), 0.70, 0.36, 14)],
         [((0.0, 0.50, 0.0), (0.62, 0.20, 0.56))])


def ice_spikes():
    """A cluster of shards bursting up: used for growths and the Jarl's slam."""
    m = Model("ice_spikes")
    g = np.random.default_rng(9)
    parts = [crystal((0, -0.05, 0), (0.08, 1, 0.04), 1.15, 0.19, 20, 5)]
    for k in range(8):
        a = k * math.tau / 8 + 0.3 * g.random()
        r = 0.22 + 0.10 * g.random()
        parts.append(crystal((math.cos(a) * r, -0.05, math.sin(a) * r), (math.cos(a) * 0.55, 1, math.sin(a) * 0.55), 0.50 + 0.35 * g.random(), 0.11 + 0.04 * g.random(), 30 + k, 5))
    m.add(U(*parts), ICE, None, 0.0165, 1500, crease=20, tone=tone(0.66, 1.25, 0.0, 0.9))
    m.bake(reach=0.4).save()


def ice_floe():
    """A flat pan of drift ice, about two metres across."""
    m = Model("ice_floe")
    f = crystal((0, -0.42, 0), (0, 1, 0), 0.62, 0.98, 41, 9)
    slab = both(f, band(-0.42, 0.10), k=0.02)
    m.add(slab, ICE, None, 0.026, 700, crease=22, tone=tone(0.60, 1.05, -0.4, 0.1))
    m.add(both(slab.grow(-0.05).move((0, 0.075, 0)), above(0.02), k=0.03).plus(lambda p: 0.012 * np.sin(p[:, 0] * 8) * np.sin(p[:, 2] * 7)), SNOW, None, 0.024, 700)
    m.add(crystal((0.42, 0.0, 0.30), (0.25, 1, 0.1), 0.42, 0.17, 44, 5), ICE, None, 0.0190, 160, crease=20, tone=flat(1.15))
    m.bake(reach=0.4).save()


def ice_column():
    """A climbable pillar, one unit wide and tall: stretched to fit."""
    m = Model("ice_column")
    c = both(crystal((0, -0.5, 0), (0, 1, 0), 3.0, 0.92, 71, 9), band(0.0, 1.0), k=0.015)
    g = np.random.default_rng(8)
    for k in range(9):
        a = k * math.tau / 9 + 0.35
        c = cut(c, crystal((math.cos(a) * 1.02, -0.1, math.sin(a) * 1.02), (0.06 * (g.random() - 0.5), 1, 0.06 * (g.random() - 0.5)), 1.6, 0.10 + 0.06 * g.random(), 80 + k, 4))
    # Melted and frozen again more often than anybody's counted: ribs down it, and splits that start and stop.
    def worn(p):
        a = np.arctan2(p[:, 2], p[:, 0])
        round_ = np.stack((np.cos(a) * 3.4, p[:, 1] * 1.5, np.sin(a) * 3.4), 1)
        ribs = noise(round_, 3) - 0.5
        fine = noise(round_ * (3.1, 1.6, 3.1), 4) - 0.5
        split = np.abs(noise(round_ * (0.9, 0.8, 0.9) + 5.0, 6) - 0.5)
        some = np.clip((noise(round_ * 0.6 + 2.0, 7) - 0.40) * 5, 0, 1)
        side = np.clip((np.hypot(p[:, 0], p[:, 2]) - 0.55) / 0.2, 0, 1)
        return side * (0.075 * ribs + 0.026 * fine + 0.055 * np.clip(1 - split / 0.028, 0, 1) * some)
    m.add(c.plus(worn), ICE, None, 0.019, 5200, crease=24, tone=tone(0.60, 1.10, 0.0, 1.0))
    m.bake(reach=0.4).save()


def ice_cap():
    """Snow lying on a pillar, drooping over its rim."""
    m = Model("ice_cap")
    edge = lambda p: 0.90 + 0.045 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + 1) + 0.03 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 11)
    f = F(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - edge(p) - 0.06, np.abs(p[:, 1] + 0.05 + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) * sm(0.7, 0.95, np.hypot(p[:, 0], p[:, 2]))) - 0.09 - 0.05 * sm(0.75, 0.95, np.hypot(p[:, 0], p[:, 2]))))
    m.add(f.plus(lambda p: 0.0), SNOW, None, 0.022, 900)
    m.bake(reach=0.2).save()


def snow_pine():
    """Bowed under snow. Two metres here, scaled up in the game."""
    m = Model("snow_pine")
    m.add(lock([(0, -0.05, 0), (0.01, 0.4, 0.0), (0, 1.0, 0.01)], [0.075, 0.055, 0.03], n=10).plus(lambda p: -0.004 * np.sin(p[:, 1] * 60 + p[:, 0] * 90)), TIMBER2, None, 0.0140, 260)
    needles, snow_ = [], []
    for k in range(5):
        y = 0.42 + k * 0.315
        r = 0.66 - k * 0.118
        n = 9 - k
        tier = []
        for i in range(n):
            a = i * math.tau / n + k * 0.37
            o = np.array([math.sin(a), 0, math.cos(a)])
            tier.append(lock([(0, y + 0.22, 0), tuple(o * r * 0.55 + (0, y + 0.08, 0)), tuple(o * r + (0, y - 0.10, 0))], [0.10, 0.135 - k * 0.012, 0.012], 0.55, (0, 1, 0.0), 9))
        t = U(*tier, cap((0, y, 0), (0, y + 0.26, 0), r * 0.42, 0.06), k=0.03)
        needles.append(t)
        for i in range(n):
            a = i * math.tau / n + k * 0.37
            o = np.array([math.sin(a), 0, math.cos(a)])
            snow_.append(lock([(0, y + 0.290, 0), tuple(o * r * 0.50 + (0, y + 0.165, 0)), tuple(o * r * 0.84 + (0, y + 0.020, 0))], [0.075, 0.105 - k * 0.010, 0.020], 0.50, (0, 1, 0), 8))
    m.add(U(*needles), NEEDLE, None, 0.0200, 2300, tone=clumps(needles, 0.08, 3, 0.96))
    m.add(U(*snow_, ell((0, 1.96, 0), (0.075, 0.10, 0.075)), k=0.03), SNOW, None, 0.0190, 1900)
    m.bake(reach=0.5, ground=0.0).save()


def longhouse():
    """Quarter size: ridge along x, door on +z. Snow on a steep shingled roof,
    crossed gables carved into sea-beasts."""
    m = Model("longhouse")
    L, W, H, P = 1.10, 0.62, 0.42, 1.10
    m.add(box((0, 0.03, 0), (L + 0.06, 0.07, W + 0.06), 0.02).plus(lambda p: 0.010 * np.sin(p[:, 0] * 22) * np.sin(p[:, 2] * 20 + p[:, 1] * 30)), STONE, None, 0.0170, 760)
    walls = [box((0, 0.11 + k * 0.068, s * W), (L, 0.036, 0.040), 0.014) for s in (1, -1) for k in range(5)]
    m.add(U(*walls), TIMBER, None, 0.0150, 1500, tone=clumps(walls, 0.12, 4, 0.95, lambda p: 0.05 * np.sin(p[:, 0] * 30 + p[:, 1] * 70)))
    gable = lambda x: both(both(box((x, 0.55, 0), (0.030, 0.62, W), 0.004), F(lambda p: (p[:, 1] - P) * 0.62 + np.abs(p[:, 2]) * 0.80)), above(0.05))
    plk = [both(gable(s * (L - 0.02)), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.044), k=0.006) for s in (1, -1) for z in np.arange(-6, 7) * 0.096]
    m.add(U(*plk), TIMBER, None, 0.0140, 1900, tone=clumps(plk, 0.13, 7, 0.90))
    posts = [cap((x, 0.02, s * (W + 0.045)), (x, 0.44, s * (W + 0.030)), 0.036) for s in (1, -1) for x in (-L, -L / 2 + 0.05, 0.34, L)]
    m.add(U(*posts), TIMBER2, None, 0.0140, 620)
    m.add(box((0, 0.24, 0), (L - 0.05, 0.21, W - 0.16)), DARK_, None, 0.030, 60)
    # Roof: rows of shingles, then a blanket of snow that has slipped at the eaves.
    slope = lambda p: (p[:, 1] - P) * 0.615 + np.abs(p[:, 2]) * 0.788
    roof = F(lambda p: np.maximum(np.maximum(slope(p) - 0.055 - 0.020 * ((-(p[:, 1]) * 9.0) % 1.0), -slope(p) + 0.0), np.maximum(np.abs(p[:, 0]) - L - 0.12, 0.33 - p[:, 1])))
    m.add(roof, SHINGLE, None, 0.0170, 2300, crease=30, tone=lambda p: 0.88 + 0.16 * (np.sin(np.floor(p[:, 0] * 16 + np.floor(p[:, 1] * 9) * 0.5) * 12.9) * 0.5 + 0.5))
    line = lambda p: 0.60 + 0.055 * np.sin(p[:, 0] * 5.0 + np.sign(p[:, 2])) + 0.035 * np.sin(p[:, 0] * 11.0 + 2 * np.sign(p[:, 2]))
    snow_ = F(lambda p: np.maximum(np.maximum(slope(p) - 0.125 + 0.012 * np.sin(p[:, 0] * 9) * np.sin(p[:, 1] * 10), 0.03 - slope(p)), np.maximum(np.abs(p[:, 0]) - L - 0.10, line(p) - p[:, 1])))
    m.add(both(snow_, snow_, k=0.05), SNOW, None, 0.0190, 1500)
    # Crossed gable boards with beast heads.
    beast = []
    for s in (1, -1):
        x = s * (L + 0.115)
        for z in (1, -1):
            beast.append(lock([(x, 0.34, z * 0.90), (x, 0.80, z * 0.32), (x, 1.17, -z * 0.10), (x, 1.36, -z * 0.27), (x, 1.40, -z * 0.42), (x, 1.31, -z * 0.50)], [0.046, 0.046, 0.044, 0.046, 0.040, 0.012], 0.62, (1, 0, 0), 26))
            beast.append(lock([(x, 1.36, -z * 0.30), (x, 1.45, -z * 0.24), (x, 1.47, -z * 0.15)], [0.022, 0.018, 0.004], n=6))
    m.add(U(*beast), TIMBER2, None, 0.0130, 1500, tone=flat(1.12))
    m.add(U(*[ell((s * (L + 0.143), 1.375, -z * 0.375), 0.013) for s in (1, -1) for z in (1, -1)]), GOLD, None, 0.0065, 200)
    # Porch and door on the long side.
    m.add(U(*[cap((x, 0.03, W + 0.30), (x, 0.47, W + 0.30), 0.034) for x in (-0.23, 0.23)]), TIMBER2, None, 0.0130, 260)
    pr = lambda p: (p[:, 1] - 0.76) * 0.70 + np.abs(p[:, 0]) * 0.71
    m.add(F(lambda p: np.maximum(np.maximum(np.abs(pr(p) - 0.018) - 0.020, np.abs(p[:, 2] - W - 0.16) - 0.24), 0.44 - p[:, 1])), SHINGLE, None, 0.0140, 460, crease=30)
    m.add(F(lambda p: np.maximum(np.maximum(np.abs(pr(p) - 0.062) - 0.030 - 0.006 * np.sin(p[:, 2] * 20), np.abs(p[:, 2] - W - 0.16) - 0.23), 0.54 + 0.03 * np.sin(p[:, 2] * 14) - p[:, 1])), SNOW, None, 0.0150, 460)
    dr = [box((x, 0.250, W + 0.050), (0.030, 0.190, 0.018), 0.004) for x in (-0.095, -0.032, 0.032, 0.095)]
    m.add(U(*dr), PAINT, None, 0.0110, 420, tone=clumps(dr, 0.10, 2, 0.95))
    m.add(U(*[box((0, y, W + 0.072), (0.125, 0.014, 0.006), 0.003) for y in (0.150, 0.350)], tor((0.075, 0.250, W + 0.078), 0.022, 0.006, "z")), IRON, None, 0.0080, 320)
    # Round shields hung along the wall, lit window slits.
    for k, x in enumerate((-0.86, -0.56, 0.56, 0.86)):
        c = (x, 0.300, W + 0.062)
        m.add(cyl(c, 0.098, 0.016, 0.006, "z"), PAINT if k % 2 == 0 else TIMBER2, None, 0.0100, 260, tone=flat(1.0 if k % 2 == 0 else 1.5))
        m.add(tor((x, 0.300, W + 0.074), 0.096, 0.010, "z") | ell((x, 0.300, W + 0.082), (0.026, 0.026, 0.018)), IRON, None, 0.0085, 420)
    m.add(U(*[box((s * (L + 0.018), 0.62, z), (0.012, 0.055, 0.030), 0.004) for s in (1, -1) for z in (-0.10, 0.10)]), LIT, None, 0.0090, 200)
    # Icicles from the eaves.
    g = np.random.default_rng(2)
    ic = [lock([(x, 0.350, s * 0.690), (x, 0.300, s * 0.690), (x, 0.350 - 0.06 - 0.09 * g.random(), s * 0.690)], [0.017, 0.012, 0.002], n=5) for s in (1, -1) for x in np.linspace(-1.12, 1.12, 21) + g.random(21) * 0.04 if not (s > 0 and abs(x) < 0.30)]
    m.add(U(*ic), ICE, None, 0.0095, 1000, tone=flat(1.15))
    m.bake(reach=0.45, ground=0.0).save()


def barrow():
    """Quarter size grave mound: snow over stones, a gate of three slabs facing +z."""
    m = Model("barrow")
    mound = ell((0, -0.10, -0.35), (1.35, 0.92, 1.10)).plus(lambda p: 0.022 * np.sin(p[:, 0] * 6 + 1) * np.sin(p[:, 2] * 5))
    hall = box((0, 0.22, 0.45), (0.27, 0.42, 0.70), 0.02)
    m.add(both(cut(mound, hall), above(0.0), k=0.02), SNOW, None, 0.030, 1900, tone=tone(0.88, 1.04, 0.0, 0.8))
    st = [chunk((s * 0.375, 0.32, 0.64), (0.120, 0.36, 0.13), 50 + s, 0.03, 0.02, (0, s * 6, s * 3)) for s in (1, -1)]
    st.append(chunk((0, 0.745, 0.64), (0.56, 0.115, 0.155), 60, 0.03, 0.02, (0, 0, 2)))
    m.add(U(*st), STONE, None, 0.0170, 1700, tone=clumps(st, 0.08, 3, 0.95))
    m.add(U(*[moss_on(f, y, 0.030, 0.05, k) for k, (f, y) in enumerate(((st[2], 0.83),))]), SNOW, None, 0.0165, 460)
    m.add(box((0, 0.25, -0.05), (0.26, 0.34, 0.05)), DARK_, None, 0.030, 40)
    runes = []
    for k, x in enumerate((-0.33, -0.165, 0.0, 0.165, 0.33)):
        c = (x, 0.745, 0.80)
        v = [((0, 0.06), (0, -0.06)), ((0, 0.055), (0.035, 0.015)), ((0, 0.01), (0.035, -0.03))] if k % 2 == 0 else [((-0.02, 0.06), (-0.02, -0.06)), ((0.02, 0.06), (0.02, -0.06)), ((-0.02, 0.02), (0.02, -0.02))]
        runes += [cap((c[0] + a[0], c[1] + a[1], c[2]), (c[0] + b[0], c[1] + b[1], c[2]), 0.0085) for a, b in v]
    m.add(U(*runes), LIT, None, 0.0085, 900)
    ring = []
    g = np.random.default_rng(4)
    for k in range(13):
        a = 0.55 + k * (math.tau - 1.1) / 12
        ring.append(chunk((math.sin(a) * 1.38, 0.08, -0.35 + math.cos(a) * 1.14), (0.10 + 0.04 * g.random(), 0.14 + 0.08 * g.random(), 0.09), 70 + k, 0.03, 0.02, (0, math.degrees(a), 0)))
    m.add(U(*ring), STONE, None, 0.0200, 1700, tone=clumps(ring, 0.12, 5, 0.9))
    m.bake(reach=0.5, ground=0.0).save()


def ice_door():
    """Seals the barrow gate. Same scale and origin as the barrow."""
    m = Model("ice_door")
    g = np.random.default_rng(12)
    parts = [box((0, 0.27, 0.62), (0.29, 0.35, 0.08), 0.02)]
    for k in range(11):
        x = -0.27 + 0.054 * k
        parts.append(crystal((x, -0.02, 0.66 + 0.05 * g.random()), (0.25 * (g.random() - 0.5), 1, 0.25 + 0.2 * g.random()), 0.36 + 0.42 * g.random(), 0.055 + 0.02 * g.random(), 90 + k, 5))
    m.add(U(*parts), ICE, None, 0.0150, 1700, crease=20, tone=tone(0.70, 1.2, 0.0, 0.7))
    m.bake(reach=0.3).save()


def rune_stone():
    """A frost seal: a leaning slab with a coiled serpent of runes. Two metres tall."""
    m = Model("rune_stone")
    slab = both(chunk((0, 0.95, 0), (0.46, 1.05, 0.17), 15, 0.07, 0.02), F(lambda p: (p[:, 1] - 1.55) * 0.75 + np.abs(p[:, 0]) * 0.62 - 0.20), k=0.06)
    a = lambda t: (math.cos(t) * (0.10 + 0.030 * t), 1.02 + math.sin(t) * (0.13 + 0.052 * t))
    pts = [a(t) for t in np.linspace(0.6, 9.4, 46)]
    coil = [cap((p0[0], p0[1], -0.9), (p1[0], p1[1], -0.9), 0.030) for p0, p1 in zip(pts, pts[1:])]
    flat_ = lambda f: F(lambda p: f(np.stack((p[:, 0], p[:, 1], np.full(len(p), -0.9)), 1)))
    line = flat_(U(*coil))
    m.add(cut(slab, both(slab.grow(0.03) - slab.grow(-0.028), both(line, front(0.0))), 0.008), STONE, None, 0.0175, 1900, tone=tone(0.78, 1.05, 0.0, 1.9))
    m.add(both(both(slab.grow(-0.012) - slab.grow(-0.05), line), front(0.0)), LIT, None, 0.0125, 1100)
    m.add(moss_on(slab, 1.66, 0.045, 0.10, 1.0), SNOW, None, 0.0175, 520)
    m.add(both(ell((0, -0.02, 0), (0.85, 0.20, 0.60)), above(0.0)), SNOW, None, 0.024, 420)
    m.bake(reach=0.4, ground=0.0).save()


def seal_ice():
    """The ice that grips a rune stone until it is broken away."""
    m = Model("seal_ice")
    g = np.random.default_rng(17)
    parts = []
    for k in range(12):
        t = k * math.tau / 12
        x, z = math.cos(t) * 0.50, math.sin(t) * 0.30
        parts.append(crystal((x, -0.05, z), (x * 0.5, 1, z * 0.8), 0.75 + 0.75 * g.random(), 0.135 + 0.05 * g.random(), 110 + k, 5))
    m.add(U(*parts), ICE, None, 0.0185, 2000, crease=20, tone=tone(0.66, 1.22, 0.0, 1.3))
    m.bake(reach=0.4).save()


def ram_prow():
    """The ice ram: a bronze-shod beak for the bow. Origin where the stem meets the water, pointing -z."""
    m = Model("ram_prow")
    beak = lock([(0, 0.42, 0.40), (0, 0.24, 0.02), (0, 0.10, -0.42), (0, 0.13, -0.86)], [0.16, 0.185, 0.150, 0.020], 0.85, (1, 0, 0), 20)
    m.add(beak, WOOD, vox=0.0165, tris=700, tone=lambda p: 0.95 + 0.08 * np.sin(p[:, 1] * 30 + p[:, 2] * 9))
    shoe = both(beak.grow(0.026), F(lambda p: p[:, 2] + 0.30 + 0.10 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 0.1) * 4)), k=0.01)
    m.add(shoe, BRASS, vox=0.0140, tris=620)
    fins = [lock([(s * 0.10, 0.13, -0.36), (s * 0.30, 0.12, -0.52), (s * 0.40, 0.13, -0.78)], [0.080, 0.070, 0.006], 0.36, (0, 1, 0), 9) for s in (1, -1)]
    m.add(U(*fins), BRASS, vox=0.0130, tris=360, tone=flat(0.9))
    m.add(U(*[both(beak.grow(0.030), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.030), k=0.006) for z in (0.20, -0.06)]), STEEL, vox=0.0130, tris=520, tone=flat(0.8))
    eye = lambda s: ell((s * 0.135, 0.235, -0.36), (0.028, 0.040, 0.050))
    m.add(eye(1) | eye(-1), GLOW, vox=0.0100, tris=240)
    m.add(lock([(0.10, 0.30, -0.22), (0.165, 0.315, -0.38), (0.130, 0.250, -0.52)], [0.030, 0.034, 0.012], n=9).sym(), BRASS, vox=0.0110, tris=360, tone=flat(0.85))
    m.bake(reach=0.3).save()


def rimelock():
    """The Jarl's cold in a gun: a whalebone stock round a shard that never melts."""
    m = Model("rimelock")
    y = 0.092
    stock = U(lock([(0, -0.070, 0.105), (0, -0.030, 0.050), (0, 0.022, 0.000), (0, 0.050, -0.110), (0, 0.052, -0.300)], [0.026, 0.025, 0.031, 0.033, 0.024], 0.80, (1, 0, 0), 20), ell((0, -0.078, 0.112), (0.030, 0.030, 0.026)), k=0.012)
    m.add(stock, CLOTH2, vox=0.0068, tris=900, tone=lambda p: 0.92 + 0.12 * sm(-0.06, 0.06, p[:, 1]))
    m.add(U(*[both(stock.grow(0.004), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.010), k=0.003) for z in (-0.075, -0.265)]), STEEL, vox=0.0056, tris=420)
    shard = crystal((0, y + 0.006, 0.030), (0, 0.02, -1), 0.250, 0.046, 6, 6)
    m.add(shard, GLOW, vox=0.0070, tris=260, crease=20)
    small = [crystal((s * 0.022, y + 0.020, -0.03 - 0.045 * k), (s * 0.9, 0.9, 0.35), 0.085 - 0.012 * k, 0.017, 60 + k, 5) for s in (1, -1) for k in range(3)]
    m.add(U(*small), GLASS, vox=0.0056, tris=520, crease=20)
    cage = [lock([(math.sin(a) * 0.048, y + math.cos(a) * 0.048, 0.040), (math.sin(a) * 0.066, y + math.cos(a) * 0.066, -0.075), (math.sin(a) * 0.034, y + math.cos(a) * 0.034, -0.215)], [0.0075, 0.0085, 0.0075], n=12) for a in (0.78, 2.35, 3.93, 5.50)]
    m.add(U(*cage, tor((0, y, 0.040), 0.050, 0.0085, "z"), tor((0, y, -0.212), 0.036, 0.0085, "z"), k=0.004), STEEL, vox=0.0052, tris=1000)
    barrel = rev((0, y, -0.20), [(0.016, 0), (0.029, 0), (0.026, 0.10), (0.024, 0.20), (0.036, 0.232), (0.036, 0.250), (0.017, 0.254), (0.015, 0.05)], 0.002, (-90, 0, 0))
    m.add(barrel, STEEL, vox=0.0058, tris=620, tone=flat(0.86))
    fang = [lock([(math.sin(a) * 0.030, y + math.cos(a) * 0.030, -0.425), (math.sin(a) * 0.046, y + math.cos(a) * 0.046, -0.465), (math.sin(a) * 0.028, y + math.cos(a) * 0.028, -0.500)], [0.010, 0.0085, 0.0015], n=7) for a in (0, 2.09, 4.19)]
    m.add(U(*fang), CLOTH2, vox=0.0048, tris=360, tone=flat(1.05))
    m.add(U(guard_loop(-0.075, 0.012, 0.018, 0.050), lock([(0, 0.022, -0.030), (0, 0.004, -0.026), (0, -0.010, -0.034)], [0.0055, 0.005, 0.0045], n=6)), BRASS, vox=0.0046, tris=360)
    m.bake(reach=0.12).save()


CAST = (halla, jarl, jarl_axe, rimewolf, berg_a, berg_b, ice_spikes, ice_floe, ice_column, ice_cap, snow_pine, longhouse, barrow, ice_door, rune_stone, seal_ice, ram_prow, rimelock)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("FROST DONE")
