/* Саунд-дизайн целиком синтезируется кодом — никаких чужих сэмплов и лицензий.
   Звуковой логотип обоих роликов: ноты G → A → D (инициалы GA + разрешение), аккорд Gsus2.
   Использование: node src/audio.js  -> audio/*.wav */
require('./core.js'); require('./logo.js'); require('./intro1.js'); require('./intro2.js');
const GA = globalThis.GA, fs = require('fs'), path = require('path');
const SR = 48000, TAU = Math.PI * 2, { sin, exp, tanh, max, min, abs, PI, tan, pow, floor } = Math;
const N = (n) => 440 * pow(2, (n - 69) / 12);        // MIDI -> Гц

class Mix {
  constructor(dur) { this.n = Math.ceil(dur * SR); this.L = new Float32Array(this.n); this.R = new Float32Array(this.n); this.S = new Float32Array(this.n); this.seed = 12345; }
  rnd() { this.seed = (this.seed * 1664525 + 1013904223) >>> 0; return this.seed / 2147483648 - 1; }
  /* fn(t) -> сэмпл; pan: число или функция от 0..1; send — посыл в реверб */
  add(t0, dur, g, fn, { pan = 0, send = 0.15 } = {}) {
    const a = floor(t0 * SR), m = floor(dur * SR), fo = min(240, m / 4);
    for (let i = 0; i < m; i++) {
      const j = a + i; const v = fn(i / SR) * g * min(1, (m - i) / fo); if (j < 0 || j >= this.n) continue;
      const p = typeof pan === 'function' ? pan(i / m) : pan, q = ((p + 1) * PI) / 4;
      this.L[j] += v * Math.cos(q) * 1.414; this.R[j] += v * sin(q) * 1.414; this.S[j] += v * send;
    }
  }
}
/* резонансный фильтр (TPT SVF) */
const svf = () => { let a = 0, b = 0; return (x, f, q, mode) => { const g = tan(PI * min(f, 21000) / SR), k = 1 / q, h = 1 / (1 + g * (g + k)), v1 = h * (a + g * (x - b)), v2 = b + g * v1; a = 2 * v1 - a; b = 2 * v2 - b; return mode === 'lp' ? v2 : mode === 'bp' ? v1 * k : x - k * v1 - v2; }; };
const blep = (p, d) => (p < d ? ((p /= d), p + p - p * p - 1) : p > 1 - d ? ((p = (p - 1) / d), p * p + p + p + 1) : 0);
const saw = (ph0 = 0) => { let p = ph0; return (f) => { const d = f / SR, v = 2 * p - 1 - blep(p, d); p += d; if (p >= 1) p -= 1; return v; }; };
const sqr = (w = 0.5) => { let p = 0; return (f) => { const d = f / SR; let v = p < w ? 1 : -1; v += blep(p, d) - blep((p + 1 - w) % 1, d); p += d; if (p >= 1) p -= 1; return v; }; };
const osc = () => { let p = 0; return (f) => { const v = sin(TAU * p); p = (p + f / SR) % 1; return v; }; };
const env = (t, a, d) => (t < a ? t / a : exp(-(t - a) / d));
const bell = (k) => sin(PI * min(1, max(0, k))) ** 2;

