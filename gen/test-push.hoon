::  +test-push: the push hints of wire 11, against Talon's relay. The
::  bodies are pinned to the bytes Push.kt sends; the policy and
::  preview cases are the relay's NotifyPolicyTest and
::  ActivityPreviewTest; the events are %activity v4's own shapes.
::  Answers %ok, or each case that came out wrong.
::    +trunk!test-push
/-  trunk
/+  tp=trunk-push, trunk-json
:-  %say
|=  *
:-  %noun
=,  tp
=/  j  |=(t=@t (need (de:json:html t)))
=/  zod  ~zod
=/  oc  |=(t=@t `(as-octs:mimes:html t))
=/  ell  (tufa ~[`@c`0x2026])
=/  t0  ~2026.10.6..12.00.00
=/  da-id  (rap 3 ~['~nec/' (scot %ud t0)])
=/  undotted
  (rap 3 ~['~nec/' (crip (skip (trip (scot %ud t0)) |=(c=@ =(c '.'))))])
::
::  %activity v4 facts, as eyre gave them to the relay
=/  dm-post
  %-  j
  '''
  {"add":{"source":{"dm":{"ship":"~nec"}},"event":{"notified":true,
  "child":false,"dm-post":{"key":{"id":"~nec/170.1","time":"170.1"},
  "whom":{"ship":"~nec"},"content":[{"inline":["hey ",{"ship":"~bus"},
  {"break":null},{"bold":["now"]}]}],"mention":false}}}}
  '''
::  a post whose id holds no readable time, but whose key still names
::  one in `time`: the case +post-at and +fresh must get right so a
::  stale post does not re-notify on every re-watch
=/  timeless-id-post
  %-  j
  %+  rap  3
  :~  '{"add":{"source":{"dm":{"ship":"~nec"}},"event":{"notified":true,'
      '"child":false,"dm-post":{"key":{"id":"~nec/xyzzy","time":"'
      (scot %ud t0)
      '"},"whom":{"ship":"~nec"},"content":[],"mention":false}}}}'
  ==
=/  quiet-post
  %-  j
  '''
  {"add":{"source":{"dm":{"ship":"~nec"}},"event":{"notified":false,
  "child":false,"dm-post":{"key":{"id":"~nec/170.1","time":"170.1"},
  "whom":{"ship":"~nec"},"content":[],"mention":false}}}}
  '''
=/  club-post
  %-  j
  '''
  {"add":{"source":{"dm":{"club":"0v1.abc"}},"event":{"notified":true,
  "child":false,"dm-post":{"key":{"id":"~bus/170.5","time":"170.5"},
  "whom":{"club":"0v1.abc"},"content":[],"mention":false}}}}
  '''
=/  chan-post
  %-  j
  '''
  {"add":{"source":{"channel":{"nest":"chat/~nec/x","group":"~nec/g"}},
  "event":{"notified":true,"child":false,"post":{"key":{"id":"~bus/170.2",
  "time":"170.2"},"channel":"chat/~nec/x","group":"~nec/g",
  "content":[{"block":{"image":{"src":"x","alt":""}}}],"mention":true}}}}
  '''
=/  chan-reply
  %-  j
  '''
  {"add":{"source":{"thread":{"key":{"id":"~nec/170.1","time":"170.1"},
  "channel":"chat/~nec/x","group":"~nec/g"}},"event":{"notified":true,
  "child":true,"reply":{"key":{"id":"~bus/170.3","time":"170.3"},
  "parent":{"id":"~nec/170.1","time":"170.1"},"channel":"chat/~nec/x",
  "group":"~nec/g","content":[],"mention":false}}}}
  '''
=/  club-reply
  %-  j
  '''
  {"add":{"source":{"dm-thread":{"key":{"id":"~nec/170.1","time":"170.1"},
  "whom":{"club":"0v1.abc"}}},"event":{"notified":true,"child":true,
  "dm-reply":{"key":{"id":"~bus/170.4","time":"170.4"},
  "parent":{"id":"~nec/170.1","time":"170.1"},"whom":{"club":"0v1.abc"},
  "content":[],"mention":false}}}}
  '''
=/  invite
  %-  j
  '''
  {"add":{"source":{"dm":{"ship":"~nec"}},"event":{"notified":true,
  "child":false,"dm-invite":{"ship":"~nec"}}}}
  '''
=/  read
  |=  [src=@t count=@t]
  %-  j
  %-  crip
  ;:  weld
    "\{\"read\":\{\"source\":"  (trip src)
    ",\"activity\":\{\"recency\":1,\"count\":"  (trip count)
    ",\"notify-count\":0,\"notify\":false,\"unread\":null,"
    "\"children\":[]}}}"
  ==
::
=/  up=push-device:trunk
  [[%unifiedpush 'https://ntfy.example/up1'] (sy 'read' ~)]
=/  up-old=push-device:trunk
  [[%unifiedpush 'https://ntfy.example/up1'] ~]
=/  gw=push-device:trunk
  [[%ios-gateway 'https://relay.example/' 'h' 's'] ~]
=/  ring-body  '{"event":"ring","patp":"~zod","from":"~nec","id":"abc"}'
::
=/  p1  (sy 'p1' ~)
=/  r1  (rang ~ 'a' t0 p1)
=/  [took=(set @t) r2=rung]  (settle r1 'a' %.y (add t0 ~s10))
::
=/  cases=(list [@t ?])
  :~  :-  'body new-message'
      .=  (body zod [%message '~nec' '~nec/170.1' ~ ~ ~ ~ ~])
      '{"event":"new-message","patp":"~zod","whom":"~nec","id":"~nec/170.1"}'
    ::
      :-  'body new-message on a reply'
      .=  (body zod [%message 'chat/~nec/x' '~bus/170.3' `'~nec/170.1' ~ ~ ~ ~])
      %+  rap  3
      :~  '{"event":"new-message","patp":"~zod","whom":"chat/~nec/x",'
          '"id":"~bus/170.3","parent":"~nec/170.1"}'
      ==
    ::
      :-  'body ring'
      =(ring-body (body zod [%ring ~nec 'abc']))
    ::
      :-  'body ring-cancel'
      .=  (body zod [%ring-cancel 'abc' 'hangup'])
      '{"event":"ring-cancel","patp":"~zod","id":"abc","reason":"hangup"}'
    ::
      :-  'body read'
      .=  (body zod [%read 'chat/~nec/x'])
      '{"event":"read","patp":"~zod","whom":"chat/~nec/x"}'
    ::
      :-  'body push-test'
      .=  (body zod [%test 'n1'])
      '{"event":"push-test","patp":"~zod","nonce":"n1"}'
    ::
      :-  'body escapes backslash and quote as Push.kt did'
      .=  (body zod [%read 'a"b\\c'])
      '{"event":"read","patp":"~zod","whom":"a\\"b\\\\c"}'
    ::
      :-  'body escapes control characters'
      =('"a\\nb\\u0001c\\td\\re\\u001b"' (qt 'a\0ab\01c\09d\0de\1b'))
    ::
      :-  'a call id with a line feed still makes JSON'
      =/  out  (body zod [%ring ~nec 'x\0ay'])
      ?&  =('{"event":"ring","patp":"~zod","from":"~nec","id":"x\\ny"}' out)
          ?=(^ (de:json:html out))
      ==
    ::
      :-  'the drop guard'
      =/  sent  (sham target.up)
      ?&  (gone up sent 410)
          (gone up sent 404)
          !(gone up (sham [%unifiedpush 'https://elsewhere.example']) 410)
          !(gone up sent 401)
          !(gone up sent 500)
          (gone gw (sham target.gw) 401)
      ==
    ::
      :-  'gateway voip carries the ring body'
      .=  (gateway-body zod 'h' 's' ~ ~ [%ring ~nec 'abc'])
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"voip","payload":'
          ring-body
          '}'
      ==
    ::
      :-  'gateway alert'
      .=  %:  gateway-body  zod  'h'  's'  ~  ~
            [%message '~nec' '~nec/1' ~ `'~nec' ~ ~ `'hi']
          ==
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"~nec","postId":"~nec/1","title":"~nec","body":"hi",'
          '"author":"~nec"}'
      ==
    ::
      :-  'gateway alert with resolved title and avatar'
      .=  %:  gateway-body  zod  'h'  's'  ~  ~
            [%message '~nec' '~nec/1' ~ `'~nec' `'Jackson' `'https://cdn.example/a.jpg' `'hi']
          ==
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"~nec","postId":"~nec/1","title":"Jackson","body":"hi",'
          '"author":"~nec","avatar":"https://cdn.example/a.jpg"}'
      ==
    ::
      :-  'gateway alert defaults and parent'
      .=  %:  gateway-body  zod  'h'  's'  ~  ~
            [%message 'chat/~nec/x' '~bus/2' `'~nec/1' ~ ~ ~ ~]
          ==
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"chat/~nec/x","postId":"~bus/2","title":"~zod",'
          '"body":"New message","parent":"~nec/1"}'
      ==
    ::
      :-  'gateway test alert'
      .=  (gateway-body zod 'h' 's' ~ ~ [%test 'n1'])
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"","postId":"","title":"Talon",'
          '"body":"Notifications from your ship are working",'
          '"nonce":"n1"}'
      ==
    ::
      :-  'gateway takes no read'
      =(~ (gateway-body zod 'h' 's' ~ ~ [%read '~nec']))
    ::
      :-  'unifiedpush read: normal, a day'
      .=  (request zod up ~ [%read 'x'])
      :-  ~
      :^  %'POST'  'https://ntfy.example/up1'
        :~  ['content-type' 'application/json']
            ['ttl' '86400']
            ['urgency' 'normal']
        ==
      (oc '{"event":"read","patp":"~zod","whom":"x"}')
    ::
      :-  'unifiedpush read only with the read cap'
      =(~ (request zod up-old ~ [%read 'x']))
    ::
      :-  'unifiedpush ring: urgent, a minute'
      .=  (request zod up-old ~ [%ring ~nec 'abc'])
      :-  ~
      :^  %'POST'  'https://ntfy.example/up1'
        :~  ['content-type' 'application/json']
            ['ttl' '60']
            ['urgency' 'high']
        ==
      (oc ring-body)
    ::
      :-  'gateway ring goes to /gateway/push'
      .=  (request zod gw ~ [%ring ~nec 'abc'])
      :-  ~
      :^  %'POST'  'https://relay.example/gateway/push'
        ~[['content-type' 'application/json']]
      (oc (need (gateway-body zod 'h' 's' ~ ~ [%ring ~nec 'abc'])))
    ::
      :-  'gateway url without a slash'
      =('https://r.example/gateway/push' (gateway-url 'https://r.example'))
    ::
      :-  'gateway takes no read request'
      =(~ (request zod gw ~ [%read 'x']))
    ::
      :-  'dead answers'
      ?&  (dead [%unifiedpush 'x'] 404)
          (dead [%unifiedpush 'x'] 410)
          !(dead [%unifiedpush 'x'] 401)
          !(dead [%unifiedpush 'x'] 500)
          (dead [%ios-gateway 'x' 'h' 's'] 401)
          !(dead [%ios-gateway 'x' 'h' 's'] 409)
      ==
    ::
      :-  'valid devices'
      ?&  (valid-device up)
          (valid-device gw)
          !(valid-device [[%unifiedpush 'not a url'] ~])
          !(valid-device [[%ios-gateway 'https://r.example' '' 's'] ~])
          !(valid-device [[%ios-gateway 'https://r.example' 'h' ''] ~])
      ==
    ::
      :-  'policy: none silences everything'
      ?&  !(allows '~zod' `'none' %.y %.n)
          !(allows 'chat/~zod/x' `'none' %.y %.n)
          !(allows 'chat/~zod/x' `'none' %.y %.y)
      ==
    ::
      :-  'policy: mentions only for channels, DMs always'
      ?&  !(allows 'chat/~zod/x' `'mentions' %.n %.n)
          (allows 'chat/~zod/x' `'mentions' %.y %.n)
          (allows '~zod' `'mentions' %.n %.n)
          (allows '0v1.abc' `'mentions' %.n %.n)
      ==
    ::
      :-  'policy: a notified reply passes mentions'
      ?&  (allows 'chat/~zod/x' `'mentions' %.n %.y)
          (allows 'chat/~zod/x' ~ %.n %.y)
      ==
    ::
      :-  'policy: unset is mentions, as Talon shows it'
      ?&  !(allows 'chat/~zod/x' ~ %.n %.n)
          !(allows 'heap/~zod/x' ~ %.n %.n)
          (allows 'chat/~zod/x' ~ %.y %.n)
          (allows '~zod' ~ %.n %.n)
          (allows '0v1.abc' ~ %.n %.n)
          (allows 'chat/~zod/x' `'all' %.n %.n)
      ==
    ::
      :-  'level from settings'
      =/  s  (j '{"desk":{"notify-prefs":{"chat/~nec/x":{"level":"mentions"}}}}')
      ?&  =(`'mentions' (level-of s 'chat/~nec/x'))
          =(~ (level-of s '~nec'))
      ==
    ::
      :-  'a channel without its own level takes its group'
      =/  s
        %-  j
        %+  rap  3
        :~  '{"desk":{"notify-prefs":{'
            '"group/~nec/g":"{\\"level\\":\\"none\\"}",'
            '"chat/~nec/y":"{\\"level\\":\\"all\\"}"}}}'
        ==
      ?&  =(`['none' %.y] (chat-level s 'chat/~nec/x' `'~nec/g'))
          =(`['all' %.n] (chat-level s 'chat/~nec/y' `'~nec/g'))
          =(~ (chat-level s 'chat/~nec/z' `'~nec/h'))
          =(~ (chat-level s '~nec' ~))
      ==
    ::
      :-  'level from settings, as Talon stores it on a live ship'
      =/  s
        %-  j
        %+  rap  3
        :~  '{"desk":{"notify-prefs":{'
            '"chat/~darduc-mitfen/chat":"{\\"level\\":\\"mentions\\"}",'
            '"~martyr-sanryg":"{\\"level\\":\\"all\\"}",'
            '"~bus":"not json"}}}'
        ==
      ?&  =(`'mentions' (level-of s 'chat/~darduc-mitfen/chat'))
          =(`'all' (level-of s '~martyr-sanryg'))
          =(~ (level-of s '~bus'))
          =(~ (level-of s '~nec'))
      ==
    ::
      :-  'reach from settings, as Talon stores it'
      =/  s
        %-  j
        %+  rap  3
        :~  '{"desk":{"ui-prefs":{"reach":"{\\"whoCanMessage\\":\\"Added\\",'
            '\\"favourites\\":[\\"~nec\\"],\\"quiet\\":{\\"on\\":true,'
            '\\"fromMin\\":1320,\\"toMin\\":420,\\"zone\\":\\"America/New_York\\",'
            '\\"offsetMin\\":-300}}"}}}'
        ==
      =/  r  (reach-of s)
      ?&  =(r `[%.y (silt ~['~nec']) `[1.320 420 %.n 300]])
          =(~ (reach-of (j '{"desk":{"ui-prefs":{}}}')))
          =(~ (reach-of (j '{"desk":{"ui-prefs":{"reach":"not json"}}}')))
      ==
    ::
      :-  'reach with quiet hours off, or no offset, holds nothing'
      =/  off  (reach-of (j '{"ui-prefs":{"reach":{"whoCanMessage":"Anyone","favourites":[],"quiet":{"on":false,"fromMin":1320,"toMin":420,"offsetMin":0}}}}'))
      =/  old  (reach-of (j '{"ui-prefs":{"reach":{"quiet":{"on":true,"fromMin":1320,"toMin":420,"zone":"America/New_York"}}}}'))
      =/  far  (reach-of (j '{"ui-prefs":{"reach":{"quiet":{"on":true,"fromMin":1320,"toMin":420,"offsetMin":1440}}}}'))
      ?&  =(off `[%.n ~ ~])
          =(old `[%.n ~ ~])
          =(far `[%.n ~ ~])
          !(quiet-at off ~2026.11.10..04.30.00)
          !(quiet-at ~ ~2026.11.10..04.30.00)
      ==
    ::
      :-  'quiet hours on the owner clock, over midnight and not'
      ::  22:00 to 07:00, five hours west of UTC
      =/  r=(unit reach)  `[%.n (silt ~['~nec']) `[1.320 420 %.n 300]]
      ::  09:00 to 17:00, an hour east
      =/  d=(unit reach)  `[%.n ~ `[540 1.020 %.y 60]]
      ?&  (quiet-at r ~2026.11.10..04.30.00)
          (quiet-at r ~2026.11.10..03.00.00)
          !(quiet-at r ~2026.11.10..02.59.00)
          (quiet-at r ~2026.11.10..11.59.00)
          !(quiet-at r ~2026.11.10..12.00.00)
          !(quiet-at r ~2026.11.9..17.00.00)
          (quiet-at d ~2026.11.10..08.00.00)
          !(quiet-at d ~2026.11.10..07.59.00)
          !(quiet-at d ~2026.11.10..16.00.00)
          (quiet-at d ~2026.11.10..15.59.00)
          !(quiet-at `[%.n ~ `[600 600 %.y 0]] ~2026.11.10..10.00.00)
      ==
    ::
      :-  'in quiet hours only a favourite is pushed'
      =/  r=(unit reach)  `[%.n (silt ~['~nec']) `[1.320 420 %.n 300]]
      =/  night  ~2026.11.10..04.30.00
      ?&  (quiet-holds r `'~bus' night)
          !(quiet-holds r `'~nec' night)
          (quiet-holds r ~ night)
          !(quiet-holds r `'~bus' ~2026.11.9..17.00.00)
          !(quiet-holds ~ `'~bus' night)
      ==
    ::
      :-  'a DM request is a post for its ship, dated by the fact'
      ::  as %activity said it between two ships, 2026-11-09
      =/  f
        %-  j
        %+  rap  3
        :~  '{"add":{"source":{"dm":{"ship":"~lyx"}},"event":{"dm-invite":'
            '{"ship":"~lyx"},"notified":true},"source-key":"ship/~lyx",'
            '"time":1794263483429}}'
        ==
      =/  p  (add-invite f t0)
      =/  at  (add ~1970.1.1 (div (mul 1.794.263.483.429 ~s1) 1.000))
      ?&  ?=(^ p)
          =('~lyx' whom.u.p)
          =((rap 3 ~['~lyx/' (scot %ud at)]) id.u.p)
          =(`at time.u.p)
          =(`at (post-at u.p))
          =(`'~lyx' (author id.u.p))
          =(~ parent.u.p)
          =(~ (add-invite dm-post t0))
          =(~ (add-post f))
          ::  not notified, or no ship: no request
          =(~ (add-invite (j '{"add":{"event":{"dm-invite":{"ship":"~lyx"},"notified":false}}}') t0))
          =(~ (add-invite (j '{"add":{"event":{"dm-invite":{},"notified":true}}}') t0))
          ::  no time: dated now
          =/  q  (add-invite (j '{"add":{"event":{"dm-invite":{"ship":"~lyx"},"notified":true}}}') t0)
          &(?=(^ q) =(`t0 time.u.q))
      ==
    ::
      :-  'a request notifies anyone, or with only added people a favourite'
      ?&  (request-allowed ~ '~bus')
          (request-allowed `[%.n ~ ~] '~bus')
          !(request-allowed `[%.y (silt ~['~nec']) ~] '~bus')
          (request-allowed `[%.y (silt ~['~nec']) ~] '~nec')
      ==
    ::
      :-  'dm-post notifies'
      =/  p  (add-post dm-post)
      ?&  ?=(^ p)
          =('~nec' whom.u.p)
          =('~nec/170.1' id.u.p)
          =(~ parent.u.p)
          !mention.u.p
          =(`'hey ~bus now' (preview (need content.u.p)))
          =(~ group.u.p)
      ==
    ::
      :-  'a club DM is its club'
      =(`'0v1.abc' (bind (add-post club-post) |=(p=post whom.p)))
    ::
      :-  'a channel post, mentioning us'
      =/  p  (add-post chan-post)
      ?&  ?=(^ p)
          =('chat/~nec/x' whom.u.p)
          =('~bus/170.2' id.u.p)
          mention.u.p
          =(`'[image]' (preview (need content.u.p)))
          =(`'~nec/g' group.u.p)
      ==
    ::
      :-  'a thread reply is its channel, with its parent'
      =/  p  (add-post chan-reply)
      ?&  ?=(^ p)
          =('chat/~nec/x' whom.u.p)
          =('~bus/170.3' id.u.p)
          =(`'~nec/170.1' parent.u.p)
          =(`'~nec/g' group.u.p)
      ==
    ::
      :-  'a club thread reply is its club'
      =/  p  (add-post club-reply)
      ?&  ?=(^ p)
          =('0v1.abc' whom.u.p)
          =(`'~nec/170.1' parent.u.p)
      ==
    ::
      :-  'a 1:1 thread reply is its DM'
      =/  p
        %-  add-post
        %-  j
        %+  rap  3
        :~  '{"add":{"source":{"dm-thread":{"key":{"id":"~nec/170.1",'
            '"time":"170.1"},"whom":{"ship":"~nec"}}},"event":{"notified":true,'
            '"child":true,"dm-reply":{"key":{"id":"~nec/170.6","time":"170.6"},'
            '"parent":{"id":"~nec/170.1","time":"170.1"},"whom":{"ship":"~nec"},'
            '"content":[],"mention":false}}}}'
        ==
      ?&  ?=(^ p)
          =('~nec' whom.u.p)
          =(`'~nec/170.1' parent.u.p)
      ==
    ::
      :-  'not notified, or not a post: nothing'
      ?&  =(~ (add-post quiet-post))
          =(~ (add-post invite))
          =(~ (add-post (read '{"dm":{"ship":"~bus"}}' '0')))
      ==
    ::
      :-  'read to the end'
      ?&  =(`'~bus' (read-whom (read '{"dm":{"ship":"~bus"}}' '0')))
          =(`'0v1.abc' (read-whom (read '{"dm":{"club":"0v1.abc"}}' '0')))
          =(`'chat/~nec/x' (read-whom (read '{"channel":{"nest":"chat/~nec/x","group":"~nec/g"}}' '0')))
      ==
    ::
      :-  'not read: unread left, a thread, an add'
      ?&  =(~ (read-whom (read '{"dm":{"ship":"~bus"}}' '2')))
          .=  ~
          %-  read-whom
          %-  j
          %+  rap  3
          :~  '{"read":{"source":{"dm":{"ship":"~bus"}},"activity":'
              '{"recency":1,"count":0,"notify-count":1,"notify":true,'
              '"unread":null,"children":[]}}}'
          ==
          =(~ (read-whom (read '{"thread":{"channel":"chat/~nec/x","group":"~nec/g"}}' '0')))
          =(~ (read-whom dm-post))
      ==
    ::
      :-  'preview: empty is nothing'
      =(~ (preview (j '[]')))
    ::
      :-  'preview: whitespace folds'
      =(`'a b' (preview (j '["  a \\n\\n b  "]')))
    ::
      :-  'preview: other control characters go'
      =(`'a[31mred!' (preview [%a [%s 'a\1b[31mred\00!'] ~]))
    ::
      :-  'preview: bytes that are not UTF-8 cost only the preview'
      =(~ (preview [%a [%s (cat 3 'ok ' 0xff)] ~]))
    ::
      :-  'preview: sect, link, cite'
      .=  `'@all @admin c [quote]'
      %-  preview
      %-  j
      '[{"sect":null}," ",{"sect":"admin"}," ",{"link":{"href":"h","content":"c"}}," ",{"cite":{}}]'
    ::
      :-  'preview: cut at 140 with an ellipsis'
      .=  `(crip (weld (reap 139 'a') ell))
      (preview [%a [%s (crip (reap 200 'a'))] ~])
    ::
      :-  'preview: cut by character, not byte'
      .=  `(crip (tufa (snoc (reap 139 `@c`0xe9) `@c`0x2026)))
      (preview [%a [%s (crip (tufa (reap 150 `@c`0xe9)))] ~])
    ::
      :-  'author'
      ?&  =(`'~nec' (author '~nec/170.1'))
          =(`'~nec' (author '~nec'))
          =(~ (author '170.1'))
      ==
    ::
      :-  'post time, dotted or not'
      ?&  =(`t0 (post-time da-id))
          =(`t0 (post-time undotted))
          =(~ (post-time '~nec/'))
      ==
    ::
      :-  'fresh for five minutes'
      ?&  (fresh `t0 (add t0 ~m4))
          !(fresh `t0 (add t0 ~m6))
          (fresh `t0 (sub t0 ~s1))
          (fresh ~ t0)
      ==
    ::
      :-  'freshness reads key.time, not just the id'
      =/  p  (need (add-post timeless-id-post))
      ?&  =(`t0 time.p)
          =(~ (post-time id.p))
          =(`t0 (post-at p))
          (fresh (post-at p) (add t0 ~m4))
          !(fresh (post-at p) (add t0 ~m6))
      ==
    ::
      :-  'seen prunes to the window'
      .=  (sy '~a/1' ~)
      %~  key  by
      (prune-seen (my ~[['~a/1' (sub t0 ~m1)] ['~a/2' (sub t0 ~m6)]]) t0)
    ::
      :-  'rung: a hangup cancels a fresh ring only'
      ?&  =([p1 ~] (settle r1 'a' %.n (add t0 ~s30)))
          =([~ ~] (settle r1 'a' %.n (add t0 ~s90)))
          =([~ r1] (settle r1 'b' %.n t0))
      ==
    ::
      :-  'rung: an answer keeps the call for its hangup'
      ?&  =(p1 took)
          =(`[(add t0 ~s10) %.y p1] (~(get by r2) 'a'))
          =([p1 ~] (settle r2 'a' %.n (add t0 ~h1)))
      ==
    ::
      :-  'rung: a new ring prunes the old'
      =(~[%b] ~(tap in ~(key by (rang r1 'b' (add t0 ~m2) p1))))
    ::
      :-  'json: push-register unifiedpush'
      .=  %-  action-from-json:trunk-json
          %-  j
          '''
          {"push-register":{"id":"d1","platform":"unifiedpush",
          "endpoint":"https://n.example/u","caps":["read"]}}
          '''
      `action:trunk`[%push-register 'd1' [%unifiedpush 'https://n.example/u'] (sy 'read' ~)]
    ::
      :-  'json: push-register ios-gateway'
      .=  %-  action-from-json:trunk-json
          %-  j
          '''
          {"push-register":{"id":"d2","platform":"ios-gateway",
          "gateway":"https://g.example","handle":"h","secret":"s",
          "caps":[]}}
          '''
      `action:trunk`[%push-register 'd2' [%ios-gateway 'https://g.example' 'h' 's'] ~]
    ::
      :-  'json: push-unregister and push-test'
      ?&  .=  `action:trunk`[%push-unregister 'd1']
              (action-from-json:trunk-json (j '{"push-unregister":"d1"}'))
          .=  `action:trunk`[%push-test 'd1' 'n']
              (action-from-json:trunk-json (j '{"push-test":{"id":"d1","nonce":"n"}}'))
      ==
    ::
      :-  'json: an unknown platform is refused'
      =/  bad
        '{"push-register":{"id":"d1","platform":"fcm","caps":[]}}'
      =/  r  (mule |.((action-from-json:trunk-json (j bad))))
      ?=(%| -.r)
    ::
      :-  'json: push-kinds'
      .=  `action:trunk`[%push-kinds [%.n %.y %mentions %.y %.n %.y %.n]]
      %-  action-from-json:trunk-json
      %-  j
      %+  rap  3
      :~  '{"push-kinds":{"dm":false,"club":true,"channel":"mentions",'
          '"replies":true,"calls":false,"reads":true,"notices":false}}'
      ==
    ::
      :-  'switches: all on lets every kind through'
      ?&  (wants all-kinds (need (add-post dm-post)))
          (wants all-kinds (need (add-post club-post)))
          (wants all-kinds (need (add-post chan-post)))
          (wants all-kinds (need (add-post chan-reply)))
          (wants all-kinds (need (add-post club-reply)))
      ==
    ::
      :-  'switches: each one stops its own kind'
      =/  k  all-kinds
      =/  dm  (need (add-post dm-post))
      =/  club  (need (add-post club-post))
      =/  reply  (need (add-post chan-reply))
      ?&  !(wants k(dm %.n) dm)
          (wants k(dm %.n) club)
          !(wants k(club %.n) club)
          !(wants k(replies %.n) reply)
          (wants k(replies %.n) dm)
          !(wants k(channel %none) reply)
      ==
    ::
      :-  'switches: channel posts by mention'
      =/  k  all-kinds
      =/  quiet=post  ['chat/~nec/x' '~bus/1' ~ %.n ~ ~ ~]
      =/  loud=post  ['chat/~nec/x' '~bus/1' ~ %.y ~ ~ ~]
      ?&  (wants k(channel %mentions) loud)
          !(wants k(channel %mentions) quiet)
          (wants k quiet)
          !(wants k(channel %none) loud)
      ==
    ::
      :-  'the log names the kind of chat, never the chat'
      ?&  =("DM" (chat-word (need (add-post dm-post))))
          =("group DM reply" (chat-word (need (add-post club-reply))))
          =("channel reply" (chat-word (need (add-post chan-reply))))
          =("channel post" (chat-word (need (add-post chan-post))))
      ==
    ::
      :-  'the log keeps the newest 50'
      =/  l
        =|  l=(list push-note:trunk)
        =/  i=@ud  0
        |-  ^-  (list push-note:trunk)
        ?:  =(60 i)  l
        $(i +(i), l (note l (add t0 i) "line"))
      ?&  =(50 (lent l))
          =((add t0 59) at:(snag 0 l))
      ==
    ::
      :-  'a host, never its path, query or user'
      ?&  =('ntfy.example' (host-of 'https://ntfy.example/upSECRET?x=1'))
          =('h.example:8443' (host-of 'https://u:p@h.example:8443/p'))
          =('127.0.0.1:8193' (host-of 'http://127.0.0.1:8193/up/x'))
          =('relay.nisfeb.com' (host-of 'https://relay.nisfeb.com'))
      ==
    ::
      :-  'the debug report carries no secret'
      =/  devs=(map @t push-device:trunk)
        %-  my
        :~  :-  'phone'
            [[%unifiedpush 'https://ntfy.example/upPATHXYZ?t=QUERYXYZ'] (sy 'read' ~)]
            ['ipad' [[%ios-gateway 'https://relay.example/' 'HANDLEXYZ' 'SECRETXYZ'] ~]]
        ==
      =/  out=tape
        %-  trip
        %-  en:json:html
        %:  debug-json  12  0v1  t0  all-kinds  devs
          (my ['phone' [t0 `[t0 %message] `[t0 200]]] ~)
          ~[[t0 'gone' %ios-gateway '410']]
          `3
          ~
          ~[['/v4' 'live']]
          ~[['activity' %.y]]
          (note ~ t0 "DM: pushed to 2 devices")
        ==
      ?&  =(~ (find "PATHXYZ" out))
          =(~ (find "QUERYXYZ" out))
          =(~ (find "HANDLEXYZ" out))
          =(~ (find "SECRETXYZ" out))
          ?=(^ (find "ntfy.example" out))
          ?=(^ (find "relay.example" out))
          ?=(^ (find "pushed to 2 devices" out))
      ==
    ::
      :-  'the report has the status of each device and the drops'
      =/  out=tape
        %-  trip
        %-  en:json:html
        %:  debug-json  12  0v1  t0  all-kinds
          (my ['phone' [[%unifiedpush 'https://n.example/u'] ~]] ~)
          (my ['phone' [t0 `[t0 %message] `[t0 200]]] ~)
          ~[[t0 'gone' %ios-gateway '410']]
          `3
          ~
          ~
          ~
          ~
        ==
      ?&  ?=(^ (find "\"registered\"" out))
          ?=(^ (find "\"kind\":\"message\"" out))
          ?=(^ (find "\"code\":200" out))
          ?=(^ (find "\"reason\":\"410\"" out))
          ?=(^ (find "\"badge\":3" out))
      ==
    ::
      :-  'gateway clear, only for a device that takes reads'
      ?&  .=  `'{"handle":"h","secret":"s","kind":"clear","patp":"~zod","whom":"~nec"}'
              (gateway-body zod 'h' 's' (sy 'read' ~) ~ [%read '~nec'])
          =(~ (gateway-body zod 'h' 's' ~ ~ [%read '~nec']))
      ==
    ::
      :-  'gateway badge, only for a device that shows one'
      ?&  .=  `'{"handle":"h","secret":"s","kind":"badge","badge":12}'
              (gateway-body zod 'h' 's' (sy 'badge' ~) ~ [%badge 12])
          =(~ (gateway-body zod 'h' 's' ~ ~ [%badge 12]))
      ==
    ::
      :-  'an alert to a counting iPhone carries the count'
      .=  %:  gateway-body  zod  'h'  's'  (sy 'badge' ~)  `4
            [%message '~nec' '~nec/1' ~ `'~nec' ~ ~ `'hi']
          ==
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"~nec","postId":"~nec/1","title":"~nec","body":"hi",'
          '"author":"~nec","badge":4}'
      ==
    ::
      :-  'a notice, to the gateway'
      =/  open  (j '{"app":"calendar","event":"e1"}')
      .=  %:  gateway-body  zod  'h'  's'  (sy 'notice' ~)  `0
            [%notice 'calendar' '' 'cal-e1' 'Leave now' 'Meeting at 3' open]
          ==
      :-  ~
      %+  rap  3
      :~  '{"handle":"h","secret":"s","kind":"alert","patp":"~zod",'
          '"whom":"cal-e1","postId":"","title":"Leave now",'
          '"body":"Meeting at 3","event":"notice",'
          (cat 3 '"open":' (en:json:html open))
          ',"app":"calendar"}'
      ==
    ::
      :-  'a notice, to UnifiedPush: urgent, an hour, caps only'
      =/  dev=push-device:trunk  [[%unifiedpush 'https://n.example/u'] (sy 'notice' ~)]
      =/  =hint  [%notice 'calendar' '' 'cal-e1' 'Leave now' 'Meeting at 3' ~]
      ?&  .=  (request zod dev ~ hint)
              :-  ~
              :^  %'POST'  'https://n.example/u'
                :~  ['content-type' 'application/json']
                    ['ttl' '3600']
                    ['urgency' 'high']
                ==
              %-  oc
              %+  rap  3
              :~  '{"event":"notice","patp":"~zod","tag":"cal-e1",'
                  '"title":"Leave now","body":"Meeting at 3","open":null,'
                  '"app":"calendar"}'
              ==
          =(~ (request zod up ~ hint))
          =(~ (request zod gw ~ hint))
      ==
    ::
      :-  'a notice names the agent it came through, if not the app'
      =/  via  (body zod [%notice 'calendar' 'grubbery' 'c' 't' 'b' ~])
      =/  same  (body zod [%notice 'calendar' 'calendar' 'c' 't' 'b' ~])
      =/  old  (body zod [%notice '' '' 'c' 't' 'b' ~])
      ?&  ?=(^ (find "\"app\":\"calendar\",\"via\":\"grubbery\"}" (trip via)))
          ?=(^ (find "\"app\":\"calendar\"}" (trip same)))
          ?=(~ (find "via" (trip same)))
          ?=(~ (find "\"app\"" (trip old)))
      ==
    ::
      :-  'no badge to UnifiedPush'
      =(~ (request zod up ~ [%badge 1]))
    ::
      :-  'what goes again, and on what answer'
      ?&  (retryable [%message '~nec' '~nec/1' ~ ~ ~ ~ ~])
          (retryable [%read '~nec'])
          (retryable [%badge 1])
          (retryable [%notice 'a' 'a' 't' 't' 'b' ~])
          !(retryable [%ring ~nec 'c'])
          !(retryable [%ring-cancel 'c' 'hangup'])
          !(retryable [%test 'n'])
          (retry-code 500)
          (retry-code 503)
          (retry-code 429)
          (retry-code 0)
          !(retry-code 404)
          !(retry-code 410)
          !(retry-code 401)
          !(retry-code 409)
          =(~s30 (retry-after 0))
          =(~m5 (retry-after 1))
      ==
    ::
      :-  'json: push-notice, with and without open'
      ?&  .=  `action:trunk`[%push-notice 't' 'ti' 'b' (j '{"a":1}')]
              %-  action-from-json:trunk-json
              (j '{"push-notice":{"tag":"t","title":"ti","body":"b","open":{"a":1}}}')
          .=  `action:trunk`[%push-notice 't' 'ti' 'b' ~]
              %-  action-from-json:trunk-json
              (j '{"push-notice":{"tag":"t","title":"ti","body":"b"}}')
      ==
    ::
      :-  'who sent a notice'
      ?&  =(['calendar' 'calendar' %calendar] (sender-of /gall/calendar ~))
          =(['calendar' 'calendar' %calendar] (sender-of /gall/calendar `'calendar'))
          =(['grubbery/calendar' 'calendar' %grubbery] (sender-of /gall/grubbery `'calendar'))
          =(['grubbery' 'grubbery' %grubbery] (sender-of /gall/grubbery ~))
          =(['eyre' 'eyre' %eyre] (sender-of /eyre ~))
          =(['unknown' 'unknown' %unknown] (sender-of / ~))
      ==
    ::
      :-  'an app name a phone can show'
      ?&  (valid-app 'calendar')
          (valid-app 'Orrery 2')
          !(valid-app '')
          !(valid-app 'bad\0aname')
          !(valid-app (crip (reap 41 'a')))
      ==
    ::
      :-  'an app gets a fresh hour once the last one is over'
      =/  x=sender  ['cal' %calendar %.y t0 ~ [t0 30] 30 0 ~ 0 ~ 30]
      ?&  =(30 n.hour:(roll-hour x (add t0 ~m59)))
          =(0 n.hour:(roll-hour x (add t0 ~h1)))
          =((add t0 ~h1) start.hour:(roll-hour x (add t0 ~h1)))
      ==
    ::
      :-  'the report lists the apps that sent alerts'
      =/  out=tape
        %-  trip
        %-  en:json:html
        %:  debug-json  12  0v1  t0  all-kinds  ~  ~  ~  ~
          (my ['grubbery/calendar' ['calendar' %grubbery %.n t0 `t0 [t0 4] 9 2 ~ 0 ~ 120]] ~)
          ~  ~  ~
        ==
      ?&  ?=(^ (find "\"senders\"" out))
          ?=(^ (find "\"id\":\"grubbery/calendar\"" out))
          ?=(^ (find "\"agent\":\"grubbery\"" out))
          ?=(^ (find "\"allowed\":false" out))
          ?=(^ (find "\"hour\":4" out))
          ?=(^ (find "\"held\":2" out))
          ?=(^ (find "\"cap\":120" out))
      ==
    ::
      :-  'json: push-notice-as and push-app'
      ?&  .=  `action:trunk`[%push-notice-as 'calendar' 't' 'ti' 'b' ~]
              %-  action-from-json:trunk-json
              (j '{"push-notice-as":{"app":"calendar","tag":"t","title":"ti","body":"b"}}')
          .=  `action:trunk`[%push-app 'grubbery/calendar' %.n 0]
              %-  action-from-json:trunk-json
              (j '{"push-app":{"id":"grubbery/calendar","allow":false,"cap":0}}')
      ==
    ::
      :-  'one notice that waited goes as itself'
      =/  one  ['cal-1' 'Leave now' 'Meeting at 3' ~]
      =(one (batch 'calendar' 'calendar' 1 ~[one]))
    ::
      :-  'several that waited go as one summary'
      =/  b
        %:  batch  'grubbery/calendar'  'calendar'  3
          :~  ['cal-1' 'First' 'a' ~]
              ['cal-2' 'Second' 'b' ~]
              ['cal-3' 'Third' 'c' ~]
          ==
        ==
      ?&  =('batch-grubbery/calendar' tag.b)
          =('3 alerts from calendar' title.b)
          =('First\0aSecond\0aThird' body.b)
          =(~ open.b)
      ==
    ::
      :-  'a long burst shows five titles and counts the rest'
      =/  items=(list [tag=@t title=@t body=@t open=json])
        (turn (gulf 1 8) |=(n=@ud [(scot %ud n) (scot %ud n) '' ~]))
      =/  b  (batch 'orrery' 'orrery' 12 items)
      ?&  =('12 alerts from orrery' title.b)
          =('1\0a2\0a3\0a4\0a5\0aand 7 more' body.b)
      ==
    ::
      :-  'a summary cuts long titles and leaves out ones not UTF-8'
      =/  long  (crip (reap 200 'a'))
      =/  b
        %:  batch  'x'  'x'  3
          :~  ['1' long '' ~]
              ['2' `@t`0xff '' ~]
              ['3' 'short\0a  line' '' ~]
          ==
        ==
      =/  first  (crip (scag 79 (trip long)))
      =(body.b (rap 3 ~[first '…' '\0ashort line\0aand 1 more']))
    ::
      :-  'a new sender fits, up to its names and the list'
      =/  x=sender  ['n' %grubbery %.y t0 ~ [t0 0] 0 0 ~ 0 ~ default-cap]
      =/  some=(map @t sender)
        (malt (turn (gulf 1 names-cap) |=(n=@ud [(scot %ud n) x])))
      =/  full=(map @t sender)
        %-  malt
        %+  turn  (gulf 1 senders-cap)
        |=  n=@ud
        :-  (scot %ud n)
        x(agent `@tas`(cat 3 'a' (scot %ud n)), first (add t0 (mul n ~s1)), allowed !=(n 1))
      ?&  ?=(^ (admit ~ 'calendar' %calendar))
          ?=(^ (admit some '1' %grubbery))
          ?=(~ (admit some 'grubbery/new' %grubbery))
          ?=(^ (admit some 'other' %other))
          =/  got  (admit full 'new' %new)
          ?&  ?=(^ got)
              (~(has by u.got) '1')
              !(~(has by u.got) '2')
              (~(has by u.got) '3')
          ==
          =/  busy  (~(run by full) |=(y=sender y(cap 5)))
          ?=(~ (admit busy 'new' %new))
      ==
    ::
      :-  'contact-profile reads v1 card, book overlay and v0 flat'
      =/  v1
        %-  j
        '{"nickname":{"type":"text","value":"Jackson"},"avatar":{"type":"look","value":"https://img.example/1.jpg"}}'
      =/  page
        %-  j
        '[{"nickname":{"type":"text","value":"Old"},"avatar":{"type":"look","value":"https://img.example/old.jpg"}},{"nickname":{"type":"text","value":"Pet"}}]'
      =/  bad-av
        %-  j
        '{"nickname":{"type":"text","value":"Alice"},"avatar":{"type":"look","value":"http://insecure.example/a.png"}}'
      =/  v0  (j '{"nickname":"Bob","avatar":"https://img.example/bob.png"}')
      ?&  =([`'Jackson' `'https://img.example/1.jpg'] (contact-profile v1))
          =([`'Pet' `'https://img.example/old.jpg'] (contact-profile page))
          =([`'Alice' ~] (contact-profile bad-av))
          =([`'Bob' `'https://img.example/bob.png'] (contact-profile v0))
          =([~ ~] (contact-profile (j '[{},{}]')))
      ==
    ::
      :-  'always-patp-of reads talon ui-prefs'
      =/  on  (j '{"desk":{"ui-prefs":{"always-patp":"{\\"enabled\\":true}"}}}')
      =/  off  (j '{"desk":{"ui-prefs":{"always-patp":"{\\"enabled\\":false}"}}}')
      ?&  (always-patp-of on)
          !(always-patp-of off)
          !(always-patp-of (j '{"desk":{}}'))
      ==
  ==
=/  bad  (murn cases |=([n=@t o=?] ?:(o ~ `n)))
?~(bad %ok bad)
