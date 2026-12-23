#!/usr/bin/env python3
"""Costura as roupas como peças separadas do corpo.
Cada peça tem malha própria: folga de verdade, tecido que cai reto do ponto mais largo,
barra com espessura, gola, manga aberta e dobras modeladas. O corpo só empresta os ossos.
Uso: costura.py corpo.json roupas.json scripts/ombro.gd"""
import json, sys
import numpy as np
from scipy.spatial import cKDTree

B = json.load(open(sys.argv[1]))
V = np.array(B["v"]).reshape(-1, 3)
BI = np.array(B["b"], int).reshape(-1, 4)
BW = np.array(B["w"]).reshape(-1, 4)
TAU = 2 * np.pi
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * t
NPHI = 48
PHI = np.arange(NPHI) * TAU / NPHI
DIR = np.stack([np.sin(PHI), np.cos(PHI)], 1)      # (x ou lado, z)


def hull(pts, c):
    """distância do centro até a casca convexa, por direção"""
    h = ((pts - c) @ DIR.T).max(0)
    cs = DIR @ DIR.T
    with np.errstate(divide="ignore"):
        r = np.where(cs > 0.05, h[None, :] / np.maximum(cs, 0.05), 9.0)
    return r.min(1)


def polar(r, a):
    x = (np.asarray(a) / TAU * NPHI) % NPHI
    i = x.astype(int) % NPHI
    f = x - np.floor(x)
    return r[i] * (1 - f) + r[(i + 1) % NPHI] * f


class Prof:
    """raio do corpo por altura, ao redor de um eixo"""
    def __init__(s, lo, hi, sel, cen, axis=1, step=0.01):
        s.lo, s.step = lo, step
        ys = np.arange(lo, hi + step, step)
        o = [0, 2] if axis == 1 else [1, 2]
        s.cen = cen
        s.t = np.stack([hull(VP[sel & (abs(VP[:, axis] - y) < 0.016)][:, o], cen(y)) for y in ys])
        k = np.array([1, 2, 3, 2, 1.]) / 9
        p = np.pad(s.t, ((2, 2), (0, 0)), mode="edge")
        s.t = sum(k[i] * p[i:i + len(ys)] for i in range(5))

    def __call__(s, y, a):
        f = np.clip((y - s.lo) / s.step, 0, len(s.t) - 1.001)
        i = int(f)
        return polar(s.t[i] * (1 - f + i) + s.t[i + 1] * (f - i), a)


ax = abs(V[:, 0])
# medidas tiradas da superfície toda, não só dos vértices (há trechos do braço sem nenhum)
BT = np.array(B["i"]).reshape(-1, 3)
VP = np.concatenate([V] + [V[BT[:, 0]] * i / 6 + V[BT[:, 1]] * j / 6 + V[BT[:, 2]] * (6 - i - j) / 6 for i in range(7) for j in range(7 - i)])
torso = Prof(0.86, 1.36, (abs(VP[:, 0]) < 0.2) & (VP[:, 1] > 0.8), lambda y: np.array([0, -0.025]))
leg = Prof(0.10, 0.92, (VP[:, 0] > -0.002) & (VP[:, 1] < 0.98), lambda y: np.array([0.114, -0.04]))
armc = lambda x: np.array([1.452, -0.072])
arm = Prof(0.22, 0.70, (VP[:, 0] > 0.19) & (VP[:, 1] > 1.2), armc, axis=0)
# ombro e peito: fatias em x, varridas da frente para trás por cima
SW = Prof(0.0, 0.24, (VP[:, 1] > 1.2) & (VP[:, 1] < 1.56), lambda x: np.array([1.33, -0.05]), axis=0)


class Mesh:
    def __init__(s):
        s.v, s.e, s.q, s.edge, s.fold, s.kind = [], [], [], [], [], []

    def add(s, p, ease=0.0, kind=0, fold=0.5, edge=1.0):
        s.v.append(np.array(p, float)); s.e.append(ease); s.kind.append(kind); s.fold.append(fold); s.edge.append(edge)
        return len(s.v) - 1

    def tube(s, rows, closed=True):
        for a, b in zip(rows[:-1], rows[1:]):
            n = len(a)
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                s.q.append((a[i], a[j], b[j], b[i]))


def out_normals(P, Q):
    T = np.array([t for q in Q for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))])
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros_like(P)
    for j in range(3):
        np.add.at(N, T[:, j], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9), T


def neigh(nv, T):
    s = [set() for _ in range(nv)]
    for a, b, c in T:
        s[a] |= {b, c}; s[b] |= {a, c}; s[c] |= {a, b}
    return [np.array(sorted(x)) for x in s]


def smooth(X, nb, it, k, keep=None):
    for _ in range(it):
        Y = np.array([X[n].mean(0) if len(n) else X[i] for i, n in enumerate(nb)])
        Y = X + (Y - X) * k
        if keep is not None:
            Y[keep] = X[keep]
        X = Y
    return X