/* ---------- палитра звуков ---------- */
const kit = (m) => {
  const K = {
    kick(t, g = 0.8, hi = 170, lo = 49, d = 0.13) { const o = osc(); m.add(t, 0.45, g, (x) => tanh(1.8 * o(lo + (hi - lo) * exp(-x * 38)) * env(x, 0.001, d)) + 0.25 * m.rnd() * exp(-x * 500), { send: 0.03 }); },
    /* кинематографичный удар: саб + тело + шумовой слой */
    boom(t, g = 1, note = 31, pan = 0, len = 1.3) {
      const o = osc(), o2 = osc(), f = svf(), f2 = svf(), n = N(note);
      m.add(t, len, 0.85 * g, (x) => tanh(2.1 * o(n + 105 * exp(-x * 24)) * env(x, 0.002, len * 0.24)), { send: 0.12, pan: pan * 0.25 });
      m.add(t, 0.6, 0.5 * g, (x) => tanh(3 * o2(n * 3 + 240 * exp(-x * 45)) * env(x, 0.001, 0.06)), { pan, send: 0.2 });
      m.add(t, 0.9, 0.62 * g, (x) => f(m.rnd(), 380 + 7500 * exp(-x * 17), 0.8, 'lp') * env(x, 0.001, 0.14), { pan, send: 0.55 });
      m.add(t, 0.05, 0.4 * g, (x) => f2(m.rnd(), 2600, 0.7, 'hp') * exp(-x * 130), { pan, send: 0.1 });
    },
    whoosh(t, d, g = 0.4, a = 300, b = 4200, pan = 0, peak = 0.7, q = 1.3) { const f = svf(), f2 = svf(); m.add(t, d, g, (x) => { const k = x / d, e = k < peak ? (k / peak) ** 2.4 : (1 - (k - peak) / (1 - peak)) ** 2, c = a * pow(b / a, k < peak ? k / peak : 1 - 0.6 * (k - peak) / (1 - peak)); return (f(m.rnd(), c, q, 'bp') * 1.9 + 0.35 * f2(m.rnd(), c * 0.4, 1, 'lp')) * e; }, { pan, send: 0.3 }); },
    click(t, g = 0.3, f0 = 2300, pan = 0) { const o = osc(), o2 = osc(), f = svf(); m.add(t, 0.07, g, (x) => o(f0 * (1 + 0.7 * exp(-x * 400))) * exp(-x * 130) + 0.7 * o2(f0 * 0.31) * exp(-x * 90) + 0.6 * f(m.rnd(), 5200, 1, 'hp') * exp(-x * 650), { pan, send: 0.1 }); },
    /* FM-колокол */
    bell(t, note, g = 0.2, d = 0.5, pan = 0, send = 0.45, ix = 2.2) { const f = N(note); m.add(t, d * 5, g, (x) => (sin(TAU * f * x + ix * exp(-x * 9 / d * 0.5) * sin(TAU * f * 3.5 * x)) + 0.32 * sin(TAU * f * 2.003 * x) * exp(-x * 2 / d)) * env(x, 0.0015, d), { pan, send }); },
    pluck(t, note, g = 0.2, pan = 0, d = 0.12) { const f = N(note); m.add(t, d * 6, g, (x) => (sin(TAU * f * x) + 0.45 * sin(TAU * f * 4 * x) * exp(-x * 60) + 0.2 * sin(TAU * f * 2 * x) * exp(-x * 20)) * env(x, 0.001, d), { pan, send: 0.3 }); },
    /* широкий аккорд: расстроенные пилы + фильтр */
    chord(t, notes, g, dur, { a = 0.004, d = 0.9, f0 = 6500, f1 = 500, fr = 3 } = {}) {
      notes.forEach((nt, i) => [-1, 1].forEach((s) => { const os = [0, 1, 2].map((j) => [saw((i * 0.37 + j * 0.29 + (s + 1) * 0.21) % 1), 1 + s * 0.0022 * (j + 0.4)]), fl = svf(), f = N(nt);
        m.add(t, dur, g / notes.length, (x) => fl(os.reduce((q, [o, dt]) => q + o(f * dt), 0) * 0.5, f1 + (f0 - f1) * exp(-x * fr), 0.8, 'lp') * env(x, a, d), { pan: s * 0.75, send: 0.35 }); }));
    },
    pad(t, notes, g, dur, peak = 0.7, f0 = 300, f1 = 1500) { notes.forEach((nt, i) => { const o = saw(0.1 * i), o2 = saw(0.5), fl = svf(), f = N(nt); m.add(t, dur, g / notes.length, (x) => { const k = x / dur; return fl(o(f * 1.002) + o2(f * 0.998), f0 * pow(f1 / f0, k), 0.9, 'lp') * (k < peak ? k / peak : 1 - (k - peak) / (1 - peak)); }, { pan: i % 2 ? 0.5 : -0.5, send: 0.4 }); }); },
    riser(t, d, g, a = 400, b = 9000, na = 43, nb = 67) { const f = svf(), s1 = saw(), s2 = saw(0.4), f2 = svf(); m.add(t, d, g, (x) => { const k = x / d, fr = N(na + (nb - na) * k * k); return (f(m.rnd(), a * pow(b / a, k), 1.6, 'bp') * 1.3 + 0.28 * f2(s1(fr) + s2(fr * 1.008), 500 + 6000 * k * k, 1, 'lp')) * k ** 2.2; }, { send: 0.25, pan: (k) => 0.4 * sin(k * 18) }); },
    reverse(t, d, g, c = 6000) { const f = svf(); m.add(t - d, d, g, (x) => f(m.rnd(), c, 0.7, 'hp') * exp((x - d) * 9), { send: 0.15 }); },
    shimmer(t, d, g) { [79, 81, 86, 91, 93, 98].forEach((n, i) => K.bell(t + (i * d) / 7, n, g * (1 - i * 0.08), 0.32, i % 2 ? 0.6 : -0.6, 0.8, 0.9)); const f = svf(); m.add(t, d, g * 0.7, (x) => f(m.rnd(), 5000 + (7000 * x) / d, 2.4, 'bp') * bell(x / d), { send: 0.5, pan: (k) => k * 1.6 - 0.8 }); },
    chip(t, note, d, g = 0.13, w = 0.25, pan = 0) { const o = sqr(w), f = N(note); m.add(t, d, g, (x) => o(f) * (0.55 + 0.45 * exp(-x * 25)), { pan, send: 0.06 }); },
    coin(t, g = 0.15) { K.chip(t, 79, 0.06, g, 0.25); const o = sqr(0.25); m.add(t + 0.06, 0.34, g, (x) => o(N(86)) * exp(-x * 9), { send: 0.18 }); },
    laser(t, g = 0.13, pan = 0) { const o = sqr(0.3); m.add(t, 0.13, g, (x) => o(260 + 2100 * exp(-x * 24)) * (1 - x / 0.13), { pan, send: 0.08 }); },
    crunch(t, g = 0.25, pan = 0) { let h = 0, c = 0; m.add(t, 0.28, g, (x) => { if (c-- <= 0) { h = m.rnd(); c = 6 + floor(x * 260); } return h * exp(-x * 14); }, { pan, send: 0.08 }); },
    hat(t, g = 0.1, d = 0.02, pan = 0.2) { const f = svf(); m.add(t, d * 6, g, (x) => f(m.rnd(), 8500, 0.8, 'hp') * exp(-x / d), { pan, send: 0.05 }); },
    snare(t, g = 0.35, pan = 0) { const f = svf(), o = osc(); m.add(t, 0.28, g, (x) => f(m.rnd(), 1700, 0.7, 'hp') * exp(-x * 19) * 0.8 + o(190 + 90 * exp(-x * 60)) * exp(-x * 26), { pan, send: 0.3 }); },
    bass(t, note, d, g = 0.3, c = 1800) { const o = saw(), o2 = sqr(), f = svf(); m.add(t, d, g, (x) => tanh(1.5 * f(o(N(note)) + 0.5 * o2(N(note) * 0.5), 120 + c * exp(-x * 16), 1.6, 'lp')) * min(1, x * 500), { send: 0.03 }); },
    /* клинок: негармонический металл */
    shing(t, g = 0.2, d = 0.5) { [2093, 3111, 4186, 5587, 7040, 8870].forEach((f, i) => m.add(t, d * 3, g / (1.6 + i * 0.5), (x) => sin(TAU * f * (1 + 0.012 * exp(-x * 30)) * x) * env(x, 0.004, d / (1 + i * 0.35)), { pan: i % 2 ? 0.5 : -0.5, send: 0.6 })); },
    lock(t, g = 1) {                                   // фирменный «щелчок на место»
      K.boom(t, 0.95 * g, 31, 0, 1.7); K.click(t, 0.4 * g, 1500); K.click(t + 0.028, 0.3 * g, 2900); K.shing(t, 0.1 * g, 0.35);
      K.chord(t, [43, 50, 55, 57, 62, 67], 0.5 * g, 2.4, { d: 0.75, f0: 7500, f1: 420, fr: 3.2 });
      K.bell(t, 74, 0.3 * g, 0.75, 0, 0.7); K.bell(t + 0.004, 86, 0.13 * g, 0.55, 0.3, 0.8); K.bell(t + 0.004, 67, 0.14 * g, 0.7, -0.3, 0.7);
      K.pad(t, [55, 57, 62, 69], 0.12 * g, 2.6, 0.06, 1800, 320);
    },
  };
  return K;
};

