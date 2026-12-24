"""Works out what the game needs to know about the land besides its shape: python3 tools/make_land_data.py

Writes land/isles.dat: deflated, holding a u32 length, a JSON table, then raw numbers. For each isle
its coastlines, a wall for boats, how far the shore is at each bearing, the height of the ground
every metre, and where things grow. Then one map of how far every bit of sea is from a beach.
"""
import hashlib
import inspect
import json
import math
import os
import struct
import sys
import zlib

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.append(os.path.join(ROOT, "tools", "blender"))
import lands  # noqa
from land import DEEP, ISLES, n2, seg, sm

BOX, PX = 900.0, 768
BEARINGS = 90


def loops(X, Z, V, at):
    """Closed outlines of where V crosses `at` (V under it is inside)."""
    F = V - at
    F = np.where(np.abs(F) < 1e-6, 1e-6, F)
    nz, nx = F.shape
    nxt = {}

    def edge(a, b):
        t = F[a] / (F[a] - F[b])
        return (float(X[a] + (X[b] - X[a]) * t), float(Z[a] + (Z[b] - Z[a]) * t))
    pts = {}
    for i in range(nz - 1):
        for j in range(nx - 1):
            c = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            s = [F[q] < 0 for q in c]
            if all(s) or not any(s):
                continue
            cross = []
            for k in range(4):
                a, b = c[k], c[(k + 1) % 4]
                if s[k] != s[(k + 1) % 4]:
                    key = (min(a, b), max(a, b))
                    pts[key] = edge(*key)
                    cross.append((key, s[k]))
            # Land on the left as you go round.
            outs = [k for k, inside in cross if inside]
            ins = [k for k, inside in cross if not inside]
            if len(outs) == 2:
                order = [k for k, _ in cross]
                for o in outs:
                    n = order[(order.index(o) + 1) % 4]
                    nxt[o] = n
            else:
                nxt[outs[0]] = ins[0]
    out = []
    left = set(nxt)
    while left:
        k0 = k = next(iter(left))
        ring = []
        while k in left:
            left.discard(k)
            ring.append(pts[k])
            k = nxt.get(k)
            if k is None:
                break
        if k == k0 and len(ring) > 5:
            out.append(np.array(ring))
    return out


