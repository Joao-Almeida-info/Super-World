"""Trilha original do Super World: banda de rock sintetizada (guitarra dobrada, baixo, bateria, metais, solo).
Uso: python3 tools/rock.py [faixa ...]"""
import numpy as np, subprocess, wave, os, sys, re
R = 44100
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def midi(s): return NOTE[s[0]] + (1 if '#' in s else -1 if 'b' in s else 0) + 12 * (int(s[-1]) + 1)
def filt(x, lo=0, hi=1e9, bump=None):
    n = len(x); N = 1 << int(np.ceil(np.log2(n + 1))); F = np.fft.rfft(x, N); f = np.fft.rfftfreq(N, 1 / R)
    g = 1 / np.sqrt(1 + (f / hi) ** 6) if hi < 1e8 else np.ones_like(f)
    if lo: g = g * (f / lo) ** 2 / np.sqrt(1 + (f / lo) ** 4)
    if bump: g = g * (1 + bump[1] * np.exp(-(np.log2((f + 1) / bump[0])) ** 2 / .35))
    return np.fft.irfft(F * g, N)[:n]
class Bus:
    def __init__(s, d): s.x = np.zeros(int((d + 5) * R))
    def add(s, y, t, v=1.):
        i = max(0, int(t * R)); n = min(len(y), len(s.x) - i); s.x[i:i + n] += y[:n] * v
