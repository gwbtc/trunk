::  trunk-profile: the sender's name and picture on a message's alert,
::  fuzzed. The whole agent gets made-up %activity facts in a mock that
::  answers for %activity, %settings and %contacts, and each push body
::  is checked against a small model written apart from the code. See
::  TESTING.md, "Fuzzing the agent".
::
/-  trunk
/+  *test, mnemonym
/=  agent  /app/trunk
|%
++  us  ~zod
++  now-at  ~2026.1.1
+$  out  (quip card:agent:gall agent:gall)
::  what a contact says and what an alert may show of it
+$  field  [raw=(unit @t) shown=(unit @t)]
+$  case
  $:  who=ship
      kind=?(%dm %reply %channel %invite)
      ::  %contacts: not running, no such ship, in the book alone (an
      ::  older %groups), the card alone, or card and overlay
      from=?(%off %none %book %card %page)
      name=field
      pic=field
      pet=field
      own-pic=field
      patp=?
      set=?(%off %none %text %object %junk)
      gw=?(%no-desk %unknown %known)
      ios=?
      droid=?
  ==
++  comet  `ship`(cut 3 [0 16] (cat 3 1 (shax 'comet')))
++  bowl-at
  |=  [at=@da sap=path]
  =|  =bowl:gall
  bowl(our us, src us, sap sap, dap %trunk, now at)
::
++  names
  ^-  (list field)
  =/  same  |=(t=@t `field`[`t `t])
  :~  [~ ~]  [`'' ~]
      (same 'Jackson')  (same 'Zoë "Z" \\ Q')  (same '🦊')
      (same (crip (reap 256 'a')))  [`(crip (reap 257 'a')) ~]
      ::  blank to a reader, so no name at all
      [`' ' ~]  [`'\0a\09 ' ~]  [`'\07' ~]
      ::  one line, and no control characters
      [`' Ann\0a\0aLee ' `'Ann Lee']  [`'a\07b' `'ab']
      ::  the same in Unicode: U+00A0, U+3000, U+2028, U+0085, U+007F
      [``@t`0xa0c2 ~]  [``@t`0x80.80e3 ~]  [``@t`0x2080.80e3 ~]
      [``@t`0x62.a880.e261 `'a b']  [``@t`0x6285.c261 `'a b']
      [``@t`0x62.7f61 `'a b']
      ::  every other space: U+1680, U+2000, U+200A, U+2029, U+202F, U+205F
      [``@t`0x80.9ae1 ~]  [``@t`0x80.80e2 ~]  [``@t`0x8a.80e2 ~]
      [``@t`0xa9.80e2 ~]  [``@t`0xaf.80e2 ~]  [``@t`0x9f.81e2 ~]
      ::  but not the characters beside them: U+00A1, U+200B, U+2027
      (same `@t`0xa1c2)  (same `@t`0x8b.80e2)  (same `@t`0xa7.80e2)
      ::  not UTF-8
      [``@t`0xff.6161 ~]  [``@t`0xc361 ~]
  ==
