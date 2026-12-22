// ВАРИАНТ 2 — «EVOLUTION». Эволюция игровой графики за 7 секунд: логотип живёт в каждой эпохе —
// Pong → векторная аркада → 8 бит → 16 бит → ранний 3D → сегодняшний день.
import * as THREE from 'three';
import { LineSegments2 } from 'three/addons/lines/LineSegments2.js';
import { LineSegmentsGeometry } from 'three/addons/lines/LineSegmentsGeometry.js';
import { LineMaterial } from 'three/addons/lines/LineMaterial.js';
import { clamp, lerp, prog, smooth, ease, hash, noise1, pass } from './core.js';
import { markShapes, wordShapes, extrude, SHARD_C, maskTexture, pieceAt } from './logo.js';
import { slab, gem, dome, streaks, additive, lightUniforms, COMMON, GREEN, INDIGO } from './materials.js';

// 133,33 BPM: доля = 27 кадров. Тайминг совпадает с tools/sound.py
const B = .45;
export const T2 = { g0: B, a0: 2 * B, s0: 3 * B, era: [0, 4 * B, 6 * B, 8 * B, 10 * B], flick: 12 * B, hush: 13.5 * B, hitG: 14 * B, hitA: 15 * B, hitS: 16 * B, word: 16.6 * B, end: 10.4 };
const V3 = (x, y, z) => new THREE.Vector3(x, y, z);

// ---------- пиксельный шрифт 5×7 ----------
const FONT = { '1': '0010001100001000010000100001000111', '6': 0, B: ['11110', '10001', '10001', '11110', '10001', '10001', '11110'], I: ['01110', '00100', '00100', '00100', '00100', '00100', '01110'], T: ['11111', '00100', '00100', '00100', '00100', '00100', '00100'], V: ['10001', '10001', '10001', '10001', '10001', '01010', '00100'], E: ['11111', '10000', '10000', '11110', '10000', '10000', '11111'], C: ['01110', '10001', '10000', '10000', '10000', '10001', '01110'], O: ['01110', '10001', '10001', '10001', '10001', '10001', '01110'], R: ['11110', '10001', '10001', '11110', '10100', '10010', '10001'], P: ['11110', '10001', '10001', '11110', '10000', '10000', '10000'], L: ['10000', '10000', '10000', '10000', '10000', '10000', '11111'], Y: ['10001', '10001', '01010', '00100', '00100', '00100', '00100'], G: ['01110', '10001', '10000', '10111', '10001', '10001', '01111'], N: ['10001', '11001', '10101', '10101', '10011', '10001', '10001'], '-': ['00000', '00000', '00000', '11111', '00000', '00000', '00000'], ' ': ['00000', '00000', '00000', '00000', '00000', '00000', '00000'], '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'], '0': ['01110', '10001', '10011', '10101', '11001', '10001', '01110'] };
FONT['1'] = ['00100', '01100', '00100', '00100', '00100', '00100', '01110']; FONT['6'] = ['01110', '10000', '10000', '11110', '10001', '10001', '01110'];
const LABELS = ['1-BIT', 'VECTOR', '8-BIT', '16-BIT', 'POLYGON'];
function labelTex() {
  const w = 48, h = 8 * LABELS.length, d = new Uint8Array(w * h * 4);
  LABELS.forEach((s, r) => [...s].forEach((ch, i) => FONT[ch].forEach((row, y) => [...row].forEach((b, x) => { if (b === '1') d[((r * 8 + 6 - y) * w + i * 6 + x) * 4] = 255; }))));
  const t = new THREE.DataTexture(d, w, h); t.minFilter = t.magFilter = THREE.NearestFilter; t.needsUpdate = true; return t;
}

const PIX = `
uniform sampler2D mask, label; uniform vec2 R; uniform float t, spin, sc, eraT; uniform vec2 oG,oA,oS,ball; uniform float cSpin, asm_;
vec3 smp(vec2 p){ vec2 u=(p+1.2)/2.4; return any(greaterThan(abs(p),vec2(1.19)))?vec3(0.):texture(mask,u).rgb; }
// 0 — пусто, 1 — белый, 2 — зелёный, 3/4 — торец; «спрайтовое» вращение с толщиной
int logo(vec2 p, float a, float th){ float c=cos(a), s=sin(a); float ac=max(abs(c),.07)*sign(c+1e-4);
  for(int i=0;i<=24;i++){ float o=(float(i)/24.)*th*s; vec3 m=smp(vec2((p.x+o)/ac,p.y)); if(max(m.r,max(m.g,m.b))>.5){ bool g=m.b>.5; return i==0?(g?2:1):(g?4:3); } } return 0; }
float txt(vec2 px, vec2 org, int row){ vec2 q=floor(px-org); if(q.x<0.||q.y<0.||q.x>=48.||q.y>=7.) return 0.; return texelFetch(label,ivec2(q.x,float(row*8)+q.y),0).r; }
`;
const pixUniforms = (mask, label) => ({ mask: { value: mask }, label: { value: label }, R: { value: new THREE.Vector2() }, t: { value: 0 }, eraT: { value: 0 }, spin: { value: 0 }, sc: { value: 1 }, oG: { value: new THREE.Vector2() }, oA: { value: new THREE.Vector2() }, oS: { value: new THREE.Vector2() }, ball: { value: new THREE.Vector2() }, cSpin: { value: 0 }, asm_: { value: 0 } });

