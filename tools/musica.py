"""Compoe e sintetiza as tres musicas originais do Super World."""
import numpy as np, subprocess, wave, os
R = 32000
rng = np.random.default_rng(3)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
class Mix:
    def __init__(s, d): s.L = np.zeros(int(d * R) + R * 4); s.Rr = s.L.copy()
    def add(s, x, t, v=1, pan=0):
        i = int(t * R); n = min(len(x), len(s.L) - i)
        s.L[i:i + n] += x[:n] * v * (1 - max(0, pan)); s.Rr[i:i + n] += x[:n] * v * (1 + min(0, pan))
def env(n, a, r): e = np.ones(n); A = max(1, int(a * R)); Q = max(1, int(r * R)); e[:A] = np.linspace(0, 1, A); e[-Q:] *= np.linspace(1, 0, Q) ** 1.5; return e
def lp(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (f / fc) ** 4) ** .5, len(x))
def strings(m, d, bright=1800):
    n = int(d * R); t = np.arange(n) / R; x = 0
    for det in (-.09, -.03, .04, .1):
        f = hz(m + det) * (1 + .003 * np.sin(2 * np.pi * 5.1 * t + det * 40)); x = x + 2 * ((np.cumsum(f) / R + rng.random()) % 1) - 1
    return lp(x, bright) * env(n, min(.25, d * .3), min(.4, d * .4)) * .25
def brass(m, d):
    n = int(d * R); t = np.arange(n) / R; f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t * 3)); p = np.cumsum(f) / R
    b = np.minimum(1, t * 14) * (.55 + .45 * np.exp(-t * 2)); x = sum(np.sin(2 * np.pi * p * k) / k ** (1.9 - b * .9) for k in range(1, 9))
    return x * env(n, .025, min(.15, d * .4)) * .3
def flute(m, d):
    n = int(d * R); t = np.arange(n) / R; f = hz(m) * (1 + .007 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t * 2.5)); p = np.cumsum(f) / R
    return (np.sin(2 * np.pi * p) + .22 * np.sin(4 * np.pi * p) + .07 * np.sin(6 * np.pi * p) + lp(rng.normal(0, .12, n), 3500)) * env(n, .06, min(.2, d * .4)) * .4
def pluck(m, d=1.6):
    n = int(d * R); t = np.arange(n) / R; return sum(np.sin(2 * np.pi * hz(m) * k * t) * np.exp(-t * (2.2 + k * 1.3)) / k for k in range(1, 7)) * env(n, .003, .1) * .4
