# Guest seats: calls with people who have no ship

**Status: built.** Invites and app rooms are wire 16 (state 17). Permanent links, guest secrets and video on the guest page are wire 17 (state 18). Rooms for grubbery apps, named with the `-as` actions, are wire 18 (state 19). Apps' links and the call server's join page are wire 19 (state 20). This began as a proposal (PR #11). The section near the end lists where the build departs from it and why.

A party line seats ships. Guest seats let a ship host calls that people without a ship can join, with audio, video and screen sharing. They arrive through a link, or through an app on the host's ship that already knows who they are.

This is a general feature, not a MUD feature. A ship that can put a grandparent, a customer or a game's guest on a call, without asking them to get a ship first, is one of the things that makes running your own ship worth it. It is also what lets a ship replace a hosted meeting service for its owner's recurring meetings.

## Running a recurring meeting

This is the whole recipe for replacing a Google Meet style meeting.

1. **One party line and one permanent link per meeting.** On the trunk page (`/apps/trunk`), under Guests, pick "New line…" as the party line and give it a title, such as "Groundwire standup". Under "Members from Talon", pick the Tlon group whose members should join from Talon as themselves, or leave it at Nobody. A ship outside that group can still use the link, and shows as a guest. Give the link a name, such as `groundwire-standup`, and press Make a permanent link. The page opens the line, binds it to the group and makes the link. A line stays open until you close it. The link never expires and has no seat limit. You can also make a link for a line you already host, or open the line from Talon or the dojo first.
2. **Copy or share the link.** Each link on the trunk page has Copy, and on a phone Share, which opens the phone's share sheet.
3. **Put the link in the calendar series**, once. People with no ship open it at meeting time in any browser, type a name and join. People with ships join the line from Talon as themselves.
4. **Leave the line open between meetings.** Closing it, from Talon, the dojo or the trunk page, ends its links, and a calendar link then stops working. To bring one back, open the line and make the link again under the same name.
5. **Try the link yourself** in a private window before the first meeting. That checks the call server, TLS and the origin rule before a guest needs them.
6. **Revoke it** from the same list when the meeting ends for good, or when it leaked. Revoking stops new joins and rejoins. Whoever is already on the call stays until they leave.

On a ship whose call server has a short-link redirect (see below), the link can also be shared as `https://calls.example.com/groundwire-standup`.

A readable name can be guessed, and anyone who knows or guesses it can join until you revoke it. So the trunk page adds a hard-to-guess ending by default, such as `groundwire-standup-k3f9x2qa`. Turn that off only for a link meant for anyone.

Text for the calendar event:

> Join in any browser: <the link>. Type your name, press Join and allow the microphone. No account is needed. On a phone, open the link in Safari or Chrome, not inside the mail or calendar app. With Talon, join the line from its group instead.

From the dojo, the same three steps, then a revoke:

```
:trunk &trunk-action [%open-room 'groundwire-standup' 'Groundwire standup' ~ ~]
:trunk &trunk-action [%bind-room 'groundwire-standup' `[~hodler-lorfeb 'v769287']]
:trunk &trunk-action [%guest-link 'groundwire-standup' 'groundwire-standup' &]
:trunk &trunk-action [%revoke-invite 'groundwire-standup']
```

`%bind-room` takes the group's host and name, as in its flag `~hodler-lorfeb/v769287`. `%guest-link` takes the link's name, then the party line it opens, then whether guests may speak.

## The guest

A guest is a person on the call who has no ship behind their seat.

- **Their username is not an `@p`.** It is `guest-` and 24 hex digits, such as `guest-3fa9c07b12de5e81a7c4d230`. An `@p` always starts with `~` and a guest's name never does, so every client can tell a guest from a ship by looking, and a guest can never take a ship's name.
- **Their readable name** travels in Galène's per-user data, `"data": {"name": "Grandma"}`, the same place a comet's mnemonym goes since wire 13. The guest's page sends it, so trunk never sees it. Clients mark guests ("Grandma (guest)"), so nobody can pass as a ship by picking a name. Talon, the guest page and the listen page all do.
- **Their id is the hash of a secret (wire 17).** Trunk makes a 128-bit secret and gives it to the guest's page, which keeps it in the browser. The id is derived from it. Only the holder of the secret can rejoin as that guest, so a guest who sees another's id on the call cannot take it over. Galène refuses any message whose username differs from the token's `sub`, so a guest must join as exactly the name in their ticket. An app's guests get ids trunk makes for them (below).
- **Permissions.** A speaking guest's token grants `present` and `message`, like a member's. `present` covers the microphone, the camera and a shared screen. A listening guest's token grants nothing, which is Galène's listener. They hear and watch. A guest token never grants `op`. A room's `speak-roles` and `muted` do not apply to guests, who have no roles.
- **A token lasts an hour, and that bounds a rejoin, not a call.** Galène checks a token only when a connection joins. A guest already on the line stays until they leave, the room moves (app rooms), or someone with `op` removes them.

## Way in 1: links, for people

The owner makes a link to a party line the ship hosts, from the trunk page, Talon or the dojo. There are two kinds.

```jsonc
// wire 16: an invite, for a set number of people over a set time
{"invite-guests": {"name": "lounge", "speak": true, "ttl": 86400, "uses": 10}}
// the answer, on /calls
{"guest-invite": {"code": "<32 hex>", "name": "lounge", "path": "/apps/trunk/guest/<code>",
                  "speak": true, "expires": 1760090000, "uses": 10, "guests": 0}}