def weights(P, nb, leglike):
    """pesos copiados do corpo mais próximo e alisados, para o pano dobrar macio"""
    nbn = BI.max() + 1
    F = np.zeros((len(V), nbn))
    for j in range(4):
        np.add.at(F, (np.arange(len(V)), BI[:, j]), BW[:, j])
    ok = np.ones(len(V), bool)
    ok &= ax < 0.70
    ok &= ~((V[:, 1] > 1.56))
    W = np.zeros((len(P), nbn))
    for sd in (1, -1):
        s = ok & (V[:, 0] * sd > -0.012)
        idx = np.where(s)[0]
        d, i = cKDTree(V[idx]).query(P, k=10)
        w = 1 / (d + 0.012) ** 2
        w /= w.sum(1, keepdims=True)
        R = (F[idx][i] * w[..., None]).sum(1)
        m = sm(-0.012, 0.012, P[:, 0] * sd) if leglike else sm(-0.03, 0.03, P[:, 0] * sd)
        W += R * m[:, None]
    if not leglike:
        # manga: braço e antebraço dividem o peso só pela distância até o cotovelo, para a dobra não espirrar
        a = np.abs(P[:, 0]); t = sm(0.25, 0.33, a) * (P[:, 1] > 1.2)
        for sd, up, lo in ((1, 8, 9), (-1, 32, 33)):
            k = (P[:, 0] * sd > 0)
            e = sm(0.463 - 0.030, 0.463 + 0.030, a)
            G = np.zeros_like(W); G[:, up] = 1 - e; G[:, lo] = e
            W = np.where(k[:, None], W * (1 - t[:, None]) + G * t[:, None], W)
    W = smooth(W, nb, 5 if leglike else 1, 0.4)
    o = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, o, 1)
    return o, w / w.sum(1, keepdims=True)


def finish(m, leglike, pre=2):
    P = np.array(m.v)
    N, T = out_normals(P, m.q)
    nb = neigh(len(P), T)
    cnt = {}
    for t in T:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            k = (min(a, b), max(a, b)); cnt[k] = cnt.get(k, 0) + 1
    rim = np.zeros(len(P), bool)
    for (a, b), c in cnt.items():
        if c == 1: rim[a] = rim[b] = True
    kind = np.array(m.kind)
    if pre:
        P = smooth(P, nb, pre, 0.4, rim | (kind == 3))
    # dobras: deslocam o pano para fora na crista e para dentro no vale
    N, T = out_normals(P, m.q)
    N = smooth(N, nb, 2, 0.5); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    F = np.array([f if np.ndim(f) == 0 else f[0] for f in m.fold], float)
    A = np.array([0 if np.ndim(f) == 0 else f[1] for f in m.fold], float)
    P = P + N * ((F - 0.45) * A)[:, None]
    N, T = out_normals(P, m.q)
    # distância até a barra mais próxima, por cima do pano
    edge = np.full(len(P), 9.0)
    edge[np.array(m.edge) < 0.5] = 0
    for _ in range(8):
        for i, n in enumerate(nb):
            if len(n):
                edge[i] = min(edge[i], (edge[n] + np.linalg.norm(P[n] - P[i], axis=1)).min())
    # barra com espessura: a beirada dobra para dentro
    bd = {}
    for t in T:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            if cnt[(min(a, b), max(a, b))] == 1: bd[a] = b
    P, N = list(P), list(N); e = list(m.e); F = list(F); kd = list(kind); edge = list(edge)
    src = list(range(len(P))); side = [1.0] * len(P); T = [tuple(t) for t in T]
    lip, inn = {}, {}
    for a in bd:
        ins = P[a] * 0
        c = [n for n in nb[a] if not rim[n]]
        ins = np.mean([P[n] for n in c], 0) - P[a] if c else -N[a]
        ins = ins / max(np.linalg.norm(ins), 1e-6)
        for tgt, off, nn in ((lip, -N[a] * 0.009 - ins * 0.001, N[a]), (inn, -N[a] * 0.012 + ins * 0.03, -N[a])):
            tgt[a] = len(P)
            P.append(P[a] + off); N.append(nn / np.linalg.norm(nn)); e.append(m.e[a]); F.append(0.3); kd.append(kind[a]); edge.append(0.0 if tgt is lip else 0.02); src.append(a); side.append(1.0 if tgt is lip else 0.0)
    for a, b in bd.items():
        T += [(b, a, lip[a]), (b, lip[a], lip[b]), (lip[b], lip[a], inn[a]), (lip[b], inn[a], inn[b])]
    o, w = weights(np.array([P[i] for i in range(len(kind))]), nb, leglike)
    P = np.array(P); N = np.array(N); T = np.array(T)
    return dict(P=P, N=N, T=T, b=o[src], w=w[src], ease=np.array(e), fold=np.clip(F, 0, 1), kind=np.array(kd), edge=np.minimum(edge, 1.0), side=np.array(side))


def join(gs):
    r = {}; off = 0; T = []
    for g in gs:
        T.append(g["T"] + off); off += len(g["P"])
    for k in ("P", "N", "b", "w", "ease", "fold", "kind", "edge", "side"):
        r[k] = np.concatenate([g[k] for g in gs])
    r["T"] = np.concatenate(T)
    return r


def export(g):
    # o Godot quer a face da frente no sentido horário
    f = lambda a, d=4: [round(float(x), d) for x in np.asarray(a).ravel()]
    return dict(v=f(g["P"]), n=f(g["N"], 3), i=[int(x) for t in g["T"] for x in (t[0], t[2], t[1])], b=[int(x) for x in g["b"].ravel()],
                w=f(g["w"]), ease=f(g["ease"]), fold=f(g["fold"], 3), kind=[int(x) for x in g["kind"]], edge=f(g["edge"]), side=[int(x) for x in g["side"]])


