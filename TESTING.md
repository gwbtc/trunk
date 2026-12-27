# Testing trunk on the dev platform

Trunk's Hoon is tested on its own fleet set from [hoon-development](https://github.com/nisfeb/hoon-development): a fake ship built from the dev platform, never ~ricsul-bilwyt or the older trunk ships (~hec, ~nym). AGENTS.md's "Testing" section still holds. This file is how to do it on the fleet.

| | |
|---|---|
| set | `trunk` (in hoon-development's `fleet/sets.conf`) |
| ship | `~rud`, fake, pier `~/fleet/piers/rud` |
| HTTP | http://localhost:8136 |
| dojo | `tmux attach -t fleet`, window `rud` |
| platform | grubbery and `%unix`, on the stock vere 4.6 pill, which also ships `%groups` and `%landscape`. The marc check needs nisfeb/grubbery dist/single-release b126c50 or later, whose kernel marc for `%trunk-action` types the wire 19 actions. The `compiled` snapshot was built on eed73a6 (wire 18), so refresh it first. |
| `%trunk` | installed from this worktree by `scripts/fleet-deploy.sh`, wire 22 |
| test desk | `%trunk-test`, mounted, set up for the kit |

Below, `F=~/software/personal/hoon-development/fleet/fleet` and `U=~/software/personal/hoon-development/bridge/u`. Set `FLEET_WHO` to your session's name so claims know who is asking.

```sh
export PIER=~/fleet/piers/rud URL=http://localhost:8136
```

## Reset

```sh
$F reset trunk compiled   # %trunk installed, %trunk-test set up: start every test here
$F reset trunk            # golden: the platform only, no %trunk
$F ls                     # is ~rud up?
$F up trunk               # restart from the event log (vere 4.6 sometimes segfaults)
$F down trunk             # stop it when you are done
```

Refresh `compiled` after a deploy that tests should start from: `$F snap trunk compiled` (about 15 s). For a throwaway point, `$F --fast snap trunk before-x`.

## Offline tests (no ship)

```sh
scripts/offline-tests.sh                 # 8 suites, 27 tests, about 50 s
scripts/offline-tests.sh trunk-json      # one suite
python3 scripts/hoon-test-kit/offline-test.py tests/lib/trunk-jwt.hoon test-speaker   # one arm
```

The suites in `tests/lib/` run through `vere eval` with the kit's `offline-test.py`:

| suite | covers |
|---|---|
| `trunk-push`, `trunk-guest`, `mnemonym` | `gen/test-push`, `gen/test-guest` and `gen/test-mnemonym` as one test each. A failure prints the cases the generator names. The generators stay the checks of record. |
| `trunk-jwt` | two Galène tokens (speaker and listener) pinned byte for byte. Both were checked outside Hoon with Python's `hmac`. The signature verifies and the claims decode. Also `+unix-secs`. |
| `trunk-json` | `+roster-from-json`: both schema generations, the admin rules, bad keys and values skipped, unknown shapes giving `~`. `+heard`: the updates an agent on `/events` hears, and those it never does. |
| `grubbery-marc` | `docs/grubbery-trunk-action.hoon` nests in `action:trunk` (what trunk's `!<` needs), a case trunk lacks fails that check, and each of the seven actions comes through unchanged. |
| `trunk-events` (in `tests/app/`) | who hears a call, with the whole agent and random events. See "Fuzzing the agent" below. |
| `trunk-profile` (in `tests/app/`) | the sender's name and picture on a message's alert, and state upgrades, with the whole agent and random cases. See "Fuzzing the agent" below. |

The ship run is the verdict, except for the two suites in `tests/app/`, which run only offline.

### Fuzzing the agent

`tests/app/trunk-events.hoon` drives `app/trunk.hoon` itself with a made-up bowl, through `scripts/agent-offline.sh`, which puts empty cords in place of the pages. Random runs of watches, switches, blocks, signals, room messages and HTTP actions go into the agent beside a small model written apart from it. After each event the suite checks that the agent crashed only when it should, that `/calls` got the right updates, that `/events/<agent>` got just the copies it may have, and that the list of agents and the known lines match the model. A client that opens `/calls` must get the rings still waiting and their offers, oldest first. It also checks that no SDP or ticket text reaches an agent. Not every event has a prediction for `/calls`, but the copies are checked for all of them.

The random runs have no `%groups` to read, so `test-group-roster-heard` covers a group's roster change on its own, in a mock that answers the scry.

Every choice is a hash of the seed and the step, so a failure's seed and step repeat it. To try more, change `gulf 1 24` (the seeds) in `test-fuzz-events`. Seeds over 100 only ring, settle and open `/calls`, so that a client often arrives while something rings. Write a seed over 999 with its dots (`1.001`), since a syntax or type error can make `vere eval` hang rather than answer.

`scripts/mutate-events.py` breaks the same code one fault at a time and runs the suites on each. It takes a minute or two. Use it after a change to that code. It exits 1 when any fault survives, and these four are expected to, so read the list:

- no block check in `%shut`, and none in `%on-line`. Blocking a ship drops its known lines, and a blocked ship cannot announce one, so the suite never sees both. Keep the checks: a ship that blocked someone under an older trunk can still hold such a line.
- `lth` as `lte` in `+waiting-cards`. It only matters for two rings at the same instant.
- `+may-ring` letting a blocked ship ring. Its callers that take a ring check the block first, and `%block` drops the ring that `+waiting-cards` would give.

A few faults do not build, which the runner says. Neither this suite nor `mutate-events.py` covers the push code. The next suite does.

`tests/app/trunk-profile.hoon` drives the agent the same way, with random `%activity` posts and a mock that answers for `%settings` and `%contacts`. It checks each push body against a model, that a failed push goes again unchanged, and that the agent makes no scry that could block. `test-upgrades` loads states 15 to 23 with random pushes in flight and compares the whole new state. `test-peek-once` and `test-held-peek-keeps-ask` cover the %peek-room hold, and `test-live-21` the %21 that live ships hold (see `state-21-live` in `app/trunk.hoon`). It hands the agent bare nouns, so it does not check that the types an old state is read with are the ones it was saved with. For that, install the released version on a ship and upgrade it.

## Ship tests

```sh
$F reset trunk compiled
scripts/hoon-test-kit/hoon-test.sh $PIER          # the same 18 tests on %trunk-test, about 5 s
scripts/ship-checks.sh $PIER $URL                 # 27 live checks, 28 with `marc`, about 30 s
$F reset trunk compiled                           # ship-checks leaves apps on the trunk page
```

`ship-checks.sh` checks:

- `version`: `/~/scry/trunk/version.json` answers the worktree's `+wire-version`.
- `gens`: `+trunk!test-push`, `test-guest` and `test-mnemonym`, built from the ship's own `%trunk` desk as the dojo builds them, answer `%ok`. A failure prints the generator's answer.
- `allow`: runs from a thread, which is gall's `%spider` and so "another agent". `%set-call-mode` and `%app-hosting` are refused, and the nack's trace is the allowlist's `?>` in `+on-poke`. A first `%app-room-open-as` registers `spider/probe` switched off with no room, the owner switches it on through `/apps/trunk/action`, then an open makes the room and a close removes it. Each step is read back from `/x/guests`.
- `events`: from a thread again. It may not watch `/calls` or `/events/other`, or switch itself on. The owner cannot switch it on before it asks. Its first watch of `/events/spider` lists it switched off, and it hears no ring. One watch then stays open while the owner switches it on, off and on, and must get exactly each switch and the ring, and a kick when the owner removes it. Switched on, it hears no offer, sent alone because gall can give a later ring first, and no signal with an outsized id.
- `late`: a ring and an offer come while nobody watches. A new channel of the owner's that opens `/calls` must get the ring and then the offer. After the owner declines, another new one must get nothing.
- `marc`: grubbery's trunk marc on the ship is `docs/grubbery-trunk-action.hoon`, header comment aside. Grubbery's desk holds it as `gub/mar/clay/trunk/trunk-action.hoon` and `gub/mar/clay/trunk/trunk/action.hoon`, which grubbery's ball serves as `/code/mar/clay/trunk/trunk-action.hoon` and `/code/mar/clay/trunk/trunk/action.hoon`. The check reads the ball's `/code/mar/clay/trunk/trunk-action.hoon` with hoon-development's `bridge/u`, and skips without it.

Every read is guarded by a `%cu` scry first. On vere 4.6, a `.^` that misses cancels every thread on the ship. The owner's cookie comes from the kit's `ship-cookie.sh` over `conn.sock` and is never printed.

## Deploying a change

```sh
scripts/fleet-deploy.sh $PIER $URL                # copy app lib mar sur gen desk.bill desk.docket-0 and |commit %trunk
scripts/fleet-deploy.sh $PIER $URL --test-desk    # also make %trunk-test and run the kit's setup
```

The first run on a ship does the main README's "The desk" in the ship's dojo. It mounts `%base` and `%landscape`, makes and mounts `%trunk`, copies the desk and the files it borrows, takes `sys.kelvin` from the ship's `%base`, commits, waits for the agent to land and build, installs and waits for `version.json` to answer the worktree's wire. Later runs copy the desk and commit, then wait for every `.hoon`, `.html`, `.js` and `.css` file git tracks in `app`, `lib`, `mar`, `sur` and `gen` to land in clay, compared by its sha-256 on the ship. They check that `app/trunk.hoon` builds. An agent that fails to load fails the whole commit, so it shows as a file that never lands. They run `|install` if an earlier first run stopped before it, then wait for `version.json` the same way. `|commit` does not delete a file. Remove one from the mount with `|rm`. The script refuses a pier outside `~/fleet/piers` and a URL that is not localhost.

To test an upgrade (AGENTS.md, "Test the upgrade"), check out the released commit in a scratch worktree, deploy it from there onto `golden`, give it state, then deploy this branch and check the state came through.

## Inspecting the ship

```sh
$U trunk 'our'                                         # ~rud
$U trunk kids /code/mar/clay/trunk                     # grubbery's trunk marcs
$U trunk file /code/mar/clay/trunk/trunk-action.hoon   # the marc itself
$U trunk '.^(? %gu /(scot %p our)/trunk/(scot %da now)/$)'   # is %trunk running
```

Over HTTP with the owner's cookie: `/~/scry/trunk/version.json`, `debug.json`, `guests.json`, `policy.json`, and the page at `/apps/trunk`. Check a path with `%cu` or `%gu` before any `.^` of your own.

## Not on this set

- The browser checks (`test/browser/`) need a local Galène 1.1, which this machine does not have. Build one as `test/browser/README.md` says, point `~rud` at it with `%set-sfu`, and add `http://localhost:8136` to its `allowOrigin`.
- Push end to end (DMs and channel posts between two ships, `%activity` reads, rings) needs a second ship in the set and a local HTTP listener as the device's endpoint.
- A real grubbery app calling trunk through the kernel. `grubbery-marc` and the `marc` check cover the marc, and the `allow` check covers trunk's side of the `-as` actions from another agent. A grubbery nexus that pokes `%trunk` and watches `/app/grubbery/<name>` would close the gap.
- App guest tickets need an SFU (`%set-sfu`), and the set has none.