// wire 17: a permanent link, under a name the owner picks
{"guest-link": {"code": "groundwire-standup", "name": "lounge", "speak": true}}
// the answer, on /calls
{"guest-link": {"code": "groundwire-standup", "name": "lounge",
                "path": "/apps/trunk/guest/groundwire-standup", "speak": true}}

// either kind
{"revoke-invite": "<code or name>"}
```

Either is a code the ship keeps, not a Galène token, so unlike a listen link it can be revoked and listed. `path` is on the ship, and a client puts its own origin in front. Trunk knows the ship's public address only once the owner sets it (`set-origin`, wire 19), and invites and permanent links still answer with a path. The live invites, the permanent links, the apps below and the public address (`origin`) are one owner-only scry, `/~/scry/trunk/guests.json`. Apps' links are not listed there, so an app link's code is only in its URL. Codes are bearer secrets, so they are never in `/x/debug`.

- **An invite** has `uses` new guests left and lasts `ttl` seconds. A guest it seated who rejoins takes no use. It lasts at most 30 days and seats at most 1,000 guests, and a ship keeps at most 64 live ones. Expired invites, and those for rooms the ship no longer hosts, are pruned when an invite is made.
- **A permanent link** never expires and has no seat limit. It keeps no guests at all. The guest's secret alone keeps their id. Its name is a `@tas` of 3 to 64 characters, and a ship keeps at most 64. Making a link again under the same name points it at another room.

Either one belongs to its line. Closing the line ends its links, so a line opened again later under the same name starts with none. A link works only for a line on the ship's own call server. The guest page runs that server's `protocol.js` on the ship's origin, and a line's admins can point it at another server.

1. A guest opens the link. Trunk serves `app/trunk/guest.html`, which asks for a display name and shows who is hosting and the room's title. Those come from `GET <path>/room`, and are all the page knows of the host.
2. On Join, the page posts `{"secret": <the secret it was given before, or null>}` to `<path>`. Eyre gives a signed-out request a guest identity, and these routes sit before the sign-in check.
3. Trunk checks the code: an unexpired invite, or a permanent link, for a room the ship still hosts. The answer is the ticket: `secret`, `username`, `location`, `endpoint`, `token`, `expires` and `speak`. The page keeps the secret.
4. The page loads Galène's `protocol.js` from the ship (`/apps/trunk/protocol.js`, Galène 1.1's own file, pinned in the desk) and joins with the token and the name. Loaded from the call server, it would run on the ship's origin, so a broken call server would become a broken ship. A call server on another Galène version may need the pinned file changed to match.

The page keeps the secret and the name in the browser, per link. A rejoin, after a reload or a dropped connection, sends the same secret. A guest the host removes with Galène's op kick is not rejoined automatically. A revoked or expired link refuses the rejoin, but a guest already on the line stays until they leave.

The answers: 404 when the link has ended or never was, 410 when an invite has no seats left, 503 when the ship has no call server set up or the line runs on another one. An app's link (below) also answers 403 when the owner has switched the app off, and 503 when the app has too many calls open.

## Video and screen sharing

The guest page shows one tile per person on the call, with their camera or shared screen, and a tile can be tapped to enlarge it. A speaking guest has Mute, Camera, Share screen (on desktop browsers, which can share a screen) and Leave. Phones can watch a shared screen but not share one.

The page publishes the way Talon does, so each sees the other:

- **One stream**, labelled `camera`, with the microphone and one video sender. The video sender exists from the start, with no track until the camera or a share goes on.
- **The camera and a shared screen take turns** on that one sender, by `replaceTrack`, with no renegotiation. When the browser's own "Stop sharing" ends a share, the camera comes back if it was on.
- **No simulcast.** One encoding, so a shared screen is never sent as a blurry low layer.
- **`talon-video`** is a Galène usermessage, `true` while the camera or a share is on and `false` otherwise. Talon draws a person's video only after it, because every down link carries an empty video transceiver and Galène has no camera state. **`talon-mute`** says whether the microphone is off. Galène does not replay usermessages to newcomers, so both go again whenever someone joins.

## Way in 2: apps, for an app's own users

An app on the host's ship can host its own rooms and seat its own users in them as guests. The app decides who belongs. Trunk decides only whether this app may host calls at all.

```hoon
::  from another agent on our ship, as nouns on the trunk-action mark
[%app-room-open room=@t]
[%app-room-close room=@t]
[%app-room-rotate room=@t]
[%app-guest-ticket room=@t guest=@t speak=? req=@t]
```

```jsonc
// the answers, as %json facts on /app/<agent>, a path only that agent may watch
{"guest-ticket": {"room": "party-0v3a2", "guest": "<app's id>", "req": "<request id>",
                  "username": "guest-3fa9c07b12de5e81a7c4d230",
                  "location": "https://sfu.example/group/talon/<ship>/mud-world/party-0v3a2/<epoch>/",
                  "endpoint": "wss://sfu.example/ws", "token": "<jwt>", "expires": 1760003600,
                  "speak": true}}
{"guest-denied": {"room": "party-0v3a2", "req": "<request id>", "why": "apps may not host calls on this ship"}}
```

- **One app, its own rooms.** Gall names the poking agent in `sap.bowl`, and an app room is keyed by that agent and the room's name. An app cannot name another app's rooms or the owner's party lines. A room name is a `@tas`.
- **The app's id for a user maps to one guest id** for that room's life. An app that asks again for the same user gets the same `username`, so a re-ticket makes no duplicate on the line.
- **The owner decides.** The trunk page lists each app that has asked, with a switch. Every app starts switched off. The switch is the owner's action `{"app-hosting": {"agent": "mud-world", "allow": true}}`. While off, everything but closing a room is a `guest-denied`.
- **Answers come on a subscription.** A poke cannot return data, so the app watches `/app/<agent>` and matches answers by `req`. The facts are `%json`, so an app couples to field names and not to trunk's types.
- **Removing someone is a rotation.** Galène tokens cannot be revoked, so `app-room-rotate` moves the room to a new location, named by a new random epoch, and the app re-tickets everyone still welcome. They keep their guest ids. The removed person's old token opens only the old location, where nobody is left.
- **Where the rooms live.** A party line's Galène subgroup is `<ship>-<name>`, and an app room's is `<ship>/<agent>/<room>/<epoch>`. The character after the ship differs, so no line a remote admin opens can land on an app's room. App rooms run on the ship's own sidecar.
- **Limits:** at most 64 rooms per app and 256 guests in one. A room that asks for no ticket for a day closes itself, checked whenever any app acts.

An app's page that wants to interoperate with Talon publishes the way the guest page does (above).

Like notices, the per-app gate keeps careless apps in their lane. It does not stop a hostile one. Gall lets an agent name any origin for its poke. That is the same trust a ship already places in what it installs.

### Grubbery apps (wire 18)

Every grubbery app reaches trunk as the one gall agent `%grubbery`, so an app names itself, as calendar does for notices with `push-notice-as`. A named app is `grubbery/<name>` to trunk: its own switch on the trunk page ("calendar (through grubbery)"), its own rooms and room cap, and its own answer path.

```hoon
::  the same four actions, each naming the app; `app` is a @tas
[%app-room-open-as app=@t room=@t]
[%app-room-close-as app=@t room=@t]
[%app-room-rotate-as app=@t room=@t]
[%app-guest-ticket-as app=@t room=@t guest=@t speak=? req=@t]
```

- **Opening a room**, or asking for a link (wire 19), puts the app on the trunk page, switched off. One agent may name 64 apps at most, and trunk refuses more with `too many apps`.
- **Answers** come on `/app/grubbery/<name>`, as the same `guest-ticket`, `guest-denied` and `guest-link` JSON. A grubbery app gets them by asking the kernel to watch that path (`%gall-watch` with `[our %trunk /app/grubbery/<name>]`). The kernel keeps the facts under `/sys/gall/subs/<ship>/trunk/app/grubbery/<name>/`, but only the last one, so an earlier answer for the same room can look like the current one. Match answers by `req`, never by room, and make each `req` new, such as the room and the time. Send the first request only after the watch is acknowledged, which the kernel marks as live. An answer sent before that is lost.
- **Rooms** live on the call server at `<ship>/grubbery/<name>/<room>/<epoch>`, one segment deeper than a plain app's, so the two can never meet.
- **The kernel's trunk marc** must type the `-as` actions: the four room actions, and since wire 19 `app-guest-link-as`. The exact marc is `docs/grubbery-trunk-action.hoon` in this repo. Deploy it only after the ship's trunk has the wire that marc was written for (19 for the current one). A marc that names actions an older trunk lacks makes that trunk refuse every grubbery poke, notices included. The order is trunk, then the marc, then the app.
- **Permits:** the owner grants the app a permit to poke `%trunk`, and to read only its own `/sys/gall/subs/…/trunk/app/grubbery/<name>/` path. That path holds the ship's name, which a `weir.json` cannot know, and grubbery's roads have no stand-in for it yet. So the owner grants the exact road, `/sys/gall/subs/<ship>/trunk/app/grubbery/<name>/`, on grubbery's permits page. Never grant `/sys/gall/subs/` or a parent of it, which reads every app's tickets and links. A trunk scry would not help. Grubbery's `/sys/scry/` permit reaches every scry at once.
- **The page:** the app's page is on the ship's origin, so it joins Galène the way trunk's guest page does, loading `/apps/trunk/protocol.js`, never the call server's copy. To show in Talon, it publishes the way the guest page does ("Video and screen sharing", above).

The trust limit is the same as for notices. A name is whatever the app writes, and grubbery's kernel does not check it is the app's own. So one grubbery app with a permit to poke trunk could open, close or rotate rooms under another app's name. It cannot read the other app's tickets as long as its approved permits limit its reads to its own answer path, `/sys/gall/subs/<ship>/trunk/app/grubbery/<name>/`. A permit to read `/sys/gall/subs/` as a whole, or an app with no permits set at all, would let it read every app's. The full fix is for the kernel to stamp the calling app's name itself.

### An app's link (wire 19)

An app can also make a link that anyone may open, for people it does not know, such as the guests of a calendar event. The link leads to one of the app's rooms, so the app needs no page of its own.

```hoon
[%app-guest-link room=@t title=@t speak=? req=@t]
[%app-guest-link-as app=@t room=@t title=@t speak=? req=@t]
```

```jsonc
// the answer, on the app's path
{"guest-link": {"room": "e-3fa9", "req": "<request id>", "code": "<32 hex>",
                "path": "/apps/trunk/guest/<code>",
                "url": "https://calls.example/join/#urbit.example/<code>", "speak": true}}
