// Рендер интро: браузер (GPU) рисует кадры → ffmpeg кодирует mp4 со звуком.
//   node render.mjs                 оба варианта, 1920×1080, 60 fps
//   node render.mjs --4k            3840×2160
//   node render.mjs --only 1        только один вариант
//   node render.mjs --samples 64    качество размытия/сглаживания (по умолчанию 48)
//   node render.mjs --preview       живой просмотр в браузере
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const has = k => process.argv.includes('--' + k);
const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; };
const W = +arg('width', has('4k') ? 3840 : 1920), H = Math.round(W * 9 / 16), FPS = +arg('fps', 60);
const SAMPLES = +arg('samples', 48), OUT = path.resolve(arg('out', path.join(root, 'OUTPUT')));
const NAMES = { 1: 'GraphicArts_Intro_1_Monolith', 2: 'GraphicArts_Intro_2_Evolution' };
const say = s => process.stdout.write(s + '\n');

// ---------- локальный сервер ----------
const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wav': 'audio/wav' };
let sink = null;
const server = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x');
  if (q.method === 'POST' && u.pathname === '/frame') {
    const parts = []; q.on('data', d => parts.push(d));
    q.on('end', async () => { try { await sink(Buffer.concat(parts), +u.searchParams.get('i')); r.end('ok'); } catch (e) { r.statusCode = 500; r.end(String(e)); } });
    return;
  }
  const p = u.pathname === '/' ? '/src/index.html' : u.pathname;
  const f = path.normalize(path.join(root, p));
  if (!f.startsWith(root + path.sep) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { r.statusCode = 404; return r.end(); }
  const size = fs.statSync(f).size, type = MIME[path.extname(f)] || 'application/octet-stream';
  const m = /bytes=(\d+)-(\d*)/.exec(q.headers.range || '');
  if (m) { const a = +m[1], b = m[2] ? +m[2] : size - 1; r.writeHead(206, { 'Content-Type': type, 'Content-Range': `bytes ${a}-${b}/${size}`, 'Content-Length': b - a + 1, 'Accept-Ranges': 'bytes' }); return fs.createReadStream(f, { start: a, end: b }).pipe(r); }
  r.writeHead(200, { 'Content-Type': type, 'Content-Length': size, 'Accept-Ranges': 'bytes' }); fs.createReadStream(f).pipe(r);
});
await new Promise(r => server.listen(0, '127.0.0.1', r));
const url = `http://127.0.0.1:${server.address().port}/src/index.html`;

if (has('preview')) {
  say(`\n  Предпросмотр: ${url}?preview\n  Чтобы закончить — закройте это окно.\n`);
  const [c, a] = process.platform === 'win32' ? ['cmd', ['/c', 'start', '', `${url}?preview`]] : process.platform === 'darwin' ? ['open', [`${url}?preview`]] : ['xdg-open', [`${url}?preview`]];
  spawn(c, a, { stdio: 'ignore' }).on('error', () => {});
} else {
  try { await main(); process.exit(0); } catch (e) { say('\n  ОШИБКА: ' + (e.stack || e)); process.exit(1); }
}

// ---------- браузер ----------
function findBrowser() {
  if (process.env.CHROME_PATH) return process.env.CHROME_PATH;
  const E = process.env, c = [];
  if (process.platform === 'win32') for (const b of [E.PROGRAMFILES, E['PROGRAMFILES(X86)'], E.LOCALAPPDATA]) if (b) c.push(path.join(b, 'Google/Chrome/Application/chrome.exe'));
  if (process.platform === 'win32') for (const b of [E['PROGRAMFILES(X86)'], E.PROGRAMFILES]) if (b) c.push(path.join(b, 'Microsoft/Edge/Application/msedge.exe'));
  if (process.platform === 'darwin') c.push('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge');
  if (process.platform === 'linux') c.push('/opt/pw-browsers/chromium', '/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser');
  return c.find(f => fs.existsSync(f));
}
async function downloadBrowser() {
  say('  Chrome/Edge не найден — скачиваю Chrome (один раз)...');
  const B = await import('@puppeteer/browsers'), cacheDir = path.join(root, '.tools', 'browser');
  const platform = B.detectBrowserPlatform(), buildId = await B.resolveBuildId('chrome', platform, 'stable');
  return (await B.install({ browser: 'chrome', buildId, cacheDir })).executablePath;
}

