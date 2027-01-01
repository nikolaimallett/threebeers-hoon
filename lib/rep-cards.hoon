::  /lib/rep-cards.hoon - the replication card builders (M2).
::
::  The cards that wire catalog replication onto the Gall agent: publishing a
::  catalog fact (a %grow onto /catalog plus a %give %fact on the replication
::  subscription path), bootstrapping a peer (poke-and-push: a %poke carrying
::  our ship, answered by the peer pushing its page as facts), subscribing to
::  a peer for live updates, and publishing the tags a check-in newly created.
::
::  These live in a library, not the agent core, so they do not count toward
::  the agent:gall arm count - the agent core must have exactly the ten
::  lifecycle arms (on-init .. on-fail), and extra ++ arms there would trip
::  core-nice. The agent imports this with /+ and calls the arms as
::  rep-cards:rep-publish etc.
::
::  Paths and wires are code, not configuration (design.md §4).
::
::  Formula sources (docs/upstream/hoon/stdlib): ~has/~got/~put by 2i,
::  +turn/+welp 2b.
::
::  The mold faces are face-stripped (*), so catalog-fact/tag resolve to the
::  sur/ face without a prefix.
::
/-  *replication
/-  *tag
/+  *catalog
|%
+$  card  card:agent:gall
::
::  +rep-publish: the cards to publish one fact - %grow it onto /catalog (the
::  Gall-managed remote-scry namespace) and %give %fact it on the replication
::  subscription path so %watched peers apply it.
::
::  The %give %fact carries the bare fact under the %catalog-fact mark
::  (mar/catalog-fact): a custom mark keeps the vase intact across the wire,
::  so the subscriber decodes it with !< catalog-fact q.cage.sign - no
::  cue-and-cast. (docs/upstream/.../8-subscriptions.md). The %grow is a
::  ship-level data publish - it is not the bootstrap page (the bootstrap is
::  poke-and-push; see +rep-bootstrap).
::
++  rep-publish
  |=  fac=catalog-fact
  ^-  (list card)
  :~
    [%pass /rep-publish %grow /catalog [%noun !>(`catalog-page`~[fac])]]
    [%give %fact [/rep-catalog]~ %catalog-fact !>(fac)]
  ==
::
::  +rep-bootstrap: the card to request a peer's catalog page (poke-and-push).
::
::  The remote-scry %keen bootstrap was abandoned (design.md §12.8): the %tune
::  roar decode needs the gift:ames union as a nameable face, which this
::  standalone desk does not have, and a ship probe proved no narrowing
::  strategy reaches it. The poke-and-push bootstrap replaces it: poke the peer
::  with our own ship; the peer's on-poke branch gifts the full page as
::  %catalog-fact facts on our /rep-catalog subscription path, so the existing,
::  ship-verified on-agent fact leg applies them. No roar, no jael.
::
::  The peer must be subscribed (rep-subscribe) before it is poked - a %fact
::  rides an existing subscription, so the poke alone carries no page. The
::  wire carries the requester's ship stringified (scot %p): a path/wire
::  segment is a @ta, not a @p.
::
::  The poke is plain %noun (the ship is a bare @p vase) - no custom mark
::  needed, so the desk gains no new mar file.
::
++  rep-bootstrap
  |=  [peer=@p our-ship=@p]
  ^-  card
  [%pass /rep-bootstrap/(scot %p peer) %agent [peer %threebeers] %poke [%noun !>(our-ship)]]
::
::  +rep-bootstrap-serve: the seed's answer to a %rep-bootstrap poke - gift
::  the whole page as %catalog-fact facts on the replication subscription
::  path. One fact per row, so the receiving on-agent leg (which applies one
::  fact at a time) applies the whole page; a row that cannot apply yet is
::  queued, never dropped (the never-drop rule, design.md §6).
::
++  rep-bootstrap-serve
  |=  page=(list catalog-fact)
  ^-  (list card)
  =/  cards  `(list card)`~
  |-
  ^-  (list card)
  ?~  page
    cards
  $(page t.page, cards (welp cards (rep-publish i.page)))
::
::  +rep-subscribe: the card to subscribe to a peer's /catalog path for live
::  updates. The peer's agent publishes on the same fixed /rep-catalog path.
::
++  rep-subscribe
  |=  peer=@p
  ^-  card
::  the wire's ship segment is stringified (scot %p) - a path segment is a
::  @ta, not a @p. The ship is still the subscription target in the %agent
::  note.
  [%pass /rep-subscribe/(scot %p peer) %agent [peer %threebeers] %watch /rep-catalog]
::
::  +rep-publish-tags: the cards to publish the tags a checkin newly created.
::  A tag is new when its id is in the resolved map but was not in the old one
::  (the resolve-tags rule mints a global tag by name-norm). The ids carried by
::  the checkin are the candidates; only the ones the resolve added are new.
::
++  rep-publish-tags
  |=  [old=(map @ tag) new=(map @ tag) carried=(set @)]
  ^-  (list card)
  =/  ids  ~(tap in carried)
  =/  cards  `(list card)`~
  |-
  ^-  (list card)
  ?~  ids
    cards
  =/  id  i.ids
  ::  a tag is new when its id is in the resolved map but was not in the old
  ::  one; only those are published (an existing tag is not re-posted).
  ::  old/new are maps, so the membership test is has by, not has in (sets).
  ?:  (~(has by old) id)
    $(ids t.ids)
  ?:  (~(has by new) id)
    =/  row  (~(got by new) id)
    $(ids t.ids, cards (welp cards (rep-publish `catalog-fact`[%tag row])))
  $(ids t.ids)
--