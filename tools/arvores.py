#!/usr/bin/env python3
# Árvores de verdade: o galho cresce atrás da luz (colonização do espaço), engrossa pelo que sustenta, e a folha nasce no raminho.
# Sai um .bin por espécie e distância; tools/arvores.gd transforma em malha. uso: arvores.py PASTA
import numpy as np, sys, os
from scipy.spatial import cKDTree
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
SO = [int(x) for x in os.environ.get("SO", "0,1,2,3,4,5,6,7").split(",")]
e_pontas = 4; PONTA = 0.02
UP = np.array([0., 1., 0.])
def un(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

def dentro(rng, lobos, n):
    vol = np.array([l[1][0] * l[1][1] * l[1][2] for l in lobos]); q = rng.choice(len(lobos), n, p=vol / vol.sum())
    d = un(rng.normal(size=(n, 3))) * (rng.random((n, 1)) ** 0.42)      # mais pontos perto da casca: é lá que há luz
    return np.array([lobos[i][0] for i in q]) + d * np.array([lobos[i][1] for i in q])

def cresce(rng, tronco, alvos, passo=0.15, alcance=1.6, mata=0.30, cai=0.0, voltas=260):
    P = [np.array(p, float) for p in tronco]; pai = [-1] + list(range(len(P) - 1)); D = [UP.copy() for _ in P]
    A = alvos.copy()
    for _ in range(voltas):
        if len(A) < 6: break
        ar = np.array(P); d, i = cKDTree(ar).query(A, distance_upper_bound=alcance)
        ok = np.isfinite(d)
        if not ok.any():
            alcance *= 1.5
            if alcance > 12: break
            continue
        novo = 0
        for no in np.unique(i[ok]):
            dv = un(A[ok][i[ok] == no] - ar[no]).sum(0)
            dv = un(un(dv) + D[no] * 0.55 + rng.normal(size=3) * 0.16 + UP * cai)
            p = ar[no] + dv * passo
            if np.min(np.linalg.norm(ar - p, axis=1)) < passo * 0.45: continue
            P.append(p); pai.append(int(no)); D.append(dv); novo += 1
        d, _i = cKDTree(np.array(P)).query(A); A = A[d > mata]
        if novo == 0: alcance *= 0.8; mata *= 1.15
        if alcance < 0.3: break
    return np.array(P), np.array(pai)

def grossura(P, pai, fino, e, topo):
    n = len(P); r = np.zeros(n); fi = np.zeros(n, int)
    for i in range(1, n): fi[pai[i]] += 1
    e = np.log((fi == 0).sum()) / np.log(topo / fino)      # do raminho ao pé, a grossura fecha com quantas pontas a árvore tem
    s = np.where(fi == 0, fino ** e, 0.0)
    for i in range(n - 1, 0, -1): s[pai[i]] += s[i]
    r = s ** (1 / e); global PONTA; PONTA = (fino ** e * e_pontas) ** (1 / e) * 1.001; return r, fi

def cadeias(pai, r):
    n = len(pai); f = [[] for _ in range(n)]
    for i in range(1, n): f[pai[i]].append(i)
    out = []; pilha = [(0, -1)]
    while pilha:
        i, de = pilha.pop(); c = [de] if de >= 0 else []; c.append(i)
        while f[i]:
            g = sorted(f[i], key=lambda x: -r[x]); i = g[0]; pilha += [(x, c[-1]) for x in g[1:]]; c.append(i)
        out.append(c)
    return out

class Malha:
    def __init__(s, k): s.k = k; s.v = []; s.n = []; s.c = []; s.u = []; s.w = []; s.i = []; s.t = 0
    def poe(s, v, n, c, u, w, i): s.v.append(v); s.n.append(n); s.c.append(c); s.u.append(u); s.w.append(w); s.i.append(i + s.t); s.t += len(v)
    def salva(s, nome):
        v, n, c, u, w, i = [np.concatenate(x) for x in (s.v, s.n, s.c, s.u, s.w, s.i)]
        with open(f"{OUT}/{nome}.bin", "wb") as f:
            f.write(np.array([len(v), len(i)], "<i4").tobytes()); f.write(v.astype("<f4").tobytes()); f.write(un(n).astype("<f4").tobytes()); f.write(np.clip(c, 0, 1).astype("<f4").tobytes()); f.write(u.astype("<f4").tobytes()); f.write(w.astype("<f4").tobytes()); f.write(i.astype("<i4").tobytes())
        print(nome, "vertices", len(v), "triangulos", len(i) // 3, "altura", round(float(v[:, 1].max()), 2))

def galho(M, P, r, ch, lados, corte, pula, raiz=0.0, ao=None):
    for c in ch:
        c = [x for j, x in enumerate(c) if r[x] > corte or j < 1]
        if len(c) < 2: continue
        q = [c[0]] + c[1:-1][pula - 1::pula] + [c[-1]] if len(c) > 2 else c
        p = P[q]; rr = r[q].copy()
        if c[0] != 0: rr[0] = min(rr[0], rr[1] * 1.25)
        rr[-1] *= 0.45
        m = lados if rr.max() > 0.10 else max(lados // 2, 3)
        t = un(np.gradient(p, axis=0)); x = un(np.cross(t[0], [0.3, 0.1, 1.0])); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        a = np.arange(m + 1) / m * 2 * np.pi; V = []; N = []; U = []
        for j in range(len(p)):
            x = un(x - t[j] * x.dot(t[j])); y = np.cross(t[j], x)
            k = np.ones(m + 1)
            if raiz and c[0] == 0 and p[j][1] < 1.1:      # raiz que abre no pé
                h = max(0.0, 1.0 - max(p[j][1], 0) / 1.1) ** 2.2; k = 1 + raiz * h * (0.65 + 0.55 * np.cos(a * 5 + 0.7) + 0.25 * np.cos(a * 3))
            nn = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y
            V.append(p[j] + nn * (rr[j] * k)[:, None]); N.append(nn); U.append(np.stack([a / (2 * np.pi) * max(round(rr.max() * 7), 1), np.full(m + 1, L[j] * 1.1)], 1))
        V = np.concatenate(V); I = []
        for j in range(len(p) - 1):
            for s in range(m):
                b = j * (m + 1) + s; I += [b, b + m + 1, b + m + 2, b, b + m + 2, b + 1]
        o = ao(V)[0] if ao else np.ones(len(V))
        M.poe(V, np.concatenate(N), np.tile([0.5, 0.5, (M.k + 0.5) / 8, 0.0], (len(V), 1)), np.concatenate(U), np.stack([o, np.zeros(len(V))], 1), np.array(I))

# a luz que chega a cada ponto da copa: olha em volta e desconta a folha no caminho. Devolve quanto chega e de que lado
class Luz:
    def __init__(s, p, area, g=0.20, k=0.9):
        s.g = g; s.o = p.min(0) - 1; d = np.ceil((p.max(0) + 1 - s.o) / g).astype(int); s.V = np.zeros(d)
        np.add.at(s.V, tuple(((p - s.o) / g).astype(int).T), area / g ** 2 * k)
        i = np.arange(42) + 0.5; y = 1 - 2 * i / 42; a = i * 2.39996; s.d = np.stack([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)], 1)
    def __call__(s, p):
        T = np.zeros((len(p), len(s.d)))
        for j, d in enumerate(s.d):
            for h in range(1, 13):
                q = ((p + d * s.g * h * 1.15 - s.o) / s.g).astype(int); ok = ((q >= 0) & (q < s.V.shape)).all(1)
                T[ok, j] += s.V[tuple(q[ok].T)]
        T = np.exp(-T * 0.5); w = 0.35 + 0.65 * np.clip(s.d[:, 1] + 0.35, 0, 1)
        return (T * w).sum(1) / w.sum(), un((T * w) @ s.d + 1e-6)

def folhas(M, rng, F, comp, larg, luz, meio, tri, forma):
    p, d, f, tom, idade = F; n = len(p); s = rng.uniform(0.75, 1.25, n)[:, None]
    u = un(np.cross(d, f)); f = np.cross(u, d); C = comp * s; W = larg * s
    ao, bent = luz(p)
    fl = np.where((f * bent).sum(1, keepdims=True) < 0, -f, f)
    N = un(bent * 0.62 + fl * 0.42 + UP * 0.10 + un(p - meio) * 0.18)
    ao = np.clip((ao - 0.08) / 0.66, 0, 1) ** 1.25
    if forma == "petala" and tri < 2 or tri == 1 and forma in ("folha", "estrela"):
        V = np.stack([p, p + d * C * 0.42 + u * W * 0.5 + f * W * 0.12, p + d * C - f * C * 0.10, p + d * C * 0.42 - u * W * 0.5 + f * W * 0.12], 1); U = [[0, 0], [1, 0.42], [0, 1], [-1, 0.42]]; I = [0, 1, 2, 0, 2, 3]
    elif tri:
        V = np.stack([p - u * W * 0.5, p + d * C, p + u * W * 0.5], 1); U = [[-0.8, 0.15], [0, 1], [0.8, 0.15]]; I = [0, 1, 2]
    elif forma == "estrela":      # cinco pontas finas abertas do cabo: a folhinha do bordo
        V = []; I = []; U = []
        for z, (g, c) in enumerate([(0.0, 1.0), (0.85, 0.86), (-0.85, 0.86), (1.65, 0.58), (-1.65, 0.58)]):
            w = d * np.cos(g) + u * np.sin(g); x = np.cross(w, f)
            V += [p + d * C * 0.10 - x * W * 0.5, p + d * C * 0.10 + w * C * c - f * C * 0.10, p + d * C * 0.10 + x * W * 0.5]; U += [[-0.6, 0.1], [0, 1], [0.6, 0.1]]; I += [z * 3, z * 3 + 1, z * 3 + 2]
        V = np.stack(V, 1)
    elif forma == "agulha":
        V = np.stack([p - u * W * 0.5, p + d * C, p + u * W * 0.5], 1); U = [[-0.5, 0.1], [0, 1], [0.5, 0.1]]; I = [0, 1, 2]
    else:
        e = d * C; g = u * W * 0.5; h = f * W * 0.13      # folha de seis pontos: barriga perto do cabo, afina na ponta, cai no fim
        V = np.stack([p, p + e * 0.30 + g * 0.92 + h, p + e * 0.68 + g * 0.72 + h * 0.6 - f * C * 0.03, p + e - f * C * 0.14, p + e * 0.68 - g * 0.72 + h * 0.6 - f * C * 0.03, p + e * 0.30 - g * 0.92 + h], 1); U = [[0, 0], [1, 0.30], [0.9, 0.68], [0, 1], [-0.9, 0.68], [-1, 0.30]]; I = [0, 1, 5, 1, 2, 4, 1, 4, 5, 2, 3, 4]
    m = V.shape[1]; cor = np.stack([tom, idade, np.full(n, (M.k + 0.5) / 8), np.ones(n)], 1)
    M.poe(V.reshape(-1, 3), np.repeat(N, m, 0), np.repeat(cor, m, 0), np.tile(np.array(U, float), (n, 1)), np.repeat(np.stack([ao, np.ones(n)], 1), m, 0), (np.arange(n)[:, None] * m + np.array(I)).reshape(-1))

# raminhos: das pontas para trás, um punhado de folhas alternadas em cada nó fino
def raminho(rng, P, pai, r, fino, por_no, jeito, abre, cai):
    nos = np.where(r < fino)[0]; nos = nos[nos > 2]; d = un(P[nos] - P[pai[nos]])
    n = len(nos) * por_no; q = np.repeat(np.arange(len(nos)), por_no); t = rng.random(n)
    dd = d[q]; base = P[pai[nos]][q] * (1 - t[:, None]) + P[nos][q] * t[:, None]
    lado = un(np.cross(dd, un(rng.normal(size=(n, 3))))); solto = rng.uniform(0.0, abre, n)[:, None]
    p = base + lado * solto + dd * solto * 0.4
    para = un(lado * jeito[0] + dd * jeito[1] + UP * cai + rng.normal(size=(n, 3)) * 0.30)
    face = un(UP * 0.9 + lado * 0.35 + rng.normal(size=(n, 3)) * 0.45)
    galhoid = rng.random(len(P)); g = nos.copy()
    for _ in range(5): g = np.maximum(pai[g], 0)
    tom = np.clip(0.5 + (galhoid[g][q] - 0.5) * 0.42 + rng.normal(size=n) * 0.13, 0, 1)
    return p, para, face, tom, (rng.random(n) < 0.02) * rng.uniform(0.5, 1, n)

# em vez de folha solta, botões: q peças em volta do mesmo ponto
def cacho(rng, F, n, q, r):
    p, d, f, tom, idade = escolhe(rng, F, n); m = len(p); k = np.repeat(np.arange(m), q); a = np.tile(np.arange(q) / q * 2 * np.pi, m) + np.repeat(rng.random(m) * 6.28, q)
    eixo = un(d[k] * 0.5 + f[k]); x = un(np.cross(eixo, [0.3, 0.2, 1.0])); y = np.cross(eixo, x); fora = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y
    ordem = np.argsort(np.tile(np.arange(q), m) * m + k, kind="stable") if False else rng.permutation(m * q)
    G = [p[k] + fora * r * 0.15, un(fora + eixo * 0.35), un(eixo + fora * 0.2), np.clip(tom[k] + rng.normal(size=m * q) * 0.05, 0, 1), idade[k]]
    return [g[ordem] for g in G]

def escolhe(rng, F, n):
    i = rng.permutation(len(F[0]))[:n]; return [x[i] for x in F]

def tronco(pts, passo=0.15):
    pts = np.array(pts, float); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); t = np.arange(0, L[-1], passo)
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(L, pts)(t)

def lobos_copa(rng, n, y0, y1, R, achata, r0, r1, perfil):
    L = []
    for i in range(n):
        h = (i + 0.5) / n; a = i * 2.39996 + rng.normal() * 0.35; y = y0 + (y1 - y0) * h; k = R * perfil(h) * rng.uniform(0.75, 1.08); r = rng.uniform(r0, r1)
        L.append((np.array([np.cos(a) * k, y, np.sin(a) * k]), np.array([r, r * achata, r])))
    return L

def especie(k):
    rng = np.random.default_rng(40 + k); meio = np.array([0, 4.6, 0.])
    if k == 0:      # carvalho: copa larga em nuvens, braços grossos
        tr = tronco([[0, -0.4, 0], [0.03, 0.5, 0.02], [0.16, 1.4, 0.06], [0.05, 2.3, 0.0]])
        L = lobos_copa(rng, 15, 3.0, 6.3, 2.75, 0.66, 0.80, 1.25, lambda h: np.sqrt(max(1 - (h * 0.98) ** 2.2, 0.0)) * 1.0) + [(np.array([0, 6.1, 0]), np.array([1.2, 0.9, 1.2])), (np.array([0, 4.6, 0]), np.array([1.6, 1.1, 1.6]))]
        P, pai = cresce(rng, tr, dentro(rng, L, 2600), 0.15, 2.2, 0.28, 0.03); r, fi = grossura(P, pai, 0.008, 2.25, 0.25)
        F = raminho(rng, P, pai, r, PONTA, 11, (0.75, 0.55), 0.20, -0.18); cor = 0.9; dim = [(12500, 0.140, 0.092), (6400, 0.200, 0.140), (640, 0.60, 0.46)]; forma = "folha"; raiz = 0.85
    elif k == 1:    # alta, folhagem em andares irregulares
        tr = tronco([[0, -0.4, 0], [0, 0.6, 0], [-0.10, 3.0, 0.05], [0.06, 5.5, 0], [0, 7.6, 0]])
        L = lobos_copa(rng, 15, 2.6, 8.6, 1.25, 0.95, 0.62, 0.90, lambda h: (np.sin(np.pi * min(h * 0.78 + 0.20, 1)) ** 0.7)); meio = np.array([0, 5.8, 0])
        P, pai = cresce(rng, tr, dentro(rng, L, 2400), 0.15, 1.8, 0.27, 0.10); r, fi = grossura(P, pai, 0.007, 2.3, 0.19)
        F = raminho(rng, P, pai, r, PONTA, 13, (0.75, 0.5), 0.18, -0.25); dim = [(11500, 0.128, 0.084), (6000, 0.185, 0.130), (600, 0.55, 0.43)]; forma = "folha"; raiz = 0.6
    elif k == 2:    # cerejeira: tronco curto, copa em guarda-chuva
        tr = tronco([[0, -0.4, 0], [0.08, 0.4, 0], [0.36, 1.1, 0.12], [0.30, 1.7, 0.05]]); meio = np.array([0, 3.6, 0])
        L = lobos_copa(rng, 17, 2.8, 4.9, 2.85, 0.50, 0.70, 1.15, lambda h: np.sqrt(max(1 - (h * 0.97) ** 2.0, 0.0))) + [(np.array([0.2, 3.9, 0.1]), np.array([1.5, 0.7, 1.5]))]
        P, pai = cresce(rng, tr, dentro(rng, L, 2600), 0.15, 2.4, 0.27, 0.0); r, fi = grossura(P, pai, 0.008, 2.2, 0.24)
        F = raminho(rng, P, pai, r, PONTA, 13, (0.8, 0.4), 0.15, 0.10); F = cacho(rng, F, 5000, 5, 0.045); dim = [(21000, 0.052, 0.058), (6600, 0.120, 0.130), (640, 0.48, 0.48)]; forma = "petala"; raiz = 0.7
    elif k == 3:    # pinheiro japonês: tronco torto, bandejas
        tr = tronco([[0, -0.4, 0], [0.08, 0.5, 0], [0.62, 1.9, 0.10], [0.42, 3.3, -0.12], [0.80, 4.8, 0.10], [0.85, 6.1, 0]]); meio = np.array([0.6, 4.8, 0])
        L = [(np.array(c, float), np.array([q, 0.26, q])) for c, q in [((-1.15, 3.35, 0.5), 1.15), ((2.0, 3.9, -0.5), 1.25), ((0.3, 4.35, 1.5), 1.0), ((-0.5, 4.9, -0.9), 1.15), ((1.9, 5.5, 0.8), 1.05), ((0.1, 5.95, 0.4), 0.9), ((0.95, 6.7, -0.1), 1.1), ((-2.0, 3.65, -0.2), 0.7)]]
        P, pai = cresce(rng, tr, dentro(rng, L, 2200), 0.14, 2.0, 0.22, 0.03); r, fi = grossura(P, pai, 0.009, 2.2, 0.25)
        F = raminho(rng, P, pai, r, PONTA, 14, (0.75, 0.45), 0.09, 0.75); dim = [(15500, 0.22, 0.030), (4400, 0.33, 0.080), (640, 0.60, 0.34)]; forma = "agulha"; raiz = 0.75
    elif k == 5:    # bordo japonês: tronco que se abre cedo, copa em camadas largas, folha em estrela
        tr = tronco([[0, -0.4, 0], [0.05, 0.4, 0], [0.22, 1.0, 0.10], [0.12, 1.5, 0.15]]); meio = np.array([0, 3.2, 0])
        L = [(l[0], l[1]) for l in lobos_copa(rng, 18, 2.0, 5.4, 2.55, 0.42, 0.75, 1.15, lambda h: np.sqrt(max(1 - (h * 0.96) ** 2.0, 0.0)))] + [(np.array([0.1, 3.4, 0]), np.array([1.5, 0.8, 1.5]))]
        P, pai = cresce(rng, tr, dentro(rng, L, 2600), 0.15, 2.4, 0.27, 0.0); r, fi = grossura(P, pai, 0.007, 2.15, 0.21)
        F = raminho(rng, P, pai, r, PONTA, 13, (0.85, 0.35), 0.20, -0.22); dim = [(9500, 0.115, 0.034), (6200, 0.150, 0.150), (640, 0.48, 0.46)]; forma = "estrela"; raiz = 0.8
    elif k == 6:    # cedro japonês: mastro reto, copa em cone que desce em cortina
        tr = tronco([[0, -0.4, 0], [0, 1, 0], [0.04, 6, 0], [-0.03, 12, 0.03], [0, 17.0, 0]], 0.22); meio = np.array([0, 11.0, 0])
        L = []
        for i in range(26):
            h = (i + 0.5) / 26; a = i * 2.39996; q = 2.35 * (1 - h) ** 0.8 + 0.25; L.append((np.array([np.cos(a) * q * 0.62, 5.2 + 12.6 * h, np.sin(a) * q * 0.62]), np.array([0.45 + q * 0.38, 0.62, 0.45 + q * 0.38])))
        P, pai = cresce(rng, tr, dentro(rng, L, 3000), 0.20, 1.7, 0.33, -0.03); r, fi = grossura(P, pai, 0.008, 2.3, 0.42)
        F = raminho(rng, P, pai, r, PONTA, 16, (0.60, 0.55), 0.18, -0.30); dim = [(17000, 0.30, 0.060), (6000, 0.42, 0.150), (820, 0.85, 0.52)]; forma = "agulha"; raiz = 0.9
    elif k == 7:    # bambuzal: três colmos altos e limpos, a folhagem só lá em cima, curvando na ponta
        Ps = []; pais = []; rs = []; t = 0; meio = np.array([0, 10.0, 0])
        for i in range(3):
            a = i * 2.1 + 0.4; b = np.array([np.cos(a), 0, np.sin(a)]) * (0.45 + 0.42 * i); h = [13.2, 11.6, 12.4][i]; c0 = un(np.array([np.cos(a + 0.7), 0, np.sin(a + 0.7)]))
            c = tronco([b - UP * 0.3, b + c0 * 0.10 + UP * h * 0.4, b + c0 * 0.55 + UP * h * 0.75, b + c0 * 1.25 + UP * h * 0.93, b + c0 * 2.1 + UP * h * 0.97], 0.30); n = len(c)
            rr = 0.066 * (1 - 0.85 * np.linspace(0, 1, n) ** 1.7); Ps.append(c); pais.append(np.concatenate([[-1], np.arange(n - 1) + t])); rs.append(rr); base = t; t += n
            for j in range(int(n * 0.50), n):
                for s in range(3):
                    d = un(np.array([rng.normal(), rng.uniform(-0.1, 0.45), rng.normal()])); m = 5; l = rng.uniform(0.6, 1.35) * (1.15 - 0.5 * j / n); q = c[j] + d * np.linspace(0.12, l, m)[:, None] - UP * (np.linspace(0, 1, m) ** 2)[:, None] * 0.35
                    Ps.append(q); pais.append(np.concatenate([[base + j], np.arange(m - 1) + t])); rs.append(np.full(m, 0.008)); t += m
        P = np.concatenate(Ps); pai = np.concatenate(pais).astype(int); r = np.concatenate(rs)
        F = raminho(rng, P, pai, r, 0.0085, 11, (0.60, 0.50), 0.12, -0.60); dim = [(3000, 0.24, 0.048), (1150, 0.36, 0.095), (420, 0.72, 0.30)]; forma = "petala"; raiz = 0.0
    else:           # touceira de bambu
        Ps = []; pais = []; rs = []; t = 0; Fs = []; meio = np.array([0, 5.5, 0])
        for i in range(13):
            a = i * 2.4; b = np.array([np.cos(a), 0, np.sin(a)]) * (0.16 + 0.075 * i); h = rng.uniform(5.6, 8.9)
            c = tronco([b - UP * 0.3, b * 1.15 + UP * h * 0.4, b * 1.7 + UP * h * 0.75, b * (2.9 + rng.random()) + UP * h * 0.96], 0.20); n = len(c)
            rr = 0.052 * (1 - 0.8 * np.linspace(0, 1, n) ** 1.6); Ps.append(c); pais.append(np.concatenate([[-1], np.arange(n - 1) + t])); rs.append(rr); base = t; t += n
            for j in range(int(n * 0.34), n):          # dois raminhos por nó
                for s in range(2):
                    d = un(np.array([rng.normal(), rng.uniform(0.0, 0.6), rng.normal()])); m = 5; q = c[j] + d * np.linspace(0.12, rng.uniform(0.45, 0.95), m)[:, None] - UP * (np.linspace(0, 1, m) ** 2)[:, None] * 0.22
                    Ps.append(q); pais.append(np.concatenate([[base + j], np.arange(m - 1) + t])); rs.append(np.full(m, 0.008)); t += m
        P = np.concatenate(Ps); pai = np.concatenate(pais).astype(int); r = np.concatenate(rs)
        F = raminho(rng, P, pai, r, 0.0085, 5, (0.55, 0.55), 0.08, -0.55); dim = [(7600, 0.23, 0.040), (2300, 0.34, 0.085), (480, 0.62, 0.24)]; forma = "folha"; raiz = 0.0
    print(k, "nos", len(P), "folhas possiveis", len(F[0]))
    F0 = escolhe(rng, F, dim[0][0]); luz = Luz(F0[0], (dim[0][1] * dim[0][2] * 0.55) * (len(F0[0]) * 0 + 1) * (2.4 if k == 3 else 1.0))
    if k in (4, 7):
        ch = []
        raizes = np.where(pai < 0)[0]; fim = np.concatenate([raizes[1:], [len(P)]])
        for a, b in zip(raizes, fim):
            c = [a]
            while c[-1] + 1 < b and pai[c[-1] + 1] == c[-1]: c.append(c[-1] + 1)
            ch.append(c)
    else: ch = cadeias(pai, r)
    for d, (n, comp, larg) in enumerate(dim):
        M = Malha(k)
        galho(M, P, r, ch, [11, 7, 4][d] if k not in (4, 7) else [7, 4, 3][d], [0.016, 0.034, 0.075][d] if k not in (4, 7) else [0.0, 0.010, 0.010][d], [2, 3, 4][d], raiz, luz if d < 2 else None)
        folhas(M, np.random.default_rng(7), F0 if d == 0 else [x[:n] for x in F0], comp, larg, luz, meio, d, forma)
        M.salva(f"a{k}_{d}")
for k in SO: especie(k)
