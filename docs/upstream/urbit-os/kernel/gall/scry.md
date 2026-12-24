> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/urbit-os/kernel/gall/scry.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Gall Scry Reference

Gall scry reference - agent queries and vane-level endpoints for agent state, subscriptions, and metadata.

Gall's scry interface is mainly used to scry into the individual agents it's running. The vane itself does have its own interface, however. Both [agent scries](#agent-scries) and [vane scries](#vane-scries) are documented below.

Note that for all agent scries and most vane scries, `q.beak`, where there'd usually be a `$desk`, will be the agent name instead, like:

```
.^(some-type %gx /=agent-name-here=/some/path/noun)
```

{% hint style="warning" %}
**Important:** Vane scries are differentiated from agent scries by an extra empty (`%$`) element at the beginning of the `$spur` (the path after the `$beak`), like: `/=agent-name/$` or `/=agent-name=//some/more/fields`. Without that empty element, Gall will try route the scry to an agent instead.
{% endhint %}

## Agent scries <a href="#agent-scries" id="agent-scries"></a>

In order to hit the `+on-peek` arm of a Gall agent, you need to:

1. Put the agent in `q.beak` of the scry path (where the `$desk` usually goes), like `/=some-agent=`.
2. Make sure the beginning of the `$spur` is *not* an empty `%$` element, as that will route the scry to the [vane endpoints](#vane-scries) instead. An agent scry must be `/=some-agent=/some/path` not `/=some-agent=//some/path`.

Any `$care` can be used (dependent on what the agent accepts, of course). The most common is `%x`.

{% hint style="info" %}
Note that `%x` cares alone must include an extra `$mark` field at the end of the `$spur`. This mark field lets Gall perform any necessary mark conversions before returning your data. For plain unmarked data, you can just use the `%noun` mark. As an example, if an agent specifies an endpoint `/x/some/path` and just returns ordinary data, you'd do `.^(some-type %gx /=some-agent=/some/path/noun)`. If the endpoint returns a `%json` mark or whatever (and that's what you want), you'd put that at the end instead.
{% endhint %}

***

## Vane scries <a href="#vane-scries" id="vane-scries"></a>

Gall itself provides the special vane-level endpoints listed below. They are organized by the `$care`. In order to hit the vane-level endpoints, the beginning of the the `$spur` (e.g. the `$path` after the `$beak`) *must* be a `%$` empty element. For example:

```hoon
.^(desk %gd /=acme=/$)
.^((set [=dude:gall live=?]) %ge /=base=/$)
.^((list path) %gt /=acme=//foo)
```

Note you can use `$` to make the last element empty since it won't allow a trailing `/`. Note how in the third example, the empty element is at the *beginning* of the `$spur` and *after* the `$beak`. If you fail to include this empty element, Gall will try route the scry to an agent for handling instead.

### `%b`: blocked moves <a href="#b-blocked-moves" id="b-blocked-moves"></a>

A scry with a `%b` care will give you the moves queued for agents that have not been started yet.

#### Produces

A `(map term (qeu blocked-move))`, keyed by agent name.

#### Example

```
> .^(* %gb /=//=/$)
```

***

### `%d`: get desk of app <a href="#d-get-desk-of-app" id="d-get-desk-of-app"></a>

A scry with a `%d` care and an agent in `q.beak` will give you the desk that agent is on.

#### Produces

A `$desk`

#### Example

```
> .^(desk %gd /=acme=/$)
%base
```

***

### `%e`: running apps <a href="#e-running-apps" id="e-running-apps"></a>

A scry with an `%e` care will give you the agents on the desk given in `q.beak`.

#### Produces

A `(set [=dude live=?])`, where `live` is true if running and false if not.

#### Examples

```
> .^((set [=dude:gall live=?]) %ge /=base=/$)
{ [dude=%acme live=%.y]
  [dude=%hood live=%.y]
  [dude=%lens live=%.y]
  [dude=%dbug live=%.y]
  [dude=%azimuth live=%.y]
  [dude=%ping live=%.y]
  [dude=%dojo live=%.y]
  [dude=%eth-watcher live=%.y]
  [dude=%spider live=%.y]
  [dude=%herm live=%.y]
}
```

***

### `%f`: nonces of apps <a href="#f-nonces-of-apps" id="f-nonces-of-apps"></a>

A scry with a care of `%f` and anything in `q.beak` will produce the subscription nonces of all apps. You are unlikely to use this, it's mostly for kernel debugging.

#### Produces

A `(map dude @)` where the `@` is the nonce.

#### Examples

```
> .^((map dude:gall @) %gf /=//=/$)
[ n=[p=%treaty q=2]
    l
  [ n=[p=%metadata-hook q=1]
    l={[p=%contacts q=1] [p=%notify q=2] [p=%groups q=1] [p=%dm-hook q=1] [p=%spider q=1]}
      r
    { [p=%docket q=9]
      [p=%bait q=1]
      [p=%hood q=15]
      [p=%hark-graph-hook q=2]
      [p=%s3-store q=1]
      [p=%hark-system-hook q=1]
......(truncated for brevity)......
```

***

### `%g`: flubbed apps <a href="#g-flubbed-apps" id="g-flubbed-apps"></a>

A scry with a `%g` care will give you, per ship, the agents that have refused a `$plea` — the apps for which Gall has given Ames a `%flub`. This is one half of the Ames/Gall backpressure mechanism: a `%flub` causes the corresponding flow to halt.

#### Produces

A `(jug ship app=term)`.

#### Example

```
> .^(* %gg /=//=/$)
```

***

### `%h`: halted apps <a href="#h-halted-apps" id="h-halted-apps"></a>

A scry with an `%h` care will give you, per agent, the ships whose flows are halted because that agent is missing or suspended.

#### Produces

A `(jug app=term [ship =duct])`.

#### Example

```
> .^(* %gh /=//=/$)
```

***

### `%i`: flub ducts <a href="#i-flub-ducts" id="i-flub-ducts"></a>

A scry with an `%i` care will give you the duct Gall uses to send `%flub` notifications for each ship.

#### Produces

A `(map ship duct)`.

#### Example

```
> .^(* %gi /=//=/$)
```

***

### `%n`: get nonce of subscription <a href="#n-get-nonce-of-subscription" id="n-get-nonce-of-subscription"></a>

A scry with a care of `%n`, an agent in `q.beak` and a path of `//[ship]/[agent]/[wire]` will produce the nonce for that subscription. You are unlikely to use this, it's mostly for kernel debugging.

#### Produces

A `@`.

***

### `%t`: remote scry subpaths <a href="#t-remote-scry-subpaths" id="t-remote-scry-subpaths"></a>

A scry with a `%t` care, an agent in `q.beak` and a path of `//1/some/path` will give you the list of remote scry subpaths bound under the given path.

Note the version number `1` for scries to Gall's remote scry namespace.

See the [remote scry guide](https://docs.urbit.org/build-on-urbit/userspace/remote-scry.md) for more details.

#### Produces

A `(list path)`

#### Examples

```
> .^((list path) %gt /=acme=//1/foo)
~
```

***

### `%u`: check if installed <a href="#u-check-if-installed" id="u-check-if-installed"></a>

A scry with a `%u` care will check whether the given agent is installed and running.

#### Produces

A `?`

#### Examples

```
> .^(? %gu /=acme=/$)
%.y
```

```
> .^(? %gu /=doesnt-exist=/$)
%.n
```

***

### `%v`: get agent state <a href="#v-get-agent-state" id="v-get-agent-state"></a>

A scry with a `%v` care will return the data of an agent whether it is running or not. The agent is supplied as the `$dude` (second) position of the `$beak`.

#### Produces

A `$egg-any` (versioned passthrough to `$egg`)

#### Examples

```
> .^(egg-any:gall %gv /=dbug=/$)
[ %16
  [ %live
      control-duct
    [ i=/gall/use/hood/0wCu9kI/~zod/kiln/vats/base/jolt/dbug
      t=[i=/dill t=~[//term/1]]
    ]
    run-nonce='0w1.iS8Gu'
    sub-nonce=1
      stats
    [ change=1.213
        eny
      0v1bl.j3urf.0mnnv.lit30.svf8h.rhql4.8f2mu.ausa3.sj19t.mimp1.oeefb.1p6qt.htqts.d147f.7qi4s.nf8jh.h0ng2.bb6ao.8fgnh.vhk42.gkio4
      time=~2024.6.5..16.18.39..c0d8
    ]
    bitt=~
    boat=~
    boar=~
    code=~
    old-state=[%.n #t/[%0 passcode=u(@t)] q=[0 0]]
    beak=[p=~zod q=%base r=[%da p=~2024.6.5..16.18.39..c0d8]]
    marks=~
    sky=[%plot p=~ q=~]
    ken=~
    pen=~
    gem=~
  ]
]
```

***

### `%w`: latest revision of path <a href="#w-latest-revision-of-path" id="w-latest-revision-of-path"></a>

A scry with a `%w` care and an agent in `q.beak` will get the latest revision number of the bound remote scry path given in the `$spur`.

As with `%gt` and `%gz` scries, this requires a version number `1` after the `//`.

See the [remote scry guide](https://docs.urbit.org/build-on-urbit/userspace/remote-scry.md) for more details.

#### Produces

A `$cass:clay`, specifically the `%ud` kind.

***

### `%x`: remote scry file <a href="#x-remote-scry-file" id="x-remote-scry-file"></a>

A scry with a `%x` care and an agent in `q.beak` will get the value bound at the remote scry path given in the `$spur`. The revision of the file must be given in the `$beak` portion of the scry path. The general format is therefore:

```hoon
[%gx /[ship]/[agent]/[file revision]//[file path]
```

See the [remote scry guide](https://docs.urbit.org/build-on-urbit/userspace/remote-scry.md) for more details.

#### Produces

The type returned is the raw `$noun` from the `$page`. If the file has been tombstoned or does not exist, the scry will fail.

***

### `%y`: live agents <a href="#y-live-agents" id="y-live-agents"></a>

A scry with a `%y` care will give you every running agent and its state. Agents that are not live are excluded from the map.

#### Produces

A `(map term yoke)`.

Note this is the scry the `+vats` generator uses to gather per-desk agent status.

#### Example

```
> .^(* %gy /=//=/$)
```

***

### `%z`: hash of value at path <a href="#z-hash-of-value-at-path" id="z-hash-of-value-at-path"></a>

A scry with a `%z` care and an agent in `q.beak` will get the hash identifier of the value bound at the remote scry path given in the `$spur`.

As with `%gt` and `%gw` scries, this requires a version number `1` after the `//`.

See the [remote scry guide](https://docs.urbit.org/build-on-urbit/userspace/remote-scry.md) for more details.

#### Produces

A `@uvI`.

***


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/urbit-os/kernel/gall/scry.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
