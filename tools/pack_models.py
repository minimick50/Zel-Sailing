"""Turns sculpts (.glb) into the small .msh files the game loads (scripts/msh.gd).

    python3 tools/pack_models.py                 every sculpt in sculpts/
    python3 tools/pack_models.py mags pudding    just these

Needs: pip install numpy brotli meshoptimizer

A .msh is a little-endian u32 (unpacked size), then Brotli data holding: u32 header
length, a JSON header, and the raw buffers Godot 4.3 keeps for a mesh surface, so
loading is one unpack and no per-vertex work. Positions are rounded to about a tenth
of a millimetre and normals to about a tenth of a degree; triangles and points are
put in the order a graphics card reads fastest; lower-detail index lists are added
for seeing the thing from far away.
"""
import glob
import json
import os
import struct
import sys

import brotli
import meshoptimizer as mo
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, OUT = os.path.join(ROOT, "sculpts"), os.path.join(ROOT, "models")
VERTEX, NORMAL, TANGENT, COLOR, UV, CUSTOM0, BONES, WEIGHTS, INDEX = 1, 2, 4, 8, 16, 1 << 6, 1 << 10, 1 << 11, 1 << 12
HALVES = 3 << 13     # CUSTOM0 kept as four half floats
COMPRESSED, VERSION = 1 << 29, 1 << 35
STEP = 0.00015     # metres
KEEP = 0.8         # and only if every colour keeps this much of its surface
CARE = 4.0         # a simpler version is only used once its error is this many times too small to see
CTYPE = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_glb(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), d[28 + n:]

    def get(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t, w = CTYPE[a["componentType"]], WIDTH[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = v.get("byteStride", w * t().itemsize)
        raw = np.lib.stride_tricks.as_strided(np.frombuffer(b, np.uint8, offset=o), (a["count"], w * t().itemsize), (step, 1))
        return np.ascontiguousarray(raw).view(t).reshape(-1, w)

    name = os.path.basename(path)[:-4]
    nodes = [x for x in j["nodes"] if "mesh" in x]
    node = next((x for x in nodes if x.get("name") == name), nodes[-1])
    p = j["meshes"][node["mesh"]]["primitives"][0]
    m = {k: get(i) for k, i in p["attributes"].items()}
    m["I"] = get(p["indices"]).reshape(-1, 3).astype(np.uint32)
    # Some bring their own far-off versions, after the real thing.
    own = j["meshes"][node["mesh"]].get("extras") or {}
    if "tris" in own:
        ends = np.cumsum(own["tris"])
        m["far"] = [(e, m["I"][a:b].copy()) for e, a, b in zip(own["coarse"], ends[:-1], ends[1:])]
        m["I"] = m["I"][:ends[0]]
    bones = []
    if "skin" in node:
        ids = j["skins"][node["skin"]]["joints"]
        up = {c: i for i, x in enumerate(j["nodes"]) for c in x.get("children", [])}
        for i in ids:
            bones.append([j["nodes"][i]["name"], ids.index(up[i]) if up.get(i) in ids else -1, [round(float(v), 6) for v in j["nodes"][i].get("translation", [0, 0, 0])]])
        order = [k for k, _ in enumerate(bones)]
        assert all(b[1] < k for k, b in zip(order, bones)), "%s: a bone comes before its parent" % name
    return m, bones


def octa(n):
    n = n / np.maximum(np.abs(n).sum(1), 1e-12)[:, None]
    o = n[:, :2].copy()
    low = n[:, 2] < 0
    s = np.where(n[:, :2] >= 0, 1.0, -1.0)
    o[low] = ((1.0 - np.abs(n[:, [1, 0]])) * s)[low]
    return o * 0.5 + 0.5


def u16(x):
    return np.clip(np.round(x * 65535.0), 0, 65535).astype(np.uint16)


def weld(*cols):
    """Rows that are the same in every column: (first row of each kind, kind of each row)."""
    x = np.ascontiguousarray(np.hstack([np.ascontiguousarray(c).view(np.uint8).reshape(len(c), -1) for c in cols]))
    _, first, inv = np.unique(x.view(np.dtype((np.void, x.shape[1]))).ravel(), return_index=True, return_inverse=True)
    return first, inv.ravel()


def tidy(t):
    return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]


def cached(t, n):
    out = np.zeros(t.size, np.uint32)
    mo.optimize_vertex_cache(out, t.ravel().astype(np.uint32), t.size, n)
    return out.reshape(-1, 3)


def lods(P, N, group, T, care=CARE):
    """[(error in metres, triangles)] at falling detail. Points that share a place are
    simplified as one, then each corner takes whichever of them faces the right way."""
    first, kind = weld(P.astype(np.float32), group)
    W = P[first].astype(np.float32)
    base = tidy(kind[T].astype(np.uint32))
    if len(base) < 60:
        return []
    order = np.argsort(kind, kind="stable")
    start = np.searchsorted(kind[order], np.arange(len(first)))
    count = np.bincount(kind, minlength=len(first))
    scale = mo.simplify_scale(np.ascontiguousarray(W))
    paint = group[first].ravel()

    def area(t):
        """How much surface each colour has: thin cords and glazing bars can shut up to nothing without straying a millimetre."""
        a = np.linalg.norm(np.cross(W[t[:, 1]] - W[t[:, 0]], W[t[:, 2]] - W[t[:, 0]]), axis=1)
        return np.bincount(paint[t[:, 0]], a, 256)

    whole = area(base)
    least = whole * np.where(whole < whole.sum() * 0.02, 0.3, KEEP)     # a button may shrink; a net may not
    out, had = [], len(T)
    for part in (0.5, 0.2, 0.07) if len(T) < 4000 else (0.5, 0.2, 0.07, 0.02):
        goal = max(int(len(T) * part), 12) * 3
        dst, err = np.zeros(base.size, np.uint32), np.zeros(1, np.float32)
        n = mo.simplify(dst, base.ravel(), np.ascontiguousarray(W), target_index_count=goal, target_error=0.12, result_error=err)
        t = dst[:n].reshape(-1, 3)
        if len(t) < 6 or len(t) > had * 0.8 or (area(t) < least).any():
            continue
        had = len(t)
        fn = np.cross(W[t[:, 1]] - W[t[:, 0]], W[t[:, 2]] - W[t[:, 0]])
        fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]
        flat, face = t.ravel(), np.repeat(fn, 3, 0)
        best, score = order[start[flat]], np.full(len(flat), -9.0)
        for k in range(int(count.max())):
            ok = count[flat] > k
            v = order[np.minimum(start[flat] + k, len(order) - 1)]
            s = np.where(ok, (N[v] * face).sum(1), -9.0)
            best, score = np.where(s > score, v, best), np.maximum(s, score)
        out.append((max(float(err[0]) * scale * care, 1e-5), tidy(best.reshape(-1, 3).astype(np.uint32))))
        if len(t) <= 24:
            break
    return out


