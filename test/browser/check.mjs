// check.mjs: end-to-end checks of the guest page, the trunk page and
// the listen page, in headless Chromium with a fake camera and a test
// tone for a microphone. README.md says how to set up and run them.
//
//   SHIP=http://localhost:8110 CODE=<+code> BROWSER=/usr/bin/chromium \
//     node check.mjs [guest|video|page|join|listen|all]
//
// It signs in as the owner, opens a party line 'browser-check' with a
// permanent link of the same name, and closes both at the end. Each
// check prints ok or BAD; the run ends PASS or FAIL.
import { writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import puppeteer from 'puppeteer-core';

const { SHIP, CODE, BROWSER, LISTEN } = process.env;
if (!SHIP || !CODE || !BROWSER) {
  console.error('set SHIP, CODE and BROWSER; see README.md');
  process.exit(2);
}
const only = process.argv[2] || 'all';
const LINE = 'browser-check';
const LINK = `${SHIP}/apps/trunk/guest/${LINE}`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failed = 0;
const check = (name, ok, info) => {
  if (!ok) failed++;
  console.log(ok ? 'ok ' : 'BAD', name, ok || info === undefined ? '' : JSON.stringify(info));
};

// A 440 Hz tone, 0.7 s on and 0.3 s off, like speech. Chrome's own fake
// microphone beeps too briefly for a level meter to catch.
function tone() {
  const rate = 48000, secs = 30, n = rate * secs;
  const b = Buffer.alloc(44 + n * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2, 4); b.write('WAVEfmt ', 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2, 28); b.writeUInt16LE(2, 32);
  b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) {
    const t = i / rate;
    const v = t % 1 < 0.7 ? Math.round(0.3 * 32767 * Math.sin(2 * Math.PI * 440 * t)) : 0;
    b.writeInt16LE(v, 44 + i * 2);
  }
  const f = join(tmpdir(), 'trunk-check-tone.wav');
  writeFileSync(f, b);
  return f;
}
// On macOS Chrome and Brave can capture silence from the WAV file.
// Their built-in fake microphone produces an audible signal there.
const wav = process.platform === 'darwin' ? null : tone();

const browsers = [];
async function page() {
  const b = await puppeteer.launch({
    executablePath: BROWSER,
    headless: true,
    args: [
      '--use-fake-device-for-media-stream',
      '--use-fake-ui-for-media-stream',
      ...(wav ? [`--use-file-for-fake-audio-capture=${wav}`] : []),
      '--auto-select-desktop-capture-source=Entire screen',
      '--no-first-run',
    ],
  });
  browsers.push(b);
  const p = await b.newPage();
  p.on('pageerror', (e) => console.log('  page error:', e.message));
  // keep every peer connection, to read its stats, and every websocket,
  // to drop one the way a network does
  await p.evaluateOnNewDocument(() => {
    const Real = window.RTCPeerConnection;
    window.__pcs = [];
    window.RTCPeerConnection = function (...a) { const pc = new Real(...a); window.__pcs.push(pc); return pc; };
    window.RTCPeerConnection.prototype = Real.prototype;
    const RealWS = window.WebSocket;
    window.__ws = [];
    window.WebSocket = function (...a) { const w = new RealWS(...a); window.__ws.push(w); return w; };
    window.WebSocket.prototype = RealWS.prototype;
    Object.assign(window.WebSocket, { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3 });
  });
  return p;
}

async function owner() {
  const p = await page();
  await p.goto(`${SHIP}/~/login?redirect=/apps/trunk`);
  await p.type('input[name=password]', CODE);
  await Promise.all([p.waitForNavigation(), p.keyboard.press('Enter')]);
  return p;
}

// one trunk-action through the owner's page route; answers the status
const act = (p, body) => p.evaluate(async (b) => (await fetch('/apps/trunk/action', {
  method: 'POST', credentials: 'same-origin',
  headers: { 'content-type': 'application/json' }, body: JSON.stringify(b),
})).status, body);

const onCall = (p) => p.waitForFunction(
  () => /on the call/i.test(document.querySelector('#status').textContent), { timeout: 20000 });

async function guest(name) {
  const p = await page();
  await p.goto(LINK);
  await p.waitForSelector('#form:not([hidden])', { timeout: 15000 });
  await p.click('#name', { clickCount: 3 });
  await p.type('#name', name);
  await p.click('#join');
  await onCall(p);
  return p;
}

// what page `p` shows for the tile whose name starts with `who`
const tile = (p, who) => p.evaluate(async (who) => {
  const t = [...document.querySelectorAll('.tile')].find((t) => t.querySelector('.name').textContent.startsWith(who));
  if (!t) return null;
  const v = t.querySelector('video');
  return { video: t.classList.contains('video'), w: v.videoWidth, h: v.videoHeight, label: t.querySelector('.name').textContent };
}, who);