async function main() {
  const { default: puppeteer } = await import('puppeteer-core');
  const ffmpeg = process.env.FFMPEG_PATH || (await import('@ffmpeg-installer/ffmpeg')).default.path;
  if (process.platform !== 'win32') try { fs.chmodSync(ffmpeg, 0o755); } catch {}
  const exe = findBrowser() || await downloadBrowser();
  say(`  Браузер: ${exe}`);
  const gl = process.platform === 'win32' ? ['--use-angle=d3d11'] : process.platform === 'darwin' ? ['--use-angle=metal'] : ['--no-sandbox', '--enable-unsafe-swiftshader'];
  const browser = await puppeteer.launch({ executablePath: exe, headless: true, protocolTimeout: 0, args: [...gl, '--ignore-gpu-blocklist', '--enable-gpu', '--force_high_performance_gpu', '--disable-gpu-watchdog', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--mute-audio'] });
  try {
    fs.mkdirSync(OUT, { recursive: true });
    for (const v of arg('only', '1,2').split(',')) await film(browser, ffmpeg, v);
  } finally { await browser.close().catch(() => {}); }
  say(`\n  ГОТОВО! Видео лежат в папке:\n  ${OUT}\n`);
}

async function film(browser, ffmpeg, v) {
  const page = await browser.newPage();
  let pageErr = null;
  page.on('pageerror', e => { pageErr = e; say('  [page] ' + e.message); });
  page.on('console', m => { if (m.type() === 'error') say('  [console] ' + m.text()); });
  await page.goto(url); await page.waitForFunction('window.setup');
  const info = await page.evaluate((...a) => window.setup(...a), v, W, H, SAMPLES, FPS);
  if (!info.float) throw new Error('Видеокарта/драйвер не поддерживает float-текстуры WebGL2. Обновите драйвер.');
  const stills = arg('stills');
  const total = Math.round(info.duration * FPS), from = Math.round(+arg('from', 0) * FPS), to = Math.min(total, Math.round(+arg('to', info.duration) * FPS));
  say(`\n  ${NAMES[v]}  ${W}x${H} ${FPS}fps  кадров: ${to - from}\n  Видеокарта: ${info.gpu}`);
  if (/swiftshader|basic render|llvmpipe/i.test(info.gpu)) {
    say('  Внимание: видеокарта не найдена, рендер пойдёт на процессоре — это намного дольше.');
    if (!has('samples')) { await page.evaluate(() => window.setSamples(16)); say('  Качество размытия снижено до 16 субкадров, чтобы ускорить рендер.'); }
  }

  const raw = ['-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', `${W}x${H}`, '-r', String(FPS), '-i', '-'];
  if (stills) {
    sink = (b, i) => new Promise((ok, no) => { const p = spawn(ffmpeg, ['-y', '-loglevel', 'error', ...raw, '-vf', 'vflip', '-frames:v', '1', path.join(OUT, `v${v}_${(i / FPS).toFixed(2).padStart(5, '0')}.png`)], { stdio: ['pipe', 'inherit', 'inherit'] }); p.on('close', c => c ? no('ffmpeg') : ok()); p.stdin.end(b); });
    for (const s of stills.split(',')) { const f = Math.round(+s * FPS); await page.evaluate((a, b) => window.renderRange(a, b), f, f + 1); }
    await page.close(); return;
  }
  const file = path.join(OUT, `${NAMES[v]}_${H}p${FPS}.mp4`), tmp = file.replace(/\.mp4$/, '.part.mp4'), wav = path.join(root, 'audio', `v${v}.wav`);
  const len = (to - from) / FPS;
  const ff = spawn(ffmpeg, ['-y', '-loglevel', 'error', ...raw, '-ss', String(from / FPS), '-i', wav, '-map', '0:v', '-map', '1:a',
    '-vf', 'vflip,scale=in_range=pc:out_range=tv:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,format=yuv420p',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', arg('crf', '14'), '-profile:v', 'high', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv',
    '-c:a', 'aac', '-b:a', '320k', '-ar', '48000', '-t', String(len), '-movflags', '+faststart', tmp], { stdio: ['pipe', 'inherit', 'inherit'] });
  let dead = null; const closed = new Promise(r => ff.on('close', c => { dead = c; r(c); }));
  ff.on('error', e => { dead = e; }); ff.stdin.on('error', () => {});
  const t0 = Date.now(); let n = 0;
  sink = async b => {
    if (dead !== null) throw new Error('ffmpeg остановился');
    if (!ff.stdin.write(b)) await Promise.race([new Promise(r => ff.stdin.once('drain', r)), closed]);
    n++; const el = (Date.now() - t0) / 1000, left = el / n * (to - from - n), pc = n / (to - from), bar = Math.round(pc * 30);
    process.stdout.write(`\r  [${'#'.repeat(bar)}${'.'.repeat(30 - bar)}] ${(pc * 100).toFixed(0).padStart(3)}%  осталось ~${Math.floor(left / 60)}:${String(Math.floor(left % 60)).padStart(2, '0')}   `);
  };
  for (let f = from; f < to; f += 30) { await page.evaluate((a, b) => window.renderRange(a, b), f, Math.min(to, f + 30)); if (pageErr) throw pageErr; }
  ff.stdin.end(); const code = await closed; if (code) throw new Error('ffmpeg завершился с кодом ' + code);
  fs.rmSync(file, { force: true }); fs.renameSync(tmp, file); await page.close();
  say(`\n  Сохранено: ${file}`);
}
