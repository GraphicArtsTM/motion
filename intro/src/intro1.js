/* ВАРИАНТ 1 — «THE CURSOR»
   Зелёный осколок логотипа — это курсор художника. Он чертит знак, заливает его
   двумя кликами, замечает, что одной детали не хватает, и сам встаёт на её место. */
(function (root) {
  const GA = root.GA, { C, E, p, lerp, clamp } = GA, L = GA.logo;
  const { PI, sin, cos, hypot, max, min, abs } = Math;
  const cr = ([x, y]) => L.st([x / 3 + 220, y / 3 + 165]);

  /* ---------- тайминги, сек (сетка 1/16 при 120 BPM = 0.125) ---------- */
  const T = (GA.T1 = {
    click0: 0.625, seg: [3, 3, 2, 1, 1, 0.5, 1, 1, 1, 0.5, 1, 1],
    aClick: 2.875, aEnd: 3.375, fillG: 4.0, fillA: 4.25, look: 4.5, crouch: 4.78, leap: 4.95, lock: 5.25,
    word: 5.4, shine: 6.45, bye: 7.3, end: 8.0,
  });
  T.v = [T.click0]; T.seg.forEach((s) => T.v.push(T.v[T.v.length - 1] + s * 0.125));   // время каждой вершины G
  const gEnd = T.v[12];                                                                  // 2.625
  const PG = cr([215, 815]), PA = cr([1440, 835]), A0 = L.A[0], A1 = L.A[1], A2 = L.A[2];
  const START = [2050, 900], G0 = L.G[0];
  const q = (a, m, b, k) => [0, 1].map((i) => (1 - k) ** 2 * a[i] + 2 * k * (1 - k) * m[i] + k * k * b[i]);
  const HI = [PG[0] - 40, PG[1] - 210];

  /* положение кончика курсора */
  function tip(t) {
    if (t < T.click0) return q(START, [G0[0] + 330, 40], G0, p(t, 0.05, T.click0 - 0.06, E.out4));
    if (t < gEnd) {
      let i = 0; while (i < 11 && t >= T.v[i + 1]) i++;
      const k = p(t, T.v[i], T.v[i + 1], T.seg[i] > 1.5 ? E.io3 : E.io2), a = L.G[i], b = L.G[(i + 1) % 12];
      return [lerp(a[0], b[0], k), lerp(a[1], b[1], k)];
    }
    if (t < T.aClick) return q(G0, [G0[0] + 190, 420], A0, p(t, gEnd, T.aClick - 0.02, E.io3));
    if (t < 3.25) {
      const k = p(t, T.aClick, 3.25, E.io3), l1 = hypot(A1[0] - A0[0], A1[1] - A0[1]), l2 = hypot(A2[0] - A1[0], A2[1] - A1[1]), d = k * (l1 + l2);
      return d < l1 ? [A0[0], lerp(A0[1], A1[1], d / l1)] : [lerp(A1[0], A2[0], (d - l1) / l2), lerp(A1[1], A2[1], (d - l1) / l2)];
    }
    if (t < 3.86) return q(A2, [A2[0] - 60, A2[1] - 330], HI, p(t, 3.25, 3.86, E.io3));
    if (t < T.fillG) { const k = p(t, 3.86, T.fillG, E.in3); return [lerp(HI[0], PG[0], k), lerp(HI[1], PG[1], k)]; }
    if (t < T.fillA) return q(PG, [(PG[0] + PA[0]) / 2, PG[1] - 330], PA, p(t, T.fillG + 0.045, T.fillA, E.io2));
    return PA;
  }
  /* масштаб курсора на экране и сквош */
  function curScale(t) {
    let s = 0.6 + 0.42 * (1 - p(t, 1.6, 3.2, E.io2));
    s += 0.12 * p(t, 3.4, 4.3); s += 0.3 * p(t, 3.4, 3.86, E.io2) * (1 - p(t, 3.88, 4.0, E.in2)) + 0.18 * sin(PI * p(t, 4.045, 4.25));
    for (const h of [T.click0, T.aClick, T.fillG, T.fillA]) { const d = t - h; if (d > -0.07 && d < 0.4) s *= 1 - 0.24 * (d < 0 ? (d + 0.07) / 0.07 : Math.exp(-13 * d) * cos(d * 24)); }
    return s;
  }
  /* камера: плавно ведёт курсор (скользящее среднее по времени), затем отъезд */
  function cam(t) {
    let x = 0, y = 0, w = 0;
    for (let i = -7; i <= 5; i++) { const g = 1 - abs(i + 1) / 8, u = tip(clamp(t + i * 0.035, 0.45, 3.3)); x += u[0] * g; y += u[1] * g; w += g; }
    x /= w; y /= w;
    const back = p(t, 2.7, 3.5, E.io3), mx = 960, my = 540;
    let z = lerp(3.3, 2.55, p(t, 0, 0.9, E.out3)); z = lerp(z, 2.05, p(t, 0.8, 2.6, E.io2));
    z = Math.exp(lerp(Math.log(z), Math.log(0.9), back)); z = lerp(z, 0.96, p(t, 3.5, 4.0, E.in3));
    z += 0.04 * p(t, 4.0, 4.12, E.out3) + 0.07 * GA.decay(t - 4.0, 9) + 0.07 * GA.decay(t - 4.25, 9);
    z -= 0.035 * p(t, 4.6, 4.95, E.io2) * (1 - p(t, 5.2, 5.25)); z += 0.11 * GA.decay(t - T.lock, 8);
    z += 0.035 * p(t, 5.25, 8.0);
    return { x: lerp(lerp(x, mx, 0.12), mx, back), y: lerp(lerp(y, my, 0.12), my, back), z };
  }
  /* полёт на своё место в логотипе */
  function hero(t, z) {
    const rest = 0.72, tl = L.shard[0], piv = L.pivot;
    const place = (tp, s, r) => [tp[0] - (tl[0] * cos(r) - tl[1] * sin(r)) * s, tp[1] - (tl[0] * sin(r) + tl[1] * cos(r)) * s];
    if (t < T.look) {
      const a = tip(t - 0.012), b = tip(t + 0.012), vx = (b[0] - a[0]) / 0.024;
      const r = L.LOCK + clamp(vx * z / 9000, -0.3, 0.3), s = curScale(t) / z, o = tip(t), c = place(o, s, r);
      return { x: c[0], y: c[1], s, r, sx: 1, sy: 1 };
    }
    const c0 = place(PA, rest, L.LOCK), aim = Math.atan2(piv[0] - c0[0], -(piv[1] - c0[1]));
    /* «заметил» → присел → прыгнул */
    const hop = sin(PI * p(t, T.look + 0.02, T.look + 0.2)) * 26;
    const look = GA.spring(t - T.look, 2.6, 13), cr = p(t, T.crouch, T.leap - 0.03, E.io2);
    let r = lerp(L.LOCK, aim, t < T.look ? 0 : look), sx = 1 + 0.2 * cr, sy = 1 - 0.3 * cr, x = c0[0] - sin(aim) * 30 * cr, y = c0[1] + cos(aim) * 30 * cr - hop, s = rest;
    if (t >= T.leap) {
      const k = p(t, T.leap, T.lock, (u) => 0.35 * u + 0.65 * u ** 3), P0 = [x, y];
      const m = q(P0, [1490, -170], piv, k); x = m[0]; y = m[1];
      s = lerp(rest, 1, k) + 0.75 * sin(PI * k); r = lerp(aim, L.LOCK - 2 * PI, E.out2(k)); 
      const st = sin(PI * p(t, T.leap, T.leap + 0.18)); sx = lerp(1.2, 1, p(k, 0, 0.2)) * (1 - 0.18 * st); sy = lerp(0.7, 1, p(k, 0, 0.2)) * (1 + 0.25 * st);
    }
    if (t >= T.lock) {
      const w = GA.ring(t - T.lock, 5, 9); x = piv[0]; y = piv[1]; r = L.LOCK; s = 1 + 0.2 * GA.decay(t - T.lock, 13); sx = 1 + 0.12 * w; sy = 1 - 0.12 * w;
      const d = t - T.bye; if (d > 0) s *= 1 - 0.16 * Math.exp(-11 * d) * sin(min(d / 0.05, 1) * PI / 2) * cos(d * 18);
    }
    return { x, y, s, r, sx, sy };
  }

  function waves(t) {   // фронты ударных волн: [x, y, радиус, сила]
    const w = [];
    const add = (h, P, v, a) => { const d = t - h; if (d > 0 && d < 1.1) w.push([P[0], P[1], v * (1 - Math.exp(-2.6 * d)), a * (1 - d / 1.1) ** 1.5]); };
    add(T.click0, G0, 260, 0.5); add(T.aClick, A0, 420, 0.5); add(T.fillG, PG, 1900, 1); add(T.fillA, PA, 1900, 1); add(T.lock, L.pivot, 2300, 1.25);
    return w;
  }

  function dots(c, t, cm) {
    const a = 0.42 * p(t, 0.02, 0.5) * lerp(1, 0.3, p(t, 4.3, 5.6)); if (a <= 0) return;
    const st = 36, hw = 1000 / cm.z, hh = 580 / cm.z, w = waves(t);
    const x0 = Math.floor((cm.x - hw) / st), x1 = Math.ceil((cm.x + hw) / st), y0 = Math.floor((cm.y - hh) / st), y1 = Math.ceil((cm.y + hh) / st);
    const base = 2.2 / Math.sqrt(cm.z), hot = [];
    c.beginPath();
    for (let i = x0; i <= x1; i++) for (let j = y0; j <= y1; j++) {
      const x = i * st + 6, y = j * st + 2; let b = 0;
      for (const [wx, wy, r, k] of w) { const d = (abs(x - wx) + abs(y - wy) - r) / 75; if (abs(d) < 3) b += k * Math.exp(-d * d); }
      if (b > 0.06) { hot.push([x, y, b]); continue; }
      const r = i % 4 === 0 && j % 4 === 0 ? base * 1.9 : base; GA.diamond(c, x, y, r);
    }
    c.fillStyle = GA.rgba(C.lilac, a); c.fill();
    c.beginPath(); hot.forEach(([x, y, b]) => GA.diamond(c, x, y, base + 6.5 * min(b, 1.2)));
    c.fillStyle = GA.rgba(t > T.lock ? C.green : '#A99BFF', min(1, a * 2.6)); c.fill();
  }

  function guides(c, t, z) {   // конструкционные линии, выстреливающие из сегментов
    const out = p(t, 3.96, 4.2, E.in2); if (out >= 1) return;
    const line = (a, b, h, col, al) => {
      const k = p(t, h, h + 0.55, E.outX); if (k <= 0) return;
      const l = hypot(b[0] - a[0], b[1] - a[1]), ux = (b[0] - a[0]) / l, uy = (b[1] - a[1]) / l, R = 1700 * k * (1 - out);
      c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(a[0] - ux * R, a[1] - uy * R); c.moveTo(b[0], b[1]); c.lineTo(b[0] + ux * R, b[1] + uy * R);
      c.strokeStyle = GA.rgba(col, al * 1.5 * (1 - out)); c.lineWidth = 2 / z; c.stroke();
    };
    L.G.forEach((a, i) => { if ([0, 1, 2, 3, 5, 8].includes(i)) line(a, L.G[(i + 1) % 12], T.v[i + 1] - 0.03, C.lilac, i < 3 ? 0.5 : 0.26); });
    [[0, 0], [3, 0.16], [4, 0.24], [7, 0.3]].forEach(([i, d]) => line(L.A[i], L.A[(i + 1) % 10], 3.02 + d, C.lilac, i === 7 ? 0.26 : 0.45));
  }

  function outline(c, t, z) {
    const off = p(t, 4.35, 4.6); if (off >= 1 || t < T.click0) return;
    c.lineJoin = 'miter'; c.lineCap = 'butt'; c.lineWidth = lerp(5, 7.5, p(z, 0.9, 2.4)) / z; c.strokeStyle = GA.rgba(C.white, 1 - off);
    c.beginPath();
    if (t >= gEnd) L.path.G(c);
    else { let i = 0; while (i < 11 && t >= T.v[i + 1]) i++; c.moveTo(...L.G[0]); for (let j = 1; j <= i; j++) c.lineTo(...L.G[j]); c.lineTo(...tip(t)); }
    c.stroke();
    if (t < gEnd + 0.2) {   // раскалённый хвост за пером
      const n = 16, w = 0.2; c.lineCap = 'round'; const lw = c.lineWidth;
      for (let i = 0; i < n; i++) {
        const b = min(t, gEnd) - (i / n) * w + max(0, t - gEnd) * 0, a = max(T.click0, b - w / n); if (b <= T.click0) break;
        const k = (1 - i / n) * (1 - p(t, gEnd, gEnd + 0.2)); c.beginPath(); c.moveTo(...tip(a)); const j = T.v.findIndex((v) => v > a && v < b); if (j >= 0) c.lineTo(...L.G[j % 12]); c.lineTo(...tip(min(b, gEnd - 1e-4)));
        c.strokeStyle = GA.rgba(C.green, k); c.lineWidth = lw * (1 + 0.9 * k); c.stroke();
      }
      c.lineWidth = lw; c.lineCap = 'butt'; c.strokeStyle = C.white;
    }
    if (t > T.aClick) {
      c.beginPath();
      if (t >= T.aEnd) GA.poly(c, L.A); else {
        c.moveTo(...A0); if (t > 3.0) { const u = tip(min(t, 3.25)); if (u[1] < A1[1]) c.lineTo(...A1); c.lineTo(...u); } else c.lineTo(...tip(t));
        GA.partial(c, [A0, ...L.A.slice(2).reverse()], p(t, T.aClick, T.aEnd, E.io2), false);
      }
      const h = p(t, 3.12, 3.45, E.io2); if (h > 0) GA.partial(c, L.Ah, h);
      c.stroke();
    }
  }

  function anchors(c, t, z) {
    const out = p(t, 4.0, 4.22, E.in2); if (out >= 1) return;
    const node = (P, h, r = 6.5) => {
      if (t < h) return; const k = E.back(3.2)(clamp((t - h) / 0.22)), s = (r * k * (1 + out * 1.5)) / z ** 0.92, f = GA.decay(t - h, 9);
      c.globalAlpha = 1 - out; c.fillStyle = GA.mix(C.white, C.green, f); c.strokeStyle = C.green; c.lineWidth = 2 / z;
      c.beginPath(); c.rect(P[0] - s, P[1] - s, s * 2, s * 2); c.fill(); c.stroke();
      if (f > 0.05) { GA.ringDiamond(c, P[0], P[1], (110 * (1 - f)) / z, (9 * f) / z, GA.rgba(C.green, f)); }
      c.globalAlpha = 1;
    };
    L.G.forEach((P, i) => node(P, T.v[i], i < 3 ? 12 : 10));
    L.A.forEach((P, i) => node(P, i === 0 ? T.aClick : i < 3 ? 2.98 + i * 0.12 : T.aEnd - (i - 3) * 0.062, i === 0 ? 11 : 8));
    L.Ah.forEach((P, i) => node(P, 3.14 + i * 0.1, 7));
  }

  function fills(c, t) {
    for (const [k, h, P] of [['G', T.fillG, PG], ['A', T.fillA, PA]]) {
      if (t < h) continue; const d = t - h;
      if (d > 0.42) { L.fill(c, k); continue; }
      c.save(); c.beginPath(); L.path[k](c); c.clip('evenodd');
      const R = 820;
      c.beginPath(); GA.diamond(c, P[0], P[1], R * p(d, 0, 0.24, E.out2)); c.fillStyle = C.green; c.fill();
      c.beginPath(); GA.diamond(c, P[0], P[1], R * p(d, 0.05, 0.36, E.out2)); c.fillStyle = C.white; c.fill();
      c.restore();
    }
  }

  function wordmark(c, t) {
    if (t < T.word) return;
    L.word.forEach((l, i) => {
      const h = T.word + i * 0.042, o = p(t, h, h + 0.3, E.io2), f = p(t, h + 0.14, h + 0.5, E.out4); if (o <= 0) return;
      const dy = 26 * (1 - p(t, h, h + 0.5, E.outX)); c.save(); c.translate(0, dy);
      if (f < 1) { c.beginPath(); l.subs.forEach((s) => GA.partial(c, s, o)); c.lineWidth = 2.6; c.lineJoin = 'round'; c.strokeStyle = GA.rgba(C.green, 1 - f * f); c.stroke(); }
      if (f > 0) { const H = l.y1 - l.y0 + 6; c.beginPath(); c.rect(l.x0 - 4, l.y1 + 3 - H * f, l.x1 - l.x0 + 8, H * f); c.clip(); c.beginPath(); L.letter(c, l); c.fillStyle = GA.mix(C.green, C.white, p(t, h + 0.24, h + 0.55)); c.fill('evenodd'); }
      c.restore();
    });
  }
  /* блик: диагональная полоса 45° поверх заливки */
  GA.shine = (c, t, t0, d = 0.75) => {
    const k = p(t, t0, t0 + d, E.io2); if (k <= 0 || k >= 1) return;
    c.save(); c.beginPath(); L.path.G(c); L.path.A(c); L.path.slot(c); L.word.forEach((l) => L.letter(c, l)); c.clip('evenodd');
    const x = lerp(-150, 2350, k); c.beginPath();
    for (const [o, w] of [[0, 90], [125, 26]]) { c.moveTo(x + o, 100); c.lineTo(x + o + w, 100); c.lineTo(x + o + w - 900, 1000); c.lineTo(x + o - 900, 1000); c.closePath(); }
    c.fillStyle = 'rgba(61,224,147,0.55)'; c.fill(); c.restore();
  };
  /* медленные гигантские ромбы за логотипом */
  GA.halo = (c, t, t0, x = 960, y = 470) => {
    const a = p(t, t0, t0 + 0.8); if (a <= 0) return; const d = t - t0;
    for (let i = 0; i < 4; i++) { const r = 380 + i * 250 + (1 - Math.exp(-3 * d)) * 90 + d * 14; GA.ringDiamond(c, x, y, r, 110 - i * 14, GA.rgba('#4B32E0', 0.1 * a * (1 - i * 0.18))); }
  };

  function draw(c, t) {
    const cm = cam(t), [sx, sy, sr] = GA.shake(t, [[T.click0, 5], [T.fillG, 24], [T.fillA, 24], [T.lock, 34]], 9);
    GA.backdrop(c, 0.55 + 0.25 * p(t, 0.5, 3.5) + 0.5 * GA.decay(t - T.fillG, 6) + 0.5 * GA.decay(t - T.fillA, 6) + 0.2 * p(t, 5.2, 5.5), 960, 500);
    c.save(); c.translate(960 + sx, 540 + sy); c.rotate(sr + 0.05 * (1 - p(t, 0.4, 3.4, E.io2))); c.scale(cm.z, cm.z); c.translate(-cm.x, -cm.y);
    GA.halo(c, t, T.lock);
    dots(c, t, cm); guides(c, t, cm.z);
    for (const [x, y, r, k] of waves(t)) if (r > 300) GA.ringDiamond(c, x, y, r, 70 * k * k, GA.rgba(t > T.lock ? C.green : C.violet, 0.5 * min(1, k)));
    /* пунктир пустого места */
    const sl = p(t, 3.4, 3.6) * (1 - p(t, T.lock - 0.05, T.lock));
    if (sl > 0) {
      const at = GA.decay(t - T.look, 5) * (t > T.look ? 1 : 0);
      c.beginPath(); L.path.slot(c); c.fillStyle = GA.rgba(C.green, 0.1 * sl + 0.35 * at); c.fill();
      c.setLineDash([12, 9]); c.lineDashOffset = -t * 60; c.lineWidth = 2.6 / cm.z; c.strokeStyle = GA.rgba(C.green, sl * 0.95); c.stroke(); c.setLineDash([]);
    }
    const gh = p(t, 2.45, 2.75) * (1 - p(t, 4.2, 4.3)); if (gh > 0) { c.globalAlpha = 0.16 * gh; L.fill(c, 'G', C.lilac); c.globalAlpha = 0.16 * p(t, 3.25, 3.5) * (1 - p(t, 4.45, 4.5)); L.fill(c, 'A', C.lilac); c.globalAlpha = 1; }
    fills(c, t); outline(c, t, cm.z); anchors(c, t, cm.z);
    GA.burst(c, t - T.fillG, { x: PG[0], y: PG[1], n: 34, v: 1900, size: 11, life: 0.9, seed: 1, cols: [C.white, C.lilac, C.green] });
    GA.burst(c, t - T.fillA, { x: PA[0], y: PA[1], n: 34, v: 1900, size: 11, life: 0.9, seed: 2, cols: [C.white, C.lilac, C.green] });
    wordmark(c, t);
    const h = hero(t, cm.z);
    /* след прыжка */
    if (t > T.leap && t < T.lock + 0.14) for (let i = 7; i > 0; i--) {
      const tt = t - i * 0.017; if (tt < T.leap || tt > T.lock) continue; const g = hero(tt, cm.z);
      L.drawShard(c, g.x, g.y, g.s * (1 - i * 0.055), g.r, GA.rgba(C.green, 0.2 * (1 - i / 8)));
    }
    if (t < T.lock) GA.glow(c, h.x, h.y, (230 * (t < T.look ? 0.8 : 1)) / cm.z ** 0.8, C.green, 0.3);
    if (t > T.fillG && t < T.lock) {
      c.save(); c.translate(h.x, h.y); c.rotate(h.r); c.scale(h.s * h.sx, h.s * h.sy); c.beginPath(); GA.poly(c, L.shard); c.lineJoin = 'miter'; c.miterLimit = 3;
      c.lineWidth = 34 * p(t, T.fillG, T.fillG + 0.1); c.strokeStyle = '#150560'; c.stroke(); c.restore();
    }
    L.drawShard(c, h.x, h.y, h.s, h.r, GA.mix(C.green, C.greenHi, max(GA.decay(t - T.lock, 6), t > T.bye ? GA.decay(t - T.bye, 9) : 0)), h.sx, h.sy);
    if (t > T.lock) {
      const f = GA.decay(t - T.lock, 9);
      if (f > 0.02) { c.globalAlpha = f * 0.85; L.fill(c, 'G', C.green); L.fill(c, 'A', C.green); c.globalAlpha = 1; GA.glow(c, L.pivot[0], L.pivot[1], 900, C.green, 0.75 * f); }
      GA.burst(c, t - T.lock, { x: L.pivot[0], y: L.pivot[1], n: 60, v: 3000, size: 15, life: 1.3, seed: 3, g: 40, cols: [C.green, C.green, C.greenHi, C.white] });
    }
    GA.shine(c, t, T.shine);
    const b = t - T.bye; if (b > 0) GA.ringDiamond(c, L.pivot[0], L.pivot[1], 1500 * E.out3(clamp(b / 0.8)), 16 * (1 - clamp(b / 0.8)), GA.rgba(C.green, 0.7));
    c.restore();
    GA.fade(c, 1 - p(t, 0, 0.3, E.out2)); GA.fade(c, p(t, 7.42, 7.88, E.io2));
  }
  GA.intros.push({
    id: 'variant1_the_cursor', title: 'Вариант 1 — THE CURSOR', dur: T.end, draw,
    samples: (t) => (t < 0.05 || t > 7.9 ? 1 : t > T.shine && t < T.shine + 0.75 ? 10 : t > 6.1 ? 3 : t > T.leap && t < T.lock ? 20 : t > 4.5 && t < 4.75 ? 6 : 12),
  });
})(typeof globalThis !== 'undefined' ? globalThis : this);