def lumps(P, T):
    """Which lump each triangle's part of. Points in the same place are the same point."""
    _, at = np.unique(np.round(P / max(np.ptp(P, axis=0).max(), 1e-6) * 2e5).astype(np.int64), axis=0, return_inverse=True)
    t = at.reshape(-1)[T]
    root = np.arange(at.max() + 1)
    while True:
        low = root[t].min(1)
        new = root.copy()
        for c in range(3):
            np.minimum.at(new, t[:, c], low)
        new = new[new]
        if (new == root).all():
            return root[t[:, 0]], t
        root = new


def inside_out(P, T, shut=1.0):
    """Closed lumps with less than nothing in them: you'd be looking at the inside of the far wall. (its triangles, middle)
    One with an open end might be a lining, and meant: shut=0.8 finds those too, but somebody'll have to look."""
    which, t = lumps(P, T)
    order = np.argsort(which, kind="stable")
    out = []
    for ids in np.split(order, np.flatnonzero(np.diff(which[order])) + 1):
        if len(ids) < 4:
            continue
        k, q = t[ids], P[T[ids]]
        e = np.sort(np.concatenate((k[:, [0, 1]], k[:, [1, 2]], k[:, [2, 0]])), 1)
        _, n = np.unique(e[:, 0].astype(np.int64) * (t.max() + 1) + e[:, 1], return_counts=True)
        q = q - q.reshape(-1, 3).mean(0)
        size = np.prod(np.maximum(np.ptp(q.reshape(-1, 3), axis=0), 1e-9))
        if (n % 2 == 0).mean() >= shut and (q[:, 0] * np.cross(q[:, 1], q[:, 2])).sum() / 6 < -0.02 * size:
            out.append((ids, P[T[ids]].reshape(-1, 3).mean(0)))
    return out


