> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/urbit-os/kernel/gall/gall-api.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Gall API Reference

Gall API reference - agent notes and cards for communication, requests, arvo tasks, and inter-agent messaging.

## Agent Notes <a href="#agent-notes" id="agent-notes"></a>

A `$note` is a request to a vane or agent which you initiate. A `$note` is one of:

```hoon
+$  note
  $%  [%agent [=ship name=term] =task]
      [%arvo note-arvo]
      [%pyre =tang]
  ::
      [%grow =spur =page]
      [%tomb =case =spur]
      [%cull =case =spur]
  ::
      [%tend =coop =path =page]
      [%germ =coop]
      [%snip =coop]
  ::
      [%keen secret=? spar:ames]
  ==
```

A `$note` is always wrapped in a `%pass` `$card`, like so:

```hoon
[%pass p=wire q=note]
```

The `$wire` is just a `$path` like `/foo/bar/baz`. You use it as a tag to identify responses.

The possible cases of an `%agent` `$note` are documented [separately below](#agent-tasks).

We'll look at the remaining cases here.

### `%arvo` <a href="#arvo" id="arvo"></a>

Pass a vane task to a vane (kernel module).

```hoon
[%arvo note-arvo]
```

A `$note-arvo` is defined as the following:

```hoon
+$  note-arvo
  $~  [%b %wake ~]
  $%  [%a task:ames]
      [%b task:behn]
      [%c task:clay]
      [%d task:dill]
      [%e task:eyre]
      [%g task:gall]
      [%i task:iris]
      [%j task:jael]
      [%k task:khan]
      [%$ %whiz ~]
      [@tas %meta vase]
  ==
```

The first part is vane letter (`%g` for Gall, `%i` for Iris, etc). The second part is a task belonging to that vane.

***

### `%pyre` <a href="#pyre" id="pyre"></a>

Abort event.

```hoon
[%pyre =tang]
```

This `$note` tells Gall to crash with the given `$tang` in the stack trace. You'd use it in `+on-load` or `+on-init` when you wanted the upgrade/installation to fail under some condition.

***

### `%grow` <a href="#grow" id="grow"></a>

Publish remote scry file without encryption.

```hoon
[%grow =spur =page]
```

The `$spur` is the `$path` the file should be published at. The revision number will be determined implicitly. As an example, if the `$spur` was `/foo`, the agent `%bar`, and it was the first revision, the resulting remote scry path would be `/g/x/0/bar//foo`

The `$page` is the file, a pair of `[p=mark q=noun]`.

Note the published file will not be encrypted. For the encrypted version, see [`%tend`](#tend)

***

### `%tomb` <a href="#tomb" id="tomb"></a>

Delete remote scry file.

```hoon
[%tomb =case =spur]
```

The `$case` is the file revision, for example `[%ud 3]`. The spur is the `$path` it's bound to, for example `/foo`.

The file at the specified `$spur` and specific `$case` will be deleted and replaced by a simple hash.

***

### `%cull` <a href="#cull" id="cull"></a>

Delete remote scry file up to the given revision.

```hoon
[%cull =case =spur]
```

All revisions of the remote scry file published at the `$path` in `$spur` up to and including the revision specified in `$case` will be deleted. For example, if the `$case` is `[%ud 2]`, then revisions `0`, `1`, and `2` will all be deleted.

***

### `%tend` <a href="#tend" id="tend"></a>

Publish remote scry file with encryption.

```hoon
[%tend =coop =path =page]
```

The `$coop` is a publisher-defined security context `$path` like `/your/security/context`. The `$path` is the path at which the file should be published like `/foo/bar/baz`. The `$page` is the file, a pair of `[p=mark q=noun]`.

The security context must be registered with a [`%germ`](#germ) task before publishing the file.

***

### `%germ` <a href="#germ" id="germ"></a>

Create an encrypted remote scry security context.

```hoon
[%germ =coop]
```

The `$coop` is a publisher-defined security context `$path` like `/your/security/context`.

Once created, you can publish files to it with a [`%tend`](#tend) task.

***

### `%snip` <a href="#snip" id="snip"></a>

Delete an encrypted remote scry security context.

```hoon
[%snip =coop]
```

The `$coop` is a publisher-defined security context `$path` like `/your/security/context`.

***

### `%keen` <a href="#keen" id="keen"></a>

Perform either a multiparty encrypted remote scry or unencrypted remote scry.

```hoon
[%keen secret=? spar:ames]
```

The `.secret` flag specifies whether it should be encrypted or not. The `$spar` is a pair of `$ship` and the remote scry path like `/c/x/4/base/sys/hoon/hoon`.

Note that multiparty encrypted scry (specified with a true `secret`) should only be used when you know the publisher expects it (i.e, as part of their application protocol). Otherwise, the two-party [Ames `%chum` task](https://docs.urbit.org/urbit-os/kernel/ames/tasks.md#chum) should be used.

***

## Agent Tasks <a href="#agent-tasks" id="agent-tasks"></a>

A task is a request to an agent you initiate, as opposed to a [gift](#agent-gifts), which is a response.

Passing an agent task looks like so:

```hoon
[%pass p=wire q=[%agent [=ship name=term] =task]]
```

* `.p`: this is just a `$wire` like `/foo/bar/baz`. You use it as a tag to identify any [gift](#agent-gifts) that come back in response.
* `.ship`: is the ship to pass the task to.
* `.name`: is the name of the agent on the specified ship that should receive the task.
* `.task`: the task itself, as described below.

### `%watch` <a href="#watch" id="watch"></a>

Subscribe to a path on an agent for updates.

```hoon
[%watch =path]
```

The `$path` is a subscription `$path` like `/foo/bar/baz` which the receiving agent publishes updates on. The publisher's Gall will automatically respond with a [`%watch-ack`](#watch-ack). The `%watch-ack` will be positive (an "ack") if the agent did not crash processing the `%watch`, and will be negative (a "nack") if it crashed.

Assuming the subscription request was successful (and therefore the `%watch-ack` was positive), the publisher will begin sending updates as [`%fact`](#fact) gifts to the subscriber. The publisher will continue sending updates until the subscriber [`%leave`](#leave)s or the publisher [`%kick`](#kick)s them.

***

### `%watch-as` <a href="#watch-as" id="watch-as"></a>

Subscribe to a path on an agent for updates, asking for the updates to have a specified `$mark`.

```hoon
[%watch-as =mark =path]
```

The `$path` is a subscription `$path` like `/foo/bar/baz` which the receiving agent publishes updates on. The `.mark` is the `$mark` you want the publisher to use for the data it gives you in the updates.

This behaves the same as an ordinary [`%watch`](#watch) request, except the publisher's Gall will try to convert from the `$mark` of the `%fact`s the agent produced to the `.mark` you specified before sending it off. If the publisher's Gall is unable to perform the mark conversion, you'll get [`%kick`](#kick)ed from the subscription, and they'll send themselves a [`%leave`](#leave) on your behalf.

***

### `%leave` <a href="#leave" id="leave"></a>

Unsubscribe from a subscription path on an agent.

```hoon
[%leave ~]
```

The subscription to end is determined by the `$wire`, `$ship` and agent `$name` in the `%pass` `$card` this is wrapped in. That is, if you originally subscribed to subscription path `/foo/bar/baz` in agent `%foo` on ship `~zod` using `$wire` `/x/y/z`, you'd unsubscribe by specifying `/x/y/z`, `~zod` and `%foo`.

Once sent, you'll stop receiving `%fact`s from the publisher for the subscription in question.

***

### `%poke` <a href="#poke" id="poke"></a>

A one-off request/datagram to an agent.

```hoon
[%poke =cage]
```

A `%poke` task is a one-off, unsolicited delivery of some data. This is in contrast to a [`%fact`](#fact) gift, the other basic method of passing data between agents, which is ultimately a solicited response to a past [`%watch`](#watch) request for subscription updates. Unlike a `%watch` request, the recipient of the `%poke` cannot directly send data back to the `%poke`-er (though they could conceivably send a new, separate `%poke` back). The only response you get to a `%poke` is a [`%poke-ack`](#poke-ack), indicating a simple success/failure result.

The data of the `%poke` is contained in the `$cage`, which is a pair of `[p=mark q=vase]`. It's the basic way to pass around dynamically typed data.

***

### `%poke-as` <a href="#poke-as" id="poke-as"></a>

A one-off request/datagram to an agent, asking the recipient's Gall to convert the data to the specified `$mark` before delivering it to the agent.

```hoon
[%poke-as =mark =cage]
```

This behaves the same as an ordinary [`%poke`](#poke) but with additional mark conversion to the `.mark` you specify by the recipient's Gall.

The `.mark` is the mark you want the `$cage` converted *to* before delivery to the agent. The `$cage` is the data itself, a pair of `[p=mark q=vase]`. The mark conversion will be performed by the recipient's Gall, not the sender's.

If the mark conversion fails, the sender will be sent a negative [`%poke-ack`](#poke-ack) (nack). Otherwise, the recipient will receive a `%poke` with the target mark specified.

***

## Agent Gifts <a href="#agent-gifts" id="agent-gifts"></a>

An agent gift is ultimately a response to an agent task. Sometimes it's an immediate, direct response, and other times it happens down the line, or there's an ongoing series of gifts, as in the case of subscriptions. They do all ultimately arise from an original task, though, be it a a `%watch` subscription request or a `%poke`. A gift cannot be sent out unsolicited to other agents. Where they are routed to, whether another local agent, an agent on a remote ship, or even to vanes or a browser-based front-end in some cases, is determined by the original task.

Giving a gift takes the general form of:

```hoon
[%give p=gift]
```

Each possible gift is detailed below.

### `%fact` <a href="#fact" id="fact"></a>

Produce a subscription update.

```hoon
[%fact paths=(list path) =cage]
```

A `%fact` is a piece of data given to all subscribers on one or more subscription paths.

The fields are:

* `.paths`: a list of subscription paths to send the update on. In `+on-watch` alone, if no path is given, then the update is given exclusively to the source of the `%watch` request. This is useful for giving initial state to new subscribers. In other contexts, one or more subscription paths should be provided.
* `.cage`: the data. A `$cage` is a pair of `[p=mark q=vase]`.

***

### `%kick` <a href="#kick" id="kick"></a>

Close subscription.

```hoon
[%kick paths=(list path) ship=(unit ship)]
```

If `$ship` is null, all subscribers will be kicked from the specified subscription `paths` and will stop receiving updates. If `$ship` is non-null, only the specified ship will be kicked from the given `paths`.

It should be noted that `%kick` gifts are not *only* emitted intentionally by the publishing agent. Gall itself will `%kick` remote subscribers if too many undelivered outbound `%fact`s queue up due to network connectivity problems. On the subscriber side, their Gall will `%kick` themselves if they crash while processing an incoming `%fact`. It should therefore not be assumed the `%kick` was intentional. Typically agents will be designed to resubscribe on `%kick` with a new `%watch`, only giving up on negative `%watch-ack`. You should be careful with automatic resubscribe logic, though, because you can inadvertently create a network loop of infinite resubscribes and kicks if, for example, a crash on `%fact` is repeatable.

***

### `%watch-ack` <a href="#watch-ack" id="watch-ack"></a>

Acknowledge a subscription request.

```hoon
[%watch-ack p=(unit tang)]
```

A `%watch-ack` is automatically given by Gall in response to a `%watch` task. A `%watch-ack` is either positive (an "ack") or negative (a "nack"). It's an ack when `.p` is null, and a nack when `.p` is non-null, instead containing a stack trace.

A `%watch-ack` is given *automatically* and *implicitly* by Gall itself, it is unnecessary for an agent to emit one explicitly. An ack will be given as long as `+on-watch` doesn't crash. A nack will be given if it *does* crash, with a trace of the crash in `.p`. Your agent should therefore be designed to accept or reject a subscription request by crashing or not crashing, respectively.

***

### `%poke-ack` <a href="#poke-ack" id="poke-ack"></a>

Acknowledge a poke.

```hoon
[%poke-ack p=(unit tang)]
```

A `%poke-ack` is automatically given by Gall in response to a `%poke` task. A `%poke-ack` is either positive (an "ack") or negative (a "nack"). It's an ack when `.p` is null, and a nack when `.p` is non-null, instead containing a stack trace.

A `%poke-ack` is given *automatically* and *implicitly* by Gall itself, it is unnecessary for an agent to emit one explicitly. An ack will be given as long as `+on-poke` doesn't crash. A nack will be given if it *does* crash, with a trace of the crash in `.p`. Your agent should therefore be designed to accept or reject a poke by crashing or not crashing, respectively.

***

## Vane Tasks <a href="#vane-tasks" id="vane-tasks"></a>

These are the Vane tasks that can be `%pass`ed to Gall itself in an `%arvo` `$note`. Most of these are only used internally by the kernel, though some app management tasks might be of use in userspace.

### `%deal` <a href="#deal" id="deal"></a>

Full transmission.

```hoon
[%deal p=sock q=term r=deal]
```

Gall translates agent [`$task:agent`](https://docs.urbit.org/urbit-os/kernel/gall/data-types.md#taskagent)s emitted by agents into `%deal` tasks, as well as requests from over the network. This task is kernel-level only, it cannot be used directly from userspace.

Its fields are:

* `.p`: A `$sock`, a `(pair ship ship)`, the sending and receiving ships.
* `.q`: The source agent.
* `.r`: A [`$deal`](https://docs.urbit.org/urbit-os/kernel/gall/data-types.md#deal) is either a [`$task:agent`](https://docs.urbit.org/urbit-os/kernel/gall/data-types.md#taskagent) or a `%raw-poke`. This is the request itself.

#### Returns

Gall returns no gift in response to a `%deal`.

***

### `%sear` <a href="#sear" id="sear"></a>

Clear pending queues.

```hoon
[%sear =ship]
```

This task clears blocked inbound `$move`s from the given ship. Moves get blocked and queued when sent to an agent that isn't currently running.

#### Returns

Gall returns no gift in response to a `%sear`.

***

### `%jolt` <a href="#jolt" id="jolt"></a>

Restart agent (deprecated).

```hoon
[%jolt =desk =dude]
```

Restart agent `$dude` on desk `$desk`. This task is deprecated and now a no-op.

#### Returns

Gall returns no gift in response to a `%jolt`.

***

### `%idle` <a href="#idle" id="idle"></a>

Suspend agent.

```hoon
[%idle =dude]
```

The agent specified in `$dude` will be suspended. Note it is usually better to suspend agents with a [`%rein`](https://docs.urbit.org/urbit-os/kernel/clay/tasks.md#rein---force-apps) task to Clay rather than an `%idle` task to Gall.

#### Returns

Gall returns no gift in response to an `%idle`.

***

### `%load` <a href="#load" id="load"></a>

Load agents.

```hoon
[%load =load]
```

This task is given to Gall by Clay. It contains the compiled agents to be installed or updated. This task would not be used from userspace.

See the [`$load`](https://docs.urbit.org/urbit-os/kernel/gall/data-types.md#load) entry in the type reference for more details of the datastructure in this task.

#### Returns

Gall returns no gift in response to a `%load`.

***

### `%nuke` <a href="#nuke" id="nuke"></a>

Delete agent.

```hoon
[%nuke =dude]
```

The agent in `$dude` will be stopped and its state discarded.

{% hint style="warning" %}
**WARNING:** This will irreversibly erase all data stored in the state of the agent. Use with care and caution.
{% endhint %}

#### Returns

Gall returns no gift in response to a `%nuke`.

***

### `%doff` <a href="#doff" id="doff"></a>

Kill old-style subscriptions.

```hoon
[%doff dude=(unit dude) ship=(unit ship)]
```

Kills nonceless outgoing subscriptions. If `$dude` is non-null, it only applies to the specified agent. If the `$ship` is non-null, it only applies to subscriptions to the specified ship. Otherwise, it applies to all subscriptions.

You're unlikely to use this task from userspace.

#### Returns

Gall returns no gift in response to a `%doff`.

***

### `%rake` <a href="#rake" id="rake"></a>

Reclaim old subscriptions.

```hoon
[%rake dude=(unit dude) all=?]
```

This sends an Ames `%cork` on any old subscription ducts. If `$dude` is null, it applies to all agents, otherwise to the specified one. The `all` flag should only be set if you want the ship to try and kill an old subscription at sub-nonce zero.

You are unlikely to use this task.

#### Returns

Gall returns no gift in response to a `%rake`.

***

### `%spew` <a href="#spew" id="spew"></a>

Set verbosity.

```hoon
[%spew veb=(list verb)]
```

This sets verbosity flags for Gall. Currently there's only one [`$verb`](https://docs.urbit.org/urbit-os/kernel/gall/data-types.md#verb), `%odd`, which prints messages for unusual error cases. This overwrites the existing verbosity settings: an empty list will turn all verbosity flags off.

#### Returns

Gall returns no gift in response to a `%spew`.

***

### `%sift` <a href="#sift" id="sift"></a>

Filter verbose debug printing to certain agents.

```hoon
[%sift dudes=(list dude)]
```

The `dudes` are the agents you want verbose debug printing for. An empty list enables it for all agents. See [`%spew`](#spew) for setting verbosity.

#### Returns

Gall returns no gift in response to a `%sift`.

***


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/urbit-os/kernel/gall/gall-api.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
