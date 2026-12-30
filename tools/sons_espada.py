"""Sons da espada: ar rasgado, aço na bainha e aço no aço. Feitos em conta, sem gravação de ninguém."""
exec(open("tools/sons.py").read().split("# impactos")[0])

def aco(d, f0, dec, k=1.0):      # barra de metal: parciais fora da escala, cada um some no seu tempo
    t = T(d); y = np.zeros(len(t))
    for r, a, q in [(1, 1, 1), (2.76, .7, 1.5), (5.40, .5, 2.4), (8.93, .32, 3.6), (13.3, .2, 5.0)]:
        if f0 * r < R / 2.1: y += a * np.sin(2 * np.pi * f0 * r * (1 + .0015 * np.sin(2 * np.pi * 6 * t)) * t) * np.exp(-t * dec * q * k)
    return y
for i, (a, b) in enumerate([(900, 3800), (1200, 4600), (750, 3300)]):
    d = .30; t = T(d); e = np.sin(np.pi * np.clip(t / d, 0, 1) ** .55) ** 2.2
    x = bp(nz(d), a, b) * e + .35 * bp(nz(d), 5000, 9500) * e ** 3 + .05 * aco(d, 1450 + 180 * i, 9) * e
    save(f"lam_corte_{i+1}", x, .8)
for i in range(2):
    d = .55; t = T(d); x = bp(nz(d), 2600, 8800) * np.clip(t / .05, 0, 1) * np.exp(-np.clip(t - .18, 0, 9) * 16) * (.7 + .3 * np.sin(2 * np.pi * (70 + 260 * t) * t))
    r = aco(d, 1720 + 120 * i, 7) * np.clip((t - .14) / .02, 0, 1); save(f"lam_saca_{i+1}", x * .6 + r * .35, .6)
d = 1.9; t = T(d); save("vapor", bp(nz(d), 1500, 9000) * np.clip(t / .04, 0, 1) * np.exp(-t * 1.7) + .5 * bp(nz(d), 300, 1200) * np.exp(-t * 5), .75)
for i in range(3):
    d = .6; x = aco(d, 1180 + 170 * i, 9) + .6 * aco(d, 1737 + 90 * i, 12); n = nz(d) * np.exp(-T(d) * 160); save(f"lam_toque_{i+1}", x * .5 + n * 1.2, .7)

# valsa da sanfona do seu Nonato: melodia nossa, palheta feita em conta
def palheta(f, d, v=1.0):
    t = T(d); y = 0
    for k in range(1, 11):
        if f * k < R / 2.2: y = y + np.sin(2 * np.pi * f * k * t + .3 * k) / k ** 1.15 + .8 * np.sin(2 * np.pi * f * k * 1.006 * t) / k ** 1.25
    e = np.clip(t / .05, 0, 1) * np.clip((d - t) / .09, 0, 1) * (1 + .10 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / .3, 0, 1))
    return y * e * v
N = lambda m: 440 * 2 ** ((m - 69) / 12)
q = .40; mel = [(69, 2), (72, 1), (76, 3), (74, 2), (72, 1), (71, 3), (69, 2), (71, 1), (72, 2), (74, 1), (71, 3), (68, 3), (69, 2), (72, 1), (76, 2), (77, 1), (76, 2), (74, 1), (72, 3), (71, 2), (68, 1), (69, 6)]
acc = [(45, (57, 60, 64)), (45, (57, 60, 64)), (50, (57, 62, 65)), (52, (56, 59, 64)), (45, (57, 60, 64)), (50, (57, 62, 65)), (52, (56, 59, 64)), (52, (56, 59, 62)), (45, (57, 60, 64)), (50, (57, 62, 65)), (45, (57, 60, 64)), (52, (56, 59, 62)), (45, (57, 60, 64)), (45, (57, 60, 64))]
o = np.zeros(int((sum(n[1] for n in mel) * q + 1.0) * R)); p = 0.0
def bota(y, at, v):
    i = int(at * R); y = y[:len(o) - i]; o[i:i + len(y)] += y * v
for m, n in mel: bota(palheta(N(m), n * q * .97), p, .55); p += n * q
for b, (g, ac) in enumerate(acc):
    bota(palheta(N(g), q * .9), b * 3 * q, .42)
    for k in (1, 2):
        for a in ac: bota(palheta(N(a), q * .5), (b * 3 + k) * q, .13)
save("sanfona", lp(o, 5200), .6)

# assobio de longe: quatro notas, com o sopro junto
def sopro(f, g, d):
    t = T(d); fr = f + (g - f) * np.clip(t / d, 0, 1) ** 3 + 6 * np.sin(2 * np.pi * 5.5 * t); ph = 2 * np.pi * np.cumsum(fr) / R
    e = np.clip(t / .04, 0, 1) * np.clip((d - t) / .08, 0, 1)
    return (np.sin(ph) + .05 * np.sin(2 * ph) + .10 * bp(nz(d), 1200, 2600)) * e
o = np.zeros(int(2.6 * R)); p = 0
for f, g, d in [(1175, 1175, .22), (1319, 1319, .22), (1568, 1480, .42), (1319, 1175, .75)]:
    y = sopro(f, g, d); i = int(p * R); o[i:i + len(y)] += y; p += d + .05
for k in range(1, 5): i = int(.13 * k * R); o[i:] += o[:-i] * .22 ** k
save("assobio", o, .5)
