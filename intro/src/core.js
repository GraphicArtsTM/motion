// Движок офлайн-рендера: каждый кадр собирается из N субкадров со смещением
// времени, пикселя и линзы — отсюда честные motion blur, глубина резкости и сглаживание.
import * as THREE from 'three';

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const lerp = (a, b, t) => a + (b - a) * t;
export const prog = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = x => { x = clamp(x); return x * x * (3 - 2 * x); };
export const ease = {
  inQ: x => x * x, outQ: x => 1 - (1 - x) ** 2, inC: x => x ** 3, outC: x => 1 - (1 - x) ** 3,
  in5: x => x ** 5, out5: x => 1 - (1 - x) ** 5, outE: x => x >= 1 ? 1 : 1 - 2 ** (-10 * x), inE: x => x <= 0 ? 0 : 2 ** (10 * x - 10),
  io: x => x < .5 ? 4 * x ** 3 : 1 - (-2 * x + 2) ** 3 / 2, io5: x => x < .5 ? 16 * x ** 5 : 1 - (-2 * x + 2) ** 5 / 2,
  outBack: (x, s = 1.7) => 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2,
};
export const hash = n => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
export const noise1 = x => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return lerp(hash(i), hash(i + 1), u) * 2 - 1; };
export const lin = hex => new THREE.Color(hex);          // sRGB → линейное пространство

const VS = `out vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy,0.,1.); }`;
export function pass(fs, uniforms, extra = {}) {
  return new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: VS, fragmentShader: `precision highp float; in vec2 vUv; out vec4 o;\n${fs}`, uniforms, depthTest: false, depthWrite: false, ...extra });
}
const halton = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };

