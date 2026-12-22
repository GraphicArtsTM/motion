// Векторная геометрия логотипа GraphicArts (снята с исходного логотипа).
// Координаты — пиксели исходника 1024×1024; [x, y, радиус скругления].
import * as THREE from 'three';

export const CX = 511.75, CY = 435.5, UNIT = 255;
export const BRAND = { bg: 0x120250, green: 0x3fe397, white: 0xffffff };

const MARK = {
  G: { o: [[497.5,180],[236.5,435.5],[497.5,690.5],[497.5,411.5],[392.5,411.5],[392.5,473.5],[435.5,473.5],[435.5,544.5],[334,435],[435.5,330],[435.5,348.5],[497.5,282.5]], h: [] },
  A: { o: [[573,294],[526,382.5],[526,690.5],[590.5,625.5],[590.5,473.5],[664.5,473.5],[649.5,489.5],[649.5,567.5],[780.5,435.5],[671,325]], h: [[[590,337.5],[660.5,411.5],[590,411.5]]] },
  S: { o: [[526,180],[526,348],[565.5,274.5],[647,301]], h: [] },
};

// Буквы размечены в удвоенных пикселях относительно точки (90, 725)
const W = [
  { o: [[232,41],[27,41,70],[27,221,70],[218,221],[234,206],[234,113],[134,113],[134,149],[184,149],[184,181.5],[80.5,181.5,34],[80.5,80,34],[232,80]], h: [] },
  { o: [[252.5,220.5],[252.5,81.5,34],[360,81.5,8],[362,119],[300,119,13],[300,220.5]], h: [] },
  { o: [[376.5,81.5],[514,81.5,48],[514,221,22],[362.5,221,42],[362.5,138.5,40],[468,138.5],[468,116.5,14],[376.5,116.5]], h: [[[407.5,166.5,11.5],[467.5,166.5],[467.5,190],[407.5,190,11.5]]] },
  { o: [[531,81.5,30],[691,81.5,48],[691,220.5,44],[577.5,220.5],[577.5,271.5],[531,271.5]], h: [[[577.5,119],[644.5,119,18],[644.5,182,18],[577.5,182]]] },
  { o: [[705,30.5],[751.5,30.5],[751.5,81.5],[857,81.5,44],[857,220.5],[810.5,220.5],[810.5,119.5,14],[751.5,119.5],[751.5,220.5],[705,220.5]], h: [] },
  { o: [[876.5,81.5],[923,81.5],[923,220.5],[876.5,220.5]], h: [], extra: [[876.5,34,10],[923,34,10],[923,70,10],[876.5,70,10]] },
  { o: [[1078.5,81.5,10],[938.5,81.5,46],[938.5,221,46],[1078.5,221,14],[1078.5,182.5],[986,182.5,17],[986,119,17],[1078.5,119]], h: [] },
  { o: [[1170,34.5],[1231,34.5],[1309,221],[1257,221],[1241,185.5],[1155.5,185.5],[1139.5,221],[1088,221]], h: [[[1198.8,80],[1226.5,146.5],[1171,146.5]]] },
  { o: [[1314.5,220.5],[1314.5,81.5,34],[1421,81.5,8],[1422,119],[1361.5,119,13],[1361.5,220.5]], h: [] },
  { o: [[1442.5,47.5],[1489.5,47.5],[1489.5,81.5],[1532.5,81.5],[1532.5,118.5],[1489.5,118.5],[1489.5,182.5,14],[1532,182.5],[1532,221],[1442.5,221,42],[1442.5,119],[1434.5,119],[1434.5,81.5],[1442.5,81.5]], h: [] },
  { o: [[1670.5,81.5,8],[1544,81.5,42],[1544,167,42],[1635.5,167,10.5],[1635.5,188.8,10.5],[1548,188.8],[1548,221],[1680.5,221,42],[1680.5,135,43],[1589.5,135,10.5],[1589.5,113.5,10.5],[1670.5,113.5]], h: [] },
].map(l => {
  const f = p => p.map(([x, y, r]) => [x / 2 + 90, y / 2 + 725, r ? r / 2 : 0]);
  return { o: f(l.o), h: l.h.map(f), extra: l.extra && f(l.extra) };
});

const toW = ([x, y]) => new THREE.Vector2((x - CX) / UNIT, (CY - y) / UNIT);