```

- **One link per room.** Trunk makes the code, 32 hex digits, so no app picks one that can be guessed or one the owner's links use. Asking again for the same room gives the same code, with the new title and speak. An app that lost an answer asks again and gets the same URL.
- **The room need not be open.** The link outlives the room. When someone opens it, a room that closed itself for being idle opens again, with a new epoch. A rotation leaves the link alone, and whoever opens it next joins the new epoch.
- **Closing the room ends its link.** `app-room-close` is how an app ends a link, such as when the event it was for is deleted. To replace a link that leaked, close the room and ask again. The new link has a new code. The owner can end one with `revoke-invite` and its code. Apps' links are not listed in `/x/guests`, so the code is only in the link's URL.
- **Ending a link stops new joins and rejoins.** Whoever is on the call stays until they leave, since Galène checks a token only when someone joins. A rotation does not remove them either. It moves only the users the app tickets again.
- **The owner's switch gates it twice:** when the link is made, and whenever someone opens it. While it is off, the guest is told so.
- **Limits.** An app may have 1,000 links. The title and the request id are at most 128 bytes. A link's guests keep nothing on the ship, so they do not count toward an app room's 256.
- **Refusals.** Besides the switch, a link can be refused with `not a room name`, `id too long` or `too many links`, or with `too many apps` when the agent already names 64. `try again` means the new code met one already in use, so ask again. Without a call server the refusal is `no sfu configured`, and until the owner sets the ship's public address (below) it is `no public address set`. When the public address and the call server differ in scheme, one http and the other https, it is `public address and call server differ in http or https`, since the join page reaches the ship with its own scheme. Every refusal of a link carries its `req`, `too many apps` included. An `id too long` or `too many apps` refusal for a `req` over 128 bytes carries an empty `req` instead.

#### The join page

The URL is on the call server, not the ship: `<sfu base>/join/#<ship's host>/<code>`. A ship on a shared call server gets links on that server's domain, and one with its own call server gets links on its own.