ridge = lambda x: 1 - np.abs(np.sin(x))          # crista fina, vale largo: dobra de desenho


# ---------------------------------------------------------------- calça
def pants(c):
    m = Mesh()
    M = 16; K = 5
    wy, cy = c.get("waist", 1.035), 0.845
    # quadril: y da cintura ao gancho
    ang = np.linspace(0, np.pi, M + 1)               # frente -> esquerda -> costas
    ys = np.linspace(wy, cy, 7)
    hold = None; half = {}
    rings = {1: [], -1: []}
    for r, y in enumerate(ys):
        t = r / 6.0
        base = torso(max(y, 0.87), ang)
        rr = base + mix(0.010, c["hip"], sm(0, 0.8, t))
        hold = rr if hold is None else np.maximum(rr, hold - 0.012)
        rr = hold
        x = np.sin(ang) * rr; z = np.cos(ang) * rr - 0.025
        # gancho fundo no meio da frente e de trás
        dip = 0.0
        pl = ridge(ang * 7.0 + 0.4) * (0.3 + 0.7 * sm(0.0, 0.4, t))
        row = {}
        for sd in (1, -1):
            ids = []
            for i in range(M + 1):
                if sd < 0 and i in (0, M):
                    ids.append(rings[1][-1][i]); continue
                ids.append(m.add([x[i] * sd, y, z[i]], c["hip"] * sm(0, .8, t), 0, (pl[i], 0.010 * c["fold"] * sm(0, 0.35, t)), 1.0))
            rings[sd].append(ids)
    F, Bk = rings[1][-1][0], rings[1][-1][-1]
    cr = [m.add([0, cy + 0.012 * np.sin(np.pi * k / (K + 1)), mix(m.v[Bk][2], m.v[F][2], k / (K + 1))], 0.01) for k in range(1, K + 1)]
    n = M + 1 + K
    hem = c["hem"]; L = 25
    ly = np.concatenate([np.linspace(cy - 0.02, 0.60, 10, endpoint=False), np.linspace(0.60, 0.48, 6, endpoint=False), np.linspace(0.48, hem, L - 16 + int((0.40 - hem) * 20))])
    for sd in (1, -1):
        first = rings[sd][-1] + cr
        a0 = np.array([np.arctan2(m.v[i][0] * sd - 0.114, m.v[i][2] + 0.04) for i in first])
        a0 = np.unwrap(a0)
        a1 = a0[0] + np.arange(n) * TAU / n
        prev = first; top = np.array([m.v[i] for i in first]); hold = None
        rows = [first]
        for r, y in enumerate(ly):
            tt = (r + 1) / 6.0
            a = mix(a0, a1, sm(0, 1, tt))
            up = np.clip((cy - y) / (cy - hem), 0, 1)
            d = y - hem
            ez = np.interp(up, [0, 0.35, 0.7, 1.0], c["leg"])
            base = leg(y, a)
            rr = base + ez
            hold = rr if hold is None else np.maximum(rr, hold - c["fall"] * abs(ly[r] - ly[r - 1]))
            rr = hold
            if c["cuff"] is not None:                 # barra franzida: o pano sobra em cima e aperta embaixo
                g = sm(0.0, 0.075, d)
                rr = mix(base + c["cuff"], rr + c["blouse"] * np.exp(-((d - 0.095) / 0.055) ** 2), g)
            x = 0.114 + np.sin(a) * rr; z = -0.04 + np.cos(a) * rr
            x = np.maximum(x, 0.007 + 0.012 * up)
            w0 = sm(0.0, 1.0, tt)
            x = mix(np.array([abs(p[0]) for p in top]), x, w0) if tt < 1 else x
            z = mix(top[:, 2], z, w0) if tt < 1 else z
            # dobras: diagonais na coxa, amontoado na barra, sanfona atrás do joelho
            bk = 0.5 - 0.5 * np.cos(a)
            dg = ridge(y * 9.0 + a * 1.5 + 0.6 * np.sin(y * 13)) * sm(0, 0.2, up) * (1 - sm(0.12, 0.03, d) * 0.6)
            kn = ridge(y * 42.0 + np.sin(a) * 1.4) * np.exp(-((y - 0.55) / 0.07) ** 2) * bk
            cf = ridge(d * 46.0 + a * 1.0 + 0.7 * np.sin(a * 3)) * sm(0.17, 0.09, d) * sm(0.0, 0.02, d)
            f = np.clip(dg * 0.55 + kn * 0.8 + cf * 0.95 + 0.1, 0, 1)
            amp = c["fold"] * (0.014 * sm(0, 0.15, up) + 0.012 * (cf > 0.02) * sm(0.17, 0.1, d)) * sm(0.0, 0.03, d)
            ids = [m.add([x[i] * sd, y, z[i]], float(rr[i] - base[i]), 0, (float(f[i]), float(amp[i])), 0.0 if r == len(ly) - 1 else 1.0) for i in range(n)]
            rows.append(ids)
        if sd > 0:
            m.tube([q[::1] for q in rings[1]], False); m.tube(rows)
        else:
            m.tube([q[::-1] for q in rings[-1]], False); m.tube([q[::-1] for q in rows])
    return finish(m, True)


