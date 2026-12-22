"""Звук интро GraphicArts: полный синтез на numpy, без сэмплов (права целиком ваши).
    python tools/sound.py        → audio/v1.wav, audio/v2.wav (48 кГц, 24 бит)
Звуковой знак бренда: G → A → D (инициалы Graphic Arts + разрешение). Тайминг — как в film1.js / film2.js.
"""
import os, wave
import numpy as np

SR = 48000
PEAK = .80
rs = np.random.default_rng(11)
N2F = lambda m: 440 * 2 ** ((m - 69) / 12)
D1, D2, G2, A2, D3, G3, A3, D4, G4, A4, D5, G5, A5, D6 = 26, 38, 43, 45, 50, 55, 57, 62, 67, 69, 74, 79, 81, 86


def T(d): return np.arange(int(d * SR)) / SR
def noise(d): return rs.standard_normal(int(d * SR))
def env(d, a=.002, k=6.): t = T(d); return np.minimum(1, t / a) * np.exp(-k * t) * np.minimum(1, (d - t) / .01)
def sat(x, g=1.): return np.tanh(x * g) / np.tanh(g)


def filt(x, lo=None, hi=None, o=2):
    n = len(x); M = 1 << int(np.ceil(np.log2(n + 4096))); f = np.fft.rfftfreq(M, 1 / SR); H = np.ones_like(f)
    if hi: H /= np.sqrt(1 + (f / hi) ** (2 * o))
    if lo: H /= np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * o))
    return np.fft.irfft(np.fft.rfft(x, M) * H, M)[:n]


def sweep(x, fc, bw=.6, low=False, B=2048):
    """Полоса (или ФНЧ) с меняющейся частотой: fc(u), u = 0..1"""
    h = B // 4; w = np.hanning(B + 1)[:-1]; y = np.zeros(len(x) + 2 * B); xp = np.concatenate([np.zeros(B), x, np.zeros(B)]); f = np.fft.rfftfreq(B, 1 / SR); lf = np.log2(np.maximum(f, 1))
    for s in range(0, len(x) + B, h):
        c = np.log2(fc(np.clip((s - B / 2) / len(x), 0, 1))); H = 1 / (1 + 2 ** ((lf - c) * 4)) if low else np.exp(-.5 * ((lf - c) / bw) ** 2)
        y[s:s + B] += np.fft.irfft(np.fft.rfft(xp[s:s + B] * w) * H, B)
    return y[B:B + len(x)] / 2


def osc(f, d, kind='sin', duty=.5, ph=0.):
    f = np.broadcast_to(f, (int(d * SR),)); p = np.cumsum(f) / SR + ph
    if kind == 'sin': return np.sin(2 * np.pi * p)
    if kind == 'tri': return 2 * np.abs(2 * (p % 1) - 1) - 1
    dt = f / SR; q = p % 1
    def blep(q):
        r = np.zeros_like(q); a = q < dt; b = q > 1 - dt; u = q[a] / dt[a]; r[a] = u + u - u * u - 1; u = (q[b] - 1) / dt[b]; r[b] = u * u + u + u + 1; return r
    saw = 2 * q - 1 - blep(q)
    if kind == 'saw': return saw
    q2 = (q + duty) % 1; return saw - (2 * q2 - 1 - blep(q2))


