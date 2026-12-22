import * as THREE from 'three';
import { lin } from './core.js';
import { BRAND } from './logo.js';

export const GREEN = lin(BRAND.green), INDIGO = lin(BRAND.bg);

export const COMMON = `
precision highp float;
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float h31(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float vn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ float a=.5,s=0.; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+7.1; a*=.5; } return s; }
const vec3 GREEN=vec3(${GREEN.r},${GREEN.g},${GREEN.b}); const vec3 INDIGO=vec3(${INDIGO.r},${INDIGO.g},${INDIGO.b});
// аналитическое рассеяние точечного света в тумане вдоль луча
float scatter(vec3 ro, vec3 rd, float dist, vec3 L){ dist=min(dist,40.); vec3 q=ro-L; float b=dot(rd,q), c=dot(q,q); float s=1./sqrt(max(c-b*b,2e-4)); return s*(atan((dist+b)*s)-atan(b*s)); }
float softbox(vec3 d, vec3 n, vec3 up, vec2 half_, float soft){ float k=dot(d,n); if(k<=.02) return 0.; vec3 x=normalize(cross(up,n)), y=cross(n,x); vec2 p=abs(vec2(dot(d,x),dot(d,y))/k)-half_; vec2 s=1.-smoothstep(-soft*.5,soft*.5,p); return s.x*s.y*smoothstep(.02,.2,k); }
`;
export const LIGHTS = `
uniform vec3 uL, uLCol; uniform float uLI, uFog, uSweep, uEnv, uRim;
vec3 env(vec3 d, float r){
  float s=.06+r*1.6; vec3 c=mix(vec3(.004,.003,.016),vec3(.05,.045,.13),smoothstep(-.6,1.,d.y));
  c+=vec3(.95,.97,1.1)*2.2*softbox(d,normalize(vec3(-.35,.85,.45)),vec3(0,0,1),vec2(1.1,.34),s);
  c+=vec3(1.,1.,1.1)*4.*softbox(d,normalize(vec3(.93,.12,.3)),vec3(0,1,0),vec2(.1,1.6),s);
  c+=vec3(.30,.2,1.)*3.*uRim*softbox(d,normalize(vec3(-.92,-.2,.25)),vec3(0,1,0),vec2(.35,1.4),s);
  c+=vec3(.25,.9,.6)*1.2*uRim*softbox(d,normalize(vec3(.2,-.95,.2)),vec3(0,0,1),vec2(1.2,.2),s);
  c+=vec3(.42,.40,.75)*.5*softbox(d,normalize(vec3(.5,-.35,.8)),vec3(0,1,0),vec2(.7,.6),s+.5);
  vec3 sn=normalize(vec3(sin(uSweep),.25*sin(uSweep),cos(uSweep)));
  c+=vec3(1.)*5.*softbox(d,sn,normalize(vec3(.35,1.,0.)),vec2(.05,3.),s*.6);
  return c*uEnv;
}
vec3 point(vec3 P, vec3 N, vec3 V, vec3 alb, vec3 F0, float r){
  vec3 l=uL-P; float d2=dot(l,l); l/=sqrt(d2); float nl=max(dot(N,l),0.); vec3 h=normalize(l+V); float nh=max(dot(N,h),0.), nv=max(dot(N,V),.05), a=r*r+.02, a2=a*a;
  float D=a2/(3.14159*pow(nh*nh*(a2-1.)+1.,2.)), k=a*.5, G=1./((nl*(1.-k)+k)*(nv*(1.-k)+k)*4.); vec3 F=F0+(1.-F0)*pow(1.-max(dot(h,V),0.),5.);
  return uLCol*uLI*nl/(d2+.03)*(alb*(1.-F0)*.318+F*min(D*G,40.));
}`;
export const lightUniforms = () => ({ uL: { value: new THREE.Vector3() }, uLCol: { value: GREEN.clone() }, uLI: { value: 0 }, uFog: { value: 0 }, uSweep: { value: -3 }, uEnv: { value: 1 }, uRim: { value: 1 } });

