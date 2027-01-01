::  /tests/lib/replication.hoon - unit tests for the catalog replication
::  apply rules (lib/replication).
::
::  apply-one is the pure rule that converges catalog rows between ships:
::  a producer/drink/tag fact is stored, a re-post is a no-op (idempotent),
::  and a drink whose producer has not arrived is %stuck with a reason, not
::  dropped (the federation never-drop rule, design.md §6). apply-facts folds
::  apply-one over a list, collecting stuck rows as pending-fact rows.
::
::  These pin the contract: per-kind apply, idempotency on re-post, the
::  dangling-FK stuck reason, and the fold's stuck collection.
::
::  The fixture maps are named prod-map/drink-map/tag-map, NOT producers/
::  drinks/tags: apply-result has a producers field, and a face of the same
::  name would shadow it, making producers.once a -find. The fixtures are
::  passed positionally to apply-one/apply-facts, so the name is free.
::
/-  *drink
/-  *producer
/-  *replication
/-  *tag
/+  *test, *catalog, *replication
|%
++  author  ~zod
::
++  at  ~2023.1.1
::
++  prod-map
  ^-  (map @ producer)
  (malt `(list [@ producer])`~)
::
++  drink-map
  ^-  (map @ drink)
  (malt `(list [@ drink])`~)
::
++  tag-map
  ^-  (map @ tag)
  (malt `(list [@ tag])`~)
::
++  seeded-producer
  ^-  producer
  (new-producer '1' 'Miller Lite' %brewery ~ ~ author at)
::
++  seeded-drink
  ^-  drink
  (new-drink '1' 'Cascade' '1' %beer ~ ~ ~ ~ ~ author at)
::
++  seeded-tag
  ^-  tag
  `tag`['1' 'hazy' 'hazy' author at]
::  a producer fact wrapping a seeded producer.
++  producer-fac
  ^-  catalog-fact
  `catalog-fact`[%producer seeded-producer]
::  a drink fact wrapping a seeded drink (producer '1' present).
++  drink-fac
  ^-  catalog-fact
  `catalog-fact`[%drink seeded-drink]
::  a tag fact wrapping a seeded tag.
++  tag-fac
  ^-  catalog-fact
  `catalog-fact`[%tag seeded-tag]
::  apply-one returns %applied for a producer fact. The head is -.res; we
::  compare it to the %applied atom.
++  test-apply-producer-head
  =+  res=(apply-one prod-map drink-map tag-map producer-fac)
  %+  expect-eq
    !>  %applied
    !>  -.res
::  apply-one is idempotent: applying the same producer fact twice leaves the
::  result unchanged. apply-facts returns a $: whose fields (producers, drinks,
::  tags, stuck) are only reachable as limbs if the field name is bound; none
::  of them are here, so the two full apply-facts-results are compared whole
::  instead of extracting the producers map by name.
++  test-apply-producer-idempotent
  =+  once=(apply-facts prod-map drink-map tag-map ~[producer-fac])
  =+  twice=(apply-facts prod-map drink-map tag-map ~[producer-fac producer-fac])
  %+  expect-eq
    !>  once
    !>  twice
::  apply-one stores a drink whose producer is present.
++  test-apply-drink-head
  =+  with-prod=(~(put by prod-map) '1' seeded-producer)
  =+  res=(apply-one with-prod drink-map tag-map drink-fac)
  %+  expect-eq
    !>  %applied
    !>  -.res
::  a drink whose producer is dangling is %stuck with a reason, never dropped.
++  test-apply-drink-dangling-stuck
  =+  res=(apply-one prod-map drink-map tag-map drink-fac)
  %+  expect-eq
    !>  [%stuck reason='no such producer']
    !>  res
::  apply-one stores a tag fact.
++  test-apply-tag-head
  =+  res=(apply-one prod-map drink-map tag-map tag-fac)
  %+  expect-eq
    !>  %applied
    !>  -.res
::  apply-facts collects a stuck row into the pending list with its reason.
++  test-apply-facts-collects-stuck
  =+  res=(apply-facts prod-map drink-map tag-map ~[drink-fac])
  %+  expect-eq
    !>  1
    !>  (lent stuck.res)
::  apply-facts on an empty list is a no-op: maps and stuck unchanged.
++  test-apply-facts-empty-is-noop
  =+  res=(apply-facts prod-map drink-map tag-map ~)
  %+  expect-eq
    !>  [producers=prod-map drinks=drink-map tags=tag-map stuck=~]
    !>  res
