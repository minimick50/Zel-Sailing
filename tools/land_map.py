"""Draws the land as a map, without Blender: python3 tools/land_map.py out.png [isle ...]
Prints each isle's size, its height, and whether you can walk to the top of it."""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender"))
import lands  # noqa
from land import ISLES


def look(i, step=0.5):
    x0, z0, x1, z1 = i.box()
    X, Z = np.meshgrid(np.arange(x0, x1, step), np.arange(z0, z1, step))
    h = np.maximum(i.top(X, Z), i.was(X, Z))
    for x, z, r, t, g in i.stacks:
        h = np.where(np.hypot(X - x, Z - z) < r, np.maximum(h, t), h)
    return X, Z, h


def reach(i, X, Z, h, step):
    """Walk out from the green: up to 44 degrees, or a hop of 1.3."""
    ok = np.hypot(X, Z) < i.r * 0.6
    lim = math.tan(math.radians(44)) * step
    dry = h > 0.2
    for _ in range(900):
        new = ok.copy()
        for dz, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            o, y = np.roll(ok, (dz, dx), (0, 1)), np.roll(h, (dz, dx), (0, 1))
            new |= o & dry & (h - y < lim)
        for n in (2, 3):
            for dz, dx in ((0, n), (0, -n), (n, 0), (-n, 0)):
                o, y = np.roll(ok, (dz, dx), (0, 1)), np.roll(h, (dz, dx), (0, 1))
                new |= o & dry & (h - y < 1.25) & (np.abs(h - np.roll(h, (-(dz > 0) + (dz < 0), -(dx > 0) + (dx < 0)), (0, 1))) < 0.25)
        if (new == ok).all():
            break
        ok = new
    return ok


def picture(i, step=0.5, k=4):
    X, Z, h = look(i, step)
    gz, gx = np.gradient(h, step)
    n = 1 / np.sqrt(1 + gx * gx + gz * gz)
    light = np.clip((gx * 0.5 + gz * 0.4 + 0.75) * n, 0.15, 1.25)
    c = np.zeros(h.shape + (3,))
    c[:] = (30, 90, 130)
    c[h > -2.0] = (60, 150, 160)
    c[h > 0.0] = (225, 205, 150)
    c[(h > 1.45)] = (120, 170, 85)
    c[(n < 0.72) & (h > 0.0)] = (140, 130, 120)
    W, _ = i.way(X, Z)
    c[(W > 0.6) & (h > 1.0)] = (200, 170, 120)
    c = np.clip(c * np.where(h > 0, light, 1.0)[:, :, None] * (1 + np.clip(h, 0, 20)[:, :, None] * 0.012), 0, 255)
    ok = reach(i, X, Z, h, step)
    im = Image.fromarray(c.astype(np.uint8)).resize((h.shape[1] * k // 2, h.shape[0] * k // 2), Image.BICUBIC)
    d = ImageDraw.Draw(im)
    s = k / 2 / step
    x0, z0 = X[0, 0], Z[0, 0]
    d.ellipse([(-i.r * 0.72 - x0) * s, (-i.r * 0.72 - z0) * s, (i.r * 0.72 - x0) * s, (i.r * 0.72 - z0) * s], outline=(255, 255, 255))
    dry = h > 0
    big = "%.0f x %.0f m, %.0f sq m (was %.0f), top %.1f" % (np.ptp(X[dry]), np.ptp(Z[dry]), dry.sum() * step * step, math.pi * (i.r * 1.06) ** 2, h[dry].max())
    note = ""
    if i.look != (0.0, 0.0):
        a = np.argmin(np.hypot(X - i.look[0], Z - i.look[1]))
        note = "  look-out %.1f m up, %s" % (h.flat[a], "you can walk there" if ok.flat[a] else "NO WAY UP")
        p = ((i.look[0] - x0) * s, (i.look[1] - z0) * s)
        d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], fill=(255, 60, 40))
    d.text((6, 4), "%s  %s" % (i.key, big), fill=(255, 255, 255))
    print("%-10s %s%s" % (i.key, big, note))
    return im


if __name__ == "__main__":
    names = sys.argv[2:] or list(ISLES)
    ims = [picture(ISLES[n]) for n in names]
    W, x, y, row, at = 1900, 0, 0, 0, []
    for im in ims:
        if x + im.width > W:
            x, y, row = 0, y + row + 6, 0
        at.append((x, y))
        x += im.width + 6
        row = max(row, im.height)
    out = Image.new("RGB", (W, y + row), (12, 30, 50))
    for im, p in zip(ims, at):
        out.paste(im, p)
    out.save(sys.argv[1])