/** Материал блоков логотипа: тёмный металл → белый, с «начинкой» каньона на боковых гранях */
export function slab(shared, o = {}) {
  return new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3, side: THREE.DoubleSide, defines: o.instanced ? { INST: 1 } : {},
    uniforms: Object.assign({ uLen: { value: 0 }, uHalf: { value: .15 }, uDetail: { value: 0 }, uGate: { value: 1 }, uWhite: { value: 0 }, uWaveC: { value: new THREE.Vector3() }, uWaveR: { value: -1 }, uBase: { value: new THREE.Color(.035, .032, .055) }, uEndCol: { value: new THREE.Color(1, 1, 1) }, uFlat: { value: 0 }, uHeat: { value: 0 }, uHeatCol: { value: new THREE.Color(1, 1, 1) }, uRough: { value: .28 }, uClip: { value: new THREE.Vector4(0, 0, 0, 1) }, uAlpha: { value: 1 } }, shared, o.uniforms || {}),
    vertexShader: `
      uniform float uLen,uHalf; out vec3 vP,vN,vO; 
      #ifdef INST
      in vec3 iCol; out vec3 vC;
      #endif
      void main(){ vec3 p=position; if(p.z<-uHalf) p.z-=uLen; vO=p; vec4 w=vec4(p,1.); vec3 n=normal;
      #ifdef INST
        w=instanceMatrix*w; n=mat3(instanceMatrix)*n; vC=iCol;
      #endif
        w=modelMatrix*w; vP=w.xyz; vN=normalize(mat3(modelMatrix)*n); gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: COMMON + LIGHTS + `
      uniform float uGate,uDetail,uWhite,uWaveR,uFlat,uHeat,uRough; uniform vec3 uWaveC,uBase,uEndCol,uHeatCol; uniform vec4 uClip;
      in vec3 vP,vN,vO; out vec4 o;
      #ifdef INST
      in vec3 vC;
      #endif
      void main(){
        if(dot(vec4(vP,1.),uClip)<0.) discard;
        vec3 V=normalize(cameraPosition-vP), N=normalize(vN); if(dot(N,V)<0.) N=-N; float dist=length(cameraPosition-vP);
        float white=uWhite, edge=0.;
        if(uWaveR>=0.){ float d=length(vP-uWaveC)+ (fbm(vP*5.)-.5)*.35; white=max(white,smoothstep(uWaveR,uWaveR-.12,d)); edge=exp(-pow((d-uWaveR)/.05,2.)); }
        vec3 endc=uEndCol;
        #ifdef INST
        endc=vC;
        #endif
        vec3 alb=mix(uBase,endc*.92,white); float metal=mix(.85,.0,white), rough=mix(uRough,.3,white); vec3 em=vec3(0.);
        // микрорельеф
        float br=vn(vec3(vO.xy*vec2(90.,7.),vO.z*7.)); rough+=(br-.5)*.10*(1.-white);
        float side=smoothstep(.7,.3,abs(vN.z));
        if(uDetail>0. && side>0.){
          vec2 T=normalize(vec2(-vN.y,vN.x)+1e-5); float s=dot(vO.xy,T), z=vO.z;
          float row=floor(s*9.); float off=h11(row*3.7+vN.x*9.); vec2 q=vec2(z*.9+off*7.,s*9.); vec2 id=floor(q), f=fract(q);
          float hh=h21(id+floor(vN.xy*13.)); 
          float gz=min(f.x,1.-f.x)/.9, gs=min(f.y,1.-f.y)/9.; float groove=smoothstep(.0,.012,gz)*smoothstep(.0,.0045,gs);
          rough=mix(rough,mix(.10,.55,hh),uDetail*.9); alb=mix(alb,alb*mix(.35,1.8,h21(id+3.1)),uDetail); alb*=mix(1.,groove,uDetail*.9);
          N=normalize(N+(vec3(h21(id+1.7),h21(id+5.3),h21(id+9.1))-.5)*.10*uDetail);
          float back=uL.z-z, near=exp(-abs(back)*.55), after=back>0.?max(exp(-back*.16),.34):0.;
          float ln=smoothstep(.0035,.0012,abs(f.y-.5)/9.)*step(.80,h11(row*1.31+4.)); 
          em+=mix(vec3(.35,.25,1.5),GREEN*1.6,step(.5,h11(row*7.7)))*ln*(near*5.+after*1.6)*uDetail*(.12+.88*uGate);
          float gate=abs(fract(z/4.+.5)-.5)*4.; float gl=smoothstep(.016,.006,gate)*uGate*smoothstep(.3,1.6,dist);
          em+=mix(vec3(.75,.85,1.3),GREEN*1.4,step(.5,fract(floor(z/4.+.5)*.5)))*gl*(near*9.+after*4.)*uDetail;
          float dots=step(.93,hh)*smoothstep(.12,.05,length((f-.5)*vec2(3.,1.))); em+=vec3(.9,.95,1.2)*dots*(near*4.+after)*uDetail;
        }
        vec3 F0=mix(vec3(.04),alb+.18*(1.-white),metal), R=reflect(-V,N); float fr=pow(1.-max(dot(N,V),0.),5.);
        vec3 F=F0+(max(vec3(1.-rough),F0)-F0)*fr;
        vec3 c=env(R,rough)*F*mix(1.6,.55,white);
        float amb=.62+.38*N.y+.35*max(dot(N,normalize(vec3(.4,.5,.8))),0.); c+=alb*(1.-metal)*amb*mix(vec3(.05),vec3(.84,.85,.95),white)*uEnv;
        c+=point(vP,N,V,alb*(1.-metal*.7),F0,max(rough,.12));
        #ifdef INST
        c*=mix(.34,1.12,smoothstep(-.6,.95,dot(N,normalize(vec3(-.45,.65,.6)))));
        #endif
        vec3 fl=endc*(1.04+.02*N.y)*mix(.55,1.,smoothstep(.2,.95,abs(vN.z)+max(N.y,0.)*.5)); c=mix(c,fl+env(R,rough)*.035,uFlat*white);
        c+=em+edge*(GREEN*5.+vec3(1.5))+uHeat*uHeatCol;
        vec3 rd=-V; float fog=1.-exp(-dist*uFog); c=mix(c,INDIGO*.12,fog);
        c+=uLCol*uLI*uFog*.32*scatter(cameraPosition,rd,dist,uL);
        o=vec4(c,1.);
      }`,
  });
}

/** Осколок: изумрудное «стекло», светится изнутри */
export function gem(shared, o = {}) {
  return new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3, side: THREE.DoubleSide, uniforms: Object.assign({ uGlow: { value: 1 }, uFlat: { value: 0 }, uHot: { value: 0 }, uEnvMul: { value: 1 } }, shared, o),
    vertexShader: `out vec3 vP,vN,vO; void main(){ vO=position; vec4 w=modelMatrix*vec4(position,1.); vP=w.xyz; vN=normalize(mat3(modelMatrix)*normal); gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: COMMON + LIGHTS + `
      uniform float uGlow,uFlat,uHot,uEnvMul; in vec3 vP,vN,vO; out vec4 o;
      void main(){ vec3 V=normalize(cameraPosition-vP), N=normalize(vN); if(dot(N,V)<0.) N=-N; float dist=length(cameraPosition-vP);
        float nv=max(dot(N,V),0.), fr=pow(1.-nv,4.); vec3 R=reflect(-V,N), T=refract(-V,N,.66);
        float inner=fbm(vO*4.+T*2.2)*.9+pow(max(0.,1.-abs(dot(T.xy,vec2(.7,.7)))),3.)*.35;
        float facet=smoothstep(.98,.6,abs(vN.z));
        vec3 c=GREEN*(.05+inner*.6)*uGlow + uEnvMul*(env(T,.12)*GREEN*.5 + env(R,.05)*(.05+.95*fr)) + GREEN*facet*(.25+1.5*uGlow) + vec3(.8,1.,.9)*fr*uGlow*.8;
        { vec3 q=mat3(.36,.48,-.8,-.8,.6,0.,.48,.64,.6)*(vO*4.+T*1.3); vec3 id=floor(q); vec3 nn=normalize(vec3(h31(id),h31(id+7.3),h31(id+13.7))-.5); float k=pow(max(dot(reflect(T,nn),normalize(vec3(-.3,.8,.5))),0.),4.); vec3 f3=min(fract(q),1.-fract(q)); float ed=smoothstep(.05,.0,min(f3.x,min(f3.y,f3.z))); c+=GREEN*(k*1.6+ed*.35)*(.35+uGlow)+vec3(.7,1.,.85)*k*k*.3; c*=.62+.5*k+.25*smoothstep(-.2,.0,vO.z); }
        vec3 fl=GREEN*(1.+.06*N.y)*mix(.72,1.,smoothstep(.2,.95,abs(vN.z)+max(N.y,0.)*.5))+env(R,.2)*.03; c=mix(c,fl,uFlat); c+=uHot*(GREEN*2.+.6);
        c+=uLCol*uLI*uFog*.32*scatter(cameraPosition,-V,dist,uL)*(1.-uFlat); o=vec4(c,1.); }`,
  });
}