class Mix:
    def __init__(s, dur): s.n = int(dur * SR); s.d = np.zeros((2, s.n + SR * 6)); s.w = np.zeros_like(s.d); s.dl = np.zeros_like(s.d)
    def add(s, x, t, g=1., pan=0., rev=0., dly=0., move=None):
        i = int(t * SR); x = np.atleast_2d(x) * g
        if i < 0: x = x[:, -i:]; i = 0
        x = x[:, :s.d.shape[1] - i]; n = x.shape[1]
        p = np.linspace(move[0], move[1], n) if move else pan
        if x.shape[0] == 1: x = np.vstack([x[0] * np.cos((p + 1) * np.pi / 4), x[0] * np.sin((p + 1) * np.pi / 4)]) * 1.2
        s.d[:, i:i + n] += x
        if rev: s.w[:, i:i + n] += x * rev
        if dly: s.dl[:, i:i + n] += x * dly
    def verb(s, rt=2.6, pre=.018, hi=7000, lo=180):
        n = int(rt * 1.3 * SR); t = np.arange(n) / SR; out = []
        for c in range(2):
            ir = noise(rt * 1.3)[:n] * np.exp(-6.9 * t / rt); a = filt(ir, lo, hi); b = filt(ir * np.exp(-4 * t), lo, 14000) * .7; ir = np.concatenate([np.zeros(int((pre + .004 * c) * SR)), a + b]); ir /= np.sqrt((ir ** 2).sum())
            M = 1 << int(np.ceil(np.log2(s.w.shape[1] + len(ir)))); out.append(np.fft.irfft(np.fft.rfft(s.w[c], M) * np.fft.rfft(ir, M), M)[:s.w.shape[1]])
        return np.array(out)
    def out(s, path, rt=2.6, gates=(), fade=(0, 0), dtime=.3375, drive=1.0):
        x = s.dl; n = int(dtime * SR)
        for k in range(1, 5): e = np.zeros_like(x); e[:, k * n:] = x[:, :-k * n] * .5 ** k; e = e[::-1] if k % 2 else e; s.d += e; s.w += e * .3
        y = s.d + s.verb(rt)
        tt = np.arange(y.shape[1]) / SR
        for a, b in gates: y *= 1 - np.clip((tt - a) / .02, 0, 1) * (tt < b)
        y = y[:, :s.n]; tt = tt[:s.n]; y = np.array([filt(c, 24, None) for c in y])
        # гейн: пик главного удара чуть выше порога, дальше мягкая сатурация и лимитер с упреждением
        y *= drive / np.sort(np.abs(y).max(0))[int(s.n * .9985)]; lv = np.sqrt(np.convolve((y ** 2).mean(0), np.ones(4800) / 4800, 'same')); y *= np.minimum(1, (.20 / np.maximum(lv, 1e-6)) ** .30); y = sat(y, .7) * np.tanh(.7) / .7
        pk = np.abs(y).max(0); W = 240; pad = np.pad(pk, W); m = np.max(np.lib.stride_tricks.sliding_window_view(pad, 2 * W + 1)[::1], 1) if len(pk) < 6e5 else pk
        gl = np.minimum(1, PEAK / np.maximum(m, 1e-6)); gl = np.convolve(np.pad(gl, W // 2, 'edge'), np.hanning(W + 1) / np.hanning(W + 1).sum(), 'valid')[:s.n]; y *= gl
        y *= np.clip((fade[1] - tt) / (fade[1] - fade[0]), 0, 1) ** 1.5 * np.clip(tt / .003, 0, 1)
        q = (np.clip(y.T, -.999, .999) * 8388607).astype('<i4').reshape(-1); b = q.view(np.uint8).reshape(-1, 4)[:, :3].tobytes()
        with wave.open(path, 'wb') as w: w.setnchannels(2); w.setsampwidth(3); w.setframerate(SR); w.writeframes(b)
        print(path, 'peak %.2f' % np.abs(y).max(), 'rms %.3f' % np.sqrt((y ** 2).mean()))


# ---------- звуки ----------
def boom(d=1.8, f0=120, f1=34, k=2.6, click=.6):
    t = T(d); f = f1 + (f0 - f1) * np.exp(-t * 16); s = np.sin(2 * np.pi * np.cumsum(f) / SR); s = sat(s * 1.8, 1.6) * np.exp(-k * t) * np.minimum(1, (d - t) / .05)
    c = filt(noise(d), 300, 6500) * np.exp(-t * 55) * click; th = filt(noise(d), 40, 240) * np.exp(-t * 11) * 1.6; return s + c + th
def crash(d=2.2, k=2.6, lo=500, hi=9000): t = T(d); return np.vstack([filt(noise(d), lo, hi) for _ in 'LR']) * np.exp(-k * t) * np.minimum(1, t / .002) * .5
def metal(f, d=1.6, k=3.5, seed=0):
    r = np.random.default_rng(seed); t = T(d); y = np.zeros(len(t))
    for i, p in enumerate([1, 1.506, 2.0, 2.76, 3.41, 4.18, 5.43, 6.79, 8.21]): y += np.sin(2 * np.pi * f * p * (1 + r.uniform(-.003, .003)) * t + r.uniform(0, 6)) * np.exp(-t * k * (1 + i * .55)) / (1 + i * .5)
    return y * np.minimum(1, t / .001) * .4
def whoosh(d, f0, f1, peak=.6, bw=.7):
    u = np.linspace(0, 1, int(d * SR)); e = np.where(u < peak, (u / peak) ** 2.2, ((1 - u) / (1 - peak)) ** 1.6); return np.vstack([sweep(noise(d), lambda x: f0 * (f1 / f0) ** (x if x < peak else 2 * peak - x + .0), bw) for _ in 'LR']) * e * 3
def braam(ms, d=2.4, k=1.4, bright=2600, a=.012):
    t = T(d); y = np.zeros((2, len(t)))
    for m in ms:
        for i, det in enumerate((-.11, -.04, .05, .12)): y[i % 2] += osc(N2F(m + det), d, 'saw', ph=rs.random()) / len(ms) ** .6
    y = np.array([sweep(c, lambda u: 160 + bright * np.exp(-u * 5), low=True) for c in y]); return sat(y * 1.6, 1.3) * np.minimum(1, t / a) * np.exp(-k * t) * np.minimum(1, (d - t) / .1)
def bell(m, d=2.2, k=2.4, ratio=3.5, idx=1.6): t = T(d); f = N2F(m); return np.sin(2 * np.pi * f * t + idx * np.exp(-t * 7) * np.sin(2 * np.pi * f * ratio * t)) * np.exp(-k * t) * np.minimum(1, t / .002) * np.minimum(1, (d - t) / .05)
def pad(ms, d, a=.4, r=.8, bright=2400, det=.09):
    t = T(d); y = np.zeros((2, len(t)))
    for m in ms:
        for i in range(6): y[i % 2] += osc(N2F(m + rs.uniform(-det, det)), d, 'saw', ph=rs.random()) / (len(ms) * 2)
    return np.array([filt(c, 90, bright, 1) for c in y]) * np.clip(t / a, 0, 1) * np.clip((d - t) / r, 0, 1)
def riser(d, f0=200, f1=5000):
    u = np.linspace(0, 1, int(d * SR)); n = np.vstack([sweep(noise(d), lambda x: f0 * (f1 / f0) ** x, .8) for _ in 'LR']) * 2; s = osc(N2F(D3) * 2 ** (u * 2), d, 'saw') + osc(N2F(D3) * 2 ** (u * 2) * 1.008, d, 'saw'); return (n + filt(s, 200, 3000) * .22) * u ** 2.2


# ==================== ВАРИАНТ 1 — MONOLITH ====================
def v1(path):
    M = Mix(9.8); t0, ex, hG, hA, hS, wd = 1.40, 3.60, 4.95, 5.30, 5.80, 6.15
    # тёмная комната: саб-дрон и воздух
    d = 5.6; t = T(d); dr = (osc(N2F(D1), d) * .55 + filt(osc(N2F(D2) * 1.003, d, 'saw') + osc(N2F(D2) * .997, d, 'saw'), 30, 180) * .4) * np.clip(t / .8, 0, 1) * (1 + .15 * np.sin(2 * np.pi * .9 * t)) * np.clip((d - t) / .1, 0, 1); M.add(dr, 0, .30, rev=.1)
    M.add(np.vstack([filt(noise(d), 200, 900) for _ in 'LR']) * np.clip(t / 1.2, 0, 1) * np.clip((d - t) / .2, 0, 1), 0, .018, rev=.6)
    # зажигание осколка + «сердце»
    M.add(bell(D6, 2.4, 2.2, 2.76, 1.0), .30, .16, .1, rev=1.1); M.add(bell(A5, 2.4, 1.8, 1.41, .8), .34, .10, -.2, rev=1.1); M.add(boom(1.2, 80, 36, 5, .1), .30, .45, rev=.2); M.add(boom(.8, 70, 38, 7, .05), .90, .30); M.add(boom(.8, 75, 38, 7, .05), 1.10, .38)
    M.add(crash(.5, 14, 4000, 12000), .30, .12, rev=.8)
    M.add(metal(1850, 1.4, 4, 3)[::-1] * np.linspace(0, 1, int(1.4 * SR)) ** 3, t0 - 1.4, .22, rev=.4)
    # старт: пролёт мимо объектива
    M.add(whoosh(.75, 300, 5200, .42, .8), t0 - .22, .42, rev=.25); M.add(boom(1.3, 150, 40, 3.4, .5), t0 + .02, .85, rev=.15); M.add(osc(np.geomspace(1500, 160, int(.6 * SR)), .6, 'saw') * env(.6, .02, 6), t0, .07, move=(-.8, .8), rev=.4)
    # полёт: ускоряющийся гул двигателя + пролетающие «ворота» каньона
    d = ex - t0 - .05; u = np.linspace(0, 1, int(d * SR)); eng = filt(sat(sum(osc(N2F(D2 + dt) * 2 ** (u ** 2 * 1.0), d, 'saw') for dt in (-.12, 0, .1, 12.05)) * .5, 1.5), 40, 1500) * u ** .7 * (1 - .35 * np.sin(2 * np.pi * np.cumsum(6 + 22 * u) / SR)); M.add(eng, t0 + .08, .26, rev=.1)
    M.add(np.vstack([sweep(noise(d), lambda x: 350 * 8 ** x, 1.1) for _ in 'LR']) * u ** 1.6 * 2, t0 + .05, .26)
    L, c0, D = 40, 1.52, ex - 1.52
    for i, z in enumerate(range(-36, 1, 4)):
        x = c0 + D * ((z + L - .85) / (L - .85)) ** (1 / 1.6); s = .30 - .012 * i
        M.add(whoosh(s, 500 + 90 * i, 3200 + 260 * i, .5, .6), x - s / 2, .20 + .018 * i, rev=.15); M.add(boom(.35, 170, 60, 14, .3), x, .34); M.add(bell([D4, G4, A4][i % 3] + 12 * (i // 6), .5, 9, 1.0, 2.0), x, .10, pan=.7 if i % 2 else -.7, rev=.7)
    M.add(riser(1.5, 300, 6000), ex - 1.5, .20, rev=.1)
    # вылет наружу: масштаб, воздух, низкий гул монолита
    M.add(boom(1.6, 90, 30, 2.6, .2), ex + .02, .8, rev=.25); M.add(whoosh(1.0, 3500, 240, .12, .9), ex - .1, .20, rev=.35); M.add(pad([D2, A2, D3, A3], 1.7, .35, .5, 1300), ex + .25, .30, rev=.8)
    # балки втягиваются: обратная тяга
    x = noise(.68); M.add(np.vstack([sweep(x, lambda q: 180 * 18 ** q, .7)] * 2) * np.linspace(0, 1, len(x)) ** 1.8 * 3, 4.20, .20, rev=.2); M.add(metal(210, .8, 2, 5)[::-1], 4.12, .30, rev=.3); M.add(osc(np.geomspace(60, 240, int(.62 * SR)), .62, 'saw') * np.linspace(0, 1, int(.62 * SR)) ** 2, 4.24, .08)
    # три удара: G — A — D
    for h, ns, p in ((hG, (G2 - 12, G2, G3), -.35), (hA, (A2 - 12, A2, A3), .35)):
        M.add(boom(1.0, 160, 42, 5, .9), h, 1.05, rev=.18); M.add(metal(N2F(ns[1]) * 2, 1.2, 6, int(h * 100)), h, .55, p, rev=.45); M.add(braam(ns, .75, 3.2, 3600, .004), h, .9, rev=.3); M.add(crash(.7, 9), h, .35, rev=.3); M.add(bell(ns[2] + 12, 1.2, 4), h, .20, p, rev=.7, dly=.0)
    M.add(crash(.30, .1, 300, 9000)[:, ::-1] * np.linspace(0, 1, int(.30 * SR)) ** 2, hS - .32, .30)      # вдох
    M.add(boom(3.2, 190, 36.7, 1.25, 1.2), hS, 1.55, rev=.25); M.add(boom(.5, 320, 70, 11, 1.), hS, .8); M.add(crash(3.4, 1.7), hS, 1.0, rev=.6)
    M.add(braam((D1, D2, A2, D3, 54, A3), 3.6, .85, 5200, .005), hS, 1.35, rev=.45); M.add(metal(N2F(D3), 2.6, 2, 9), hS, .7, rev=.7); M.add(bell(D5, 3.2, 1.3), hS, .36, rev=.9); M.add(bell(D6, 3.2, 1.6), hS, .22, .3, rev=.9)
    M.add(pad([D3, A3, D4, 66, A4, 76], 4.0, .5, 2.2, 5200), hS + .05, .85, rev=.8)
    # буквы
    for i in range(11): x = wd + abs(i - 5) * .045 + (.02 if i > 5 else 0) + .10; p = (i - 5) / 6; M.add(whoosh(.22, 700, 4800, .55), x - .12, .22); M.add(metal(900 + 70 * i, .4, 14, i), x, .16, p, rev=.5); M.add(boom(.25, 210, 80, 18, .5), x, .22, p)
    # финальный блик: звуковой знак ещё раз, стеклом
    for m, x, p in ((G5, 7.30, -.4), (A5, 7.60, .4), (D6, 7.90, 0)): M.add(bell(m, 2.0, 2.2, 3.5, .9), x, .26, p, rev=1.2, dly=.25)
    M.add(whoosh(1.0, 2500, 9500, .5, .5), 7.35, .10, rev=.8)
    M.out(path, 3.4, gates=((5.56, 5.795),), fade=(9.0, 9.74))


# ==================== ВАРИАНТ 2 — EVOLUTION ====================
def v2(path):
    B = .45; S = B / 4; M = Mix(10.4); sq = lambda m, d, duty=.5, k=0.: osc(N2F(m), d, 'sq', duty) * np.exp(-k * T(d)) * np.minimum(1, (d - T(d)) / .003)
    crush = lambda x, n, b: np.round(np.repeat(x[::n], n)[:len(x)] * b) / b
    hum = T(4 * B); M.add((np.sin(2 * np.pi * 50 * hum) * .5 + np.sin(2 * np.pi * 100 * hum) * .3) * .05 + filt(noise(4 * B), 2000, 9000) * .006, 0, 1.)
    # Pong: G … A … D
    M.add(sq(D5, .05), .0, .18); M.add(sq(G5 - 12, .11), B, .34, -.55); M.add(sq(A5 - 12, .11), 2 * B, .34, .55)
    for i, m in enumerate((D5, G5, A5, D6)): M.add(sq(m, .055 if i < 3 else .30, .5, 0 if i < 3 else 6), 3 * B + i * .05, .34)
    M.add(crush(noise(.3), 12, 4) * env(.3, .001, 12), 3 * B, .16); M.add(boom(.6, 140, 50, 7, .3), 3 * B, .55)
    riff = [D3, D4, G3, A3, D4, A3, G3 + 12, A3 + 12]     # один мотив, каждая эпоха играет его своим «железом»
    kick = lambda g=1.: boom(.32, 190, 48, 11, .5) * g
    snare = lambda d=.22, k=16: (filt(noise(d), 900, 9000) * .8 + osc(190, d) * .6 * np.exp(-30 * T(d))) * env(d, .001, k)
    hat = lambda k=60: filt(noise(.06), 7000, None) * env(.06, .001, k)
    zap = lambda f0, f1, d: osc(np.geomspace(f0, f1, int(d * SR)), d, 'sq', .5) * env(d, .001, 6)
    # VECTOR — аналог
    e = 4 * B; M.add(zap(3200, 130, .28), e, .20, move=(-.6, .6), rev=.3)
    for i, m in enumerate(riff): M.add(filt(osc(N2F(m - 12), S, 'saw') + osc(N2F(m - 12) * 1.01, S, 'saw'), 40, 1700) * env(S, .002, 9), e + i * S, .42); M.add(osc(N2F(m + 12), S * .8) * env(S * .8, .002, 14), e + i * S, .14, (-.5, .5)[i % 2], rev=.4)
    for b in (0, 1): M.add(boom(.4, 100, 55, 9, .1), e + b * B, .95); M.add(boom(.25, 80, 45, 14, .1), e + b * B + 2 * S, .6)
    # 8-BIT
    e = 6 * B; M.add(sq(83, .06, .5), e, .20, .3); M.add(sq(88, .34, .5, 7), e + .06, .20, .3)
    for i, m in enumerate(riff): M.add(sq(m + 12, S * .9, .25, 5), e + i * S, .24, -.2); M.add(sq(m + 19, S * .5, .125, 8), e + i * S + S / 2, .10, .4); M.add(crush(osc(N2F(m - 12 if i % 2 == 0 else m), S * .85, 'tri'), 8, 8), e + i * S, .50)
    for i in range(8): M.add(crush(noise(.10), (20 if i % 4 == 2 else 5), 6) * env(.10, .001, 30 if i % 4 == 2 else 70), e + i * S, .28 if i % 4 == 2 else .12)
    for b in (0, 1): M.add(kick(), e + b * B, .8)
    # 16-BIT — FM
    e = 8 * B; fm = lambda m, d, r, ix, k: np.sin(2 * np.pi * N2F(m) * T(d) + ix * np.exp(-T(d) * k) * np.sin(2 * np.pi * N2F(m) * r * T(d))) * env(d, .002, 5)
    for i, m in enumerate(riff): M.add(fm(m - 12, S * 1.3, 1, 5, 14), e + i * S, .52); M.add(fm(m + 12, S * 1.6, 2, 2.2, 6), e + i * S, .22, .3 * (-1) ** i, rev=.35)
    for x in (0, 3, 6):
        for m in (D4, A4, D5, 78): M.add(fm(m, .26, 1, 3.4, 5), e + x * S, .13, (m % 5 - 2) / 4, rev=.3)
    for b in (0, 1): M.add(kick(), e + b * B, 1.); M.add(crush(snare(.24, 12), 2, 32), e + b * B + 2 * S, .55, rev=.25)
    for i in range(8): M.add(hat(), e + i * S, .22, .3)
    M.add(fm(D6, .7, 3.5, 2, 5), e, .12, rev=.6)
    # POLYGON — брейк и рейв-аккорд
    e = 10 * B; lof = lambda x: crush(filt(x, None, 9500), 2, 512)
    M.add(np.array([lof(c) for c in pad([D3, A3, D4, 65 + 1, A4], .95, .01, .12, 5200, .14)]), e, .42, rev=.25)
    for i, m in enumerate(riff): M.add(lof(filt(osc(N2F(m - 12), S, 'saw') + osc(N2F(m - 24), S, 'sq'), 30, 900)) * env(S, .002, 6), e + i * S, .42)
    for i in (0, 2.5, 5, 6): M.add(lof(kick()), e + i * S, 1.0)
    for i, g in ((2, 1), (3.5, .4), (4.5, .35), (7, .9), (7.5, .5)): M.add(lof(snare(.18, 18)), e + i * S, .55 * g, .1)
    for i in range(16): M.add(lof(hat(40)), e + i * S / 2, .20, -.3)
    # перемотка эпох + райзер → тишина
    f, h = 12 * B, 13.5 * B
    for k in range(5):
        x = f + k * (h - f) / 5; n = 6
        for j in range(3): m = [D4, G4, A4][j] + 2 * k; y = [sq(m, .043), osc(N2F(m), .043, 'saw'), sq(m, .043, .25), fm(m, .043, 2, 3, 9), osc(N2F(m), .043, 'saw') + osc(N2F(m) * 1.01, .043, 'saw')][k]; M.add(y, x + j * .045, .26, (-.5, 0, .5)[j], rev=.15)
        M.add(kick(), x, .7); M.add(snare(.1, 30), x + .0675, .35 + .06 * k)
    M.add(riser(h - f + .4, 400, 9000), f - .4, .30); M.add(sq(D6, .05), h + .01, .13); M.add(sq(D6, .03), h + .12, .07)
    # NEXT: взрыв точки, воксели, G — A — D
    g, wd = 14 * B, 16.6 * B; M.add(boom(1.1, 170, 40, 4, .8), g, 1.1, rev=.3); M.add(whoosh(.9, 5000, 500, .05, .9), g - .03, .17, rev=.4)
    for i in range(130):
        x = rs.random(); tm = g + .05 + x * .80; M.add(bell([D5, G5, A5, D6, D6 + 7][rs.integers(5)], .06, 60, 1, 1.) + filt(noise(.06), 3000, None) * env(.06, .0005, 110) * .8, tm, .05 + .10 * x ** 2, rs.uniform(-.9, .9), rev=.35)
    M.add(crash(.42, .1, 400, 10000)[:, ::-1] * np.linspace(0, 1, int(.42 * SR)) ** 2.5, g + B - .44, .35)
    a, b, s = 15 * B, 15.5 * B, 16 * B
    for h, ns, p in ((a, (G2 - 12, G2, G3), -.35), (b, (A2 - 12, A2, A3), .35)): M.add(boom(.5, 180, 48, 8, 1.), h, 1.1, rev=.12); M.add(braam(ns, .28, 5, 4200, .002), h, .55, rev=.2); M.add(bell(ns[2] + 24, .9, 5), h, .24, p, rev=.6); M.add(sq(ns[2] + 12, .09), h, .16, p); M.add(snare(.2, 18), h, .45, rev=.2)
    M.add(boom(2.6, 200, 36.7, 1.5, 1.2), s, 1.5, rev=.2); M.add(crash(3., 1.9, 600, 13000), s, .75, rev=.6); M.add(braam((D1, D2, A2, D3), 1.6, 2.2, 5200, .003), s, 1.1, rev=.3); M.add(bell(D6, 2.4, 1.8), s, .22, rev=.8); M.add(sq(D5, .22, .5, 8), s, .16)
    # современный дроп: суперсо с сайдчейном
    def sc(x, t0, ks): t = np.arange(x.shape[1]) / SR + t0; d = np.ones(len(t)); [np.minimum(d, np.where(t >= k, np.clip((t - k) / .22, .12, 1), 1), out=d) for k in ks]; return x * d
    ks = [s, s + 3 * S, s + 8 * S, s + 11 * S]
    for ms, x, d in (([D3, A3, D4, 66, A4, 76], s, 8 * S), ([G3, D4, G4, 71, D5], s + 8 * S, 4 * S), ([A3, 64, A4, 73, 76], s + 12 * S, 4 * S), ([D3, A3, D4, 66, A4, D5, 78], s + 16 * S, 1.45)): M.add(sc(pad(ms, d + .06, .006, .06 if d < 1 else 1.2, 7000, .13), x, ks), x, .95, rev=.35)
    for m, x, d in ((D2, s + .2, 6 * S), (G2 - 12, s + 8 * S, 4 * S), (A2 - 12, s + 12 * S, 4 * S), (D2, s + 16 * S, 1.3)): M.add(sat(osc(N2F(m), d) * 1.4, 1.2) * np.minimum(1, T(d) / .01) * np.clip((d - T(d)) / (.02 if d < 1 else 1.), 0, 1), x, .36)
    for k in ks[1:]: M.add(kick(), k, .95)
    for x in (4, 12): M.add(snare(.35, 9), s + x * S, .6, rev=.35)
    for i in range(1, 16): M.add(hat(50 if i % 4 else 18), s + i * S, .13 + .05 * (i % 2), (-.4, .4)[i % 2])
    M.add(boom(1.4, 170, 36.7, 2.4, .6), s + 16 * S, 1.0, rev=.25); M.add(crash(1.6, 3), s + 16 * S, .3, rev=.5)
    for i in range(11): M.add(sq([D5, G5, A5, D6][i % 4], .03, .25), wd + i * .045, .09, (i - 5) / 6, rev=.4); M.add(boom(.12, 260, 110, 30, .5), wd + i * .045, .20, (i - 5) / 6)
    # закольцовка: в самом конце тот же Pong-сигнал G–A–D
    for m, x, p in ((G5, s + 12 * S, -.5), (A5, s + 14 * S, .5), (D6, s + 16 * S, 0)): M.add(sq(m, .09 if m != D6 else .4, .5, 0 if m != D6 else 5), x, .17, p, rev=.6, dly=.3); M.add(bell(m, 1.6, 2.6), x, .16, p, rev=.9)
    M.out(path, 2.4, gates=((13.5 * B - .02, 13.5 * B + .001), (13.5 * B + .19, 14 * B - .035)), fade=(9.75, 10.36), dtime=3 * S)


if __name__ == '__main__':
    o = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'audio'); os.makedirs(o, exist_ok=True)
    v1(os.path.join(o, 'v1.wav')); v2(os.path.join(o, 'v2.wav'))