const bytes = (p, kind, dir) => p.evaluate(async (kind, dir) => {
  let n = 0;
  for (const pc of window.__pcs) {
    (await pc.getStats()).forEach((r) => {
      if (r.type === dir && r.kind === kind) n += (dir === 'inbound-rtp' ? r.bytesReceived : r.bytesSent) || 0;
    });
  }
  return n;
}, kind, dir);

// polls f until it holds; a navigation destroys the page's context
// mid-check, so an error is a no for now. A timeout logs the last one.
async function until(f, ms = 6000) {
  let last = null;
  for (let t = 0; t < ms; t += 250) {
    try { if (await f()) return true; } catch (e) { last = e; }
    await sleep(250);
  }
  if (last) console.log('  last error:', last?.message ?? last);
  return false;
}

// audio both ways, rejoining as the same guest, the alone line, the
// speaking ring and the mute reset
async function guestChecks() {
  const a = await guest('Alice');
  check('a guest alone is told others will appear', await until(() => a.$eval(
    '#alone', (e) => !e.hidden && /Nobody else/.test(e.textContent))));
  const b = await guest('Bob');
  check('audio flows both ways', await until(async () =>
    (await bytes(a, 'audio', 'inbound-rtp')) > 0 && (await bytes(b, 'audio', 'inbound-rtp')) > 0, 10000));
  check('the alone line goes when someone joins', await until(() => a.$eval('#alone', (e) => e.hidden)));
  check('a speaking ring lights for the other guest', await until(() => a.evaluate(
    () => [...document.querySelectorAll('.tile.speaking')].some((t) => /Bob/.test(t.textContent)))));
  check('your own tile says (you), not (guest)', !!(await tile(a, 'Alice (you)')));
  // a dropped connection rejoins by itself
  await b.evaluate(() => {
    window.__seen = [];
    new MutationObserver(() => window.__seen.push(document.querySelector('#status').textContent))
      .observe(document.querySelector('#status'), { childList: true, characterData: true, subtree: true });
  });
  await b.evaluate(() => window.__ws.forEach((w) => w.close()));
  const back = await until(() => b.evaluate(() => window.__seen.some((t) => /Rejoining/.test(t))
    && /on the call/i.test(document.querySelector('#status').textContent)), 20000);
  check('a dropped connection rejoins by itself', back, await b.evaluate(() => window.__seen));
  // the same guest in a second tab: the first one leaves
  const a2 = await a.browser().newPage();
  await a2.goto(LINK);
  await a2.waitForSelector('#form:not([hidden])');
  await a2.click('#join');
  await onCall(a2);
  check('joining in a second tab leaves the first', await until(() => a.evaluate(
    () => /another tab/.test(document.querySelector('#status').textContent))));
  await a2.click('#leave');
  await a.bringToFront();
  await a.click('#join');
  await onCall(a);
  const key = (p) => p.evaluate(() => localStorage.getItem(location.pathname.split('/').pop() + ':secret'));
  const before = await key(a);
  await a.click('#mute');
  await a.click('#leave');
  await a.reload();
  await a.waitForSelector('#form:not([hidden])');
  check('a reload keeps the name', (await a.$eval('#name', (e) => e.value)) === 'Alice');
  await a.click('#join');
  await onCall(a);
  check('a rejoin is the same guest', (await key(a)) === before);
  let t = null;
  check('a rejoin after leaving muted is unmuted', await until(async () => {
    t = await tile(a, 'Alice');
    return !!t && !/muted/.test(t.label) && (await a.$eval('#mute', (e) => e.textContent)) === 'Mute';
  }), t);
}

// camera frames, a late joiner, mute, a share on the same tile, video off
async function videoChecks() {
  const a = await guest('Ann');
  const b = await guest('Ben');
  check('no video before the camera', await until(async () => (await tile(b, 'Ann'))?.video === false));
  await a.click('#camera');
  check('the camera reaches the others', await until(async () => {
    const t = await tile(b, 'Ann');
    return t && t.video && t.w > 0;
  }), await tile(b, 'Ann'));
  const c = await guest('Cat');
  check('a late joiner sees the camera', await until(async () => {
    const t = await tile(c, 'Ann');
    return t && t.video && t.w > 0;
  }), await tile(c, 'Ann'));
  await a.click('#mute');
  check('mute shows to the others', await until(async () => /muted/.test((await tile(b, 'Ann'))?.label)));
  const cam = await tile(b, 'Ann');
  await a.click('#share');
  check('a share replaces the camera on the same tile', await until(async () => {
    const t = await tile(b, 'Ann');
    return cam && t && t.video && t.w > 0 && (t.w !== cam.w || t.h !== cam.h);
  }), [cam, await tile(b, 'Ann')]);
  await a.click('#share');
  await a.click('#camera');
  check('video off is seen', await until(async () => (await tile(b, 'Ann'))?.video === false));
}

