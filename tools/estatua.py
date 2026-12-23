#!/usr/bin/env python3
"""Pega os triângulos posados, enche de pedra (grade de cubinhos), alisa e simplifica. Uso: estatua.py pasta"""
import sys, json, glob, os
import numpy as np, fast_simplification as fs
from scipy import ndimage as nd
from skimage.measure import marching_cubes
out = {}; H = 0.0085
for f in sorted(glob.glob(sys.argv[1] + '/*.json')):
    k = os.path.basename(f)[:-5]
    if k == 'pronto': continue
    v = np.array(json.load(open(f)), np.float32).reshape(-1, 3, 3)
    lo = v.min((0, 1)) - 6 * H; sh = np.ceil((v.max((0, 1)) - lo) / H).astype(int) + 7
    g = np.zeros(sh, bool)
    L = np.maximum(np.linalg.norm(v[:, 1] - v[:, 0], axis=1), np.maximum(np.linalg.norm(v[:, 2] - v[:, 0], axis=1), np.linalg.norm(v[:, 2] - v[:, 1], axis=1)))
    for n in range(1, 60):
        s = v[(np.ceil(L / (H * 0.6)).clip(1, 59)).astype(int) == n]
        if not len(s): continue
        for i in range(n + 1):
            for j in range(n + 1 - i):
                p = s[:, 0] + (s[:, 1] - s[:, 0]) * (i / n) + (s[:, 2] - s[:, 0]) * (j / n)
                q = ((p - lo) / H).astype(int); g[q[:, 0], q[:, 1], q[:, 2]] = True
    c = nd.binary_dilation(g, iterations=2)
    c = nd.binary_fill_holes(c)
    c = nd.binary_erosion(c, iterations=1)
    lab, n = nd.label(c); 
    if n > 1: c = lab == (1 + np.argmax(nd.sum(c, lab, range(1, n + 1))))
    s = nd.gaussian_filter(c.astype(np.float32), 0.8)
    p, t, _, _ = marching_cubes(s, 0.5)
    p = p * H + lo
    p, t = fs.simplify(p.astype(np.float32), t.astype(np.int32), target_count=7000, agg=6)
    n = np.zeros_like(p); fn = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    vol = (p[t[:, 0]] * fn).sum()
    if vol > 0: t = t[:, ::-1]      # frente no sentido do relógio
    else: fn = -fn
    for i in range(3): np.add.at(n, t[:, i], fn)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    out[k] = dict(v=np.round(p, 4).ravel().tolist(), n=np.round(n, 3).ravel().tolist(), i=t.ravel().tolist())
    print(k, len(v), '->', len(t), p.min(0), p.max(0))
json.dump(out, open(sys.argv[1] + '/pronto.json', 'w'))