/** Фон-купол: туман, бренд-градиент, лучи из-за логотипа */
export function dome(shared) {
  const m = new THREE.Mesh(new THREE.SphereGeometry(150, 32, 16), new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3, side: THREE.BackSide, depthWrite: false, depthTest: false, uniforms: Object.assign({ uBg: { value: 0 }, uTime: { value: 0 }, uHalo: { value: 0 }, uHaloC: { value: new THREE.Vector3(0, 0, -1) }, uHaze: { value: 1 } }, shared),
    vertexShader: `out vec3 vD; void main(){ vD=position; gl_Position=projectionMatrix*viewMatrix*vec4(position+cameraPosition,1.); }`,
    fragmentShader: COMMON + LIGHTS + `uniform float uBg,uTime,uHalo,uHaze; uniform vec3 uHaloC; in vec3 vD; out vec4 o;
      void main(){ vec3 d=normalize(vD); vec3 c=INDIGO*.16*(1.+1.5*exp(-abs(d.y)*3.)*uHaze);
        vec3 hd=normalize(uHaloC-cameraPosition); float a=acos(clamp(dot(d,hd),-1.,1.));
        vec3 x=normalize(cross(vec3(0,1,0),hd)), y=cross(hd,x); vec2 p=vec2(dot(d,x),dot(d,y)); float ang=atan(p.y,p.x);
        float hz=fbm(vec3(d.xy*7.,uTime*.12)+vec3(uTime*.08,0.,0.));
        vec3 g=INDIGO*mix(1.35,.6,smoothstep(0.,.55,a)); c=mix(c,g,uBg); c*=1.+(hz-.45)*1.2*uHaze;
        float rays=.55+.45*vn(vec3(cos(ang)*5.,sin(ang)*5.,uTime*.35)); rays*=.6+.4*vn(vec3(cos(ang)*17.,sin(ang)*17.,uTime*.5));
        c+=uHalo*(mix(vec3(.35,.25,1.2),GREEN,.25))*rays*exp(-a*7.)*1.3; c+=uHalo*vec3(.6,.7,1.2)*exp(-a*a*160.)*.5;
        c+=uLCol*uLI*uFog*.32*scatter(cameraPosition,d,40.,uL); o=vec4(max(c,0.),1.); }`,
  }));
  m.frustumCulled = false; m.renderOrder = -10; return m;
}