def boots(c):
    """cano da bota: peça à parte, com boca larga"""
    m = Mesh(); n = 16
    for sd in (1, -1):
        rows = []
        ys = np.linspace(c["top"], 0.13, 8)
        for r, y in enumerate(ys):
            t = r / 7
            a = np.arange(n) * TAU / n
            rr = leg(y, a) + mix(0.020, 0.007, sm(0, 0.5, t)) + (0.006 if r < 2 else 0)
            f = ridge(y * 60 + a) * sm(0.24, 0.16, y)
            rows.append([m.add([sd * (0.114 + np.sin(a[i]) * rr[i]), y + (0.018 * np.cos(a[i]) if r < 3 else 0), -0.04 + np.cos(a[i]) * rr[i]], 0.004, 2, (float(f[i]), 0.006), 0.0 if r == 0 else 1.0) for i in range(n)])
        m.tube(rows if sd > 0 else [q[::-1] for q in rows])
    return finish(m, True, 0)


def belt(c):
    m = Mesh(); n = 34; h = c["h"]; rows = []
    prof = [(-0.5, 0.0), (-0.36, 0.010), (0, 0.013), (0.36, 0.010), (0.5, 0.0)]
    for r, (v, o) in enumerate(prof[::-1]):
        ids = []
        for i in range(n):
            a = i * TAU / n
            y = c["y"] + v * h + 0.010 * np.cos(a)
            rr = float(np.asarray(torso(max(y, 0.87), np.array([a])))[0]) + c["off"] + o
            f = ridge(v * 9 + np.sin(a * 2) * 1.2)
            ids.append(m.add([np.sin(a) * rr, y, np.cos(a) * rr - 0.025], 0.0, 3, (float(f), 0.004), 0.0 if abs(v) == 0.5 else 1.0))
        rows.append(ids)
    m.tube(rows)
    g = finish(m, True, 0)
    if c.get("knot"):
        # nó: duas voltas de pano, no lado
        k = Mesh(); a = c["knot"]
        y = c["y"]; rr = float(torso(y, np.array([a]))[0]) + c["off"] + 0.022
        C = np.array([np.sin(a) * rr, y, np.cos(a) * rr - 0.025]); o = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([np.cos(a), 0, -np.sin(a)])
        for rot, R, H in ((0.5, 0.030, 0.052), (-0.7, 0.024, 0.060)):
            u = s * np.cos(rot) + np.array([0, 1, 0]) * np.sin(rot); w = np.cross(o, u)
            rows = []
            for r, v in enumerate(np.linspace(1, -1, 5)):
                q = np.sqrt(max(0, 1 - (v * 0.93) ** 2))
                rows.append([k.add(C + w * v * H * 0.5 + (u * np.cos(b) * 1.15 + o * np.sin(b) * 0.7) * R * (0.35 + 0.65 * q), 0, 3, 0.7) for b in np.arange(10) * TAU / 10])
            k.tube(rows)
        g2 = finish(k, True, 0)
        # confere o lado das faces
        cen = g2["P"].mean(0)
        if ((g2["P"] - cen) * g2["N"]).sum() < 0:
            g2["N"] *= -1; g2["T"] = g2["T"][:, ::-1]
        g = join([g, g2])
    return g