class Song:
    def __init__(s, name, bpm, bars, seed=1):
        s.name = name; s.b = 60 / bpm; s.bar = 4 * s.b; s.d = bars * s.bar; s.rng = np.random.default_rng(seed)
        s.g = {k: Bus(s.d) for k in ('gl', 'gr', 'lead', 'lead2', 'bass', 'kick', 'snare', 'hat', 'cym', 'brl', 'brr', 'clean', 'cleanr', 'org', 'keys', 'crowd')}
    # corda: dente de serra com ataque de palheta
    def string(s, m, d, mute=False, det=0.):
        n = int(d * R); t = np.arange(n) / R; f = hz(m + det); p = f * t + s.rng.random()
        x = 2 * (p % 1) - 1; x += .5 * (2 * ((p * 1.003 + .4) % 1) - 1)
        e = np.exp(-t * (15 if mute else .9)) * np.minimum(1, t * 700); r = min(n, int(.012 * R)); e[-r:] *= np.linspace(1, 0, r)
        return x * e + s.rng.normal(0, .5, n) * np.exp(-t * 260)
    def power(s, root, T, d, v=1., mute=False, full=None):
        for k, bus in enumerate(('gl', 'gr')):
            j = s.rng.normal(0, .004) + .006 * k
            for q, iv in enumerate(full or (0, 7, 12)): s.g[bus].add(s.string(root + iv, d, mute, s.rng.normal(0, .035)), T + j, v * (1 if q == 0 else .8))
    # ritmo de guitarra em 16 passos: X acorde solto, x abafado, - segura, . pausa
    def riff(s, bar, root, pat, v=1., full=None):
        i = 0
        while i < 16:
            c = pat[i]
            if c in 'Xx':
                j = i + 1
                while j < 16 and pat[j] == '-': j += 1
                s.power(root, bar * s.bar + i * s.b / 4, (j - i) * s.b / 4 * (.98 if c == 'X' else .9), v * (1 if c == 'X' else .85), c == 'x', full if c == 'X' else (0, 7)); i = j
            else: i += 1
    def bassline(s, bar, root, pat='x.x.x.x.x.x.x.x.', v=1.):
        for i, c in enumerate(pat):
            if c in '.-': continue
            j = i + 1
            while j < 16 and pat[j] in '.-': j += 1
            m = root + {'x': 0, 'o': 12, '5': 7, '3': 4, '7': 10, 'm': 3}[c]; n = int((j - i) * s.b / 4 * R * .95); t = np.arange(n) / R; p = hz(m) * t
            x = np.tanh(1.8 * (np.sin(2 * np.pi * p) + .5 * (2 * (p % 1) - 1))) * np.exp(-t * 1.5) * np.minimum(1, t * 400); r = min(n, 500); x[-r:] *= np.linspace(1, 0, r)
            s.g['bass'].add(x, bar * s.bar + i * s.b / 4, v)
    # melodia: "E5:1 F#5:.5 r:1"; ~ antes da nota = desliza até ela
    def tune(s, bar, txt, bus='lead', v=1., up=0, kind='lead', off=0.):
        T = bar * s.bar + off * s.b; last = None
        for tok in txt.split():
            if tok == '|': continue
            n, l = tok.split(':'); l = float(l); sl = n[0] == '~'; n = n.lstrip('~')
            if n != 'r':
                m = midi(n) + up; d = l * s.b
                y = s.voice(kind, m, d, (last if sl and last else None)); s.g[bus].add(y, T, v)
                if kind == 'brass': s.g['brr'].add(s.voice(kind, m + .07, d, None), T + .011, v)
                last = m
            T += l * s.b
    def voice(s, kind, m, d, frm=None):
        n = int(d * R * 1.02); t = np.arange(n) / R
        if kind == 'lead':
            a = m if frm is None else frm; bend = np.clip(t / .09, 0, 1); note = a + (m - a) * bend if frm is not None else m - .8 * np.exp(-t * 55)
            note = note + .28 * np.sin(2 * np.pi * 5.8 * t) * np.clip((t - .16) * 5, 0, 1); p = np.cumsum(hz(note)) / R
            x = 2 * (p % 1) - 1 + .7 * np.sin(2 * np.pi * p); e = np.minimum(1, t * 350) * np.exp(-t * .5)
        elif kind == 'brass':
            p = np.cumsum(hz(m - .5 * np.exp(-t * 40) + .07 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 2 - .5, 0, 1))) / R; x = sum(2 * ((p * k + s.rng.random()) % 1) - 1 for k in (1, 1.004, .996)) / 2; x = filt(x, 150, 3600); e = np.minimum(1, t * 45) * (.62 + .38 * np.exp(-t * 6))
        elif kind == 'flute':
            p = np.cumsum(hz(m + .12 * np.sin(2 * np.pi * 5 * t) * np.clip(t * 3 - .6, 0, 1))) / R; x = np.sin(2 * np.pi * p) + .25 * np.sin(4 * np.pi * p) + filt(s.rng.normal(0, .1, n), 1500, 5000); e = np.minimum(1, t * 22)
        elif kind == 'piano':
            n = int((d + 1.2) * R); t = np.arange(n) / R; f = hz(m); x = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0004 * k * k) * t) * np.exp(-t * (1.1 + .55 * k) * (f / 262) ** .4) / k ** 1.25 for k in range(1, 11)); e = np.minimum(1, t * 500)
        elif kind == 'pluck':   # corda dedilhada (Karplus-Strong)
            n = int((d + .5) * R); P = max(2, int(R / hz(m))); buf = filt(s.rng.uniform(-1, 1, P), 0, 5200); y = [buf]
            for _ in range(n // P): buf = .996 * (.62 * buf + .38 * np.roll(buf, 1)); y.append(buf)
            x = np.concatenate(y)[:n] * 2.2; t = np.arange(n) / R; e = np.exp(-t * .8)
        elif kind == 'organ': p = hz(m) * t; x = sum(np.sin(2 * np.pi * p * k) * a for k, a in ((.5, .5), (1, 1), (2, .7), (3, .4), (4, .3))); e = np.minimum(1, t * 90)
        elif kind == 'pad': x = filt(sum(2 * ((hz(m + q) * t + s.rng.random()) % 1) - 1 for q in (-.08, 0, .09)), 0, 1500); e = np.minimum(1, t * 3)
        r = min(n, int(.03 * R)); e[-r:] *= np.linspace(1, 0, r); return x * e * .5
    def chord(s, bar, notes, bus, v, kind, d=4., off=0.):
        for q, m in enumerate(notes): s.g[bus].add(s.voice(kind, m, d * s.b), bar * s.bar + off * s.b + (q * .012 if kind == 'pluck' else 0), v)
    # bateria
    def kick(s, T, v=1.):
        n = int(.32 * R); t = np.arange(n) / R; s.g['kick'].add((np.sin(2 * np.pi * (48 * t + 6.5 * (1 - np.exp(-t * 38)))) * np.exp(-t * 11) + filt(s.rng.normal(0, 1, n), 2500, 7000) * np.exp(-t * 190) * 1.6) * v, T)
    def snare(s, T, v=1.):
        n = int(.34 * R); t = np.arange(n) / R; s.g['snare'].add((np.sin(2 * np.pi * (188 * t + 1.4 * (1 - np.exp(-t * 60)))) * np.exp(-t * 19) * .9 + filt(s.rng.normal(0, 1, n), 900, 9500) * np.exp(-t * 15) * 1.1) * v, T)
    def hat(s, T, v=1., open_=False):
        n = int((.32 if open_ else .07) * R); t = np.arange(n) / R; s.g['hat'].add(filt(s.rng.normal(0, 1, n), 7500) * np.exp(-t * (11 if open_ else 65)) * v, T)
    def crash(s, T, v=1.):
        n = int(2.6 * R); t = np.arange(n) / R; s.g['cym'].add(filt(s.rng.normal(0, 1, n), 3800) * (np.exp(-t * 1.9) + .8 * np.exp(-t * 14)) * v, T)
    def tom(s, T, f, v=1.):
        n = int(.42 * R); t = np.arange(n) / R; s.g['snare'].add((np.sin(2 * np.pi * (f * t + 3 * (1 - np.exp(-t * 25)))) * np.exp(-t * 8) * 1.2 + filt(s.rng.normal(0, 1, n), 800, 5000) * np.exp(-t * 55) * .5) * v, T)
    def beat(s, bar, k='x...x...x...x...', sn='....x.......x...', h='x.x.x.x.x.x.x.x.', v=1., open_=False):
        for i in range(16):
            T = bar * s.bar + i * s.b / 4 + s.rng.normal(0, .0022); a = 1 if i % 4 == 0 else .82
            if k[i] != '.': s.kick(T, v * (1 if k[i] == 'x' else .7))
            if sn[i] != '.': s.snare(T, v * (1 if sn[i] == 'x' else .3))
            if h[i] != '.': s.hat(T, v * a * (.9 if h[i] == 'x' else 1), h[i] == 'o' or open_)
    def fill(s, bar, start=2., kind=0):
        f = [190, 190, 150, 150, 118, 118, 92, 92] if kind == 0 else [0, 0, 0, 0, 190, 150, 118, 92]
        n = int((4 - start) * 4)
        for i in range(n):
            T = bar * s.bar + (start + i / 4) * s.b; q = f[int(i * 8 / n)]; (s.snare(T, .55 + .45 * i / n) if q == 0 else s.tom(T, q, .8 + .3 * i / n))
    def hey(s, T, v=1.):
        # coro da torcida: "hey!" com oito vozes de formante
        for q in range(8):
            n = int(.3 * R); t = np.arange(n) / R; f = 150 * 2 ** (s.rng.normal(0, 3) / 12) * (1 + .22 * np.exp(-t * 16) - .2 * t); p = np.cumsum(f) / R; x = 2 * (p % 1) - 1 + s.rng.normal(0, .12, n)
            y = filt(x, 0, 700, (560 + 60 * s.rng.random(), 3)) + filt(x, 1500, 2700, (2000 + 200 * s.rng.random(), 3)) * .7; s.g['crowd'].add(y * np.minimum(1, t * 60) * np.exp(-np.maximum(0, t - .12) * 14) * .2, T + s.rng.random() * .03, v)
    def mix(s, vol, wet=.16, drive=7., q='1.5', lead_delay=.28):
        g = {k: b.x for k, b in s.g.items()}; nz = lambda x, l: x * (l / (np.sqrt(np.mean(x[np.abs(x) > 1e-5] ** 2)) + 1e-9)) if np.any(np.abs(x) > 1e-5) else x
        def amp(x, dr):
            x = nz(filt(x, 95), .22); y = np.tanh(x * dr); y = np.tanh(filt(y, 60, 7000) * 1.6 + .08); return filt(y, 85, 4300, (2300, .9))
        out = [np.zeros_like(g['gl']), np.zeros_like(g['gl'])]
        def put(x, l, pan=0.):
            x = nz(x, l * vol.get('_', 1)); out[0][:] += x * (1 - max(0, pan)); out[1][:] += x * (1 + min(0, pan))
        V = lambda k: vol.get(k, 0)
        if V('gtr'): put(amp(g['gl'], drive), .1 * V('gtr'), -.8); put(amp(g['gr'], drive * .9), .1 * V('gtr'), .8)
        for k, pan in (('lead', .12), ('lead2', -.35)):
            if V(k) and g[k].any():
                x = np.tanh(nz(g[k], .3) * 6); x = filt(x, 220, 5200, (1500, .8)); dl = int(lead_delay * R); e = np.zeros_like(x); e[dl:] = x[:-dl] * .3; e[2 * dl:] += x[:-2 * dl] * .12; put(x + e, .125 * V(k), pan)
        for k, pan in (('brl', -.45), ('brr', .45), ('clean', -.55), ('cleanr', .55), ('org', .25), ('keys', -.1), ('crowd', 0)):
            kk = {'brr': 'brl', 'cleanr': 'clean'}.get(k, k)
            if V(kk) and g[k].any(): put(g[k], .085 * V(kk), pan)
        if V('bass'): put(filt(g['bass'], 38, 1900), .092 * V('bass'))
        dr = lambda k, l: out[0].__iadd__(g[k] * l) is not None and out[1].__iadd__(g[k] * l) is not None
        D = V('drums'); dr('kick', .38 * D); dr('snare', .34 * D); out[0] += g['hat'] * .10 * D; out[1] += g['hat'] * .17 * D; out[0] += g['cym'] * .17 * D; out[1] += g['cym'] * .13 * D
        room = nz(g['snare'] + .4 * g['cym'] + .15 * g['kick'], .1) * D if D else 0; res = []
        for c, ch in enumerate(out):
            n = int(1.5 * R); r2 = np.random.default_rng(9 + c); ir = filt(r2.normal(0, 1, n) * np.exp(-np.arange(n) / R * 4.2), 250, 5000); ir /= np.sqrt((ir ** 2).sum()); src = ch * .5 + (room if D else 0) * .35; N = 1 << int(np.ceil(np.log2(len(ch) + n)))
            y = ch + np.fft.irfft(np.fft.rfft(src, N) * np.fft.rfft(ir, N), N)[:len(ch)] * wet * 2
            k = int(s.d * R); z = y[:k].copy(); tail = y[k:]; z[:len(tail)] += tail[:k]; res.append(z)
        x = np.stack(res, 1); x /= np.percentile(np.abs(x), 99.7); x = np.tanh(x * 1.25) * .84
        f = '/tmp/_%s.wav' % s.name
        with wave.open(f, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32000).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', q, 'music/%s.ogg' % s.name], check=True); print(s.name, round(s.d, 1), 's', os.path.getsize('music/%s.ogg' % s.name) // 1000, 'KB', flush=True)
r = midi
# as oito notas da Mestra Ione
OITO = 'B4:.5 E5:.5 F#5:.5 G#5:1.5 F#5:.5 E5:.5 | C#5:1 B4:3'

def tema():   # Coração de Faísca: mi maior, 168
    s = Song('tema', 168, 44)
    # entrada: bumbo, convenções e as oito notas
    for i, (c, p) in enumerate([('E2', 'X-----X-----X---'), ('A2', 'X-----X-----X---'), ('E2', 'X-----X-----X---'), ('B2', 'X-X-X-X-xxxxxxxx')]):
        s.riff(i, r(c), p); s.bassline(i, r(c) - 12, 'x-----x-----x---' if i < 3 else 'x-x-x-x-xxxxxxxx'); s.beat(i, 'x.....x.....x...', 'x.....x.....x...' if i < 3 else 'x.x.x.x.........', '................'); s.crash(i * s.bar, .8)
    s.fill(3, 2, 1); s.tune(0, OITO, up=0); s.tune(2, 'B4:.5 E5:.5 F#5:.5 G#5:1.5 B5:.5 C#6:.5 | B5:3 r:1')
    ver = ['E2', 'E2', 'G2', 'A2', 'E2', 'E2', 'C3', 'D3']
    for k in range(2):
        for i, c in enumerate(ver):
            B = 4 + k * 8 + i; s.riff(B, r(c), 'X-xxxxX-xxX-xxxx' if i % 2 == 0 else 'xxX-xxX-xxxxX-X-'); s.bassline(B, r(c) - 12, 'x.x.x.x.x.x.x.o.'); s.beat(B, 'x..x..x.x..x..x.', '....x.......x...')
        s.crash((4 + k * 8) * s.bar, .7); s.fill(11 + k * 8, 3)
    a = 'E5:.5 r:.5 E5:.5 G5:.5 A5:1 B5:1 | r:.5 B5:.5 A5:.5 G5:.5 A5:.5 G5:.5 E5:1 | r:.5 D5:.5 E5:.5 G5:.5 ~A5:1.5 G5:.5 | E5:.5 G5:.5 A5:1 B5:1.5 r:.5 | '
    s.tune(4, a + 'E5:.5 r:.5 E5:.5 G5:.5 A5:1 B5:1 | r:.5 D6:.5 B5:.5 A5:.5 B5:1 G5:1 | E5:1 G5:.5 C6:1.5 B5:.5 A5:.5 | F#5:1 A5:1 D6:1.5 r:.5'); s.tune(12, a.replace('B5:1.5 r:.5 |', 'D6:1.5 r:.5 |') + 'E5:.5 r:.5 G5:.5 A5:.5 B5:1 D6:1 | r:.5 E6:.5 D6:.5 B5:.5 A5:.5 B5:.5 G5:1 | C6:1 E6:1 ~G6:1.5 E6:.5 | D6:1 F#6:1 ~A6:2', 'brl', .9, -12, 'brass')
    # refrão: hino
    P = [['A2', 'B2', 'G#2', 'C#3', 'A2', 'B2', 'E2', 'E2'], ['A2', 'B2', 'G#2', 'C#3', 'C3', 'D3', 'E2', 'E2']]
    H = 'B4:.5 E5:.5 F#5:.5 G#5:1.5 F#5:.5 E5:.5 | F#5:1 D#5:.5 B4:.5 F#5:1 B5:1 | B5:1.5 G#5:.5 D#5:1 G#5:1 | G#5:.5 F#5:.5 E5:1 C#5:1 E5:1 | '
    e1 = 'C#6:1.5 B5:.5 A5:1 E5:1 | B5:1.5 A5:.5 F#5:1 B5:1 | G#5:3 F#5:.5 G#5:.5 | B5:3 r:1'; e2 = 'E6:1.5 D6:.5 C6:1 G5:1 | F#6:1.5 E6:.5 D6:1 A5:1 | E6:4 | ~G#6:3 r:1'
    for k in range(2):
        up = 0
        for i, c in enumerate(P[k]):
            B = 20 + k * 8 + i; s.riff(B, r(c) + up, 'X---X---X---X-X-' if i < 6 else 'X-X-X-XxX-X-X-X-', 1.05); s.bassline(B, r(c) - 12 + up, 'x.x.x.x.5.5.o.5.'); s.beat(B, 'x...x...x...x...', '..x...x...x...x.' if i in (3,) else '....x.......x...', 'o...o...o...o...', 1.05)
            if i % 2 == 0: s.crash(B * s.bar, .55)
            third = 3 if c in ('G#2', 'C#3') else 4
            s.chord(B, [r(c) + 24 + up, r(c) + 24 + third + up, r(c) + 31 + up], 'org', .5, 'organ')
        s.tune(20 + k * 8, H + (e1 if k == 0 else e2)); s.tune(20 + k * 8, H + (e1 if k == 0 else e2), 'brl', .8, -12, 'brass'); s.fill(27 + k * 8, 2)
        for q in (6, 7): s.hey((20 + k * 8 + q) * s.bar + 1 * s.b); s.hey((20 + k * 8 + q) * s.bar + 3 * s.b)
    # solo e volta
    S = ['C#3', 'A2', 'E2', 'B2', 'C#3', 'A2', 'C3', 'B2']
    for i, c in enumerate(S):
        B = 36 + i; s.riff(B, r(c), 'xxxxX-xxxxX-X-X-'); s.bassline(B, r(c) - 12); s.beat(B, 'x.xxx.xxx.xxx.xx', '....x.......x...')
    s.crash(36 * s.bar); s.fill(43, 1, 1)
    s.tune(36, 'C#6:.5 E6:.5 G#6:1 ~F#6:.5 E6:.5 C#6:1 | E6:.25 C#6:.25 A5:.25 E5:.25 A5:.25 C#6:.25 E6:.25 A6:.25 ~C#7:2 | B6:.5 G#6:.5 E6:.5 B5:.5 E6:.5 G#6:.5 B6:1 | ~D#7:1.5 B6:.5 F#6:1 D#6:1 | C#6:.25 D#6:.25 E6:.25 G#6:.25 F#6:.25 E6:.25 D#6:.25 C#6:.25 E6:1 G#6:1 | A6:1 G#6:.5 E6:.5 C#6:1 E6:1 | C6:.5 E6:.5 G6:.5 C7:.5 ~B6:1 G6:1 | F#6:.5 A6:.5 B6:3')
    s.mix({'gtr': 1.15, 'lead': 1.0, 'brl': .55, 'org': .4, 'bass': 1., 'drums': 1., 'crowd': .7})

def combate():   # Punho e Pulso: mi menor, 186
    s = Song('combate', 186, 40, 2)
    A = ['E2', 'E2', 'G2', 'F2', 'E2', 'E2', 'Bb2', 'A2']
    for k in range(2):
        for i, c in enumerate(A):
            B = k * 8 + i; s.riff(B, r(c), 'xxxxX-xxxxX-xxxx' if i % 4 < 2 else 'X-xxX-xxX-xxX-X-'); s.bassline(B, r(c) - 12, 'x.xxx.xxx.xxx.xx'); s.beat(B, 'x.xxx.xxx.xxx.xx', '....x.......x...')
        s.crash(k * 8 * s.bar); s.fill(k * 8 + 7, 2)
    s.tune(0, 'r:4 | r:2 E5:.25 G5:.25 A5:.25 Bb5:.25 ~B5:1 | r:4 | r:2 C6:.5 B5:.5 G5:.5 F5:.5 | r:4 | r:2 E6:.25 D6:.25 B5:.25 A5:.25 G5:1 | Bb5:2 ~D6:2 | C#6:2 ~E6:2')
    s.tune(8, 'E5:.5 E5:.5 G5:1 E5:.5 B5:1.5 | A5:.5 G5:.5 E5:1 D5:1 E5:1 | G5:.5 G5:.5 B5:1 G5:.5 D6:1.5 | C6:1 A5:1 F5:1 A5:1 | E5:.5 E5:.5 G5:1 E5:.5 B5:1.5 | D6:.5 B5:.5 A5:1 G5:1 B5:1 | D6:1.5 C6:.5 Bb5:1 F5:1 | E6:1.5 C#6:.5 A5:2'); s.tune(8, 'r:3 E4:.5 E4:.5 | r:4 | r:3 G4:.5 G4:.5 | F4:1 r:1 F4:1 r:1 | r:3 E4:.5 E4:.5 | r:4 | Bb4:2 D5:2 | A4:1 C#5:1 E5:2', 'brl', 1, 0, 'brass')
    C = ['C3', 'D3', 'E2', 'G2', 'C3', 'D3', 'B2', 'B2', 'A2', 'B2', 'G2', 'C3', 'A2', 'Bb2', 'B2', 'B2']
    T = 'E6:1.5 D6:.5 C6:1 G5:1 | A5:1.5 B5:.5 D6:2 | B5:1 G5:.5 E5:.5 B5:1 E6:1 | D6:3 B5:1 | E6:1.5 D6:.5 C6:1 E6:1 | F#6:1.5 E6:.5 D6:1 A5:1 | D#6:2 F#6:2 | ~B6:3 r:1 | C6:1 E6:1 A6:1 G6:1 | F#6:1.5 D#6:.5 B5:2 | D6:1 B5:1 G5:1 D6:1 | E6:1.5 D6:.5 C6:2 | A5:.5 B5:.5 C6:1 E6:1 A6:1 | Bb6:1.5 A6:.5 F6:1 D6:1 | F#6:1 ~B6:3 | r:2 B5:.5 D#6:.5 F#6:.5 A6:.5'
    for i, c in enumerate(C):
        B = 16 + i; s.riff(B, r(c), 'X---xxX---xxX-X-'); s.bassline(B, r(c) - 12, 'x.x.x.x.x.x.o.5.'); s.beat(B, 'x..xx..xx..xx..x', '....x.......x...', 'o...o...o...o...')
        if i % 4 == 0: s.crash(B * s.bar, .7)
    s.tune(16, T); s.tune(16, T, 'brl', 1, -12, 'brass'); s.fill(31, 2)
    for i in range(8):   # quebra: tudo junto, meio tempo
        B = 32 + i; c = ['E2', 'E2', 'F2', 'F2', 'E2', 'E2', 'G2', 'Bb2'][i]; s.riff(B, r(c), 'X--x--X--x--X-X-'); s.bassline(B, r(c) - 12, 'x--x--x--x--x-x-'); s.beat(B, 'x..x..x..x..x.x.', '........x.......' if i < 6 else 'x.x.x.x.xxxxxxxx', 'o...o...o...o...')
        for q in (1, 3): s.hey(B * s.bar + q * s.b, .9)
    s.crash(32 * s.bar); s.tune(32, 'E5:.25 F5:.25 G5:.25 Bb5:.25 B5:.25 D6:.25 E6:.25 F6:.25 ~G6:2 | E6:2 ~B5:2 | F5:.25 A5:.25 C6:.25 F6:.25 E6:.25 C6:.25 A5:.25 F5:.25 A5:2 | C6:2 ~F6:2 | E6:.5 B5:.5 G5:.5 B5:.5 E6:.5 G6:.5 ~B6:1 | A6:.5 G6:.5 E6:1 D6:1 B5:1 | B5:1 D6:1 G6:2 | Bb6:1 A6:1 F6:1 D6:1')
    s.mix({'gtr': 1.3, 'lead': .95, 'brl': .5, 'bass': 1., 'drums': 1.08, 'crowd': .8}, .12, 9.)

def chefe():   # Campeão!: ré menor, 156, metais e bumbo duplo
    s = Song('chefe', 156, 40, 3)
    def bloc(B0, cs, pat, k, h='o...o...o...o...'):
        for i, c in enumerate(cs):
            s.riff(B0 + i, r(c), pat[i % len(pat)]); s.bassline(B0 + i, r(c) - 12, 'x.x.x.x.x.x.x.x.'); s.beat(B0 + i, k, '....x.......x...', h)
            if i % 4 == 0: s.crash((B0 + i) * s.bar, .7)
    bloc(0, ['D2', 'D2', 'Bb2', 'C3', 'D2', 'D2', 'Eb2', 'E2'], ['X-----X---X-xxxx', 'X-----X---X-X-X-'], 'xxxxxxxxxxxxxxxx'); s.fill(7, 2)
    f = 'D5:1.5 A4:.5 D5:.5 E5:.5 F5:1 | E5:1.5 C5:.5 A4:2 | D5:1.5 F5:.5 Bb5:1 A5:1 | G5:1.5 E5:.5 C5:2 | D5:1.5 A4:.5 D5:.5 E5:.5 F5:1 | A5:1.5 F5:.5 D5:2 | Bb5:1 G5:1 Eb5:2 | B5:1 G#5:1 E5:2'
    s.tune(0, f, 'brl', 1, 0, 'brass'); s.tune(0, f, 'brl', .8, -12, 'brass')
    bloc(8, ['D2', 'F2', 'G2', 'Bb2', 'D2', 'F2', 'G2', 'A2'], ['X-xxxxX-xxxxX-xx'], 'x..xx..xx..xx..x', 'x.x.x.x.x.x.x.x.'); s.fill(15, 1)
    s.tune(8, 'r:1 D5:.5 F5:.5 G5:1 ~A5:1 | C6:1 A5:1 F5:1 A5:1 | r:1 Bb5:.5 A5:.5 G5:1 D5:1 | F5:1 G5:1 ~Bb5:2 | r:1 D6:.5 C6:.5 A5:1 F5:1 | A5:1 C6:1 ~F6:2 | D6:1 Bb5:1 G5:1 Bb5:1 | A5:1 C#6:1 E6:2')
    R1 = ['Bb2', 'C3', 'A2', 'D3', 'Bb2', 'C3', 'D3', 'D3', 'B2', 'C#3', 'A#2', 'D#3', 'B2', 'C#3', 'A2', 'A2']
    m1 = 'D6:1.5 C6:.5 Bb5:1 F5:1 | E6:1.5 D6:.5 C6:1 G5:1 | E6:1 C#6:1 A5:1 E6:1 | F6:2.5 E6:.5 D6:1 | D6:1 F6:1 Bb6:1 A6:1 | G6:1.5 E6:.5 C6:2 | A6:4 | ~F#6:2 A6:2 | '
    bloc(16, R1, ['X---X---X---X-X-'], 'x.x.x.x.x.x.x.x.')
    s.tune(16, m1); s.tune(16, m1, 'brl', 1, -12, 'brass'); m2 = m1.rsplit('|', 3)[0]; s.tune(24, m2, up=1); s.tune(24, m2, 'brl', 1, -11, 'brass'); s.tune(30, 'E6:.5 C#6:.5 A5:.5 C#6:.5 E6:.5 G6:.5 ~A6:1 | A6:3 r:1'); s.fill(31, 2)
    bloc(32, ['D2', 'D2', 'D2', 'D2', 'D2', 'D2', 'A2', 'A2'], ['X--X--X-X--X--X-'], 'x..x..x.x..x..x.', '................')
    for i in range(8):
        for q in (0, 1.5, 3): s.hey((32 + i) * s.bar + q * s.b, .9)
        for q in (1, 2, 2.5): s.tom((32 + i) * s.bar + q * s.b, 95, .7)
    s.tune(34, 'D6:.25 F6:.25 A6:.25 F6:.25 D6:.25 F6:.25 A6:.25 F6:.25 C6:.25 E6:.25 G6:.25 E6:.25 C6:.25 E6:.25 G6:.25 E6:.25 | Bb5:.25 D6:.25 F6:.25 D6:.25 Bb5:.25 D6:.25 F6:.25 D6:.25 A5:.25 C#6:.25 E6:.25 C#6:.25 ~A6:1 | D6:.5 E6:.5 F6:.5 G6:.5 ~A6:2 | Bb6:1 A6:1 F6:1 D6:1 | C#6:.25 E6:.25 G6:.25 A6:.25 G6:.25 E6:.25 C#6:.25 A5:.25 C#6:.5 E6:.5 A6:1 | ~C#7:4')
    s.fill(39, 0, 1); s.mix({'gtr': 1.2, 'lead': .9, 'brl': .85, 'bass': 1., 'drums': 1.05, 'crowd': .8}, .2, 8.)

def voo():   # Rasga o Céu: ré maior, 150, sobe de tom
    s = Song('voo', 150, 36, 4)
    P = ['D3', 'A2', 'B2', 'G2', 'D3', 'A2', 'G2', 'A2']; M = [0, 0, 1, 0, 0, 0, 0, 0]
    a = 'F#5:1.5 A5:.5 D6:2 | C#6:1 A5:1 E5:2 | D6:1.5 C#6:.5 B5:1 F#5:1 | G5:1 A5:1 B5:2 | F#5:1.5 A5:.5 D6:1 F#6:1 | E6:1.5 C#6:.5 A5:2 | B5:1 D6:1 G6:1.5 F#6:.5 | E6:4'
    b = 'A6:1.5 F#6:.5 D6:1 F#6:1 | E6:1.5 C#6:.5 A5:1 C#6:1 | D6:.5 E6:.5 F#6:1 B6:1 A6:1 | G6:1.5 F#6:.5 D6:2 | A6:1 F#6:.5 D6:.5 A6:1 ~D7:1 | C#7:1.5 A6:.5 E6:2 | B6:1 A6:1 G6:1 D6:1 | E6:1 ~A6:3'
    for k, up in enumerate((0, 0, 3, 5)):
        n = 8
        for i, c in enumerate(P):
            B = k * 8 + i; q = r(c) + up; q -= 12 if q > 52 else 0
            s.riff(B, q, 'X-------X-------' if k == 0 else 'X---X-X---X-X-X-'); s.bassline(B, q - 12, 'x.x.x.x.x.x.5.o.'); s.beat(B, 'x.....x.x.....x.' if k else 'x.......x.......', '....x.......x...', 'x.x.x.x.x.x.x.x.' if k == 0 else 'o...o...o...o...')
            t = [q + 24, q + 24 + (3 if M[i] else 4), q + 31, q + 36]
            for z in range(16): s.g['clean' if z % 2 else 'cleanr'].add(s.voice('pluck', t[[0, 2, 1, 3, 2, 1, 3, 2][z % 8]] + (12 if t[0] < 64 else 0), s.b / 4), B * s.bar + z * s.b / 4, .8)
            s.chord(B, t[:3], 'keys', .5, 'pad')
        s.crash(k * 8 * s.bar); s.fill(k * 8 + 7, 2.5); s.tune(k * 8, a if k % 2 == 0 else b, up=up)
        if k >= 2: s.tune(k * 8, a if k % 2 == 0 else b, 'lead2', .7, up - 5 if False else up - 12)
    for i, c in enumerate(['Eb3', 'F3', 'G2', 'A2']): B = 32 + i; s.riff(B, r(c) - (12 if r(c) > 50 else 0), 'X-xxX-xxX-xxX-X-'); s.bassline(B, r(c) - 24 if r(c) > 50 else r(c) - 12); s.beat(B, 'x.x.x.x.x.x.x.x.')
    s.tune(32, 'Bb5:1 G5:1 Eb6:2 | C6:1 A5:1 F6:2 | D6:1 B5:1 G6:2 | E6:1 C#6:1 ~A6:2'); s.fill(35, 1, 1)
    s.mix({'gtr': .95, 'lead': 1., 'lead2': .5, 'clean': .6, 'keys': .45, 'bass': .95, 'drums': .95}, .24, 6., lead_delay=.3)

def estrada():   # Estrada Aberta: sol maior, 118, violão na frente
    s = Song('estrada', 118, 32, 5)
    P = ['G2', 'D3', 'E3', 'C3', 'G2', 'D3', 'C3', 'D3']; mi = [0, 0, 1, 0, 0, 0, 0, 0]
    for B in range(32):
        k = B // 8; i = B % 8; q = r(P[i]); T = q + 12; ch = [T, T + 7, T + 12, T + 12 + (3 if mi[i] else 4), T + 19]
        for z, c in enumerate('x..xx.x.x.xxx.x.'):
            if c == 'x': s.chord(B, ch if z % 8 in (0, 4) else ch[2:], 'clean' if z % 4 < 2 else 'cleanr', .55 if z % 4 else .8, 'pluck', .6, z / 4)
        low = q - 12 if q > 45 else q
        if k >= 1: s.bassline(B, low if low < 44 else low - 12, 'x.....x.x...5.x.'); s.beat(B, 'x.....x.x.......', '....x..,....x..,'.replace(',', 'o'), 'x.x.x.x.x.x.x.x.', .8)
        else: s.beat(B, 'x.......x.......', '................', '....x.......x...', .6)
        if k == 2: s.riff(B, q if q < 52 else q - 12, 'X-------X---X---', .8)
        if k >= 2: s.chord(B, [T + 12, T + 12 + (3 if mi[i] else 4), T + 19], 'keys', .5, 'pad')
    a = 'r:1 B5:1 D6:1.5 B5:.5 | A5:1 F#5:1 D5:2 | r:1 G5:.5 A5:.5 B5:1 E6:1 | D6:1.5 C6:.5 G5:2 | r:1 B5:1 D6:1 G6:1 | F#6:1.5 D6:.5 A5:2 | E5:.5 G5:.5 C6:1 B5:1 G5:1 | A5:3 r:1'
    s.tune(8, a, 'brl', 1, -12, 'flute'); s.tune(16, 'D5:.5 G5:.5 A5:.5 B5:1.5 A5:.5 G5:.5 | F#5:1 E5:1 D5:2 | E5:.5 G5:.5 B5:1 E6:1.5 D6:.5 | C6:2 G5:2 | D5:.5 G5:.5 A5:.5 B5:1.5 D6:.5 G6:.5 | F#6:1.5 E6:.5 D6:2 | E6:1 D6:1 C6:1 G5:1 | A5:2 ~D6:2'); s.tune(24, a, 'brl', 1, 0, 'flute')
    for b in (8, 16, 24): s.crash(b * s.bar, .45); s.fill(b - 1, 3)
    s.mix({'gtr': .5, 'lead': .62, 'brl': .5, 'clean': 1.1, 'keys': .4, 'bass': .75, 'drums': .55}, .22, 3.5, '1')

def vila():   # Praça: fá maior, 124, funk com metais
    s = Song('vila', 124, 32, 6)
    P = ['F2', 'D2', 'Bb2', 'C2', 'F2', 'A2', 'Bb2', 'C2']; mi = [0, 1, 0, 0, 0, 1, 0, 0]
    for B in range(32):
        i = B % 8; q = r(P[i]); T = q + 24; ch = [T, T + (3 if mi[i] else 4), T + 7]; ch = [c - 12 if c > 72 else c for c in ch]
        s.bassline(B, q - 0 if q < 42 else q - 12, 'x..x..o.x.x.5.7.' if i % 2 == 0 else 'x..o..x.5.x.o.5.')
        for z in (2, 6, 7, 10, 14): s.chord(B, ch, 'clean' if z % 4 == 2 else 'cleanr', .8, 'pluck', .22, z / 4)
        s.beat(B, 'x..x..x...x..x..' if B % 2 else 'x.....x.x.....x.', '....x..o.o..x...', 'x.xxx.xxx.xxx.xx', .85); s.chord(B, ch, 'org', .4, 'organ', .4, .5); s.chord(B, ch, 'org', .4, 'organ', .4, 2.5)
        for z in (1, 3): s.g['snare'].add(filt(s.rng.normal(0, 1, 3000), 900, 3500) * np.exp(-np.arange(3000) / R * 70), B * s.bar + z * s.b, .5)
    a = 'C5:.5 F5:.5 A5:.5 C6:.5 r:.5 A5:.5 F5:1 | D5:.5 F5:.5 A5:1 G5:.5 F5:.5 D5:1 | Bb5:.5 r:.5 Bb5:.5 A5:.5 F5:1 D5:1 | E5:.5 G5:.5 C6:1 r:2 | '
    s.tune(0, a + 'C6:.5 A5:.5 F5:.5 A5:.5 C6:1 F6:1 | E6:.5 C6:.5 A5:1 r:.5 E5:.5 A5:1 | D6:.5 C6:.5 Bb5:.5 F5:.5 D5:1 F5:1 | G5:.5 E5:.5 G5:.5 Bb5:.5 C6:1.5 r:.5', 'keys', 1, 0, 'flute'); s.tune(8, a + a, 'brl', 1, -12, 'brass')
    s.tune(16, 'F6:1 C6:.5 A5:.5 F6:1 C6:1 | D6:1.5 A5:.5 F5:2 | r:.5 Bb5:.5 D6:.5 F6:.5 G6:1 F6:1 | E6:1 C6:1 G5:2 | F6:1 C6:.5 A5:.5 F6:1 A6:1 | G6:1 E6:1 C6:2 | D6:.5 F6:.5 Bb6:1 A6:1 F6:1 | G6:3 r:1', 'keys', 1, -12, 'piano'); s.tune(24, a + a, 'brl', .9, 0, 'brass'); s.tune(24, a + a, 'keys', .8, 0, 'flute')
    for b in (0, 8, 16, 24): s.crash(b * s.bar, .4); s.fill(b + 7, 3)
    s.mix({'brl': .75, 'clean': .85, 'org': .45, 'keys': .7, 'bass': 1.1, 'drums': .62}, .16, 3., '1')

ALL = {f.__name__: f for f in (tema, combate, chefe, voo, estrada, vila)}
for n in (sys.argv[1:] or ALL): ALL[n]()
