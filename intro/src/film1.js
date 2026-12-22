// ВАРИАНТ 1 — «MONOLITH». Один непрерывный кадр: летим за зелёным осколком внутри
// тёмного каньона, вылетаем наружу — и оказывается, что каньон и был логотипом.
import * as THREE from 'three';
import { clamp, lerp, prog, smooth, ease, hash, noise1 } from './core.js';
import { markShapes, wordShapes, extrude, SHARD_C } from './logo.js';
import { slab, gem, dome, streaks, additive, lightUniforms, GREEN } from './materials.js';

// Тайминг (совпадает с tools/sound.py)
export const T1 = { ignite: .30, launch: 1.40, exit: 3.60, hitG: 4.95, hitA: 5.30, hitS: 5.80, word: 6.15, end: 9.8 };
const L = 40, V3 = (x, y, z) => new THREE.Vector3(x, y, z);

const camZ = t => { const a = -L + .85, t0 = 1.52, D = T1.exit - t0; if (t < t0) return a; if (t < T1.exit) return a + (-a) * ((t - t0) / D) ** 1.6; const v = 1.6 * -a / D; const R = 5.6; return R * (1 - Math.exp(-v / R * (t - T1.exit))); };
const TIP = V3(-.153, .322, 0).add(V3(0, 0, 0)).normalize();
const qAxis = new THREE.Quaternion(), qRoll = new THREE.Quaternion();
const HOVER = V3(.62, 1.52, 1.9);

function shardPos(t) {
  if (t < T1.exit) {
    const lead = lerp(-.85, 2.1, ease.outC(prog(t, T1.launch, T1.launch + .75))), k = smooth(prog(t, T1.launch, 2.2));
    return V3(Math.sin(t * 5.1) * .09 * k, .02 + Math.sin(t * 3.3 + .6) * .16 * k + noise1(t * .8) * .01, camZ(t) + lead - smooth(prog(t, 1.18, T1.launch)) * .12 * (1 - k));
  }
  const p0 = shardPos(T1.exit - 1e-4), s = prog(t, T1.exit, 5.0);
  if (t < T1.hitS - .16) {
    const e = ease.outQ(s), a = p0, b = V3(-.3, .6, 6.2), c = V3(2.2, 2.6, 4.2), d = HOVER, m = 1 - e;
    const p = V3(0, 0, 0).addScaledVector(a, m ** 3).addScaledVector(b, 3 * m * m * e).addScaledVector(c, 3 * m * e * e).addScaledVector(d, e ** 3);
    const back = smooth(prog(t, T1.hitS - .42, T1.hitS - .16)); p.y += Math.sin(t * 5) * .02 + back * .22; p.z += back * .25; return p;
  }
  const a = shardPos(T1.hitS - .1601), k = ease.inC(prog(t, T1.hitS - .16, T1.hitS));
  return a.lerp(SHARD_C, k);
}
function shardQuat(t, q) {
  const d = shardPos(t + .012).sub(shardPos(t - .012)); if (d.lengthSq() < 1e-7 || t < T1.launch) d.set(0, 0, 1);
  const fly = new THREE.Quaternion(); d.normalize(); qAxis.setFromUnitVectors(TIP, d); qRoll.setFromAxisAngle(d, t * 2.2 + 7.5 * smooth(prog(t, T1.launch, 3.4))); fly.multiplyQuaternions(qRoll, qAxis);
  const idle = new THREE.Quaternion().setFromEuler(new THREE.Euler(.25 * Math.sin(t * 1.3), -.95 + t * .75, .12));
  q.copy(idle).slerp(fly, smooth(prog(t, T1.launch - .22, T1.launch + .12)));
  const face = new THREE.Quaternion().setFromAxisAngle(V3(0, 1, 0), (1 - ease.io(prog(t, 4.2, T1.hitS - .1))) * 5.5);
  return q.slerp(face, smooth(prog(t, 4.1, 4.8)));
}

