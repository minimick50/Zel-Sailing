"""Straw for a roof Blender's sculpted, whose thatch is one smooth lump: courses of it, laid from the eaves up, each over the
top of the last, with the ends left ragged. Writes over the sculpt; what it was before is kept as <name>_bare.

    python3 tools/make_thatch.py && python3 tools/pack_models.py pl_stilt pl_croft
"""
import os
import shutil
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import pack_models as pm  # noqa
from make_leaves import Heap, spread, unit  # noqa

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sculpts")
DOWN = np.array([0, -1.0, 0])


def wisp(h, p, n, along, L, W, lift, rnd, bright):
    """A handful of straw. Thick where it goes in under the next lot, splayed at the end."""
    s = unit(np.cross(n, along))
    lean = s * rnd.normal(0, 0.06)
    a = p - along * L * 0.45 + n * 0.006
    b = p + along * L * 0.12 + n * lift * 0.75 + lean * L * 0.4
    c = p + along * L * 0.55 + n * lift + lean * L - n * 0.012
    e = [a - s * W * 0.40, a + s * W * 0.40, b - s * W * 0.52, b + n * W * 0.20, b + s * W * 0.52, c - s * W * 0.58, c + n * W * 0.10 + along * L * rnd.uniform(-0.05, 0.08), c + s * W * 0.58]
    k = unit(n + s * 0.42)
    j = unit(n - s * 0.42)
    pts, nrm = e, [j, k, j, n, k, j, n, k]
    br = np.array([0.66, 0.66, 0.88, 1.0, 0.88, 1.0, 1.12, 1.0]) * bright
    h.add(pts, nrm, np.minimum(br, 1.2), [(0, 2, 3), (0, 3, 1), (1, 3, 4), (2, 5, 6), (2, 6, 3), (3, 6, 7), (3, 7, 4)])
    # The cut end of it.
    q = [c - s * W * 0.58, c + n * W * 0.10, c + s * W * 0.58, c - s * W * 0.50 - n * 0.030, c + s * W * 0.50 - n * 0.030]
    h.add(q, [unit(along - n * 0.3)] * 5, bright * 0.72, [(0, 3, 1), (1, 3, 4), (1, 4, 2)])


def thatch(name, slot, L=0.42, W=0.115, gap=0.088, seed=4):
    out, bare = os.path.join(OUT, name + ".glb"), os.path.join(OUT, name + "_bare.glb")
    if not os.path.exists(bare):
        shutil.copy(out, bare)
    m, _ = pm.read_glb(bare)
    P, N, C, T = m["POSITION"].astype(float), m["NORMAL"].astype(float), m["COLOR_0"], m["I"]
    C = C.astype(float) / (255.0 if C.dtype == np.uint8 else 65535.0 if C.dtype == np.uint16 else 1.0)
    kind = np.clip((C[:, 0] * 15.9375).astype(int), 0, 15)
    roof, rest = T[kind[T[:, 0]] == slot], T[kind[T[:, 0]] != slot]
    rnd = np.random.default_rng(seed)
    h = Heap()
    h.add(P, N, 0.5, T)
    a, b, c = P[roof[:, 0]], P[roof[:, 1]], P[roof[:, 2]]
    face = np.cross(b - a, c - a)
    size = np.linalg.norm(face, axis=1)
    up = face[:, 1] / np.maximum(size, 1e-9)
    if up[np.argsort(-size)[: len(size) // 4]].mean() < 0:
        up = -up
    # The top of it, not the underneath.
    top = N[roof].mean(1)[:, 1] > 0.12
    size = size * top
    pick = rnd.choice(len(roof), 90000, p=size / size.sum())
    u, v = rnd.random(90000), rnd.random(90000)
    flip = u + v > 1
    u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
    spots = a[pick] + (b - a)[pick] * u[:, None] + (c - a)[pick] * v[:, None]
    n_ = unit(N[roof[pick]].mean(1))
    lo, hi = spots[:, 1].min(), spots[:, 1].max()
    lit = []

    def lay(g, l, w, lift, some=1.0):
        # In rows, so you can see the courses.
        rows = l * 0.46
        q = spots.copy()
        row = np.floor((q[:, 1] - lo) / rows)
        ok = np.abs((q[:, 1] - lo) / rows - row - 0.5) < 0.30
        idx = np.nonzero(ok)[0]
        keep = idx[spread(spots[idx] * (1, 0.55, 1), g, 9999)]
        for i in keep:
            if rnd.random() > some:
                continue
            n = n_[i]
            al = unit(DOWN - n * (DOWN @ n))
            n0 = h.n
            wisp(h, spots[i], n, al, l * rnd.uniform(0.85, 1.18), w * rnd.uniform(0.85, 1.25), lift * rnd.uniform(0.7, 1.3), rnd, 1.0)
            lit.extend([((spots[i][1] - lo) / (hi - lo), rnd.uniform(0.86, 1.12) * (1.05 if row[i] % 2 else 0.96))] * (h.n - n0))

    n1 = len(h.T)
    lay(gap, L, W, 0.050)
    near = h.T[n1:]
    n2 = len(h.T)
    lay(gap * 2.3, L * 1.5, W * 2.2, 0.060)
    plain = h.T[n2:]
    h.T[n2:] = [np.zeros((0, 3), np.uint32)] * len(plain)
    rgb = np.zeros((h.n, 3))
    rgb[: len(P)] = C[:, :3]
    b_ = np.concatenate(h.C)[len(P):]
    lit = np.array(lit)
    rgb[len(P):, 0] = (slot + 0.5) / 16.0
    rgb[len(P):, 1] = np.clip(b_, 0, 1) * (0.86 + 0.14 * lit[:, 0])
    rgb[len(P):, 2] = 0.5 * lit[:, 1] * np.clip(b_ * 0.35 + 0.65, 0, 1.2)
    h.rgb = np.clip(rgb, 0, 1)
    zero = np.zeros((len(P), 1), np.uint8)
    levels = [t for _, t in pm.lods(P, N, zero, T)] or [T]
    h.far = [(0.030, np.vstack([levels[0]] + plain)), (0.085, levels[0]), (0.26, levels[-1])]
    h.save(name)


if __name__ == "__main__":
    thatch("pl_stilt", 13)
    if "croft" in sys.argv:
        thatch("pl_croft", 13)
