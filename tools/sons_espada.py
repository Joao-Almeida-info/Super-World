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