# ---------------------------------------------------------------- parte de cima
def top(c):
    m = Mesh()
    XA = 0.205; H = 3; S = 3; xn = c["neck"]
    xs = np.concatenate([np.linspace(0, xn, H + 2), np.linspace(xn, XA, S + 1)[1:]])      # colunas do meio até a cava
    nx = len(xs); KS = 3                                                                  # vértices embaixo da cava
    hem = c["hem"]; YJ = 1.33
    gap = c.get("open", 0.0)
    ez = c["ease"]
    belt_y = c.get("belt")

    def ring(y, a):
        return torso(min(y, 1.33), a)

    RL = 15
    lows = np.linspace(hem, YJ, RL)
    # raio que cai reto do peito para baixo
    AF = np.linspace(0, np.pi, 65)
    R = np.zeros((RL, 65)); hold = None
    for r in range(RL - 1, -1, -1):
        y = lows[r]
        rr = ring(y, AF) + ez * mix(0.55, 1.0, sm(1.33, 1.24, y))
        if hold is not None:
            rr = np.maximum(rr, hold - c["fall"] * (lows[1] - lows[0]))
        if not belt_y:                                # solta por cima da calça
            rr = np.maximum(rr, ring(y, AF) + (c['over'] + 0.012) * sm(*c.get('drop', (1.06, 0.99)), y))
        hold = rr
        if belt_y:                                    # estufa e entra no cinto
            k = sm(belt_y + 0.015, belt_y + 0.10, y)
            rr = mix(ring(y, AF) + 0.012, rr + c.get("puff", 0.0) * np.exp(-((y - belt_y - 0.085) / 0.05) ** 2), k)
        R[r] = rr
    rad = lambda r, a: np.interp(a, AF, R[r])

    # caminho da coluna x do peito (frente s=+1, costas s=-1) até a costura do ombro
    def sweep(x, s, n=26):
        ph = np.linspace(0, np.pi / 2 * 0.98, n)
        # direções no plano (altura, z): frente 0 -> cima
        dd = np.where(s > 0, np.pi / 2 - (np.pi / 2 - ph), 0)
        al = (np.pi / 2 - (np.pi / 2 - ph)) if s > 0 else -(ph * 0 + 0) - ph
        # DIR = (sen->altura, cos->z)
        A = ph if s > 0 else np.pi - ph
        rr = SW(x, A) + mix(ez * 0.55, 0.012, sm(0.2, 1.3, ph))
        P = np.stack([np.full(n, x), 1.33 + np.sin(A) * rr, -0.05 + np.cos(A) * rr], 1)
        return P

    def seam(x):
        a, b = sweep(x, 1)[-1], sweep(x, -1)[-1]
        return (a + b) / 2

    neck_front, neck_back = c["nf"], c["nb"]
    RU = 8
    cols = {}
    def column(ix, sg, s):
        """lista de índices, da barra até a gola/ombro"""
        x = xs[ix]
        jx = x if not (gap and s > 0) else mix(gap + 0.012, XA, x / XA)
        P = sweep(jx, s)
        P[-1] = seam(jx)
        # ângulo da coluna no anel do tronco
        zj = P[0][2]
        aj = np.arctan2(jx, zj + 0.025)
        cor = 0.98 if s > 0 else np.pi - 0.98
        frac = x / XA
        if gap and s > 0:
            aL = mix(0.30, cor, frac)
        else:
            aL = mix(0, cor, frac) if s > 0 else mix(np.pi, cor, frac)
        low = []
        for r in range(RL - 1):
            y = lows[r]; t = sm(0.60, 1.0, r / (RL - 1))
            a = aL
            rr = rad(r, a)
            p = np.array([np.sin(a) * rr, y, np.cos(a) * rr - 0.025])
            q = np.array([jx, y, 0.0])
            # no alto a coluna já anda pelo x certo
            q[2] = P[0][2] + (np.cos(aj) * (rad(r, aj) - rad(RL - 1, aj)))
            low.append(mix(p, q, t))
        path = np.array(low + list(P))
        yn = neck_front if s > 0 else neck_back
        full = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        send = full[-1]
        if x < xn - 1e-6 and not (gap and s > 0):
            f = x / xn
            ys_ = path[-1][1]
            yt = mix(yn[0], ys_, f ** yn[1])
            ab = np.where(path[:, 1] >= yt)[0]
            k = max(ab[0], 1)
            u = np.clip((yt - path[k - 1][1]) / max(path[k][1] - path[k - 1][1], 1e-6), 0, 1)
            send = full[k - 1] + u * (full[k] - full[k - 1])
        sj = min(full[RL - 1], 0.84 * send)
        at = np.concatenate([np.linspace(0, sj, RL), sj + (send - sj) * np.linspace(0, 1, RU + 1)[1:]])
        out = np.stack([np.interp(at, full, path[:, j]) for j in range(3)], 1)
        ids = []
        for r, p in enumerate(out):
            y = p[1]
            an = np.arctan2(p[0], p[2] + 0.025)
            d = y - (belt_y or hem)
            pf = ridge(d * 34 + an * 2.0 + np.sin(an * 5)) * sm(0.14, 0.05, d) * (1.0 if belt_y else 0.25)
            # tensão: saem da axila para o peito e para a cintura
            ten = ridge((p[1] - 1.30 + abs(p[0]) * 0.9) * 26.0 + 0.8) * sm(0.06, 0.17, abs(p[0])) * sm(1.42, 1.34, y) * sm(1.05, 1.2, y)
            vt = ridge(an * 6.0 + y * 5.0) * sm(1.25, 1.1, y) * (0.3 if belt_y else 0.9)
            f = min(1.0, 0.1 + pf * 0.9 + ten * 0.7 + vt * 0.5)
            am = c["fold"] * (0.012 * sm(1.4, 1.3, y)) * (sm(0.0, 0.03, d) if belt_y else 1.0)
            ed = 1.0
            if r == 0 or (r == len(out) - 1 and x < xn - 1e-6) or (gap and s > 0 and ix == 0): ed = 0.0
            if gap and s > 0 and r == len(out) - 1 and x <= xn: ed = 0.0
            e_ = ez * sm(1.5, 1.3, y) + 0.004
            ids.append(m.add([p[0] * sg, p[1], p[2]], e_, 1, (float(f), float(am)), ed))
        return ids

    for sg in (1, -1):
        for s in (1, -1):
            for ix in range(nx):
                if sg < 0 and ix == 0 and not (gap and s > 0):
                    cols[(sg, s, ix)] = cols[(1, s, 0)]; continue
                cols[(sg, s, ix)] = column(ix, sg, s)
        # costura do ombro: frente e costas dividem os mesmos pontos
        for ix in range(nx):
            if xs[ix] >= xn - 1e-6:
                b, f = cols[(sg, -1, ix)][-1], cols[(sg, 1, ix)][-1]
                p = (m.v[b] + m.v[f]) / 2
                m.v[f] = p
                if ix > 0 or xn == 0: cols[(sg, -1, ix)][-1] = f
                else: m.v[b] = p
        # lado do corpo, embaixo da cava
        cf, cb = cols[(sg, 1, nx - 1)], cols[(sg, -1, nx - 1)]
        sides = []
        for k in range(1, KS + 1):
            t = k / (KS + 1); ids = []
            for r in range(RL):
                pf, pb = m.v[cf[r]], m.v[cb[r]]
                a = mix(0.98, np.pi - 0.98, t); rr = rad(r, a); y = lows[r]
                p = np.array([np.sin(a) * rr * sg, y, np.cos(a) * rr - 0.025])
                q = mix(pf, pb, t) + np.array([0.022 * np.sin(np.pi * t) * sg, 0, 0])
                p = mix(p, q, sm(0.75, 1.0, r / (RL - 1)))
                if r == RL - 1: p[1] -= 0.030 * np.sin(np.pi * t)
                d = y - (belt_y or hem)
                an = a
                f = min(1.0, 0.1 + ridge(d * 34 + an * 2 + np.sin(an * 5)) * sm(0.14, 0.05, d) * (0.9 if belt_y else 0.2) + ridge(an * 6.0 + y * 5.0) * sm(1.25, 1.1, y) * (0.2 if belt_y else 0.5))
                ids.append(m.add(p, ez, 1, (float(f), float(c["fold"] * 0.012 * (sm(0, 0.03, d) if belt_y else 1.0))), 0.0 if r == 0 else 1.0))
            sides.append(ids)
        # faces da frente, de trás e do lado
        def strip(a, b, flip):
            for r in range(min(len(a), len(b)) - 1):
                q = (a[r], b[r], b[r + 1], a[r + 1])
                m.q.append(q if not flip else q[::-1])
        for ix in range(nx - 1):
            strip(cols[(sg, 1, ix)], cols[(sg, 1, ix + 1)], sg < 0)
            strip(cols[(sg, -1, ix)], cols[(sg, -1, ix + 1)], sg > 0)
        ch = [cf[:RL]] + sides + [cb[:RL]]
        for a, b in zip(ch[:-1], ch[1:]):
            strip(a, b, sg < 0)
        # cava e manga
        loop = cf[RL - 1:] + cb[RL - 1:-1][::-1] + [k[RL - 1] for k in sides[::-1]]
        n = len(loop)
        if c["sleeve"] <= XA + 0.02:
            for i in loop: m.edge[i] = 0.0
            continue
        x1 = c["sleeve"]; cnt = max(4, int((x1 - XA) / 0.022))
        L0 = np.array([m.v[i] for i in loop])
        cx = armc(0.3)
        a0 = np.unwrap(np.arctan2(L0[:, 1] - cx[0], L0[:, 2] - cx[1]))
        dr = 1.0 if a0[-1] > a0[0] else -1.0
        a1 = np.mean(a0 - dr * np.arange(n) * TAU / n) + dr * np.arange(n) * TAU / n
        rows = [loop]
        for r in range(1, cnt + 1):
            t = r / cnt; x = mix(XA, x1, t)
            a = mix(a0, a1, sm(0, 0.5, t))
            base = arm(max(x, 0.225), a)
            es = mix(c["se"][0], c["se"][1], t)
            nb_ = np.exp(-((x - 0.463) / 0.075) ** 2)
            es = es * (1 - 0.8 * nb_ * sm(-0.3, 0.9, np.cos(a))) + 0.022 * np.exp(-((x - 0.463) / 0.05) ** 2) * sm(0.1, 1.0, -np.cos(a))   # na dobra some por dentro e sobra no cotovelo
            d = x1 - x
            rr = base + es
            if c.get("cuff"):
                rr = mix(base + 0.008, rr + 0.012 * np.exp(-((d - 0.07) / 0.035) ** 2), sm(0.0, 0.06, d))
            y = cx[0] + np.sin(a) * rr; z = cx[1] + np.cos(a) * rr
            w = sm(0, min(1.0, 0.075 / (x1 - XA)), t)
            y = mix(L0[:, 1], y, w); z = mix(L0[:, 2], z, w)
            bk = 0.5 + 0.5 * np.cos(a)
            el = ridge(x * 44 + a) * np.exp(-((x - 0.463) / 0.06) ** 2)
            dg = ridge(x * 15 + a * 1.5) * 0.6
            cf_ = ridge(d * 60 + a + np.sin(a * 2)) * sm(0.12, 0.05, d) * (1.0 if c.get("cuff") else 0.0)
            f = np.clip(0.1 + dg + el * 0.5 + cf_ * 0.6, 0, 1)
            am = c["fold"] * np.minimum(0.011, 0.3 * es + 0.001) * sm(0, 0.02, d)
            flare = c.get("hang", 0.0) * t ** 2
            rows.append([m.add([sg * x, y[i] - flare * max(0.0, -np.sin(a[i])), z[i]], float(es[i]), 4, (float(f[i]), float(am[i])), 0.0 if r == cnt else 1.0) for i in range(n)])
        # sentido
        if sg < 0: rows = [q[::-1] for q in rows]
        i0, i1, j0 = rows[0][0], rows[0][1], rows[1][0]
        q = np.cross(m.v[rows[1][1]] - m.v[j0], m.v[rows[min(2, len(rows) - 1)][0]] - m.v[j0]) if len(rows) > 2 else np.cross(m.v[i1] - m.v[i0], m.v[j0] - m.v[i0])
        rad_ = m.v[j0] - np.array([m.v[j0][0], cx[0], cx[1]])
        if np.dot(q, rad_) < 0: rows = [q_[::-1] for q_ in rows]
        m.tube(rows)
    return finish(m, False, 2)


