/* GraphicArts intro — общие инструменты: математика, изинги, частицы, фон.
   Один и тот же код работает и в Node (рендер), и в браузере (PREVIEW.html). */
(function (root) {
  const GA = (root.GA = root.GA || {});
  GA.W = 1920; GA.H = 1080; GA.FPS = 60;
  GA.C = {
    ink: '#07012A', deep: '#0C0240', indigo: '#130454', royal: '#24109A',
    violet: '#4B32E0', lilac: '#8F7DFF', mist: '#E8E3FF', white: '#FFFFFF',
    green: '#3DE093', greenHi: '#A6FFD3', greenLo: '#14935A',
  };
  const { PI, sin, cos, pow, exp, abs, min, max, floor, hypot } = Math;
  GA.clamp = (x, a = 0, b = 1) => min(b, max(a, x));
  GA.lerp = (a, b, k) => a + (b - a) * k;
  /* прогресс 0..1 на отрезке [a,b] с изингом */
  GA.p = (t, a, b, e) => { const k = GA.clamp((t - a) / (b - a)); return e ? e(k) : k; };
  const E = (GA.E = {
    lin: (x) => x,
    in2: (x) => x * x, out2: (x) => 1 - (1 - x) * (1 - x),
    in3: (x) => x ** 3, out3: (x) => 1 - (1 - x) ** 3,
    in4: (x) => x ** 4, out4: (x) => 1 - (1 - x) ** 4,
    out5: (x) => 1 - (1 - x) ** 5,
    io2: (x) => (x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2),
    io3: (x) => (x < 0.5 ? 4 * x ** 3 : 1 - pow(-2 * x + 2, 3) / 2),
    io5: (x) => (x < 0.5 ? 16 * x ** 5 : 1 - pow(-2 * x + 2, 5) / 2),
    inX: (x) => (x <= 0 ? 0 : pow(2, 10 * x - 10)),
    outX: (x) => (x >= 1 ? 1 : 1 - pow(2, -10 * x)),
    back: (s = 1.7) => (x) => 1 + (s + 1) * pow(x - 1, 3) + s * pow(x - 1, 2),
  });
  /* затухающая пружина: 0 -> 1 с перелётом */
  GA.spring = (t, f = 3, z = 5) => (t <= 0 ? 0 : 1 - exp(-z * t) * cos(2 * PI * f * t));
  /* затухающее колебание вокруг нуля (сквош, отдача) */
  GA.ring = (t, f = 4, z = 7) => (t <= 0 ? 0 : exp(-z * t) * sin(2 * PI * f * t));
  GA.decay = (t, z) => (t < 0 ? 0 : exp(-z * t));
  GA.hash = (n) => { const s = sin(n * 127.1 + 311.7) * 43758.5453; return s - floor(s); };
  const noise1 = (x, s) => { const i = floor(x), f = x - i, u = f * f * (3 - 2 * f); return GA.lerp(GA.hash(i + s * 57), GA.hash(i + 1 + s * 57), u) * 2 - 1; };
  /* тряска камеры: сумма затухающих импульсов [[время, сила], ...] */
  GA.shake = (t, hits, z = 7) => {
    let a = 0; for (const [h, s] of hits) if (t >= h) a += s * exp(-z * (t - h));
    return a < 0.05 ? [0, 0, 0] : [noise1(t * 26, 1) * a, noise1(t * 26, 2) * a, noise1(t * 20, 3) * a * 0.0006];
  };
  GA.rgba = (hex, a) => { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16},${(n >> 8) & 255},${n & 255},${a})`; };
  GA.mix = (h1, h2, k) => { const a = parseInt(h1.slice(1), 16), b = parseInt(h2.slice(1), 16), f = (s) => Math.round(GA.lerp((a >> s) & 255, (b >> s) & 255, GA.clamp(k))); return `rgb(${f(16)},${f(8)},${f(0)})`; };

  GA.poly = (c, pts, close = true) => { pts.forEach((p, i) => (i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1]))); if (close) c.closePath(); };
  /* ромб — базовая форма бренда */
  GA.diamond = (c, x, y, r) => { c.moveTo(x, y - r); c.lineTo(x + r, y); c.lineTo(x, y + r); c.lineTo(x - r, y); c.closePath(); };
  GA.ringDiamond = (c, x, y, r, w, style) => {
    if (r <= 0 || w <= 0) return;
    c.beginPath(); GA.diamond(c, x, y, r + w / 2); const q = r - w / 2;
    if (q > 0) { c.moveTo(x, y - q); c.lineTo(x - q, y); c.lineTo(x, y + q); c.lineTo(x + q, y); c.closePath(); }
    c.fillStyle = style; c.fill();
  };
  GA.glow = (c, x, y, r, hex, a) => {
    if (a <= 0.003 || r <= 0) return;
    const g = c.createRadialGradient(x, y, 0, x, y, r);
    g.addColorStop(0, GA.rgba(hex, a)); g.addColorStop(0.25, GA.rgba(hex, a * 0.52)); g.addColorStop(0.55, GA.rgba(hex, a * 0.16)); g.addColorStop(1, GA.rgba(hex, 0));
    c.save(); c.globalCompositeOperation = 'lighter'; c.fillStyle = g; c.fillRect(x - r, y - r, 2 * r, 2 * r); c.restore();
  };
  /* часть ломаной: от 0 до k общей длины */
  GA.partial = (c, pts, k, closed = true) => {
    const P = closed ? pts.concat([pts[0]]) : pts; let L = 0; const d = [];
    for (let i = 1; i < P.length; i++) { const l = hypot(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1]); d.push(l); L += l; }
    let r = L * GA.clamp(k); c.moveTo(P[0][0], P[0][1]);
    for (let i = 0; i < d.length && r > 0; i++) { const q = min(1, r / (d[i] || 1)); c.lineTo(GA.lerp(P[i][0], P[i + 1][0], q), GA.lerp(P[i][1], P[i + 1][1], q)); r -= d[i]; }
  };
  /* взрыв ромбиков с торможением */
  GA.burst = (c, t, o) => {
    if (t < 0 || t > o.life) return;
    for (let i = 0; i < o.n; i++) {
      const h = (k) => GA.hash(i * 7.13 + k + (o.seed || 0) * 91.7);
      const life = o.life * (0.45 + 0.55 * h(1)); if (t > life) continue;
      const a = (o.a0 || 0) + (o.spread || 2 * PI) * (h(2) - 0.5), v = o.v * (0.25 + 0.75 * h(3) ** 1.5);
      const s = (v / 5) * (1 - exp(-5 * t)), k = 1 - t / life;
      const x = o.x + cos(a) * s, y = o.y + sin(a) * s + (o.g || 0) * t * t;
      const r = o.size * (0.35 + 0.65 * h(4)) * k; const col = o.cols[floor(h(5) * o.cols.length)];
      c.beginPath(); GA.diamond(c, x, y, r); c.fillStyle = col; c.fill();
    }
  };
  /* фирменный тёмный фон с мягким светом */
  GA.backdrop = (c, light = 1, cx = 960, cy = 500) => {
    c.fillStyle = GA.C.deep; c.fillRect(-200, -200, 2320, 1480);
    const g = c.createRadialGradient(cx, cy, 0, cx, cy, 1150);
    g.addColorStop(0, GA.rgba('#1F0A86', 0.95 * light)); g.addColorStop(0.45, GA.rgba('#150560', 0.8 * light)); g.addColorStop(1, GA.rgba('#0C0240', 0));
    c.fillStyle = g; c.fillRect(-200, -200, 2320, 1480);
  };
  GA.fade = (c, a, col = '#000000') => { if (a > 0) { c.fillStyle = GA.rgba(col, a); c.fillRect(0, 0, 1920, 1080); } };
  GA.intros = GA.intros || [];
  if (typeof module !== 'undefined') module.exports = GA;
})(typeof globalThis !== 'undefined' ? globalThis : this);
