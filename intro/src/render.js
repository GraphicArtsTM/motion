/* Рендер: node src/render.js [1|2|all] [--4k] [--test]
   Кадры считаются параллельно на всех ядрах, motion blur — честный (накопление подкадров). */
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads');
const os = require('os'), fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..');

if (!isMainThread) {
  const { createCanvas } = require('@napi-rs/canvas');
  for (const f of ['core', 'logo', 'intro1', 'intro2']) require('./' + f + '.js');
  const GA = globalThis.GA, { id, W, H, fps } = workerData, it = GA.intros.find((x) => x.id === id);
  const cv = createCanvas(W, H), c = cv.getContext('2d'), n = W * H, RB = new Uint32Array(n), G = new Uint32Array(n);
  /* зерно + дизеринг: убирает полосы на тёмных градиентах */
  const NZ = 1 << 20, noise = new Float32Array(NZ); for (let i = 0; i < NZ; i++) noise[i] = Math.random() + Math.random() * 1.4 - 0.7;
  parentPort.on('message', (f) => {
    const s = Math.max(1, it.samples(f / fps)); RB.fill(0); G.fill(0);
    for (let k = 0; k < s; k++) {
      c.setTransform(1, 0, 0, 1, 0, 0); c.globalAlpha = 1; c.globalCompositeOperation = 'source-over'; c.fillStyle = '#000'; c.fillRect(0, 0, W, H);
      c.save(); c.scale(W / 1920, H / 1080); it.draw(c, (f + (0.5 * (k + 0.5)) / s) / fps); c.restore();
      const d = c.getImageData(0, 0, W, H).data, p = new Uint32Array(d.buffer, d.byteOffset, n);
      for (let i = 0; i < n; i++) { const v = p[i]; RB[i] += v & 0xff00ff; G[i] += (v >>> 8) & 255; }
    }
    const out = new Uint8ClampedArray(n * 3), q = 1 / s; let z = (Math.random() * NZ) | 0;
    for (let i = 0, j = 0; i < n; i++, j += 3) { const v = RB[i], e = noise[z]; z = (z + 1) & (NZ - 1); out[j] = Math.floor((v & 0xffff) * q + e); out[j + 1] = Math.floor(G[i] * q + e); out[j + 2] = Math.floor((v >>> 16) * q + e); }
    parentPort.postMessage([f, out], [out.buffer]);
  });
} else {
  const { spawn } = require('child_process');
  const args = process.argv.slice(2), K4 = args.includes('--4k'), TEST = args.includes('--test'), pick = args.find((a) => /^[12]$/.test(a));
  for (const f of ['core', 'logo', 'intro1', 'intro2']) require('./' + f + '.js');
  const GA = globalThis.GA, fps = GA.FPS, [W, H] = K4 ? [3840, 2160] : TEST ? [640, 360] : [1920, 1080];
  const ffmpeg = process.env.FFMPEG || require('@ffmpeg-installer/ffmpeg').path;
  const nW = Math.max(1, Math.min(K4 ? 8 : 16, os.cpus().length - 1, Math.floor(os.totalmem() / (K4 ? 1.2e9 : 4e8))));

  const run = (it) => new Promise((ok, bad) => {
    const wav = path.join(ROOT, 'audio', it.id + '.wav'); if (!fs.existsSync(wav)) require('./audio.js')(it.id, path.join(ROOT, 'audio'));
    const dir = path.join(ROOT, 'output'); fs.mkdirSync(dir, { recursive: true });
    const out = path.join(dir, `GraphicArts_${it.id}_${H}p60${TEST ? '_test' : ''}.mp4`), tmp = out.replace(/\.mp4$/, '.part.mp4'), total = Math.round(it.dur * fps);
    const ff = spawn(ffmpeg, ['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', `${W}x${H}`, '-r', String(fps), '-i', 'pipe:0', '-i', wav,
      '-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p', '-c:v', 'libx264', '-preset', TEST ? 'veryfast' : 'slow', '-crf', K4 ? '16' : '14', '-profile:v', 'high', '-x264-params', 'aq-mode=3:aq-strength=0.9',
      '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv', '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', '-t', String(total / fps), tmp], { stdio: ['pipe', 'inherit', 'inherit'] });
    const t0 = Date.now(), ws = [], ready = new Map(), idle = []; let next = 0, write = 0, busy = false, dead = false;
    const stop = (e) => { if (dead) return; dead = true; ws.forEach((w) => w.terminate()); try { ff.kill(); } catch {} bad(e); };
    ff.on('error', stop); ff.stdin.on('error', (e) => stop(e));
    ff.on('close', (code) => { if (dead) return; ws.forEach((w) => w.terminate()); if (code) return bad(new Error('ffmpeg: код ' + code)); fs.renameSync(tmp, out); process.stdout.write(`\r  Готово за ${((Date.now() - t0) / 1000).toFixed(0)} c -> output/${path.basename(out)}            \n`); ok(out); });
    const feed = () => { while (idle.length && next < total && next - write < nW * 3) idle.pop().postMessage(next++); };
    const flush = () => {
      if (busy || dead) return;
      while (ready.has(write)) {
        const b = ready.get(write); ready.delete(write++); const el = (Date.now() - t0) / 1000, k = write / total;
        if (write % 5 === 0 || write === total) process.stdout.write(`\r  [${'#'.repeat(Math.round(k * 30)).padEnd(30, '.')}] ${(k * 100).toFixed(0).padStart(3)}%  кадр ${write}/${total}  осталось ~${Math.ceil(el / k - el)} c   `);
        if (!ff.stdin.write(Buffer.from(b.buffer, b.byteOffset, b.byteLength))) { busy = true; ff.stdin.once('drain', () => { busy = false; flush(); feed(); }); break; }
      }
      if (write === total && !busy) ff.stdin.end();
    };
    for (let i = 0; i < nW; i++) { const w = new Worker(__filename, { workerData: { id: it.id, W, H, fps } }); w.on('error', stop); w.on('message', ([f, b]) => { ready.set(f, b); idle.push(w); flush(); feed(); }); ws.push(w); idle.push(w); }
    feed();
  });
  (async () => {
    console.log(`\n  GraphicArts intro  |  ${W}x${H}, ${fps} fps  |  потоков: ${nW}\n`);
    for (const [i, it] of GA.intros.entries()) if (!pick || +pick === i + 1) { console.log('  ' + it.title); await run(it); console.log(''); }
    console.log('  Всё готово! Ролики лежат в папке output.\n');
  })().catch((e) => { console.error('\n\n  ОШИБКА: ' + (e && e.message || e) + '\n'); process.exit(1); });
}