# ---------------------------------------------------------------- o que segura capa e mochila no corpo
_tree = cKDTree(VP)


def skin_point(p):
    """ponto da pele mais próximo e a direção para fora"""
    d, i = _tree.query(p, k=1)
    q = VP[i]
    c = np.array([q[0] * 0.55, 1.36, -0.05]) if q[1] > 1.2 else np.array([0, q[1], -0.03])
    n = q - c
    return q, n / np.linalg.norm(n)


def shoulder(x, z=None, y=None, back=True):
    """pele em cima do ombro na distância x: por z (olhando de cima) ou por y (nas costas ou na frente)"""
    s = VP[(abs(VP[:, 0] - x) < 0.012) & (VP[:, 1] > 1.2) & (VP[:, 1] < 1.62)]
    if z is not None:
        k = s[abs(s[:, 2] - z) < 0.012]
        return np.array([x, k[:, 1].max(), z])
    k = s[abs(s[:, 1] - y) < 0.012]
    return np.array([x, y, k[:, 2].min() if back else k[:, 2].max()])


def cord(path, rad, kind, off, closed=False, n=7):
    """tubo fino que acompanha a pele, com os mesmos ossos dela"""
    m = Mesh()
    P = np.array(path, float)
    t = np.linspace(0, len(P) - 1, (len(P) - 1) * 4 + 1)
    from scipy.interpolate import CubicSpline
    C = CubicSpline(np.arange(len(P)), P)(t)
    for i, p in enumerate(C):
        q, o = skin_point(p)
        gap = (p - q) @ o
        if gap < off:
            C[i] = p + o * (off - gap)
    rows = []
    for i, p in enumerate(C):
        tg = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]; tg /= np.linalg.norm(tg)
        _, o = skin_point(p); x = np.cross(tg, o); x /= np.linalg.norm(x); y = np.cross(x, tg)
        rows.append([m.add(p + (x * np.cos(a) * rad[0] + y * np.sin(a) * rad[1]), 0, kind, 0.7) for a in np.arange(n) * TAU / n])
    m.tube(rows)
    g = finish(m, False, 0)
    c = g["P"] - np.array([C[np.argmin(((C - p) ** 2).sum(1))] for p in g["P"]])
    if (c * g["N"]).sum() < 0:
        g["N"] *= -1; g["T"] = g["T"][:, ::-1]
    g["edge"][:] = 1.0
    return g