++  pics
  ^-  (list field)
  =/  same  |=(t=@t `field`[`t `t])
  =/  long  |=(n=@ud (cat 3 'https://' (crip (reap (sub n 8) 'a'))))
  :~  [~ ~]  [`'' ~]
      (same 'https://a.example/1.png')  (same 'https://a.example/"x"\\y')
      (same 'https://a')  [`'https://' ~]
      (same (long 2.048))  [`(long 2.049) ~]
      [`'http://a.example/1.png' ~]  [`'HTTPS://a.example/1.png' ~]
      [`'data:image/png;base64,AAAA' ~]
      [`'https://a.example/a b' ~]  [`'https://a.example/\0a' ~]
      [`(cat 3 'https://a.example/' `@t`0xff.6161) ~]
  ==
::
++  roll-case
  |=  seed=@
  ^-  case
  =/  roll  |=([salt=@t n=@] (mod (shax (jam [seed salt])) n))
  =/  name  |=(s=@t (snag (roll s (lent names)) names))
  =/  pic  |=(s=@t (snag (roll s (lent pics)) pics))
  :*  (snag (roll 'who' 4) `(list ship)`~[~nec ~marzod us comet])
      ?+  (roll 'kind' 5)  %dm
        %0  %reply  %1  %channel  %2  %invite
      ==
      ?+  (roll 'from' 8)  %page
        %0  %off  %1  %none  %2  %book  %3  %card  %4  %card
      ==
      (name 'name')  (pic 'pic')  (name 'pet')  (pic 'own')
      =(0 (roll 'patp' 3))
      (snag (roll 'set' 5) `(list ?(%off %none %text %object %junk))`~[%off %none %text %object %junk])
      (snag (roll 'gw' 3) `(list ?(%no-desk %unknown %known))`~[%no-desk %unknown %known])
      !=(0 (roll 'ios' 5))
      =(0 (roll 'droid' 2))
  ==
::
::  the title and picture an alert should have
++  model
  |=  c=case
  ^-  [title=@t pic=(unit @t)]
  =/  plain
    ?.  =(comet who.c)  (scot %p who.c)
    (need (short:mnemonym who.c =(%known gw.c)))
  =/  over
    |=  [mod=field con=field]
    ^-  (unit @t)
    ?+  from.c  ~
      %card  shown.con
      ?(%book %page)  ?:(|(?=(~ raw.mod) =('' u.raw.mod)) shown.con shown.mod)
    ==
  :-  ?:  &(patp.c ?=(?(%text %object) set.c))  plain
      (fall (over pet.c name.c) plain)
  ::  nothing of a stranger's is loaded before the owner accepts
  ?:(=(%invite kind.c) ~ (over own-pic.c pic.c))
::
++  card-json
  |=  [name=field pic=field]
  ^-  json
  %-  pairs:enjs:format
  =/  typed
    |=  [key=@t type=@t val=(unit @t)]
    ^-  (list [@t json])
    ?~  val  ~
    ~[[key (pairs:enjs:format ~[['type' s+type] ['value' s+u.val]])]]
  (weld (typed 'nickname' 'text' raw.name) (typed 'avatar' 'look' raw.pic))
::
++  settings-json
  |=  c=case
  ^-  json
  =/  o  pairs:enjs:format
  =/  val=json
    =/  j  (o ~[['enabled' b+patp.c]])
    ?+  set.c  s+'{nonsense'
      %text    s+(en:json:html j)
      %object  j
    ==
  (o ~[['desk' ?:(=(%none set.c) (o ~) (o ~[['ui-prefs' (o ~[['always-patp' val]])]]))]])
::
++  post-id  |=(c=case (rap 3 ~[(scot %p who.c) '/' (scot %ud now-at)]))
++  whom  |=(c=case ?:(=(%channel kind.c) 'chat/~zod/x' (scot %p who.c)))
++  fact-json
  |=  c=case
  ^-  json
  =/  o  pairs:enjs:format
  =/  key  (o ~[['id' s+(post-id c)] ['time' s+(scot %ud now-at)]])
  =/  post=json
    %-  o
    :~  ['key' key]  ['parent' (o ~[['id' s+'~nec/1']])]
        ['mention' b+&]
        ['content' [%a ~[(o ~[['inline' [%a ~[s+'hi there']]]])]]]
    ==
  =/  dm  (o ~[['dm' (o ~[['ship' s+(scot %p who.c)]])]])
  =/  [tag=@t event=json source=json]
    ?-  kind.c
      %dm       ['dm-post' post dm]
      %reply    ['dm-reply' post dm]
      %channel  ['post' post (o ~[['channel' (o ~[['nest' s+(whom c)]])]])]
      %invite   ['dm-invite' (o ~[['ship' s+(scot %p who.c)]]) dm]
    ==
  (o ~[['add' (o ~[['event' (o ~[['notified' b+&] [tag event]])] ['source' source]])]])
::
::  the ship around the agent. A scry it should not make blocks, and
::  the event does not finish.
++  scry-of
  |=  c=case
  |=  [ref=* pax=*]
  ^-  (unit (unit))
  =/  =path  ;;(path pax)
  ?.  ?=([@ @ @ @ *] path)  ~
  =/  her  (scot %p who.c)
  =/  rest=(pole knot)  t.t.t.t.path
  ?+    [i.path i.t.t.path]  ~
      [%gd %activity]  ``%groups
      [%cc %groups]    ``|=(v=vase !>((fact-json c)))
      [%cd %$]
    ``?:(=(%no-desk gw.c) (sy %base ~) (sy %base %gw-btc ~))
      [%j %dome]  ``?:(=(%known gw.c) `(unit @tas)``%x ~)
      [%gu %settings]  ``!=(%off set.c)
      [%gx %settings]
    ?:(|(=(%off set.c) !=(/desk/talon/json rest)) ~ ``(settings-json c))
      [%gu %contacts]
    ?.  ios.c  ~
    ?:  =(/$ rest)  ``!=(%off from.c)
    ?:  =(%off from.c)  ~
    ?:  =(/v1/contact/[her] rest)  ``?=(?(%card %page) from.c)
    ?:  =(/v1/book/[her] rest)  ``=(%book from.c)
    ~
      [%gx %contacts]
    ?.  ios.c  ~
    =/  page=json  [%a ~[(card-json name.c pic.c) (card-json pet.c own-pic.c)]]
    ?:  &(=(%card from.c) =(/v1/contact/[her]/json rest))
      ``(card-json name.c pic.c)
    ?:  &(=(%page from.c) =(/v1/contact/[her]/json rest))  ``page
    ?:  &(=(%book from.c) =(/v1/book/[her]/json rest))  ``page
    ~
  ==