1. Galène serves the join page from its static folder. It is the guest page's own three files: `guest.html` as `index.html`, `guest.js` and `guest.css`.
2. Galène's Content-Security-Policy lets that page connect only to its own origin, so it cannot ask the ship for a ticket. It sends the guest to the ship's page instead, at `/apps/trunk/guest/<code>#hop/<word>`, with a random word the tab keeps in its `sessionStorage`.
3. The ship's page gets the room and a ticket, as it would for itself, and sends the guest back to `<the ticket's origin>/join/#<host>/<code>/<room, ticket and word as JSON>`. It sends them only to the origin of the ticket's own location, the call server the ship chose, never to one a link names. The guest's secret stays on the ship's origin.
4. The join page takes the ticket out of the address bar, shows the host's name and address, asks for a name and joins on its own origin. It loads that server's own `protocol.js` and uses its own websocket, whatever the ticket says. It takes a ticket only from a trip to the ship that it started itself, with the word it took there. So a hand-made link, or a page that steers the tab while it is away, cannot show one ship's name and join another's room. After leaving, its Join again button gets a new ticket from the ship. When the page comes back, it asks the guest to press Join again.

The call runs on the call server's own origin, so Galène needs no `allowOrigin` entry for the ship, and nothing on the call server changes when another ship starts using it. The one exception is a ship on a trunk from before the word. It cannot send the word back, so its guests land on its own guest page, which needs the entry unless the nginx front drops the Origin header. Update a call server's join page only once its ships run the new trunk. The ticket rides in a fragment, which no server sees, as a listen link's token does. The guest sees two quick redirects before the Join button. A ticket lasts an hour, so a guest who waits longer before joining, or who drops out after an hour, goes to the ship again and presses Join once more.

