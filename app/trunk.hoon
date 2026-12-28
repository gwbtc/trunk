::  %trunk: call signaling router, ICE advertisement, party-line rooms.
::
::  1:1 (v1): local client pokes [%send ship sig]; we relay to the
::  peer's %trunk as a %trunk-signal poke. Inbound signals become
::  [%recv from sig] facts on /calls. Call state lives in the clients.
::
::  Party lines (v2): the host's ship owns the room. A member's client
::  pokes [%join-room host name]; that relays to the host's %trunk as
::  %trunk-room [%ask name]; the host checks membership and mints a
::  short-lived, room-scoped Galène ticket, which comes back as
::  [%grant ticket] and surfaces to the member's client on /calls.
::
::  The agent never sees media and never parses SDP. Its whole job is
::  the trust boundary: local-only actions, and a signal's `from` is
::  the cryptographic ames src, never a claim in the payload.
/-  trunk
/+  default-agent, mnemonym, trunk-guest, trunk-jwt, trunk-json, trunk-push
::  the owner's page at /apps/trunk, the guest's page, and the tile's icon.
::  The guest page's script and style are files of their own, since a
::  call server serves the same three files and Galène's CSP refuses
::  inline ones.
/*  page  %html  /app/trunk/page/html
/*  guest-page  %html  /app/trunk/guest/html
/*  guest-js  %js  /app/trunk/guest/js
/*  guest-css  %css  /app/trunk/guest/css
::  Galène 1.1's protocol.js, as the sidecar pins it (MIT)
/*  protocol  %js  /app/trunk/protocol/js
/*  icon  %svg   /app/trunk/icon/svg
|%
::  Rooms as they were before state-6. Old state versions must pin the
::  shape they were actually saved with. Referencing the evolving
::  +$ room:trunk alias silently rewrites history, and every migration
::  then reads the new shape out of an old noun.
+$  old-room  [title=@t members=(set ship)]
::  Lines before %7 were just [host name] -> title.
+$  old-lines  (map [=ship name=@t] @t)
::  ...and as they were in %6, before the per-room SFU.
+$  old-room-6
  [title=@t members=(set ship) admins=(set ship) listen=?]
::  ...and as saved by %7, before the group binding.
+$  old-room-7
  $:  title=@t
      members=(set ship)
      admins=(set ship)
      listen=?
      sfu=(unit sfu-config:trunk)
  ==
::  ...and as saved by %8, before the role gates.
+$  old-room-8
  $:  title=@t
      members=(set ship)
      admins=(set ship)
      listen=?
      sfu=(unit sfu-config:trunk)
      group=(unit group-source:trunk)
  ==
+$  versioned-state
  $%  state-0
      state-1
      state-2
      state-3
      state-4
      state-5
      state-6
      state-7
      state-8
      state-9
      state-10
      state-11
      state-12
      state-13
      state-14
      state-15
      state-16
      state-17
      state-18
      state-19
      state-20
      state-21
      state-22
      state-23
      state-24
  ==
+$  state-0  [%0 ~]
+$  state-1  [%1 ice=(list ice-server:trunk)]
::  %2 predates room announcements
+$  state-2
  $:  %2
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room)
  ==
::  %3 accepted a %grant from any ship. See +on-poke.
+$  state-3
  $:  %3
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room)
      known=old-lines
  ==
+$  state-4
  $:  %4
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room)
      ::  lines other ships have invited us to
      known=old-lines
      ::  rooms we have an outstanding %ask for. A ticket names an SFU
      ::  our client will publish its microphone to, so we only accept
      ::  one that answers a request we actually made.
      asked=(set [=ship name=@t])
  ==
::  %4 rang for any ship that asked. See +may-ring.
+$  state-5
  $:  %5
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room)
      known=old-lines
      asked=(set [=ship name=@t])
      ::  who may ring us. Enforced here rather than in the client:
      ::  a client-side filter still lets the poke land, still rings
      ::  a ship's other clients, and stops nothing for an app that
      ::  shares this agent.
      pol=policy:trunk
  ==
::  %5 rooms had no admins and no listen flag
+$  state-6
  $:  %6
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room-6)
      known=old-lines
      asked=(set [=ship name=@t])
      pol=policy:trunk
  ==
::  %6 rooms had no per-room SFU; lines carried only a title
+$  state-7
  $:  %7
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room-7)
      known=lines:trunk
      asked=(set [=ship name=@t])
      pol=policy:trunk
  ==
::  %8 rooms carry an optional group binding.
+$  state-8
  $:  %8
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t old-room-8)
      known=lines:trunk
      asked=(set [=ship name=@t])
      pol=policy:trunk
  ==
::  %9 rooms carry role gates, a moderation mute set, and the
::  mirrored per-seat roles that feed both.
+$  state-9
  $:  %9
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(set [=ship name=@t])
      pol=policy:trunk
  ==
::  %10 adds live presence: per room, the ships currently on the line
::  and when we last heard from each (heartbeat). Pruned on read by
::  +present-ttl, so it needs no timers and self-heals a client that
::  dropped without saying %left.
+$  state-10
  $:  %10
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(set [=ship name=@t])
      pol=policy:trunk
      present=(map @t (map ship @da))
  ==
::  %11 adds call recording announcement: per room, the ships currently
::  recording the line and when we last heard from each (heartbeat).
::  Pruned on read by +present-ttl exactly like presence, so it self-
::  heals a recorder that quit without saying %recording-off.
+$  state-11
  $:  %11
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(set [=ship name=@t])
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
  ==
::  %11 kept `asked` as a bare set, so an ask a host never answered
::  stayed in it forever: nothing deletes an entry except the matching
::  %grant or %deny. Stamping each ask lets +prune-asked age them out,
::  the same read-time TTL trick presence and recording already use.
+$  state-12
  $:  %12
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
  ==
::  %13 announces presence instead of only answering asks. `beat` is
::  when the presence timer we set is due, ~ if none is armed. A host
::  needs it because a push-only line has one blind spot: the last
::  ship on it dying without saying %left leaves nothing to trigger a
::  recount, and the line would read "occupied" forever. One timer,
::  armed only while somebody is on a line, closes it.
+$  state-13
  $:  %13
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
  ==
::  %14 sends push hints to our own devices (wire 11), so the ship
::  replaces Talon's off-ship relay and no +code leaves it.
::    push  our devices, by the id each one minted
::    seen  posts already pushed, so a re-watch never pushes twice;
::          pruned to +fresh-for:trunk-push
::    rung  rings we pushed, so a cancel goes only where one rang
+$  state-14
  $:  %14
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      ::  pinned as saved: +rung:trunk-push gained the devices rung
      rung=(map @t [at=@da answered=?])
  ==
::  %15 lets the owner pick which kinds of push the ship sends, and
::  keeps what the debug page shows (wire 12).
::    kinds  ship-wide switches; an upgrade starts with all of them on
::    log    the latest push decisions and failures, newest first,
::           capped at +log-cap:trunk-push; chat ids are never kept
::    meta   each device's registration, last send and last answer
::    drops  the devices the ship removed lately, and why
::    badge  the app-icon count, and what each iPhone was last told
::    flight pushes that may be sent again, by nonce, until answered
+$  state-15
  $:  %15
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      ::  pinned: +hint:trunk-push's %notice gained its sender in wire 14
      flight=(map @uv flight-15)
  ==
::  a push that may be sent again, as wire 12 and 13 saved it
+$  flight-15  [id=@t target=@ hint=hint-15 tries=@ud]
+$  hint-15
  $%  $:  %message
          whom=@t
          id=@t
          parent=(unit @t)
          author=(unit @t)
          preview=(unit @t)
      ==
      [%read whom=@t]
      [%ring from=@p id=@t]
      [%ring-cancel id=@t reason=@t]
      [%test nonce=@t]
      [%notice tag=@t title=@t body=@t open=json]
      [%badge n=@ud]
  ==
::  a push that may be sent again, as states 16 to 22 saved it
+$  flight-16  [id=@t target=@ hint=hint-16 tries=@ud]
+$  hint-16
  $%  $:  %message
          whom=@t
          id=@t
          parent=(unit @t)
          author=(unit @t)
          preview=(unit @t)
      ==
      [%read whom=@t]
      [%ring from=@p id=@t]
      [%ring-cancel id=@t reason=@t]
      [%test nonce=@t]
      [%notice from=@t via=@t tag=@t title=@t body=@t open=json]
      [%badge n=@ud]
  ==
::  %16 knows which apps send notices (wire 14): each one's switch,
::  its count this hour against its own hourly cap, and its
::  history, for the trunk page.
+$  state-16
  $:  %16
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      ::  pinned: +hint:trunk-push's %message gained title and avatar in
      ::  state-23
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
  ==
::  %17 seats guests (wire 16): people with no ship, by an invite the
::  owner made or through an app on our ship.
::    invites  by code; pruned of the expired when one is made
::    apps     other agents' rooms, by [agent room]
::    hosts    each app that has asked to host calls, and whether the
::             owner lets it. One that asks starts switched off.
+$  state-17
  $:  %17
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [agent=@tas room=@t] app-room:trunk)
      hosts=(map @tas ?)
  ==
::  %18 has permanent guest links (wire 17), by the name the owner gave
::  each. A link never expires, has no seat limit and keeps no guests.
+$  state-18
  $:  %18
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [agent=@tas room=@t] app-room:trunk)
      hosts=(map @tas ?)
      links=(map @t guest-link:trunk)
  ==
::  %19 keys app rooms and switches by the app's id (wire 18): the agent,
::  or '<agent>/<name>' for an app that names itself, as each grubbery
::  app does.
+$  state-19
  $:  %19
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
  ==
::  %20 has apps' guest links (wire 19), by code, and the ship's public
::  address, which those links name.
+$  state-20
  $:  %20
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
  ==
::  %21 has the agents that asked to hear call events (wire 20), and
::  whether the owner lets each.
+$  state-21
  $:  %21
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
      listeners=(map @t ?)
  ==
::  %22 has the rings nobody has answered yet, each with its offer, for
::  a client that opens /calls after they came (wire 21).
+$  state-22
  $:  %22
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight-16)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
      listeners=(map @t ?)
      waiting=(map ship [id=@t at=@da offer=(unit [sdp=@t fpr=@t])])
  ==
::  %23 widens the %message hints in flight with the sender's display
::  title and avatar URL, read from %contacts at push time (wire 22).
+$  state-23
  $:  %23
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight:trunk-push)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
      listeners=(map @t ?)
      waiting=(map ship [id=@t at=@da offer=(unit [sdp=@t fpr=@t])])
  ==
::  %24 remembers each peek sent to a host and not yet acked by its
::  ship, so a silent host is asked once and not once per tap.
+$  state-24
  $:  %24
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung:trunk-push
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t device-meta:trunk-push)
      drops=(list drop:trunk-push)
      badge=badge-state:trunk-push
      flight=(map @uv flight:trunk-push)
      senders=(map @t sender:trunk-push)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
      listeners=(map @t ?)
      waiting=(map ship [id=@t at=@da offer=(unit [sdp=@t fpr=@t])])
      peeking=(map [=ship name=@t] @da)
  ==
::  The %21 that wire 19's release saved on live ships. Two states were
::  called %21. That release was built from the push-profile branch
::  (PR #24), where %21 widened the %message hints in flight with the
::  sender's title and avatar. The call-event branch (PR #28) and the
::  replayed ring (PR #31) took %21 and %22 for themselves before #24
::  landed, and #24 was renumbered to %23. So a ship that never took
::  those two holds a %21 with the widened hints and no `listeners`,
::  while this tree's %21 has `listeners` and the older hints. Their
::  tags are the same and a type check passes for either, so +on-load
::  tells them apart by the noun (see there). Every type below is
::  pinned to what that release saved, as AGENTS.md says, so that a
::  later change to +hint, +sender and the rest cannot stop it loading.
+$  flight-21-live  [id=@t target=@ hint=hint-21-live tries=@ud]
+$  hint-21-live
  $%  $:  %message
          whom=@t
          id=@t
          parent=(unit @t)
          author=(unit @t)
          title=(unit @t)
          avatar=(unit @t)
          preview=(unit @t)
      ==
      [%read whom=@t]
      [%ring from=@p id=@t]
      [%ring-cancel id=@t reason=@t]
      [%test nonce=@t]
      [%notice from=@t via=@t tag=@t title=@t body=@t open=json]
      [%badge n=@ud]
  ==
+$  rung-21-live  (map @t [at=@da answered=? to=(set @t)])
+$  meta-21-live
  $:  registered=@da
      sent=(unit [at=@da kind=@tas])
      last=(unit [at=@da code=@ud])
  ==
+$  drop-21-live  [at=@da id=@t platform=@tas reason=@t]
+$  badge-21-live  [n=(unit @ud) sent=(map @t @ud) timer=(unit @da)]
+$  sender-21-live
  $:  name=@t
      agent=@tas
      allowed=?
      first=@da
      last=(unit @da)
      hour=[start=@da n=@ud]
      sent=@ud
      held=@ud
      waiting=(list [tag=@t title=@t body=@t open=json])
      waited=@ud
      timer=(unit @da)
      cap=@ud
  ==
+$  state-21-live
  $:  %21
      ice=(list ice-server:trunk)
      sfu=sfu-config:trunk
      hosted=(map @t room:trunk)
      known=lines:trunk
      asked=(map [=ship name=@t] @da)
      pol=policy:trunk
      present=(map @t (map ship @da))
      recording=(map @t (map ship @da))
      beat=(unit @da)
      push=(map @t push-device:trunk)
      seen=(map @t @da)
      rung=rung-21-live
      kinds=push-kinds:trunk
      log=(list push-note:trunk)
      meta=(map @t meta-21-live)
      drops=(list drop-21-live)
      badge=badge-21-live
      flight=(map @uv flight-21-live)
      senders=(map @t sender-21-live)
      invites=(map @t invite:trunk)
      apps=(map [app=@t room=@t] app-room:trunk)
      hosts=(map @t ?)
      links=(map @t guest-link:trunk)
      app-links=(map @t app-link:trunk)
      origin=@t
  ==
+$  card  card:agent:gall
::  the actions another agent may send for its own rooms (wire 16)
+$  app-tag
  $?  %app-room-open  %app-room-close  %app-room-rotate  %app-guest-ticket
      ::  the same, for an app the agent names (wire 18)
      %app-room-open-as  %app-room-close-as  %app-room-rotate-as  %app-guest-ticket-as
      ::  a link to one of its rooms, for anyone (wire 19)
      %app-guest-link  %app-guest-link-as
  ==
::  how long a minted ticket stays valid. Long enough for a call that
::  outlasts a conversation, short enough that a removed member loses
::  access without a key rotation.
++  ticket-ttl  ^~((div ~h6 ~s1))
::  how many party-line invitations we will remember from the network.
::  The wire this desk speaks.
::
::  BUMP THIS on any change to the JSON shapes in lib/trunk-json.hoon.
::  A client mirrors those by hand. There is no generator between them,
::  and every drift so far has surfaced as a silent no-op rather than
::  an error: a poke gall could not cast, a switch that did nothing.
::  With a version the client can say "your ship's Trunk is too old"
::  instead of appearing broken.
++  wire-version  22
++  present-ttl  ~s90
++  invite-cap  256
::  how many agents may be on the list of call event listeners
++  listener-cap  64
::  how many ships' unanswered rings we keep for a client that opens
::  /calls late, and the largest offer kept with one, in bytes. An SDP
::  is a few kilobytes. Ships on the allow list are always kept.
++  waiting-cap  16
++  offer-cap  65.536
::  ...and how many of them one host may have there
++  host-line-cap  32
::  how many lines one ship will host. A remote admin can open one, so
::  this is the brake on that.
++  room-cap  64
::  the most members, or admins, a ship may name for a line it opens here
++  roster-cap  256
::  the longest title or call server address another ship may give us
++  title-cap  256
::  rings we push at once: more than this means someone is ringing with
::  new call ids to buzz the owner's phones, so the rest go unpushed
++  live-ring-cap  4
::  iris must not follow a push server's redirect: it would send the
::  same request to wherever the server pointed, our own network too
++  no-redirects  ^-(outbound-config:iris =/(c *outbound-config:iris c(redirects 0)))
::  the longest a listen link may live. Galène's tokens are stateless,
::  so nothing can revoke one early. A short cap is the only brake.
++  listen-ttl-cap  ^~((div ~h1 ~s1))
::  +upgrade-flight: a retry from before wire 14. A notice in it names
::  no app, and goes without one.
++  upgrade-flight
  |=  old=(map @uv flight-15)
  ^-  (map @uv flight:trunk-push)
  %-  ~(run by old)
  |=  f=flight-15
  ^-  flight:trunk-push
  :^  id.f  target.f
    ?-  -.hint.f
      %message  [%message whom.hint.f id.hint.f parent.hint.f author.hint.f ~ ~ preview.hint.f]
      %notice   [%notice '' '' +.hint.f]
      ?(%read %ring %ring-cancel %test %badge)  hint.f
    ==
  tries.f
::
++  upgrade-flight-16
  |=  old=(map @uv flight-16)
  ^-  (map @uv flight:trunk-push)
  %-  ~(run by old)
  |=  f=flight-16
  ^-  flight:trunk-push
  :^  id.f  target.f
    ?.  ?=(%message -.hint.f)  hint.f
    [%message whom.hint.f id.hint.f parent.hint.f author.hint.f ~ ~ preview.hint.f]
  tries.f
::
::  +upgrade-rooms: rooms before state-6 had only [title members].
::  Pure, so it lives out here rather than in the agent core. That
::  core admits exactly its ten arms.
++  upgrade-rooms
  |=  old=(map @t old-room)
  ^-  (map @t room:trunk)
  %-  ~(run by old)
  |=  r=old-room
  ^-  room:trunk
  [title.r members.r ~ %.n ~ ~ ~ ~ ~ ~]



::
::  +upgrade-lines: a remembered invitation used to be just a title.
::  Nothing is known about its settings until the host announces
::  again, so assume the conservative values.
++  upgrade-lines
  |=  old=old-lines
  ^-  lines:trunk
  %-  ~(run by old)
  |=  t=@t
  ^-  line:trunk
  [t %.n '']
::
::  How long an unanswered ask is kept. The client gives up after 15s
::  and ignores a later grant, so this only has to be long enough to
::  claim an answer that is merely slow, well short of forever.
++  asked-ttl  ~m5
::  +prune-asked: drop asks older than +asked-ttl. Called where asks
::  are added, so growth is bounded by the rate of asking with no
::  timer to maintain. A host that never answers used to leave one
::  entry per attempt, permanently.
++  prune-asked
  |=  [asked=(map [=ship name=@t] @da) now=@da]
  ^-  (map [=ship name=@t] @da)
  %-  ~(gas by *(map [=ship name=@t] @da))
  %+  skim  ~(tap by asked)
  |=  [k=[=ship name=@t] t=@da]
  ?|((gth t now) (lth (sub now t) asked-ttl))
::
::  How long a peek we sent counts as still waiting on its ack. Ames
::  keeps the message and retries it until the host takes it, so one is
::  enough. If the host's ship is up but its flow is wedged, no ack ever
::  comes and every ask is swallowed until this runs out, so it is an
::  hour, not longer: a user waits on a line that exists. An hour still
::  caps a dead host at about 24 queued peeks a day per line.
++  peek-hold  ~h1
::  +prune-peeking: drop peeks older than +peek-hold. Called before the
::  gate, so the map cannot grow past the peeks of one hour. A peek
::  dated after now, as after the clock went back, is dropped too:
::  kept, it would hold that line until the clock caught up.
++  prune-peeking
  |=  [peeking=(map [=ship name=@t] @da) now=@da]
  ^-  (map [=ship name=@t] @da)
  %-  ~(gas by *(map [=ship name=@t] @da))
  %+  skim  ~(tap by peeking)
  |=  [k=[=ship name=@t] t=@da]
  ?&((lte t now) (lth (sub now t) peek-hold))
::  +stamp-asked: the %11 set becomes a map dated now, so anything
::  genuinely in flight across the upgrade survives one TTL rather
::  than being dropped on the floor.
++  stamp-asked
  |=  [old=(set [=ship name=@t]) now=@da]
  ^-  (map [=ship name=@t] @da)
  %-  ~(gas by *(map [=ship name=@t] @da))
  %+  turn  ~(tap in old)
  |=(k=[=ship name=@t] [k now])
::
::  +rekey-apps, +rekey-hosts: app rooms and switches as states 17 and
::  18 kept them, by agent, now by app id. An agent's id is its name.
++  rekey-apps
  |=  old=(map [agent=@tas room=@t] app-room:trunk)
  ^-  (map [app=@t room=@t] app-room:trunk)
  (malt (turn ~(tap by old) |=([[a=@tas r=@t] x=app-room:trunk] [[`@t`a r] x])))
::
++  rekey-hosts
  |=  old=(map @tas ?)
  ^-  (map @t ?)
  (malt (turn ~(tap by old) |=([a=@tas y=?] [`@t`a y])))
::
::  +forget-room: close a room we host, and end its guest links with
::  it, so a line opened again under the same name, by us or by a ship
::  that may open one here, does not take them back. Its presence goes
::  too, or the presence timer would re-arm for a line that is gone.
++  forget-room
  |=  [name=@t s=state-24]
  ^-  state-24
  %=  s
    hosted     (~(del by hosted.s) name)
    invites    (drop-invites:trunk-guest name invites.s)
    links      (drop-links:trunk-guest name links.s)
    present    (~(del by present.s) name)
    recording  (~(del by recording.s) name)
  ==
::
::  The policy a ship starts with: ring for anyone, block nobody.
::  Always assign this explicitly. Never lean on the bunt of
::  +$ policy, which forks to %allow and locks the ship down.
++  open-policy  `policy:trunk`[%open ~ ~]
::  +spine-len: how many elements a tuple has, counting its last one.
::  +on-load uses it to tell the %21 that has listeners from the %21
::  that has none.
++  spine-len
  |=  n=*
  ^-  @ud
  ?@  n  1
  +($(n +.n))
--
=|  state-24
=*  state  -
^-  agent:gall
=<
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %.n) bowl)
    hc    ~(. +> bowl)
::
::  A fresh install must start OPEN. Not decorative: `on-init` used to
::  be a bare ``this`, which leaves the bunt of the state, and the
::  bunt of ?(%open %allow) is %allow, the last case, not the first.
::  Every newly installed ship therefore came up in allow-mode with an
::  empty allow set and silently refused every caller, while the
::  migration paths below set the policy explicitly and looked fine.
::  Nothing caught it because every test ship was an upgrade.
::  The push switches likewise: their bunt has channel posts off.
++  on-init
  :-  ~[bind-card:hc]
  this(pol.state open-policy, kinds.state all-kinds:trunk-push)
++  on-save  !>(state)
++  on-load
  |=  old-vase=vase
  ^-  (quip card _this)
  ::  The live %21 (see state-21-live) has the tag %21 and 26 elements,
  ::  one fewer than this tree's %21. Tell them apart by the noun, not
  ::  by its type: a vase of the void type nests in every type, and a
  ::  nest check passes for both shapes. A %21 of any other length, or
  ::  one that does not fit the live type, goes the normal way and is
  ::  refused there, as before. This runs first and never crashes.
  =/  live=(unit state-21-live)
    ?.  ?&(?=(^ q.old-vase) =(%21 -.q.old-vase) =(26 (spine-len q.old-vase)))  ~
    (mole |.(;;(state-21-live q.old-vase)))
  ?^  live
    ::  the %20 branch's cards: re-arm the activity watch and the groups
    ::  mirror, which every state that predates them needs
    =/  o=state-21-live  u.live
    :-  :-  bind-card:hc
        (weld (activity-cards:hc push.o) (mirror-sub-cards:hc hosted.o))
    %=  this
      state
    :*  %24  ice.o  sfu.o  hosted.o
        known.o  asked.o  pol.o
        present.o  recording.o  beat.o
        push.o  seen.o  rung.o  kinds.o  log.o
        meta.o  drops.o  badge.o  flight.o  senders.o
        invites.o  apps.o  hosts.o  links.o  app-links.o  origin.o  ~  ~  ~
    ==  ==
  =/  old  !<(versioned-state old-vase)
  ::  every load binds /apps/trunk again; eyre keeps it ours
  =-  [[bind-card:hc -<] ->]
  ?-  -.old
    %0  `this(state [%24 ~ ['' '' ''] ~ ~ ~ open-policy ~ ~ ~ ~ ~ ~ all-kinds:trunk-push ~ ~ ~ [~ ~ ~] ~ ~ ~ ~ ~ ~ ~ '' ~ ~ ~])
    %1  `this(state [%24 ice.old ['' '' ''] ~ ~ ~ open-policy ~ ~ ~ ~ ~ ~ all-kinds:trunk-push ~ ~ ~ [~ ~ ~] ~ ~ ~ ~ ~ ~ ~ '' ~ ~ ~])
    %2  `this(state [%24 ice.old sfu.old (upgrade-rooms hosted.old) ~ ~ open-policy ~ ~ ~ ~ ~ ~ all-kinds:trunk-push ~ ~ ~ [~ ~ ~] ~ ~ ~ ~ ~ ~ ~ '' ~ ~ ~])
    %3
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  (upgrade-rooms hosted.old)
      (upgrade-lines known.old)  ~  open-policy  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  upgrading must not silently start refusing calls, so an existing
  ::  ship keeps ringing for anyone until its owner says otherwise.
    %4
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  (upgrade-rooms hosted.old)
      (upgrade-lines known.old)  (stamp-asked asked.old now.bowl)  open-policy  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  existing rooms gain no admins and no anonymous listening: both
  ::  are things you opt into, never things an upgrade turns on.
    %5
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  (upgrade-rooms hosted.old)
      (upgrade-lines known.old)  (stamp-asked asked.old now.bowl)  pol.old  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %6 already had admins and the listen flag; it gains only the
  ::  per-room SFU, unset.
    %6
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  (~(run by hosted.old) |=(r=old-room-6 `room:trunk`[title.r members.r admins.r listen.r ~ ~ ~ ~ ~ ~]))
      (upgrade-lines known.old)  (stamp-asked asked.old now.bowl)  pol.old  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %7 rooms gain the group binding, unset.
    %7
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  (~(run by hosted.old) |=(r=old-room-7 `room:trunk`[title.r members.r admins.r listen.r sfu.r ~ ~ ~ ~ ~]))
      known.old  (stamp-asked asked.old now.bowl)  pol.old  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %8 rooms gain the role gates and mute set, unset, and empty
  ::  seat-roles. Sweep the group mirror now if its watch is live:
  ::  otherwise a gate set right after the upgrade would consult
  ::  empty seat-roles and admit nobody but admins until the group
  ::  next happens to change.
    %8
  =.  state
    :*  %24  ice.old  sfu.old  (~(run by hosted.old) |=(r=old-room-8 `room:trunk`[title.r members.r admins.r listen.r sfu.r group.r ~ ~ ~ ~]))
        known.old  (stamp-asked asked.old now.bowl)  pol.old  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
    ==
  =/  w  (~(get by wex.bowl) [/groups-mirror our.bowl %groups])
  ?.  ?~(w %.n acked.u.w)  `this
  =^  cards  hosted.state  (mirror-sweep:hc hosted.state)
  [cards this]
  ::  %9 gains live presence, unset.
    %9
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  (stamp-asked asked.old now.bowl)  pol.old  ~  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %10 gains the recording set, unset.
    %10
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  (stamp-asked asked.old now.bowl)  pol.old  present.old  ~  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %11 gains dated asks so they can be pruned.
    %11
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  (stamp-asked asked.old now.bowl)  pol.old
      present.old  recording.old  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
    %12
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  ~  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %13 gains the push registry, empty.
    %13
  :-  ~
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old  ~  ~  ~  all-kinds:trunk-push  ~  ~  ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %14 gains the push switches, all on, and an empty log. Its rung
  ::  calls are dropped: they did not keep which devices rang, and they
  ::  are a minute old at most.
    %14
  :-  (activity-cards:hc push.old)
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  ~  all-kinds:trunk-push  ~
      (~(run by push.old) |=(* `device-meta:trunk-push`[now.bowl ~ ~]))
      ~  [~ ~ ~]  ~  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %15 gains the app senders, none yet, and keeps its retries
    %15
  :-  (activity-cards:hc push.old)
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight flight.old)  ~  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %16 gains guest seats: no invites, no app rooms, no app may host
    %16
  :-  (activity-cards:hc push.old)
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old  ~  ~  ~  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %17 gains permanent guest links, none yet
    %17
  :-  (activity-cards:hc push.old)
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  (rekey-apps apps.old)  (rekey-hosts hosts.old)  ~  ~  ''  ~  ~  ~
  ==  ==
  ::  %18 keys app rooms and switches by app, which may be named
    %18
  :-  (activity-cards:hc push.old)
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  (rekey-apps apps.old)  (rekey-hosts hosts.old)  links.old  ~  ''  ~  ~  ~
  ==  ==
  ::  %19 gains apps' guest links, none yet, and no public address
    %19
  :-  (weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old))
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  apps.old  hosts.old  links.old  ~  ''  ~  ~  ~
  ==  ==
  ::  %20 gains the call event listeners, none yet
    %20
  :-  (weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old))
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  apps.old  hosts.old  links.old  app-links.old  origin.old  ~  ~  ~
  ==  ==
  ::  %21 gains the rings still waiting, none yet
    %21
  :-  (weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old))
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  apps.old  hosts.old  links.old  app-links.old  origin.old  listeners.old  ~  ~
  ==  ==
  ::  %22 gains the sender's title and avatar on messages in flight
    %22
  :-  (weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old))
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  (upgrade-flight-16 flight.old)  senders.old
      invites.old  apps.old  hosts.old  links.old  app-links.old  origin.old  listeners.old  waiting.old  ~
  ==  ==
  ::  %23 gains the peeks sent and not yet acked, none yet
    %23
  :-  (weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old))
  %=  this
    state
  :*  %24  ice.old  sfu.old  hosted.old
      known.old  asked.old  pol.old
      present.old  recording.old  beat.old
      push.old  seen.old  rung.old  kinds.old  log.old
      meta.old  drops.old  badge.old  flight.old  senders.old
      invites.old  apps.old  hosts.old  links.old  app-links.old  origin.old  listeners.old  waiting.old  ~
  ==  ==
  ::  a reload: re-arm the activity watch if it went missing.
    %24  [(weld (activity-cards:hc push.old) (mirror-sub-cards:hc hosted.old)) this(state old)]
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  =;  out=(quip card _this)
    ::  the page's route runs this arm again, which already added them
    ?:  =(%handle-http-request mark)  out
    [(overhear:hc -.out) +.out]
  ?+    mark  (on-poke:def mark vase)
  ::
  ::  local client actions
      %trunk-action
    ?>  =(src.bowl our.bowl)
    =/  act  !<(action:trunk vase)
    ::  another agent on our ship may send a notice, or use its own
    ::  rooms for guests, and nothing else
    ?>  ?|  by-owner:hc
            ?=(?(%push-notice %push-notice-as) -.act)
            ?=(app-tag -.act)
        ==
    ?-    -.act
        %set-ice  `this(ice.state servers.act)
    ::  the key signs every ticket, so one that is not base64url would
    ::  sign with nothing and every join would fail. '' is no server.
        %set-sfu
      ?>  |(=('' key.sfu-config.act) ?=(^ (de-b64:trunk-jwt key.sfu-config.act)))
      `this(sfu.state sfu-config.act)
    ::  the ship's public address, which apps' links name (wire 19)
        %set-origin
      ?>  (valid-origin:trunk-guest origin.act)
      `this(origin.state origin.act)
    ::
    ::  push hints (wire 11). The registry is the owner's alone, by the
    ::  checks above. A device that iris could never reach is refused
    ::  here rather than failing on every push.
        %push-register
      ?>  (valid-device:trunk-push push-device.act)
      ?>  ?|  (~(has by push.state) id.act)
              (lth ~(wyt by push.state) device-cap:trunk-push)
          ==
      ::  Talon registers on every launch; only a change is news
      =?  log.state  !=(`push-device.act (~(get by push.state) id.act))
        %^  note:trunk-push  log.state  now.bowl
        "{(trip id.act)}: registered ({(trip -.target.push-device.act)})"
      =?  meta.state  !(~(has by meta.state) id.act)
        (~(put by meta.state) id.act [now.bowl ~ ~])
      ::  a new target is a new app install, which shows no count yet
      =/  had  (~(get by push.state) id.act)
      =/  fresh=?  |(?=(~ had) !=(target.u.had target.push-device.act))
      =?  sent.badge.state  fresh  (~(del by sent.badge.state) id.act)
      =.  push.state  (~(put by push.state) id.act push-device.act)
      ::  and a device that shows a count gets the current one now, not
      ::  at the next change
      =/  n  n.badge.state
      =^  bcards  state
        ?.  &(fresh (~(has in caps.push-device.act) 'badge') ?=(^ n))
          [~ state]
        (send:hc state (my [id.act push-device.act]~) [%badge u.n])
      :_(this (weld (activity-cards:hc push.state) bcards))
    ::
        %push-unregister
      =?  log.state  (~(has by push.state) id.act)
        (note:trunk-push log.state now.bowl "{(trip id.act)}: removed")
      =.  push.state  (~(del by push.state) id.act)
      =.  meta.state  (~(del by meta.state) id.act)
      =.  sent.badge.state  (~(del by sent.badge.state) id.act)
      ::  with no device left the /v4 watch goes, and its count with it
      =?  n.badge.state  =(~ push.state)  ~
      :_(this (activity-cards:hc push.state))
    ::
    ::  one push to one device at once, past the level and the
    ::  freshness checks, so the app can prove the whole path before
    ::  it leaves the old relay. An unknown id crashes: a nack.
        %push-test
      =/  dev  (~(got by push.state) id.act)
      =^  cards  state  (send:hc state (my [id.act dev]~) [%test nonce.act])
      [cards this]
    ::
        %push-kinds
      =.  log.state
        (note:trunk-push log.state now.bowl "push settings changed")
      `this(kinds.state push-kinds.act)
    ::
    ::  any agent on our ship may send one. It is theirs to decide what
    ::  is worth it: Talon's levels do not apply, only the notices
    ::  switch, the app's own switch and cap, and each device's caps. A
    ::  bad one crashes: a nack.
        %push-notice
      =^  cards  state
        (notice:hc state ~ tag.act title.act body.act open.act)
      [cards this]
    ::
        %push-notice-as
      =^  cards  state
        (notice:hc state `app.act tag.act title.act body.act open.act)
      [cards this]
    ::
    ::  an app's switch and hourly cap, which no app may set for itself
        %push-app
      ?>  (lte cap.act max-cap:trunk-push)
      =/  x  (~(got by senders.state) id.act)
      =/  limit  ?:(=(0 cap.act) "no hourly limit" "at most {<cap.act>} an hour")
      =.  log.state
        %^  note:trunk-push  log.state  now.bowl
        "{(trip name.x)}: notices {?:(allow.act "allowed" "switched off")}, {limit}"
      =.  senders.state
        (~(put by senders.state) id.act x(allowed allow.act, cap cap.act))
      `this
    ::
    ::  guest seats (wire 16). An invite to a room we host, for people
    ::  with no ship: the owner's alone. Bad numbers crash: a nack.
        %invite-guests
      ?>  (~(has by hosted.state) name.act)
      ?>  &((gth uses.act 0) (lte uses.act uses-cap:trunk-guest) (gth ttl.act 0))
      =/  live
        (live:trunk-guest invites.state now.bowl ~(key by hosted.state))
      ?>  (lth ~(wyt by live) guest-invite-cap:trunk-guest)
      =/  ttl  (min ttl.act invite-ttl-cap:trunk-guest)
      =/  code  (new-code:trunk-guest eny.bowl)
      =/  =invite:trunk
        [name.act speak.act (add now.bowl (mul ttl ~s1)) uses.act ~]
      :-  ~[(fact:hc [%guest-invite code invite])]
      this(invites.state (~(put by live) code invite))
    ::
    ::  A guest it seated stays on the line until they leave. They
    ::  cannot rejoin after this. It removes a permanent link too, and
    ::  an app's link (wire 19), whose code is in its URL.
        %revoke-invite
      =.  invites.state  (~(del by invites.state) code.act)
      =.  app-links.state  (~(del by app-links.state) code.act)
      `this(links.state (~(del by links.state) code.act))
    ::
    ::  a permanent link (wire 17), under a name the owner picks. Making
    ::  one again under the same name moves it to another room.
        %guest-link
      ?>  (~(has by hosted.state) name.act)
      ?>  (valid-name:trunk-guest code.act)
      ?<  (~(has by invites.state) code.act)
      ?<  (~(has by app-links.state) code.act)
      ?>  ?|  (~(has by links.state) code.act)
              (lth ~(wyt by links.state) links-cap:trunk-guest)
          ==
      =/  =guest-link:trunk  [name.act speak.act]
      :-  ~[(fact:hc [%guest-link code.act guest-link])]
      this(links.state (~(put by links.state) code.act guest-link))
    ::
        app-tag
      =^  cards  state  (app-action:hc state act)
      [cards this]
    ::
    ::  whether an app may host calls, which no app may set for itself
        %app-hosting
      `this(hosts.state (~(put by hosts.state) agent.act allow.act))
    ::
    ::  whether an agent may hear call events (wire 20), which no agent
    ::  may set for itself. It keeps its watch and is told of the change.
        %app-events
      ?>  (~(has by listeners.state) agent.act)
      :-  ~[(heard-fact:hc ~[/events/[agent.act]] (access-to-json:trunk-json allow.act))]
      this(listeners.state (~(put by listeners.state) agent.act allow.act))
    ::
    ::  take an agent off that list, for one that is gone. A new agent of
    ::  the same name must then ask again, and so must a live one: the
    ::  kick has it watch again, which lists it switched off.
        %app-events-forget
      :-  ~[[%give %kick ~[/events/[agent.act]] ~]]
      this(listeners.state (~(del by listeners.state) agent.act))
    ::
    ::  policy edits. Each echoes the whole policy back on /calls so a
    ::  ship's other devices converge without re-scrying.
        %set-call-mode
      =/  new  pol.state(mode mode.act)
      :-  ~[(fact:hc [%policy new])]  this(pol.state new)
    ::
        %allow
      =/  new  pol.state(allow (~(put in allow.pol.state) ship.act))
      :-  ~[(fact:hc [%policy new])]  this(pol.state new)
    ::
        %unallow
      =/  new  pol.state(allow (~(del in allow.pol.state) ship.act))
      :-  ~[(fact:hc [%policy new])]  this(pol.state new)
    ::
    ::  blocking also drops any allow entry, so the two lists can never
    ::  disagree about one ship, and forgets the lines it announced to
    ::  us, so a blocked ship keeps no place in our list of lines.
        %block
      =/  new
        %=  pol.state
          block  (~(put in block.pol.state) ship.act)
          allow  (~(del in allow.pol.state) ship.act)
        ==
      =/  gone=(list [=ship name=@t])
        (skim ~(tap in ~(key by known.state)) |=([s=ship @t] =(s ship.act)))
      :-  :-  (fact:hc [%policy new])
          (turn gone |=([s=ship n=@t] (fact:hc [%shut s n])))
      %=  this
        pol.state    new
        known.state  (malt (skip ~(tap by known.state) |=([k=[s=ship @t] *] =(s.k ship.act))))
        ::  and a join we asked of it, so a grant still on its way
        ::  does not take us into its room
        asked.state  (malt (skip ~(tap by asked.state) |=([k=[s=ship @t] *] =(s.k ship.act))))
        waiting.state  (~(del by waiting.state) ship.act)
      ==
    ::
        %unblock
      =/  new  pol.state(block (~(del in block.pol.state) ship.act))
      :-  ~[(fact:hc [%policy new])]  this(pol.state new)
    ::
        %open-room
      ::  Reopening keeps the room's existing listen setting: an admin
      ::  turning anonymous listening on shouldn't be undone by the
      ::  host's client re-announcing the line.
      =/  had  (~(get by hosted.state) name.act)
      =/  listen  ?~(had %.n listen.u.had)
      =/  room-sfu  ?~(had ~ sfu.u.had)
      ::  the group binding survives a reopen for the same reason
      ::  listen does. The manual roster in this action still lands,
      ::  and the next sync overwrites it if the room is bound.
      =/  had-group  ?~(had ~ group.u.had)
      ::  the role gates, mute set and mirrored seat roles survive a
      ::  reopen too: re-announcing a line must not silently unmute
      ::  anyone or drop the gates an admin set.
      =/  had-join  ?~(had ~ join-roles.u.had)
      =/  had-speak  ?~(had ~ speak-roles.u.had)
      =/  had-muted=(set ship)  ?~(had ~ muted.u.had)
      =/  had-seats=(map ship (set @t))  ?~(had ~ seat-roles.u.had)
      ::  a reopen that shrinks the roster must tell the leavers:
      ::  +announce reaches only the NEW members. Diffed before the
      ::  state write. Helper arms see pre-mutation state, so diffs
      ::  are computed here and passed down, never derived inside.
      =/  removed=(set ship)
        ?~  had  ~
        (~(dif in members.u.had) members.act)
      =/  new=room:trunk
        :*  title.act  members.act  admins.act  listen  room-sfu
            had-group  had-join  had-speak  had-muted  had-seats
        ==
      =.  hosted.state  (~(put by hosted.state) name.act new)
      :_  this
      (weld (announce:hc name.act new %.y) (shut-cards:hc name.act removed))
    ::
        %set-room-listen
      =/  got  (~(get by hosted.state) name.act)
      ?~  got  `this
      ::  Announce, like every other room change. Without this the
      ::  flag moved on the ship and nothing was told about it.
      ::  Members kept showing the old state, and our own client only
      ::  noticed if some other call happened to re-scry.
      =/  new  u.got(listen listen.act)
      =.  hosted.state  (~(put by hosted.state) name.act new)
      :_  this
      (announce:hc name.act new %.y)
    ::
    ::  A listen link is a bearer token that Galène cannot revoke, so
    ::  the ttl is the whole security model, and it only exists at all
    ::  when the room's admins have asked for it.
        %share-room
      ::  Only the host holds the signing key, so a line hosted
      ::  elsewhere has to be asked. Without this an admin of someone
      ::  else's group clicked the button and nothing happened at all.
      ?.  =(host.act our.bowl)
        :_  this
        ~[(to-host:hc host.act [%share name.act ttl.act])]
      =/  got  (~(get by hosted.state) name.act)
      ?~  got  `this
      ?.  listen.u.got  `this
      ?:  =('' key:(room-sfu:hc name.act))  `this
      =/  now-secs  (unix-secs:trunk-jwt now.bowl)
      =/  ttl  (min ttl.act listen-ttl-cap)
      =/  exp  (add now-secs ttl)
      =/  loc=@t  (room-location:hc name.act)
      =/  tok=@t
        %:  mint:trunk-jwt
          key:(room-sfu:hc name.act)
          'listener'
          loc
          now-secs
          exp
          listener:trunk-jwt
        ==
      :_  this
      ~[(fact:hc [%listen-link [name.act (listen-url:hc name.act tok) exp]])]
    ::
        %close-room
      =/  got  (~(get by hosted.state) name.act)
      =.  state  (forget-room name.act state)
      :_  this
      (weld ?~(got ~ (announce:hc name.act u.got %.n)) (mirror-sub-cards:hc hosted.state))
    ::
        %send
      ::  Answering, declining or hanging up settles the call for the
      ::  whole ship, not just the device that did it. Every device saw
      ::  the %ring. That is deliberate, but nothing told the rest it
      ::  had been dealt with, so they rang out their full watchdog
      ::  beside a call already in progress.
      ::  ?- per variant, not ?= against a fork of three. Narrowing to
      ::  a fork leaves the compiler without one face for `id` across
      ::  the branches, even though every variant happens to carry one.
      ::  That is the find-fork it complains about.
      =/  settled=(unit @t)
        ?-  -.sig.act
          %ring    ~
          %offer   ~
          %accept  `id.sig.act
          %reject  `id.sig.act
          %hangup  `id.sig.act
        ==
      =/  extra=(list card)
        ?~  settled  ~
        ~[(fact:hc [%handled u.settled])]
      ::  ...and un-rings any device we woke with a push, whose app may
      ::  be asleep and never see the %handled.
      =?  waiting.state  ?=(^ settled)
        (drop-ring:hc waiting.state ship.act u.settled)
      =^  cancel  state
        ?~  settled  [~ state]
        (settle-cards:hc state u.settled %.y)
      ::  the wire carries the call id: a nacked relay comes back as a
      ::  %reject on /calls, and the client drops any %reject whose id
      ::  it did not mint, so a made-up id never matched, and the
      ::  caller rang out its whole watchdog against a ship that was
      ::  not there. scot %t, because an id is a client-minted cord
      ::  (uuid), not something already knot-safe.
      =/  call-id=@t
        ?-  -.sig.act
          %ring    id.sig.act
          %offer   id.sig.act
          %accept  id.sig.act
          %reject  id.sig.act
          %hangup  id.sig.act
        ==
      =/  relay=(list card)
        :~  :*  %pass  /relay/(scot %p ship.act)/(scot %t call-id)
                %agent  [ship.act %trunk]
                %poke  %trunk-signal  !>(sig.act)
        ==  ==
      :_(this :(weld extra cancel relay))
    ::
        %configure-room
      ::  a line's own call server key signs its tickets, so it is
      ::  checked as %set-sfu checks the ship's
      ?>  ?|  keep-sfu.act
              ?=(~ sfu.act)
              =('' key.u.sfu.act)
              ?=(^ (de-b64:trunk-jwt key.u.sfu.act))
          ==
      ::  Hosting it ourselves? Apply directly. Creating is allowed
      ::  here without further checks. This action is local-only, so
      ::  it is already our own ship's owner asking.
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?.  open.act
          ?~  got  `this
          =.  state  (forget-room name.act state)
          :_  this
          (weld (announce:hc name.act u.got %.n) (mirror-sub-cards:hc hosted.state))
        =/  new=room:trunk
          ?~  got
            ::  a brand-new room starts unbound and ungated; binding
            ::  and gating are separate deliberate acts.
            [title.act members.act admins.act listen.act ?:(keep-sfu.act ~ sfu.act) ~ ~ ~ ~ ~]
          =/  new-sfu  ?:(keep-sfu.act sfu.u.got sfu.act)
          =/  new-title  ?:(=('' title.act) title.u.got title.act)
          %=  u.got
            listen   listen.act
            sfu      new-sfu
            title    new-title
            members  ?~(members.act members.u.got members.act)
            admins   ?~(admins.act admins.u.got admins.act)
          ==
        ::  a shrunk roster's leavers get a %shut. +announce reaches
        ::  only the ships that remain. Diffed before the write.
        =/  removed=(set ship)
          ?~  got  ~
          (~(dif in members.u.got) members.new)
        =.  hosted.state  (~(put by hosted.state) name.act new)
        =/  cards
          (weld (announce:hc name.act new %.y) (shut-cards:hc name.act removed))
        ::  a room born here binds to its group at birth (+auto-bind),
        ::  so a roster seeded from a stale client cache heals itself
        ::  instead of stranding late joiners. Existing rooms keep
        ::  whatever binding they have.
        ?^  got  [cards this]
        =^  bcards  hosted.state  (auto-bind:hc name.act hosted.state)
        [(weld cards bcards) this]
      :_  this
      :_  ~
      %+  to-host:hc  host.act
      :*  %configure  name.act  open.act  listen.act  sfu.act
          keep-sfu.act  title.act  members.act  admins.act
      ==
    ::
        %peek-room
      ::  hosting it ourselves? we already know, answer locally.
      ?:  =(host.act our.bowl)
        :_(this (peek-cards:hc our.bowl name.act))
      ::  Recorded in asked exactly like a %join: a refused peek is
      ::  answered with %deny, and the %deny handler drops anything
      ::  not in asked. Without this entry the host's answer was
      ::  silently eaten and the client re-poked a host that had
      ::  already said no.
      ::
      ::  A peek that is still waiting for its ack is not sent again.
      ::  Ames holds it and delivers it when the host comes back, and
      ::  a new message each time piled up without limit for a host
      ::  that stays silent. The wire carries a date all the same, so
      ::  each peek is its own flow: one wedged flow then costs only
      ::  until +peek-hold runs out, because the next peek escapes it.
      ::  A held ask still restamps asked, without sending, so a host
      ::  that returns after +asked-ttl and refuses has its %deny taken.
      =.  peeking.state  (prune-peeking peeking.state now.bowl)
      ?:  (~(has by peeking.state) [host.act name.act])
        `this(asked.state (~(put by (prune-asked asked.state now.bowl)) [host.act name.act] now.bowl))
      :-  ~[(peek-card:hc host.act name.act)]
      %=  this
        asked.state    (~(put by (prune-asked asked.state now.bowl)) [host.act name.act] now.bowl)
        peeking.state  (~(put by peeking.state) [host.act name.act] now.bowl)
      ==
    ::
    ::  live presence relays. enter/leave tell the host (or update our
    ::  own state when we host); occupancy-of asks and the host answers
    ::  %present. Hosting it ourselves short-circuits the round trip.
        %enter-room
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?~  got  `this
        =/  was  present.state
        =/  rp  (~(gut by present.state) name.act *(map ship @da))
        =.  present.state
          (~(put by present.state) name.act (~(put by rp) our.bowl now.bowl))
        =^  cards  present.state  (presence-sweep:hc was)
        =^  bcards  beat.state  (arm-beat:hc beat.state present.state)
        [(weld cards bcards) this]
      :_  this
      ~[(beat-host:hc host.act [%entered name.act])]
    ::
        %leave-room
      ?:  =(host.act our.bowl)
        =/  was  present.state
        =/  rp  (~(gut by present.state) name.act *(map ship @da))
        =.  present.state
          (~(put by present.state) name.act (~(del by rp) our.bowl))
        =^  cards  present.state  (presence-sweep:hc was)
        =^  bcards  beat.state  (arm-beat:hc beat.state present.state)
        [(weld cards bcards) this]
      :_  this
      ~[(beat-host:hc host.act [%left name.act])]
    ::
        %occupancy-of
      ?:  =(host.act our.bowl)
        =^  n  present.state  (occupancy-of:hc name.act present.state)
        :_(this ~[(fact:hc [%present our.bowl name.act n])])
      :_  this
      ~[(beat-host:hc host.act [%occupancy name.act])]
    ::
    ::  who is on a line (wire 8): the ships behind %occupancy-of. Same
    ::  short-circuit when we host; the host answers %on-line.
        %who-is-on
      ?:  =(host.act our.bowl)
        =^  n  present.state  (occupancy-of:hc name.act present.state)
        =/  who  ~(key by (~(gut by present.state) name.act *(map ship @da)))
        :_(this ~[(fact:hc [%on-line our.bowl name.act who])])
      :_  this
      ~[(beat-host:hc host.act [%who name.act])]
    ::
    ::  call recording relays (wire 7). start/stop tell the host (or
    ::  update our own state when we host); recorders-of asks and the
    ::  host answers %recorders. Hosting it ourselves short-circuits
    ::  the round trip, exactly like presence.
        %start-recording
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?~  got  `this
        =/  rc  (~(gut by recording.state) name.act *(map ship @da))
        `this(recording.state (~(put by recording.state) name.act (~(put by rc) our.bowl now.bowl)))
      :_  this
      ~[(beat-host:hc host.act [%recording-on name.act])]
    ::
        %stop-recording
      ?:  =(host.act our.bowl)
        =/  rc  (~(gut by recording.state) name.act *(map ship @da))
        `this(recording.state (~(put by recording.state) name.act (~(del by rc) our.bowl)))
      :_  this
      ~[(beat-host:hc host.act [%recording-off name.act])]
    ::
        %recorders-of
      ?:  =(host.act our.bowl)
        =^  who  recording.state  (recorders-of:hc name.act recording.state)
        :_(this ~[(fact:hc [%recorders our.bowl name.act who])])
      :_  this
      ~[(beat-host:hc host.act [%recorders name.act])]
    ::
        %bind-room
      ::  bind (or unbind) a hosted room's roster to a group. The
      ::  binding is host-local: members learn nothing unless a sync
      ::  actually changes the roster, which then announces like any
      ::  other roster change. Body lives in +bind-to-group so room
      ::  creation can bind at birth through the same machinery.
      =/  got  (~(get by hosted.state) name.act)
      ?~  got  ~|(no-such-room+name.act !!)
      =^  cards  hosted.state
        (bind-to-group:hc name.act group.act hosted.state)
      [cards this]
    ::
        %join-room
      ::  hosting it ourselves? mint straight away, no round trip.
      ?:  =(host.act our.bowl)
        :_  this  (grant-cards:hc our.bowl name.act)
      :-  ~[(to-host:hc host.act [%ask name.act])]
      this(asked.state (~(put by (prune-asked asked.state now.bowl)) [host.act name.act] now.bowl))
    ::
    ::  Role gates for a line. Local-only action, so it is already our
    ::  own ship's owner asking: hosting it ourselves we apply
    ::  directly, otherwise we relay and the HOST checks we are on its
    ::  admin list, the same split as %configure-room. Either way the
    ::  answer is one %access-state fact on /calls.
        %set-room-access
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?~  got  `this
        =/  new  u.got(join-roles join.act, speak-roles speak.act)
        =.  hosted.state  (~(put by hosted.state) name.act new)
        :_  this
        %+  reply:hc  our.bowl
        [%access-state name.act join-roles.new speak-roles.new muted.new]
      :_  this
      ~[(to-host:hc host.act [%access name.act join.act speak.act])]
    ::
    ::  Muting one member for everyone. Same local/relay split; the
    ::  mute lands in the room's muted set and takes effect on the
    ::  next ticket minted. The live socket is the client's job.
        %moderate-member
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?~  got  `this
        =/  new-muted
          ?:  mute.act  (~(put in muted.u.got) who.act)
          (~(del in muted.u.got) who.act)
        =/  new  u.got(muted new-muted)
        =.  hosted.state  (~(put by hosted.state) name.act new)
        :_  this
        %+  reply:hc  our.bowl
        [%access-state name.act join-roles.new speak-roles.new muted.new]
      :_  this
      ~[(to-host:hc host.act [%moderate name.act who.act mute.act])]
    ::
    ::  Reading the gates back. Hosting it ourselves we answer from
    ::  state; otherwise the host answers with %access-state, and a
    ::  wire-4 host nacks at the mark cast, which the client reads as
    ::  "this host does not speak roles yet".
        %get-room-access
      ?:  =(host.act our.bowl)
        =/  got  (~(get by hosted.state) name.act)
        ?~  got  `this
        :_  this
        %+  reply:hc  our.bowl
        [%access-state name.act join-roles.u.got speak-roles.u.got muted.u.got]
      :_  this
      ~[(to-host:hc host.act [%get-access name.act])]
    ==
  ::
  ::  the owner's page, its icon and its one API route. The route
  ::  takes the same JSON as a trunk-action poke and hands it to that
  ::  code, so it has no logic of its own. Cross-site requests: a
  ::  page elsewhere can post a form, but not with a JSON content type
  ::  without a CORS preflight, which eyre refuses for any origin the
  ::  owner has not approved. So the route takes JSON only.
      %handle-http-request
    =+  !<([eid=@ta req=inbound-request:eyre] vase)
    =/  give
      |=  [code=@ud hed=(list [@t @t]) body=(unit @t)]
      (http-cards:hc eid code hed body)
    =/  url=@t
      =/  t  (trip url.request.req)
      =/  q  (find "?" t)
      (crip ?~(q t (scag u.q t)))
    =/  get=?  =(%'GET' method.request.req)
    ::  the icon is the tile's picture, so anyone may load it
    ?:  &(get =('/apps/trunk/icon.svg' url))
      :_  this
      (give 200 ~[['content-type' 'image/svg+xml']] `icon)
    ::  Galène's protocol.js for the guest page, pinned in the desk. Run
    ::  from the call server, it would run on this ship's origin, so a
    ::  broken call server would become a broken ship.
    ?:  &(get =('/apps/trunk/protocol.js' url))
      :_  this
      (give 200 ~[['content-type' 'application/javascript']] `protocol)
    ::  a guest's page and its routes, for anyone with an invite's code
    =/  guest-at  (met 3 guest-path:trunk-guest)
    ?:  =(guest-path:trunk-guest (end [3 guest-at] url))
      =^  cards  state  (guest-http:hc state eid req (rsh [3 guest-at] url))
      [cards this]
    ?.  authenticated.req
      :_  this
      ?.  get  (give 403 ~ ~)
      (give 303 ~[['location' '/~/login?redirect=/apps/trunk']] ~)
    ?:  &(get |(=('/apps/trunk' url) =('/apps/trunk/' url)))
      :_  this
      (give 200 ~[['content-type' 'text/html; charset=utf-8'] ['x-frame-options' 'SAMEORIGIN']] `page)
    ?.  &(=(%'POST' method.request.req) =('/apps/trunk/action' url))
      :_(this (give 404 ~ ~))
    =/  type
      (fall (get-header:http 'content-type' header-list.request.req) '')
    ?.  =('application/json' (end [3 16] type))
      :_(this (give 415 ~ ~))
    =/  act=(unit action:trunk)
      %+  biff  (biff body.request.req |=(o=octs (de:json:html q.o)))
      |=(j=json (mole |.((action-from-json:trunk-json j))))
    ?~  act  :_(this (give 400 ~ ~))
    =/  res  (mule |.((on-poke %trunk-action !>(u.act))))
    ?:  ?=(%| -.res)  :_(this (give 422 ~ ~))
    [(weld -.p.res (give 204 ~ ~)) +.p.res]
  ::
  ::  1:1 signal from a peer ship
      %trunk-signal
    =/  =sig:trunk  !<(sig:trunk vase)
    ::  A block is total: nothing from that ship reaches our clients.
    ?:  (~(has in block.pol.state) src.bowl)
      %-  (slog leaf+"trunk: dropped {<-.sig>} from blocked {<src.bowl>}" ~)
      `this
    ::  a call id is a client's uuid. A stranger's reaches other agents,
    ::  so it does not get to be any size.
    ?:  %+  gth
          %+  met  3
          ?-  -.sig
            %ring    id.sig
            %offer   id.sig
            %accept  id.sig
            %reject  id.sig
            %hangup  id.sig
          ==
        id-cap:trunk-push
      `this
    ::  The mode gates rings only. The rest of an exchange, the offer,
    ::  accept and hangup, has to pass even from a ship the mode would
    ::  refuse, because WE may have called THEM: gating those on the
    ::  allow list would break every outgoing call to someone not
    ::  already on it, by dropping our own callee's answer. Safe
    ::  because a client ignores any signal whose call id it does not
    ::  recognise, so a stranger's stray offer goes nowhere.
    ::
    ::  A refused caller is answered with silence, not a rejection: a
    ::  rejection confirms the ship is live and filtering, and tells a
    ::  blocked caller they were blocked. Their ring watchdog gives up
    ::  on its own, which looks the same as an offline ship.
    ?:  ?&  ?=(%ring -.sig)
            !(may-ring:hc src.bowl)
        ==
      %-  (slog leaf+"trunk: refused ring from {<src.bowl>}" ~)
      `this
    =.  waiting.state  (keep-ring:hc src.bowl sig)
    ::  a device whose app is asleep hears the ring only by push
    =^  pushed  state  (signal-cards:hc state src.bowl sig)
    =?  log.state  &(?=(%ring -.sig) ?=(^ push.state))
      %^  note:trunk-push  log.state  now.bowl
      ?.  calls.kinds.state  "call: not pushed, calls are switched off"
      "call: pushed to {(devices:hc (lent pushed))}"
    :_  this
    :-  [%give %fact ~[/calls] %trunk-update !>(`update:trunk`[%recv src.bowl sig])]
    pushed
  ::
  ::  room negotiation with a peer ship
      %trunk-room
    =/  msg  !<(room-sig:trunk vase)
    ::  Nothing legitimate sends this from our own ship: +to-host,
    ::  +beat-host and +fan go to other ships, and +reply turns a message
    ::  to us into facts. A local agent sending one would pass as an
    ::  admin of every line bound to a group we host.
    ?:  =(src.bowl our.bowl)  `this
    ?-    -.msg
        %ask    :_(this (grant-cards:hc src.bowl name.msg))
        %peek   :_(this (peek-cards:hc src.bowl name.msg))
    ::
    ::  live presence (wire 6). A member reports it connected to /
    ::  left a line we host; %entered doubles as a heartbeat. Only a
    ::  ship allowed on the line counts, so a stranger can't inflate
    ::  the number. %occupancy is answered %present with the live,
    ::  TTL-pruned count.
    ::
    ::  "Allowed" is +grant-cards' rule, not the bare roster: a blocked
    ::  or role-less member is refused a ticket and so can never be on
    ::  the line, and must not be able to heartbeat itself into it.
        %entered
      ?.  (allowed-on:hc name.msg src.bowl)  `this
      =/  was  present.state
      =/  room-present  (~(gut by present.state) name.msg *(map ship @da))
      =.  room-present  (~(put by room-present) src.bowl now.bowl)
      =.  present.state  (~(put by present.state) name.msg room-present)
      =^  cards  present.state  (presence-sweep:hc was)
      =^  bcards  beat.state  (arm-beat:hc beat.state present.state)
      [(weld cards bcards) this]
    ::
    ::  Drop the name key once the last ship leaves. These maps are
    ::  keyed by a remote-supplied name, and re-putting an emptied map
    ::  grew state by one key per name anyone ever named.
        %left
      =/  was  present.state
      =/  room-present  (~(gut by present.state) name.msg *(map ship @da))
      =.  room-present  (~(del by room-present) src.bowl)
      =.  present.state
        ?:  =(~ room-present)  (~(del by present.state) name.msg)
        (~(put by present.state) name.msg room-present)
      =^  cards  present.state  (presence-sweep:hc was)
      =^  bcards  beat.state  (arm-beat:hc beat.state present.state)
      [(weld cards bcards) this]
    ::
    ::  Gated like %entered above. Unguarded, any ship that guessed a
    ::  host and room name learned a private line's live occupancy,
    ::  while +grant-cards refuses those same ships a ticket. Dropped
    ::  silently, not %deny, so this stays a non-oracle.
        %occupancy
      ?.  (allowed-on:hc name.msg src.bowl)  `this
      =^  n  present.state  (occupancy-of:hc name.msg present.state)
      :_(this (reply:hc src.bowl [%present name.msg n]))
    ::
    ::  Gated exactly like %occupancy: the @p set behind the count is
    ::  strictly more than the count, so the same non-oracle rules.
        %who
      ?.  (allowed-on:hc name.msg src.bowl)  `this
      =^  n  present.state  (occupancy-of:hc name.msg present.state)
      =/  who  ~(key by (~(gut by present.state) name.msg *(map ship @da)))
      :_(this (reply:hc src.bowl [%on-line name.msg who]))
    ::
    ::  call recording (wire 7). A member reports it started / stopped
    ::  recording a line we host; %recording-on doubles as a heartbeat.
    ::  Only a ship allowed on the line counts. %recorders is answered
    ::  %recorders-are with the live, TTL-pruned set. Gated like
    ::  %entered above, and for the same reason: a rostered ship the
    ::  host blocked would otherwise show to everyone as 'Recording'
    ::  on a line it can never join.
        %recording-on
      ?.  (allowed-on:hc name.msg src.bowl)  `this
      =/  rc  (~(gut by recording.state) name.msg *(map ship @da))
      =.  rc  (~(put by rc) src.bowl now.bowl)
      `this(recording.state (~(put by recording.state) name.msg rc))
    ::
        %recording-off
      =/  rc  (~(gut by recording.state) name.msg *(map ship @da))
      =.  rc  (~(del by rc) src.bowl)
      =.  recording.state
        ?:  =(~ rc)  (~(del by recording.state) name.msg)
        (~(put by recording.state) name.msg rc)
      `this
    ::
    ::  Gated like %recording-on above: this answer is the @p set of
    ::  everyone recording a private line, which a stranger has no
    ::  business learning.
        %recorders
      ?.  (allowed-on:hc name.msg src.bowl)  `this
      =^  who  recording.state  (recorders-of:hc name.msg recording.state)
      :_(this (reply:hc src.bowl [%recorders-are name.msg who]))
    ::
        %recorders-are
      ::  the host answering our %recorders: pass the set to our client.
      ::  Known-line gated like %access-state: without it any ship could
      ::  spray recorder sets at us for names we never heard of, and the
      ::  client files every one into a map it never prunes.
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?.  (~(has by known.state) [src.bowl name.msg])  `this
      :_(this ~[(fact:hc [%recorders src.bowl name.msg who.msg])])
    ::
    ::  A room admin, over ames, turning the line on or off. %trunk
    ::  does not know what a Tlon group is. Admins are simply the
    ::  ships the host listed when it opened the room.
    ::  An admin asking us to mint a listen link for a line we host.
        %share
      ?:  (~(has in block.pol.state) src.bowl)  `this
      =/  got  (~(get by hosted.state) name.msg)
      ?~  got  `this
      ?.  (~(has in admins.u.got) src.bowl)  `this
      ?.  listen.u.got  `this
      ::  :hc, not bare. The agent core sits =< over the helper core,
      ::  so these arms resolve without it, but against the helper's
      ::  BUNTED bowl, where our.bowl is ~zod. Every link minted here
      ::  pointed at ~zod's subgroup, which no member is ever in, and
      ::  nothing errored.
      ?:  =('' key:(room-sfu:hc name.msg))  `this
      =/  now-secs  (unix-secs:trunk-jwt now.bowl)
      =/  ttl  (min ttl.msg listen-ttl-cap)
      =/  exp  (add now-secs ttl)
      =/  loc=@t  (room-location:hc name.msg)
      =/  tok=@t
        (mint:trunk-jwt key:(room-sfu:hc name.msg) 'listener' loc now-secs exp listener:trunk-jwt)
      :_  this
      (reply:hc src.bowl [%link [name.msg (listen-url:hc name.msg tok) exp]])
    ::
    ::  the host answering our %share.
        %link
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?.  (~(has by known.state) [src.bowl name.listen-link.msg])  `this
      :_  this
      ~[(fact:hc [%listen-link listen-link.msg])]
    ::
        %configure
      ::  a ship we blocked keeps no admin powers here
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?:  (gth (met 3 title.msg) title-cap)  `this
      =/  got  (~(get by hosted.state) name.msg)
      ::  Creating a line the host has never hosted, a group admin
      ::  turning it on for the first time. There is no admin list to
      ::  check yet, so this reuses the dial that already decides who
      ::  may make this ship do work for them: whoever may ring us.
      ::  Lock your ship down and only those ships can open a line on
      ::  it; leave it open and it is the same exposure as a call.
      ?~  got
        ?.  open.msg  `this
        ?.  (may-ring:hc src.bowl)
          %-  (slog leaf+"trunk: {<src.bowl>} may not open a line here" ~)
          `this
        ?:  (gte ~(wyt by hosted.state) room-cap)
          %-  (slog leaf+"trunk: too many rooms; refusing {<name.msg>}" ~)
          `this
        ::  The name becomes part of a Galène address, so it must be one
        ::  clean segment, and the roster is announced one poke per ship.
        ?.  ?&  (valid-room:trunk-guest name.msg)
                (lte ~(wyt in members.msg) roster-cap)
                (lte ~(wyt in admins.msg) roster-cap)
            ==
          %-  (slog leaf+"trunk: refusing {<src.bowl>}'s line {<name.msg>}" ~)
          `this
        ::  A stranger's line runs on our own call server. A server they
        ::  name would hear the whole roster, and +auto-bind may give it
        ::  a group of ours.
        =/  new=room:trunk
          [title.msg members.msg admins.msg listen.msg ~ ~ ~ ~ ~ ~]
        =.  hosted.state  (~(put by hosted.state) name.msg new)
        ::  bind at birth (+auto-bind): a line opened remotely by a
        ::  group admin was the one creation path nothing ever bound.
        ::  The reconciler only runs on the host's own client, which a
        ::  headless host never opens. The seeded roster is announced
        ::  either way; a sync that changes it announces the delta.
        =^  bcards  hosted.state  (auto-bind:hc name.msg hosted.state)
        :_  this
        (weld (announce:hc name.msg new %.y) bcards)
      ?.  (~(has in admins.u.got) src.bowl)
        %-  (slog leaf+"trunk: {<src.bowl>} is not an admin of {<name.msg>}" ~)
        `this
      ?.  open.msg
        =.  state  (forget-room name.msg state)
        :_  this
        (weld (announce:hc name.msg u.got %.n) (mirror-sub-cards:hc hosted.state))
      ::  State FIRST, announce second. +announce reads the room back
      ::  out of hosted.state, so announcing before the write told
      ::  everyone the OLD flag. The host changed and no client ever
      ::  heard about it, which is a switch that does nothing.
      ::  A remote admin may not move a line to another call server:
      ::  any ship that opens a line here names itself its admin, and
      ::  the server it chose would hear every member. Only the host
      ::  sets a line's own server (%configure-room from our own ship).
      =/  new-sfu  sfu.u.got
      ::  An empty title means "don't touch the topic". Every other
      ::  change sends none, and without this each listen toggle would
      ::  blank whatever an admin had set. Same trap as keep-sfu.
      =/  new-title  ?:(=('' title.msg) title.u.got title.msg)
      =/  new  u.got(listen listen.msg, sfu new-sfu, title new-title)
      =.  hosted.state  (~(put by hosted.state) name.msg new)
      :_  this
      (announce:hc name.msg new %.y)
    ::
        %announce
      ::  an invitation from anyone is fine (it is just a name), but
      ::  the list is remote-controlled, so it does not grow forever.
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ::  a name or call server past the cap is refused. A title past it
      ::  is left out, since a host may set any title on its own lines
      ::  and its members must still hear about them.
      ?:  |((gth (met 3 name.msg) title-cap) (gth (met 3 sfu-base.msg) title-cap))  `this
      ::  A new line must fit: one host may not fill the list for
      ::  everyone, and all hosts together may not grow it forever. An
      ::  update to a line we know is always taken.
      ?.  %:  line-fits:trunk-guest
            ~(key by known.state)  src.bowl  name.msg  host-line-cap  invite-cap
          ==
        `this
      =/  title  ?:((gth (met 3 title.msg) title-cap) '' title.msg)
      =/  =line:trunk  [title listen.msg sfu-base.msg]
      :-  ~[(fact:hc [%open src.bowl name.msg line])]
      ::  deliberately does NOT settle asked.state: joins and peeks
      ::  share that set, and a host's roster-change announce landing
      ::  between our %ask and its %grant would delete the entry the
      ::  %grant handler requires. The grant would be dropped as
      ::  unsolicited and the join would silently die. A peek's entry
      ::  therefore lingers after its announce answer, like an ask to
      ::  a host that never replies; the exposure is one unsolicited
      ::  %ticket fact, which every client device already ignores
      ::  unless it has a matching pending join of its own.
      this(known.state (~(put by known.state) [src.bowl name.msg] line))
    ::
        %shut
      ::  only for a line we were told of, as with %present
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?.  (~(has by known.state) [src.bowl name.msg])  `this
      :-  ~[(fact:hc [%shut src.bowl name.msg])]
      this(known.state (~(del by known.state) [src.bowl name.msg]))
    ::
    ::  A ticket names an SFU our client will publish its microphone
    ::  to, so an unsolicited one is a microphone-hijack attempt: only
    ::  accept an answer to a request we actually made.
        %grant
      ?.  (~(has by asked.state) [src.bowl name.ticket.msg])
        %-  (slog leaf+"trunk: unsolicited grant from {<src.bowl>}" ~)
        `this
      :-  ~[(fact:hc [%ticket src.bowl ticket.msg])]
      this(asked.state (~(del by asked.state) [src.bowl name.ticket.msg]))
    ::
        %deny
      ?.  (~(has by asked.state) [src.bowl name.msg])  `this
      :-  ~[(fact:hc [%denied src.bowl name.msg why.msg])]
      this(asked.state (~(del by asked.state) [src.bowl name.msg]))
    ::
    ::  An admin, over ames, setting a line's role gates. The auth
    ::  rule for all three access signals is +configure's: only a ship
    ::  on the room's admin list may touch or read the gates. The host
    ::  changes its own through its actions, never through these. Each is answered with %access-state so the
    ::  asking admin's UI converges without a scry it cannot make.
        %access
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ::  role gates come from another ship, so they stay roster-sized,
      ::  each role no longer than a title
      =/  big
        |=  r=(unit (set @t))
        ?~  r  |
        ?|  (gth ~(wyt in u.r) roster-cap)
            (lien ~(tap in u.r) |=(t=@t (gth (met 3 t) title-cap)))
        ==
      ?:  |((big join.msg) (big speak.msg))  `this
      =/  got  (~(get by hosted.state) name.msg)
      ?~  got  `this
      ?.  (~(has in admins.u.got) src.bowl)
        %-  (slog leaf+"trunk: {<src.bowl>} is not an admin of {<name.msg>}" ~)
        `this
      =/  new  u.got(join-roles join.msg, speak-roles speak.msg)
      =.  hosted.state  (~(put by hosted.state) name.msg new)
      :_  this
      %+  reply:hc  src.bowl
      [%access-state name.msg join-roles.new speak-roles.new muted.new]
    ::
    ::  An admin muting (or unmuting) one member for everyone. The
    ::  mute is a set entry, nothing more: +may-speak is where it
    ::  bites. Muting the host is dropped before it touches state,
    ::  so the muted list never contradicts the host bypass there.
        %moderate
      ?:  (~(has in block.pol.state) src.bowl)  `this
      =/  got  (~(get by hosted.state) name.msg)
      ?~  got  `this
      ?.  (~(has in admins.u.got) src.bowl)
        %-  (slog leaf+"trunk: {<src.bowl>} is not an admin of {<name.msg>}" ~)
        `this
      =/  new-muted
        ::  only a member can be muted, so the set stays the roster's size
        ?:  &(mute.msg |(=(who.msg our.bowl) !(~(has in members.u.got) who.msg)))
          muted.u.got
        ?:  mute.msg  (~(put in muted.u.got) who.msg)
        (~(del in muted.u.got) who.msg)
      =/  new  u.got(muted new-muted)
      =.  hosted.state  (~(put by hosted.state) name.msg new)
      :_  this
      %+  reply:hc  src.bowl
      [%access-state name.msg join-roles.new speak-roles.new muted.new]
    ::
    ::  An admin reading the gates back without changing them. A
    ::  missing room stays silent: a %deny here would be dropped by
    ::  the asker's %deny handler (no asked entry), and minting an
    ::  asked entry for a read would widen the %grant mic-hijack
    ::  guard. The asking UI times out instead.
        %get-access
      ?:  (~(has in block.pol.state) src.bowl)  `this
      =/  got  (~(get by hosted.state) name.msg)
      ?~  got  `this
      ?.  (~(has in admins.u.got) src.bowl)
        %-  (slog leaf+"trunk: {<src.bowl>} is not an admin of {<name.msg>}" ~)
        `this
      :_  this
      %+  reply:hc  src.bowl
      [%access-state name.msg join-roles.u.got speak-roles.u.got muted.u.got]
    ::
    ::  The host answering one of the three above: pass it through to
    ::  our client. Inert information, so unlike %grant it needs no
    ::  asked entry, but it must at least be a line we know from
    ::  this ship, or any stranger could spray "muted" lists at us.
        %access-state
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?.  (~(has by known.state) [src.bowl name.msg])  `this
      :_  this
      ~[(fact:hc [%access-state src.bowl name.msg join.msg speak.msg muted.msg])]
    ::
    ::  the host answering our %occupancy: pass the live count to our
    ::  client on /calls. Inert info; a blocked host gets silence, and
    ::  a ship whose line we do not know gets it too, same guard as
    ::  %access-state, so a stranger's counts cannot pile up in a
    ::  client map nothing ever prunes.
        %present
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?.  (~(has by known.state) [src.bowl name.msg])  `this
      :_(this ~[(fact:hc [%present src.bowl name.msg n.msg])])
    ::
    ::  the host answering our %who: same known-line guard as %present,
    ::  and the host picks the list, so it stays roster-sized.
        %on-line
      ?:  (~(has in block.pol.state) src.bowl)  `this
      ?:  (gth ~(wyt in who.msg) roster-cap)  `this
      ?.  (~(has by known.state) [src.bowl name.msg])  `this
      :_(this ~[(fact:hc [%on-line src.bowl name.msg who.msg])])
    ==
  ==
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ::  eyre, waiting for our answer to an HTTP request. A signed-out
  ::  visitor's request comes from eyre's guest identity, not from us,
  ::  and gets only the icon, a redirect or a refusal.
  ?:  ?=([%http-response @ ~] path)  `this
  ?>  =(src.bowl our.bowl)
  ?+  path  (on-watch:def path)
  ::  invite codes, listen links and our own tickets ride /calls, so it
  ::  is the owner's sessions' (eyre: Talon, the page) and the dojo's
  ::  A client that opens it while a ship is ringing gets that ring and
  ::  its offer again (wire 21): both were given once, to whoever was
  ::  watching then, and without the offer it cannot answer.
    [%calls ~]  ?>(by-owner:hc [waiting-cards:hc this])
  ::  an app's answers about its rooms (wire 16), for that app alone.
  ::  Gall names the watching agent in sap.bowl.
      [%app @ ~]
    ?>  ?=([%gall @ *] sap.bowl)
    ?>  =(i.t.sap.bowl i.t.path)
    `this
  ::  ...and a named app's (wire 18), for the agent that hosts it. Which
  ::  of its apps may watch which path is that agent's to enforce, as
  ::  grubbery's permits do.
      [%app @ @ ~]
    ?>  ?=([%gall @ *] sap.bowl)
    ?>  =(i.t.sap.bowl i.t.path)
    `this
  ::  call events (wire 20), for that agent alone. The watch is how an
  ::  agent asks: it goes on the trunk page switched off, is told so,
  ::  and hears nothing more until the owner switches it on.
      [%events @ ~]
    ?>  ?=([%gall @ *] sap.bowl)
    ?>  =(i.t.sap.bowl i.t.path)
    =/  allowed  (~(get by listeners.state) i.t.path)
    ?>  |(?=(^ allowed) (lth ~(wyt by listeners.state) listener-cap))
    :-  ~[(heard-fact:hc ~ (access-to-json:trunk-json (fall allowed %.n)))]
    ?^  allowed  this
    this(listeners.state (~(put by listeners.state) i.t.path %.n))
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+  path  (on-peek:def path)
    [%x %ice ~]    ``trunk-ice+!>(ice.state)
    ::  without a room's own SFU key, which only the JSON form dropped
      [%x %rooms ~]
    =/  rooms
      %-  ~(run by hosted.state)
      |=(r=room:trunk r(sfu ?~(sfu.r ~ `u.sfu.r(key ''))))
    ``trunk-rooms+!>(rooms)
    [%x %lines ~]   ``trunk-lines+!>(known.state)
    [%x %policy ~]  ``trunk-policy+!>(pol.state)
    ::  Readable by any client, and the first thing a new one asks.
    ::  what the trunk page shows, and what a user can hand to
    ::  whoever helps them: no secrets, endpoint paths or chat ids
    [%x %debug ~]
  ``json+!>((debug:hc state))
    [%x %version ~]
  ``json+!>((frond:enjs:format 'wire' (numb:enjs:format wire-version)))
    ::  base + group only. The key is write-only by design.
    [%x %sfu ~]     ``json+!>((sfu-to-json:trunk-json sfu.state))
    ::  the live invites, the permanent links (wire 17) and the apps that
    ::  asked to host calls (wire 16).
    ::  Codes are bearer secrets, so this is never part of /x/debug.
      [%x %guests ~]
    =/  live  (live:trunk-guest invites.state now.bowl ~(key by hosted.state))
    =/  apps  (prune-apps:trunk-guest apps.state now.bowl)
    ``json+!>((guests-to-json:trunk-json live links.state apps hosts.state origin.state listeners.state))
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  =;  out=(quip card _this)  [(overhear:hc -.out) +.out]
  ::  our own %activity, watched while any device is registered: /v4
  ::  for new posts, /v4/reads for reads, which %activity gives only
  ::  there.
  ?:  ?=([%push ?(%activity %reads) ~] wire)
    =/  reads=?  ?=(%reads i.t.wire)
    ?-    -.sign
        %poke-ack  `this
        %kick      :_(this (activity-cards:hc push.state))
    ::
        %watch-ack
      ::  a new watch on /v4 means a count we may have missed, so wait
      ::  for its first fact rather than add to a stale one
      ?~  p.sign  `this(n.badge.state ?:(reads n.badge.state ~))
      =/  what  ?:(reads "/v4/reads" "/v4")
      %-  (slog leaf+"trunk: %activity refused {what}" ~)
      =.  log.state
        %^  note:trunk-push  log.state  now.bowl
        "%activity refused the watch on {what}. Is Tlon installed?"
      `this
    ::
    ::  a crash here closes the subscription (gall kicks, and we watch
    ::  again). mule catches trunk's own crashes but not a scry that
    ::  blocks or fails, so +activity-hints scries only what cannot.
        %fact
      =/  res  (mule |.((activity-hints:hc state reads cage.sign)))
      ?:  ?=(%| -.res)
        %-  (slog leaf+"trunk: could not read an activity fact" ~)
        =.  log.state
          (note:trunk-push log.state now.bowl "could not read an activity fact")
        `this
      =/  [cards=(list card) new=state-24 what=(unit tape)]  p.res
      =.  state  new
      =?  log.state  ?=(^ what)  (note:trunk-push log.state now.bowl u.what)
      [cards this]
    ==
  ::  ?- rather than ?+: all four sign types now have cases, and an
  ::  exhaustive ?+ is a mint-vain.
  ?-    -.sign
      %watch-ack
    ::  a one-shot adopt watch opened by +auto-bind for one room. The
    ::  ack is the proof %groups exists: bind that room if its group
    ::  is really there, then drop the watch. +mirror-sub-cards owns
    ::  the canonical one from here on. Nack: no %groups (or an old
    ::  one); the room keeps its manual roster.
    ?:  ?=([%groups-mirror %adopt @ ~] wire)
      =/  name  (slav %t i.t.t.wire)
      =/  leave  [%pass wire %agent [our.bowl %groups] %leave ~]
      ?^  p.sign
        %-  (slog leaf+"trunk: no %groups to bind {<name>} to; roster stays manual" ~)
        `this
      =/  got  (~(get by hosted.state) name)
      ?:  |(?=(~ got) ?=(^ group.u.got))  :_(this ~[leave])
      ?~  (mirror-roster:hc [our.bowl name])  :_(this ~[leave])
      =^  cards  hosted.state
        (bind-to-group:hc name `[our.bowl name] hosted.state)
      [[leave cards] this]
    ?.  ?=([%groups-mirror ~] wire)  (on-agent:def wire sign)
    ?~  p.sign
      ::  the ack IS the proof %groups exists and answered. Sync all
      ::  bound rooms right now. The first design deferred a fresh
      ::  bind's sync to the watch's "initial fact", but /v1/groups
      ::  sends none (verified live 2026-09-01: a new subscribe emits
      ::  zero facts until the next group change), so a just-bound
      ::  room sat on its stale roster until an admin happened to bind
      ::  it a second time with the watch already live.
      =^  cards  hosted.state  (mirror-sweep:hc hosted.state)
      [cards this]
    ::  refused (older %groups, permissions...). Not an error state:
    ::  every bound room simply keeps its last known roster.
    %-  (slog leaf+"trunk: groups mirror refused; rosters stay manual" ~)
    `this
  ::
      %kick
    ?:  ?=([%groups-mirror %adopt @ ~] wire)  `this
    ?.  ?=([%groups-mirror ~] wire)  (on-agent:def wire sign)
    ::  %groups restarted or was upgraded. Re-arm if anything is
    ::  still bound; the helper no-ops otherwise.
    :_(this (mirror-sub-cards:hc hosted.state))
  ::
      %fact
    ::  a stray fact on an adopt wire between its ack and our leave
    ::  carries nothing the canonical watch won't also deliver.
    ?:  ?=([%groups-mirror %adopt @ ~] wire)  `this
    ?.  ?=([%groups-mirror ~] wire)  (on-agent:def wire sign)
    ::  The cage is deliberately never opened. %trunk cannot cast
    ::  Tlon's versioned marks and does not need to: any fact on this
    ::  wire means "something changed somewhere", and the truth is
    ::  re-read through the stable JSON scry. That is what keeps this
    ::  mirror alive across their group-2/group-3 style bumps.
    =^  cards  hosted.state  (mirror-sweep:hc hosted.state)
    [cards this]
  ::
      %poke-ack
    ::  The host's ship took a peek, or refused it. Either way it is no
    ::  longer waiting, so the next ask may send again. A wire we cannot
    ::  read is ignored: a crash here would close the subscription.
    ::  The date on the wire is not matched: an ack for an older peek
    ::  still means the host is answering.
    ?:  ?=([%peek @ @ *] wire)
      =/  who  (slaw %p i.t.wire)
      =/  name  (slaw %t i.t.t.wire)
      ?~  who  `this
      ?~  name  `this
      =.  peeking.state  (~(del by peeking.state) [u.who u.name])
      ::  a refusal also tells the client, as it did on the dated wire
      ?~  p.sign  `this
      :_(this ~[(fact:hc [%denied u.who '' 'host unreachable'])])
    ?~  p.sign  `this
    ?+    wire  `this
        ::  a nacked relay means the peer has no %trunk (or rejected
        ::  us). surface it so the caller's UI stops ringing. The
        ::  reject carries the call id from the wire's third segment:
        ::  the client filters rejects by the id it minted, so a
        ::  reject without the real id is silently dropped and tells
        ::  the caller nothing.
        [%relay @ @ ~]
      =/  peer  (slav %p i.t.wire)
      =/  id  (slav %t i.t.t.wire)
      :_  this
      ~[(fact:hc [%recv peer [%reject id 'unreachable']])]
    ::
        ::  the id-less wire shape from before the fix above. A poke
        ::  in flight across a desk upgrade still acks against this
        ::  code, so the old shape must keep parsing; nothing better
        ::  than 'unknown' can be said for it.
        [%relay @ ~]
      =/  peer  (slav %p i.t.wire)
      :_  this
      ~[(fact:hc [%recv peer [%reject 'unknown' 'unreachable']])]
    ::
    ::  Only the asks that a user is waiting on ride /room. The seven
    ::  fire-and-forget sigs (%entered %left %occupancy %who
    ::  %recording-on %recording-off %recorders) ride /beat instead: an older host
    ::  nacks them BY DESIGN, and on this wire that nameless denial
    ::  settled whichever join or peek happened to be pending against
    ::  the same host. Polls run every 15-30s, so it killed real
    ::  grants and painted refusal banners on line-less groups. On
    ::  /beat the ?+ falls through and the nack is simply ignored.
    ::
    ::  The wire carries a date after the ship: +room-wire explains.
    ::  Match on the ship alone so acks for either shape land here.
        [%room @ *]
      =/  peer  (slav %p i.t.wire)
      :_  this
      ~[(fact:hc [%denied peer '' 'host unreachable'])]
    ==
  ==
::
::  the presence timer: re-sweep, announce whatever aged out, and
::  re-arm while anyone is still on a line.
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  =;  out=(quip card _this)  [(overhear:hc -.out) +.out]
  ::  a push hint's answer. Only "gone for good" changes anything;
  ::  iris's progress and cancels are absorbed, not crashed on.
  ::  The wire is /push/send/<id>/<target hash>/<kind>/<nonce>. Pushes
  ::  sent by wire 11 have no kind; they may still answer after an
  ::  upgrade, and an unmatched wire would crash here.
  ?:  ?=([%push %send @ @ *] wire)
    =/  id  (slav %t i.t.t.wire)
    =/  sent-to  (slav %uv i.t.t.t.wire)
    =/  [kind=tape nonce=(unit @uv)]
      ?.  ?=([%push %send @ @ @ @ ~] wire)  ["push" ~]
      [(trip i.t.t.t.t.wire) (slaw %uv i.t.t.t.t.t.wire)]
    =/  who  "{(trip id)}: {kind}"
    ::  no answer at all is code 0; iris's progress reports are not one
    =/  code=(unit @ud)
      ?+  sign-arvo  ~
        [%iris %http-response %cancel *]  `0
        [%iris %http-response %finished *]
      `status-code.response-header.client-response.sign-arvo
      ==
    ?~  code  `this
    =/  dev  (~(get by push.state) id)
    =?  meta.state  ?=(^ dev)
      =/  m=device-meta:trunk-push  (~(gut by meta.state) id [now.bowl ~ ~])
      (~(put by meta.state) id m(last `[now.bowl u.code]))
    =/  fly  ?~(nonce ~ (~(get by flight.state) u.nonce))
    =?  flight.state  ?=(^ nonce)  (~(del by flight.state) u.nonce)
    ?:  &((gte u.code 200) (lth u.code 300))
      =?  log.state  =("test" kind)
        (note:trunk-push log.state now.bowl "{who} answered {<u.code>}")
      `this
    ::  a device registered again since the push left keeps its new target
    ?:  &(?=(^ dev) (gone:trunk-push u.dev sent-to u.code))
      %-  (slog leaf+"trunk: {who} answered {<u.code>}, device dropped" ~)
      =.  push.state  (~(del by push.state) id)
      =.  meta.state  (~(del by meta.state) id)
      =.  sent.badge.state  (~(del by sent.badge.state) id)
      =?  n.badge.state  =(~ push.state)  ~
      =.  drops.state
        %+  scag  drop-cap:trunk-push
        ^-  (list drop:trunk-push)
        :_  drops.state
        [now.bowl id -.target.u.dev (crip ((d-co:co 1) u.code))]
      =.  log.state
        %^  note:trunk-push  log.state  now.bowl
        "{who} answered {<u.code>}, so the device was removed"
      :_(this (activity-cards:hc push.state))
    =/  said  ?:(=(0 u.code) "got no answer" "answered {<u.code>}")
    ?.  ?&  ?=(^ fly)
            ?=(^ nonce)
            (retry-code:trunk-push u.code)
            (lth tries.u.fly max-tries:trunk-push)
            ::  a device removed meanwhile is not tried again
            (~(has by push.state) id)
        ==
      %-  (slog leaf+"trunk: {who} {said}" ~)
      =/  end  ?~(fly "" ?:(=(0 tries.u.fly) "" ", given up"))
      `this(log.state (note:trunk-push log.state now.bowl "{who} {said}{end}"))
    ::  once more after a wait; +retry-after says how long
    =/  wait  (retry-after:trunk-push tries.u.fly)
    =.  flight.state  (~(put by flight.state) u.nonce u.fly(tries +(tries.u.fly)))
    =.  log.state
      %^  note:trunk-push  log.state  now.bowl
      "{who} {said}, trying again in {?:(=(~s30 wait) "30 s" "5 min")}"
    :_  this
    ~[[%pass /push/retry/(scot %uv u.nonce) %arvo %b %wait (add now.bowl wait)]]
  ::  a push's turn to go again, if its device still has that target
  ?:  ?=([%push %retry @ ~] wire)
    =/  nonce  (slav %uv i.t.t.wire)
    =/  fly  (~(get by flight.state) nonce)
    ?~  fly  `this
    =/  dev  (~(get by push.state) id.u.fly)
    ?.  &(?=(^ dev) =(target.u.fly (sham target.u.dev)))
      `this(flight.state (~(del by flight.state) nonce))
    =^  cards  state  (resend:hc state nonce u.fly u.dev)
    [cards this]
  ::  the app-icon count's turn to go out, to each iPhone that was
  ::  told some other number
  ?:  ?=([%push %badge ~] wire)
    =.  timer.badge.state  ~
    =/  n  n.badge.state
    ?~  n  `this
    =/  stale
      %-  ~(gas by *(map @t push-device:trunk))
      %+  skim  ~(tap by push.state)
      |=  [id=@t dev=push-device:trunk]
      ?&  ?=(%ios-gateway -.target.dev)
          (~(has in caps.dev) 'badge')
          !=(n (~(get by sent.badge.state) id))
      ==
    =^  cards  state  (send:hc state stale [%badge u.n])
    [cards this]
  ::  an app's notices that waited out +notice-gap:trunk-push go now,
  ::  unless it was switched off while they waited
  ?:  ?=([%push %notice @ ~] wire)
    =/  id  (slav %t i.t.t.wire)
    =/  got  (~(get by senders.state) id)
    ?~  got  `this
    =/  x=sender:trunk-push  u.got(timer ~)
    ?.  notices.kinds.state
      `this(state (hold:hc state id x "notices are switched off"))
    ?.  allowed.x
      `this(state (hold:hc state id x "this app is switched off"))
    =^  cards  state  (deliver:hc state id x)
    [cards this]
  ?:  ?=([%eyre %connect ~] wire)
    ?.  ?=([%eyre %bound *] sign-arvo)  `this
    ?:  accepted.sign-arvo  `this
    %-  (slog leaf+"trunk: eyre refused to bind /apps/trunk" ~)
    `this
  ?.  ?=([%presence ~] wire)  (on-arvo:def wire sign-arvo)
  ?.  ?=([%behn %wake *] sign-arvo)  (on-arvo:def wire sign-arvo)
  =.  beat.state  ~
  =/  was  present.state
  =^  cards  present.state  (presence-sweep:hc was)
  =^  bcards  beat.state  (arm-beat:hc beat.state present.state)
  [(weld cards bcards) this]
++  on-leave  |=(path `this)
++  on-fail   on-fail:def
--
::  helper core: cards the agent hands back. Kept out of the agent
::  core because agent:gall admits exactly its ten arms.
::
|_  =bowl:gall
::
::  +fact: one update to our local client.
::
++  fact
  |=  =update:trunk
  ^-  card
  [%give %fact ~[/calls] %trunk-update !>(update)]
::
++  heard-fact
  |=  [paths=(list path) =json]
  ^-  card
  [%give %fact paths %json !>(json)]
::
::  +overhear: every update an event gives on /calls, copied to the
::  agents the owner lets hear call events, when +heard:trunk-json says
::  it is one of theirs. All of an event's cards pass through here, so
::  a new place that gives a fact needs no thought, and a new kind of
::  update stays on /calls until +heard names it.
::
++  overhear
  |=  cards=(list card)
  ^-  (list card)
  =/  paths=(list path)
    %+  murn  ~(tap by listeners.state)
    |=([agent=@t allowed=?] ?.(allowed ~ `/events/[agent]))
  ?~  paths  cards
  %-  zing
  %+  turn  cards
  |=  =card
  ^-  (list _card)
  ?.  ?=([%give %fact [[%calls ~] ~] %trunk-update *] card)  ~[card]
  =/  jon  (heard:trunk-json !<(update:trunk q.cage.p.card))
  ?~  jon  ~[card]
  ~[card (heard-fact paths u.jon)]
::
::  +room-wire: the wire an ask or peek rides to a host.
::
::  One fixed wire per peer meant one ames flow per peer, forever:
::  when that flow wedged (mesa cannot close a stuck flow, and a
::  restart keeps it) every later ask and peek to that host queued
::  behind the first undelivered one and the line went silent while
::  |hi still worked. Seen twice in the field on the same day. The
::  date makes each ask its own flow, the way /relay's call-id
::  already does for 1:1 calls. A host's answers that someone waits
::  on (+reply) are dated the same way, on /fan. Its fan-outs
::  (+announce, +shut-cards, +on-line-cards) and its answers to polls
::  keep one bare /fan wire per member: one flow per roster change or
::  poll per member would grow peer state fast, and none has ever
::  wedged.
::
++  room-wire
  |=  who=ship
  ^-  wire
  /room/(scot %p who)/(scot %da now.bowl)
::
::  +peek-card: a peek, on a wire named for the line and dated like
::  +room-wire's, so each peek is its own flow. The gate in %peek-room
::  sends one at a time per line, but a flow that wedged would hold
::  every later peek on a fixed wire. With the date the next peek after
::  +peek-hold escapes it.
::
++  peek-card
  |=  [host=ship name=@t]
  ^-  card
  :*  %pass  /peek/(scot %p host)/(scot %t name)/(scot %da now.bowl)
      %agent  [host %trunk]  %poke  %trunk-room  !>(`room-sig:trunk`[%peek name])
  ==
::
::  +to-host: a room-sig to `host`'s %trunk on its own flow, for what a
::  user waits on. +beat-host: one on /beat, for what an old host may nack
::  with nobody waiting (see the /room arm of +on-agent).
::
++  to-host
  |=  [host=ship msg=room-sig:trunk]
  ^-  card
  [%pass (room-wire host) %agent [host %trunk] %poke %trunk-room !>(msg)]
::
++  beat-host
  |=  [host=ship msg=room-sig:trunk]
  ^-  card
  [%pass /beat/(scot %p host) %agent [host %trunk] %poke %trunk-room !>(msg)]
::
::  +fan: a room-sig a host sends unasked, to its members or as an
::  answer. Nobody here waits on it, so it has its own wire: a member
::  on an older desk nacks some of these, and on /room that nack read
::  as "host unreachable" against whatever join was pending.
::
++  fan
  |=  [who=ship msg=room-sig:trunk]
  ^-  card
  [%pass /fan/(scot %p who) %agent [who %trunk] %poke %trunk-room !>(msg)]
::
::  +may-ring: may `who` ring us 1:1? Our own ship always may. That
::  is our other devices, not a stranger.
::
++  may-ring
  |=  who=ship
  ^-  ?
  ?:  =(who our.bowl)  %.y
  ?:  (~(has in block.pol.state) who)  %.n
  ?-  mode.pol.state
    %open   %.y
    %allow  (~(has in allow.pol.state) who)
  ==
::
::  +keep-ring: the rings still waiting, after a signal from `from`.
::  Each ship has one, its newest, with its latest offer. A ring past
::  +ring-for is dropped here, and never given by +waiting-cards.
::  ponytail: two devices of one ship ringing us at once keep only the
::  second. Key the map by id too if that ever matters.
::
++  keep-ring
  |=  [from=ship =sig:trunk]
  ^-  _waiting.state
  =/  kept
    ^+  waiting.state
    %-  malt
    (skim ~(tap by waiting.state) |=([* id=@t at=@da *] (still-rings at)))
  =/  had  (~(get by kept) from)
  ?-    -.sig
      %accept  kept
      %reject  (drop-ring kept from id.sig)
      %hangup  (drop-ring kept from id.sig)
      %ring
    ::  the same ring sent again keeps its offer
    ?:  &(?=(^ had) =(id.u.had id.sig))  kept
    ?:  ?&  ?=(~ had)
            (gte ~(wyt by kept) waiting-cap)
            !(~(has in allow.pol.state) from)
        ==
      kept
    (~(put by kept) from [id.sig now.bowl ~])
  ::
      %offer
    ?~  had  kept
    ?.  =(id.u.had id.sig)  kept
    ?:  (gth (add (met 3 sdp.sig) (met 3 fpr.sig)) offer-cap)  kept
    (~(put by kept) from u.had(offer `[sdp.sig fpr.sig]))
  ==
::
++  still-rings
  |=(at=@da (lte now.bowl (add at ring-for:trunk-push)))
::
::  +drop-ring: that call is settled. Another call from the same ship
::  still rings.
++  drop-ring
  |=  [kept=_waiting.state from=ship id=@t]
  ^+  kept
  =/  had  (~(get by kept) from)
  ?~  had  kept
  ?.(=(id.u.had id) kept (~(del by kept) from))
::
::  +waiting-cards: the rings still waiting, oldest first, each before
::  its offer, for the one session that just opened /calls. The empty
::  path list is what keeps them from every other watcher, and from the
::  agents +overhear copies to. The policy may have changed since.
::
++  waiting-cards
  ^-  (list card)
  %-  zing
  %+  turn
    %+  sort  ~(tap by waiting.state)
    |=([a=[* id=@t at=@da *] b=[* id=@t at=@da *]] (lth at.a at.b))
  |=  [from=ship id=@t at=@da offer=(unit [sdp=@t fpr=@t])]
  ^-  (list card)
  ?.  &((still-rings at) (may-ring from))  ~
  =/  give
    |=  =sig:trunk
    ^-  card
    [%give %fact ~ %trunk-update !>(`update:trunk`[%recv from sig])]
  :-  (give [%ring id])
  ?~(offer ~ ~[(give [%offer id u.offer])])
::
::  +roles-of: the mirrored group roles `who` holds in this room.
::  Empty for anyone the mirror has never seen, which on an unbound
::  room is everyone, and role gates then admit only admins, the
::  honest reading of "gate by roles nobody has".
::
++  roles-of
  |=  [=room:trunk who=ship]
  ^-  (set @t)
  (fall (~(get by seat-roles.room) who) ~)
::
::  +allowed-on: may `who` be on the line `name` we host, so count
::  toward its presence and learn who is on it? +grant-cards' rule: not
::  blocked, and on the roster, and past +may-join. A blocked or
::  role-less member is refused a ticket, so must not heartbeat itself
::  onto the line either.
::
++  allowed-on
  |=  [name=@t who=ship]
  ^-  ?
  ?:  (~(has in block.pol.state) who)  %.n
  =/  got  (~(get by hosted.state) name)
  ?~  got  %.n
  ?&  |(=(who our.bowl) (~(has in members.u.got) who))
      (may-join u.got who)
  ==
::
::  +may-join: may `who` enter this room at all? The rule: the host
::  and its admins always may; an unset join-roles admits the whole
::  roster (the only behavior before wire 5); a set one requires the
::  member to hold at least one of the listed roles. Membership
::  itself is the caller's check. This arm only gates members.
::
++  may-join
  |=  [=room:trunk who=ship]
  ^-  ?
  ?:  =(who our.bowl)  %.y
  ?:  (~(has in admins.room) who)  %.y
  ?~  join-roles.room  %.y
  !=(~ (~(int in (roles-of room who)) u.join-roles.room))
::
::  +may-speak: may `who` publish audio? The rule: a mute beats
::  everything except the host itself, admins included, or an admin
::  could not be moderated at all; past the mute it is +may-join's
::  rule against speak-roles.
::
++  may-speak
  |=  [=room:trunk who=ship]
  ^-  ?
  ?:  =(who our.bowl)  %.y
  ?:  (~(has in muted.room) who)  %.n
  ?:  (~(has in admins.room) who)  %.y
  ?~  speak-roles.room  %.y
  !=(~ (~(int in (roles-of room who)) u.speak-roles.room))
::
::  +grant-cards: authorize (or refuse) `who` for the room `name` we
::  host. Membership plus +may-join is the whole check. A ticket is
::  only ever minted for a ship the host explicitly listed, and only
::  one the join gate admits. What KIND of ticket is +may-speak's
::  call: Galène permissions are claims in the token, so the gate has
::  to be decided here at mint time, not on the socket.
::
++  grant-cards
  |=  [who=ship name=@t]
  ^-  (list card)
  ::  a block outranks membership: being on the list is not a way
  ::  around having been blocked.
  ?:  (~(has in block.pol.state) who)
    (reply who [%deny name 'not a member'])
  =/  got  (~(get by hosted.state) name)
  ?~  got
    (reply who [%deny name 'no such room'])
  ?.  ?|  =(who our.bowl)
          (~(has in members.u.got) who)
      ==
    (reply who [%deny name 'not a member'])
  ?.  (may-join u.got who)
    (reply who [%deny name 'missing join role'])
  ?:  =('' key:(room-sfu name))
    (reply who [%deny name 'no sfu configured'])
  ::  admin → op (moderate over the socket) and, unless muted, a
  ::  voice; speaker → voice; listener → neither. %message stays in
  ::  every tier so the talon-mute gossip usermessages keep flowing.
  ::  It buys no audio and no access to another room.
  =/  is-adm=?  ?|(=(who our.bowl) (~(has in admins.u.got) who))
  =/  can-speak=?  (may-speak u.got who)
  =/  perms=(list json)
    ?:  is-adm
      ?:  can-speak  ~[s+'op' s+'present' s+'message']
      ~[s+'op' s+'message']
    ?:  can-speak  ~[s+'present' s+'message']
    ~[s+'message']
  =/  loc=@t  (room-location name)
  =/  now-secs  (unix-secs:trunk-jwt now.bowl)
  =/  tok=@t
    ::  The sub is the @p, comets too (wire 13). Galene names the
    ::  connection by it and refuses any later message whose username
    ::  differs ("spoofed username"), and every client writes its @p.
    ::  Wire 10 to 12 put a comet's mnemonym here, so a comet's offers
    ::  were refused and it could not speak. A readable name travels in
    ::  Galene's per-user data instead, which the client sends.
    %:  mint:trunk-jwt
      key:(room-sfu name)
      (scot %p who)
      loc
      now-secs
      (add now-secs ticket-ttl)
      perms
    ==
  (reply who [%grant name loc tok])
::
::  +peek-cards: answer "is there a line here?" without joining it.
::
::  The checks are +grant-cards' checks, in the same order and with the
::  same answers, because any divergence is an oracle: a %peek that
::  said 'blocked' where %ask says 'not a member' would turn this into
::  a way to probe whether you have been blocked, which the whole
::  policy design is built to avoid.
::
::  Answers with %announce, so a client that already knows how to be
::  told about a line needs no new handling for being told on request.
::  +occupancy-of: the live count on one line, and the present map with
::  that room's stale (past present-ttl) heartbeats pruned. Pruning on
::  read is why presence needs no timers: a client that dropped without
::  saying %left ages out on the next %occupancy read.
::  +on-line-cards: tell a line's members who is on it. Same audience
::  and same gate as the %occupancy answer. A blocked or role-less
::  member could not ask, so it must not be told either.
::
::  The host's own client is told with a fact; it is not a peer of its
::  own room, exactly as in +announce.
::
++  on-line-cards
  |=  [name=@t who=(set ship)]
  ^-  (list card)
  =/  got  (~(get by hosted.state) name)
  ?~  got  ~
  :-  (fact [%on-line our.bowl name who])
  %+  murn  ~(tap in (~(del in members.u.got) our.bowl))
  |=  target=ship
  ^-  (unit card)
  ?:  (~(has in block.pol.state) target)  ~
  ?.  (may-join u.got target)  ~
  `(fan target [%on-line name who])
::
::  +presence-sweep: prune every line we host and announce the ones
::  whose roster actually changed. `was` is the presence map before
::  whatever just happened, already pruned as of the last sweep, so a
::  ship missing from the new set really did leave.
::
::  Presence was pull-only through wire 8: a client asked, the host
::  answered. That charged every member a poll interval forever and
::  charged the host that times its roster, to learn a thing that
::  changes when somebody joins, which is rare. Announcing inverts
::  it. A heartbeat from a ship already on the line moves its stamp,
::  not the set, and so sends nothing at all.
::
++  presence-sweep
  |=  was=(map @t (map ship @da))
  ^-  [(list card) (map @t (map ship @da))]
  =/  names  ~(tap in ~(key by hosted.state))
  =|  cards=(list card)
  =/  present  present.state
  |-
  ?~  names  [cards present]
  =^  n  present  (occupancy-of i.names present)
  =/  after  ~(key by (~(gut by present) i.names *(map ship @da)))
  =/  before  ~(key by (~(gut by was) i.names *(map ship @da)))
  ?:  =(before after)  $(names t.names)
  $(names t.names, cards (weld cards (on-line-cards i.names after)))
::
::  +arm-beat: keep one timer alive while anyone is on any line, and
::  none when nobody is. The wake re-sweeps, which is the only thing
::  that can notice a ship that stopped heartbeating without leaving.
::
++  arm-beat
  |=  [beat=(unit @da) present=(map @t (map ship @da))]
  ^-  [(list card) (unit @da)]
  ?^  beat  [~ beat]
  ?.  (lien ~(val by present) |=(m=(map ship @da) !=(~ m)))  [~ ~]
  =/  when  (add now.bowl present-ttl)
  :_  `when
  ~[[%pass /presence %arvo %b %wait when]]
::
++  occupancy-of
  |=  [name=@t present=(map @t (map ship @da))]
  ^-  [@ud (map @t (map ship @da))]
  =/  room-present  (~(gut by present) name *(map ship @da))
  =/  live=(map ship @da)
    %-  ~(gas by *(map ship @da))
    %+  skim  ~(tap by room-present)
    |=  [=ship t=@da]
    ?|((gth t now.bowl) (lth (sub now.bowl t) present-ttl))
  [~(wyt by live) (~(put by present) name live)]
::  +recorders-of: the live set of ships recording one line, and the
::  recording map with that room's stale heartbeats pruned. Same TTL
::  and same read-time pruning as +occupancy-of. A recorder that quit
::  without saying %recording-off ages out on the next read.
++  recorders-of
  |=  [name=@t recording=(map @t (map ship @da))]
  ^-  [(set ship) (map @t (map ship @da))]
  =/  room-recording  (~(gut by recording) name *(map ship @da))
  =/  live=(map ship @da)
    %-  ~(gas by *(map ship @da))
    %+  skim  ~(tap by room-recording)
    |=  [=ship t=@da]
    ?|((gth t now.bowl) (lth (sub now.bowl t) present-ttl))
  [~(key by live) (~(put by recording) name live)]
::
++  peek-cards
  |=  [who=ship name=@t]
  ^-  (list card)
  ?:  (~(has in block.pol.state) who)
    (reply who [%deny name 'not a member'])
  =/  got  (~(get by hosted.state) name)
  ?~  got
    (reply who [%deny name 'no such room'])
  ?.  ?|  =(who our.bowl)
          (~(has in members.u.got) who)
      ==
    (reply who [%deny name 'not a member'])
  ?.  (may-join u.got who)
    (reply who [%deny name 'missing join role'])
  ?:  =('' key:(room-sfu name))
    (reply who [%deny name 'no sfu configured'])
  =/  base=@t  base:(room-sfu name)
  (reply who [%announce name title.u.got listen.u.got base])
::
::  +room-location: the Galène URL for a room we host.
::
::  Every room is a subgroup of the one configured group, so opening a
::  room needs no server-side config. The subgroup name is
::  host-qualified to keep two ships' rooms distinct on a shared SFU.
::  Shared by the member ticket and the anonymous listen link, so the
::  two can never disagree about which room they point at.
::
++  room-sfu
  |=  name=@t
  ^-  sfu-config:trunk
  =/  got  (~(get by hosted.state) name)
  ?~  got  sfu.state
  ?~(sfu.u.got sfu.state u.sfu.u.got)
::
::  +listen-url: where a listener points a browser. Not the Galène
::  conference UI. That hides audio-only publishers behind a setting
::  and cannot autoplay in a tab nobody clicked, which made a link
::  useless to anyone who hadn't been told the trick. Trunk serves its
::  own one-button page at /listen.
++  listen-url
  |=  [name=@t tok=@t]
  ^-  @t
  =/  cfg  (room-sfu name)
  =/  got  (~(get by hosted.state) name)
  ::  The topic travels in the link. A listener has no Urbit and no
  ::  way to ask the ship what the line is about, so this is a
  ::  snapshot taken when the link was minted.
  =/  topic  ?~(got '' title.u.got)
  ::  No @p and no subgroup: the page reads the subgroup out of the
  ::  token's aud, and a comet host is named the way Talon names it.
  =/  host  host-name
  %+  rap  3
  :~  base.cfg  '/listen/?host='  (crip (en-urlt:html (trip host)))
      '&room='  (crip (en-urlt:html (trip name)))
      '&topic='  (crip (en-urlt:html (trip topic)))
      ::  in the fragment, so no server log or Referer carries it
      '#token='  tok
  ==
::
::  +on-groundwire: does our Jael hold a Groundwire attestation for
::  `who`? That is what the single dot means, and the question Talon
::  asks its own ship. %dome is Groundwire's Jael only. A stock Jael
::  blocks on it, which crashes the event, and +mole does not catch a
::  failed scry. So Jael is asked only on a ship that carries %gw-btc,
::  the registry %dome answers with. Clay's desk list never fails.
::  ponytail: the desk stands in for the kernel. A stock ship with a
::  desk named %gw-btc would crash here. Probe the kernel if one exists.
++  on-groundwire
  |=  who=ship
  ^-  ?
  =/  desks  .^((set desk) %cd /(scot %p our.bowl)//(scot %da now.bowl))
  ?.  (~(has in desks) %gw-btc)  %.n
  ::  Our own entry comes from our boot, not from an attestation, so
  ::  Jael may not say it. A comet carrying %gw-btc is on Groundwire.
  ?:  =(who our.bowl)  %.y
  !=(~ .^((unit @tas) %j /(scot %p our.bowl)/dome/(scot %da now.bowl)/(scot %p who)))
::
++  room-location
  |=  name=@t
  ^-  @t
  =/  sub=@t
    (rap 3 ~[(rsh [3 1] (scot %p our.bowl)) '-' name])
  (location:trunk-guest (room-sfu name) sub)
::
::  +host-name: what a stranger calls this ship. A comet goes by its
::  mnemonym, the way Talon names it, and anything else by its @p.
::
++  host-name
  ^-  @t
  ?.  ?=(%pawn (clan:title our.bowl))  (scot %p our.bowl)
  (fall (short:mnemonym our.bowl (on-groundwire our.bowl)) (scot %p our.bowl))
::
::  +announce: tell every member a line opened (or closed). The host
::  is always a member of its own line for this purpose; we skip
::  ourselves since our client already knows.
::
::  Takes the room BY VALUE, deliberately. `hc` is ~(. +> bowl), so
::  the helper core closes over the state as it was when the arm was
::  entered. Reading hosted.state back in here returned the value
::  from before the caller's own `=.`, and every change announced the
::  flag it had just replaced. That is one bug wearing several hats:
::  a switch that does nothing, a listen link refused after enabling.
++  announce
  |=  [name=@t =room:trunk open=?]
  =/  title  title.room
  =/  members  members.room
  =/  listen  listen.room
  =/  base  base:?~(sfu.room sfu.state u.sfu.room)
  ^-  (list card)
  ::  The host tells itself too. It is excluded from the ames pokes
  ::  below, as it is not a peer of its own room, but its client still
  ::  has to see the change, and it has no other way to: without this
  ::  the only path was a re-scry racing the poke, so an admin's first
  ::  click on a switch appeared to do nothing.
  :-  ?:  open
        (fact [%open our.bowl name [title listen base]])
      (fact [%shut our.bowl name])
  %+  murn  ~(tap in (~(del in members) our.bowl))
  |=  who=ship
  ^-  (unit card)
  ::  a ship we blocked hears nothing from us
  ?:  (~(has in block.pol.state) who)  ~
  `(fan who ?:(open [%announce name title listen base] [%shut name]))
::
::  +shut-cards: tell each ship in `whom` the line is gone FOR THEM.
::  Roster shrinks need this: +announce iterates the room's members,
::  and a ship just removed is no longer one, so it never heard.
::  Its known list kept the dead line forever, a call button whose
::  every tap round-trips to 'not a member'. Same card as
::  +announce's close path. Takes the removed set by value: callers
::  diff old against new BEFORE mutating state, for the closure
::  reason +announce documents.
::
++  shut-cards
  |=  [name=@t whom=(set ship)]
  ^-  (list card)
  %+  murn  ~(tap in (~(del in whom) our.bowl))
  |=(who=ship ?:((~(has in block.pol.state) who) ~ `(fan who [%shut name])))
::
::  +reply: deliver a room-sig to `who`, as a local fact when that's
::  us, over ames otherwise.
::
++  reply
  |=  [who=ship msg=room-sig:trunk]
  ^-  (list card)
  ?:  =(who our.bowl)
    ::  only these are ever addressed to ourselves
    ?+  -.msg  ~
      %grant     ~[(fact [%ticket our.bowl ticket.msg])]
      %deny      ~[(fact [%denied our.bowl name.msg why.msg])]
      %announce
    ~[(fact [%open our.bowl name.msg [title.msg listen.msg sfu-base.msg]])]
      %shut      ~[(fact [%shut our.bowl name.msg])]
      %access-state
    ~[(fact [%access-state our.bowl name.msg join.msg speak.msg muted.msg])]
      %present     ~[(fact [%present our.bowl name.msg n.msg])]
      %recorders-are  ~[(fact [%recorders our.bowl name.msg who.msg])]
      %on-line     ~[(fact [%on-line our.bowl name.msg who.msg])]
      %link        ~[(fact [%listen-link listen-link.msg])]
    ==
  ::  An answer someone waits on gets its own flow (+room-wire). Answers
  ::  to polls (%present, %on-line, %recorders-are) come every few
  ::  seconds, and gall never closes a poke's flow, so they share the
  ::  member's one /fan flow, as fan-outs do.
  ?:  ?=(?(%present %on-line %recorders-are) -.msg)  ~[(fan who msg)]
  :~  :*  %pass  /fan/(scot %p who)/(scot %da now.bowl)
          %agent  [who %trunk]
          %poke  %trunk-room  !>(msg)
  ==  ==
::
::  +mirror-roster: one bound room's roster, read back through the
::  stable JSON scry. ~ on any failure, and the caller keeps the
::  roster it has: version drift degrades to staleness, never to a
::  broken line.
::
::  Callers must only invoke this when %groups is known to be alive,
::  meaning a fact just arrived from it, or the mirror watch is acked
::  in wex.bowl. There is no reliable in-agent probe for a missing
::  agent: %gu of one answers nothing and a failed .^ crashes the
::  whole event, straight through mole (verified on-ship, where the poke
::  trace names the %gx path). Proof-of-life is the guard, not a
::  scry. The group LIST is read before the single group for the
::  same reason: a bound-but-deleted group would otherwise crash the
::  sync instead of going quietly stale.
++  mirror-roster
  |=  gs=group-source:trunk
  ^-  (unit [members=(set ship) admins=(set ship) seat-roles=(map ship (set @t))])
  =/  base  /(scot %p our.bowl)/groups/(scot %da now.bowl)
  =/  all=json  .^(json %gx (weld base /v2/groups/json))
  ?.  ?=([%o *] all)  ~
  =/  flag  (rap 3 (scot %p ship.gs) '/' name.gs ~)
  ?.  (~(has by p.all) flag)  ~
  =/  jon=json
    .^(json %gx (weld base /v2/groups/(scot %p ship.gs)/[name.gs]/json))
  (roster-from-json:trunk-json jon ship.gs)
::
::  +mirror-sub-cards: keep exactly one local watch on %groups alive
::  while any room is bound, and none when none is. Idempotent. The
::  caller fires it after every binding change without tracking what
::  happened last time. No is-groups-installed probe: watching a
::  missing agent nacks, the nack is logged, and rosters stay manual,
::  which is the correct behaviour and needs no second mechanism.
::  +mirror-sweep: re-read every bound room's roster from %groups and
::  apply what changed. Shared by the mirror's %fact arm and the
::  watch-ack (the first sync a fresh bind gets). Takes and returns the
::  hosted map by value. Helper arms close over pre-mutation state, so
::  the caller assigns the result. Announce/shut fire only when the
::  membership actually moved; a seat-roles-only change stays
::  host-local, since an announce carries no role data.
++  mirror-sweep
  |=  hosted=(map @t room:trunk)
  ^-  [(list card) (map @t room:trunk)]
  =/  rooms  ~(tap by hosted)
  =|  cards=(list card)
  |-
  ?~  rooms  [cards hosted]
  =/  nom  p.i.rooms
  =/  rum  q.i.rooms
  ?~  group.rum  $(rooms t.rooms)
  =/  ros  (mirror-roster u.group.rum)
  ?~  ros  $(rooms t.rooms)
  ?:  ?&  =(members.u.ros members.rum)
          =(admins.u.ros admins.rum)
          =(seat-roles.u.ros seat-roles.rum)
      ==
    $(rooms t.rooms)
  =/  new
    %=  rum
      members     members.u.ros
      admins      admins.u.ros
      seat-roles  seat-roles.u.ros
    ==
  =/  removed  (~(dif in members.rum) members.u.ros)
  =/  told
    ?:  =([members admins]:new [members admins]:rum)  ~
    (weld (announce nom new %.y) (shut-cards nom removed))
  =.  hosted  (~(put by hosted) nom new)
  $(rooms t.rooms, cards (weld cards told))
::
::  +bind-to-group: point a hosted room's roster at a group (or ~ to
::  unbind). The %bind-room body, factored so creation can bind at
::  birth. Takes and returns hosted by value; the caller assigns.
::  Sync now only if the mirror watch is already live. That is the
::  proof %groups exists that mirror-roster requires. A first-ever
::  binding syncs on the watch-ack sweep instead, moments later:
::  /v1/groups sends no initial fact, so the ack itself is the first
::  (and only) proof-of-life signal. Ships a fresh sync drops are
::  told the line is gone. +announce reaches only the new roster.
++  bind-to-group
  |=  $:  name=@t
          gs=(unit group-source:trunk)
          hosted=(map @t room:trunk)
      ==
  ^-  [(list card) (map @t room:trunk)]
  =/  got  (~(get by hosted) name)
  ?~  got  [~ hosted]
  =/  mirror-live=?
    =/  w  (~(get by wex.bowl) [/groups-mirror our.bowl %groups])
    ?~(w %.n acked.u.w)
  =/  ros=(unit [members=(set ship) admins=(set ship) seat-roles=(map ship (set @t))])
    ?~  gs  ~
    ?.(mirror-live ~ (mirror-roster u.gs))
  =/  new=room:trunk
    ?~  ros  u.got(group gs)
    %=  u.got
      group       gs
      members     members.u.ros
      admins      admins.u.ros
      seat-roles  seat-roles.u.ros
    ==
  =/  removed=(set ship)
    ?~  ros  ~
    (~(dif in members.u.got) members.u.ros)
  =.  hosted  (~(put by hosted) name new)
  :_  hosted
  %+  weld  (mirror-sub-cards hosted)
  ?:  =([members admins]:new [members admins]:u.got)  ~
  (weld (announce name new %.y) (shut-cards name removed))
::
::  +auto-bind: a room made for a group binds at birth. The mapping
::  is the naming convention every client already uses: the room is
::  named the group's slug, on the group's host. Two cases, neither
::  of which ever probes %groups directly. The only proof-of-life
::  this agent trusts is a watch's ack:
::    mirror already live  -> confirm the group exists, bind + sync now
::    no live mirror       -> open a one-shot watch on a wire naming
::                            this room; its ack proves %groups is
::                            there and the %watch-ack arm adopts the
::                            room (or not, if no such group). A ship
::                            without %groups nacks it once, logged,
::                            and the room stays a manual roster.
::  Manual rosters remain first-class: nothing here is required for
::  a line to work, and unbinding stays an explicit act.
++  auto-bind
  |=  [name=@t hosted=(map @t room:trunk)]
  ^-  [(list card) (map @t room:trunk)]
  =/  w  (~(get by wex.bowl) [/groups-mirror our.bowl %groups])
  ?:  &(?=(^ w) acked.u.w)
    ?~  (mirror-roster [our.bowl name])  [~ hosted]
    (bind-to-group name `[our.bowl name] hosted)
  :_  hosted
  :~  :*  %pass  /groups-mirror/adopt/(scot %t name)
          %agent  [our.bowl %groups]  %watch  /v1/groups
      ==
  ==
::
++  mirror-sub-cards
  |=  hosted=(map @t room:trunk)
  ^-  (list card)
  =/  want=?
    %+  lien  ~(tap by hosted)
    |=([@t r=room:trunk] ?=(^ group.r))
  =/  has=?
    (~(has by wex.bowl) [/groups-mirror our.bowl %groups])
  ?:  &(want !has)
    [%pass /groups-mirror %agent [our.bowl %groups] %watch /v1/groups]~
  ?:  &(!want has)
    [%pass /groups-mirror %agent [our.bowl %groups] %leave ~]~
  ~
::
::  +activity-cards: watch our own %activity, /v4 and /v4/reads,
::  while any device is registered, and only then. A nack (no Tlon
::  here) leaves that path unwatched until the next register.
::
++  activity-cards
  |=  push=(map @t push-device:trunk)
  ^-  (list card)
  =/  want=?  ?=(^ push)
  %+  murn  `(list [wire path])`~[[/push/activity /v4] [/push/reads /v4/reads]]
  |=  [=wire =path]
  ^-  (unit card)
  =/  has=?  (~(has by wex.bowl) [wire our.bowl %activity])
  ?:  &(want !has)
    `[%pass wire %agent [our.bowl %activity] %watch path]
  ?:  &(!want has)
    `[%pass wire %agent [our.bowl %activity] %leave ~]
  ~
::
::  +send: push `hint` to each of `to` that takes it. The wire names
::  the device and the target it went to, so a "gone" answer drops
::  only a device not registered again since. Rings and their cancels
::  are never sent twice; +on-arvo sends the rest again on a 5xx or no
::  answer, after a wait.
::
++  send
  |=  [s=state-24 to=(map @t push-device:trunk) =hint:trunk-push]
  ^-  [(list card) state-24]
  =/  todo  ~(tap by to)
  =|  cards=(list card)
  |-  ^-  [(list card) state-24]
  ?~  todo  [(flop cards) s]
  =/  nonce=@uv  (sham eny.bowl p.i.todo hint)
  =^  card  s  (one s p.i.todo q.i.todo nonce hint)
  $(todo t.todo, cards ?~(card cards [u.card cards]))
::
::  +one: the request for one device, noted in the state: the
::  device's last send, the push's place among those that may go
::  again, and the count an iPhone was given
::
++  one
  |=  [s=state-24 id=@t dev=push-device:trunk nonce=@uv =hint:trunk-push]
  ^-  [(unit card) state-24]
  =/  count=(unit @ud)
    ?:  ?=(%badge -.hint)  `n.hint
    ?.  ?=(?(%message %notice) -.hint)  ~
    n.badge.s
  =/  req  (request:trunk-push our.bowl dev count hint)
  ?~  req  [~ s]
  =/  target  (sham target.dev)
  =/  m=device-meta:trunk-push  (~(gut by meta.s) id [now.bowl ~ ~])
  =.  meta.s  (~(put by meta.s) id m(sent `[now.bowl -.hint]))
  =?  flight.s  (retryable:trunk-push hint)
    =/  had  (~(get by flight.s) nonce)
    (~(put by flight.s) nonce [id target hint ?~(had 0 tries.u.had)])
  =?  sent.badge.s
      ?&  ?=(^ count)
          ?=(%ios-gateway -.target.dev)
          (~(has in caps.dev) 'badge')
      ==
    (~(put by sent.badge.s) id (need count))
  =/  =wire
    :~  %push  %send  (scot %t id)  (scot %uv target)
        -.hint  (scot %uv nonce)
    ==
  :_  s
  `[%pass wire %arvo %i %request u.req no-redirects]
::
::  +resend: a push's next try, under the same nonce. A count goes
::  out as it is now, not as it was.
::
++  resend
  |=  [s=state-24 nonce=@uv fly=flight:trunk-push dev=push-device:trunk]
  ^-  [(list card) state-24]
  =/  =hint:trunk-push
    ?.  &(?=(%badge -.hint.fly) ?=(^ n.badge.s))  hint.fly
    [%badge (need n.badge.s)]
  =^  card  s  (one s id.fly dev nonce hint)
  ?~  card  [~ s(flight (~(del by flight.s) nonce))]
  [~[u.card] s]
::
::  +activity-hints: what one %activity fact asks of our devices: a
::  read from /v4/reads (`reads`), a new post or a new count from
::  /v4. A deleted chat's dummy read comes on both, so /v4's reads
::  are ignored.
::
::  Only the head of the noun is looked at before the fact becomes
::  JSON, through %activity's own desk: the same grow eyre ran for the
::  off-ship relay, so trunk never casts Tlon's types and rides out
::  their mark bumps. Runs under mule in +on-agent.
::
++  activity-hints
  |=  [s=state-24 reads=? =cage]
  ^-  [(list card) state-24 (unit tape)]
  ?.  ?:  reads  ?=([%read *] q.q.cage)
      ?=([?(%add %activity) *] q.q.cage)
    [~ s ~]
  ::  the trailing $ asks gall itself, not the agent. Without it the
  ::  scry blocks, and a block gets past mule and closes the watch.
  =/  dek  .^(desk %gd /(scot %p our.bowl)/activity/(scot %da now.bowl)/$)
  =/  pax=path
    /(scot %p our.bowl)/[dek]/(scot %da now.bowl)/[p.cage]/json
  =/  tub  .^(tube:clay %cc pax)
  =/  jon  !<(json (tub q.cage))
  ::  reads are the busiest thing %activity says, so they go unlogged.
  ::  An Android app clears its notification; an iPhone gets a clear.
  ?:  reads
    =/  read  (read-whom:trunk-push jon)
    ?:  |(?=(~ read) !reads.kinds.s)  [~ s ~]
    =^  cards  s  (send s push.s [%read u.read])
    [cards s ~]
  ?:  ?=([%activity *] q.q.cage)
    =^  cards  s  (count-changed s jon)
    [cards s ~]
  =/  post  (add-post:trunk-push jon)
  ::  not a post: a new person's request, perhaps
  =/  invite=?  ?=(~ post)
  =?  post  invite  (add-invite:trunk-push jon now.bowl)
  ?~  post  [~ s ~]
  =.  seen.s  (prune-seen:trunk-push seen.s now.bowl)
  ?:  (~(has by seen.s) id.u.post)  [~ s ~]
  ::  the log says what kind of chat, never which one
  =/  word  ?:(invite "DM request" (chat-word:trunk-push u.post))
  ?.  (fresh:trunk-push (post-at:trunk-push u.post) now.bowl)
    [~ s `"{word}: not pushed, older than 5 minutes"]
  ::  kept until the post can no longer notify, which for a post dated
  ::  ahead of our clock is later than now. At most a day later, though:
  ::  a host whose clock runs far ahead would keep it for good.
  =/  at  (max now.bowl (fall (post-at:trunk-push u.post) now.bowl))
  =.  seen.s
    (~(put by seen.s) id.u.post (min at (add now.bowl ~d1)))
  ?.  (wants:trunk-push kinds.s u.post)
    [~ s `"{word}: not pushed, switched off in trunk's settings"]
  =/  got  (notify-level whom.u.post group.u.post)
  =/  level  (bind got head)
  ::  a request is from a chat with no level yet, and a DM's level
  ::  of none still silences it
  ?.  (allows:trunk-push whom.u.post level mention.u.post ?=(^ parent.u.post))
    =/  why=tape
      ?~  got  "Talon has no level for that chat or its group, so only mentions"
      ?:  from-group.u.got  "Talon's level for that chat's group is {(trip lev.u.got)}"
      "Talon's level for that chat is {(trip lev.u.got)}"
    [~ s `"{word}: not pushed, {why}"]
  ::  the owner's quiet hours: Talon's on every device, so the ship's
  ::  too. An iPhone cannot hold an alert itself.
  =/  rea  talon-reach
  ?:  (quiet-holds:trunk-push rea (author:trunk-push id.u.post) now.bowl)
    [~ s `"{word}: not pushed, in Talon's quiet hours"]
  ?:  &(invite !(request-allowed:trunk-push rea whom.u.post))
    [~ s `"{word}: not pushed, Talon lets only added people message"]
  ::  a notified post is one more in Tlon's count, and this alert
  ::  carries it. One we do not push leaves the count alone, so
  ::  %activity's next fact differs and the badge timer sends it.
  =?  n.badge.s  ?=(^ n.badge.s)  `+(u.n.badge.s)
  ::  only an iPhone's alert shows the text, name and avatar, so only then are they read
  =/  ios=?
    (lien ~(val by push.s) |=(d=push-device:trunk ?=(%ios-gateway -.target.d)))
  =/  who=(unit @t)  (author:trunk-push id.u.post)
  =/  prof=[title=(unit @t) avatar=(unit @t)]
    ?.(ios [~ ~] (sender-profile who))
  =^  cards  s
    %^  send  s  push.s
    :*  %message
        whom.u.post
        id.u.post
        parent.u.post
        who
        title.prof
        ::  nothing of a stranger's is loaded before the owner accepts
        ?:(invite ~ avatar.prof)
        ?:  invite  `request-text:trunk-push
        ?.(ios ~ (biff content.u.post preview:trunk-push))
    ==
  [cards s `"{word}: pushed to {(devices (lent cards))}"]
::
::  +count-changed: %activity's base notify-count, from the summary
::  it gives on /v4 after a post or a read. When it moves, a timer
::  lets it settle for +badge-wait, then each iPhone that shows a
::  count and was told another number gets the new one.
::
++  count-changed
  |=  [s=state-24 jon=json]
  ^-  [(list card) state-24]
  =/  got  (at:trunk-push jon ~['activity' 'base' 'notify-count'])
  ?.  ?=([~ %n *] got)  [~ s]
  =/  n  (rush p.u.got dem)
  ?~  n  [~ s]
  ?:  =(n n.badge.s)  [~ s]
  =.  n.badge.s  n
  =/  shows
    %+  lien  ~(val by push.s)
    |=(d=push-device:trunk &(?=(%ios-gateway -.target.d) (~(has in caps.d) 'badge')))
  ::  a timer whose time has passed was lost, so arm a new one
  =/  t  timer.badge.s
  ?:  |(!shows &(?=(^ t) (gth u.t now.bowl)))  [~ s]
  =/  at  (add now.bowl badge-wait:trunk-push)
  :_  s(timer.badge `at)
  ~[[%pass /push/badge %arvo %b %wait at]]
::
::  +notify-level: Talon's level for one chat, kept in %settings
::  (desk %talon, bucket notify-prefs). ~ when %settings is not
::  running or holds nothing for the chat. Neither scry can fail: %gu
::  answers for any agent, and %settings answers a desk it has never
::  seen with an empty one. Its bucket scry fails on a missing bucket,
::  so the whole desk is read.
::
++  notify-level
  |=  [whom=@t group=(unit @t)]
  ^-  (unit [lev=@t from-group=?])
  =/  base=path  /(scot %p our.bowl)/settings/(scot %da now.bowl)
  ?.  .^(? %gu (snoc base %$))  ~
  %^  chat-level:trunk-push  .^(json %gx (weld base /desk/talon/json))
    whom
  group
::
::  +talon-reach: when the owner can be reached, kept by Talon beside the
::  levels (desk %talon, bucket ui-prefs, entry "reach"). ~ when
::  %settings is not running or Talon never wrote one. As
::  +notify-level, neither scry can fail.
::
++  talon-reach
  ^-  (unit reach:trunk-push)
  =/  base=path  /(scot %p our.bowl)/settings/(scot %da now.bowl)
  ?.  .^(? %gu (snoc base %$))  ~
  (reach-of:trunk-push .^(json %gx (weld base /desk/talon/json)))
::
::  +talon-always-patp: whether the owner chose to ignore nicknames and
::  show ship handles everywhere. Same %gu-guarded scry as +talon-reach.
::
++  talon-always-patp
  ^-  ?
  =/  base=path  /(scot %p our.bowl)/settings/(scot %da now.bowl)
  ?.  .^(? %gu (snoc base %$))  %.n
  (always-patp-of:trunk-push .^(json %gx (weld base /desk/talon/json)))
::
::  +contact-profile-of: live nickname and avatar URL for `who` from
::  %contacts. %contacts /v1/contact merges local book overlay (mod)
::  over the peer's card (con) and falls back to peers. The first %gu
::  asks gall whether the agent runs, and the next ask %contacts whether
::  it knows the ship, since a %gx for one it does not know blocks. That
::  second ask came to %contacts in February 2025. On an older %groups
::  it blocks, and nothing here can catch that.
::
++  contact-profile-of
  |=  who=ship
  ^-  [name=(unit @t) avatar=(unit @t)]
  =/  base=path  /(scot %p our.bowl)/contacts/(scot %da now.bowl)
  ?.  .^(? %gu (snoc base %$))  [~ ~]
  =/  her=@ta  (scot %p who)
  ?:  .^(? %gu (weld base /v1/contact/[her]))
    (contact-profile:trunk-push .^(json %gx (weld base /v1/contact/[her]/json)))
  ?:  .^(? %gu (weld base /v1/book/[her]))
    (contact-profile:trunk-push .^(json %gx (weld base /v1/book/[her]/json)))
  [~ ~]
::
::  +sender-profile: display title and avatar URL for a message's author.
::  Matches Talon's ContactMap.displayName: nickname unless always-patp is
::  on, else a comet's short mnemonym, else the @p.
::
++  sender-profile
  |=  author=(unit @t)
  ^-  [title=(unit @t) avatar=(unit @t)]
  ?~  author  [~ ~]
  =/  who=(unit ship)  (slaw %p u.author)
  ?~  who  [~ ~]
  =/  patp-only=?  talon-always-patp
  =/  prof=[name=(unit @t) avatar=(unit @t)]
    (contact-profile-of u.who)
  =/  fallback=@t
    ?.  ?=(%pawn (clan:title u.who))  u.author
    (fall (short:mnemonym u.who (on-groundwire u.who)) u.author)
  =/  shown=@t
    ?:  patp-only  fallback
    (fall name.prof fallback)
  [`shown avatar.prof]
::
::  +signal-cards: a peer's ring wakes our devices, and its hangup
::  un-rings the ones we woke.
::
++  signal-cards
  |=  [s=state-24 from=ship =sig:trunk]
  ^-  [(list card) state-24]
  ?+  -.sig  [~ s]
      %ring
    ::  calls switched off, nothing to wake, an id too long to be a
    ::  real one, or a ring already pushed and still live: keep
    ::  nothing new, push nothing
    ?.  calls.kinds.s  [~ s]
    ?:  |(=(~ push.s) (gth (met 3 id.sig) id-cap:trunk-push))  [~ s]
    =/  live  (~(get by rung.s) id.sig)
    ?:  &(?=(^ live) (live-rung:trunk-push u.live now.bowl))  [~ s]
    ::  a caller sending ring after ring with new ids gets no more than
    ::  this many pushed at once. Ships on the allow list always ring.
    ::  ponytail: the cap counts every caller's live rings together, so
    ::  a stranger's flood can hold back other strangers' rings for a
    ::  minute. Per-caller counts need the caller in +rung (a new state).
    =/  ringing
      (lent (skim ~(val by (prune-rung:trunk-push rung.s now.bowl)) |=(r=[at=@da answered=? *] !answered.r)))
    ?:  &((gte ringing live-ring-cap) !(~(has in allow.pol.s) from))  [~ s]
    =/  =hint:trunk-push  [%ring from id.sig]
    ::  the cancel goes to exactly these
    =/  to=(set @t)
      %-  silt
      %+  murn  ~(tap by push.s)
      |=  [id=@t dev=push-device:trunk]
      ?~((request:trunk-push our.bowl dev ~ hint) ~ `id)
    =^  cards  s  (send s push.s hint)
    [cards s(rung (rang:trunk-push rung.s id.sig now.bowl to))]
  ::
    %hangup  (settle-cards s id.sig %.n)
  ==
::
::  +settle-cards: a cancel for a ring we pushed, to the devices it
::  went to, if one could still be ringing. `answered`: one of our
::  devices took the call.
::
++  settle-cards
  |=  [s=state-24 id=@t answered=?]
  ^-  [(list card) state-24]
  =/  [to=(set @t) new=rung:trunk-push]
    (settle:trunk-push rung.s id answered now.bowl)
  =.  rung.s  new
  =/  rang-to
    %-  ~(gas by *(map @t push-device:trunk))
    (skim ~(tap by push.s) |=([d=@t *] (~(has in to) d)))
  (send s rang-to [%ring-cancel id ?:(answered 'answered' 'hangup')])
::
::  +bind-card: serve /apps/trunk from this agent
::
++  bind-card
  ^-  card
  [%pass /eyre/connect %arvo %e %connect [~ /apps/trunk] %trunk]
::
::  +http-cards: a whole HTTP response to eyre request `eid`
::
++  http-cards
  |=  [eid=@ta code=@ud hed=(list [@t @t]) body=(unit @t)]
  ^-  (list card)
  =/  =path  /http-response/[eid]
  =/  data=(unit octs)  (bind body as-octs:mimes:html)
  :~  [%give %fact ~[path] %http-response-header !>(`response-header:http`[code hed])]
      [%give %fact ~[path] %http-response-data !>(data)]
      [%give %kick ~[path] ~]
  ==
::
::  +devices: "1 device", "2 devices"
::
++  devices
  |=  n=@ud
  ^-  tape
  "{<n>} device{?:(=(1 n) "" "s")}"
::
::  +debug: the debug report, with what only the bowl can tell
::
++  debug
  |=  s=state-24
  ^-  json
  =/  watch
    |=  w=wire
    ^-  @t
    =/  got  (~(get by wex.bowl) [w our.bowl %activity])
    ?~  got  'not watched'
    ?:(acked.u.got 'live' 'waiting for an answer')
  =/  running
    |=  app=term
    .^(? %gu /(scot %p our.bowl)/[app]/(scot %da now.bowl)/$)
  %:  debug-json:trunk-push
    wire-version
    .^(@uv %cz /(scot %p our.bowl)/[q.byk.bowl]/(scot %da now.bowl))
    now.bowl
    kinds.s
    push.s
    meta.s
    drops.s
    n.badge.s
    senders.s
    ~[['/v4' (watch /push/activity)] ['/v4/reads' (watch /push/reads)]]
    ~[['activity' (running %activity)] ['settings' (running %settings)]]
    log.s
  ==
::
::  +by-owner: did this poke come from the owner, through the trunk
::  page or Talon (eyre) or the dojo, rather than from another agent on
::  the ship? Gall names a poke's origin in sap.bowl.
::
::  This stops an app that pokes by mistake, not a hostile one. Gall
::  lets an agent name any origin for a poke it sends, and any web page
::  the ship serves posts with the owner's cookie. A hostile agent can
::  do far worse as the ship anyway.
::
++  by-owner
  ^-  ?
  ?|  ?=([%eyre *] sap.bowl)
      ?=([%gall %dojo *] sap.bowl)
      ?=([%gall %hood *] sap.bowl)
  ==
::
::  +notice: an alert from an app on our ship, through the global
::  switch and the app's own. `declared` is the name it gave, if any.
::  A notice with an unshowable name or more than 4 KiB in all crashes,
::  which nacks the poke, and so does one from a new sender that does
::  not fit (+admit:trunk-push). One that comes within +notice-gap of
::  the app's last push waits for the gap to end, and all that waited
::  go as one push.
::
++  notice
  |=  $:  s=state-24
          declared=(unit @t)
          tag=@t
          title=@t
          body=@t
          open=json
      ==
  ^-  [(list card) state-24]
  ?>  ?|(?=(~ declared) (valid-app:trunk-push u.declared))
  ::  `open` goes into the push body as it is, so it must be JSON that
  ::  reads back the same: a poke's noun is never checked otherwise
  ?>  =(`open (de:json:html (en:json:html open)))
  =/  [id=@t name=@t agent=@tas]  (sender-of:trunk-push sap.bowl declared)
  ::  a phone drops a notice with no title, so it takes the app's name
  =?  title  =('' title)  name
  ::  measured as it will be sent: the whole push body, escapes included
  ?>  (lte (met 3 (body:trunk-push our.bowl [%notice name agent tag title body open])) 4.096)
  =.  senders.s  (need (admit:trunk-push senders.s id agent))
  ::  a new name starts off when the owner switched off the agent's own
  ::  notices, those it sends under no name, so an agent the owner
  ::  silenced cannot get around that by naming itself. Its other apps
  ::  are their own: every grubbery app is the one agent %grubbery.
  ::  It takes the agent's own hourly cap too, when that is lower.
  =/  own  (~(get by senders.s) agent)
  =/  off-agent=?  &(?=(^ own) !allowed.u.own)
  =/  cap=@ud
    ?~  own  default-cap:trunk-push
    ?:  =(0 cap.u.own)  default-cap:trunk-push
    (min default-cap:trunk-push cap.u.own)
  =/  x=sender:trunk-push
    %+  ~(gut by senders.s)  id
    [name agent !off-agent now.bowl ~ [now.bowl 0] 0 0 ~ 0 ~ cap]
  =/  off=(unit tape)
    ?.  notices.kinds.s  `"notices are switched off"
    ?.  allowed.x  `"this app is switched off"
    ~
  ?^  off
    =.  senders.s  (~(put by senders.s) id x(held +(held.x)))
    :-  ~
    s(log (note:trunk-push log.s now.bowl "notice from {(trip name)}: not pushed, {u.off}"))
  =/  item  [tag title body open]
  ::  a timer whose time has passed was lost, say to a crash as it
  ::  fired, and must not hold the app's notices for good
  =/  armed=?  ?~(timer.x %.n (gth u.timer.x now.bowl))
  =/  soon=?
    ?|  armed
        ?=(^ waiting.x)
        ?&  ?=(^ last.x)
            (lth (sub now.bowl (min now.bowl u.last.x)) notice-gap:trunk-push)
    ==  ==
  ?.  soon  (deliver s id x(waiting ~[item], waited 1))
  =/  at=@da
    ?:  armed  (need timer.x)
    (max now.bowl (add (fall last.x now.bowl) notice-gap:trunk-push))
  =/  waiting
    ?.  (lth (lent waiting.x) wait-cap:trunk-push)  waiting.x
    (snoc waiting.x item)
  =.  senders.s
    (~(put by senders.s) id x(waiting waiting, waited +(waited.x), timer `at))
  :_  s
  ?:  armed  ~
  ~[[%pass /push/notice/(scot %t id) %arvo %b %wait at]]
::
::  +hold: what `x` has waiting is not pushed, and the log says why
::
++  hold
  |=  [s=state-24 id=@t x=sender:trunk-push why=tape]
  ^-  state-24
  =.  senders.s
    %+  ~(put by senders.s)  id
    x(held (add held.x waited.x), waiting ~, waited 0, timer ~)
  s(log (note:trunk-push log.s now.bowl "notice from {(trip name.x)}: not pushed, {why}"))
::
::  +deliver: one push for what `x` has waiting, the notice itself or
::  a summary of them all, unless the app is over its hourly cap
::
++  deliver
  |=  [s=state-24 id=@t x=sender:trunk-push]
  ^-  [(list card) state-24]
  =.  x  (roll-hour:trunk-push x now.bowl)
  =/  who  "notice from {(trip name.x)}"
  ?~  waiting.x  [~ s(senders (~(put by senders.s) id x(timer ~)))]
  ?:  &(!=(0 cap.x) (gte n.hour.x cap.x))
    [~ (hold s id x "over its {<cap.x>} this hour")]
  =/  one  (batch:trunk-push id name.x waited.x waiting.x)
  =^  cards  s
    (send s push.s [%notice name.x agent.x tag.one title.one body.one open.one])
  =/  how  ?:((gth waited.x 1) "{<waited.x>} at once, sent as one, " "")
  =.  senders.s
    %+  ~(put by senders.s)  id
    %=  x
      last     `now.bowl
      n.hour   +(n.hour.x)
      sent     (add sent.x waited.x)
      waiting  ~
      waited   0
      timer    ~
    ==
  :-  cards
  s(log (note:trunk-push log.s now.bowl "{who}: {how}pushed to {(devices (lent cards))}"))
::
::  +guest-http: the guest's page and its two routes, for anyone with
::  an invite's code, a permanent link's name (wire 16 and 17) or an
::  app link's code (wire 19). Eyre gives such a request a guest
::  identity, and nothing else of the ship is reachable from here.
::  Nothing here takes more than the code and a guest's secret.
::    GET  <code>       the page
::    GET  guest.js     its script, and guest.css its style
::    GET  <code>/room  who hosts, the room's title, may guests speak
::    POST <code>       a ticket. The body may carry the secret the page
::                      was given before: {"secret":"<32 hex>"}
::
++  guest-http
  |=  [s=state-24 eid=@ta req=inbound-request:eyre rest=@t]
  ^-  [(list card) state-24]
  =/  method  method.request.req
  ::  the page's script and style (wire 19), under names no code can
  ::  have (a code is a @tas or hex, with no '.'), so the page finds
  ::  them by the same relative names here and on a call server
  ?:  &(=(%'GET' method) =('guest.js' rest))
    :_  s
    (http-cards eid 200 ~[['content-type' 'application/javascript']] `guest-js)
  ?:  &(=(%'GET' method) =('guest.css' rest))
    :_  s
    (http-cards eid 200 ~[['content-type' 'text/css']] `guest-css)
  =/  cut  (find "/" (trip rest))
  =/  code=@t  ?~(cut rest (end [3 u.cut] rest))
  =/  tail=@t  ?~(cut '' (rsh [3 u.cut] rest))
  ::  a link someone shared with a trailing slash is the same link. The
  ::  page goes to the address without it, where its relative names work.
  ?:  &(=(%'GET' method) =('/' tail))
    :_  s
    (http-cards eid 302 ~[['location' (cat 3 guest-path:trunk-guest code)]] ~)
  =?  tail  =('/' tail)  ''
  ?:  &(=(%'GET' method) =('' tail))
    :_  s
    (http-cards eid 200 ~[['content-type' 'text/html; charset=utf-8'] ['x-frame-options' 'DENY']] `guest-page)
  =/  give
    |=  [status=@ud jon=json]
    =/  hed  ~[['content-type' 'application/json'] ['cache-control' 'no-store']]
    (http-cards eid status hed `(en:json:html jon))
  =/  why  error-to-json:trunk-json
  =/  secret=(unit @t)
    =/  jon  (biff body.request.req |=(o=octs (de:json:html q.o)))
    =/  got  (biff jon |=(j=json (cord-at:trunk-push j ~['secret'])))
    ?~(got ~ ?.((valid-secret:trunk-guest u.got) ~ got))
  ::  an app's link (wire 19), to a room it hosts on our call server.
  ::  Opening it opens the room again if it closed itself for being idle.
  =/  aln  (~(get by app-links.s) code)
  ?^  aln
    =*  k  u.aln
    ?.  (~(gut by hosts.s) app.k %.n)
      [(give 403 (why 'The host has switched calls off for this app.')) s]
    ?:  &(=(%'GET' method) =('/room' tail))
      [(give 200 (room-info-to-json:trunk-json host-name title.k speak.k)) s]
    ?.  &(=(%'POST' method) =('' tail))
      [(give ?:(|(=('' tail) =('/room' tail)) 405 404) (why 'No such route.')) s]
    ?:  =('' key.sfu.s)
      [(give 503 (why 'The host has no call server set up.')) s]
    =.  apps.s  (prune-apps:trunk-guest apps.s now.bowl)
    =/  got  (~(get by apps.s) [app.k room.k])
    =/  mine  (lent (skim ~(tap in ~(key by apps.s)) |=([a=@t @t] =(a app.k))))
    ?:  &(?=(~ got) (gte mine app-room-cap:trunk-guest))
      [(give 503 (why 'The host has too many calls open. Try again later.')) s]
    =/  r=app-room:trunk
      ?^  got  u.got(last now.bowl)
      [(new-epoch:trunk-guest eny.bowl) ~ now.bowl]
    =.  apps.s  (~(put by apps.s) [app.k room.k] r)
    =/  [sec=@t id=@t]  (guest-of:trunk-guest secret eny.bowl)
    =/  loc
      (location:trunk-guest sfu.s (app-sub:trunk-guest our.bowl app.k room.k epoch.r))
    :_  s
    %+  give  200
    %-  pairs:enjs:format
    [['secret' s+sec] (guest-ticket sfu.s loc id speak.k)]
  ::  a live invite, or else a permanent link, for a room we host
  =/  inv  (~(get by invites.s) code)
  =?  inv  &(?=(^ inv) (lte expires.u.inv now.bowl))  ~
  =/  lin  (~(get by links.s) code)
  =/  seat=(unit [name=@t speak=?])
    ?^  inv  `[name speak]:u.inv
    lin
  =/  room  ?~(seat ~ (~(get by hosted.s) name.u.seat))
  ?:  |(?=(~ seat) ?=(~ room))
    [(give 404 (why 'This link has ended. Ask the host for a new one.')) s]
  ?:  &(=(%'GET' method) =('/room' tail))
    :_  s
    (give 200 (room-info-to-json:trunk-json host-name title.u.room speak.u.seat))
  ?.  &(=(%'POST' method) =('' tail))
    [(give ?:(|(=('' tail) =('/room' tail)) 405 404) (why 'No such route.')) s]
  ::  The page loads the call server's protocol.js on this ship's
  ::  origin, so it must be a server the owner chose. A room's own
  ::  server can be set by a remote admin, so guests get only ours.
  ?^  sfu.u.room
    [(give 503 (why 'This line runs on a call server the host does not keep.')) s]
  =/  cfg  sfu.s
  ?:  =('' key.cfg)
    [(give 503 (why 'The host has no call server set up.')) s]
  =/  [sec=@t id=@t]  (guest-of:trunk-guest secret eny.bowl)
  =/  new  ?~(inv ~ (redeem:trunk-guest u.inv id now.bowl))
  ?:  &(?=(^ inv) ?=(~ new))
    [(give 410 (why 'This invite has no seats left.')) s]
  =?  invites.s  ?=(^ new)  (~(put by invites.s) code u.new)
  :_  s
  %+  give  200
  %-  pairs:enjs:format
  [['secret' s+sec] (guest-ticket cfg (room-location name.u.seat) id speak.u.seat)]
::
::  +guest-ticket: a guest's token for one room, and what their page
::  needs to join with it. Galène checks the token only at join.
::
++  guest-ticket
  |=  [cfg=sfu-config:trunk loc=@t id=@t speak=?]
  ^-  (list [@t json])
  =/  now-secs  (unix-secs:trunk-jwt now.bowl)
  =/  exp  (add now-secs guest-ttl:trunk-guest)
  =/  tok
    %:  mint:trunk-jwt  key.cfg  id  loc  now-secs  exp
      ?:(speak speaker:trunk-jwt listener:trunk-jwt)
    ==
  (ticket-pairs:trunk-json id loc (endpoint:trunk-guest base.cfg) tok exp speak)
::
::  +app-action: one of another agent's room actions (wire 16). Gall
::  names the agent in sap.bowl, and an app reaches only rooms under
::  its own name. An agent that hosts several apps, as grubbery does,
::  names each with the -as actions (wire 18): the app is then
::  '<agent>/<name>', with its own switch, rooms and answer path, the
::  way +sender-of names a notice's app. A refusal is a guest-denied on
::  the app's path, never a crash. Only a caller that is no agent at
::  all, or a name that is no @tas, crashes.
::
++  app-action
  |=  [s=state-24 act=action:trunk]
  ^-  [(list card) state-24]
  ?>  ?=([%gall @ *] sap.bowl)
  =/  agent=@tas  i.t.sap.bowl
  ::  a named action is its plain twin, for the app it names
  =/  [declared=(unit @t) act=action:trunk]
    ?+  -.act  [~ act]
      %app-room-open-as     [`app.act [%app-room-open room.act]]
      %app-room-close-as    [`app.act [%app-room-close room.act]]
      %app-room-rotate-as   [`app.act [%app-room-rotate room.act]]
      %app-guest-ticket-as  [`app.act [%app-guest-ticket room.act guest.act speak.act req.act]]
      %app-guest-link-as    [`app.act [%app-guest-link room.act title.act speak.act req.act]]
    ==
  ::  the name is a path segment and a Galène subgroup segment
  ?>  ?|(?=(~ declared) (valid-room:trunk-guest u.declared))
  =/  id=@t  id:(sender-of:trunk-push sap.bowl declared)
  =/  here=path
    ?:  |(?=(~ declared) =(id agent))  /app/[agent]
    [%app agent ;;(@ta (need declared)) ~]
  =.  apps.s  (prune-apps:trunk-guest apps.s now.bowl)
  =/  off=?  !(~(gut by hosts.s) id %.n)
  =/  no  'apps may not host calls on this ship'
  =/  deny
    |=  [room=@t req=@t why=@t]
    ^-  (list card)
    ~[(app-fact here (denied-to-json:trunk-json room req why))]
  ::  an app that opens a room or asks for a link shows on the trunk
  ::  page, switched off. An agent may name only so many apps, since
  ::  nothing forgets one.
  =/  enlist
    |=  [room=@t req=@t]
    ^-  (each state-24 (list card))
    ?:  (~(has by hosts.s) id)  [%& s]
    =/  names
      %+  skim  ~(tap in ~(key by hosts.s))
      |=(k=@t |(=(k agent) =((end [3 +((met 3 agent))] k) (cat 3 agent '/'))))
    ?:  (gte (lent names) app-name-cap:trunk-guest)
      [%| (deny room ?:((lte (met 3 req) id-max:trunk-guest) req '') 'too many apps')]
    [%& s(hosts (~(put by hosts.s) id %.n))]
  ?+    -.act  !!
  ::  closing works even when switched off, and ends the room's link
      %app-room-close
    =/  had  (link-of:trunk-guest app-links.s id room.act)
    =?  app-links.s  ?=(^ had)  (~(del by app-links.s) u.had)
    [~ s(apps (~(del by apps.s) [id room.act]))]
  ::
      %app-room-open
    =/  e  (enlist room.act '')
    ?:  ?=(%| -.e)  [p.e s]
    =.  s  p.e
    ?:  off  [(deny room.act '' no) s]
    ?.  (valid-room:trunk-guest room.act)
      [(deny room.act '' 'not a room name') s]
    ?:  (~(has by apps.s) [id room.act])  [~ s]
    =/  mine  (lent (skim ~(tap in ~(key by apps.s)) |=([a=@t @t] =(a id))))
    ?:  (gte mine app-room-cap:trunk-guest)
      [(deny room.act '' 'too many rooms') s]
    =/  new=app-room:trunk  [(new-epoch:trunk-guest eny.bowl) ~ now.bowl]
    [~ s(apps (~(put by apps.s) [id room.act] new))]
  ::
  ::  a new epoch is a new subgroup: every token minted for the old
  ::  one stops working there, and its guests keep their ids
      %app-room-rotate
    ?:  off  [(deny room.act '' no) s]
    =/  got  (~(get by apps.s) [id room.act])
    ?~  got  [(deny room.act '' 'no such room') s]
    =/  new  u.got(epoch (new-epoch:trunk-guest eny.bowl), last now.bowl)
    [~ s(apps (~(put by apps.s) [id room.act] new))]
  ::
  ::  app rooms run on the ship's own sidecar
      %app-guest-ticket
    ?:  off  [(deny room.act req.act no) s]
    ?.  ?&  (lte (met 3 guest.act) id-max:trunk-guest)
            (lte (met 3 req.act) id-max:trunk-guest)
        ==
      [(deny room.act ?:((lte (met 3 req.act) id-max:trunk-guest) req.act '') 'id too long') s]
    =/  got  (~(get by apps.s) [id room.act])
    ?~  got  [(deny room.act req.act 'no such room') s]
    ?:  =('' key.sfu.s)  [(deny room.act req.act 'no sfu configured') s]
    =/  sat  (seat:trunk-guest u.got guest.act now.bowl eny.bowl)
    ?~  sat  [(deny room.act req.act 'room is full') s]
    =.  apps.s  (~(put by apps.s) [id room.act] r.u.sat)
    =/  sub  (app-sub:trunk-guest our.bowl id room.act epoch.r.u.sat)
    =/  loc  (location:trunk-guest sfu.s sub)
    :_  s
    :_  ~
    %+  app-fact  here
    %:  app-ticket-to-json:trunk-json
      room.act
      guest.act
      req.act
      (guest-ticket sfu.s loc id.u.sat speak.act)
    ==
  ::
  ::  a link anyone may open to one of its rooms (wire 19). The room
  ::  need not be open: the guest route opens it. A room has one link,
  ::  so asking again gives the same code, with the new title and speak.
  ::  Trunk makes the code, so no app picks one that can be guessed or
  ::  that the owner's links use.
      %app-guest-link
    =/  e  (enlist room.act req.act)
    ?:  ?=(%| -.e)  [p.e s]
    =.  s  p.e
    ?:  off  [(deny room.act req.act no) s]
    ?.  ?&  (lte (met 3 title.act) id-max:trunk-guest)
            (lte (met 3 req.act) id-max:trunk-guest)
        ==
      [(deny room.act ?:((lte (met 3 req.act) id-max:trunk-guest) req.act '') 'id too long') s]
    ?.  (valid-room:trunk-guest room.act)
      [(deny room.act req.act 'not a room name') s]
    ?:  =('' key.sfu.s)  [(deny room.act req.act 'no sfu configured') s]
    ?:  =('' origin.s)  [(deny room.act req.act 'no public address set') s]
    ::  the join page reaches the ship with its own scheme
    ?.  =(=('https:' (end [3 6] origin.s)) =('https:' (end [3 6] base.sfu.s)))
      [(deny room.act req.act 'public address and call server differ in http or https') s]
    =/  had  (link-of:trunk-guest app-links.s id room.act)
    =/  code=@t  ?^(had u.had (new-code:trunk-guest eny.bowl))
    ?:  ?&  ?=(~ had)
            |((~(has by invites.s) code) (~(has by links.s) code))
        ==
      [(deny room.act req.act 'try again') s]
    =/  mine
      (lent (skim ~(tap by app-links.s) |=([@t k=app-link:trunk] =(id app.k))))
    ?:  &(?=(~ had) (gte mine app-link-cap:trunk-guest))
      [(deny room.act req.act 'too many links') s]
    =.  app-links.s
      (~(put by app-links.s) code [id room.act title.act speak.act])
    :_  s
    :_  ~
    %+  app-fact  here
    %:  app-link-to-json:trunk-json
      room.act
      req.act
      code
      (join-url:trunk-guest base.sfu.s origin.s code)
      speak.act
    ==
  ==
::
::  +app-fact: an answer to one app, as JSON, so an app couples to
::  field names and not to trunk's types
::
++  app-fact
  |=  [here=path jon=json]
  ^-  card
  [%give %fact ~[here] %json !>(jon)]
--