def bass(m, d): n = int(d * R); t = np.arange(n) / R; return np.tanh(2 * np.sin(2 * np.pi * hz(m) * t) + .6 * np.sin(4 * np.pi * hz(m) * t)) * env(n, .01, .08) * .4
def taiko(v=1.): n = int(1.0 * R); t = np.arange(n) / R; return (np.sin(2 * np.pi * (58 * t + 5 * (1 - np.exp(-t * 22)))) * np.exp(-t * 5) + lp(rng.normal(0, 1, n), 900) * np.exp(-t * 30) * .9) * v
def rim(): n = int(.18 * R); t = np.arange(n) / R; return (rng.normal(0, 1, n) - lp(rng.normal(0, 1, n), 1500)) * np.exp(-t * 34) * .5
def snare(): n = int(.3 * R); t = np.arange(n) / R; return (rng.normal(0, 1, n) * np.exp(-t * 15) * .6 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 20)) * .6
def hat(): n = int(.06 * R); t = np.arange(n) / R; x = rng.normal(0, 1, n); return (x - lp(x, 6000)) * np.exp(-t * 70) * .35
def cym(): n = int(2.5 * R); t = np.arange(n) / R; x = rng.normal(0, 1, n); return (x - lp(x, 4000)) * np.exp(-t * 1.8) * .3
def finish(mx, name, d, wet=.24, vol=.86):
    out = []
    for ch in (mx.L, mx.Rr):
        n = int(1.8 * R); ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / R * 3.6); ir = lp(ir, 4500); ir /= np.sqrt((ir ** 2).sum())
        N = len(ch) + n; w = np.fft.irfft(np.fft.rfft(ch, N) * np.fft.rfft(ir, N), N)[:len(ch)]
        x = ch + w * wet; k = int(d * R); y = x[:k].copy(); tail = x[k:k + R * 3]; y[:len(tail)] += tail; out.append(y)   # cauda volta ao comeco: repete sem corte
    x = np.stack(out, 1); x = np.tanh(x / np.abs(x).max() * 1.7) / np.tanh(1.7) * vol
    f = '/tmp/_m.wav'
    with wave.open(f, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', '2', 'music/%s.ogg' % name], check=True); os.remove(f)

# ---- tema: re menor, 96 bpm, 24 compassos
b = 60 / 96; bar = 4 * b; N = 24; m = Mix(N * bar)
ch = [(50, [62, 65, 69]), (46, [62, 65, 70]), (48, [60, 64, 67]), (45, [61, 64, 69])]
ch2 = [(43, [62, 67, 70]), (50, [62, 65, 69]), (46, [58, 65, 70]), (48, [60, 67, 72])]
mel = {8: [(0, 74, 1.5), (1.5, 77, .5), (2, 76, 1), (3, 72, 1)], 9: [(0, 74, 2.5), (2.5, 69, .5), (3, 70, 1)], 10: [(0, 72, 1.5), (1.5, 76, .5), (2, 79, 1), (3, 76, 1)], 11: [(0, 73, 3), (3, 69, 1)],
       12: [(0, 74, 1.5), (1.5, 77, .5), (2, 81, 1.5), (3.5, 79, .5)], 13: [(0, 77, 2), (2, 74, 1), (3, 77, 1)], 14: [(0, 79, 1), (1, 76, 1), (2, 72, 1), (3, 76, 1)], 15: [(0, 76, 1.5), (1.5, 73, .5), (2, 69, 2)],
       16: [(0, 79, 2), (2, 77, 1), (3, 74, 1)], 17: [(0, 81, 3), (3, 77, 1)], 18: [(0, 82, 1.5), (1.5, 81, .5), (2, 77, 2)], 19: [(0, 84, 2), (2, 79, 2)],
       20: [(0, 86, 1.5), (1.5, 84, .5), (2, 82, 1), (3, 79, 1)], 21: [(0, 81, 2), (2, 77, 1), (3, 74, 1)], 22: [(0, 77, 1), (1, 74, 1), (2, 70, 1), (3, 74, 1)], 23: [(0, 73, 2), (2, 76, 2)]}
for i in range(N):
    T = i * bar; r, c = (ch2 if 16 <= i < 24 else ch)[i % 4]
    for k, n in enumerate(c): m.add(strings(n, bar * 1.05, 1300 if i < 8 else 2300), T, .34, (-.5, 0, .5)[k])
    m.add(strings(r, bar * 1.05, 700), T, .5)
    if i < 8 or i >= 16:
        for q in range(8): m.add(pluck([c[0], c[1], c[2], c[1] + 12][q % 4] + 12), T + q * b / 2, .3, .4 if q % 2 else -.4)
    if i >= 4: m.add(taiko(), T, .75); m.add(taiko(.7), T + 2.5 * b, .6)
    if i >= 8:
        for q in range(8): m.add(bass(r - 12 if q % 4 else r, b * .45), T + q * b / 2, .4)
        for q in (1, 3): m.add(snare(), T + q * b, .4)
        for q in range(16): m.add(hat(), T + q * b / 4, .3 if q % 4 else .5, .3)
    if i % 8 == 0 and i: m.add(cym(), T, .7)
    for o, n, l in mel.get(i, []):
        m.add(brass(n - 12, l * b), T + o * b, .55)
        if i >= 16: m.add(brass(n, l * b), T + o * b, .3, .3); m.add(flute(n + 12, l * b), T + o * b, .18, -.3)
for i, seq in {2: [(0, 81, 2), (2, 77, 2)], 3: [(0, 76, 4)], 6: [(0, 84, 1.5), (1.5, 81, .5), (2, 79, 2)], 7: [(0, 81, 4)]}.items():
    for o, n, l in seq: m.add(flute(n, l * b), i * bar + o * b, .55)
finish(m, 'tema', N * bar)

# ---- estrada: calma, 72 bpm
b = 60 / 72; bar = 4 * b; N = 16; m = Mix(N * bar)
ch = [(48, [60, 64, 67, 71]), (45, [60, 64, 69, 72]), (41, [60, 65, 69, 72]), (43, [59, 62, 67, 69])]
mel = {4: [(0, 76, 2), (2, 79, 1), (3, 74, 1)], 5: [(0, 72, 3)], 6: [(0, 77, 1.5), (1.5, 76, .5), (2, 72, 2)], 7: [(0, 74, 3.5)], 10: [(0, 81, 2), (2, 79, 1), (3, 76, 1)], 11: [(0, 74, 3)], 12: [(0, 76, 1.5), (1.5, 79, .5), (2, 84, 2)], 13: [(0, 83, 1), (1, 81, 3)], 14: [(0, 77, 2), (2, 81, 2)], 15: [(0, 79, 3.5)]}
for i in range(N):
    T = i * bar; r, c = ch[i % 4]
    for k, n in enumerate(c[:3]): m.add(strings(n, bar * 1.15, 900), T, .26, (-.5, 0, .5)[k])
    m.add(strings(r, bar * 1.1, 420), T, .4)
    for q, k in enumerate([0, 2, 1, 3, 2, 1, 3, 2]): m.add(pluck(c[k], 2.4), T + q * b / 2 + rng.normal(0, .008), .42 - .1 * (q % 2), (-.35, .35)[q % 2])
    for o, n, l in mel.get(i, []): m.add(flute(n, l * b), T + o * b, .42, .1)
    if i % 4 == 0: m.add(taiko(.5), T, .4)
finish(m, 'estrada', N * bar, .4, .7)

# ---- combate: mi menor, 148 bpm
b = 60 / 148; bar = 4 * b; N = 24; m = Mix(N * bar)
rif = [40, 40, 52, 40, 43, 40, 50, 47]; ch = [(40, [64, 67, 71]), (40, [64, 67, 71]), (36, [60, 64, 67]), (38, [62, 66, 69])]
mel = {8: [(0, 76, 1), (1, 79, 1), (2, 83, 1.5), (3.5, 81, .5)], 9: [(0, 79, 2), (2, 78, 1), (3, 76, 1)], 10: [(0, 79, 1), (1, 76, 1), (2, 72, 2)], 11: [(0, 78, 1.5), (1.5, 81, .5), (2, 74, 2)], 12: [(0, 88, 1.5), (1.5, 86, .5), (2, 83, 2)], 13: [(0, 79, 1), (1, 81, 1), (2, 83, 2)], 14: [(0, 84, 1), (1, 83, 1), (2, 79, 2)], 15: [(0, 81, 2), (2, 78, 2)]}
for i in range(N):
    T = i * bar; r, c = ch[i % 4]; d = r - 40
    for q in range(16): m.add(bass(rif[q % 8] + d - (0 if q % 8 else 12), b * .22), T + q * b / 4, .5 if q % 4 == 0 else .34)
    for q in (0, 1.5, 2.5): m.add(taiko(), T + q * b, .8)
    for q in (1, 3): m.add(snare(), T + q * b, .75)
    if i % 4 == 3:
        for q in range(6): m.add(taiko(.5 + q * .09), T + 2.5 * b + q * b / 4, .6)
    for q in range(8): m.add(hat(), T + q * b / 2, .6, .25)
    for q in (0, .75, 1.5, 2.5, 3.25):
        for k, n in enumerate(c): m.add(strings(n, b * .5, 3000), T + q * b, .34, (-.5, 0, .5)[k])
    if i % 8 == 0: m.add(cym(), T, .8)
    for o, n, l in mel.get(i, []): m.add(brass(n - 12, l * b), T + o * b, .6); m.add(brass(n - 5 if False else n - 24, l * b), T + o * b, .35, -.3)
    if i >= 16:
        for q in range(8): m.add(pluck(c[q % 3] + 12 + (12 if q % 4 == 3 else 0), .5), T + q * b / 2, .4, (-.5, .5)[q % 2])
finish(m, 'combate', N * bar, .16)