::  a tombstoned drink fact re-posts as a no-op: the row is already present
::  (idempotent), so applying it again leaves the maps unchanged - the
::  tombstone is not stuck, not dropped, just re-applied (design.md §4:
::  deletes are tombstones, never hard deletes).
::  the tombstoned drink: same id, active=%.n. The cell literal is one line
::  - a multi-line backtick cast is a syntax error (the parser rejects the
::  line break inside the `[...]`).
++  dead-drink
  ^-  drink
  `drink`[id='1' name='Cascade' name-norm='cascade' producer-id='1' category=%beer style=~ abv=~ vintage=~ details=~ notes=~ created-by=author created-at=at updated-at=~ merged-into=~ active=%.n]
::  a drink fact wrapping the tombstoned drink.
++  dead-fac
  ^-  catalog-fact
  `catalog-fact`[%drink dead-drink]
::  a seeded producer map: the tombstone's FK must be present or the drink is
::  %stuck (dangling), not applied - so the test seeds the producer first.
++  prod-map-with-producer
  ^-  (map @ producer)
  (~(put by prod-map) '1' seeded-producer)
++  test-apply-tombstone-repost-noop
  ::  apply the tombstone once (it applies: producer present), then again:
  ::  the second apply is a no-op. Field access is limb.value (Hoon
  ::  convention), not value.limb.
  =+  once=(apply-facts prod-map-with-producer drink-map tag-map ~[dead-fac])
  =+  twice=(apply-facts producers.once drinks.once tags.once ~[dead-fac])
  %+  expect-eq
    !>  once
    !>  twice
::  order-independence: the converged maps are the same regardless of the
::  order the facts arrive in, once every row's prerequisites are present.
::  Order A applies [drink producer] - the drink is dangling and stuck, then
::  the producer lands; a second pass re-applies the stuck drink, which now
::  has its FK. Order B applies [producer drink] - the producer lands first,
::  so the drink applies on the first pass. Both converge to the same maps.
::  This pins the convergence claim in lib/replication: the fold is
::  order-independent (the stuck rows are retried when their FKs arrive).
++  test-apply-facts-order-independent
  ::  order A: drink first (dangling -> stuck), then producer. The stuck
  ::  drink is retried on a second pass now that the producer is present.
  =+  a-pass1=(apply-facts prod-map drink-map tag-map ~[drink-fac producer-fac])
  ::  the stuck facts: pending-fact is [reason fac], so turn the list into
  ::  the fac limb of each row. The =+ name=(...) form binds the typed value;
  ::  a bare =+ name ^- type value is a syntax error (the parser rejects the
  ::  ^- between the name and the value).
  =+  a-retry-facts=(turn stuck.a-pass1 |=(row=pending-fact fac.row))
  ::  retry the stuck rows against the maps the first pass produced. The
  ::  apply-facts call is one line - a multi-line value inside a =+ binding
  ::  is a syntax error (the parser rejects the line break).
  =+  a-pass2=(apply-facts producers.a-pass1 drinks.a-pass1 tags.a-pass1 a-retry-facts)
  ::  order B: producer first (applies), then drink (now its FK is present).
  =+  b-first=(apply-facts prod-map drink-map tag-map ~[producer-fac drink-fac])
  ::  the converged maps are equal in both orders. The maps are the
  ::  convergence claim, so compare them whole.
  %+  expect-eq
    !>  [producers=producers.a-pass2 drinks=drinks.a-pass2 tags=tags.a-pass2]
    !>  [producers=producers.b-first drinks=drinks.b-first tags=tags.b-first]
::  the retry leg (the agent wires this in on-agent): a drink fact arrives
::  while its producer is missing, so it is stuck and queued; then the producer
::  arrives. A retry over the queued facs applies the drink (its FK is now
::  present) and the queue drains. This pins the apply-facts retry the agent's
::  on-agent %applied leg runs - a queued row is retried, never dropped.
++  test-retry-drains-queue
  ::  pass 1: the drink is stuck (no producer yet), collected into stuck.
  =+  stuck-pass=(apply-facts prod-map drink-map tag-map ~[drink-fac])
  ::  the producer now arrives: seed it into the producers map, then retry the
  ::  queued facs against the updated maps (the drink's FK is now present).
  =+  with-producer=(~(put by producers.stuck-pass) '1' seeded-producer)
  =+  retry-facts=(turn stuck.stuck-pass |=(row=pending-fact fac.row))
  =+  retried=(apply-facts with-producer drinks.stuck-pass tags.stuck-pass retry-facts)
  ::  the queue drained: no stuck rows remain.
  =+  drained=(lent stuck.retried)
  ::  and the drink landed in the map: one row, the seeded drink.
  =+  drink-count=(lent ~(tap by drinks.retried))
  %+  expect-eq
    !>  [0 1]
    !>  [drained drink-count]
--