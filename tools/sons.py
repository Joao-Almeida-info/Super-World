"""Sintetiza todos os sons do Super World (originais, sem gravacoes de terceiros)."""
import numpy as np, wave
R = 22050
rng = np.random.default_rng(9)
T = lambda d: np.arange(int(d * R)) / R
nz = lambda d: rng.uniform(-1, 1, int(d * R))
def lp(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(X / (1 + (f / fc) ** 4) ** .5, len(x))
def bp(x, a, b): return lp(x, b) - lp(x, a)
def sw(d, f0, f1, p=1.0):
    t = T(d); f = f0 + (f1 - f0) * (t / d) ** p
    return np.sin(2 * np.pi * np.cumsum(f) / R)
def saw(f): return 2 * ((np.cumsum(f) / R) % 1) - 1
def norm(x): return x / (np.abs(x).max() + 1e-9)
def save(n, x, vol=.9, drive=1.0, loop=False):
    if loop:
        k = int(.1 * R); w = np.linspace(0, 1, k); x = x.copy(); x[:k] = x[:k] * w + x[-k:] * (1 - w); x = x[:-k]
    x = np.tanh(norm(x) * drive) / np.tanh(drive)
    if not loop:
        k = min(200, len(x)); x[-k:] *= np.linspace(1, 0, k)
    with wave.open('sounds/%s.wav' % n, 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((norm(x) * vol * 32000).astype('<i2').tobytes())
def room(x, d=.25, g=.35):
    ir = nz(d) * np.exp(-T(d) * 14); y = np.convolve(x, lp(ir, 3000))
    return np.pad(x, (0, len(y) - len(x))) + norm(y) * g * np.abs(x).max()

# impactos: estalo curto, corpo grave e cauda
def hit(d, f0, f1, k, crack):
    t = T(d)
    return room(bp(nz(d), 900, 6000) * np.exp(-t * 70) * crack + sw(d, f0, f1, .4) * np.exp(-t * k) + bp(nz(d), 150, 900) * np.exp(-t * k * 1.6))
save('hit', hit(.2, 260, 70, 20, 1.6), .85, 2.2)
save('hit2', hit(.18, 340, 95, 24, 1.9), .85, 2.2)
save('heavy', hit(.5, 190, 32, 8, 1.8), .98, 3.0)
t = T(.2); save('whoosh', bp(nz(.2), 700, 3800) * np.sin(np.pi * t / .2) ** 3 + bp(nz(.2), 200, 900) * np.sin(np.pi * t / .2) ** 2 * .5, .5)
t = T(.28); save('dodge', bp(nz(.28), 400, 2400) * np.sin(np.pi * t / .28) ** 2, .5)
t = T(.16); save('block', (sw(.16, 820, 640) + sw(.16, 1310, 1180) * .6 + bp(nz(.16), 1500, 7000)) * np.exp(-t * 28), .6, 1.5)
t = T(.2); save('warn', (np.sin(2 * np.pi * 1180 * t) + np.sin(2 * np.pi * 1770 * t) * .5) * np.exp(-t * 14), .35)

# teleporte: ar sugado, corte seco e estalo grave
a = bp(nz(.12), 1500, 8000) * (T(.12) / .12) ** 3
b = sw(.2, 3200, 180, .35) * np.exp(-T(.2) * 20) + bp(nz(.2), 2500, 9000) * np.exp(-T(.2) * 45) * 1.3
save('teleport', room(np.concatenate([a, b]), .2, .3), .7, 1.6)

# energia
t = T(.38); save('blast', (sw(.38, 1500, 160, .5) * .8 + saw(np.linspace(420, 90, len(t))) * .5 + bp(nz(.38), 500, 5000)) * np.exp(-t * 8), .75, 2)
t = T(1.3); save('boom', room(lp(nz(1.3), 260) * 3.2 * np.exp(-t * 3.2) + sw(1.3, 95, 24, .5) * 1.2 * np.exp(-t * 3) + bp(nz(1.3), 600, 5000) * np.exp(-t * 16) * .7, .5, .4), .98, 2.6)
t = T(.8); g = (rng.random(len(t)) < .004).astype(float); g = np.convolve(g, np.exp(-np.arange(500) / 70))[:len(t)]
save('crack', bp(nz(.8), 300, 4200) * (g + np.exp(-t * 24)) * np.exp(-t * 3.5), .8, 2)
D = 2.6; t = T(D)
trem = .55 + .45 * np.abs(np.sin(2 * np.pi * 6.5 * t))
buzz = lp(saw(58 + 1.5 * np.sin(2 * np.pi * 3 * t)) + saw(58.7 + 0 * t) + .6 * saw(116.9 + 0 * t) + .3 * saw(233 + 0 * t), 900)
save('charge', lp(nz(D), 210) * 6 * trem + buzz * .55 * trem + bp(nz(D), 1200, 6500) * .35 * trem ** 3 + .1 * np.sin(2 * np.pi * (1050 + 90 * np.sin(2 * np.pi * 4 * t)) * t), .85, 1.8, True)
t = T(1.0); save('kistart', room(sw(1.0, 50, 520, 2) * .35 * np.exp(-((t - .16) * 6) ** 2) + lp(nz(1.0), 500) * 3 * np.exp(-((t - .2) * 5) ** 2) + sw(1.0, 130, 30, .4) * 1.4 * np.exp(-t * 4.5) + bp(nz(1.0), 1500, 7000) * np.exp(-t * 9) * .6, .4, .35), .98, 2.4)
t = T(.3); e = np.zeros(len(t))
for s in rng.integers(0, len(t) - 500, 9): e[s:s + 450] += np.exp(-np.arange(450) / 60) * rng.uniform(.4, 1)
save('zap', bp(nz(.3), 1800, 9500) * e + .5 * saw(np.full(len(t), 97.0)) * e, .55, 2.5)
D = 2.0; t = T(D); save('wind', bp(nz(D), 180, 1100) * (.75 + .25 * np.sin(2 * np.pi * 1.0 * t)) + lp(nz(D), 160) * 1.5, .5, 1, True)
t = T(.9); save('sonic', room(lp(nz(.9), 420) * 3 * np.exp(-t * 7) + sw(.9, 160, 26, .35) * 1.6 * np.exp(-t * 5) + bp(nz(.9), 900, 6000) * np.exp(-t * 22), .6, .5), .98, 2.6)
D = 1.6; t = T(D); save('beam', bp(nz(D), 250, 3500) + saw(110 + 5 * np.sin(2 * np.pi * 27 * t)) * .45 + np.sin(2 * np.pi * 55 * t) * .7, .75, 2.2, True)
t = T(.6); save('beamcharge', (saw(np.linspace(95, 760, len(t))) * .3 + sw(.6, 190, 1500, 1.6)) * (.6 + .4 * np.sin(2 * np.pi * 21 * t)) * np.minimum(1, t * 5) + bp(nz(.6), 1500, 6000) * (t / .6) ** 2, .6, 1.4)
# mundo
t = T(1.4); save('rest', sum(np.sin(2 * np.pi * f * t) * np.exp(-t * k) * np.minimum(1, np.maximum(0, t - d) * 60) for f, k, d in [(392, 3, 0), (494, 3, .12), (587, 2.6, .24), (784, 2.2, .36)]), .55)
t = T(.8); save('quest', sum(np.sin(2 * np.pi * f * t) * np.exp(-np.maximum(0, t - d) * 6) * (t > d) for f, d in [(523, 0), (659, .1), (880, .2)]), .5)
D = 3.0; t = T(D); g = (rng.random(len(t)) < .0011).astype(float); g = np.convolve(g, np.exp(-np.arange(260) / 30))[:len(t)]
save('fire', lp(nz(D), 420) * 1.2 + bp(nz(D), 1500, 6000) * g * 2, .4, 1, True)

# vozes: pregas vocais + formantes, com rouquidao
def voice(d, f0, vow, rasp, env):
    n = int(d * R); x = np.linspace(0, 1, n)
    f = np.interp(x, np.linspace(0, 1, len(f0)), f0) * (1 + .012 * np.sin(2 * np.pi * 6 * T(d)[:n])) * (1 + lp(rng.normal(0, 1, n), 40) * .10)
    src = saw(f) - .55 * saw(f / 2) * rasp + rng.normal(0, .32 + .3 * rasp, n)
    out = np.zeros(n); W = 1024; H = 256; win = np.hanning(W); src = np.pad(src, (0, W)); acc = np.zeros(n + W)
    fr = np.fft.rfftfreq(W, 1 / R)
    for i in range(0, n, H):
        u = i / n; F = [np.interp(u, np.linspace(0, 1, len(vow)), [v[k] for v in vow]) for k in range(4)]
        G = sum(a / (1 + ((fr - c) / bw) ** 2) for c, a, bw in zip(F, (1, .8, .45, .25), (95, 120, 190, 260))) + .015
        acc[i:i + W] += np.fft.irfft(np.fft.rfft(src[i:i + W] * win) * G) * win
    e = np.interp(x, np.linspace(0, 1, len(env)), env)
    return room(np.tanh(norm(acc[:n]) * 2.6) * e, .3, .22)
A, O, E, I, U = (850, 1250, 2600, 3500), (520, 950, 2500, 3400), (560, 1750, 2550, 3500), (330, 2100, 2800, 3600), (380, 850, 2300, 3300)
save('voz_golpe1', voice(.24, [190, 260, 170], [E, A], .5, [0, 1, .8, 0]), .75, 1.5)
save('voz_golpe2', voice(.3, [170, 235, 150], [O, A], .6, [0, 1, .9, 0]), .75, 1.5)
save('voz_golpe3', voice(.42, [180, 300, 210], [I, A, A], .8, [0, 1, 1, .6, 0]), .8, 1.6)
save('voz_dor1', voice(.28, [250, 180, 130], [U, O], .5, [0, 1, .5, 0]), .7, 1.4)
save('voz_dor2', voice(.4, [280, 200, 120], [A, U], .7, [0, 1, .6, .2, 0]), .7, 1.4)
save('voz_ki', voice(2.2, [150, 185, 225, 260, 275, 260], [O, A, A, A], .9, [0, .8, 1, 1, 1, .9, 0]), .85, 1.8)
save('voz_impeto', voice(2.6, [170, 260, 340, 390, 400, 360, 250], [O, A, A, E, A], 1.0, [0, 1, 1, 1, 1, .8, 0]), .95, 2.0)
save('voz_onda', voice(1.1, [200, 330, 350, 300], [A, A, O], .9, [0, 1, 1, .9, 0]), .9, 1.8)
