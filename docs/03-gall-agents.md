# Gall agents

Gall is Arvo's userspace application framework. An app is a Gall **agent**:
a door (`|_`) whose sample is a `$bowl:gall` plus the agent's state, with a
fixed set of arms Gall calls.

Full source: `docs/upstream/build-on-urbit/app-school/*` and
`docs/upstream/urbit-os/kernel/gall/*`.

## Agent shape

An agent is a **door** (`|_`) whose sample is a `bowl:gall` plus any state
legs. The minimal shape has 10 arms, all required:

```hoon
|_  =bowl:gall
::  state goes here as pinned legs, e.g.:
::  +state  state
++  on-init
  ^-  (quip card _this)
  `this
++  on-save
  ^-  vase
  !>(%1)
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  `this
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  `this
++  on-watch
  |=  =path
  ^-  (quip card _this)
  `this
++  on-leave
  |=  =path
  ^-  (quip card _this)
  `this
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  `this
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  `this
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ``+!>(`this)
++  on-fail
  |=  [=term =tang]
  ^-  (quip card _this)
  `this
--
```

- 8 of 10 arms return `(quip card _this)`: `on-init`, `on-poke`, `on-watch`,
  `on-leave`, `on-agent`, `on-arvo`, `on-fail`, and `on-load`.
- `on-save` returns a bare `vase`.
- `on-peek` returns `(unit (unit cage))`.
- Gall **virtualizes crashes**: a poke that crashes produces a nack, not a dead
  agent. The Gall wire is ack/nack: for `%poke-ack` and `%watch-ack`, a null `.p`
  is the ack. You may `!!` on genuinely impossible input.

## Core types (all in /sur of the base desk or your desk)

- `$bowl` - the agent's context: `our=ship`, `src=ship`, `dap=term`,
  `sap=path`, `wex=boat`, `sup=bitt`, `sky=(map path fans)`, `act=@ud`,
  `eny=@uvJ`, `now=@da`, `byk=beak`. Field-by-field meanings: see
  `docs/upstream/urbit-os/kernel/gall/data-types.md`.
- `$card` - `(wind note gift)`: an effect an agent emits. `wind` is `[%pass
  path note]` (send a note along a wire), `[%slip gift]` (poke another app), or
  `[%give gift]` (send a vase to another ship). Gall will not accept `%slip`
  cards emitted by agents.
- `$mark` - a term naming a data format (`%json`, `%cube`, custom).
- `$vase` - `[p=type q=*]`: a typed noun.
- `$cage` - `[mark vase]`: mark + its vase (what scries return).
- `$quip` - `(each card _this)`, i.e. `[(list card) _this]`: cards plus the agent's next state.
- `$wire` - a path-like tag tying async responses back to a request.
- `$duct` - a subscription handle.

## Lifecycle

1. `on-init` runs when the agent is installed/started.
2. Gall pokes `%$`-style requests: `on-poke` with `[=mark =vase]`.
3. `on-watch` when something subscribes to a path; `on-leave` when it drops.
4. `on-agent` for sign (subscribed-agent) events.
5. `on-arvo` for vane gifts.
6. `on-peek` answers scries.
7. `on-save`/`on-load` persist state across updates: save a versioned vase in
   `on-save`, decode and migrate in `on-load`. Version your state type in
   `/sur` and branch on the version in `on-load`.

## State as a door payload

The agent's state is pinned legs inside the door, changed with `^_`/`%=`:

```hoon
|_  [=bowl:gall count=@ud]
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?>  ?=(%ping mark)
  ^_  this(count +(count))
--
```

`^_  this(...)` is the standard "produce next state" idiom.

## Building and testing an agent

```hoon
# dojo, on a dev ship:
> |new-desk %mydesk        # create the desk
> |mount %mydesk           # mount it so files can be added
> |commit %mydesk          # register files synced into the desk
> =agent -build-file %/app/hello/hoon
> (help agent)
```

The dojo does not run fas runes; `-build-file` builds the file so its imports
(`/-`, `/+`) resolve. To poke a running agent, use `%hoon` pokes or the
`|hello`-style CLI once installed; see app-school pages 6 (pokes), 8
(subscriptions), 10 (scries).

## Desk layout

```
app/<name>/hoon    the agent (Gall door)
sur/<name>/hoon    state and data types (/sur molds)
mar/<name>/hoon    mark conversions (e.g. %json <-> your types)
lib/<name>.hoon    helper libraries
lib/<name>/hoon    multi-file libraries
gen/<name>/hoon    generators (CLI)
mar/<name>.hoon    (flat mark files)
```

## JSON / marks

- `enjs`/`dejs` style converters: `+enjs` encodes Hoon -> JSON cord, `+dejs`
  decodes with crash-on-bad; unit-returning variants exist (see
  `docs/upstream/hoon/zuse/2d_6.md`, `2d_7.md`).
- A `/mar` file converts between a mark and its Hoon type: `+grow` converts *from*
  the mark to another; `+grab` converts *to* the mark from another
  (app-school-full-stack/4-marks.md).
- Web frontends talk to agents through Eyre channels; the JS side uses
  `@urbit/http-api`.

## Publishing

A Landscape app needs: a docket file (`desk.docket-0`) describing the tile
(`%title`, `%color`, `%base`/`%url`), a glob of static assets, and `sys.kelvin`
version bumps. Install/distribution flows through Treaty and Ames.
Details: `docs/upstream/build-on-urbit/userspace/dist/*`.