::
++  in-mock
  |=  [c=case run=(trap out)]
  ^-  (unit out)
  =/  ton  (mock [run %9 2 %0 1] (scry-of c))
  ?.  ?=(%0 -.ton)  ~
  `!<(out [-:!>(*out) p.ton])
::
++  register
  |=  [ag=agent:gall id=@t dev=push-device:trunk]
  ^-  agent:gall
  =<  +
  %+  ~(on-poke ag (bowl-at now-at /eyre))  %trunk-action
  !>(`action:trunk`[%push-register id dev])
::
::  the requests an event makes, by url
++  asks
  |=  cards=(list card:agent:gall)
  ^-  (list [wire=path url=@t bod=@t])
  %+  murn  cards
  |=  c=card:agent:gall
  ?.  ?=([%pass * %arvo %i %request *] c)  ~
  =*  req  request.q.c
  `[p.c url.req q:(need body.req)]
::
++  fresh
  |=  c=case
  ^-  agent:gall
  =/  ag=agent:gall  +:~(on-init agent (bowl-at now-at /))
  =?  ag  ios.c
    (register ag 'phone' [%ios-gateway 'https://gw.example' 'h' 's'] ~)
  ?.  droid.c  ag
  (register ag 'droid' [%unifiedpush 'https://up.example/x'] ~)
::
::  the alert's body, key by key and in order
++  alert
  |=  c=case
  ^-  @t
  =/  [title=@t pic=(unit @t)]  (model c)
  =/  s  |=(t=@t (en:json:html s+t))
  %+  rap  3
  ;:  weld
    ~['{"handle":"h","secret":"s","kind":"alert","patp":"~zod"']
    ~[',"whom":' (s (whom c)) ',"postId":' (s (post-id c))]
    ~[',"title":' (s title)]
    ~[',"body":' (s ?:(=(%invite kind.c) 'Wants to message you' 'hi there'))]
    ?:(=(%invite kind.c) ~ ~[',"parent":"~nec/1"'])
    ~[',"author":' (s (scot %p who.c))]
    ?~(pic ~ ~[',"avatar":' (s u.pic)])
    ~['}']
  ==
