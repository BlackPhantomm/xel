// The page itself, in a browser without a window, on the made-up data of index.html?demo: keys and the mouse as a
// player uses them. `CHROME=path/to/chrome node tests/page.test.mjs` (Chrome or Edge).
import { mkdtempSync, rmSync, readFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { spawn } from 'node:child_process';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const chrome = process.env.CHROME;
if (!chrome) { console.error('Set CHROME to a Chrome or Edge program.'); process.exit(2); }
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

const profile = mkdtempSync(join(tmpdir(), 'xelpage-'));
const browser = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
  '--no-first-run', '--window-size=1920,1080', 'about:blank'], { stdio: 'ignore' });
let socket;
try {
  let port;
  for (let i = 0; i < 100 && !port; i++) {
    await sleep(100);
    const file = join(profile, 'DevToolsActivePort');
    if (existsSync(file)) port = readFileSync(file, 'utf8').split('\n')[0];
  }
  if (!port) throw new Error('the browser never opened');
  const target = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === 'page');
  socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  let next = 0;
  const waiting = new Map();
  socket.addEventListener('message', ({ data }) => {
    const m = JSON.parse(data);
    if (waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
  });
  const send = (method, params = {}) => new Promise((done, fail) => {
    const id = ++next;
    waiting.set(id, (m) => (m.error ? fail(new Error(`${method}: ${m.error.message}`)) : done(m.result)));
    socket.send(JSON.stringify({ id, method, params }));
  });
  const page = async (expression) => {
    const r = await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description ?? r.exceptionDetails.text);
    return r.result.value;
  };
  const KEY = { Enter: 13, ArrowDown: 40, ArrowUp: 38 };
  const key = async (name) => {
    await send('Input.dispatchKeyEvent', { type: 'keyDown', key: name, code: name, windowsVirtualKeyCode: KEY[name], text: name === 'Enter' ? '\r' : undefined });
    await send('Input.dispatchKeyEvent', { type: 'keyUp', key: name, code: name, windowsVirtualKeyCode: KEY[name] });
    await sleep(50);
  };
  const pointAt = async (selector) => {
    const [x, y] = await page(`(() => { const r = document.querySelector(${JSON.stringify(selector)}).getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; })()`);
    await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y });
    await sleep(50);
  };
  // The citizen ids the page asked to play.
  const played = () => page(`window.demo.posts.filter(([route]) => route === 'characterSelect').map(([, body]) => body.citizenid)`);
  const people = async () => page(`window.demo.people.map((p) => p.citizenid)`);
  const open = async (screen) => {
    await send('Page.enable');
    await send('Page.navigate', { url: `${pathToFileURL(join(root, 'resources/xel_core/ui/index.html'))}?demo=${screen}&clean` });
    for (let i = 0; i < 50; i++) {
      await sleep(100);
      if (await page(`document.activeElement?.matches?.('#characters .row') === true`).catch(() => false)) return;
    }
    throw new Error('the list never had the focus');
  };

  let failed = 0;
  const cases = [
    ['Enter plays the chosen one', async (ids) => { await key('Enter'); return [ids[0]]; }],
    ['Down then Enter plays the next one, in one press', async (ids) => { await key('ArrowDown'); await key('Enter'); return [ids[1]]; }],
    ['Enter plays the one the mouse points at, not the one chosen before', async (ids) => {
      await pointAt('#characters .row[data-index="2"]'); await key('Enter'); return [ids[2]];
    }],
    ['Enter after the focus fell on nothing still plays the chosen one', async (ids) => {
      await page(`document.activeElement.blur(), document.body.focus(), 0`); await key('Enter'); return [ids[0]];
    }],
  ];
  for (const [name, run] of cases) {
    try {
      await open('characters');
      const ids = await people();
      const want = await run(ids);
      const got = await played();
      if (JSON.stringify(got) !== JSON.stringify(want)) throw new Error(`played ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`);
      console.log(`ok   ${name}`);
    } catch (e) {
      failed++;
      console.log(`FAIL ${name}: ${e.message}`);
    }
  }
  console.log(`${cases.length - failed} passed, ${failed} failed`);
  process.exitCode = failed ? 1 : 0;
} finally {
  socket?.close();
  browser.kill();
  await sleep(300);
  try { rmSync(profile, { recursive: true, force: true }); } catch {}
}