export class Engine {
  constructor(canvas, w, h, samples) {
    this.w = w; this.h = h; this.samples = samples; this.aspect = w / h;
    const r = this.r = new THREE.WebGLRenderer({ canvas, antialias: false, preserveDrawingBuffer: true, powerPreference: 'high-performance', alpha: false });
    r.setPixelRatio(1); r.setSize(w, h, false); r.autoClear = false;
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    const F = THREE.FloatType, H = THREE.HalfFloatType;
    const rt = (w, h, type, depth = false, filter = THREE.LinearFilter) => new THREE.WebGLRenderTarget(Math.max(1, w | 0), Math.max(1, h | 0), { type, depthBuffer: depth, minFilter: filter, magFilter: filter, generateMipmaps: false });
    this.rt = rt;
    this.sceneRT = rt(w, h, H, true, THREE.NearestFilter);
    this.acc = [rt(w, h, F, false, THREE.NearestFilter), rt(w, h, F, false, THREE.NearestFilter)];
    this.full = rt(w, h, H);
    this.mips = []; let mw = w / 2, mh = h / 2;
    const levels = Math.max(4, Math.round(Math.log2(h / 9)));
    for (let i = 0; i < levels; i++) { this.mips.push([rt(mw, mh, H), rt(mw, mh, H)]); mw /= 2; mh /= 2; }
    this.streakRT = [rt(w / 8, h / 4, H), rt(w / 8, h / 4, H)];
    this.quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); this.quad.frustumCulled = false;
    this.qs = new THREE.Scene(); this.qs.add(this.quad); this.qc = new THREE.Camera();
    const T = () => ({ value: null });
    this.mAcc = pass(`uniform sampler2D a,b; uniform float k; void main(){ vec3 c=texelFetch(b,ivec2(gl_FragCoord.xy),0).rgb; c=min(max(c,vec3(0.)),vec3(60.)); o=vec4(texelFetch(a,ivec2(gl_FragCoord.xy),0).rgb+c*k,1.); }`, { a: T(), b: T(), k: { value: 1 } });
    this.mCopy = pass(`uniform sampler2D a; void main(){ o=texture(a,vUv);} `, { a: T() });
    this.mDown = pass(`uniform sampler2D a; uniform vec2 px; uniform float first;
      vec3 s(vec2 d){ vec3 c=texture(a,vUv+d*px).rgb; if(first>.5){ float l=max(c.r,max(c.g,c.b)); c*=smoothstep(.75,2.2,l); c/=1.+l*.06; } return c; }
      void main(){ vec3 c=s(vec2(0))*.125; c+=(s(vec2(-1,-1))+s(vec2(1,-1))+s(vec2(-1,1))+s(vec2(1,1)))*.125;
        c+=(s(vec2(-2,-2))+s(vec2(2,-2))+s(vec2(-2,2))+s(vec2(2,2)))*.03125; c+=(s(vec2(0,-2))+s(vec2(0,2))+s(vec2(-2,0))+s(vec2(2,0)))*.0625; o=vec4(c,1.);} `, { a: T(), px: { value: new THREE.Vector2() }, first: { value: 0 } });
    this.mUp = pass(`uniform sampler2D a,b; uniform vec2 px; uniform float k;
      void main(){ vec3 c=vec3(0.); for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++) c+=texture(b,vUv+vec2(x,y)*px).rgb*float((2-abs(x))*(2-abs(y)));
        o=vec4(texture(a,vUv).rgb+c/16.*k,1.);} `, { a: T(), b: T(), px: { value: new THREE.Vector2() }, k: { value: 1 } });
    this.mStreak = pass(`uniform sampler2D a; uniform float px; void main(){ vec3 c=vec3(0.); float w=0.; for(int i=-12;i<=12;i++){ float g=exp(-float(i*i)/50.); c+=texture(a,vUv+vec2(float(i)*px,0.)).rgb*g; w+=g;} o=vec4(c/w,1.);} `, { a: T(), px: { value: 0 } });
    this.mFinal = pass(`
      uniform sampler2D img, bloom, streak, glow; uniform vec2 res, rayC; uniform vec3 rayCol, streakCol, flash;
      uniform float kBloom,kStreak,kCA,kVig,kGrain,kRay,expo,fade,seed,distort,shock,shockR; uniform vec2 shockC;
      float h12(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
      vec3 shoulder(vec3 x){ const float a=.82; vec3 y=(x-a)/(1.-a); return mix(x, a+(1.-a)*(1.-exp(-y)), step(a,x)); }
      vec3 tone(vec3 c){ float l=max(c.r,max(c.g,c.b)); float d=smoothstep(1.,7.,l); c=mix(c, vec3(l), d*.75); return shoulder(c); }
      void main(){
        vec2 uv=vUv, asp=vec2(res.x/res.y,1.), p=(uv-.5)*asp;
        if(shock>0.){ vec2 q=(uv-shockC)*asp; float d=length(q); float w=exp(-pow((d-shockR)/.05,2.)); uv-=q/max(d,1e-3)*w*shock/asp; }
        uv=.5+(uv-.5)*(1.+distort*dot(p,p));
        vec2 d=(uv-.5)*kCA*(0.25+dot(p,p));
        vec3 c;
        if(kCA>0.){ c=vec3(0.); vec3 w=vec3(0.); for(int i=0;i<9;i++){ float t=float(i)/8.; vec3 m=vec3(smoothstep(.6,.0,t),1.-abs(t-.5)*2.,smoothstep(.4,1.,t))+.001; c+=texture(img,uv+d*(t-.5)*2.).rgb*m; w+=m; } c/=w; }
        else c=texture(img,uv).rgb;
        c+=texture(bloom,uv).rgb*kBloom;
        c+=texture(streak,uv).rgb*kStreak*streakCol;
        if(kRay>0.){ vec3 r=vec3(0.); float j=h12(gl_FragCoord.xy+seed*17.); vec2 dl=(rayC-uv); float dec=1.; for(int i=0;i<40;i++){ vec2 q=uv+dl*(float(i)+j)/40.*.92; r+=texture(glow,q).rgb*dec; dec*=.965; } c+=r/40.*kRay*rayCol; }
        c*=expo; c+=flash; c*=1.-kVig*smoothstep(.25,1.15,length(p*vec2(.86,1.)));
        c=tone(max(c,0.)); c*=fade;
        c=mix(c*12.92,1.055*pow(max(c,vec3(1e-6)),vec3(1./2.4))-.055,step(.0031308,c));
        float n=h12(gl_FragCoord.xy+vec2(seed*91.7,seed*37.3))+h12(gl_FragCoord.yx+vec2(seed*13.1,seed*71.9))-1.;
        float l=dot(c,vec3(.3,.59,.11)); c+=n*(kGrain*(1.-l*.8)*step(.001,fade)+.5/255.);
        o=vec4(clamp(c,0.,1.),1.); }`, {
      img: T(), bloom: T(), streak: T(), glow: T(), res: { value: new THREE.Vector2(w, h) }, rayC: { value: new THREE.Vector2(.5, .5) }, rayCol: { value: new THREE.Color(1, 1, 1) }, streakCol: { value: new THREE.Color(1, 1, 1) }, flash: { value: new THREE.Color(0, 0, 0) },
      kBloom: { value: 0 }, kStreak: { value: 0 }, kCA: { value: 0 }, kVig: { value: 0 }, kGrain: { value: 0 }, kRay: { value: 0 }, expo: { value: 1 }, fade: { value: 1 }, seed: { value: 0 }, distort: { value: 0 }, shock: { value: 0 }, shockR: { value: 0 }, shockC: { value: new THREE.Vector2(.5, .5) } });
  }
  blit(mat, target) { this.quad.material = mat; this.r.setRenderTarget(target); this.r.render(this.qs, this.qc); }
  /** Рендер 3D-сцены со сдвигом пикселя (сглаживание) и точки на линзе (глубина резкости) */
  scene(scene, cam, target, j, dof = null) {
    const r = this.r;
    cam.aspect = target.width / target.height; cam.clearViewOffset(); cam.updateProjectionMatrix();
    if (j) { cam.projectionMatrix.elements[8] += (j.x * 2) / target.width; cam.projectionMatrix.elements[9] += (j.y * 2) / target.height; }
    cam.updateMatrixWorld(true);
    if (dof && dof.r > 0 && j) {
      const a = j.lu * Math.PI * 2, q = Math.sqrt(j.lv) * dof.r, ox = Math.cos(a) * q, oy = Math.sin(a) * q;
      cam.projectionMatrix.elements[8] -= ox / dof.focus * cam.projectionMatrix.elements[0];
      cam.projectionMatrix.elements[9] -= oy / dof.focus * cam.projectionMatrix.elements[5];
      cam.matrixWorld.multiply(new THREE.Matrix4().makeTranslation(ox, oy, 0));
      cam.matrixWorldInverse.copy(cam.matrixWorld).invert(); cam.matrixWorldAutoUpdate = false;
    }
    cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
    r.setRenderTarget(target); r.setClearColor(0, 1); r.clear(); r.render(scene, cam); cam.matrixWorldAutoUpdate = true;
  }
  frame(film, f, fps) {
    const r = this.r, N = this.samples, T = f / fps;
    let A = 0; r.setRenderTarget(this.acc[0]); r.setClearColor(0, 1); r.clear();
    const o1 = hash(f * 3.1), o2 = hash(f * 7.7), o3 = hash(f * 5.3);
    for (let s = 0; s < N; s++) {
      const g = x => (x < .5 ? Math.sqrt(2 * x) - 1 : 1 - Math.sqrt(2 - 2 * x)) * .95;     // треугольный фильтр пикселя
      const j = { x: g(halton(s + 1, 2)), y: g(halton(s + 1, 3)), lu: (halton(s + 1, 5) + o1) % 1, lv: (halton(s + 1, 7) + o2) % 1, i: s, n: N };
      film.render(this, this.sceneRT, T + (s + o3) / N * .5 / fps, j, T);
      this.mAcc.uniforms.a.value = this.acc[A].texture; this.mAcc.uniforms.b.value = this.sceneRT.texture; this.mAcc.uniforms.k.value = 1 / N;
      this.blit(this.mAcc, this.acc[1 - A]); A = 1 - A;
    }
    this.mCopy.uniforms.a.value = this.acc[A].texture; this.blit(this.mCopy, this.full);
    // bloom
    let src = this.full;
    this.mips.forEach(([d], i) => { const u = this.mDown.uniforms; u.a.value = src.texture; u.px.value.set(1 / src.width, 1 / src.height); u.first.value = i ? 0 : 1; this.blit(this.mDown, d); src = d; });
    for (let i = this.mips.length - 2; i >= 0; i--) {
      const lo = i === this.mips.length - 2 ? this.mips[i + 1][0] : this.mips[i + 1][1], u = this.mUp.uniforms;
      u.a.value = this.mips[i][0].texture; u.b.value = lo.texture; u.px.value.set(1 / lo.width, 1 / lo.height); u.k.value = 1.0; this.blit(this.mUp, this.mips[i][1]);
    }
    // анаморфный блик
    this.mStreak.uniforms.a.value = this.mips[1][0].texture; this.mStreak.uniforms.px.value = .004; this.blit(this.mStreak, this.streakRT[0]);
    this.mStreak.uniforms.a.value = this.streakRT[0].texture; this.mStreak.uniforms.px.value = .016; this.blit(this.mStreak, this.streakRT[1]);
    this.mStreak.uniforms.a.value = this.streakRT[1].texture; this.mStreak.uniforms.px.value = .03; this.blit(this.mStreak, this.streakRT[0]);
    const P = film.post(T), u = this.mFinal.uniforms;
    u.img.value = this.full.texture; u.bloom.value = this.mips[0][1].texture; u.streak.value = this.streakRT[0].texture; u.glow.value = this.mips[1][1].texture;
    const n = (k, d) => P[k] === undefined ? d : P[k];
    u.kBloom.value = n('bloom', .1) / 3; u.kStreak.value = n('streak', 0); u.kCA.value = n('ca', 0); u.kVig.value = n('vig', .3); u.kGrain.value = n('grain', .02);
    u.kRay.value = n('ray', 0); u.expo.value = n('expo', 1); u.fade.value = n('fade', 1); u.distort.value = n('distort', 0); u.seed.value = f % 997;
    u.shock.value = n('shock', 0); u.shockR.value = n('shockR', 0); if (P.shockC) u.shockC.value.copy(P.shockC);
    if (P.rayC) u.rayC.value.copy(P.rayC); if (P.rayCol) u.rayCol.value.copy(P.rayCol); if (P.streakCol) u.streakCol.value.copy(P.streakCol);
    u.flash.value.setRGB(0, 0, 0); if (P.flash) u.flash.value.copy(P.flash);
    this.blit(this.mFinal, null);
  }
  read(buf) { const gl = this.r.getContext(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.readPixels(0, 0, this.w, this.h, gl.RGBA, gl.UNSIGNED_BYTE, buf); }
}