::
::  a cord or a case as plain text, whatever bytes it holds
++  ascii  |=(t=@t (turn (trip t) |=(c=@tD ?:(&((gth c 31) (lth c 127)) c '?'))))
++  show
  |=  c=case
  =/  f  |=(f=field ?~(raw.f "~" (ascii (cut 3 [0 80] u.raw.f))))
  "{<who.c>} {<[kind from patp set gw]:c>} {(f name.c)} | {(f pic.c)} | {(f pet.c)} | {(f own-pic.c)}"
::
::  +judge: what is wrong with one message, or ~
++  judge
  |=  c=case
  ^-  (unit tape)
  =/  ag  (fresh c)
  =/  got
    %+  in-mock  c
    |.  ^-  out
    %+  ~(on-agent ag (bowl-at now-at /))  /push/activity
    [%fact %activity-update-4 !>([%add ~])]
  ?~  got  `"a scry it should not make, or a crash"
  =/  sent  (asks -.u.got)
  =/  mine  (skim sent |=([* url=@t *] =('https://gw.example/gateway/push' url)))
  =/  his   (skim sent |=([* url=@t *] =('https://up.example/x' url)))
  ?.  =((lent sent) (add ?:(ios.c 1 0) ?:(droid.c 1 0)))
    `"{<(lent sent)>} pushes"
  ?:  &(droid.c !=(1 (lent his)))  `"no push to the Android"
  =/  plain
    |=  [* * bod=@t]
    =/  j  (need (de:json:html bod))
    ?>  ?=(%o -.j)
    !(lien `(list @t)`~['title' 'author' 'avatar'] |=(k=@t (~(has by p.j) k)))
  ?.  (levy his plain)  `"an Android was told more than the hint"
  ?.  ios.c  ~
  ?~  mine  `"no push to the iPhone"
  ?.  =((alert c) bod.i.mine)  `"{(ascii bod.i.mine)}"
  ::  a failed push goes again, just as it was
  =/  after=(unit out)
    %+  in-mock  c
    |.  ^-  out
    %+  ~(on-arvo +.u.got (bowl-at now-at /))  wire.i.mine
    [%iris %http-response %finished [503 ~] ~]
  ?~  after  `"the answer did not finish"
  =/  wait
    %+  murn  -.u.after
    |=  k=card:agent:gall
    ?.(?=([%pass [%push %retry *] %arvo %b %wait *] k) ~ `p.k)
  ?.  ?=([* ~] wait)  `"no retry"
  =/  again=(unit out)
    %+  in-mock  c
    |.  ^-  out
    %+  ~(on-arvo +.u.after (bowl-at (add now-at ~s30) /))  i.wait
    [%behn %wake ~]
  ?~  again  `"the retry did not finish"
  =/  twice  (asks -.u.again)
  ?.  ?=([* ~] twice)  `"{<(lent twice)>} retries"
  ?.  =(bod.i.mine bod.i.twice)  `"retried as {(ascii bod.i.twice)}"
  ~
::
++  test-fuzz-alerts
  =/  seeds  (gulf 1 400)
  |-  ^-  tang
  ?~  seeds  ~
  =/  c  (roll-case i.seeds)
  =/  bad  (judge c)
  ?~  bad  $(seeds t.seeds)
  :-  leaf+"seed {<i.seeds>}: {u.bad}"
  :-  leaf+(show c)
  $(seeds t.seeds)
::
::  every name and every picture, one at a time
++  test-each-field
  =/  base=case
    [~nec %dm %card [~ ~] [~ ~] [~ ~] [~ ~] | %none %no-desk & |]
  =/  cases=(list case)
    %+  weld  (turn names |=(f=field `case`base(name f)))
    %+  weld  (turn pics |=(f=field `case`base(pic f)))
    (turn pics |=(f=field `case`base(pic f, kind %invite)))
  %-  zing
  %+  turn  cases
  |=  c=case
  ^-  tang
  =/  bad  (judge c)
  ?~(bad ~ ~[leaf+u.bad leaf+(show c)])
