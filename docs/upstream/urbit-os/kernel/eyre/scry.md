> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/urbit-os/kernel/eyre/scry.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Eyre Scry Reference

Eyre scry reference - web server queries for connections, bindings, authentication, and HTTP server state.

Here are all of Eyre's scry endpoints. There's not too many and they mostly deal with either CORS settings or aspects of the state of connections.

The first few have a `$care` of `x` and are a scry like `.^([type] %ex /=//=/[some-path])` (note the empty `$desk`). The rest have no `$care` and the tag replaces the `$desk` like `.^([type] %e /=[something]=)`.

All examples are run from the dojo.

## `/cors` <a href="#cors" id="cors"></a>

An `x` scry with a `$path` of `/cors` will return Eyre's CORS origin registry. The type returned is a [`$cors-registry`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#cors-registry) which contains the `+set`s of approved, rejected and requested origins.

#### Example <a href="#example-1" id="example-1"></a>

```
> .^(cors-registry:eyre %ex /=//=/cors)
[ requests={~~http~3a.~2f.~2f.baz~.example}
  approved={~~http~3a.~2f.~2f.foo~.example}
  rejected={~~http~3a.~2f.~2f.bar~.example}
]
```

***

## `/cors/requests` <a href="#corsrequests" id="corsrequests"></a>

An `x` scry with a `$path` of `/cors/requests` will return the `+set` of pending origin requests. These are origins that were in an `Origin: ...` HTTP header but weren't in the existing approved or rejected sets. The type returned is a `(set origin:eyre)`.

#### Example <a href="#example-2" id="example-2"></a>

```
> .^(requests=(set origin:eyre) %ex /=//=/cors/requests)
requests={~~http~3a.~2f.~2f.baz~.example}
```

***

## `/cors/approved` <a href="#corsapproved" id="corsapproved"></a>

An `x` scry with a `$path` of `/cors/approved` will return the `+set` of approved CORS origins. The type returned is a `(set origin:eyre)`.

#### Example <a href="#example-3" id="example-3"></a>

```
> .^(approved=(set origin:eyre) %ex /=//=/cors/approved)
approved={~~http~3a.~2f.~2f.foo~.example}
```

***

## `/cors/approved/[origin]` <a href="#corsapprovedorigin" id="corsapprovedorigin"></a>

An `x` scry whose `$path` is `/cors/approved/[origin]` tests whether the given origin URL is in the `approved` set of the CORS registry. The type returned is a simple `?`.

The origin URL is a `@t`, but since `@t` may not be valid in a path, it must be encoded in a `@ta` using `+scot` like `(scot %t 'foo')` rather than just `'foo'`.

#### Examples <a href="#examples-1" id="examples-1"></a>

```
> .^(? %ex /=//=/cors/approved/(scot %t 'http://foo.example'))
%.y
```

```
> .^(? %ex /=//=/cors/approved/(scot %t 'http://bar.example'))
%.n
```

***

## `/cors/rejected` <a href="#corsrejected" id="corsrejected"></a>

An `x` scry with a `$path` of `/cors/rejected` will return the `+set` of rejected CORS origins. The type returned is a `(set origin:eyre)`.

#### Example <a href="#example-4" id="example-4"></a>

```
> .^(rejected=(set origin:eyre) %ex /=//=/cors/rejected)
rejected={~~http~3a.~2f.~2f.bar~.example}
```

***

## `/cors/rejected/[origin]` <a href="#corsrejectedorigin" id="corsrejectedorigin"></a>

An `x` scry whose `$path` is `/cors/rejected/[origin]` tests whether the given origin URL is in the `rejected` set of the CORS registry. The type returned is a simple `?`.

The origin URL must be a cord-encoded `@t` rather than just the plain `@t`, so you'll have to do something like `(scot %t 'foo')` rather than just `'foo'`.

#### Examples <a href="#examples-2" id="examples-2"></a>

```
> .^(? %ex /=//=/cors/rejected/(scot %t 'http://bar.example'))
%.y
```

```
> .^(? %ex /=//=/cors/rejected/(scot %t 'http://foo.example'))
%.n
```

***

## `/authenticated/cookie` <a href="#authenticatedcookie" id="authenticatedcookie"></a>

An `x` scry whose `$path` is `/authenticated/cookie/[cookie]` tests whether the given cookie is currently valid. The type returned is a `?`.

The cookie must be the full cookie including the `urbauth-{SHIP}=` part. The cookie must be a knot-encoded `@t` rather than just a plain `@t`, so you'll have to do something like `(scot %t 'foo')` rather than just `'foo'`.

#### Examples <a href="#examples-3" id="examples-3"></a>