// the Guests section: permanent-link mode, a new line with its link,
// the new link marked with Copy focused
async function pageChecks(o) {
  await o.goto(`${SHIP}/apps/trunk`);
  await o.waitForSelector('[data-do="change"]');
  await o.click('[data-to="guests"]');
  await o.waitForSelector('[data-do="newLink"]');
  await o.click('[data-do="newLink"]');
  await o.select('select[name=room]', '');
  check('New line shows its title field', await o.$eval('#g-new-title', (e) => e.offsetParent !== null));
  const name = 'browser-check-page';
  await o.type('#g-title', 'Browser check page');
  await o.select('select[name=kind]', 'permanent');
  await o.type('#g-code', name);
  const mode = await o.evaluate(() => ({
    name: document.querySelector('#g-code').required,
    people: document.querySelector('#g-uses-row').offsetParent !== null,
  }));
  check('a permanent link needs a name and has no seat limit', mode.name && !mode.people, mode);
  await o.click('dialog [type=submit]');
  const made = await until(() => o.evaluate((n) => {
    const f = document.querySelector('.device.fresh');
    return !!f && f.innerText.includes(n) && document.activeElement.textContent === 'Copy link';
  }, name), 10000);
  check('the new line and link are made, marked, with Copy focused', made);
  const code = await o.evaluate(() => ([...document.querySelectorAll('.device.fresh .meta')]
    .map((m) => m.textContent).find((t) => t.includes('/apps/trunk/guest/')) || '').split('/').pop());
  check('a permanent link gets a hard-to-guess ending', new RegExp(`^${name}-[a-z0-9]{8}$`).test(code), code);
  check('the new-line fields close again', !await o.$('dialog[open]'));
  // closing the line ends its link too
  await act(o, { 'close-room': { name } });
  // the ship's public address, which apps' links name (wire 19)
  await o.click('[data-do="publicAddress"]');
  const was = await o.$eval('#g-public', (e) => e.value);
  try {
    await o.$eval('#g-public', (e) => { e.value = 'https://urbit.example/'; });
    await o.click('dialog [type=submit]');
    check('the public address field sets the address', await until(() => o.evaluate(
      async () => (await (await fetch('/~/scry/trunk/guests.json')).json()).origin === 'https://urbit.example')));
  } finally {
    await act(o, { 'set-origin': was });
  }
}

