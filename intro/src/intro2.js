/* ВАРИАНТ 2 — «PLAYER ONE»
   Осколок логотипа — это игрок. Он остаётся в центре кадра, а вокруг него сменяются
   эпохи игр: аркада → гонка → платформер → открытый мир → гиперскорость.
   Затем он разрезает экран, и две половины с ударом складываются в знак. */
(function (root) {
  const GA = root.GA, { C, E, p, lerp, clamp, hash } = GA, L = GA.logo;
  const { PI, sin, cos, max, min, abs, floor, round, hypot, exp } = Math;

  /* ---------- сетка: 150 BPM, доля = 0.4 с = 24 кадра ---------- */
  const T = (GA.T2 = { w: [0, 1.2, 2.0, 2.8, 3.6, 4.4], vac: 5.2, launch: 5.6, G: 6.0, A: 6.2, lock: 6.4, shine: 7.5, bye: 8.3, end: 9.2 });
  const HX = 960, HY = 590, PX = 12;

  /* ---------- пиксель-арт ---------- */
  const F = {
    P: ['1110', '1001', '1001', '1110', '1000', '1000', '1000'], R: ['1110', '1001', '1001', '1110', '1010', '1001', '1001'], E: ['1111', '1000', '1000', '1110', '1000', '1000', '1111'],
    S: ['0111', '1000', '1000', '0110', '0001', '0001', '1110'], T: ['11111', '00100', '00100', '00100', '00100', '00100', '00100'], A: ['0110', '1001', '1001', '1111', '1001', '1001', '1001'], ' ': ['00', '00', '00', '00', '00', '00', '00'],
    0: ['0110', '1001', '1001', '1001', '1001', '1001', '0110'], 1: ['010', '110', '010', '010', '010', '010', '111'], 2: ['0110', '1001', '0001', '0010', '0100', '1000', '1111'], 3: ['1110', '0001', '0001', '0110', '0001', '0001', '1110'],
    4: ['1001', '1001', '1001', '1111', '0001', '0001', '0001'], 5: ['1111', '1000', '1110', '0001', '0001', '1001', '0110'], 6: ['0110', '1000', '1000', '1110', '1001', '1001', '0110'], 7: ['1111', '0001', '0001', '0010', '0100', '0100', '0100'], 8: ['0110', '1001', '1001', '0110', '1001', '1001', '0110'], 9: ['0110', '1001', '1001', '0111', '0001', '0001', '0110'],
  };
  const sprite = (c, rows, x, y, s, fill) => { c.beginPath(); rows.forEach((r, j) => { for (let i = 0; i < r.length; i++) if (r[i] === '1') c.rect(x + i * s, y + j * s, s + 0.4, s + 0.4); }); c.fillStyle = fill; c.fill(); };
  const textW = (str, s) => [...str].reduce((a, ch) => a + (F[ch][0].length + 1) * s, -s);
  const text = (c, str, x, y, s, fill) => { for (const ch of str) { sprite(c, F[ch], x, y, s, fill); x += (F[ch][0].length + 1) * s; } };
  const INV = [   // собственный персонаж: ромб-кристалл с одним глазом и лапами 45°
    ['00000100000', '00001110000', '10011111001', '11111011111', '01110001110', '00111011100', '00011111000', '00100100100', '01000000010'],
    ['00000100000', '00001110000', '00011111000', '01111011110', '11110001111', '10111011101', '00011111000', '00010101000', '00010001000'],
  ];
  const HEART = ['0110110', '1111111', '1111111', '0111110', '0011100', '0001000'];

  /* пиксельная версия осколка — растеризуем вектор на крупную сетку */
  const inside = (x, y, P) => { let r = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [a, b] = P[i], [d, e] = P[j]; if (b > y !== e > y && x < ((d - a) * (y - b)) / (e - b) + a) r = !r; } return r; };
  const SPR = []; for (let j = -9; j < 9; j++) for (let i = -9; i < 9; i++) { const x = (i + 0.5) * PX, y = (j + 0.5) * PX; if (inside(x, y, L.shard) || inside(-x, y, L.shard)) SPR.push([i, j]); }
  const LK = L.slot.map(([x, y]) => [x - L.pivot[0], y - L.pivot[1]]), SPL = []; for (let j = -9; j < 9; j++) for (let i = -9; i < 9; i++) if (inside((i + 0.5) * PX, (j + 0.5) * PX, LK)) SPL.push([i, j]);
  const pixShard = (c, x, y, s, fill, show) => {
    c.save(); c.translate(x, y); c.scale(s, s); c.beginPath();
    SPR.forEach(([i, j], n) => { if (!show || show(i, j, n)) c.rect(i * PX, j * PX, PX + 0.4, PX + 0.4); }); c.fillStyle = fill; c.fill();
    if (!show) { c.beginPath(); SPR.forEach(([i, j]) => { if (i >= 0 && i > 0) c.rect(i * PX, j * PX, PX + 0.4, PX + 0.4); }); c.fillStyle = 'rgba(7,60,50,0.22)'; c.fill(); }
    c.restore();
  };

  /* ---------- 0. ЗАГРУЗКА: PRESS START ---------- */
  function boot(c, t) {
    c.fillStyle = C.ink; c.fillRect(0, 0, 1920, 1080);
    GA.glow(c, HX, HY, 620, C.violet, 0.28 * p(t, 0.1, 0.5));
    const pressed = t > 0.95, on = pressed ? floor((t - 0.95) / 0.05) % 2 === 0 : t > 0.42 && (t - 0.42) % 0.4 < 0.27;
    const str = 'PRESS START', s = 11, w = textW(str, s);
    if (on) text(c, str, HX - w / 2, 830, s, pressed ? C.green : C.white);
  }
  /* ---------- 1. АРКАДА ---------- */
  const shots = [0.06, 0.22, 0.38, 0.54, 0.7], foes = [[4, 2], [3, 2], [5, 1], [4, 1], [3, 1]];   // [колонка, ряд]
  function arcade(c, t) {
    c.fillStyle = C.ink; c.fillRect(-50, -50, 2020, 1180);
    const g = 8, sn = (v) => round(v / g) * g;
    for (let i = 0; i < 90; i++) { const z = 1 + floor(hash(i) * 3), y = (hash(i + 200) * 1200 + t * 420 * z) % 1200 - 60; c.fillStyle = z === 3 ? C.white : z === 2 ? C.lilac : C.violet; c.fillRect(sn(hash(i + 100) * 1920), sn(y), z > 1 ? g : g * 0.75, g * z); }
    const step = floor(t / 0.2), ox = [0, 24, 48, 24][step % 4], oy = floor(t / 0.4) * 24, s = 10, fr = INV[step % 2];
    const pos = (k, r) => [HX - 5.5 * s + (k - 4) * 190 + (r % 2 ? ox : -ox) * (k === 4 ? 0 : 1), 176 + r * 108 + oy];
    for (let r = 0; r < 3; r++) for (let k = 0; k < 9; k++) {
      const n = foes.findIndex((f) => f[0] === k && f[1] === r), dt = n < 0 ? -1 : t - (shots[n] + 0.1), [x, y] = pos(k, r);
      if (dt < 0) sprite(c, fr, x, y, s, [C.lilac, C.white, C.violet][r]);
      else if (dt < 0.34) { c.fillStyle = n % 2 ? C.white : C.green; for (let i = 0; i < 22; i++) { const a = hash(i + n * 40) * 2 * PI, d = (70 + 260 * hash(i + n * 40 + 9)) * E.out2(dt / 0.34), q = 12 * (1 - dt / 0.36); c.fillRect(sn(x + 55 + cos(a) * d), sn(y + 40 + sin(a) * d), q, q); } }
    }
    shots.forEach((h, n) => {
      const dt = t - h; if (dt < 0 || dt > 0.1) return; const [x, y] = pos(...foes[n]), k = dt / 0.1;
      const X = lerp(HX, x + 55, k), Y = lerp(HY - 120, y + 60, k); c.fillStyle = C.green; c.fillRect(X - 8, Y - 40, 16, 80); c.fillStyle = C.white; c.fillRect(X - 4, Y - 40, 8, 80);
    });
    const kills = shots.filter((h) => t > h + 0.1).length; text(c, String(1250 + kills * 150).padStart(6, '0'), 90, 60, 8, C.white);
    for (let i = 0; i < 3; i++) sprite(c, HEART, 1620 + i * 76, 64, 9, C.green);
  }
  /* ---------- 2. ГОНКА ---------- */
  function racer(c, t) {
    const hz = 430, bend = sin(t * 3.6 - 0.5) * 420, z0 = t * 26;
    c.fillStyle = '#2A12B4'; c.fillRect(-50, -50, 2020, 1180);
    const sk = c.createLinearGradient(0, 0, 0, hz); sk.addColorStop(0, '#1B0A7E'); sk.addColorStop(1, '#5A3BFF'); c.fillStyle = sk; c.fillRect(-50, -50, 2020, hz + 50);
    /* солнце-ромб */
    c.save(); c.beginPath(); for (let i = 0; i < 12; i++) c.rect(0, hz - 34 * i - 26 + i * 1.6, 1920, 28 - 0 + (i > 5 ? 8 : -9 + i * 2.4)); c.clip(); c.beginPath(); GA.diamond(c, HX - bend * 0.25, hz + 10, 330); c.fillStyle = C.white; c.fill(); c.restore();
    /* горы */
    c.beginPath(); c.moveTo(-60, hz); for (let i = 0; i <= 16; i++) { const x = -260 + i * 150 - bend * 0.45; c.lineTo(x, hz - 40 - 130 * hash(i * 3.3) * (i % 2 ? 1 : 0.25) * (abs(i - 8) > 2 ? 1 : 0.15)); } c.lineTo(2200, hz); c.closePath(); c.fillStyle = C.royal; c.fill();
    /* дорога: сканлайны с перспективой */
    const cx = (k) => HX + bend * (1 - k) ** 2 * 0.9;                     // k: 0 горизонт … 1 низ
    const rows = []; for (let y = hz; y < 1086;) { const k = (y - hz) / (1080 - hz), h = 2 + round(6 * k); rows.push([y, h, k, floor(9 / (k + 0.035) + z0) % 2 === 0, 26 + 900 * k, cx(k)]); y += h; }
    const strip = (m) => { c.beginPath(); rows.forEach(([y, , , , w, x], i) => (i ? c.lineTo(x - w * m, y) : c.moveTo(x - w * m, y))); [...rows].reverse().forEach(([y, , , , w, x]) => c.lineTo(x + w * m, y)); c.closePath(); };
    const bands = (m, fn) => { c.beginPath(); for (let i = 0; i < rows.length;) { let j = i; while (j < rows.length && rows[j][3] === rows[i][3]) j++; if (rows[i][3]) fn(rows.slice(i, j + 1)); i = j; } c.fill(); };
    const quad = (R, l, rr) => { R.forEach(([y, , , , w, x], i) => (i ? c.lineTo(x + w * l, y) : c.moveTo(x + w * l, y))); [...R].reverse().forEach(([y, , , , w, x]) => c.lineTo(x + w * rr, y)); c.closePath(); };
    c.fillStyle = '#210C8A'; c.fillRect(-50, hz, 2020, 700); c.fillStyle = '#1A0870'; bands(1, (R) => quad(R, -40, 40));
    c.fillStyle = C.violet; strip(1.12); c.fill(); c.fillStyle = C.white; bands(1, (R) => quad(R, -1.12, 1.12));
    c.fillStyle = '#0E0348'; strip(1); c.fill();
    c.fillStyle = C.lilac; bands(1, (R) => { quad(R, -0.36, -0.32); quad(R, 0.32, 0.36); });
    /* пролетающие ворота-ромбы */
    for (let i = 7; i >= 0; i--) { const d = ((i * 6 - z0 * 1) % 48 + 48) % 48 + 0.6, k = 9 / (d * 1.0 + 0.6) - 0.035; if (k > 2.6 || k < 0.02) continue; const y = hz + k * (1080 - hz), w = 26 + 900 * k, x = cx(min(k, 1.4)); for (const s of [-1, 1]) { const X = x + s * w * 1.42, r = 150 * k; c.beginPath(); GA.diamond(c, X, y - r * 1.5, r); c.fillStyle = i % 2 ? C.green : C.white; c.fill(); c.fillRect(X - r * 0.07, y - r * 0.6, r * 0.14, r * 0.6); } }
    /* линии скорости */
    for (let i = 0; i < 26; i++) { const a = hash(i) * 2 * PI, u = (hash(i + 50) + t * 3.2) % 1, r = 420 + 1100 * u * u; const x = HX + cos(a) * r * 1.2, y = 480 + sin(a) * r * 0.8; if (y > 560) continue; c.strokeStyle = `rgba(255,255,255,${0.5 * u})`; c.lineWidth = 2 + 5 * u; c.beginPath(); c.moveTo(x, y); c.lineTo(x + cos(a) * 150 * u, y + sin(a) * 100 * u); c.stroke(); }
  }
  /* ---------- 3. ПЛАТФОРМЕР ---------- */
  const jump = (t) => { const k = p(t, 0.16, 0.62); return 4 * k * (1 - k); };
  function platformer(c, t) {
    c.fillStyle = C.mist; c.fillRect(-50, -50, 2020, 1180);
    const x0 = t * 1500, gy = HY + 82;
    for (const [sp, col, base, amp, st] of [[0.18, '#CFC5FF', 560, 260, 300], [0.42, '#A797FF', 640, 170, 230]]) { c.fillStyle = col; const o = x0 * sp; for (let i = floor(o / st) - 1; i < (o + 1920) / st + 1; i++) { const r = 160 + amp * hash(i * 1.7 + sp * 9); c.beginPath(); GA.diamond(c, i * st - o + st / 2, base + 130, r); c.fill(); } c.fillRect(-50, base + 130, 2020, 700); }
    c.fillStyle = C.indigo; const B = 96, o = x0 % B;
    c.fillRect(-50, gy, 2020, 600);
    c.fillStyle = C.royal; for (let i = -1; i < 22; i++) for (let j = 0; j < 5; j++) if ((i + floor(x0 / B) + j) % 2 === 0) c.fillRect(i * B - o, gy + 14 + j * B, B, B);
    c.fillStyle = C.green; c.fillRect(-50, gy, 2020, 14);
    /* препятствия: шипы под прыжок, блоки в воздухе, монеты-ромбы по дуге */
    const X = (w) => HX + w - x0, sX = 1500 * 0.39;
    for (const [w, n] of [[sX, 3], [sX + 1000, 2], [sX - 900, 2], [sX + 1500, 3]]) for (let i = 0; i < n; i++) { const x = X(w) + (i - (n - 1) / 2) * 78; c.beginPath(); GA.poly(c, [[x - 39, gy], [x, gy - 86], [x + 39, gy]]); c.fillStyle = C.indigo; c.fill(); }
    for (const [w, y, n] of [[sX - 930, 250, 3], [sX + 420, 250, 4], [sX + 1150, 330, 3], [sX - 1500, 330, 2]]) { const x = X(w); c.fillStyle = C.indigo; c.fillRect(x, y, n * B, 64); c.fillStyle = C.violet; c.fillRect(x, y, n * B, 12); }
    for (let i = 0; i < 7; i++) {
      const tt = 0.2 + i * 0.063, w = 1500 * tt, y = HY - 250 * jump(tt), d = t - tt, x = X(w);
      if (d < 0) { const s = abs(cos(t * 9 + i * 0.5)); c.save(); c.translate(x, y); c.scale(0.3 + 0.7 * s, 1); c.beginPath(); GA.diamond(c, 0, 0, 34); c.fillStyle = C.violet; c.fill(); c.beginPath(); GA.diamond(c, 0, 0, 17); c.fillStyle = C.white; c.fill(); c.restore(); }
      else if (d < 0.22) GA.ringDiamond(c, HX - (t - tt) * 500, y, 34 + 90 * E.out3(d / 0.22), 14 * (1 - d / 0.22), C.violet);
    }
  }
  /* ---------- 4. ОТКРЫТЫЙ МИР: карта и GPS ---------- */
  const route = [[0, 900], [0, 0], [0, -700], [520, -1050], [520, -1900], [1200, -2300]];
  function gps(c, t) {
    c.fillStyle = '#0E0348'; c.fillRect(-50, -50, 2020, 1180);
    const s = lerp(1.35, 0.95, p(t, 0, 0.8, E.io2)), d = 200 + 1150 * p(t, 0, 0.8, E.lin), pt = (l) => { l += 700; for (let i = 1; i < route.length; i++) { const a = route[i - 1], b = route[i], q = hypot(b[0] - a[0], b[1] - a[1]); if (l <= q) return [lerp(a[0], b[0], l / q), lerp(a[1], b[1], l / q)]; l -= q; } return route[5]; };
    const P = pt(d), f = pt(d + 150), b = pt(d - 150), head = Math.atan2(f[0] - b[0], -(f[1] - b[1]));
    c.save(); c.translate(HX, HY); c.scale(s, s * 0.92); c.rotate(-head * 0.8); c.translate(-P[0], -P[1]);
    const G = 330, gx = floor(P[0] / G), gy = floor(P[1] / G);
    for (let i = gx - 6; i < gx + 7; i++) for (let j = gy - 5; j < gy + 6; j++) {   // кварталы
      const h = hash(i * 13.7 + j * 71.3), x = i * G + 45, y = j * G + 45, w = G - 90;
      if (h < 0.13) { c.fillStyle = '#14604F'; c.fillRect(x, y, w, w); c.fillStyle = '#1C8765'; for (let k = 0; k < 5; k++) { c.beginPath(); GA.diamond(c, x + 40 + hash(h * 90 + k) * (w - 80), y + 40 + hash(h * 50 + k) * (w - 80), 26); c.fill(); } continue; }
      c.fillStyle = h > 0.6 ? '#2A14A8' : '#21108C'; if (h > 0.45) { c.fillRect(x, y, w * 0.46, w); c.fillRect(x + w * 0.54, y, w * 0.46, w * 0.46); c.fillStyle = '#3820CC'; c.fillRect(x + w * 0.54, y + w * 0.54, w * 0.46, w * 0.46); } else { c.fillRect(x, y, w, w * 0.6); c.fillRect(x, y + w * 0.68, w * 0.7, w * 0.32); }
    }
    c.lineJoin = 'round'; c.lineCap = 'round';
    c.beginPath(); c.moveTo(-3000, -350); c.lineTo(3000, -520); c.moveTo(-900, 1500); c.lineTo(1500, -2600); c.lineWidth = 74; c.strokeStyle = '#4B32E0'; c.stroke(); c.lineWidth = 5; c.setLineDash([36, 30]); c.strokeStyle = C.lilac; c.stroke(); c.setLineDash([]);
    c.beginPath(); GA.poly(c, route, false); c.lineWidth = 60; c.strokeStyle = '#0E0348'; c.stroke(); c.lineWidth = 34; c.strokeStyle = C.white; c.stroke();
    c.setLineDash([4, 60]); c.lineDashOffset = -t * 500; c.lineWidth = 16; c.strokeStyle = C.violet; c.stroke(); c.setLineDash([]);
    /* цель — ромб */
    for (const [q, l] of [[[520, -1050], 0], [[-420, -520], 1], [[980, -900], 1]]) { const w = 1 + 0.12 * sin(t * 14 + q[0]); c.beginPath(); GA.diamond(c, q[0], q[1], (l ? 58 : 84) * w); c.fillStyle = l ? C.lilac : C.green; c.fill(); c.beginPath(); GA.diamond(c, q[0], q[1], (l ? 26 : 38) * w); c.fillStyle = C.indigo; c.fill(); }
    c.restore();
    /* конус обзора и радар */
    const g = c.createRadialGradient(HX, HY, 0, HX, HY, 520); g.addColorStop(0, 'rgba(61,224,147,0.5)'); g.addColorStop(1, 'rgba(61,224,147,0)');
    c.beginPath(); c.moveTo(HX, HY); c.lineTo(HX - 260, HY - 520); c.lineTo(HX + 260, HY - 520); c.closePath(); c.fillStyle = g; c.fill();
    for (let i = 0; i < 2; i++) { const k = (t / 0.8 + i / 2) % 1; c.beginPath(); c.arc(HX, HY, 90 + 620 * k, 0, 2 * PI); c.lineWidth = 9 * (1 - k); c.strokeStyle = GA.rgba(C.green, 0.75 * (1 - k)); c.stroke(); }
  }
  /* ---------- 5. ГИПЕРСКОРОСТЬ ---------- */
  function tunnel(c, t) {
    const v = 2.2 * t + 7.5 * t ** 3, cols = [C.indigo, C.violet, '#1D0B80', C.white, C.indigo, C.royal];
    c.save(); c.translate(HX, lerp(HY, 560, p(t, 0, 0.5))); c.rotate(0.5 * t * t);
    for (let i = 13; i >= -1; i--) { const d = i + 1 - (v % 1), idx = ((i + floor(v)) % 6 + 6) % 6, r = 190 * Math.pow(1.42, 12 - d) / 5.2; if (r > 6000) continue; }
    for (let i = 0; i < 14; i++) { const d = i - (v % 1), idx = (i + floor(v)) % 6, r = 2600 * Math.pow(0.7, d); c.beginPath(); GA.diamond(c, 0, 0, r); c.fillStyle = cols[idx]; c.fill(); }
    c.restore();
    for (let i = 0; i < 44; i++) { const a = hash(i * 2.1) * 2 * PI, u = (hash(i + 77) + t * (1.6 + 3 * t)) % 1, r = 120 + 1300 * u * u, l = (60 + 420 * t) * u; c.strokeStyle = i % 4 ? 'rgba(255,255,255,0.75)' : C.green; c.lineWidth = 1 + 7 * u; c.beginPath(); c.moveTo(HX + cos(a) * r, 580 + sin(a) * r); c.lineTo(HX + cos(a) * (r + l), 580 + sin(a) * (r + l)); c.stroke(); }
  }
  const worlds = [boot, arcade, racer, platformer, gps, tunnel];

  /* ---------- герой: всегда в центре, меняется только «роль» ---------- */
  function hero(t) {
    let x = HX, y = HY, s = 1, r = 0, sx = 1, sy = 1; const w = T.w;
    const pop = max(...w.slice(1).map((h) => (t >= h ? GA.decay(t - h, 9) : 0))); s += 0.35 * pop;
    if (t < w[2]) { if (t > w[1]) { const a = t - w[1]; for (const h of shots) if (a > h) y += 26 * GA.decay(a - h, 22); } return { x, y, s: s * lerp(1.7, 1, p(t, w[1] - 0.02, w[1] + 0.16, E.io2)) * (1 + 0.2 * GA.ring(t - 0.95, 5, 10)), r, sx, sy, pix: 1 }; }
    if (t < w[3]) { const a = t - w[2]; r = cos(a * 3.6 - 0.5) * 0.32 - 0.05; x += sin(a * 3.6 - 0.9) * 70; y += 90 + 5 * sin(a * 70); sy = 0.78; sx = 1.12; return { x, y, s, r, sx, sy, car: 1 }; }
    if (t < w[4]) { const a = t - w[3], j = jump(a); y -= 250 * j; r = PI / 2 + 2 * PI * p(a, 0.16, 0.62, E.io2) + 0.0; const l = a - 0.62; if (l > 0) { sx = 1 - 0.25 * GA.ring(l, 4, 9); } return { x, y: y - 6, s: s * 0.92, r, sx, sy, run: 1 }; }
    if (t < w[5]) { const a = t - w[4]; r = 2 * PI * (1 - p(a, 0, 0.22, E.out3)) * -0.25 + 0.16 * sin(a * 9); return { x, y, s: s * 0.95, r, sx, sy, gps: 1 }; }
    if (t < T.vac) { const a = t - w[5]; y = lerp(HY, 580, p(a, 0, 0.5)); s *= lerp(1, 0.8, p(a, 0, 0.8)); r = 0.12 * sin(a * 16); x += 10 * sin(a * 61) * a; y += 10 * sin(a * 53) * a; sy = 1 + 0.35 * a; sx = 1 - 0.15 * a; return { x, y, s, r, sx, sy, fly: 1 }; }
    if (t < T.launch) { const a = p(t, T.vac + 0.05, T.launch - 0.03, E.io2); y = 580 + 90 * a; x += 5 * a * sin(t * 190); s = lerp(0.8, 1, p(t, T.vac, T.vac + 0.12, E.out3)); sy = lerp(1.25, 0.62, a); sx = lerp(0.9, 1.22, a); return { x, y, s, r, sx, sy }; }
    if (t < T.launch + 0.12) { const k = p(t, T.launch, T.launch + 0.12, E.in2); return { x, y: lerp(670, -420, k), s: 1, r: 0, sx: lerp(1.1, 0.5, k), sy: lerp(0.8, 2.6, k) }; }
    /* падение на место */
    const pv = L.pivot;
    if (t < T.lock) { const k = p(t, T.A + 0.03, T.lock, E.in3); return { x: lerp(1150, pv[0], k), y: lerp(-500, pv[1], k), s: lerp(2.6, 1, k), r: lerp(1.6, L.LOCK, k), sx: 1, sy: 1, hide: t < T.A + 0.03 }; }
    const d = t - T.lock, q = GA.ring(d, 5, 9); s = 1 + 0.22 * GA.decay(d, 13);
    return { x: pv[0], y: pv[1], s, r: L.LOCK, sx: 1 + 0.12 * q, sy: 1 - 0.12 * q };
  }
  function drawHero(c, t) {
    const h = hero(t); if (h.hide) return;
    if (h.pix) {
      if (t < 0.5) { const k = p(t, 0.12, 0.46); if (k <= 0) return; const q = floor(k * 9) / 9; c.save(); c.translate(h.x, h.y); c.scale(h.s, h.s); c.translate(-h.x, -h.y); pixShard(c, h.x, h.y, 1, C.green, k < 1 ? (i, j, n) => hash(n * 3.1) < q : null); c.fillStyle = C.greenHi; if (k < 1) SPR.forEach(([i, j], n) => { const e = hash(n * 3.1) - q; if (e > 0 && e < 0.16) c.fillRect(h.x + i * PX, h.y + j * PX - 24 * floor(e * 60), PX, PX); }); c.restore(); return; }
      if (t > T.w[1]) { const f = floor(t / 0.05) % 2; c.fillStyle = f ? C.white : C.lilac; c.fillRect(h.x - 12, h.y + 66, 24, f ? 60 : 36); }
      GA.glow(c, h.x, h.y, 300, C.green, 0.3); pixShard(c, round(h.x / 4) * 4, round(h.y / 4) * 4, h.s, C.green); return;
    }
    if (h.car) { c.beginPath(); c.ellipse(h.x, h.y + 82, 120, 20, 0, 0, 2 * PI); c.fillStyle = 'rgba(7,1,42,0.75)'; c.fill(); for (const s of [-1, 1]) { const f = 60 + 40 * hash(floor(t * 60) + s); c.beginPath(); GA.poly(c, [[h.x + s * 46 - 13, h.y + 62], [h.x + s * 46 + 13, h.y + 62], [h.x + s * 50, h.y + 62 + f]]); c.fillStyle = C.white; c.fill(); } }
    if (h.run) for (let i = 9; i > 0; i--) { const g = hero(max(T.w[3], t - i * 0.022)); L.drawShard(c, g.x - i * 32, g.y, g.s * (1 - i * 0.07), g.r, GA.rgba(C.green, 0.5 * (1 - i / 10))); }
    if (h.run || h.gps) { c.save(); c.translate(h.x, h.y); c.rotate(h.r); c.scale(h.s * h.sx, h.s * h.sy); c.beginPath(); GA.poly(c, L.shard); c.lineJoin = 'miter'; c.miterLimit = 3; c.lineWidth = h.gps ? 30 : 18; c.strokeStyle = h.gps ? C.white : C.indigo; c.stroke(); c.restore(); }
    if (h.car || h.fly) { c.save(); c.translate(h.x, h.y); c.rotate(h.r); c.scale(h.s * h.sx, h.s * h.sy); c.beginPath(); GA.poly(c, L.shard); c.lineJoin = 'miter'; c.miterLimit = 3; c.lineWidth = 18; c.strokeStyle = C.ink; c.stroke(); c.restore(); }
    if (h.fly) GA.glow(c, h.x, h.y, 520, C.green, 0.5);
    if (t > T.launch && t < T.lock) for (let i = 8; i > 0; i--) { const tt = t - i * 0.009, g = hero(tt); if (!g.hide && tt > T.launch) L.drawShard(c, g.x, g.y, g.s, g.r, GA.rgba(C.green, 0.16 * (1 - i / 9)), g.sx, g.sy); }
    L.drawShard(c, h.x, h.y, h.s, h.r, GA.mix(C.green, C.greenHi, t > T.lock ? GA.decay(t - T.lock, 6) : 0), h.sx, h.sy);
    if (h.car) { const a = L.shard; c.save(); c.translate(h.x, h.y); c.rotate(h.r); c.scale(h.s * h.sx, h.s * h.sy); c.beginPath(); GA.poly(c, [a[0], a[1], a[2]]); c.fillStyle = 'rgba(7,60,50,0.28)'; c.fill(); c.restore(); }
  }

  /* ---------- финал ---------- */
  function finale(c, t) {
    const [sx, sy, sr] = GA.shake(t, [[T.launch, 20], [T.G, 34], [T.A, 34], [T.lock, 46]], 9);
    const lit = p(t, T.lock, T.lock + 0.3), hit = GA.decay(t - T.G, 7) + GA.decay(t - T.A, 7) + 1.2 * GA.decay(t - T.lock, 6);
    GA.backdrop(c, 0.35 + 0.45 * lit + 0.4 * hit + 0.2 * p(t, T.launch, T.launch + 0.1));
    c.save(); let z = 1 + 0.09 * (GA.decay(t - T.G, 10) + GA.decay(t - T.A, 10)) + 0.13 * GA.decay(t - T.lock, 8) + 0.04 * p(t, T.lock, T.end);
    c.translate(960 + sx, 540 + sy); c.rotate(sr); c.scale(z, z); c.translate(-960, -540);
    GA.halo(c, t, T.lock);
    /* собирание энергии перед стартом */
    if (t < T.launch) {
      const k = p(t, T.vac, T.launch); GA.glow(c, HX, 620, 700 * (1 - 0.4 * k), C.green, 0.12 + 0.3 * k);
      for (let i = 0; i < 40; i++) { const a = hash(i) * 2 * PI, u = p(t, T.vac + hash(i + 9) * 0.22, T.vac + 0.18 + hash(i + 9) * 0.22, E.in2); if (u <= 0 || u >= 1) continue; const R = (300 + 420 * hash(i + 5)) * (1 - u); c.beginPath(); GA.diamond(c, HX + cos(a) * R, 640 + sin(a) * R, 9 * sin(PI * u) + 1); c.fillStyle = i % 3 ? C.green : C.white; c.fill(); }
      GA.ringDiamond(c, HX, 640, lerp(900, 130, E.in2(k)), 3 + 6 * k, GA.rgba(C.green, 0.8 * k * (1 - p(k, 0.94, 1))));
    }
    /* разрез */
    if (t > T.launch) {
      const d = t - T.launch, head = lerp(720, -300, p(d, 0, 0.12, E.in2)), a = 1 - p(t, T.lock, T.lock + 0.25), gw = 30 * L.S;
      const wd = d < 0.12 ? 16 : lerp(150, 14, p(d, 0.12, 0.36, E.out4)), g = c.createLinearGradient(HX - wd / 2, 0, HX + wd / 2, 0);
      if (a > 0) {
        GA.glow(c, HX, 540, 900, C.green, 0.4 * a * GA.decay(d, 3));
        g.addColorStop(0, C.green); g.addColorStop(0.3, C.white); g.addColorStop(0.7, C.white); g.addColorStop(1, C.green);
        c.fillStyle = g; c.globalAlpha = a; c.fillRect(HX - (wd * a) / 2, d < 0.12 ? head : -200, wd * a, 1500); c.globalAlpha = 1;
      }
      for (let i = 0; i < 46; i++) { const s = hash(i) < 0.5 ? -1 : 1, u = p(d, 0.1 + 0.05 * hash(i + 3), 0.55 + 0.35 * hash(i + 4)); if (u <= 0 || u >= 1) continue; c.beginPath(); GA.diamond(c, HX + s * (20 + 760 * hash(i + 6) * E.out3(u)), hash(i + 8) * 1080 - 60 * u, 13 * hash(i + 2) * (1 - u) + 1); c.fillStyle = i % 3 ? C.green : C.white; c.fill(); }
    }
    /* ударные волны — позади знака */
    for (const [h, edge] of [[T.G, L.G[0][0]], [T.A, L.A[0][0]]]) { const d = t - h; if (d > 0 && d < 0.9) { const e = E.out3(d / 0.9); GA.ringDiamond(c, edge, 446, 1500 * e, 150 * (1 - e) ** 1.3 + 0.01, GA.rgba(C.violet, 0.95 * (1 - d / 0.9))); } }
    if (t > T.lock) { const d = t - T.lock, e = E.out3(clamp(d / 1)); GA.ringDiamond(c, L.pivot[0], L.pivot[1], 1900 * e, 130 * (1 - e) + 0.01, GA.rgba(C.green, 0.85 * (1 - clamp(d)))); GA.ringDiamond(c, L.pivot[0], L.pivot[1], 1300 * e, 26 * (1 - e) + 0.01, GA.rgba(C.white, 0.7 * (1 - clamp(d)))); }
    /* половины влетают со сквошем */
    for (const [k, h, dir] of [['G', T.G, -1], ['A', T.A, 1]]) {
      const k0 = p(t, h - 0.17, h, E.in2); if (k0 <= 0) continue; const d = t - h;
      const edge = dir < 0 ? L.G[0][0] : L.A[0][0], my = 446, off = dir * 1500 * (1 - k0) + (d > 0 ? dir * 20 * GA.ring(d, 4.5, 10) : 0), sq = d > 0 ? 1 - 0.2 * GA.decay(d, 16) * cos(d * 26) : 1 + 0.35 * k0 * (k0 < 1 ? 1 : 0);
      const kick = k === 'G' ? -14 * GA.decay(t - T.A, 12) * (t > T.A ? 1 : 0) : 0;
      c.save(); c.translate(edge + off + kick, my); c.scale(sq, 1 + (1 - sq) * 0.5); c.translate(-edge, -my);
      L.fill(c, k, GA.mix(C.white, C.green, d > 0 ? min(1, 0.9 * GA.decay(d, 10) + (t > T.lock ? 0.8 * GA.decay(t - T.lock, 11) : 0)) : 0.25)); c.restore();
      GA.burst(c, d, { x: edge, y: 446, n: 40, v: 2600, size: 14, life: 0.9, a0: dir < 0 ? PI : 0, spread: 2.6, seed: k === 'G' ? 5 : 6, cols: [C.white, C.lilac, C.green] });
    }
    word(c, t);
    /* пасхалка: в конце осколок на миг снова становится 8-битным */
    const eg = t > T.bye && t < T.bye + 0.2;
    if (eg) { c.save(); c.translate(L.pivot[0], L.pivot[1]); c.beginPath(); const up = t > T.bye + 0.05 && t < T.bye + 0.15 ? -PX : 0; SPL.forEach(([i, j]) => c.rect(i * PX, j * PX + up, PX + 0.4, PX + 0.4)); c.fillStyle = C.greenHi; c.fill(); c.restore(); } else drawHero(c, t);
    if (t > T.lock) {
      const f = GA.decay(t - T.lock, 9); if (f > 0.02) GA.glow(c, L.pivot[0], L.pivot[1], 1000, C.green, 0.8 * f);
      GA.burst(c, t - T.lock, { x: L.pivot[0], y: L.pivot[1], n: 80, v: 3600, size: 17, life: 1.5, seed: 8, g: 60, cols: [C.green, C.green, C.greenHi, C.white] });
    }
    GA.shine(c, t, T.shine);
    c.restore();
  }
  function word(c, t) {   // буквы выстреливают из центра наружу
    const h = T.lock + 0.06; if (t < h) return; const cx = 966, H = 420;
    c.save(); const w = 540 * p(t, h, h + 0.34, E.out2); c.beginPath(); c.rect(cx - w, L.wordTop - 30, w * 2, L.wordBot - L.wordTop + 60); c.clip();
    L.word.forEach((l) => {
      const n = abs(l.cx - cx) / 450, k = p(t, h + 0.05 * n, h + 0.5 + 0.16 * n, E.outX), x = (cx - l.cx) * 0.3 * (1 - k), sc = lerp(0.7, 1, k);
      c.save(); c.translate(l.cx + x, L.base); c.scale(sc, 1); c.translate(-l.cx, -L.base); c.beginPath(); L.letter(c, l); c.fillStyle = GA.mix(C.green, C.white, p(t, h + 0.12 + 0.12 * n, h + 0.42 + 0.16 * n)); c.fill('evenodd'); c.restore();
    });
    c.restore();
  }

  function draw(c, t) {
    if (t >= T.vac) finale(c, t);
    else {
      let i = 0; while (i < 5 && t >= T.w[i + 1]) i++;
      const a = t - T.w[i], [sx, sy, sr] = GA.shake(t, T.w.slice(1).map((h) => [h, 20]).concat(i === 5 ? [[T.w[5], 6 + 50 * a]] : []), 9), z = 1.02 + (i ? 0.1 * GA.decay(a, 8) : 0);
      const paint = (n, u) => { c.save(); worlds[n](c, u); c.restore(); };
      c.save(); c.translate(HX + sx, HY + sy); c.rotate(sr); c.scale(z, z); c.translate(-HX, -HY);
      const R = 2300, k = i ? p(a, 0, 0.2, E.io2) : 1;
      if (k < 1) {   // новый мир раскрывается ромбом из героя
        paint(i - 1, a + (T.w[i] - T.w[i - 1]));
        const rr = R * k; GA.ringDiamond(c, HX, HY, rr + 60, 130 + 90 * k, C.green); GA.ringDiamond(c, HX, HY, rr + 8, 34, C.white);
        c.save(); c.beginPath(); GA.diamond(c, HX, HY, rr); c.clip(); paint(i, a); c.restore();
      } else paint(i, a);
      drawHero(c, t); c.restore();
    }
    /* схлопывание туннеля в тишину */
    if (t > T.vac - 0.1 && t < T.vac) { const k = p(t, T.vac - 0.1, T.vac, E.in2); c.beginPath(); c.rect(0, 0, 1920, 1080); const r = lerp(1700, 170, k); c.moveTo(960, 580 - r); c.lineTo(960 - r, 580); c.lineTo(960, 580 + r); c.lineTo(960 + r, 580); c.closePath(); c.fillStyle = C.deep; c.fill('evenodd'); }
    if (t < 1.35) { const a = 0.16 * (1 - p(t, 1.2, 1.35)); c.fillStyle = `rgba(0,0,0,${a})`; for (let y = 0; y < 1080; y += 6) c.fillRect(0, y, 1920, 2); }
    GA.fade(c, 1 - p(t, 0, 0.15)); GA.fade(c, p(t, 8.62, 9.08, E.io2));
  }
  GA.intros.push({
    id: 'variant2_player_one', title: 'Вариант 2 — PLAYER ONE', dur: T.end, draw,
    /* аркада — как на старом железе, почти без размытия */
    samples: (t) => (t < T.w[1] ? 2 : t < T.w[1] + 0.2 ? 8 : t < T.w[2] ? 4 : (t > T.launch && t < T.launch + 0.13) || (t > 5.85 && t < T.lock) ? 24 : t > T.shine && t < T.shine + 0.75 ? 10 : t > 7.2 ? 3 : 12),
  });
})(typeof globalThis !== 'undefined' ? globalThis : this);