```
> .^(? %ex /=//=/authenticated/cookie/(scot %t 'urbauth-~zod=0vvndn8.bfsjj.j3614.k40ha.8fomi'))
%.y
```

```
> .^(? %ex /=//=/authenticated/cookie/(scot %t 'foo'))
%.n
```

***

## `/cache/[aeon]/[url]` <a href="#cacheaeonurl" id="cacheaeonurl"></a>

An `%x` `/cache` scry will return the cached value for the given `[url]` at the given `[aeon]` if it exists.

The `[url]` must be a knot-encoded `@t` rather than just a plain `@t`, so you'll have to do something like `(scot %t 'foo')` rather than just `'foo'`.

***

## `%bindings` <a href="#bindings" id="bindings"></a>

A scry with `%bindings` in place of the `$desk` in the `$beak` will return Eyre's URL path bindings. The type returned is a `(list [binding:eyre duct action:eyre])` (see the [`$binding`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#binding) & [`$action`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#action) sections of the Data Types document for details).

#### Example <a href="#example-5" id="example-5"></a>

```
> .^((list [binding:eyre duct action:eyre]) %e /=bindings=)
~[
  [ [site=~ path=<|~landscape js bundle|>]
    ~[/gall/use/file-server/0w2.EijQB/~zod/~landscape/js/bundle /dill //term/1]
    [%app app=%file-server]
  ]
  [ [site=~ path=<|~landscape|>]
    ~[/gall/use/file-server/0w2.EijQB/~zod/~landscape /dill //term/1]
    [%app app=%file-server]
  ]
  ...(truncated for brevity)...
]
```

***

## `%cache` <a href="#cache" id="cache"></a>

A scry with `%cache` in place of the `$desk` in the `$beak` will return Eyre's entire cache. The type returned is as follows:

```hoon
(map url=@t [aeon=@ud val=(unit cache-entry:eyre)])
```

The map's `url` key is a URL path like `/foo/bar/baz.jpg` in a `$cord`. The `$aeon` is the revision number, and `val` is either the cache entry or null if it's been tombstoned. See the [`$cache-entry`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#cache-entry) section of the Data Types document for details of its type.

***

## `%connections` <a href="#connections" id="connections"></a>

A scry with `%connections` in place of the `$desk` in the `$beak` will return all open HTTP connections that aren't fully complete. The type returned is a `(map duct outstanding-connection:eyre)` (see the [`$outstanding-connection`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#outstanding-connection) section of the Data Types document for details).

#### Example <a href="#example-6" id="example-6"></a>

```
> .^((map duct outstanding-connection:eyre) %e /=connections=)
{}
```

***

## `%authentication-state` <a href="#authentication-state" id="authentication-state"></a>

A scry with `$authentication-state` in place of the `$desk` in the `$beak` will return authentication details of all current sessions. The type returned is a [`$authentication-state`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#authentication-state). The `.p` field is the cookie sans the `urbauth-[ship]=` part.

#### Example <a href="#example-7" id="example-7"></a>

```
> .^(authentication-state:eyre %e /=authentication-state=)
  sessions
{ [ p=0v3.kags1.hj7hm.6llrl.cga2j.eh1r7
    q=[expiry-time=~2021.5.20..08.44.27..39e0 channels={}]
  ]
}
```

***

## `%channel-state` <a href="#channel-state" id="channel-state"></a>

A scry with `$channel-state` in place of the `$desk` in the `$beak` will return details of the state of each channel. The type returned is a [`$channel-state`](https://docs.urbit.org/urbit-os/kernel/eyre/data-types.md#channel-state).

#### Example <a href="#example-8" id="example-8"></a>

```
> .^(channel-state:eyre %e /=channel-state=)
[   session
  { [ p='1601844290-ae45b'
        q
      [ state=[%.y p=[date=~2021.5.13..20.44.27..39e0 duct=~[//http-server/0v2.kmj6q/26/1]]]
        next-id=1
        last-ack=~2021.5.13..08.44.27..39e0
        events={[id=0 request-id=2 channel-event=[%poke-ack p=~]]}
        unacked={}
        subscriptions={}
        heartbeat=~
      ]
    ]
  }
  duct-to-key={}
]
```

***

## `%host` <a href="#host" id="host"></a>

A scry with `$host` in place of the `$desk` in the `$beak` will return host details of the ship. The type returned is a `$hart:eyre`.

#### Example <a href="#example-9" id="example-9"></a>

```
> .^(hart:eyre %e /=host=)
[p=%.n q=[~ 8.080] r=[%.y p=<|localhost|>]]
```

***


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/urbit-os/kernel/eyre/scry.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