def ball(p, r, kind, off):
    m = Mesh(); q, o = skin_point(np.array(p)); c = q + o * (off + r * 0.25)
    x = np.cross(o, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, o); rows = []
    for b in np.linspace(0.05, np.pi - 0.05, 7):
        rows.append([m.add(c + (x * np.cos(a) + y * np.sin(a)) * np.sin(b) * r + o * np.cos(b) * r * 0.6, 0, kind, 0.7) for a in np.arange(10) * TAU / 10])
    m.tube(rows); g = finish(m, False, 0)
    if ((g["P"] - c) * g["N"]).sum() < 0:
        g["N"] *= -1; g["T"] = g["T"][:, ::-1]
    g["edge"][:] = 1.0
    return g


def yoke():
    """os três primeiros degraus da capa em cima da pele: pescoço e frente do ombro, alto do ombro, alto das costas"""
    xs = np.linspace(0, 0.165, 12); rows = []
    for x in xs:
        z = np.interp(x, [0.0, 0.055, 0.085, 0.12, 0.165], [-0.125, -0.118, 0.0, 0.030, 0.030])
        a = shoulder(x, y=1.560) if x < 0.08 else shoulder(x, z=z)
        b = shoulder(x, z=np.interp(x, [0, 0.055, 0.085, 0.165], [-0.146, -0.140, -0.100, -0.080]))
        if x < 0.08:
            b = shoulder(x, y=1.520)      # não sobe pelo pescoço
        c = shoulder(x, y=1.468)
        rows.append([a, b, c])
    P = np.array(rows).reshape(-1, 3)
    o, w = weights(P, [np.array([i]) for i in range(len(P))], False)
    N = np.array([skin_point(p)[1] for p in P])
    return xs, P, N, o, w


def write_yoke(path):
    xs, P, N, o, w = yoke()
    r = ["# gerado por tools/costura.py: pele do ombro onde a capa se prende (x de 0 a 0,165; três degraus)", "# cada linha: ponto, direção para fora, ossos e pesos", "const STEP := %.4f" % (xs[1] - xs[0]), "const P := ["]
    for i in range(len(P)):
        r.append("	[Vector3(%.4f, %.4f, %.4f), Vector3(%.3f, %.3f, %.3f), [%s], [%s]]," % (*P[i], *N[i], ", ".join(str(int(b)) for b in o[i]), ", ".join("%.3f" % q for q in w[i])))
    open(path, "w").write("\n".join(r) + "\n]\n")


def harness(off):
    xs, P, N, _, _ = yoke()
    a = P.reshape(-1, 3, 3)[:, 0]
    side = lambda s: a * np.array([s, 1, 1])
    neck = np.concatenate([side(-1)[::-1][::2], side(1)[1::2]])
    e = a[-1]
    chest = [(-e[0], e[1], e[2]), (-0.12, 1.44, 0.10), (-0.05, 1.412, 0.125), (0, 1.405, 0.12), (0.05, 1.412, 0.125), (0.12, 1.44, 0.10), tuple(e)]
    return join([cord(neck, (0.013, 0.013), 3, off + 0.008), cord(chest, (0.008, 0.008), 3, off + 0.007), ball(e, 0.027, 3, off + 0.004), ball(e * np.array([-1, 1, 1]), 0.027, 3, off + 0.004)])


