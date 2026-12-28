// Browser check for the owner page with intercepted Trunk responses.
// No real endpoints, credentials, push deliveries or ship writes.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import puppeteer from 'puppeteer-core';

const html = readFileSync(new URL('../../app/trunk/page.html', import.meta.url), 'utf8');
const browser = await puppeteer.launch({
  executablePath: process.env.BROWSER,
  headless: true,
  args: ['--disable-background-networking', '--no-first-run', '--disable-sync'],
});
const p = await browser.newPage();
const origin = 'https://ship.test';
const errors = [],
  actions = [];
const state = {
  version: { wire: 19 },
  sfu: { base: 'https://first.test', group: 'voice', configured: true },
  ice: [{ url: 'turn:relay.test:3478', user: 'some-user', cred: 'kept-password' }],
  policy: { mode: 'open', allow: ['~nec', '~bud'], block: [] },
  rooms: [
    {
      name: 'team',
      title: 'Team',
      members: ['~nec'],
      admins: ['~nec'],
      group: null,
      listen: true,
      'sfu-base': 'https://other.test',
      'custom-sfu': true,
    },
  ],
  lines: [{ name: 'visiting', title: 'Visiting', host: '~bud' }],
  guests: {
    origin: 'https://ship.test',
    apps: [{ agent: 'grubbery/calendar', rooms: [], allowed: false }],
    invites: [],
    links: [],
  },
  debug: {
    wire: 19,
    'desk-hash': '0v3',
    kinds: {
      dm: true,
      club: true,
      channel: 'mentions',
      replies: true,
      reads: true,
      calls: true,
      notices: true,
    },
    badge: null,
    apps: { activity: true, settings: true },
    watches: { '/v4': 'live', '/v4/reads': 'live' },
    drops: [],
    devices: [{ platform: 'ios-gateway', id: 'phone', host: 'push.test', caps: ['notice'] }],
    senders: [
      { id: 'grubbery/calendar', name: 'calendar', agent: 'grubbery', cap: 30, allowed: true, hour: 2 },
    ],
    log: [{ at: Date.now(), what: 'A notification was sent' }],
  },
};

let refuse,
  failRead,
  signedOut = false;
const images = [];
function apply(body) {
  const [[key, v]] = Object.entries(body);
  actions.push(body);
  if (refuse === key) {
    refuse = null;
    return 422;
  }
  const { policy, guests, debug, rooms } = state;
  const room = rooms.find(r => r.name === v.name);
  switch (key) {
    case 'set-sfu':
      state.sfu = { base: v.base, group: v.group, configured: !!v.key };
      break;
    case 'set-ice':
      state.ice = v.servers;
      break;
    case 'set-call-mode':
      policy.mode = v;
      break;
    case 'block':
      policy.allow = policy.allow.filter(x => x !== v);
      policy.block.push(v);
      break;
    case 'allow':
      policy.allow.push(v);
      break;
    case 'unblock':
      policy.block = policy.block.filter(x => x !== v);
      break;
    case 'unallow':
      policy.allow = policy.allow.filter(x => x !== v);
      break;
    case 'open-room':
      if (room) Object.assign(room, v);
      else rooms.push({ listen: false, group: null, 'custom-sfu': false, ...v });
      break;
    case 'bind-room':
      room.group = v.group;
      break;
    case 'set-room-listen':
      room.listen = v.listen;
      break;
    case 'configure-room':
      room.title = v.title;
      room.listen = v.listen;
      break;
    case 'close-room':
      state.rooms = rooms.filter(r => r !== room);
      break;
    case 'guest-link':
      guests.links.push({ ...v, path: '/apps/trunk/guest/' + v.code });
      break;
    case 'invite-guests':
      guests.invites.push({
        ...v,
        code: 'invite-code',
        path: '/apps/trunk/guest/invite-code',
        guests: 0,
        expires: Math.round(Date.now() / 1000) + v.ttl,
      });
      break;
    case 'revoke-invite':
      guests.links = guests.links.filter(l => l.code !== v);
      guests.invites = guests.invites.filter(l => l.code !== v);
      break;
    case 'set-origin':
      guests.origin = v;
      break;
    case 'app-hosting':
      guests.apps.find(a => a.agent === v.agent).allowed = v.allow;
      break;
    case 'app-events':
      guests.listeners.find(a => a.agent === v.agent).allowed = v.allow;
      break;
    case 'app-events-forget':
      guests.listeners = guests.listeners.filter(a => a.agent !== v);
      // An installed agent can immediately watch again after a kick.
      if (v === 'calls') guests.listeners.push({ agent: v, allowed: false });
      break;
    case 'push-kinds':
      debug.kinds = v;
      break;
    case 'push-app':
      Object.assign(
        debug.senders.find(s => s.id === v.id),
        { allowed: v.allow, cap: v.cap }
      );
      break;
    case 'push-test':
      break;
    case 'push-unregister':
      debug.devices = debug.devices.filter(d => d.id !== v);
      break;
    default:
      throw Error('Unexpected action ' + key);
  }
  return 204;
}