The join page takes any code, so `<sfu base>/join/#<host>/<name>` works for the owner's permanent links too. It works for an invite, but the invite gives up its seat when the page loads, before the guest presses Join, since the ship's page fetches the ticket then. The join page also goes to whatever host a link names, without a click, so on a shared call server anyone can make a link there that leads to their own site's `/apps/trunk/guest/` path.

**The ship's public address** is the owner's to set, since trunk cannot learn it: `{"set-origin": "https://urbit.example"}`, or the field under "Apps that host calls" on the trunk page. Switching an app on from the ship's public https address fills it in. It is `http://` or `https://`, a host of lowercase letters, digits, dots and hyphens, and an optional `:port`, with nothing after. Its scheme must match the call server's, or apps cannot make links.

#### Ships on an app's call

A ship cannot join an app's room as itself yet. App rooms seat only guests, and `%ask` is for party lines. A ship's user opens the link like anyone else, and shows as a guest under the name they type. Seating ships as themselves would need a ship-to-ship message, a set of ships per room that the app gives, and a way for Talon to learn of the room from the app.

## Mixing ships and guests

A room can hold both. Members of a party line still join with `%join-room` and their `@p`, and guests join the same subgroup with their guest ids. Talon shows guests in the roster and the meeting view, marked as guests. Presence (`%who-is-on`, the occupancy count) counts ships only.

## What has to be true outside trunk