/** Штрихи-искры: положение считается в вершинном шейдере, вытянуты вдоль скорости */
export function streaks(n, posFn, uniforms, colorFn, attrs) {
  const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, 0, 0, 1, 0, 0, 1, 1, 0, -1, 1, 0]), 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = n;
  for (const k in attrs) { const s = attrs[k][0], a = new Float32Array(n * s); for (let i = 0; i < n; i++) a.set(attrs[k][1](i), i * s); g.setAttribute(k, new THREE.InstancedBufferAttribute(a, s)); }
  const decl = Object.keys(attrs).map(k => `in ${attrs[k][0] === 1 ? 'float' : 'vec' + attrs[k][0]} ${k};`).join('');
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: Object.assign({ uT: { value: 0 }, uAsp: { value: 16 / 9 }, uW: { value: .002 }, uTrail: { value: .03 }, uGain: { value: 1 } }, uniforms),
    vertexShader: COMMON + decl + `uniform float uT,uAsp,uW,uTrail,uGain; out vec2 vq; out vec4 vCol; ${posFn} ${colorFn}
      void main(){ vec3 A=pos(uT), B=pos(uT-uTrail); vec4 a=projectionMatrix*viewMatrix*vec4(A,1.), b=projectionMatrix*viewMatrix*vec4(B,1.); vCol=color(uT)*uGain; vq=position.xy;
        if(a.w<.02||b.w<.02||vCol.a<=0.){ gl_Position=vec4(2.,2.,2.,1.); return; }
        vec2 pa=a.xy/a.w*vec2(uAsp,1.), pb=b.xy/b.w*vec2(uAsp,1.); vec2 d=pa-pb; float l=length(d); d=l>1e-5?d/l:vec2(0,1); float w=uW*size()*clamp(3./a.w,.25,5.); 
        vec4 c=mix(b,a,position.y); vec2 off=(vec2(-d.y,d.x)*position.x+d*(position.y*2.-1.))*w/vec2(uAsp,1.); c.xy+=off*c.w; gl_Position=c; }`,
    fragmentShader: `precision highp float; in vec2 vq; in vec4 vCol; out vec4 o; void main(){ float a=exp(-vq.x*vq.x*4.)*smoothstep(0.,.6,vq.y)*smoothstep(1.,.85,vq.y); o=vec4(vCol.rgb*a*vCol.a,1.); }`,
  }));
  m.frustumCulled = false; m.renderOrder = 20; return m;
}
export function additive(fs, uniforms, geo = new THREE.PlaneGeometry(2, 2)) {
  const m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms, vertexShader: `out vec2 vq; out vec3 vP; void main(){ vq=uv*2.-1.; vec4 w=modelMatrix*vec4(position,1.); vP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`, fragmentShader: COMMON + `in vec2 vq; in vec3 vP; out vec4 o; ${fs}` }));
  m.frustumCulled = false; m.renderOrder = 15; return m;
}