export class Film {
  duration = T1.end;
  async init(E) {
    const s = this.scene = new THREE.Scene(); this.cam = new THREE.PerspectiveCamera(70, 16 / 9, .02, 400); const U = this.U = lightUniforms();
    this.dome = dome(U); s.add(this.dome);
    const mk = k => { const m = new THREE.Mesh(extrude(markShapes[k], .34, .022, 3), slab(U)); m.frustumCulled = false; m.material.uniforms.uHalf.value = .17; s.add(m); return m; };
    this.G = mk('G'); this.A = mk('A');
    this.S = new THREE.Mesh(extrude(markShapes.S, .2, .035, 2, SHARD_C), gem(U)); this.S.geometry.translate(0, 0, 0); s.add(this.S);
    // буквы
    this.word = wordShapes.map((sh, i) => {
      const g = extrude(sh, .10, .007, 2); g.computeBoundingBox(); const cx = (g.boundingBox.min.x + g.boundingBox.max.x) / 2, cy = -1.37; g.translate(-cx, -cy, 0);
      const m = new THREE.Mesh(g, slab(U)); m.userData = { cx, cy, i }; m.material.uniforms.uWhite.value = 1; m.material.uniforms.uHalf.value = .05; s.add(m); return m;
    });
    // шлейф осколка
    const K = this.K = 72, tg = new THREE.BufferGeometry(); this.tp = new Float32Array((K + 1) * 6); const tu = new Float32Array((K + 1) * 4), idx = [];
    for (let i = 0; i <= K; i++) { tu.set([-1, i / K, 1, i / K], i * 4); if (i < K) idx.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2); }
    tg.setAttribute('position', new THREE.BufferAttribute(this.tp, 3)); tg.setAttribute('uv', new THREE.BufferAttribute(tu, 2)); tg.setIndex(idx);
    this.trail = new THREE.Mesh(tg, new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { uG: { value: 1 }, uC: { value: GREEN } }, vertexShader: `out vec2 q; void main(){ q=uv; gl_Position=projectionMatrix*viewMatrix*vec4(position,1.); }`, fragmentShader: `precision highp float; in vec2 q; out vec4 o; uniform float uG; uniform vec3 uC; void main(){ float a=pow(1.-q.y,2.2), c=exp(-q.x*q.x*30.), w=exp(-q.x*q.x*4.)*(1.-q.x*q.x); o=vec4((uC*w*1.1+vec3(.75,1.,.88)*c*2.4)*a*uG,1.); }` }));
    this.trail.frustumCulled = false; this.trail.renderOrder = 12; s.add(this.trail);
    // пыль в каньоне
    const rnd = (i, k) => hash(i * 1.37 + k * 91.7);
    this.dust = streaks(1400, `vec3 pos(float t){ return p0+vec3(sin(t*.7+p0.z)*.02,sin(t*.5+p0.x*9.)*.02,0.); } float size(){ return .5+r*1.5; }`, {}, `uniform vec3 uS; vec4 color(float t){ float d=length(p0-uS); return vec4(mix(vec3(.5,.55,1.),vec3(.35,1.,.7),exp(-d*.5)), (.10+2.5*exp(-d*.9))*(.4+r)); }`,
      { p0: [3, i => [(rnd(i, 1) - .5) * .7, (rnd(i, 2) - .5) * 1.7, -L - 1 + rnd(i, 3) * (L + 1)]], r: [1, i => [rnd(i, 4)]] });
    this.dust.material.uniforms.uS = U.uL; this.dust.material.uniforms.uTrail.value = 0; this.dust.material.uniforms.uW.value = .0022; s.add(this.dust);
    // искры трёх ударов
    const spark = (n, org, seed, spread, green) => {
      const m = streaks(n, `vec3 pos(float t){ t=max(t,0.); float k=2.2+r*2.; vec3 p=o0+v*(1.-exp(-k*t))/k; p.y-=1.6*t*t*(.35+r); return p; } float size(){ return .35+r*r*1.5; }`, {}, `vec4 color(float t){ float life=.45+r*1.3; float a=t<=0.?0.:pow(max(0.,1.-t/life),1.5); vec3 hot=vec3(1.3,1.35,1.4); return vec4(mix(hot,${green ? 'GREEN*1.5' : 'vec3(.6,.55,1.6)'},smoothstep(0.,.45,t/life)),a*(1.+3.*exp(-t*12.))*2.2); }`,
        { o0: [3, i => org(rnd(i, seed))], v: [3, i => { const a = rnd(i, seed + 1) * 6.283, z = rnd(i, seed + 2) * 1.5 - .35, sp = spread * (.25 + rnd(i, seed + 3) ** 2 * 1.6); return [Math.cos(a) * sp, Math.sin(a) * sp, z * sp * .8]; }], r: [1, i => [rnd(i, seed + 4)]] });
      m.material.uniforms.uTrail.value = .028; m.material.uniforms.uW.value = .0021; s.add(m); return m;
    };
    this.sp = [spark(220, u => [-.056, lerp(-1, .1, u), 0], 11, 4.2, false), spark(260, u => [.056, lerp(-1, .2, u), 0], 23, 4.6, false), spark(1100, u => [.056 + u * .3, .98 - u * .5, .02], 37, 9.5, true)];
    // ударная волна и свет из щели
    this.ring = additive(`uniform float uR,uA; void main(){ float d=length(vq), a=atan(vq.y,vq.x); float n=fbm(vec3(cos(a)*3.,sin(a)*3.,uR*2.)); float w=.02+uR*.05; float r=exp(-pow((d-uR+(n-.5)*.03)/w,2.))+.35*exp(-pow(max(uR-d,0.)/(uR*.35+.02),1.))*step(d,uR); o=vec4((mix(vec3(.5,.45,1.6),GREEN*1.6,.45))*r*uA*(.5+n)*smoothstep(1.,.8,d),1.); }`, { uR: { value: 0 }, uA: { value: 0 } }); this.ring.scale.setScalar(9); this.ring.position.set(.05, .4, -.45); s.add(this.ring);
    this.slit = additive(`uniform float uA; uniform vec3 uC; void main(){ float w=exp(-pow(vq.x*13.,2.))*1.5+exp(-abs(vq.x)*9.)*.22*(1.-abs(vq.x)); float y=smoothstep(1.,.35,abs(vq.y)); o=vec4(uC*w*y*uA,1.); }`, { uA: { value: 0 }, uC: { value: new THREE.Vector3(1, 1.1, 1.5) } }, new THREE.PlaneGeometry(1, 3.4)); this.slit.position.set(0, -.05, -.36); s.add(this.slit);
  }
  pose(t) {
    // блоки: раздвинуты в каньоне → отъезжают → удар
    const gap = .30, slam = (hit, d) => { if (t < hit) { const back = smooth(prog(t, 4.3, hit - .17)) * d, k = ease.inC(prog(t, hit - .17, hit)); return (gap + back) * (1 - k); } const q = t - hit; return -.012 * Math.exp(-q * 14) * Math.cos(q * 60); };
    return { g: slam(T1.hitG, .16), a: slam(T1.hitA, .30) };
  }
  shake(t) { let a = 0; for (const [h, k, d] of [[T1.launch, .010, 6], [T1.hitG, .045, 9], [T1.hitA, .055, 9], [T1.hitS, .13, 5.5]]) if (t > h) a += k * Math.exp(-(t - h) * d); return a + .004 * smooth(prog(t, 2, 3.4)) * (t < 3.9); }
  update(t) {
    const U = this.U, { hitG, hitA, hitS } = T1, sp = shardPos(t), { g, a } = this.pose(t), cam = this.cam;
    this.G.position.x = -g; this.A.position.x = a;
    const len = L * (1 - ease.io(prog(t, 4.18, 4.80))), det = 1 - smooth(prog(t, 4.35, 4.8)), post = t - hitS;
    const wave = post > 0 ? .1 + ease.outQ(prog(post, 0, .55)) * 2.6 : -1, flat = smooth(prog(post, .35, 1.3)) * .86;
    for (const m of [this.G, this.A]) { const u = m.material.uniforms; u.uLen.value = len; u.uDetail.value = det; u.uGate.value = t < 3.6 ? smooth(prog(t, T1.launch - .1, T1.launch + .5)) : 1; u.uWaveR.value = wave; u.uWaveC.value.set(.1, .6, 0); u.uFlat.value = flat;  u.uWhite.value = post > .6 ? 1 : 0; if (post > .6) u.uWaveR.value = -1; }
    this.G.material.uniforms.uHeat.value = t > hitG ? .10 * Math.exp(-(t - hitG) * 7) : 0; this.A.material.uniforms.uHeat.value = t > hitA ? .12 * Math.exp(-(t - hitA) * 7) : 0;
    // осколок
    this.S.position.copy(sp); if (post < 0) shardQuat(t, this.S.quaternion); else { this.S.quaternion.identity(); this.S.position.z += .10 * Math.exp(-post * 9) * Math.sin(post * 40) * .3; }
    const lit = smooth(prog(t, T1.ignite, T1.ignite + .25)) * (1 + .5 * Math.exp(-(t - T1.ignite) * 5)), chg = smooth(prog(t, 5.05, hitS - .1)) * (post < 0);
    const su = this.S.material.uniforms; su.uGlow.value = lit * (post < 0 ? lerp(.16, .5, smooth(prog(t, T1.launch, 2))) + chg * 1.2 : .6 + 1.6 * Math.exp(-post * 4)); su.uEnvMul.value = t < 3.6 ? .8 / Math.max(U.uEnv.value, .02) * lit : 1; su.uFlat.value = flat / .86; su.uHot.value = post > 0 ? 1.4 * Math.exp(-post * 7) : chg * .15;
    this.S.scale.setScalar(t < 3.9 ? .55 : lerp(.55, 1, ease.io(prog(t, 3.9, 4.9))));
    U.uL.value.copy(sp); if (post > 0) U.uL.value.z += .25;
    const beat = 1 + .12 * Math.sin(t * 40) * smooth(prog(t, 5.25, 5.55));
    U.uLI.value = lit * (t < 3.6 ? lerp(.16, .85, smooth(prog(t, T1.launch, 2))) : lerp(.85, 1.7, prog(t, 3.6, 4.3)) * (1 + chg * .7) * beat) * (post > 0 ? 1.1 * Math.exp(-post * 5) : 1);
    U.uFog.value = t < 3 ? lerp(.014, .10, smooth(prog(t, T1.launch, 2))) : lerp(.10, .016 * (1 - smooth(prog(post, .2, 1.3))), smooth(prog(t, 3.55, 4.1))); U.uEnv.value = t < 3.6 ? lerp(.03, .34, smooth(prog(t, .7, 2.4))) : lerp(.34, lerp(.95, 1, smooth(prog(post, 0, .3))), smooth(prog(t, 3.6, 4.2))); U.uRim.value = lerp(1.6, .5, smooth(prog(post, 0, .5)));
    U.uSweep.value = t < 3.6 ? -1.6 + Math.sin(t * 2.1) * .5 : t < hitS ? lerp(-1.0, .35, prog(t, 4.1, 5.8)) : lerp(-1.25, 1.25, prog(t, 7.3, 8.3));
    // шлейф
    const dt = t < 3.6 ? .22 / this.K : .34 / this.K, cp = cam.position, W = (t < 3.6 ? .035 : .06) * (post > 0 ? Math.exp(-post * 12) : 1);
    let prev = sp.clone();
    for (let i = 0; i <= this.K; i++) { const p = shardPos(Math.max(T1.launch - .05, Math.min(t, hitS) - i * dt * (post > 0 ? 1 - prog(post, 0, .2) : 1))), d = shardPos(Math.min(t, hitS) - i * dt - .004).sub(p); if (d.lengthSq() < 1e-9) d.set(0, 0, -1); const n = d.cross(p.clone().sub(cp)).normalize().multiplyScalar(W * (1 - i / this.K * .7)); this.tp.set([p.x - n.x, p.y - n.y, p.z - n.z, p.x + n.x, p.y + n.y, p.z + n.z], i * 6); prev = p; }
    this.trail.geometry.attributes.position.needsUpdate = true; this.trail.material.uniforms.uG.value = smooth(prog(t, T1.launch, T1.launch + .15)) * (post > 0 ? Math.exp(-post * 10) : 1);
    // камера
    const sh = this.shake(t), n = k => noise1(t * 19 + k * 57) * sh, cz = camZ(t), e = ease.io5(prog(t, 3.42, 4.12));
    const yaw = Math.PI * ease.io5(prog(t, 1.36, 1.82)) + Math.PI * e;
    const inA = smooth(prog(t, .1, 1.45));
    let x = lerp(.17, .12, inA), y = lerp(-.10, .07, inA), roll = lerp(-.12, .10, inA);
    const fl = smooth(prog(t, 1.5, 2.1)); x = lerp(x, Math.sin(t * 2.4) * .07, fl); y = lerp(y, -.16 + Math.sin(t * 1.7) * .08, fl); roll = lerp(roll, Math.sin(t * 2.6 + .5) * .55, fl);
    const out = ease.io(prog(t, 3.5, 4.2)); x = lerp(x, lerp(-1.75, 0, ease.io(prog(t, 4.0, 5.55))), out); y = lerp(y, lerp(1.1, 0, ease.io(prog(t, 4.0, 5.5))), out); roll *= 1 - out; roll += Math.sin(out * Math.PI) * .28;
    const word = ease.io(prog(t, 5.98, 6.8)), push = prog(t, 5.85, T1.end);
    let z = cz + (post > 0 ? .35 * (1 - Math.exp(-post * 6)) : -.35 * chg) - 2.35 * smooth(prog(t, 3.7, 4.2)) * (1 - ease.io(prog(t, 4.35, 5.2))) + word * 1.55 - push * .35;
    y = lerp(y, -.335, word);
    cam.fov = t < 1.36 ? 33 : t < 3.6 ? lerp(33, 88, ease.io(prog(t, 1.36, 1.9))) + 8 * prog(t, 2.6, 3.5) : t < 4.2 ? lerp(96, 47, ease.io(prog(t, 3.55, 4.2))) : lerp(47, 30, ease.io(prog(t, 4.35, 5.2)));
    cam.position.set(x + n(1), y + n(2), z + n(3) * .4);
    const tgt = t < 1.4 ? sp : V3(0, t < 5.6 ? 0 : y, 0);
    // взгляд: рыскание вокруг вертикали + доводка на цель
    const dir = V3(-Math.sin(yaw), 0, -Math.cos(yaw)); if (t < 1.82) { const w = 1 - smooth(prog(t, 1.3, 1.5)); dir.lerp(sp.clone().sub(cam.position).normalize(), w); } if (t > 3.6) { const w = smooth(prog(t, 3.85, 4.12)); dir.lerp(tgt.clone().sub(cam.position).normalize(), w); }
    cam.up.set(0, 1, 0); cam.lookAt(cam.position.clone().add(dir)); cam.rotateZ(roll + n(4) * .5);
    // частицы и свет
    this.dust.visible = t < 4.4; this.dust.material.uniforms.uT.value = t; this.dust.material.uniforms.uGain.value = lit;
    [hitG, hitA, hitS].forEach((h, i) => { this.sp[i].visible = t > h && t < h + 2.2; this.sp[i].material.uniforms.uT.value = t - h; });
    this.ring.visible = post > 0 && post < 1.2; this.ring.material.uniforms.uR.value = ease.outC(prog(post, 0, 1.1)) * .95; this.ring.material.uniforms.uA.value = .7 * (1 - prog(post, 0, .95)) ** 2;
    const fl1 = t > hitG ? Math.exp(-(t - hitG) * 12) : 0, fl2 = t > hitA ? Math.exp(-(t - hitA) * 12) : 0, fl3 = post > 0 ? Math.exp(-post * 6) : 0;
    this.slit.visible = t > 4.9; this.slit.material.uniforms.uA.value = fl1 * .9 + fl2 * 1.2 + fl3 * .9 + 0;
    const du = this.dome.material.uniforms; du.uTime.value = t; du.uBg.value = smooth(prog(post, 0, .5)); du.uHalo.value = fl3 * 1.0 + .16 * smooth(prog(post, .1, 1)); du.uHaze.value = t < 3.6 ? .2 : 1;
    // слово: буквы влетают из-за камеры
    for (const m of this.word) {
      const { cx, cy, i } = m.userData, st = T1.word + Math.abs(i - 5) * .045 + (i > 5 ? .02 : 0), q = prog(t, st, st + .55), k = ease.outE(q), u = m.material.uniforms; m.visible = q > 0;
      m.position.set(cx * lerp(1.5, 1, k), lerp(cy - .25, cy, k), lerp(5.2, 0, k)); m.rotation.set(lerp(-.9, 0, k), lerp((i - 5) * .12, 0, k), 0); u.uFlat.value = lerp(0, .86, smooth(prog(t, st + .3, st + 1))); const ht = Math.exp(-Math.max(0, t - st - .12) * 6); u.uHeat.value = ht * 1.4; u.uHeatCol.value.setRGB(.45, 1.2, .8);
    }
    this.scr = V3(.02, 0, -.3).project(cam); this.scr2 = sp.clone().project(cam);
    return { chg, fl1, fl2, fl3, post };
  }
  render(E, target, t, j) { this.update(t); E.scene(this.scene, this.cam, target, j, t < 1.7 ? { r: .010 * (1 - smooth(prog(t, 1.35, 1.6))), focus: Math.max(.3, this.cam.position.distanceTo(this.S.position)) } : null); }
  post(t) {
    const s = this.update(t), p = s.post, on = this.scr.z < 1 && t > 4, vac = 1 - .45 * smooth(prog(t, 5.47, 5.62)) * (p < 0);
    return {
      bloom: lerp(.55, .22, smooth(prog(p, .5, 1.6))), streak: t < 3.6 ? .5 : .28 + s.fl3 * .35 - .2 * smooth(prog(p, .5, 1.5)), streakCol: new THREE.Color(.45, .85, 1), ca: .010 * (1 - smooth(prog(p, .3, 1.2))) + .02 * s.fl3 + .006 * smooth(prog(t, 2.2, 3.4)) * (t < 4) + .0012, vig: lerp(.75, .24, smooth(prog(p, 0, .8))), grain: lerp(.05, .014, smooth(prog(p, .2, 1.2))),
      ray: on ? (.25 * s.fl1 + .35 * s.fl2 + .5 * s.fl3 + .10 * smooth(prog(p, .1, 1))) : 0, rayC: new THREE.Vector2(this.scr.x * .5 + .5, this.scr.y * .5 + .5), rayCol: new THREE.Color(.75, 1, 1.1),
      flash: new THREE.Color(.9, 1, 1).multiplyScalar(p > 0 ? .5 * Math.exp(-p * 28) : 0), expo: vac, distort: .05 * smooth(prog(t, 1.9, 3)) * (1 - smooth(prog(t, 3.6, 4.2))),
      shock: p > 0 && p < .7 ? .035 * (1 - p / .7) : 0, shockR: p * 1.9, shockC: new THREE.Vector2(.5, .55),
      fade: smooth(prog(t, 0, .25)) * (1 - smooth(prog(t, T1.end - .55, T1.end - .08))),
    };
  }
}