export class Film {
  duration = T2.end;
  async init(E) {
    const mask = maskTexture('mark', 1024, 1024, { x0: -1.2, x1: 1.2, y0: -1.2, y1: 1.2 }), lab = labelTex();
    const lo = (w, h, depth) => E.rt(w, h, THREE.HalfFloatType, depth, THREE.NearestFilter);
    // --- эпоха 0: Pong, 160×90 ---
    this.e0 = { rt: lo(160, 90), m: pass(COMMON + PIX + `void main(){ vec2 px=floor(vUv*R); vec2 p=(px+.5-R*.5)/R.y*2.; float v=0.; bool g=false; float s=sc;
        vec2 a=(p-oG)/s; if(smp(a).r>.5) v=1.; a=(p-oA)/s; if(smp(a).g>.5) v=1.;
        if(asm_<.5){ if(abs(px.x-R.x*.5+.5)<1.&&mod(px.y+1.,8.)<4.) v=max(v,.45); vec2 b=abs(px-ball); if(b.x<1.5&&b.y<1.5){ v=1.; g=true; } }
        else { if(smp((p-oS)/s).b>.5){ v=1.; g=true; } float d=length(p-vec2(.1,.3)); float w=(eraT-1.35)*5.; if(abs(d-w)<.035&&mod(px.x+px.y,2.)<1.) v=max(v,.8); }
        if(abs(px.y-2.)<.6||abs(px.y-87.)<.6) v=max(v,.45);
        if(txt(px,vec2(6.,77.),0)>.5) v=1.;
        vec3 c=g?GREEN*1.15:vec3(.92)*v; float inv=step(1.35,eraT)*step(eraT,1.40); c=mix(c,g?GREEN*.8:vec3(.92)-c,inv); o=vec4(c,1.); }`, pixUniforms(mask, lab)) };
    // --- эпоха 2: 8 бит, 240×135 ---
    this.e2 = { rt: lo(240, 135), m: pass(COMMON + PIX + `
        vec3 P(int i){ if(i==0) return vec3(.018,.008,.09); if(i==1) return vec3(.06,.03,.28); if(i==2) return vec3(.13,.07,.55); if(i==3) return vec3(.30,.22,.95); if(i==4) return vec3(.02,.24,.16); if(i==5) return GREEN; if(i==6) return vec3(.95); if(i==7) return vec3(1.,.55,.08); if(i==8) return vec3(.45,.13,.02); if(i==9) return vec3(.55,.5,.9); return vec3(0.); }
        void main(){ vec2 px=floor(vUv*R); vec2 p=(px+.5-R*.5)/R.y*2.; float s=floor(t*30.)/30.; int c=0; float sx=floor(px.x+s*30.);
          if(h21(vec2(sx,px.y))>.9965&&px.y>50.) c=mod(floor(s*6.)+px.x,3.)<1.?6:9;
          if(px.y<52.+3.*mod(floor(px.x*.5+px.y*.5),2.)) c=1;
          float m1=floor((36.+14.*abs(fract((px.x+s*22.)/88.)*2.-1.)+7.*abs(fract((px.x+s*22.)/31.)*2.-1.))/3.)*3.; if(px.y<m1) c=(px.y>m1-4.)?3:2;
          float x3=px.x+floor(s*60.); float cl=floor(x3/26.); float r=h11(cl); float bush=22.+floor(r*10.)-floor(pow(abs(fract(x3/26.)*2.-1.),2.)*9.); if(px.y<bush) c=(px.y>bush-2.)?5:4;
          float gx=px.x+floor(s*120.); if(px.y<18.){ vec2 b=mod(vec2(gx,px.y+6.),vec2(12.)); c=8; if(b.x<1.||b.y<1.) c=10; else if(b.y>9.||b.x>10.) c=7; if(px.y>14.) c=5; if(px.y>16.) c=6; }
          float cx=mod(gx,36.)-18., cy=px.y-34.-floor(3.*sin(s*8.+floor(gx/36.)*1.3)); float ph=abs(cos(s*9.+floor(gx/36.))); float e=length(vec2(cx/max(ph,.18),cy)); if(e<5.5) c=e>4.3?8:(cx/max(ph,.18)<-1.5?6:7);
          vec2 q=(p-vec2(0.,.16+floor(sin(s*7.)*2.)/67.))/sc; float a=floor(spin*8./3.14159+.5)*3.14159/8.;
          int l=0; float pxs=1./67.5/sc; for(int i=0;i<4;i++){ vec2 d=i==0?vec2(1,0):i==1?vec2(-1,0):i==2?vec2(0,1):vec2(0,-1); if(logo(q+d*pxs,a,.3)>0) c=10; }
          l=logo(q,a,.3); if(l==1) c=(q.y+q.x*.25<-.45)?9:6; if(l==2) c=5; if(l==3) c=3; if(l==4) c=4;
          if(txt(px,vec2(10.,120.),2)>.5) c=6; if(txt(px-vec2(1,-1),vec2(10.,120.),2)>.5&&c!=6) c=10;
          o=vec4(P(c),1.); }`, pixUniforms(mask, lab)) };
    // --- эпоха 3: 16 бит, Mode-7, 320×180 ---
    this.e3 = { rt: lo(320, 180), m: pass(COMMON + PIX + `
        void main(){ vec2 px=floor(vUv*R); vec2 p=(px+.5-R*.5)/R.y*2.; float s=t; vec3 c; float hz=-.18; float bay=mod(px.x+px.y*2.,4.)/4.-.4;
          if(p.y>hz){ float k=floor((p.y-hz)/(1.-hz)*22.+bay)/22.; c=mix(vec3(1.05,.30,.42),vec3(.20,.05,.55),smoothstep(0.,.42,k)); c=mix(c,vec3(.025,.01,.16),smoothstep(.35,1.,k));
            vec2 sp=p-vec2(0.,.12); float d=length(sp); if(d<.62&&!(sp.y<.2&&mod(sp.y*22.+s*3.,1.)<(.25-sp.y)*.75)) c=mix(vec3(1.2,.25,.5),vec3(1.2,.85,.25),smoothstep(-.5,.5,floor(sp.y*14.)/14.));
            if(h21(px)>.997&&p.y>.3&&!(px.x<80.&&px.y>155.)) c=vec3(1.);
            float mt=.05+.12*vn(vec3(floor(p.x*40.+s*6.)/9.,1.,0.))+.10*vn(vec3(floor(p.x*40.+s*6.)/3.5,5.,0.)); if(p.y-hz<mt) c=mix(vec3(.10,.03,.30),vec3(.30,.10,.55),step(mt-.025,p.y-hz));
          } else { float z=.36/(hz-p.y+.012); vec2 w=vec2(p.x*z,z*1.1+s*4.2); float an=.35*sin(s*1.6); w.x+=z*an*.6; float ch=mod(floor(w.x*2.2)+floor(w.y*2.2),2.); c=mix(vec3(.07,.025,.32),mix(vec3(.24,.14,.85),GREEN*.75,step(.5,fract(floor(w.y*2.2)/6.))),ch); c=mix(c,vec3(.95,.3,.5),exp(-(hz-p.y)*16.)); }
          float wob=sin(p.y*9.+s*9.)*.10*exp(-eraT*5.); vec2 q=(p-vec2(wob,.20))/sc;
          { vec2 r=vec2(p.x,hz-.60-(p.y-hz+.42)*2.6); if(p.y<hz-.10&&logo((r-vec2(0.,-.1))/sc,spin,.32)>0) c*=.35; }
          int l=logo(q,spin,.32); if(l>0){ float bev=float(logo(q+vec2(-.028,.028),spin,.32)==0), sh=float(logo(q+vec2(.028,-.028),spin,.32)==0); float g=floor((q.y*.5+.5)*10.+bay)/10.;
            if(l==1) c=mix(vec3(.50,.48,.95),vec3(1.05),smoothstep(.05,.6,g)); if(l==2) c=mix(GREEN*.7,GREEN*1.35,g); if(l<3){ c=mix(c,vec3(1.2),bev*.8); c=mix(c,c*vec3(.35,.3,.6),sh*.7); float gl=abs(q.x+q.y*.5-mod(eraT*5.5,5.)+1.6); if(gl<.13) c=vec3(1.3); }
            if(l==3) c=mix(vec3(.12,.06,.45),vec3(.34,.22,.9),g); if(l==4) c=mix(GREEN*.18,GREEN*.5,g); }
          if(txt(floor(px/1.),vec2(14.,161.),3)>.5) c=vec3(1.1); else if(txt(px-vec2(1.,-1.),vec2(14.,161.),3)>.5) c=vec3(.05,.0,.2);
          c=floor(clamp(c,0.,1.3)*31.+.5)/31.; o=vec4(c,1.); }`, pixUniforms(mask, lab)) };
    // --- эпоха 1: векторный монитор ---
    { const s = new THREE.Scene(), cam = new THREE.PerspectiveCamera(40, 16 / 9, .1, 200), mats = [];
      const lines = (pos, col, w) => { const g = new LineSegmentsGeometry(); g.setPositions(pos); const m = new LineMaterial({ color: 0xffffff, linewidth: w * E.h / 1080, transparent: true, blending: THREE.AdditiveBlending, depthTest: false, depthWrite: false }); m.color.copy(col); m.resolution.set(E.w, E.h); mats.push(m); const o = new LineSegments2(g, m); o.frustumCulled = false; return o; };
      const edge = (k) => { const g = new THREE.EdgesGeometry(new THREE.ExtrudeGeometry(markShapes[k], { depth: .5, bevelEnabled: false }), 20).attributes.position.array; return Array.from(g).map((v, i) => i % 3 === 2 ? v - .25 : v); };
      const logo = this.vLogo = new THREE.Group(); logo.add(lines(edge('G'), new THREE.Color(1.5, 1.6, 2.2), 2.6), lines(edge('A'), new THREE.Color(1.5, 1.6, 2.2), 2.6), lines(edge('S'), GREEN.clone().multiplyScalar(2.6), 3)); s.add(logo);
      const mt = []; let px = -60, py = 0; for (let i = 0; i <= 60; i++) { const x = -60 + i * 2, y = hash(i) * 5 * (.4 + hash(i * 3.3)); if (i) mt.push(px, py, -40, x, y, -40); if (i && i % 3 === 0) mt.push(x, y, -40, x + 1.5, 0, -40); px = x; py = y; } mt.push(-80, 0, -40, 80, 0, -40);
      const m = lines(mt, GREEN.clone().multiplyScalar(.75), 1.8); m.position.y = -1.6; s.add(m);
      const gr = []; for (let i = -24; i <= 24; i++) gr.push(i * 1.6, 0, 4, i * 1.6, 0, -40); const g1 = lines(gr, new THREE.Color(.22, .16, .95), 1.5); g1.position.y = -1.6; s.add(g1);
      const gz = []; for (let i = 0; i < 28; i++) gz.push(-40, 0, -i * 1.6, 40, 0, -i * 1.6); this.vGrid = lines(gz, new THREE.Color(.22, .16, .95), 1.5); this.vGrid.position.y = -1.6; s.add(this.vGrid);
      const st = []; for (let i = 0; i < 70; i++) { const x = (hash(i + 5) - .5) * 60, y = hash(i + 95) * 18 + 3; st.push(x, y, -39, x + .1, y, -39); } s.add(lines(st, new THREE.Color(.8, .85, 1.2), 2.4));
      this.e1 = { s, cam }; }
    // --- эпоха 4: ранний 3D, 480×270, дрожащие вершины ---
    { const s = new THREE.Scene(), cam = new THREE.PerspectiveCamera(42, 16 / 9, .1, 200);
      const psx = (o = {}) => new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, side: THREE.DoubleSide, uniforms: { uC: { value: new THREE.Color(1, 1, 1) }, uT: { value: 0 }, uFogC: { value: new THREE.Color(.13, .06, .42) }, uTer: { value: 0 }, ...o },
        vertexShader: `out vec3 vP,vW; out float vD; void main(){ vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz; vec4 v=viewMatrix*w; vD=-v.z; vP=v.xyz; vec4 c=projectionMatrix*v; vec2 g=vec2(160.,90.); c.xy=floor(c.xy/c.w*g+.5)/g*c.w; gl_Position=c; }`,
        fragmentShader: COMMON + `in vec3 vP,vW; in float vD; out vec4 o; uniform vec3 uC,uFogC; uniform float uT,uTer; void main(){ vec3 n=normalize(cross(dFdx(vP),dFdy(vP))); if(n.z<0.) n=-n; float l=.30+.75*max(dot(n,normalize(vec3(-.5,.75,.6))),0.)+.30*max(dot(n,normalize(vec3(.9,.1,.4))),0.); vec3 c=uC*l; if(uTer>.5){ float k=mod(floor(vW.x*1.)+floor((vW.z-uT*9.)*1.),2.); c=mix(vec3(.05,.17,.22),vec3(.10,.42,.34),k)*(l+.15); c=mix(c,vec3(.55,.5,.95)*l,step(1.1,vW.y+1.7)); } c=mix(c,uFogC,smoothstep(9.,34.,vD)); o=vec4(c,1.); }` });
      const logo = this.pLogo = new THREE.Group(); for (const [k, c] of [['G', [1, 1, 1.05]], ['A', [1, 1, 1.05]], ['S', [GREEN.r * 1.15, GREEN.g * 1.15, GREEN.b * 1.15]]]) { const m = new THREE.Mesh(extrude(markShapes[k], .55, .07, 1), psx()); m.geometry.translate(0, 0, .27); m.material.uniforms.uC.value.setRGB(...c); logo.add(m); } s.add(logo);
      const tg = new THREE.PlaneGeometry(64, 48, 32, 24).rotateX(-Math.PI / 2).toNonIndexed(); this.ter = new THREE.Mesh(tg, psx()); this.ter.material.uniforms.uTer.value = 1; this.ter.position.set(0, -1.7, -14); this.ter.frustumCulled = false; s.add(this.ter);
      const cr = this.crys = []; for (let i = 0; i < 16; i++) { const m = new THREE.Mesh(new THREE.OctahedronGeometry(.45, 0), psx()); m.scale.y = 1.7; m.material.uniforms.uC.value.setRGB(...(i % 3 ? [.45, .35, 1.1] : [GREEN.r, GREEN.g, GREEN.b])); s.add(m); cr.push(m); }
      const sky = new THREE.Mesh(new THREE.PlaneGeometry(400, 140), new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, depthWrite: false, vertexShader: `out vec2 q; void main(){ q=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`, fragmentShader: `precision highp float; in vec2 q; out vec4 o; void main(){ float y=(q.y-.5)*5.; vec3 c=mix(vec3(.13,.06,.42),vec3(.02,.01,.14),clamp(y*1.2,0.,1.)); c=mix(vec3(.75,.35,.75),c,clamp(abs(y)*4.+.1,0.,1.)); o=vec4(c,1.); }` })); sky.position.set(0, 0, -100); sky.renderOrder = -5; s.add(sky);
      this.e4 = { s, cam, rt: lo(480, 270, true) }; }
    // --- проектор пиксельной картинки: ЭЛТ, строки, развёртка ---
    this.crt = pass(COMMON + `uniform sampler2D a,label; uniform vec2 lo_,jit,res; uniform float crt,t,seed,glitch,dith,row; 
      vec3 tap(vec2 u){ if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.)))) return vec3(0.); return texture(a,u).rgb; }
      void main(){ vec2 u=(gl_FragCoord.xy+jit)/res; vec2 c=u-.5; u=.5+c*(1.+crt*.10*dot(c,c)*vec2(1.,1.3))*(1.+crt*.012);
        if(glitch>0.){ float b=floor(u.y*18.); float r=h21(vec2(b,seed)); if(r<glitch) u.x+=(h21(vec2(b,seed+3.))-.5)*.22*glitch; }
        vec3 k=vec3(tap(u+vec2(.0012*crt+glitch*.012,0.)).r,tap(u).g,tap(u-vec2(.0012*crt+glitch*.012,0.)).b);
        if(dith>0.){ vec2 q=floor(u*lo_); float b=mod(q.x*2.+q.y*3.,4.)/4.+mod(floor(q.x*.5)+floor(q.y*.5)*2.,4.)/16.-.47; k=floor(sqrt(max(k,0.))*24.+b+.5)/24.; k*=k; }
        if(row>=0.){ vec2 q=floor(u*lo_/dith_s())-vec2(14.,161.-20.); }
        float f=fract(u.y*lo_.y); float sl=mix(1.,.62+.62*exp(-pow((f-.5)*2.6,2.)),crt); float g=.5+.5*cos(fract(u.x*lo_.x*1.)*6.2831); k*=sl*mix(1.,.90+.12*g,crt); k*=1.+crt*.05*sin(u.y*9.-t*22.); k*=1.-crt*.55*smoothstep(.18,.62,dot(c,c)*1.35);
        o=vec4(k*1.12,1.); }`.replace(/if\(row>=0\.\)\{[^\n]*\}\n/, '\n'), { a: { value: null }, label: { value: lab }, lo_: { value: new THREE.Vector2() }, jit: { value: new THREE.Vector2() }, res: { value: new THREE.Vector2(E.w, E.h) }, crt: { value: 1 }, t: { value: 0 }, seed: { value: 0 }, glitch: { value: 0 }, dith: { value: 0 }, row: { value: -1 } });
    // подпись эпохи поверх 3D-эпох (сетка 320×180)
    this.lab = pass(`uniform sampler2D label; uniform vec2 res,jit; uniform float row; uniform vec3 col; void main(){ vec2 q=floor((gl_FragCoord.xy+jit)/res*vec2(320.,180.))-vec2(14.,161.); float a=0.; if(q.x>=0.&&q.y>=0.&&q.x<48.&&q.y<7.) a=texelFetch(label,ivec2(q.x,row*8.+q.y),0).r; o=vec4(col*a,a); }`, { label: { value: lab }, res: { value: new THREE.Vector2(E.w, E.h) }, jit: { value: new THREE.Vector2() }, row: { value: 0 }, col: { value: new THREE.Color(1, 1, 1) } }, { transparent: true });
    this.initNext(E);
  }
  initNext(E) {
    const s = this.scene = new THREE.Scene(); this.cam = new THREE.PerspectiveCamera(30, 16 / 9, .05, 400); const U = this.U = lightUniforms(); this.dome = dome(U); s.add(this.dome);
    this.solid = {}; for (const k of ['G', 'A']) { const m = this.solid[k] = new THREE.Mesh(extrude(markShapes[k], .36, .022, 3), slab(U)); m.material.uniforms.uWhite.value = 1; m.material.uniforms.uHalf.value = .18; s.add(m); }
    this.solid.S = new THREE.Mesh(extrude(markShapes.S, .36, .03, 3), gem(U)); s.add(this.solid.S);
    // воксели
    const C = .058, vox = []; for (let x = -1.1; x < 1.1; x += C) for (let y = -1.03; y < 1.03; y += C) { const k = pieceAt(x + C / 2, y + C / 2); if (k) for (let z = 0; z < 6; z++) vox.push([x + C / 2, y + C / 2, -.03 - z * .06, k]); }
    this.vox = vox; const g = new THREE.BoxGeometry(1, 1, 1), col = new Float32Array(vox.length * 3); vox.forEach((v, i) => col.set(v[3] === 'S' ? [GREEN.r, GREEN.g, GREEN.b] : [1, 1, 1], i * 3)); g.setAttribute('iCol', new THREE.InstancedBufferAttribute(col, 3));
    this.vm = new THREE.InstancedMesh(g, slab(U, { instanced: true }), vox.length); this.vm.frustumCulled = false; this.vm.material.uniforms.uWhite.value = 1; this.vm.material.uniforms.uHalf.value = 9; s.add(this.vm); this.C = C;
    this.word = wordShapes.map((sh, i) => { const g = extrude(sh, .10, .007, 2); g.computeBoundingBox(); const cx = (g.boundingBox.min.x + g.boundingBox.max.x) / 2; g.translate(-cx, 1.37, 0); const m = new THREE.Mesh(g, slab(U)); m.userData = { cx, i }; m.material.uniforms.uWhite.value = 1; m.material.uniforms.uHalf.value = .05; s.add(m); return m; });
    const rnd = (i, k) => hash(i * 1.37 + k * 91.7);
    this.sparks = streaks(900, `vec3 pos(float t){ t=max(t,0.); float k=2.4+r*2.; vec3 p=o0+v*(1.-exp(-k*t))/k; p.y-=1.2*t*t*(.3+r); return p; } float size(){ return .4+r*r*1.6; }`, {}, `vec4 color(float t){ float life=.5+r*1.3; float a=t<=0.?0.:pow(max(0.,1.-t/life),1.5); return vec4(mix(vec3(1.4),r>.5?GREEN*1.7:vec3(.6,.5,1.8),smoothstep(0.,.4,t/life)),a*2.4); }`,
      { o0: [3, i => [.056 + rnd(i, 1) * .3, .98 - rnd(i, 1) * .5, .02]], v: [3, i => { const a = rnd(i, 2) * 6.283, sp = 9 * (.25 + rnd(i, 3) ** 2 * 1.6); return [Math.cos(a) * sp, Math.sin(a) * sp, (rnd(i, 4) * 1.5 - .3) * sp * .8]; }], r: [1, i => [rnd(i, 5)]] });
    this.sparks.material.uniforms.uTrail.value = .028; this.sparks.material.uniforms.uW.value = .0021; s.add(this.sparks);
    // волна из пиксельных квадратов
    this.ring = additive(`uniform float uR,uA; void main(){ vec2 g=floor(vq*70.)/70., f=fract(vq*70.); float d=length(g); float n=h21(g*70.); float r=smoothstep(.10+uR*.12,0.,abs(d-uR+n*.10)); float b=step(.10,f.x)*step(.10,f.y); o=vec4(mix(vec3(.45,.35,1.8),GREEN*1.8,step(.55,n))*r*b*uA*step(.25,n)*smoothstep(1.,.75,d),1.); }`, { uR: { value: 0 }, uA: { value: 0 } }); this.ring.scale.setScalar(6.5); this.ring.position.set(0, 0, -.6); s.add(this.ring);
  }
  era(t) { if (t >= T2.hush) return t < T2.hitG ? 'hush' : 'next'; if (t >= T2.flick) { return Math.min(4, Math.floor(prog(t, T2.flick, T2.hush) * 5 + .01)); /* без стробоскопа: темп растёт, яркость только нарастает */ } let e = 0; T2.era.forEach((x, i) => { if (t >= x - 1e-6) e = i; }); return e; }
  spin(t) { return t < T2.era[1] ? 0 : (t - T2.era[1]) * Math.PI * 2 / (4 * B) + 2.2 * Math.max(0, t - T2.flick) ** 2 * 6; }
  px(E, e, t, target, j, T, cfg) {
    const u = e.m && e.m.uniforms, w = e.rt.width, h = e.rt.height, et = t - (cfg.t0 ?? 0);
    if (e.m && j.i === 0) { u.R.value.set(w, h); u.t.value = T; u.eraT.value = T - (cfg.t0 ?? 0); Object.entries(cfg.u || {}).forEach(([k, v]) => { u[k].value = v; }); E.blit(e.m, e.rt); }
    const c = this.crt.uniforms; c.a.value = e.rt.texture; c.lo_.value.set(w, h); c.jit.value.set(j.x, j.y); c.crt.value = cfg.crt; c.t.value = T; c.seed.value = Math.floor(T * 30); c.glitch.value = cfg.glitch; c.dith.value = cfg.dith || 0; E.blit(this.crt, target);
  }
  label(E, target, j, row, col) { const u = this.lab.uniforms; u.jit.value.set(j.x, j.y); u.row.value = row; u.col.value.copy(col); this.lab.transparent = true; E.blit(this.lab, target); }
  render(E, target, t, j, T) {
    const e = this.era(T); this.cur = e; const fl = T >= T2.flick;
    const t0 = fl ? T2.flick : (typeof e === 'number' ? T2.era[e] : 0), et = T - t0, glitch = fl ? .35 : (e > 0 ? .8 * Math.exp(-et * 26) : 0) + (typeof e === 'number' && !fl ? .7 * smooth(prog(T, (T2.era[e + 1] ?? T2.flick) - .05, T2.era[e + 1] ?? T2.flick)) : 0), punch = 1 + .16 * Math.exp(-et * 9) + (fl ? et * .5 : 0);
    const OFF = -Math.PI - .85, spin = this.spin(e === 2 || e === 3 ? T : t) + (e === 2 ? OFF : 0);
    if (e === 0) {
      // «Pong»: половинки логотипа — ракетки, мяч бьёт G → A → и встаёт на место осколка
      const { g0, a0, s0 } = T2, sc = .62, asm = T >= s0, st = Math.floor(T * 30 + .01) / 30, K = 1.05;
      const slam = ease.inC(prog(T, s0 - .16, s0)), rec = x => T >= x ? -.05 * Math.exp(-(T - x) * 16) : 0;
      const gx = lerp(-K, 0, slam) + rec(g0), ax = lerp(K, 0, slam) - rec(a0), yG = lerp(lerp(-.30, 0, ease.io(prog(T, 0, g0))), 0, slam), yA = lerp(lerp(-.32, -.05, ease.io(prog(T, .1, a0))), 0, slam);
      const X = x => 80 + x * 45, path = [[0, 80, 60], [g0, X(-K) + 2, 43], [a0, X(K) - 1, 44], [s0, X(SHARD_C.x * sc), 45 + SHARD_C.y * sc * 45]];
      let b = [80, 60]; for (let i = 0; i < 3; i++) if (st >= path[i][0]) { const k = prog(st, path[i][0], path[i + 1][0]); b = [lerp(path[i][1], path[i + 1][1], k), lerp(path[i][2], path[i + 1][2], k) + (i === 2 ? Math.sin(k * Math.PI) * 14 : 0)]; }
      if (fl || asm) { const q = x => Math.round(x * 45) / 45; this.px(E, this.e0, t, target, j, T, { t0, crt: 1, glitch, u: { sc: sc * (asm ? 1 : 1), oG: new THREE.Vector2(0, 0), oA: new THREE.Vector2(0, 0), oS: new THREE.Vector2(0, 0), asm_: 1 } }); }
      else { const q = x => Math.round(x * 45) / 45; this.px(E, this.e0, t, target, j, T, { t0, crt: 1, glitch, u: { sc, oG: new THREE.Vector2(q(gx), q(yG)), oA: new THREE.Vector2(q(ax), q(yA)), ball: new THREE.Vector2(Math.round(b[0]), Math.round(b[1])), asm_: 0 } }); }
    } else if (e === 1) {
      const { s, cam } = this.e1; this.vLogo.rotation.set(Math.sin(t * 2) * .12, spin, 0); this.vLogo.position.y = .15; this.vLogo.scale.setScalar(punch); this.vGrid.position.z = (t * 9) % 1.6 + 2; cam.position.set(Math.sin(t * 1.4) * .5, .25, 4.9); cam.lookAt(0, .05, 0); E.scene(s, cam, target, { x: j.x, y: j.y }); this.label(E, target, j, 1, new THREE.Color(1.2, 1.3, 1.8));
    } else if (e === 2) this.px(E, this.e2, t, target, j, T, { t0, crt: .8, glitch, u: { spin, sc: .62 * punch } });
    else if (e === 3) this.px(E, this.e3, t, target, j, T, { t0, crt: .5, glitch, u: { spin, sc: .66 * punch } });
    else if (e === 4) {
      const { s, cam, rt } = this.e4; if (j.i === 0) {
        const q = Math.floor(T * 30 + .01) / 30; this.pLogo.rotation.set(.1, this.spin(T) + OFF, 0); this.pLogo.position.y = .15; this.pLogo.scale.setScalar(punch); s.traverse(o => { if (o.material && o.material.uniforms && o.material.uniforms.uT) o.material.uniforms.uT.value = q; });
        const p = this.ter.geometry.attributes.position; if (!this.ter.userData.b) this.ter.userData.b = Float32Array.from(p.array); const b = this.ter.userData.b, off = q * 9, st = off % 2, cell = Math.floor(off / 2);
        for (let i = 0; i < p.count; i++) { const x = b[i * 3], z = b[i * 3 + 2]; const iz = Math.round(z / 2) - cell, ax = Math.abs(x); p.array[i * 3 + 1] = hash(x * 1.7 + iz * 13.3) * clamp((ax - 3) / 9) * 5.5 + hash(x * 3.1 + iz * 5.7) * .15; } p.needsUpdate = true; this.ter.position.z = -14 + st;
        this.crys.forEach((m, i) => { const z = ((i * 3.1 + q * 9) % 42) - 36, sd = i % 2 ? 1 : -1; m.position.set(sd * (2.6 + hash(i) * 2.5), -.5 + Math.sin(q * 4 + i) * .2, z); m.rotation.y = q * 3 + i; });
        cam.position.set(Math.sin(q * 1.5) * .6, .35, 4.7); cam.lookAt(0, .05, 0); cam.rotation.z = Math.sin(q * 2.2) * .06; E.scene(s, cam, rt, null);
      }
      this.px(E, this.e4, t, target, j, T, { t0, crt: .22, glitch, dith: 1 }); this.label(E, target, j, 4, new THREE.Color(1, 1, 1));
    } else if (e === 'hush') {
      E.r.setRenderTarget(target); E.r.setClearColor(0, 1); E.r.clear(); this.dot(E, target, j, T);
    } else { this.updateNext(t); E.scene(this.scene, this.cam, target, j); }
  }
  dot(E, target, j, T) { this.mDot ??= pass(`uniform vec2 res,jit; uniform float k; uniform vec3 c; void main(){ vec2 p=((gl_FragCoord.xy+jit)/res-.5)*vec2(320.,180.); float s=3.*k; float a=step(abs(p.x),s)*step(abs(p.y),s); o=vec4(c*a*2.2,1.); }`, { res: { value: new THREE.Vector2(E.w, E.h) }, jit: { value: new THREE.Vector2() }, k: { value: 1 }, c: { value: GREEN } }); const u = this.mDot.uniforms; u.jit.value.set(j.x, j.y); u.k.value = T < T2.hush + .06 ? 1.8 : 1 + .25 * Math.sin((T - T2.hush) * 60); E.blit(this.mDot, target); }
  updateNext(t) {
    const U = this.U, { hitG, hitA, hitS } = T2, cam = this.cam, post = t - hitS, M = this._m ??= new THREE.Matrix4(), q = this._q ??= new THREE.Quaternion(), eu = new THREE.Euler(), p = V3(), sc = V3();
    // воксели: взрыв из точки → вихрь → каждая часть собирается к своему удару
    const hit = { G: hitA - .0, A: hitA + .225, S: hitS }, melt = smooth(prog(post, .02, .42)), t1 = t - hitG;
    this.vm.visible = post < .45;
    if (this.vm.visible) { for (let i = 0; i < this.vox.length; i++) {
      const [x, y, z, k] = this.vox[i], h = hit[k] - hash(i * 2.3) * .10, a = hash(i * 1.1) * 6.283 + t1 * (1.6 + hash(i) * 1.4), R = (.6 + 2.3 * hash(i * 3.7) ** .6) * ease.outE(t1 * .9 + .004), cy = (hash(i * 5.9) * 2 - 1) * 1.7 * ease.outE(t1 * .9);
      const cx = Math.cos(a) * R * 1.25, cz = Math.sin(a) * R * 1.1 - .18, k1 = prog(t, h - .42, h), e = k1 < 1 ? ease.inC(k1) * .92 + .08 * smooth(k1) : 1;
      p.set(lerp(cx, x, e), lerp(cy, y, e), lerp(cz, z, e)); const r = (1 - e) * (t1 * 3.5 + hash(i * 9.1) * 6.283); eu.set(r, r * 1.3, 0); q.setFromEuler(eu);
      const S = this.C * lerp(lerp(.45, .9, hash(i * 7.7)) * smooth(t1 * 14 + .1), .93, e) * (1 - melt * .5) * (1 + .5 * Math.exp(-Math.max(0, t - h) * 14) * (e >= 1)); sc.set(S, S, S); this.vm.setMatrixAt(i, M.compose(p, q, sc));
    } this.vm.instanceMatrix.needsUpdate = true; }
    const flat = smooth(prog(post, .5, 1.4)) * .88; this.vm.material.uniforms.uHeat.value = .06 + (post > 0 ? .2 * Math.exp(-post * 9) : 0);
    // гладкий логотип проступает сканом снизу вверх
    const cut = lerp(-1.1, 1.2, ease.io(prog(post, 0, .34))); for (const k of ['G', 'A']) { const m = this.solid[k], u = m.material.uniforms; m.visible = post > 0; u.uClip.value.set(0, -1, 0, cut); u.uFlat.value = flat; u.uHeat.value = post > 0 ? .25 * Math.exp(-post * 9) : 0; }
    this.solid.S.visible = post > 0; const su = this.solid.S.material.uniforms; su.uGlow.value = .6 + 1.6 * Math.exp(-Math.max(post, 0) * 4); su.uFlat.value = flat / .88; su.uHot.value = post > 0 ? 1.4 * Math.exp(-post * 7) : 0;
    U.uL.value.copy(post > 0 ? SHARD_C : V3(0, 0, 0)); U.uL.value.z += post > 0 ? .4 : 0; U.uLI.value = post > 0 ? 1.1 * Math.exp(-post * 5) : 1.4 * Math.exp(-t1 * 1.5) + .5; U.uFog.value = .02 * (1 - smooth(prog(post, .2, 1.2))); U.uEnv.value = 1; U.uRim.value = 1;
    U.uSweep.value = lerp(-1.25, 1.25, prog(t, 8.45, 9.35));
    // камера: облёт → фронт
    const e = ease.io(prog(t, hitG, hitS + .1)), word = ease.io(prog(t, T2.word - .1, T2.word + .65)), sh = (t > hitA ? .05 * Math.exp(-(t - hitA) * 9) : 0) + (t > hitA + .225 ? .05 * Math.exp(-(t - hitA - .225) * 9) : 0) + (post > 0 ? .13 * Math.exp(-post * 6) : 0), n = k => noise1(t * 19 + k * 57) * sh;
    const az = lerp(1.15, 0, e) + Math.sin(Math.max(0, post) * .9) * .05 * (1 - smooth(prog(post, 1.2, 2.4))), R = lerp(4.2, 5.5, e) + word * 1.55 + .3 * (post > 0 ? 1 - Math.exp(-post * 6) : 0) - .32 * prog(t, hitS, T2.end);
    cam.fov = lerp(52, 30, e); const y = -.335 * word; cam.position.set(Math.sin(az) * R + n(1), y + lerp(-.9, 0, e) + n(2), Math.cos(az) * R + n(3)); cam.lookAt(0, y, 0); cam.rotateZ(lerp(.3, 0, e) + n(4) * .4);
    for (const m of this.word) { // буквы вырастают из пиксельной плоскости
      const { cx, i } = m.userData, st = T2.word + i * .045, k = prog(t, st, st + .42), b = k >= 1 ? 1 : ease.outBack(k, 2.2), u = m.material.uniforms; m.visible = k > 0; m.position.set(cx, lerp(-2.05, -1.37, b), 0); m.rotation.x = lerp(1.5, 0, clamp(k * 1.5)); m.scale.set(1, lerp(.2, 1, b), 1); u.uClip.value.set(0, 1, 0, 1.72); u.uFlat.value = lerp(0, .88, smooth(prog(t, st + .3, st + 1))); u.uHeat.value = 1.2 * Math.exp(-Math.max(0, t - st) * 7); u.uHeatCol.value.setRGB(.35, 1.2, .75); }
    this.sparks.visible = post > 0 && post < 2; this.sparks.material.uniforms.uT.value = post; this.ring.visible = post > 0 && post < 1.3; this.ring.material.uniforms.uR.value = ease.outC(prog(post, 0, 1.2)) * .98; this.ring.material.uniforms.uA.value = .75 * (1 - prog(post, 0, 1.15)) ** 1.5;
    const du = this.dome.material.uniforms; du.uTime.value = t; du.uBg.value = lerp(.35, 1, smooth(prog(t, hitA, hitS + .2))); du.uHalo.value = post > 0 ? 1.0 * Math.exp(-post * 4) + .14 : .3 * Math.exp(-t1 * 2); du.uHaze.value = .4;
    this.scr = V3(0, 0, -.3).project(cam);
  }
  post(T) {
    const e = this.cur, base = { grain: .02, vig: .12, bloom: .30, fade: smooth(prog(T, 0, .08)) };
    if (e === 0) return { ...base, bloom: .55, flash: null };
    if (e === 1) return { ...base, bloom: .9, ca: .002, streak: .12, streakCol: new THREE.Color(.5, .9, 1) };
    if (e === 2 || e === 3) return { ...base, bloom: .28 }; if (e === 4) return { ...base, bloom: .2 };
    if (e === 'hush') return { bloom: .8, streak: 0, grain: .012 };
    const p = T - T2.hitS, f = p > 0 ? Math.exp(-p * 4.5) : 0, t1 = T - T2.hitG, f0 = Math.exp(-t1 * 16), fa = T > T2.hitA ? Math.exp(-(T - T2.hitA) * 16) : 0;
    return { bloom: lerp(.45, .2, smooth(prog(p, .3, 1.4))), streak: .15 * (1 - smooth(prog(p, .4, 1.4))) + .35 * f, streakCol: new THREE.Color(.45, .9, 1), ca: .0010 + .014 * f + .012 * f0, vig: .24, grain: .013, ray: .5 * f + .06 * smooth(prog(p, .2, 1)), rayC: new THREE.Vector2(this.scr.x * .5 + .5, this.scr.y * .5 + .5), rayCol: new THREE.Color(.8, 1, 1.1),
      flash: p > 0 ? new THREE.Color(.8, 1, 1).multiplyScalar(.5 * Math.exp(-p * 28)) : new THREE.Color(.12, .75, .42).multiplyScalar(.30 * f0 + .05 * fa), shock: p > 0 && p < .7 ? .03 * (1 - p / .7) : 0, shockR: p * 1.9, fade: 1 - smooth(prog(T, T2.end - .55, T2.end - .08)) };
  }
}
