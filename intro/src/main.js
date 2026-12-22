import { Engine } from './core.js';
const load = v => import(`./film${v}.js`).then(m => new m.Film());
const cv = document.getElementById('c');
let eng, film, buf, FPS = 60;

window.setup = async (v, w, h, samples, fps) => {
  cv.width = w; cv.height = h; FPS = fps;
  film = await load(v); eng = new Engine(cv, w, h, samples); await film.init(eng); buf = new Uint8Array(w * h * 4);
  const gl = eng.r.getContext(), e = gl.getExtension('WEBGL_debug_renderer_info');
  return { duration: film.duration, gpu: e ? gl.getParameter(e.UNMASKED_RENDERER_WEBGL) : '?', float: !!gl.getExtension('EXT_color_buffer_float') };
};
window.setSamples = n => { eng.samples = n; };
// Рисует кадры [from, to) и отдаёт сырые пиксели локальному серверу
window.renderRange = async (from, to) => {
  let pending = Promise.resolve();
  for (let f = from; f < to; f++) {
    eng.frame(film, f, FPS); eng.read(buf);
    const body = buf.slice(); await pending;
    pending = fetch('/frame?i=' + f, { method: 'POST', body }).then(r => { if (!r.ok) throw new Error('frame ' + f); });
  }
  await pending;
};
// Живой предпросмотр (кнопки) — только при открытии с ?preview
if (location.search.includes('preview')) {
  const ui = document.getElementById('ui'); ui.hidden = false;
  ui.onclick = async e => {
    const v = e.target.dataset.v; if (!v) return; ui.hidden = true;
    if (eng) { location.href = `?preview&v=${v}`; return; }
    await window.setup(v, 1280, 720, 4, 60);
    const au = new Audio(`/audio/v${v}.wav`); await new Promise(r => { au.oncanplaythrough = r; au.onerror = r; au.load(); }); eng.frame(film, 0, 60); await au.play().catch(() => {});
    const t0 = performance.now();
    (function loop() { const t = au.paused && !au.ended ? (performance.now() - t0) / 1000 : au.currentTime; if (t >= film.duration - .02 || au.ended) { ui.hidden = false; return; } eng.frame(film, Math.floor(t * 60), 60); requestAnimationFrame(loop); })();
  };
}