- **Galène must take the ship's origin, for pages on the ship.** The guest page at `/apps/trunk/guest/` is served by the ship, and Galène refuses a websocket from another origin unless its `data/config.json` lists it: `"allowOrigin": ["https://your.ship.example"]`. An app's own page on the ship needs the same. So does a member's page on their own ship when they join a line another ship hosts, so a shared call server would have to list every member's ship. The nginx front in `sidecar/README.md`, step 5, drops the websocket's Origin header instead, and then no ship needs an entry. Galène's `.status` sends no CORS header either, which is why every ticket carries `endpoint`. Native apps send no Origin header and are not affected. The call server's join page (wire 19) runs on Galène's own origin and needs no entry.
- **The join page, for apps' links (wire 19).** The call server serves the guest page's three files at `/join/`, from Galène's static folder (`sidecar/README.md`, step 4). The two copies talk only through the fragment shapes above, so a call server may run a newer or older copy than the ships that use it.
- **Each host ship should have its own Galène group and key.** Every ship that holds a group's key can mint a token for any room in it, so a sidecar several ships share should give each its own group (`sidecar/README.md`, step 1).
- **Galène must speak TLS before guests use an https ship.** A page served over https cannot load `protocol.js` from, or open a websocket to, plain http, because the browser blocks mixed content. The guest page says so rather than failing quietly. The fix is a TLS front for Galène (an nginx vhost with a certificate), `"proxyURL": "https://<that host>"` in Galène's `data/config.json` so `.status` names it, and `%set-sfu` pointed at its https base. `sidecar/README.md` has the steps.
- **The short link is optional.** One nginx rule on the call server's TLS host can send `https://<host>/<name>` to `https://<ship>/apps/trunk/guest/<name>`, as long as it skips Galène's own paths. `sidecar/README.md` has the rule.
- **TURN.** Guests reach Galène directly, since it has a public address. Galène's own TURN server must stay off (`-turn ''`, as the sidecar's compose file has it). It relays to any address, the host's loopback included, and every guest would get its password.
- **Capacity.** Galène forwards video without decoding it, so its CPU cost is small, and bandwidth is what grows. Each person's video goes to every other person. About ten people on camera is comfortable for one small server. A ship that hosts bigger or busier rooms should measure first, or run its own sidecar.

## Worked example: the MUD's party voice

The MUD on Urbit, `%mud-world`, is a plain gall agent. It seats players as guests, by browser cookie, and as citizens, by ship, all through the world ship's own pages. Its party voice was first built as a peer-to-peer WebRTC mesh. With guest seats it becomes:

1. The world's owner switches `mud-world` on under "Apps that host calls" on the trunk page.
2. A party forms. `%mud-world` watches `/app/mud-world` and sends `app-room-open` for `party-<group id>`.
3. A player presses Join party voice. `%mud-world` checks they are in that party and sends `app-guest-ticket` with the player's session as the app's id.
4. `%mud-world` relays the `guest-ticket` to that player's browser. The browser joins Galène with `protocol.js`, sending the character's name in its per-user data.
5. Someone leaves or is kicked: `app-room-rotate`, then a ticket for each who remains.
6. The party disbands: `app-room-close`.

The MUD drops its own signalling relay, its ICE handling and its coturn script. It keeps its party rules, its voice bar and its settings.

## Where the build departs from the proposal

The proposal's four open questions were settled as it proposed. Invites need only the owner's action, a guest's token lasts an hour, the guest page is served from the ship, and removal is by rotation, with no op connection. Beyond those:

- **Trunk never takes a display name.** Galène's per-user data comes from the client whatever trunk says, so the guest route and `app-guest-ticket` carry no name.
- **A guest id is the hash of a secret (wire 17),** not an id the page sends back. In wire 16 the page rejoined by sending its id, and any guest who saw another's id on the call could rejoin as them.
- **No renewal timer.** Galène checks a token only at join, so the page asks again only when it joins again.
- **An invite gives a path, not a URL,** because trunk did not know the ship's public URL. Since wire 19 the owner can set it (`set-origin`), but invites and the owner's links still give a path.
- **Listing is a scry.** `list-invites` and its fact became `/x/guests`, and `revoke-invite` takes the code alone.
- **Permanent named links (wire 17)** were not in the proposal. Recurring meetings need a link that outlives 30 days.
- **One switch per app, no global one.** Every app starts off, which is what the global switch was for.
- **Owner links only.** An admin of a party line hosted elsewhere cannot make a link yet. That needs a room-sig like `%share`.
- **Limits that bound state.** 256 guests per app room replaces 512 tickets an hour per app. The per-minute join limits were dropped. `uses` bounds new seats, and a rejoin makes no state.
- **App room locations are `<ship>/<agent>/<room>/<epoch>`, with a random epoch.** The proposal's `<ship>-<agent>-<room>-<epoch>` could collide with a party line a remote admin opens, and a counted epoch would restart when a room closed and opened again.
- **Tickets carry `endpoint`,** since a page on the ship cannot read Galène's `.status`.