// The call server's join page (wire 19): the guest page's three files,
// served by Galène at <sfu>/join/. A guest there goes to the ship for a
// ticket and comes back to join on the call server's own origin. Any
// link works through it, so this uses the owner's.
async function joinChecks(o) {
  const sfu = await o.evaluate(async () => (await (await fetch('/~/scry/trunk/sfu.json')).json()).base);
  const text = async (u) => { try { const r = await fetch(u); return r.ok ? r.text() : null; } catch (e) { return null; } };
  // asked for on its own, a missing join page is a failure
  if (!(await text(`${sfu}/join/`))) {
    if (only === 'join') check('the call server has a join page', false, `${sfu}/join/`);
    else console.log(`-- join: skipped, no join page at ${sfu}/join/`);
    return;
  }
  const host = new URL(SHIP).host;
  for (const [f, on] of [['', LINE], ['guest.js', 'guest.js'], ['guest.css', 'guest.css']]) {
    const ship = await text(`${SHIP}/apps/trunk/guest/${on}`);
    check(`the call server's join/${f} is the ship's`, ship !== null && (await text(`${sfu}/join/${f}`)) === ship);
  }
  const a = await page();
  await a.goto(`${sfu}/join/#${host}/${LINE}`);
  await a.waitForSelector('#form:not([hidden])', { timeout: 15000 });
  const where = await a.evaluate(() => [location.origin, location.hash, document.querySelector('#host').textContent]);
  check('the guest comes back to the call server', where[0] === new URL(sfu).origin, where);
  check('with the ticket out of the address bar', where[1] === `#${host}/${LINE}`, where);
  check('and the ship\'s address shown', where[2].endsWith(` at ${host}`), where);
  await a.click('#name', { clickCount: 3 });
  await a.type('#name', 'Joan');
  await a.click('#join');
  await onCall(a);
  const ws = await a.evaluate(() => window.__ws.map((w) => w.url));
  check('it calls through the call server\'s own websocket', ws.length > 0 && ws.every((u) => new URL(u).host === new URL(sfu).host), ws);
  const kept = await a.evaluate(() => Object.keys(localStorage));
  check('the call server\'s origin keeps no secret', kept.length > 0 && kept.every((k) => !/secret/.test(k)), kept);
  // back from the ship: the right hash, the line's own title, the form
  const home = (p) => until(() => p.evaluate(
    (h) => location.hash === h && /Browser check/.test(document.querySelector('#room').textContent)
      && !document.querySelector('#form').hidden, `#${host}/${LINE}`), 15000);
  // a ticket gone stale: Join fetches a new one by way of the ship. The
  // page takes a ticket only in a tab that went to the ship for it, with
  // the word it took there, so mark this one as having gone, once.
  const went = (p, word) => p.evaluateOnNewDocument((o, k, w) => {
    if (location.origin === o && !sessionStorage.getItem('went')) { sessionStorage.setItem('went', '1'); sessionStorage.setItem(k, w); }
  }, new URL(sfu).origin, `${host}/${LINE}:hop`, word);
  const c = await page();
  await went(c, 'w');
  const old = { host: '~old', title: 'Old', speak: true, hop: 'w', ticket: { username: 'guest-0', location: `${sfu}/group/x/`, token: 'x', expires: 1, speak: true } };
  await c.goto(`${sfu}/join/#${host}/${LINE}/${encodeURIComponent(JSON.stringify(old))}`);
  await c.waitForSelector('#form:not([hidden])');
  check('a ticket the tab went for is shown', (await c.$eval('#room', (e) => e.textContent)) === 'Old');
  // an hour on, by the page's clock, which is what the page goes by
  await c.evaluate(() => { const now = Date.now; Date.now = () => now() + 3600000; });
  await c.type('#name', 'Stale');
  // the hop starts inside the click, which may then find its page gone
  await c.click('#join').catch(() => {});
  check('a stale ticket goes back to the ship for a new one', await home(c));
  check('and asks for Join once more', await c.evaluate(() => /Press Join again/.test(document.querySelector('#status').textContent)));
  await c.close();
  // a ticket in a link someone made up: the page asks the ship instead
  const d = await page();
  await d.goto(`${sfu}/join/#${host}/${LINE}/${encodeURIComponent(JSON.stringify({ ...old, title: 'Forged' }))}`);
  check('a ticket the tab did not go for is not shown', await home(d));
  await d.close();
  // one sent while the tab was away, by a page that steers it: the word
  // is wrong
  const e = await page();
  await went(e, 'w');
  await e.goto(`${sfu}/join/#${host}/${LINE}/${encodeURIComponent(JSON.stringify({ ...old, title: 'Forged', hop: 'guess' }))}`);
  check('a ticket with the wrong word is not shown', await home(e));
  await e.close();
  const b = await guest('Shipley');
  check('a join page guest and a ship page guest meet', await until(async () => !!(await tile(a, 'Shipley')) && !!(await tile(b, 'Joan')), 10000));
  check('and hear each other', await until(async () =>
    (await bytes(a, 'audio', 'inbound-rtp')) > 0 && (await bytes(b, 'audio', 'inbound-rtp')) > 0, 10000));
}

// LISTEN is a listen link for the line 'browser-check' (README.md)
async function listenChecks() {
  if (!LISTEN) { console.log('-- listen: skipped, LISTEN not set'); return; }
  const g = await guest('Speaker');
  const l = await page();
  await l.goto(LISTEN);
  await l.click('#go');
  check('the listen page joins', await until(() => l.evaluate(
    () => /Listening/.test(document.querySelector('#status').textContent)), 10000));
  check('the listen page shows the guest speaking', await until(() => l.evaluate(
    () => [...document.querySelectorAll('#whoList li')].some((li) => /Speaker \(guest\)/.test(li.textContent) && li.querySelector('.dot.on'))), 10000));
  check('the listen page is styled', (await l.$eval('#go', (e) => getComputedStyle(e).borderRadius)) !== '0px');
  check('the listen page is titled with the line', /· Trunk$/.test(await l.title()), await l.title());
  void g;
}

const o = await owner();
check('the owner can open the check line', [204].includes(await act(o, { 'open-room': { name: LINE, title: 'Browser check', members: [], admins: [] } })));
check('and give it a permanent link', [204].includes(await act(o, { 'guest-link': { code: LINE, name: LINE, speak: true } })));
const runs = { guest: guestChecks, video: videoChecks, page: () => pageChecks(o), join: () => joinChecks(o), listen: listenChecks };
try {
  for (const [k, f] of Object.entries(runs)) {
    if (only !== 'all' && only !== k) continue;
    console.log(`-- ${k}`);
    await f();
  }
} catch (e) {
  failed++;
  console.log('BAD crashed:', e.message);
} finally {
  await act(o, { 'revoke-invite': LINE });
  await act(o, { 'close-room': { name: LINE } });
  for (const b of browsers) await b.close();
}
console.log(failed ? `FAIL (${failed})` : 'PASS');
process.exit(failed ? 1 : 0);