async function respond(req) {
  const url = new URL(req.url()),
    path = url.pathname;
  if (req.resourceType() === 'image') images.push(req.url());
  if (url.origin !== origin) throw Error('Unexpected host');
  const json = value => req.respond({ contentType: 'application/json', body: JSON.stringify(value) });
  if (path === '/apps/trunk') return req.respond({ contentType: 'text/html', body: html });
  if (path === '/apps/trunk/icon.svg') return req.respond({ status: 204 });
  if (signedOut) return req.respond({ status: 403 });
  if (path === '/~/name') return req.respond({ body: '~zod\n' });
  if (path === '/apps/trunk/action') {
    assert.equal(req.method(), 'POST');
    assert.equal(req.headers()['content-type'], 'application/json');
    return req.respond({ status: apply(JSON.parse(req.postData())) });
  }
  if (path === '/~/scry/groups/v2/groups.json') return json({ '~nec/club': { meta: { title: 'Club' } } });
  if (path === '/~/scry/contacts/v1/self.json')
    return json({ nickname: { value: 'Owner' }, avatar: { value: '/profile-image' } });
  if (path === '/~/scry/contacts/v1/contact/~nec.json')
    return json({ nickname: { value: '<b>Friend</b>' }, avatar: { value: origin + '/contact-image' } });
  if (path === '/~/scry/contacts/v1/contact/~bud.json')
    return json({ nickname: 'Buddy', avatar: 'https://outside.test/redirect' });
  if (path.startsWith('/~/scry/contacts/')) return req.respond({ status: 404 });
  const match = path.match(/^\/~\/scry\/trunk\/(\w+)\.json$/);
  if (!match || !(match[1] in state)) throw Error('Unexpected request ' + path);
  if (failRead === match[1]) {
    failRead = null;
    return req.respond({ status: 503 });
  }
  return json(state[match[1]]);
}
p.setDefaultTimeout(4000);
p.on('pageerror', e => errors.push(e.message));
p.on('request', req =>
  respond(req).catch(e => {
    errors.push(e.message);
    req.abort().catch(() => {});
  })
);
await p.setRequestInterception(true);
// Drive the page's actual interval without waiting 15 seconds per poll.
await p.evaluateOnNewDocument(() => {
  const interval = window.setInterval;
  window.setInterval = (fn, ms, ...args) => {
    if (ms !== 15000) return interval(fn, ms, ...args);
    window.tick = fn;
    return 1;
  };
});
const tick = () => p.evaluate(() => window.tick());
await p.evaluateOnNewDocument(() =>
  Object.defineProperty(navigator, 'clipboard', {
    value: {
      writeText: async text => {
        window.copied = text;
      },
    },
  })
);
const ready = () => p.waitForFunction(() => !busy && !!document.querySelector('main h1'));
const wait = async selector => {
  await p.waitForSelector(selector, { visible: true });
};
async function go(tab) {
  if (await p.$eval('#menu', e => e.offsetParent !== null)) await p.click('#menu');
  await p.click('[data-to="' + tab + '"]');
  await ready();
}
async function click(key) {
  const selector = '[data-do="' + key + '"]';
  await wait(selector);
  await p.click(selector);
  await ready();
}
async function fill(name, value) {
  await p.$eval(
    'dialog [name="' + name + '"]',
    (e, v) => {
      e.value = v;
      e.dispatchEvent(new Event('input', { bubbles: true }));
    },
    value
  );
}
async function submit() {
  await p.click('dialog [type=submit]');
  await ready();
}
const content = selector => p.$eval(selector, e => e.innerText);
async function setup(base) {
  await click('change');
  await fill('base', base);
  await fill('group', 'music');
  await fill('key', 'c2lnbmluZy1rZXk');
}
try {
  await p.setViewport({ width: 1110, height: 754 });
  await p.goto(origin + '/apps/trunk');
  await ready();
  await wait('#ship .nickname');
  assert(await p.$('#ship svg.sigil'));
  assert.match(await content('#ship'), /~zod/);
  assert.match(await content('main'), /first\.test/);
  assert(!(await content('body')).includes('kept-password'));
  failRead = 'sfu';
  await tick();
  await wait('#banner button');
  assert.match(await content('main'), /first\.test/);
  await tick();
  await p.waitForSelector('#banner', { hidden: true });
  failRead = 'sfu';
  await p.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
  await wait('#banner button');
  state.sfu.base = 'https://recovered.test';
  await tick();
  await p.waitForFunction(() => document.querySelector('main').innerText.includes('recovered.test'));
  assert.equal(await p.$eval('#banner', e => e.hidden), true);
  assert.deepEqual(actions, []);
  console.log('ok  failed refresh keeps settings and recovers with unchanged or updated data');
  await setup('https://second.test/');
  await submit();
  assert(!(await content('dialog')).includes('c2lnbmluZy1rZXk'));
  await submit();
  assert.deepEqual(actions, [
    { 'set-sfu': { base: 'https://second.test', group: 'music', key: 'c2lnbmluZy1rZXk' } },
  ]);
  await setup('https://third.test');
  await p.select('select[name=direct]', 'change');
  await submit();
  await click('newIce');
  await fill('url', 'stun:relay.test:3478');
  await submit();
  await submit();
  refuse = 'set-ice';
  await submit();
  assert.match(await content('#banner'), /call server was saved/);
  assert.equal(state.sfu.base, 'https://third.test');
  assert.equal(state.ice.length, 1);
  assert.equal(actions.at(-1)['set-ice'].servers[0].cred, 'kept-password');
  await click('relays');
  await click('editIce:0');
  await fill('password', 'new-password');
  await submit();
  await submit();
  assert.equal(state.ice[0].cred, 'new-password');
  await click('check');
  await click('cancel');
  const keepIce = structuredClone(state.ice);
  await click('clearServer');
  await click('cancel');
  assert(state.sfu.configured);
  await click('clearServer');
  state.sfu.base = 'https://changed.test';
  await submit();
  assert.match(await content('dialog .error'), /changed elsewhere/);
  assert.equal(state.sfu.base, 'https://changed.test');
  await click('cancel');
  await tick();
  await p.waitForFunction(() => document.querySelector('main').innerText.includes('changed.test'));
  await click('clearServer');
  await submit();
  assert.deepEqual(actions.at(-1), { 'set-sfu': { base: '', group: '', key: '' } });
  assert.deepEqual(state.ice, keepIce);
  assert.equal(await p.$('[data-do="clearServer"]'), null);
  await setup('https://third.test');
  await submit();
  await submit();
  assert(state.sfu.configured);
  console.log('ok  server changes, partial failures and credential handling');
  await go('callers');
  await wait('[data-who="~nec"] .nickname');
  await wait('[data-who="~bud"] .nickname');
  assert.equal(await content('[data-who="~nec"] .nickname'), '<b>Friend</b>');
  assert(await p.$('[data-who="~nec"] svg.sigil'));
  assert.equal(await p.$('.identity img'), null);
  assert.deepEqual(images.filter(url => url !== origin + '/apps/trunk/icon.svg'), []);
  assert.match(html, /img-src 'self';/);
  console.log('ok  only local sigils and text, no contact image requests');
  await click('mode:allow');
  assert.equal(state.policy.mode, 'allow');
  await click('addShip:block');
  await fill('ship', 'nec');
  await submit();
  assert.deepEqual(state.policy.block, ['~nec']);
  await click('removeShip:block:0');
  await click('addShip:allow');
  await fill('ship', '~nec');
  await submit();
  assert.deepEqual(state.policy.allow, ['~bud', '~nec']);
  await click('removeShip:allow:1');
  await go('lines');
  await click('room:0');
  assert(!(await p.$('dialog [data-do="newLink"]')));
  await fill('members', '');
  await submit();
  assert.deepEqual(state.rooms[0].members, []);
  assert.deepEqual(state.rooms[0].admins, []);
  assert(state.rooms[0]['custom-sfu'] && state.rooms[0].listen);
  await click('room');
  await fill('title', 'Weekly');
  await fill('members', 'nec, ~bud');
  await click('formToggle:listen');
  await submit();
  assert.deepEqual(state.rooms[1].members, ['~nec', '~bud']);
  assert(state.rooms[1].listen);
  await click('room');
  await fill('title', 'Club');
  await p.waitForSelector('select[name=group] option[value="~nec/club"]');
  await p.select('select[name=group]', '~nec/club');
  await submit();
  await click('room:2');
  assert(!(await p.$('textarea[name=members]')));
  await fill('title', 'Club call');
  await submit();
  assert(actions.at(-1)['configure-room']['keep-sfu']);
  assert.deepEqual(state.rooms[2].group, { ship: '~nec', name: 'club' });
  await click('room:2');
  await click('closeRoom');
  await submit();
  assert.equal(state.rooms.length, 2);
  console.log('ok  call access, profiles, last member removed and Tlon binding');
  await go('guests');
  await click('newLink');
  assert(!(await p.$('select[name=room] option[value=team]')));
  await submit();
  assert.equal(state.guests.invites[0].ttl, 86400);
  assert.equal(await p.evaluate(() => document.activeElement.textContent), 'Copy link');
  await click('copyLink:0');
  assert.equal(await p.evaluate(() => window.copied), origin + '/apps/trunk/guest/invite-code');
  await click('revoke:0');
  await submit();
  await click('newLink');
  await p.select('select[name=room]', '');
  await fill('title', 'New lounge');
  await p.select('select[name=kind]', 'permanent');
  await fill('code', 'lounge');
  await submit();
  assert.match(state.guests.links[0].code, /^lounge-[a-z0-9]{8}$/);
  await click('publicAddress');
  await fill('origin', 'https://public.test/');
  await submit();
  assert.equal(state.guests.origin, 'https://public.test');
  console.log('ok  guests, invitations, permanent links and public address');
  await go('alerts');
  refuse = 'push-kinds';
  await click('notify:dm');
  assert.match(await content('#banner'), /refused/);
  assert.equal(await p.$eval('[data-do="notify:dm"]', b => b.ariaChecked), 'true');
  state.debug.kinds.club = false;
  const writes = actions.length;
  await tick();
  await p.waitForFunction(() => document.querySelector('[data-do="notify:club"]').ariaChecked === 'false');
  assert.equal(actions.length, writes);
  assert.match(await content('#banner'), /refused/);
  await click('notify:dm');
  assert(!state.debug.kinds.dm && !state.debug.kinds.club);
  await p.select('select[name=channel]', 'none');
  await ready();
  assert.equal(state.debug.kinds.channel, 'none');
  state.guests.origin = '';
  await go('apps');
  assert.doesNotMatch(await content('main'), /Apps that hear calls/);
  await click('apphost:0');
  await submit();
  assert.equal(state.guests.origin, origin);
  await click('appalert:0');
  await click('limit:0');
  await fill('cap', '0');
  await submit();
  assert(state.guests.apps[0].allowed && !state.debug.senders[0].allowed);
  assert.equal(state.debug.senders[0].cap, 0);
  await go('devices');
  await click('test:0');
  assert.equal(actions.at(-1)['push-test'].id, 'phone');
  await click('forget:0');
  await submit();
  assert.deepEqual(state.debug.devices, []);
  await go('status');
  await click('report');
  assert.deepEqual(await p.evaluate(() => JSON.parse(window.copied)), state.debug);
  console.log('ok  alerts, app permissions, devices and separate debug report');
  state.version.wire = state.debug.wire = 20;
  state.guests.listeners = [];
  await p.reload();
  await ready();
  await go('apps');
  assert.match(await content('main'), /Apps that hear calls/);
  assert.match(await content('main'), /No app has asked for call events/);
  state.guests.listeners = [
    { agent: 'calls', allowed: false },
    { agent: 'grubbery', allowed: false },
    { agent: 'spider', allowed: false },
    { agent: 'retired', allowed: true },
  ];
  await tick();
  await wait('[data-do="appEvents:0"]');
  assert.match(await content('main'), /all apps that Grubbery/);
  assert.match(await content('main'), /every thread on your ship/);
  await click('appEvents:0');
  assert.deepEqual(actions.at(-1), { 'app-events': { agent: 'calls', allow: true } });
  assert.equal(await p.$eval('[data-do="appEvents:0"]', b => b.ariaChecked), 'true');
  await click('appEvents:0');
  assert.deepEqual(actions.at(-1), { 'app-events': { agent: 'calls', allow: false } });
  await click('forgetEvents:3');
  await click('cancel');
  assert.equal(state.guests.listeners.length, 4);
  await click('forgetEvents:3');
  refuse = 'app-events-forget';
  await submit();
  assert.match(await content('dialog .error'), /refused/);
  await submit();
  assert.deepEqual(actions.at(-1), { 'app-events-forget': 'retired' });
  assert.doesNotMatch(await content('main'), /retired/);
  await click('appEvents:0');
  await click('forgetEvents:0');
  await submit();
  assert.deepEqual(actions.at(-1), { 'app-events-forget': 'calls' });
  assert.equal(await p.$eval('[data-do="appEvents:2"]', b => b.ariaChecked), 'false');
  assert(state.guests.apps[0].allowed && !state.debug.senders[0].allowed);
  console.log('ok  call event switches, removal and re-registration are separate from hosting and alerts');
  for (const width of [320, 390, 680, 1110]) {
    await p.setViewport({ width, height: 710 });
    for (const tab of ['server', 'callers', 'lines', 'guests', 'alerts', 'apps', 'devices', 'status']) {
      await go(tab);
      assert(await p.$eval('main', e => e.scrollWidth <= e.clientWidth + 1), width + ' ' + tab);
    }
  }
  for (const [width, height] of [[320, 568], [844, 390]]) {
    await p.setViewport({ width, height, isMobile: true, hasTouch: true });
    await ready();
    const touch = async selector => {
      await wait(selector);
      await p.$eval(selector, e => e.scrollIntoView({ block: 'center' }));
      assert(await p.$eval(selector, e => e.offsetHeight >= 44 && e.offsetWidth >= 44), selector);
      await p.tap(selector);
      await ready();
    };
    const openTab = async tab => {
      if (width < 670) await touch('#menu');
      await touch('[data-to="' + tab + '"]');
      await p.waitForSelector('[aria-current][data-to="' + tab + '"]');
    };
    await openTab('server');
    await touch('[data-do="change"]');
    await wait('dialog[open]');
    assert(await p.$eval('dialog', d => d.scrollWidth <= d.clientWidth && d.offsetHeight <= innerHeight));
    assert.equal(await p.$eval('dialog input[name=base]', e => getComputedStyle(e).fontSize), '16px');
    await touch('dialog [data-do=cancel]');
    await openTab('alerts');
    assert.equal(await p.$eval('select[name=channel]', e => getComputedStyle(e).fontSize), '16px');
    await openTab('apps');
    await touch('[data-do="forgetEvents:2"]');
    await touch('dialog [data-do=cancel]');
  }
  signedOut = true;
  await p.click('#refresh');
  await wait('#banner a');
  assert.equal(await p.$('main [data-do]'), null);
  assert.equal(await content('#ship'), '');
  assert.deepEqual(images.filter(url => url !== origin + '/apps/trunk/icon.svg'), []);
  assert.deepEqual(errors, []);
  console.log('ok  desktop, mobile and signed out');
} catch (error) {
  console.error(errors, await content('#banner'), await content('dialog .error').catch(() => ''));
  throw error;
} finally {
  await browser.close();
}
