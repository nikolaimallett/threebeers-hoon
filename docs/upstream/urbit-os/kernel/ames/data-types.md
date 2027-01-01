> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/urbit-os/kernel/ames/data-types.md). Agents can also search and read this documentation through the [@urbit/docs](https://bsky.app/profile/urbit.org.bsky.social) Bluesky account or through the [@urbitdocs](https://x.com/urbitdocs) X account.

# Ames Data Types

Ames data type reference - networking structures for packets, lanes, ships, addresses, and message flow state.

Here are the data types used by Ames, as defined in `lull.hoon`.

## `$address` <a href="#address" id="address"></a>

```hoon
+$  address  @uxaddress
```

Opaque atomic transport address to or from Unix. For Ames over UDP, it will encode the IP address and port.

## `$verb` <a href="#verb" id="verb"></a>

```hoon
+$  verb  ?(%snd %rcv %odd %msg %ges %for %rot)
```

Verbosity flag for Ames. Use with `|ames/verb %flag1 %flag2 ...` and turn off with `|ames/verb`.

* `%snd` - Sending packets.
* `%rcv` - Receiving packets.
* `%odd` - Unusual events.
* `%msg` - Message-level events.
* `%ges` - Congestion control.
* `%for` - Packet forwarding.
* `%rot` - Routing attempts.

## `$blob` <a href="#blob" id="blob"></a>

```hoon
+$  blob  @uxblob
```

Raw atom to or from Unix, representing a packet.

## `$error` <a href="#error" id="error"></a>

```hoon
+$  error  [tag=@tas =tang]
```

Tagged diagnostic trace.

## `$lane` <a href="#lane" id="lane"></a>

```hoon
+$  lane  (each @pC address)
```

Ship transport address; either opaque [$address](#address) or galaxy. The runtime knows how to look up galaxies, so we don't need to know their transport addresses.

## `$plea` <a href="#plea" id="plea"></a>

```hoon
+$  plea  [vane=@tas =path payload=*]
```

Application-level message, as a `%pass`.

* `.vane` - Destination vane on remote ship.
* `.path` - Internal route on the receiving ship.
* `.payload` - Semantic message contents.

## `$deep` <a href="#deep" id="deep"></a>

```hoon
+$  deep
  $%  [%nack =ship =nack=bone =message]
      [%sink =ship =target=bone naxplanation=[=message-num =error]]
      [%drop =ship =nack=bone =message-num]
      [%cork =ship =bone]
      [%kill =ship =bone]
      [%ahoy =ship =bone]
      [%prun =ship =user=path =duct =ames=path]
      [%halt =ship agent=term =bone]
  ==
```

Deferred internal operations. Ames passes these to itself so that the work happens in a later event rather than inside the current one.

The `%deep` task carries a `$deep`, and the [`%halt`](https://docs.urbit.org/urbit-os/kernel/ames/tasks.md#halt) task is the `%halt` case of it, written `$>(%halt deep)`.

## `$spar` <a href="#spar" id="spar"></a>

```hoon
+$  spar  [=ship =path]
```

Instead of a fully qualifying scry path, Ames infers rift and life based on the ship.

## `$bone` <a href="#bone" id="bone"></a>

```hoon
+$  bone  @udbone
```

Message flow index - mapped to `$duct`s in the [$ossuary](#ossuary).

The first `$bone` is 0. They increment by 4, since each flow includes a bit for each message determining forward vs. backward and a second bit for whether the message is on the normal flow or the associated diagnostic flow (for naxplanations).

The least significant bit of a `$bone` is:

* 1 if "forward", i.e. we send `%plea`s on this flow.
* 0 if "backward", i.e. we receive `%plea`s on this flow.

The second-least significant bit is 1 if the `$bone` is a naxplanation `$bone`, and 0 otherwise. Only naxplanation messages can be sent on a naxplanation `$bone`, as `%boon`s.

## `$fragment` <a href="#fragment" id="fragment"></a>

```hoon
+$  fragment  @uwfragment
```

A message fragment.

## `$fragment-num` <a href="#fragment-num" id="fragment-num"></a>

```hoon
+$  fragment-num  @udfragmentnum
```

Message fragment count.

## `$message-blob` <a href="#message-blob" id="message-blob"></a>

```hoon
+$  message-blob  @udmessageblob
```

Unfragmented message blob.

## `$message-num` <a href="#message-num" id="message-num"></a>

```hoon
+$  message-num  @udmessagenum
```

Message count.

## `$public-key` <a href="#public-key" id="public-key"></a>

```hoon
+$  public-key  @uwpublickey
```

A peer's public key.

## `$symmetric-key` <a href="#symmetric-key" id="symmetric-key"></a>

```hoon
+$  symmetric-key  @uwsymmetrickey
```

A symmetric key for encrypting messages to a peer. This is produced by performing an elliptic curve Diffie-Hellman using our private key and the peer's public key.

## `$ack` <a href="#ack" id="ack"></a>

```hoon
+$  ack
  $%  [%ok ~]
      [%nack ~]
      [%naxplanation =error]
  ==
```

A message acknowledgement.

* `%ok` - Positive acknowledgement.
* `%nack` - Negative acknowledgement.
* `%naxplanation` - Nack trace.

## `$ship-state` <a href="#ship-state" id="ship-state"></a>

```hoon
+$  ship-state
  $%  [%alien alien-agenda]
      [%known peer-state]
  ==
```

All Ames knows about a peer.

* `%alien` - No PKI data, so enqueue actions to perform once we learn it.
* `%known` - We know their `$life` and public keys, so we have a channel.

## `$alien-agenda` <a href="#alien-agenda" id="alien-agenda"></a>

```hoon
+$  alien-agenda
  $:  messages=(list [=duct =plea])
      packets=(set =blob)
      keens=(jug [path ints] duct)
      chums=(jug [path ints] duct)
  ==
```

What to do when Ames learns a peer's life and keys.

* `messages` - [$plea](#plea)s local vanes have asked Ames to send.
* `packets` - Packets we've tried to send.
* `keens` - Subscribers to remote scry paths.
* `chums` - Subscribers to remote scry paths via `%chum`.

## `$peer-state` <a href="#peer-state" id="peer-state"></a>

```hoon
+$  peer-state
  $:  $:  =symmetric-key
          =life
          =rift
          =public-key
          sponsor=ship
      ==
      route=(unit [direct=? =lane])
      =qos
      =ossuary
      snd=(map bone message-pump-state)
      rcv=(map bone message-sink-state)
      nax=(set [=bone =message-num])
      closing=(set bone)
      corked=(set bone)
      keens=(map path keen-state)
      =chain
      tip=(jug =user=path [duct =ames=path])
      halt=(set bone)
  ==
```

State for a peer with known life and keys.

* `.route` - Transport-layer destination for packets to the peer.
* `.qos` - Quality of service; connection status to the peer.
* `.ossuary` - [$bone](#bone) to `$duct` mapper.
* `.snd` - Per-`$bone` message pumps to send messages as fragments.
* `.rcv` - Per-`$bone` message sinks to assemble messages from fragments.
* `.nax` - Unprocessed nacks (negative acknowledgments).
* `.closing`: Bones closed on the sender side.
* `.corked`: Bones closed on both sender and receiver.
* `.keens`: Remote scry state.
* `.chain`: Remote scry key chain.
* `.tip`: Outstanding subscription paths.
* `.halt`: Bones whose flows are halted by backpressure. See [`%halt`](https://docs.urbit.org/urbit-os/kernel/ames/tasks.md#halt).

## `$keen-state` <a href="#keen-state" id="keen-state"></a>

```hoon
+$  keen-state
  $:  wan=((mop @ud want) lte)  ::  request packets, sent
      nex=(list want)           ::  request packets, unsent
      hav=(list have)           ::  response packets, backward
      num-fragments=@ud
      num-received=@ud
      next-wake=(unit @da)
      listeners=(set duct)
      metrics=pump-metrics
  ==
```

Remote scry state for a peer.

* `wan`: Request packets, sent.
* `nex`: Request packets, unsent.
* `hav`: Response packets, backwards.
* `num-fragments`: Total fragment count.
* `num-received`: Fragments received.
* `next-wake`: Retry timing.
* `listeners`: Ducts waiting for a response.
* `metrics`: Stats.

## `$want` <a href="#want" id="want"></a>

```hoon
+$  want
  $:  fra=@ud
      =hoot
      packet-state
  ==
```

Remote scry request fragment.

## `$have` <a href="#have" id="have"></a>

```hoon
+$  have
  $:  fra=@ud
      meow
  ==
```

Remote scry response fragment.

## `$meow` <a href="#meow" id="meow"></a>

```hoon
+$  meow
  $:  sig=@ux
      num=@ud
      dat=@ux
  ==
```

Remote scry response fragment data.

* `sig`: signature.
* `num`: number of fragments.
* `dat`: contents.

## `$peep` <a href="#peep" id="peep"></a>

```hoon
+$  peep
  $:  =path
      num=@ud
  ==
```

Remote scry fragment request.

## `$wail` <a href="#wail" id="wail"></a>

```hoon
+$  wail
  $%  [%0 peep]
  ==
```

Tagged remote scry request fragment.

## `$roar` <a href="#roar" id="roar"></a>

```hoon
+$  roar
  (tale:pki:jael (pair path (unit (cask))))
```

Remote scry response message.

A `tale:pki:jael` is a:

```hoon
++  tale                               ::  urbit-signed *
  |$  [typ]                            ::  payload mold
  $:  dat=typ                          ::  data
      syg=(map ship (pair life oath))  ::  signatures
  ==                                   ::
```

Therefore, a `$roar` looks like:

```
> *roar:ames
[dat=[p=/ q=~] syg=~]
```

In `dat`, for the `(pair path (unit (cask)))`, the `$path` is the remote scry path and the `(unit (cask))` contains the value, or is null if there's no value at this path and will never be one (equivalent to the `[~ ~]` case of a local scry).

## `$purr` <a href="#purr" id="purr"></a>

```hoon
+$  purr
  $:  peep
      meow
  ==
```

Response packet payload.

## `$qos` <a href="#qos" id="qos"></a>

```hoon
+$  qos
  $~  [%unborn *@da]
  [?(%live %dead %unborn) last-contact=@da]
```

Quality of service; how is the connection to a peer doing?

* `%live` - Peer is ok.
* `%dead` - Peer is not responding.
* `%unborn` - Peer is sunken.
* `last-contact`: Time when we last heard from the peer.

## `$ossuary` <a href="#ossuary" id="ossuary"></a>

```hoon
+$  ossuary
  $:  =next=bone
      by-duct=(map duct bone)
      by-bone=(map bone duct)
  ==
```

[$bone](#bone) to `$duct` mapping, `$next` is the next `$bone` to map to a `$duct`.

## `$message-pump-state` <a href="#message-pump-state" id="message-pump-state"></a>

```hoon
+$  message-pump-state
  $:  current=_`message-num`1
      next=_`message-num`1
      unsent-messages=(qeu message-blob)
      unsent-fragments=(list static-fragment)
      queued-message-acks=(map message-num ack)
      =packet-pump-state
  ==
```

Persistent state for a `|message-pump`.

* `.current`- Sequence number of earliest message sent or waiting for acks.
* `.next`- Sequence number of next message to send.
* `.unsent-messages` - Messages not yet sent.
* `.unsent-fragments` - Fragments of current message waiting for sending.
* `.queued-message-acks` - Future message acks to be processed.
* `.packet-pump-state` - Persistent state for `|packet-pump`.

## `$static-fragment` <a href="#static-fragment" id="static-fragment"></a>

```hoon
+$  static-fragment
  $:  =message-num
      num-fragments=fragment-num
      =fragment-num
      =fragment
  ==
```

A packet; a fragment of a message and metadata.

## `$packet-pump-state` <a href="#packet-pump-state" id="packet-pump-state"></a>

```hoon
+$  packet-pump-state
  $:  next-wake=(unit @da)
      live=(tree [live-packet-key live-packet-val])
      metrics=pump-metrics
  ==
```

Persistent state for a `|packet-pump`.

* `.next-wake` - When to wake up next.
* `.live` - Packets in flight, not yet acked.
* `.metrics` - Congestion control state.

## `$pump-metrics` <a href="#pump-metrics" id="pump-metrics"></a>

```hoon
+$  pump-metrics
  $:  rto=_~s1
      rtt=_~s1
      rttvar=_~s1
      ssthresh=_10.000
      cwnd=_1
      num-live=@ud
      counter=@ud
  ==
```

Statistics about a packet pump.

* `.rto` - Retransmission timeout.
* `.rtt` - Round-trip time.
* `.rttvar` - Round-trip time variation.
* `.ssthresh` - Slow-start threshold.
* `.cwnd` - Congestion window size.
* `.num-live` - Number of live packets.
* `.counter` - Packet counter.

## `$live-packet` <a href="#live-packet" id="live-packet"></a>

```hoon
+$  live-packet
  $:  key=live-packet-key
      val=live-packet-val
  ==
```

A packet in flight, as tracked in the [$packet-pump-state](#packet-pump-state).

## `$live-packet-key` <a href="#live-packet-key" id="live-packet-key"></a>

```hoon
+$  live-packet-key
  $:  =message-num
      =fragment-num
  ==
```

Identifier for a packet in flight.

## `$live-packet-val` <a href="#live-packet-val" id="live-packet-val"></a>

```hoon
+$  live-packet-val
  $:  packet-state
      num-fragments=fragment-num
      =fragment
  ==
```

Content and metadata about a packet in flight.

## `$packet-state` <a href="#packet-state" id="packet-state"></a>

```hoon
+$  packet-state
  $:  last-sent=@da
      retries=@ud
      skips=@ud
  ==
```

Sending statistics about a packet.

## `$message-sink-state` <a href="#message-sink-state" id="message-sink-state"></a>

```hoon
+$  message-sink-state
  $:  last-acked=message-num
      last-heard=message-num
      pending-vane-ack=(qeu [=message-num message=*])
      live-messages=(map message-num partial-rcv-message)
      nax=(set message-num)
  ==
```

Persistent state for a `|message-sink` to assemble messages from fragments.

* `.last-acked` - Highest [`$message-num`](#message-num) Ames has fully acknowledged.
* `.last-heard` - Highest [`$message-num`](#message-num) Ames has heard all fragments for.
* `.pending-vane-ack` - Heard but not processed by local vane.
* `.live-messages` - Partially received messages.
* `.nax` - Unprocessed nacks.

## `$partial-rcv-message` <a href="#partial-rcv-message" id="partial-rcv-message"></a>

```hoon
+$  partial-rcv-message
  $:  num-fragments=fragment-num
      num-received=fragment-num
      fragments=(map fragment-num fragment)
  ==
```

A message for which Ames has received some fragments.

* `.num-fragments` - Total number of fragments in the message.
* `.num-received` - Number of fragments received so far.
* `.fragments` - The received fragments themselves.