def thin(P, tol):
    """Fewer points, never more than tol from where the line was."""
    P = np.vstack((P, P[:1]))
    keep = np.zeros(len(P), bool)
    keep[[0, len(P) // 2, -1]] = True
    todo = [(0, len(P) // 2), (len(P) // 2, len(P) - 1)]
    while todo:
        a, b = todo.pop()
        if b - a < 2:
            continue
        q, d = P[a + 1:b] - P[a], P[b] - P[a]
        L = math.hypot(*d)
        off = np.abs(q[:, 0] * d[1] - q[:, 1] * d[0]) / L if L > 1e-6 else np.hypot(q[:, 0], q[:, 1])
        m = int(np.argmax(off))
        if off[m] > tol:
            keep[a + 1 + m] = True
            todo += [(a, a + 1 + m), (a + 1 + m, b)]
    return P[keep][:-1]


def out_all(i, X, Z):
    """How far out to sea, counting the stacks and the feet of the arches."""
    D = i.out(X, Z)[0]
    for x, z, r, h, g in i.stacks:
        D = np.minimum(D, np.hypot(X - x, Z - z) - r * 1.15)
    for a, b, h, w in i.arches:
        for p in (a, b):
            D = np.minimum(D, np.hypot(X - p[0], Z - p[1]) - w * 1.35)
    return D


def _line(x, z, pts):
    best = 1e9
    for p, q in zip(pts[:-1], pts[1:]):
        dx, dz = q[0] - p[0], q[1] - p[1]
        t = min(max(((x - p[0]) * dx + (z - p[1]) * dz) / (dx * dx + dz * dz), 0), 1)
        best = min(best, math.hypot(x - p[0] - t * dx, z - p[1] - t * dz))
    return best


def grow(i, g, only=None, got=()):
    """Where the trees, stones, grass, flowers and beach odds and ends go: [kind, x, y, z, turn, size].
    only: just round this quarter, and not on top of what's got there already."""
    x0, z0, x1, z1 = i.box(1.0)
    if only:
        p0, cr, _, _, _, p1, _ = only
        x0, z0, x1, z1 = min(p0[0], p1[0]) - cr - 7, min(p0[1], p1[1]) - cr - 7, max(p0[0], p1[0]) + cr + 7, max(p0[1], p1[1]) + cr + 7
    got, what = list(got), []
    big = i.r > 7

    def try_(n, kind, gap, ok, size, x0=x0, z0=z0, x1=x1, z1=z1):
        made = 0
        for _ in range(n * 14):
            if made >= n:
                break
            x, z = g.uniform(x0, x1), g.uniform(z0, z1)
            q = np.array([x, x + 0.6, x - 0.6, x, x]), np.array([z, z, z, z + 0.6, z - 0.6])
            if math.hypot(x, z) < i.r * 0.80:
                continue
            if only and kind in (0, 1) and _line(x, z, [p0, (p1[0] + 0.001, p1[1])]) < cr + 0.8:
                continue      # that's for houses
            h = i.top(*q)
            D, new = i.out(q[0][:1], q[1][:1])
            slope = max(abs(h[1] - h[2]), abs(h[3] - h[4])) / 1.2
            way = i.way(q[0][:1], q[1][:1])[0][0]
            if new[0] < 0.9 or way > 0.02 or not ok(float(h[0]), slope, -float(D[0]), x, z):
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < (gap + c) ** 2 for a, b, c in got):
                continue
            got.append((x, z, gap * 0.5))
            what.append([kind, round(x, 2), round(float(h[0]), 2), round(z, 2), round(g.uniform(0, 6.28), 2), round(size(g), 2)])
            made += 1
    area = float((np.maximum(i.top(*np.meshgrid(np.arange(x0, x1), np.arange(z0, z1))), 0) > 0.5).sum())
    groves = lambda x, z: float(n2(np.array([x]), np.array([z]), 0.045, i.seed + 20.0)[0])
    near_top = lambda x, z: i.look != (0.0, 0.0) and math.hypot(x - i.look[0], z - i.look[1]) < 3.4
    flat = lambda h, s, d, x, z: h > 1.5 and s < 0.42 and d > 3.6 and not near_top(x, z)
    trees = int(area / 105 * i.wood)
    dry = lambda x, z: all(math.hypot(x - a, z - b) > r * 1.25 for a, b, r, y, deep in i.pools) and all(_line(x, z, pts) > w + 1.2 for pts, w in i.rivers) and all(min(math.hypot(x - q[0], z - q[1]) for q in (pts[0], pts[-1])) > r + 2.5 for pts, r in i.tunnels)
    deep_in = lambda x, z: any(math.hypot(x - a, z - b) < r for a, b, r in i.forests)
    try_(trees, 0, 2.3, lambda h, s, d, x, z: flat(h, s, d, x, z) and dry(x, z) and not deep_in(x, z) and groves(x, z) > -0.15, lambda q: q.uniform(4.2, 7.4))
    for a, b, r in [] if only else i.forests:
        try_(int(r * r * 0.15), 0, 1.6, lambda h, s, d, x, z: flat(h, s, d, x, z) and dry(x, z) and math.hypot(x - a, z - b) < r, lambda q: q.uniform(5.6, 9.5), a - r, b - r, a + r, b + r)
    try_(int(area / 85), 1, 1.5, lambda h, s, d, x, z: d > 0.8 and h > 0.3 and (s > 0.25 or q_() < 0.3) and not near_top(x, z), lambda q: 0.45 + 1.15 * q.random() ** 2)
    try_(int(area / (17 if big else 14) * min(i.meadow, 1.5)), 2, 0.7, lambda h, s, d, x, z: flat(h, s, d, x, z) and dry(x, z), lambda q: 1.0)
    try_(int(area / 40 * i.meadow), 3, 0.7, lambda h, s, d, x, z: flat(h, s, d, x, z) and dry(x, z) and groves(z, x) > 0.0, lambda q: q.uniform(1.0, 1.4))
    try_(int(area / 48), 4, 0.9, lambda h, s, d, x, z: 0.45 < h < 1.25 and s < 0.4 and 0.8 < d < 3.4, lambda q: q.uniform(0.8, 1.25))
    return what


q_ = np.random.default_rng(3).random


def sow(key):
    """Slow, so what comes out is kept in build/sown until the recipe or this file changes."""
    i = ISLES[key]
    mark = hashlib.md5((repr(sorted(vars(i).items())) + inspect.getsource(grow) + inspect.getsource(sys.modules[type(i).__module__])).encode()).hexdigest()[:12]
    kept = os.path.join(ROOT, "build", "sown", "%s_%s.json" % (key, mark))
    if os.path.exists(kept):
        with open(kept) as f:
            return json.load(f)
    what = grow(i.bare(), np.random.default_rng(int(i.seed * 77)))
    if i.quarters:
        # Whatever's still at the height it grew at stays exactly where it was.
        at = np.array([[q[1], q[3]] for q in what])
        h, new = i.top(at[:, 0], at[:, 1]), i.way(at[:, 0], at[:, 1])[0]
        room = np.min([seg(at[:, 0], at[:, 1], q[0], q[5])[0] - q[1] for q in i.quarters], 0)
        what = [q for q, y, w, d in zip(what, h, new, room) if abs(y - q[2]) < 0.12 and w < 0.05 and (d > 1.0 or q[0] > 1)]
        for k, one in enumerate(i.quarters):
            what += grow(i, np.random.default_rng(int(i.seed * 77) + 1 + k), one, [(q[1], q[3], 0.8) for q in what])
    os.makedirs(os.path.dirname(kept), exist_ok=True)
    with open(kept, "w") as f:
        json.dump(what, f)
    return what


if __name__ == "__main__":
    table, raw = {}, b""
    ax = (np.arange(PX) + 0.5) / PX * BOX - BOX / 2
    WX, WZ = np.meshgrid(ax, ax)
    sea = np.full((PX, PX), 60.0)
    from multiprocessing import Pool
    with Pool() as pool:
        grown = dict(zip(ISLES, pool.map(sow, list(ISLES), chunksize=1)))
    for key, i in ISLES.items():
        x0, z0, x1, z1 = [math.floor(v) for v in i.box(9.0)]
        X, Z = np.meshgrid(np.arange(x0, x1 + 0.01, 0.75), np.arange(z0, z1 + 0.01, 0.75))
        D = out_all(i, X, Z)
        shore = [thin(p, 0.22) for p in loops(X, Z, D, 0.0)]
        wall = [thin(p, 0.35) for p in loops(X, Z, D, 0.9)]
        ring = np.vstack(shore)
        a = np.arctan2(ring[:, 1], ring[:, 0])
        dense = np.vstack([np.vstack([p + (np.roll(p, -1, 0) - p) * t for t in np.linspace(0, 1, 12, endpoint=False)]) for p in shore])
        a, d = np.arctan2(dense[:, 1], dense[:, 0]), np.hypot(dense[:, 0], dense[:, 1])
        far = np.zeros(BEARINGS)
        np.maximum.at(far, (np.floor((a / (2 * math.pi) % 1.0) * BEARINGS)).astype(int) % BEARINGS, d)
        far = np.where(far < 0.1, i.r * 1.06, far)
        far = np.maximum(far, np.maximum(np.roll(far, 1), np.roll(far, -1)) * 0.96)
        GX, GZ = np.meshgrid(np.arange(x0, x1 + 1.0), np.arange(z0, z1 + 1.0))
        H = np.maximum(i.top(GX, GZ), i.was(GX, GZ))
        for x, z, r, h, g in i.stacks:
            H = np.where(np.hypot(GX - x, GZ - z) < r * 0.9, np.maximum(H, h), H)
        h16 = np.round(np.clip(H, DEEP, 60) * 100).astype("<i2")
        things = grown[key]
        table[key] = {"at": list(i.at), "r": i.r, "shore": [np.round(p, 2).ravel().tolist() for p in shore], "wall": [np.round(p, 2).ravel().tolist() for p in wall],
                      "far": np.round(far, 1).tolist(), "grid": [x0, z0, GX.shape[1], GX.shape[0]], "from": len(raw), "grow": things, "look": list(i.look), "path": [[round(v, 2) for q in pts[::2] + pts[-1:] for v in q] for pts, w in i.paths], "pools": [list(p) for p in i.pools], "rivers": [[w] + [v for q in pts for v in q] for pts, w in i.rivers]}
        raw += h16.tobytes()
        if key == "storm":
            table[key]["late"] = True      # not there till it's wanted
            continue
        cx, cz = i.at
        m = (WX > cx + x0 - 40) & (WX < cx + x1 + 40) & (WZ > cz + z0 - 40) & (WZ < cz + z1 + 40)
        sea[m] = np.minimum(sea[m], out_all(i, WX[m] - cx, WZ[m] - cz))
        print("%-10s %2d coasts, %3d wall posts, %3d things" % (key, len(shore), sum(len(p) for p in wall), len(things)))
    shallow = 255 * (1 - sm(0.0, 13.0, sea))
    close = 255 * np.clip(1 - (sea + 3.0) / 18.0, 0, 1)
    table["sea"] = {"from": len(raw), "px": PX, "box": BOX}
    raw += np.stack((shallow, close), -1).round().astype(np.uint8).tobytes()
    js = json.dumps(table, separators=(",", ":")).encode()
    data = struct.pack("<I", len(js)) + js + raw
    os.makedirs(os.path.join(ROOT, "land"), exist_ok=True)
    with open(os.path.join(ROOT, "land", "isles.dat"), "wb") as f:
        f.write(struct.pack("<I", len(data)) + zlib.compress(data, 9))
    print("%.0f KB" % (os.path.getsize(os.path.join(ROOT, "land", "isles.dat")) / 1024))