def pack(path):
    m, bones = read_glb(path)
    P, N, T = m["POSITION"].astype(np.float64), m["NORMAL"].astype(np.float64), m["I"].copy()
    for t in [T] + [t for _, t in m.get("far", [])]:
        for ids, _ in inside_out(P, t):
            f = np.cross(P[t[ids, 1]] - P[t[ids, 0]], P[t[ids, 2]] - P[t[ids, 0]])
            if t is T and (N[t[ids]].sum(1) * f).sum() > 0:
                N[np.unique(t[ids])] *= -1
            t[ids] = t[ids][:, ::-1]
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
    flat = not bones and "TEXCOORD_0" not in m
    lo, size = P.min(0), np.maximum(np.ptp(P, 0), 1e-5)
    head = {}
    fmt = VERTEX | NORMAL | TANGENT | INDEX | VERSION
    if flat:
        step = max(STEP, size.max() / 65535.0)
        q = np.minimum(np.round((P - lo) / step) * step / size, 1.0)
        P = lo + q * size
        # Any turn that takes +z to the normal will do, so take the one whose axis lies flat: two numbers, not three.
        turn = np.round(np.arctan2(-N[:, 0], N[:, 1]) / (2 * np.pi) * 2048) / 2048 * 2 * np.pi
        ang = np.round(np.arccos(np.clip(N[:, 2], -1, 1)) / np.pi * 1024) / 1024
        turn = np.where((ang == 0) | (ang == 1), np.where(ang == 1, turn, 0.0), turn)
        axis = np.stack((np.cos(turn), np.sin(turn), np.zeros(len(N))), 1)
        V = np.hstack((u16(q), np.clip(np.round((ang * 0.5 + 0.5) * 65535), 32769, 65535).astype(np.uint16)[:, None]))
        Q = u16(octa(axis))
        fmt |= COMPRESSED
    else:
        step = 8192.0 if size.max() < 3.0 else 4096.0
        P = np.round(P * step) / step
        V = P.astype(np.float32)
        lo, size = V.min(0), np.maximum(np.ptp(V, 0), 1e-5)
        n10 = np.round(octa(N) * 1023) / 1023
        Q = np.hstack((u16(n10), np.full((len(N), 2), 32768, np.uint16)))
    attr = []
    if "COLOR_0" in m:
        c = m["COLOR_0"]
        if c.dtype != np.uint8:
            c = np.round(c / (65535.0 if c.dtype == np.uint16 else 1.0) * 255).astype(np.uint8)
        if c.shape[1] == 3:
            c = np.hstack((c, np.full((len(c), 1), 255, np.uint8)))
        # Baked shade and brightness in steps of one part in 128.
        c = c.copy()
        c[:, 1:3] = np.where(c[:, 1:3] > 253, 255, (c[:, 1:3].astype(int) + 1) // 2 * 2)
        attr.append(c)
        fmt |= COLOR
    if "TEXCOORD_0" in m:
        attr.append(np.round(m["TEXCOORD_0"] * 8192).astype(np.float32) / np.float32(8192))
        fmt |= UV
    if "_REST" in m:
        r = np.hstack((np.round(m["_REST"] * 512) / 512, np.zeros((len(P), 1)))).astype(np.float16)
        attr.append(r)
        fmt |= CUSTOM0 | HALVES
    skin = []
    if bones:
        w = m["WEIGHTS_0"].astype(np.float64)
        w = np.round(w / np.maximum(w.sum(1), 1e-9)[:, None] * 255)
        w[np.arange(len(w)), w.argmax(1)] += 255 - w.sum(1)
        b = np.where(w > 0, m["JOINTS_0"], 0)
        skin = [b.astype(np.uint16), u16(w / 255.0)]
        fmt |= BONES | WEIGHTS
    # Join points that came out the same, then sort triangles and points for the graphics card.
    first, kind = weld(V, Q, *attr, *skin)
    T = tidy(kind[T].astype(np.uint32))
    T = cached(T, len(first))
    far = [(e, tidy(kind[t].astype(np.uint32))) for e, t in m.get("far", [])]
    seen = np.full(len(first), 1 << 40)
    for at, t in enumerate([T] + [t for _, t in far]):
        np.minimum.at(seen, t.ravel(), np.arange(t.size) + (at << 24))
    order = np.argsort(seen, kind="stable")
    order = order[:int((seen < (1 << 40)).sum())]
    rank = np.zeros(len(first), np.uint32)
    rank[order] = np.arange(len(order))
    T, pick = rank[T], first[order]
    V, Q, P, N = V[pick], Q[pick], P[pick], N[pick]
    attr, skin = [a[pick] for a in attr], [s[pick] for s in skin]
    n = len(pick)
    it = np.uint16 if n < 65536 else np.uint32
    group = attr[0][:, :1] if "COLOR_0" in m else np.zeros((n, 1), np.uint8)
    # A rock's only got light and shade on its points, not paint, so it's all one colour as far as this goes.
    grey = "COLOR_0" in m and (attr[0][:, 3] == 230).all()
    if grey:
        group = np.zeros((n, 1), np.uint8)
    # Sculpts wind their triangles the other way round from Godot.
    levels = [(e, cached(t, n)[:, [0, 2, 1]].astype(it)) for e, t in ([(e, rank[t]) for e, t in far] or lods(P, N, group, T, 1.7 if grey else CARE))]
    T = T[:, [0, 2, 1]]
    row = lambda cols: b"" if not cols else np.hstack([np.ascontiguousarray(c).view(np.uint8).reshape(n, -1) for c in cols]).tobytes()
    parts = {"vertex_data": V.tobytes() + Q.tobytes(), "attribute_data": row(attr), "skin_data": row(skin), "index_data": T.astype(it).tobytes()}
    head = {"format": fmt, "n": n, "i": int(T.size), "box": [float(x) for x in (*lo, *size)], "sizes": [len(parts[k]) for k in ("vertex_data", "attribute_data", "skin_data", "index_data")],
            "lods": [[round(e, 6), int(t.nbytes)] for e, t in levels]}
    if bones:
        head["bones"] = bones
        box = []
        for k in range(int(skin[0].max()) + 1):
            on = ((skin[0] == k) & (skin[1] > 0)).any(1)
            box.append([round(float(x), 5) for x in (*P[on].min(0), *np.maximum(np.ptp(P[on], 0), 1e-5))] if on.any() else [0, 0, 0, -1, -1, -1])
        head["bone_boxes"] = box
    h = json.dumps(head, separators=(",", ":")).encode()
    raw = struct.pack("<I", len(h)) + h + b"".join(parts.values()) + b"".join(t.tobytes() for _, t in levels)
    data = struct.pack("<I", len(raw)) + brotli.compress(raw, quality=11, lgwin=22)
    name = os.path.basename(path)[:-4]
    with open(os.path.join(OUT, name + ".msh"), "wb") as f:
        f.write(data)
    return name, len(data), n, len(T), len(m["POSITION"])


if __name__ == "__main__":
    want = sys.argv[1:]
    files = sorted(glob.glob(os.path.join(SRC, "*.glb")))
    files = [f for f in files if not want or os.path.basename(f)[:-4] in want]
    from multiprocessing import Pool
    with Pool() as pool:
        done = pool.map(pack, files, chunksize=2)
    print("%d models, %.2f MB, %d points (was %d), %d triangles" % (len(done), sum(d[1] for d in done) / 1e6, sum(d[2] for d in done), sum(d[4] for d in done), sum(d[3] for d in done)))