/* реверберация: FDN на 8 линиях */
function reverb(m, size, damp, wet, gate) {
  const D = [1499, 1867, 2131, 2503, 2879, 3253, 3607, 3989], B = D.map((d) => new Float32Array(d)), P = D.map(() => 0), lp = D.map(() => 0); let h = 0, hx = 0;
  for (let i = 0; i < m.n; i++) {
    const x = m.S[i]; h = 0.985 * (h + x - hx); hx = x; const o = B.map((b, k) => { lp[k] += (b[P[k]] - lp[k]) * damp; return lp[k]; }); const s = o.reduce((a, b) => a + b, 0) / 4;
    const g = wet * (gate ? gate(i / SR) : 1);
    m.L[i] += (o[0] + o[2] - o[4] + o[6]) * g; m.R[i] += (o[1] - o[3] + o[5] + o[7]) * g;
    for (let k = 0; k < 8; k++) { B[k][P[k]] = h * 0.35 + (o[k] - s) * pow(size, D[k] / 1499); P[k] = (P[k] + 1) % D[k]; }
  }
}
function master(m, drive, dur, fadeFrom) {
  let hl = 0, hr = 0, pl = 0, pr = 0, pk = 0;
  for (let i = 0; i < m.n; i++) { const t = i / SR; for (const [c, w] of [[m.L, 0], [m.R, 1]]) { const x = c[i]; let y; if (w) { hr = 0.9965 * (hr + x - pr); pr = x; y = hr; } else { hl = 0.9965 * (hl + x - pl); pl = x; y = hl; } y = tanh(y * drive); if (t > fadeFrom) y *= max(0, 1 - (t - fadeFrom) / (dur - fadeFrom - 0.02)) ** 1.5; c[i] = y; pk = max(pk, abs(y)); } }
  const g = 0.82 / pk, b = Buffer.alloc(44 + m.n * 4); b.write('RIFF', 0); b.writeUInt32LE(36 + m.n * 4, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 4, 28); b.writeUInt16LE(4, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(m.n * 4, 40);
  for (let i = 0; i < m.n; i++) { b.writeInt16LE((m.L[i] * g * 32767) | 0, 44 + i * 4); b.writeInt16LE((m.R[i] * g * 32767) | 0, 46 + i * 4); }
  return b;
}

/* ================= ВАРИАНТ 1 ================= */
function v1() {
  const T = GA.T1, m = new Mix(T.end), K = kit(m);
  K.pad(0, [31, 43, 50, 57], 0.2, 4.0, 0.93, 160, 1300); K.whoosh(0.02, 0.6, 0.22, 500, 2600, (k) => 0.9 - 0.9 * k, 0.45);
  K.click(T.click0, 0.42, 2100); K.kick(T.click0, 0.5, 120, 49, 0.16);
  const sc = [67, 69, 74, 79, 81, 86, 81, 79, 86, 88, 91, 93];
  for (let i = 0; i < 12; i++) {
    const a = T.v[i], b = T.v[i + 1], d = b - a, big = T.seg[i] > 1.5, pan = GA.clamp((GA.logo.G[(i + 1) % 12][0] - 900) / 500, -0.8, 0.4);
    const f = svf(); m.add(a, d, big ? 0.3 : 0.15, (x) => f(m.rnd(), 1500 + 2600 * bell(x / d) + 700 * (i % 3), 1.7, 'bp') * bell(x / d), { pan, send: 0.15 });  // перо
    if (big) K.whoosh(a, d, 0.26, 350, 3000, pan, 0.6);
    K.click(b, big ? 0.3 : 0.17, 2500 + i * 110, pan); K.pluck(b, sc[i], big ? 0.2 : 0.15, pan, big ? 0.22 : 0.12);
    if (big) K.kick(b, 0.42, 110, 49, 0.14);
  }
  for (let t = 1.625; t < 3.9; t += 0.125) K.hat(t, 0.028 + 0.03 * ((t - 1.6) / 2.3), 0.014, sin(t * 9) * 0.6);
  K.whoosh(2.63, 0.26, 0.24, 400, 3500, 0, 0.6); K.click(T.aClick, 0.36, 2100); K.kick(T.aClick, 0.5, 120, 49, 0.15);
  K.whoosh(T.aClick, 0.52, 0.32, 400, 5200, (k) => k * 0.7, 0.75);
  [62, 67, 69, 74, 79, 81, 86, 91].forEach((n, i) => { K.pluck(T.aClick + 0.05 + i * 0.0625, n, 0.12, i * 0.1); K.click(T.aClick + 0.05 + i * 0.0625, 0.1, 3000 + i * 150, i * 0.1); });
  K.riser(3.0, 0.98, 0.3, 300, 7000, 43, 67); K.reverse(T.fillG, 0.45, 0.24);
  K.whoosh(3.86, 0.15, 0.35, 900, 5000, -0.4, 0.9);
  K.boom(T.fillG, 0.85, 31, -0.35, 0.9); K.chord(T.fillG, [43, 55, 62, 67], 0.34, 0.5, { d: 0.16 }); K.bell(T.fillG, 67, 0.27, 0.4, -0.3, 0.5); K.click(T.fillG, 0.35, 1800, -0.4);
  K.whoosh(T.fillG + 0.05, 0.2, 0.26, 600, 4500, (k) => k * 1.2 - 0.6, 0.8);
  K.boom(T.fillA, 0.9, 33, 0.35, 0.9); K.chord(T.fillA, [45, 57, 64, 69], 0.36, 0.55, { d: 0.18 }); K.bell(T.fillA, 69, 0.28, 0.45, 0.3, 0.5); K.click(T.fillA, 0.35, 1900, 0.4);
  /* курсор «замечает» пустое место */
  { const o = osc(); m.add(T.look + 0.02, 0.15, 0.16, (x) => o(620 + 5200 * x) * bell(x / 0.15), { pan: 0.35, send: 0.3 }); }
  K.pluck(T.look + 0.19, 86, 0.1, 0.35);
  { const o = osc(), f = svf(); m.add(T.crouch, 0.17, 0.2, (x) => f(o(330 - 1000 * x) + 0.12 * m.rnd(), 1400, 1, 'lp') * bell(0.1 + (x / 0.17) * 0.8), { pan: 0.35 }); }
  K.whoosh(T.leap, 0.31, 0.62, 350, 6800, (k) => 0.6 - 0.5 * k, 0.85); { const o = osc(); m.add(T.leap, 0.29, 0.13, (x) => o(300 + 4200 * x) * bell(x / 0.29) * (0.7 + 0.3 * sin(x * 130)), { pan: 0.3, send: 0.35 }); }
  K.reverse(T.lock, 0.3, 0.2); K.lock(T.lock, 1);
  for (let i = 0; i < 11; i++) { K.click(T.word + 0.12 + i * 0.042, 0.1, 3000 + 120 * i, -0.7 + i * 0.14); K.pluck(T.word + 0.12 + i * 0.042, [74, 79, 81, 86][i % 4] + (i > 5 ? 12 : 0), 0.045, -0.7 + i * 0.14, 0.09); }
  K.shimmer(T.shine, 0.7, 0.05); K.click(T.bye, 0.34, 2100); K.bell(T.bye, 91, 0.1, 0.35, 0, 0.8);
  reverb(m, 0.86, 0.55, 0.34); return master(m, 0.72, T.end, 7.55);
}
/* ================= ВАРИАНТ 2 ================= */
function v2() {
  const T = GA.T2, m = new Mix(T.end), K = kit(m), [, w1, w2, w3, w4, w5] = T.w;
  /* старт: пиксели собираются в корабль */
  for (let i = 0; i < 9; i++) K.chip(0.12 + i * 0.038, [55, 62, 67, 57, 69, 74, 67, 79, 86][i], 0.032, 0.085, 0.5, (i % 3 - 1) * 0.4);
  { const o = osc(); m.add(0, 1.2, 0.05, (x) => o(49) * min(1, x * 3), {}); }
  K.chip(0.42, 67, 0.05, 0.07); K.chip(0.82, 67, 0.05, 0.07); K.coin(0.95, 0.17); K.riser(0.8, 0.4, 0.26, 500, 8000, 43, 62);
  const cut = (t, g = 0.42) => { K.boom(t, g, 31, 0, 0.7); K.whoosh(t - 0.16, 0.42, 0.42, 400, 6500, 0, 0.42); K.shing(t, 0.03, 0.18); };
  T.w.slice(1).forEach((t) => cut(t));
  for (let b = 0; b < 10; b++) { const t = w1 + b * 0.4; if (b % 2) { K.kick(t, 0.4); K.snare(t, 0.24); }; for (let h = 0; h < 4; h++) K.hat(t + h * 0.1, h === 2 ? 0.1 : 0.045, h === 2 ? 0.035 : 0.014, h % 2 ? 0.35 : -0.2); }
  /* 1 аркада */
  [55, 67, 62, 67, 69, 62, 74, 67].forEach((n, i) => { K.chip(w1 + i * 0.1, n, 0.085, 0.1, 0.25, -0.25); K.chip(w1 + i * 0.1, n - 24, 0.09, 0.14, 0.5); });
  [0.06, 0.22, 0.38, 0.54, 0.7].forEach((h, i) => { K.laser(w1 + h, 0.12, [0, -0.2, 0.25, 0, -0.2][i]); K.crunch(w1 + h + 0.1, 0.22, [0, -0.3, 0.35, 0, -0.3][i]); });
  /* 2 гонка */
  [31, 43, 31, 43, 33, 45, 38, 45].forEach((n, i) => K.bass(w2 + i * 0.1, n, 0.095, 0.2, 2600)); K.chord(w2, [55, 62, 67, 69], 0.3, 0.8, { d: 0.5, f0: 5500, f1: 1200, fr: 2 });
  { const o = saw(), o2 = saw(0.3), f = svf(); m.add(w2, 0.8, 0.17, (x) => { const g = (x % 0.4) / 0.4, r = 92 + 90 * g; return tanh(2 * f(o(r) + o2(r * 1.503), 600 + 1100 * g, 1.8, 'lp')) * bell(0.12 + x); }, { pan: (k) => sin(k * 6) * 0.4 }); }
  for (let i = 0; i < 5; i++) K.whoosh(w2 + 0.08 + i * 0.15, 0.13, 0.14, 700, 3600, i % 2 ? 0.9 : -0.9, 0.5);
  /* 3 платформер */
  [43, 50, 55, 50, 45, 52, 50, 55].forEach((n, i) => K.bass(w3 + i * 0.1, n, 0.07, 0.18, 900)); [74, 79, 81, 79].forEach((n, i) => K.pluck(w3 + i * 0.2, n, 0.1, 0.3, 0.1));
  { const o = sqr(0.5); m.add(w3 + 0.16, 0.2, 0.12, (x) => o(230 + 2300 * x) * (1 - x / 0.2), { send: 0.1 }); }
  [74, 76, 79, 81, 83, 86, 91].forEach((n, i) => { K.bell(w3 + 0.2 + i * 0.063, n, 0.13, 0.12, -0.3 + i * 0.1, 0.35, 1.2); }); K.kick(w3 + 0.62, 0.55, 230, 60, 0.07);
  /* 4 открытый мир */
  K.bass(w4, 31, 0.38, 0.22, 700); K.bass(w4 + 0.4, 38, 0.38, 0.22, 700); K.pad(w4 - 0.05, [55, 62, 69, 74], 0.16, 0.9, 0.35, 600, 2600);
  for (const [d, n] of [[0.02, 86], [0.22, 81], [0.42, 86], [0.62, 91]]) { K.bell(w4 + d, n, 0.13, 0.16, 0.25, 0.7, 0.4); K.bell(w4 + d + 0.1, n, 0.05, 0.14, -0.5, 0.7, 0.4); }
  { const f = svf(); m.add(w4, 0.8, 0.07, (x) => f(m.rnd(), 1900 + 500 * sin(x * 50), 5, 'bp') * (m.rnd() > 0.2 ? 1 : 0.2), { pan: -0.5 }); }
  /* 5 гиперскорость */
  K.riser(w5 - 0.1, 0.9, 0.62, 300, 11000, 43, 79);
  for (let i = 0; i < 24; i++) { const u = i / 24, t = w5 + 0.8 * (1 - (1 - u) ** 1.35); K.snare(t, 0.07 + 0.2 * u, (i % 2 ? 1 : -1) * 0.3); }
  [55, 62, 67, 69].forEach((n, i) => { const o = saw(i * 0.2), o2 = saw(i * 0.4 + 0.1), f = svf(); m.add(w5, 0.79, 0.085, (x) => { const k = x / 0.79; return f(o(N(n + 12 * k * k)) + o2(N(n + 0.12 + 12 * k * k)), 400 + 8000 * k * k, 1.2, 'lp') * (0.4 + 0.6 * k) * (0.65 + 0.35 * sin(x * TAU * (8 + 14 * k))); }, { pan: i % 2 ? 0.6 : -0.6, send: 0.2 }); });
  /* вакуум: сердце и нарастающее напряжение */
  K.kick(T.vac + 0.04, 0.2, 80, 44, 0.05); K.kick(T.vac + 0.19, 0.13, 70, 41, 0.05);
  { const o = osc(), o2 = osc(); m.add(T.vac + 0.05, 0.54, 0.07, (x) => (o(1174 + 700 * x * x * 3) + o2(1180 + 760 * x * x * 3)) * (x / 0.54) ** 1.6, { send: 0.3 }); } K.reverse(T.launch, 0.4, 0.3, 4200);
  /* рывок и разрез */
  K.whoosh(T.launch - 0.02, 0.32, 0.8, 500, 9500, 0, 0.35); K.shing(T.launch + 0.09, 0.24, 0.55); K.boom(T.launch, 0.5, 38, 0, 0.35);
  K.whoosh(T.G - 0.24, 0.27, 0.62, 260, 3600, (k) => -1 + 0.8 * k, 0.9); K.whoosh(T.A - 0.24, 0.27, 0.62, 260, 3800, (k) => 1 - 0.8 * k, 0.9); K.whoosh(T.lock - 0.2, 0.22, 0.6, 400, 7500, 0.1, 0.92);
  /* G — A — D */
  K.boom(T.G, 1, 31, -0.45, 0.8); K.chord(T.G, [43, 55, 62, 67], 0.42, 0.5, { d: 0.12 }); K.bell(T.G, 67, 0.3, 0.35, -0.35, 0.5);
  K.boom(T.A, 1, 33, 0.45, 0.8); K.chord(T.A, [45, 57, 64, 69], 0.42, 0.5, { d: 0.12 }); K.bell(T.A, 69, 0.3, 0.35, 0.35, 0.5);
  K.lock(T.lock, 1.25); K.whoosh(T.lock + 0.04, 0.5, 0.3, 900, 5200, 0, 0.3); K.kick(T.lock, 0.9, 210, 49, 0.2);
  K.shimmer(T.shine, 0.7, 0.05); K.coin(T.bye, 0.085);
  /* в вакууме гасим хвост реверберации — тишина перед ударом */
  const g = (t) => (t > T.vac && t < T.launch ? max(0.12, 1 - (t - T.vac) * 14) : 1);
  reverb(m, 0.87, 0.55, 0.34, g); return master(m, 0.72, T.end, 8.75);
}
const make = { variant1_the_cursor: v1, variant2_player_one: v2 };
module.exports = (id, dir) => { fs.mkdirSync(dir, { recursive: true }); const f = path.join(dir, id + '.wav'); fs.writeFileSync(f, make[id]()); return f; };
if (require.main === module) for (const id in make) console.log(module.exports(id, path.join(__dirname, '..', 'audio')));