::
::  +pushes: pushes in flight, as states 16 to 22 kept them and as they
::  must be now. With `old`, as state 15 did, whose notices name no app.
++  pushes
  |=  [seed=@ old=?]
  ^-  [was=(map @uv *) now=(map @uv *)]
  =/  roll  |=([salt=@t i=@ n=@] (mod (shax (jam [seed salt i])) n))
  =/  n  (roll 'many' 0 9)
  =|  [i=@ was=(map @uv *) now=(map @uv *)]
  |-
  ?:  =(i n)  [was now]
  =/  may  |=([salt=@t v=@t] ^-((unit @t) ?:(=(0 (roll salt i 2)) ~ `v)))
  =/  par  (may 'par' '~nec/1')
  =/  who  (may 'who' '~bus')
  =/  say  (may 'say' 'hi')
  =/  key  (shax (jam [seed i]))
  =/  [a=* b=*]
    ?+  (roll 'kind' i 8)
      :-  [%message '~bus' '~bus/2' par who say]
      [%message '~bus' '~bus/2' par who ~ ~ say]
      %0  =/(h [%read '~bus'] [h h])
      %1  =/(h [%ring ~bus 'c1'] [h h])
      %2  =/(h [%ring-cancel 'c1' 'no'] [h h])
      %3  =/(h [%test 'n'] [h h])
      %4  =/(h [%badge i] [h h])
      %5  =/  h  ['tag' 'title' 'body' ~]
          ?:  old  [[%notice h] [%notice '' '' h]]
          =/(h [%notice 'a' 'b' h] [h h])
    ==
  =/  tries  (roll 'tries' i 3)
  %=  $
    i    +(i)
    was  (~(put by was) key ['phone' 0xabc a tries])
    now  (~(put by now) key ['phone' 0xabc b tries])
  ==
::
::  a state as its version saved it: the same fields up to the last one
::  that version had. The vase has the void type, which nests in any,
::  so this checks what the upgrade does and not the types it reads.
++  test-upgrades
  =/  base=agent:gall  (fresh =+(c=*case c(ios &, droid &)))
  =/  do
    |=  [ag=agent:gall act=action:trunk]
    +:(~(on-poke ag (bowl-at now-at /eyre)) %trunk-action !>(act))
  =.  base  (do base [%open-room 'a' 'mine' (sy ~nec ~) ~])
  =.  base  (do base [%block ~bus])
  =.  base  +:(~(on-watch base (bowl-at now-at /gall/hall)) /events/hall)
  =.  base
    =/  b  (bowl-at now-at /ames)
    +:(~(on-poke base b(src ~nec)) %trunk-signal !>(`sig:trunk`[%ring 'c1']))
  =/  fields=(list *)
    =/  n=*  q:~(on-save base (bowl-at now-at /))
    =/  i  28
    |-  ^-  (list *)
    ?:  =(0 i)  ~[n]
    ?>  ?=(^ n)
    [-.n $(n +.n, i (dec i))]
  =/  tuple
    |=  l=(list *)
    ^-  *
    ?~  l  !!
    ?~  t.l  i.l
    [i.l $(l t.l)]
  ::  the fields each version lacks at its end, as they start out
  =/  tail=(list *)  ~[~ ~ ~ ~ ~ ~ '' ~ ~ ~]
  =/  all=(list [ver=@ had=@])
    ~[[16 20] [17 23] [18 24] [19 24] [20 26] [21 27] [22 28] [23 28] [15 19]]
  %-  zing
  %+  turn  all
  |=  [ver=@ had=@]
  ^-  tang
  %-  zing
  %+  turn  (gulf 1 25)
  |=  seed=@
  ^-  tang
  =/  [was=(map @uv *) now=(map @uv *)]  (pushes seed =(15 ver))
  ::  the fields with another version and other pushes, field 18
  =/  put
    |=  [v=* f=*]
    ^-  (list *)
    (zing `(list (list *))`~[~[v] (swag [1 17] fields) ~[f] (slag 19 fields)])
  ::  %23 already holds pushes in the shape they have now, so the
  ::  old state's flight is the new one's, not the one to be upgraded
  =/  old  (tuple (scag had (put ver ?:(=(23 ver) now was))))
  =/  new
    %-  tuple
    %+  weld  (scag had (put 24 now))
    (slag (sub had 19) tail)
  =/  got  (mule |.(+:(~(on-load base (bowl-at now-at /)) [%void old])))
  ?:  ?=(%| -.got)  ~[leaf+"%{(a-co:co ver)}, seed {<seed>}: did not load"]
  ?:  =(new q:~(on-save p.got (bowl-at now-at /)))  ~
  ~[leaf+"%{(a-co:co ver)}, seed {<seed>}: not the state it should be"]
::
::  %peek-room to a silent host: one peek goes out, the rest are held
::  until the host's ship acks it (or acks it with a nack), and then a
::  new one goes out again. The hold ends after an hour.
++  test-peek-once
  =/  host=ship  ~nec
  =/  at  |=(d=@dr (add now-at d))
  =/  ask
    |=  [ag=agent:gall now=@da name=@t]
    ^-  out
    %.  [%trunk-action !>(`action:trunk`[%peek-room host name])]
    ~(on-poke ag (bowl-at now /eyre))
  ::  the peeks among a poke's cards, with their wires
  =/  sent
    |=  cs=(list card:agent:gall)
    ^-  (list wire)
    %+  murn  cs
    |=  c=card:agent:gall
    ?.  ?=([%pass [%peek @ @ *] %agent * %poke *] c)  ~
    `p.c
  =/  ag=agent:gall  +:~(on-init agent (bowl-at now-at /))
  =^  c1  ag  (ask ag now-at 'a')
  =/  w1  (sent c1)
  =^  c2  ag  (ask ag (at ~m1) 'a')
  =^  c3  ag  (ask ag (at ~m2) 'a')
  ::  a poke-ack on that peek's wire, as the host's ship answers it
  =/  ack
    |=  [ag=agent:gall w=wire nack=?]
    ^-  out
    %.  [w [%poke-ack ?:(nack `~[leaf+"no"] ~)]]
    ~(on-agent ag (bowl-at (at ~m3) /))
  ?>  ?=([* ~] w1)
  =^  c4  ag  (ack ag i.w1 |)
  =^  c5  ag  (ask ag (at ~m4) 'a')
  =/  w5  (sent c5)
  ::  a nack clears it too, and tells the client the host is unreachable
  ?>  ?=([* ~] w5)
  =^  c6  ag  (ack ag i.w5 &)
  =^  c7  ag  (ask ag (at ~m5) 'a')
  ::  an ack nobody waits on, and one whose wire we cannot read, are
  ::  not a crash
  =/  odd  (mule |.((ack ag /peek/nec %.n)))
  =/  odd2  (mule |.((ack ag /peek/not-a-ship/a/x %.n)))
  ::  with no ack at all the hold ends after an hour
  =^  d1  ag  (ask ag (at ~d1) 'b')
  =^  d2  ag  (ask ag (at (add ~d1 ~m30)) 'b')
  =^  d3  ag  (ask ag (at (add ~d1 (add ~h1 ~m1))) 'b')
  ::  an ack for the older peek, on its own date, still clears the line
  =/  wd1  (sent d1)
  ?>  ?=([* ~] wd1)
  =^  d4  ag  (ack ag i.wd1 |)
  =^  d5  ag  (ask ag (at (add ~d1 (add ~h1 ~m2))) 'b')
  ::  a line with an empty name: its ack is read back and clears it
  =^  e1  ag  (ask ag (at ~d2) '')
  =/  we  (sent e1)
  ?>  ?=([* ~] we)
  =^  e2  ag  (ack ag i.we |)
  =^  e3  ag  (ask ag (at (add ~d2 ~m1)) '')
  ::  two lines of one host are held apart
  =^  f1  ag  (ask ag (at ~d3) 'x')
  =^  f2  ag  (ask ag (at ~d3) 'y')
  ::  the clock went back: a peek dated ahead does not hold the line
  =^  g1  ag  (ask ag (at ~d5) 'z')
  =^  g2  ag  (ask ag (at ~d4) 'z')
  ;:  weld
    %+  expect-eq  !>(1)  !>((lent w1))
    %+  expect-eq  !>(~)  !>((sent c2))
    %+  expect-eq  !>(~)  !>((sent c3))
    %+  expect-eq  !>(~)  !>(c4)
    %+  expect-eq  !>(1)  !>((lent w5))
    ::  the nack's fact
    %+  expect-eq  !>(&)  !>(?=(^ c6))
    %+  expect-eq  !>(1)  !>((lent (sent c7)))
    %+  expect-eq  !>(&)  !>(-.odd)
    %+  expect-eq  !>(&)  !>(-.odd2)
    %+  expect-eq  !>(1)  !>((lent (sent d1)))
    %+  expect-eq  !>(~)  !>((sent d2))
    %+  expect-eq  !>(1)  !>((lent (sent d3)))
    %+  expect-eq  !>(1)  !>((lent (sent d5)))
    %+  expect-eq  !>(1)  !>((lent we))
    %+  expect-eq  !>(1)  !>((lent (sent e3)))
    %+  expect-eq  !>(1)  !>((lent (sent f1)))
    %+  expect-eq  !>(1)  !>((lent (sent f2)))
    %+  expect-eq  !>(1)  !>((lent (sent g1)))
    %+  expect-eq  !>(1)  !>((lent (sent g2)))
  ==::
::  a held ask still counts as asked: the host that comes back after
::  +asked-ttl and refuses is heard, because the held ask restamped it
::  and a later ask's pruning did not drop it
++  test-held-peek-keeps-ask
  =/  at  |=(d=@dr (add now-at d))
  =/  ask
    |=  [ag=agent:gall now=@da name=@t]
    ^-  out
    %.  [%trunk-action !>(`action:trunk`[%peek-room ~nec name])]
    ~(on-poke ag (bowl-at now /eyre))
  =/  ag=agent:gall  +:~(on-init agent (bowl-at now-at /))
  =^  *  ag  (ask ag now-at 'a')
  =^  *  ag  (ask ag (at ~m4) 'a')
  =^  *  ag  (ask ag (at ~m8) 'b')
  =/  b  (bowl-at (at ~m9) /ames)
  =/  got
    %.  [%trunk-room !>(`room-sig:trunk`[%deny 'a' 'no'])]
    ~(on-poke ag b(src ~nec))
  %+  expect-eq  !>(&)  !>(?=(^ -.got))
::
::  The %21 that live ships hold: wire 19's release saved it from the
::  push-profile branch, so it has the widened %message hints and no
::  listeners, 26 elements. This tree's own %21 has 27. Built as that
::  release's +on-save made it, from this agent's own state with the
::  last three fields cut off.
++  test-live-21
  =/  base=agent:gall  (fresh =+(c=*case c(ios &, droid &)))
  =/  do
    |=  [ag=agent:gall act=action:trunk]
    +:(~(on-poke ag (bowl-at now-at /eyre)) %trunk-action !>(act))
  =.  base  (do base [%set-call-mode %allow])
  =.  base  (do base [%allow ~nec])
  =.  base  (do base [%block ~bus])
  =.  base  (do base [%push-kinds [& | %mentions & & | &]])
  =.  base  (do base [%set-origin 'https://ship.example.org'])
  =.  base  (do base [%open-room 'a' 'mine' (sy ~nec ~) ~])
  =.  base  (do base [%invite-guests 'a' & 3.600 5])
  =.  base  (do base [%guest-link 'perm' 'a' &])
  =.  base  (do base [%push-notice-as 'cal' 'cal-1' 'Leave' 'Now' ~])
  =.  base  (do base [%peek-room ~nec 'room'])
  =/  fields0=(list *)
    =/  n=*  q:~(on-save base (bowl-at now-at /))
    =/  i  28
    |-  ^-  (list *)
    ?:  =(0 i)  ~[n]
    ?>  ?=(^ n)
    [-.n $(n +.n, i (dec i))]
  ::  the public address is set here, so that it is not empty
  =/  fields=(list *)
    (weld (scag 25 fields0) `(list *)`[%'https://ship.example.org' (slag 26 fields0)])
  ::  every field the test means to keep is filled: hosted, asked, push,
  ::  log, meta, senders, invites, links
  =/  filled=?
    %+  levy  `(list @)`~[3 5 10 14 15 19 20 23]
    |=(i=@ ?=(^ (snag i fields)))
  =/  tuple
    |=  l=(list *)
    ^-  *
    ?~  l  !!
    ?~  t.l  i.l
    [i.l $(l t.l)]
  =/  put
    |=  [v=* f=*]
    ^-  (list *)
    (zing `(list (list *))`~[~[v] (swag [1 17] fields) ~[f] (slag 19 fields)])
  =/  load
    |=  old=*
    ^-  (each [cards=(list card:agent:gall) state=*] tang)
    =/  got  (mule |.((~(on-load base (bowl-at now-at /)) [%void old])))
    ?:  ?=(%| -.got)  [%| p.got]
    [%& -.p.got q:~(on-save +.p.got (bowl-at now-at /))]
  ::  a %message with a title and a picture, as wire 22 pushes them
  =/  hint
    [%message '~bus' '~bus/2' `'~nec/1' `'~bus' `'Bus Rider' `'https://a.example/a.png' `'hi']
  =/  flight=*  (~(put by *(map @uv *)) [`@uv`0xabc ['phone' 0xabc hint 2]])
  =/  live=*  (tuple (scag 26 (put 21 flight)))
  =/  want=*  (tuple (weld (scag 26 (put 24 flight)) `(list *)`~[~ ~ ~]))
  =/  got  (load live)
  ::  the %20 branch's cards, for the same push devices and rooms
  =/  old20=*  (tuple (scag 26 (put 20 (~(put by *(map @uv *)) [`@uv`0xabc ['phone' 0xabc [%read '~bus'] 1]]))))
  =/  got20  (load old20)
  ::  this tree's %21: 27 elements with listeners, and the older hints
  =/  [was=(map @uv *) now=(map @uv *)]  (pushes 1 |)
  =/  hear  (~(put by *(map @t ?)) ['hall' &])
  =/  main21=*
    =/  l  (put 21 was)
    (tuple (scag 27 (weld (scag 26 l) `(list *)`[hear (slag 27 l)])))
  =/  want-main=*
    =/  l  (put 24 now)
    (tuple (weld (scag 26 l) `(list *)`~[hear ~ ~]))
  ::  a %21 of the wrong length, or that does not fit the live type, must
  ::  not be taken for the live one
  =/  not-live
    |=  old=*
    ^-  ?
    =/  r  (load old)
    ?:  ?=(%| -.r)  &
    !=(state.p.r want)
  ;:  weld
    %+  expect-eq  !>(&)  !>(filled)
    %+  expect-eq  !>(&)  !>(?=(%& -.got))
    ?.  ?=(%& -.got)  ~
    ;:  weld
      %+  expect-eq  !>(want)  !>(state.p.got)
      ?.  ?=(%& -.got20)  ~[leaf+"the %20 load crashed"]
      %+  expect-eq  !>(cards.p.got20)  !>(cards.p.got)
    ==
    ::  this tree's own %21 keeps its listeners and its hints upgrade
    =/  m  (load main21)
    ?.  ?=(%& -.m)  ~[leaf+"this tree's %21 did not load"]
    %+  expect-eq  !>(want-main)  !>(state.p.m)
    %+  expect-eq  !>(&)  !>((not-live (tuple (scag 25 (put 21 flight)))))
    %+  expect-eq  !>(&)  !>((not-live (tuple (scag 26 (put 21 'junk')))))
    %+  expect-eq  !>(&)  !>((not-live (tuple (scag 28 (put 21 flight)))))
    %+  expect-eq  !>(&)  !>((not-live (tuple (weld (scag 26 (put 21 flight)) `(list *)`~[%x]))))
  ==
--