def straps(off):
    gs = []
    for s in (1, -1):
        p = [shoulder(0.10, y=1.40), shoulder(0.105, y=1.47), shoulder(0.115, z=-0.09), shoulder(0.12, z=0.0), shoulder(0.125, y=1.44, back=False), shoulder(0.13, y=1.36, back=False), shoulder(0.145, y=1.27, back=False), (0.185, 1.21, 0.0), (0.165, 1.18, -0.08), (0.11, 1.17, -0.11)]
        gs.append(cord([np.array(q) * np.array([s, 1, 1]) for q in p], (0.021, 0.008), 3, off + 0.007))
    return join(gs)


# folgas em metros. leg = folga em coxa, meia coxa, joelho, barra
P0 = dict(hip=0.030, leg=[0.035, 0.050, 0.055, 0.050], fall=0.10, cuff=0.018, blouse=0.030, hem=0.36, fold=1.0)
CUTS = {
    0: dict(top=dict(hem=0.985, belt=1.0, puff=0.016, ease=0.022, fall=0.16, neck=0.078, nf=(1.455, 2.2), nb=(1.515, 2.0), sleeve=0.335, se=(0.022, 0.034), fold=1.0),
            leg=dict(P0), belt=dict(y=1.0, h=0.085, off=0.022, knot=0.75), boot=dict(top=0.41)),
    1: dict(top=dict(hem=0.88, drop=(1.09, 1.02), ease=0.030, fall=0.10, neck=0.085, open=0.055, nf=(1.4, 2.0), nb=(1.51, 2.0), sleeve=0.0, fold=1.0),
            leg=dict(P0, leg=[0.040, 0.062, 0.070, 0.062], blouse=0.034), belt=dict(y=0.975, h=0.075, off=0.010), boot=dict(top=0.41)),
    2: dict(top=dict(hem=0.90, ease=0.022, fall=0.14, neck=0.118, nf=(1.385, 2.6), nb=(1.45, 2.6), sleeve=0.0, fold=1.0),
            leg=dict(P0, leg=[0.036, 0.052, 0.062, 0.060], cuff=0.016, blouse=0.030, hem=0.19), boot=None),
    3: dict(top=dict(hem=0.985, belt=1.0, puff=0.010, ease=0.016, fall=0.20, neck=0.072, nf=(1.475, 2.2), nb=(1.52, 2.0), sleeve=0.31, se=(0.016, 0.022), fold=0.7),
            leg=dict(P0, hip=0.022, leg=[0.026, 0.036, 0.040, 0.036], blouse=0.022), belt=dict(y=1.0, h=0.06, off=0.018), boot=dict(top=0.41)),
    4: dict(top=dict(hem=0.96, ease=0.014, fall=0.25, neck=0.070, nf=(1.485, 2.2), nb=(1.525, 2.0), sleeve=0.665, se=(0.014, 0.016), cuff=True, fold=0.6),
            leg=dict(P0, hip=0.016, leg=[0.018, 0.024, 0.028, 0.026], blouse=0.016, cuff=0.014), boot=dict(top=0.41)),
    5: dict(top=None, leg=dict(P0, waist=1.06, hip=0.040, leg=[0.050, 0.078, 0.088, 0.080], fall=0.05, cuff=0.016, blouse=0.034, hem=0.17),
            belt=dict(y=1.03, h=0.12, off=0.016, knot=0.75), boot=None),
    6: dict(top=dict(hem=0.985, belt=1.0, puff=0.022, ease=0.030, fall=0.12, neck=0.092, nf=(1.205, 0.85), nb=(1.50, 2.0), sleeve=0.50, se=(0.032, 0.070), hang=0.03, fold=1.1),
            leg=dict(P0, hip=0.030, leg=[0.040, 0.062, 0.070, 0.062], blouse=0.034, hem=0.20), belt=dict(y=1.0, h=0.10, off=0.026, knot=-0.55), boot=None),
    7: dict(top=dict(hem=0.985, belt=1.0, puff=0.018, ease=0.026, fall=0.14, neck=0.074, nf=(1.465, 2.0), nb=(1.52, 2.0), sleeve=0.655, se=(0.026, 0.034), cuff=True, fold=1.0),
            leg=dict(P0), belt=dict(y=1.0, h=0.055, off=0.020), boot=dict(top=0.41)),
}
if __name__ == "__main__":
    out = {}
    for k, c in CUTS.items():
        low = [pants(c["leg"])]
        if c.get("boot"): low.append(boots(c["boot"]))
        if c.get("belt"): low.append(belt(c["belt"]))
        out["%d_baixo" % k] = export(join(low))
        if c["top"]:
            out["%d_cima" % k] = export(top(dict(c["top"], over=c["leg"]["hip"] + (0.01 if k == 1 else 0))))
    for nm, off in (("nu", 0.0), ("vestido", 0.028)):
        out["capa_" + nm] = export(harness(off))
        out["alcas_" + nm] = export(straps(off))
    if len(sys.argv) > 3:
        write_yoke(sys.argv[3])
    json.dump(out, open(sys.argv[2], "w"))
