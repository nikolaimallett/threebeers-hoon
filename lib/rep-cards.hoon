::  /lib/rep-cards.hoon - the replication card builders (M2).
::
::  The cards that wire catalog replication onto the Gall agent: publishing a
::  catalog fact (a %grow onto /catalog plus a %give %fact on the replication
::  subscription path), bootstrapping a peer (a remote-scry of its /catalog
::  page), subscribing to a peer for live updates, and publishing the tags a
::  check-in newly created.
::
::  These live in a library, not the agent core, so they do not count toward
::  the agent:gall arm count - the agent core must have exactly the ten
::  lifecycle arms (on-init .. on-fail), and extra ++ arms there would trip
::  core-nice. The agent imports this with /+ and calls the arms as
::  rep-cards:rep-publish etc.
::
::  Paths and wires are code, not configuration (design.md §4). The
::  bootstrap scry path is the Gall-agent remote-scry format
::  /g/x/<rev>/<agent>//1/<path>, where the //1/ format-version segment is
::  mandatory for Gall-agent scries (remote-scry.md).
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
::  The %grow carries the catalog-page (a list of facts, %noun) - that is what
::  a new ship bootstraps from. The %give %fact carries the bare fact under the
::  %catalog-fact mark (mar/catalog-fact): a custom mark keeps the vase intact
::  across the wire, so the subscriber decodes it with !< catalog-fact
::  q.cage.sign - no cue-and-cast. (docs/upstream/.../8-subscriptions.md).
::
++  rep-publish
  |=  fac=catalog-fact
  ^-  (list card)
  :~
    [%pass /rep-publish %grow /catalog [%noun !>(`catalog-page`~[fac])]]
    [%give %fact [/rep-catalog]~ %catalog-fact !>(fac)]
  ==
::
::  +rep-bootstrap: the card to remote-scrY a peer's /catalog page.
::
++  rep-bootstrap
  |=  peer=@p
  ^-  card
::  a path/wire segment is a @ta; a ship (@p) does not nest into it, so the
::  ship is stringified with scot %p (a @t). The ship itself stays the scry
::  target in the %keen note's spar.
  [%pass /rep-bootstrap/(scot %p peer) %keen %.n peer /g/x/0/threebeers//1/catalog]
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