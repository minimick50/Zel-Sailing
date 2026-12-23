# Carves the land in lands.py: one mesh an isle (land_<name>), with ledges in the cliffs, sea
# stacks and arches. COLOR.r says what's special about a spot (0 nothing, 1 a trodden path), and the
# rest of the paint is worked out in the game from the slope and the height.
#   blender -b --python make_land.py -- --only home,gull
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
import lands  # noqa
from land import ISLES, n2, sm, smin as mix_min


def stack(i, k, x, z, r, h, grass):
    """A pillar of rock that the rest of the cliff has left behind."""
    def fn(p):
        y = p[:, 1]
        t = np.clip((y + 5.0) / (h + 5.0), 0, 1)
        a = np.arctan2(p[:, 2] - z, p[:, 0] - x)
        R = r * (1.32 - 0.42 * t + 0.10 * np.sin(y * 2.1 + k) + 0.05 * np.sin(y * 4.7 + k * 2.0) + 0.09 * np.sin(a * 3.0 + k + y * 0.25) + 0.05 * np.sin(a * 5.0 + k * 3.0))
        side = np.hypot(p[:, 0] - x - 0.05 * r * np.sin(y * 0.9 + k), p[:, 2] - z) - R
        lid = y - h - 0.12 * r * np.sin(a * 2.0 + k) * np.clip(np.hypot(p[:, 0] - x, p[:, 2] - z) / r, 0, 1)
        if not grass:
            lid = lid + 0.9 * np.hypot(p[:, 0] - x, p[:, 2] - z)
        return -mix_min(-side, -lid, 0.25)
    return F(fn)


def arch(i, k, a, b, h, w):
    """Up from one foot, over, and down to the other."""
    n = 15
    pts = []
    for t in np.linspace(0, 1, n):
        up = math.sin(math.pi * t) ** 0.62
        pts.append((a[0] + (b[0] - a[0]) * t, -4.0 + (h - w * 0.6 + 4.0) * up, a[1] + (b[1] - a[1]) * t))
    rs = [w * (1.7 - 1.0 * math.sin(math.pi * t) ** 0.5) for t in np.linspace(0, 1, n)]
    f = U(*[cap(pts[j], pts[j + 1], rs[j], rs[j + 1]) for j in range(n - 1)], k=0.3)
    return f.plus(lambda p: 0.16 * w * np.sin(p[:, 1] * 2.4 + k) + 0.13 * w * np.sin(p[:, 0] * 1.7 + p[:, 2] * 1.3 + k) - 0.10 * w * np.sin(p[:, 1] * 5.3 + p[:, 0]))


def carve(key):
    i = ISLES[key]
    x0, z0, x1, z1 = i.box(5.0)
    tall = max([1.9 + h[2] * 1.12 for h in i.hills] + [1.9 + h[3] * 1.12 for h in i.hills] + [2.2] + [s[3] + 0.6 for s in i.stacks] + [a[2] + 0.6 for a in i.arches] + [p[2] + 1.0 for w in i.paths for p in w[0]])

    def ground(p):
        y = p[:, 1]
        d = (y - i.top(p[:, 0], p[:, 2], y)) * 0.55
        for k, (x, z, r, h, g) in enumerate(i.stacks):
            q = stack(i, k * 1.7 + i.seed, x, z, r, h, g)(p)
            d = np.minimum(d, q)
        for k, (a, b, h, w) in enumerate(i.arches):
            d = mix_min(d, arch(i, k + i.seed, a, b, h, w)(p), 0.35)
        for pts, r in i.tunnels:
            hole = np.full(len(p), 1e9)
            for a, b in zip(pts[:-1], pts[1:]):
                # Flat underfoot, round overhead.
                q0, q1 = np.array((a[0], a[2], a[1])), np.array((b[0], b[2], b[1]))
                v = q1 - q0
                t = np.clip(((p - q0) @ v) / (v @ v), 0, 1)
                c = q0 + t[:, None] * v
                up = p[:, 1] - c[:, 1]
                side = np.hypot(p[:, 0] - c[:, 0], p[:, 2] - c[:, 2]) + 0.25 * n2(p[:, 0], p[:, 2] + p[:, 1], 0.12, i.seed + 18.0)
                tube = np.hypot(side, np.maximum(up - r * 0.45, 0.0)) - r
                hole = np.minimum(hole, np.maximum(tube, -up))
            d = -mix_min(-d, hole, 0.3)
        return d
    f = F(ground)
    vox = i.vox
    P, Q = net(f, (x0, -4.7, z0), (x1, tall + 0.8, z1), vox, 2)
    # Only what shows: not under the green, nor where the old beach is already there on top.
    M = P[Q].mean(1)
    old = np.hypot(M[:, 0], M[:, 2])
    under = (old < i.r * 0.735) | (M[:, 1] < i.was(M[:, 0], M[:, 2]) - 0.42) & (old < i.r * 1.5) | (M[:, 1] < -4.35)
    Q = Q[~under]
    keep = np.unique(Q)
    back = np.full(len(P), -1)
    back[keep] = np.arange(len(keep))
    P, Q = P[keep], back[Q]
    area = 0.5 * np.linalg.norm(np.cross(P[Q[:, 2]] - P[Q[:, 0]], P[Q[:, 3]] - P[Q[:, 1]]), axis=1).sum()
    want = int(np.clip(area * 2.6, 1200, i.most))
    P, T = thin(P, Q, want)
    P, N, T = shade(f, P, T, 46.0)
    m = Model("land_" + key)
    W, Y = i.way(P[:, 0], P[:, 2])
    trod = (W > 0.55) & (np.abs(P[:, 1] - Y) < 0.6) & (N[:, 1] > 0.6)
    for pts, r in i.tunnels:
        for a, b in zip(pts[:-1], pts[1:]):
            t = np.clip(((P[:, 0] - a[0]) * (b[0] - a[0]) + (P[:, 2] - a[1]) * (b[1] - a[1])) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2), 0, 1)
            off = np.hypot(P[:, 0] - a[0] - t * (b[0] - a[0]), P[:, 2] - a[1] - t * (b[1] - a[1]))
            trod |= (off < r + 0.6) & (np.abs(P[:, 1] - a[2] - t * (b[2] - a[2])) < 0.7) & (N[:, 1] > 0.6)
    m.raw(P, N, T, trod.astype(np.uint8))
    m.bake(rays=40, reach=5.0, strength=0.85).save()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else list(ISLES):
        carve(name)
    print("LAND DONE")