/** Многоугольник со скруглёнными углами → точки контура в мировых единицах */
function poly(pts, seg = 14) {
  const n = pts.length, out = [];
  for (let i = 0; i < n; i++) {
    const p = pts[i], a = pts[(i + n - 1) % n], b = pts[(i + 1) % n];
    const r = p[2] || 0, P = toW(p);
    if (!r) { out.push(P); continue; }
    const A = toW(a).sub(P), B = toW(b).sub(P);
    const u = A.clone().normalize(), v = B.clone().normalize();
    const half = Math.acos(THREE.MathUtils.clamp(u.dot(v), -1, 1)) / 2;
    const R = r / UNIT, d = R / Math.tan(half);
    const c = P.clone().add(u.clone().add(v).normalize().multiplyScalar(R / Math.sin(half)));
    const s = P.clone().addScaledVector(u, d).sub(c), e = P.clone().addScaledVector(v, d).sub(c);
    const a0 = Math.atan2(s.y, s.x); let da = Math.atan2(e.y, e.x) - a0;
    if (da > Math.PI) da -= 2 * Math.PI; if (da < -Math.PI) da += 2 * Math.PI;
    for (let k = 0; k <= seg; k++) { const t = a0 + da * k / seg; out.push(new THREE.Vector2(c.x + Math.cos(t) * R, c.y + Math.sin(t) * R)); }
  }
  return out;
}

function shapes(def) {
  const s = new THREE.Shape(poly(def.o));
  s.holes = def.h.map(h => new THREE.Path(poly(h)));
  const r = [s];
  if (def.extra) r.push(new THREE.Shape(poly(def.extra)));
  return r;
}

export const markShapes = { G: shapes(MARK.G), A: shapes(MARK.A), S: shapes(MARK.S) };
export const wordShapes = W.map(shapes);
export const wordBox = { x0: (90 + 27 / 2 - CX) / UNIT, x1: (90 + 1681 / 2 - CX) / UNIT, base: (CY - 725 - 110.5) / UNIT, top: (CY - 725 - 15) / UNIT, bottom: (CY - 725 - 136) / UNIT };
export const SHARD_C = new THREE.Vector3((561 - CX) / UNIT, (CY - 262) / UNIT, 0);

/** Экструзия с фаской; передняя грань в z=0, силуэт точно совпадает с логотипом */
export function extrude(shape, depth, bevel, segs = 3, center = null) {
  const g = new THREE.ExtrudeGeometry(shape, { depth: depth - 2 * bevel, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel, bevelSegments: segs, curveSegments: 1 });
  g.translate(0, 0, -depth + bevel);
  if (center) g.translate(-center.x, -center.y, 0);
  return g;
}

/** Маска: R — «G», G — «A», B — осколок (или слово целиком во всех каналах) */
export function maskTexture(kind, w, h, box) {
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  const c = cv.getContext('2d'); c.fillStyle = '#000'; c.fillRect(0, 0, w, h);
  c.globalCompositeOperation = 'lighter';
  const X = x => (x - box.x0) / (box.x1 - box.x0) * w, Y = y => (box.y1 - y) / (box.y1 - box.y0) * h;
  const draw = (shs, col) => {
    c.fillStyle = col; c.beginPath();
    for (const s of shs) for (const p of [s.getPoints(), ...s.holes.map(q => q.getPoints())]) {
      p.forEach((v, i) => i ? c.lineTo(X(v.x), Y(v.y)) : c.moveTo(X(v.x), Y(v.y))); c.closePath();
    }
    c.fill('evenodd');
  };
  if (kind === 'mark') { draw(markShapes.G, '#f00'); draw(markShapes.A, '#0f0'); draw(markShapes.S, '#00f'); }
  else wordShapes.forEach(s => draw(s, '#fff'));
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.NoColorSpace; t.generateMipmaps = false;
  t.minFilter = t.magFilter = THREE.LinearFilter; return t;
}

/** Точка внутри знака? Возвращает 'G' | 'A' | 'S' | null */
const inside = (p, pts) => { let r = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const a = pts[i], b = pts[j]; if ((a.y > p.y) !== (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) r = !r; } return r; };
export function pieceAt(x, y) {
  for (const k of ['G', 'A', 'S']) { const s = markShapes[k][0]; const p = { x, y }; if (inside(p, s.getPoints()) && !s.holes.some(h => inside(p, h.getPoints()))) return k; }
  return null;
}
