::  /lib/replication.hoon - pure catalog replication apply rules (M2).
::
::  The convergence story (design.md §4): rows are append-only with
::  client-generated ids, deletes are tombstones, merges are merged-into
::  pointers. Two ships applying the same set of facts converge to the same
::  state regardless of order - that is what makes "every ship is a replica"
::  safe, and it is the whole story (no CRDT, no conflict resolution).
::
::  apply-one is the pure rule: given the current maps and one fact, it
::  returns the updated maps, or %stuck with the reason the row could not be
::  applied (a dangling foreign key - a drink whose producer has not arrived,
::  say). The agent wires this up; the rules stay pure so they are
::  unit-testable like lib/catalog and lib/dedupe.
::
::  apply-facts folds apply-one over a list (a bootstrap page, or a retry of
::  the pending queue). Rows that applied carry the updated maps; rows that
::  could not are collected as pending-fact rows with their reason - the
::  federation never-drop rule (design.md §6): a row that cannot converge
::  stays queued with the reason shown, never silently dropped.
::
::  Idempotency: applying a fact whose row is already present is a no-op
::  (the row is unchanged), so a re-post or a duplicate delivery converges.
::
::  Style: the per-kind apply rules are separate arms (apply-producer,
::  apply-drink, apply-tag) so each is a single expression and the dispatch
::  in apply-one is a clean ?+ over the fact head. The fold recurses with
::  $(...) multi-limb updates.
::
::  Formula sources (docs/upstream/hoon/stdlib): ~has/~got/~put by 2i,
::  +lent 2b.
::
::  The mold faces are face-stripped (*), so a type name resolves to the
::  sur/ face without a prefix - the row types and the replication shapes
::  (catalog-fact, pending-fact, apply-result) are in scope unprefixed.
::
/-  *drink
/-  *producer
/-  *replication
/-  *tag
|%
::
::  apply-producer: store one producer fact. Append-only: a row already
::  present is a no-op (idempotent re-post), but the fact still counts as
::  applied so the publish leg can gift it. A fresh row is stored as-is -
::  the id is client-generated, so two ships never mint the same one and
::  there is no conflict to resolve.
::
++  apply-producer
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag) fac=catalog-fact prod=producer]
  ^-  apply-result
  =/  new-producers  ?:  (~(has by producers) id.prod)
                        producers
                        (~(put by producers) id.prod prod)
  [%applied fact=fac producers=new-producers drinks=drinks tags=tags]
::
::  apply-drink: store one drink fact. A drink needs its producer: a
::  dangling producer-id is %stuck, not a dropped row - it queues and retries
::  when the producer arrives. The idempotency insert is computed first (a
::  re-post leaves the maps unchanged), then the FK check gates acceptance: a
::  row that is present-but-dangling is still reported stuck, not silently
::  accepted - the %stuck branch discards new-drinks entirely.
::
++  apply-drink
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag) fac=catalog-fact drk=drink]
  ^-  apply-result
  =/  new-drinks  ?:  (~(has by drinks) id.drk)
                     drinks
                     (~(put by drinks) id.drk drk)
  ?:  (~(has by producers) producer-id.drk)
    [%applied fact=fac producers=producers drinks=new-drinks tags=tags]
  [%stuck reason='no such producer']
::
::  apply-tag: store one tag fact. Tags are global and never merged
::  (design.md §5), so a tag fact is always applicable: store it, idempotent
::  on re-post.
::
++  apply-tag
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag) fac=catalog-fact tg=tag]
  ^-  apply-result
  =/  new-tags  ?:  (~(has by tags) id.tg)
                  tags
                  (~(put by tags) id.tg tg)
  [%applied fact=fac producers=producers drinks=drinks tags=new-tags]
::
::  apply-one: apply one fact to the maps. %applied carries the updated
::  maps; %stuck carries the reason (dangling FK). The dispatch is a ?+ over
::  the fact head; each branch extracts the row (so the payload narrows to the
::  concrete row type) and calls the per-kind arm with it.
::
++  apply-one
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag) fac=catalog-fact]
  ^-  apply-result
  ::  The row is extracted with +.fac inside each branch. The $% payload does
  ::  not narrow on its own (q.fac is a -find), so the branch rebinds it with
  ::  an explicit row type; the per-kind arm then takes the typed row.
  ::  catalog-fact is a $% with exactly these three heads, so ?- (no default)
  ::  is the exhaustive switch - a fourth head would be a mint-lost. (?+ with
  ::  a crash default is mint-vain: the default is unreachable.)
  ?-    -.fac
      %producer
    (apply-producer producers drinks tags fac prod=+.fac)
  ::
      %drink
    (apply-drink producers drinks tags fac drk=+.fac)
  ::
      %tag
    (apply-tag producers drinks tags fac tg=+.fac)
  ==
::
::  apply-facts: fold apply-one over a list. Applied rows carry the updated
::  maps; stuck rows are collected as pending-fact rows with their reason
::  (the never-drop rule). The fold is order-independent for the converged
::  state: each row's application depends only on its own FKs, and the FKs
::  are re-checked on every retry, so a list applied in any order reaches
::  the same maps once every row's prerequisites are present.
::
++  apply-facts
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag) facts=(list catalog-fact)]
  ^-  apply-facts-result
  =/  stuck  `(list pending-fact)`~
  |-
  ^-  apply-facts-result
  ?~  facts
    [producers=producers drinks=drinks tags=tags stuck=stuck]
  =/  res  (apply-one producers drinks tags i.facts)
  ::  apply-result is a $% with exactly these two heads, so ?- (no default)
  ::  is the exhaustive switch. Field access is field-first (producers.res),
  ::  the Hoon convention - value-first (res.producers) is a -find. Each
  ::  branch is a single expression (a $(...) multi-limb update).
  ?-    -.res
      %applied
    $(facts t.facts, producers producers.res, drinks drinks.res, tags tags.res)
      %stuck
    $(facts t.facts, stuck :_(stuck [reason=reason.res fac=i.facts]))
  ==
::
::  catalog-page: the whole catalog as a list of facts - the bootstrap page a
::  seed gifts to a new ship (poke-and-push bootstrap, design.md §4). Fold
::  the three maps (producers, drinks, tags) into one list, each row as a
::  catalog-fact. Producers first (they are the FK target of drinks), then
::  drinks, then tags - the order lets the receiving ship apply the page in
::  one pass with no dangling FK (a drink's producer is already present).
::
++  catalog-page
  |=  [producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag)]
  ::  cast to the explicit list type, not the bare name: the arm name
  ::  catalog-page shadows the +$ mold of the same name (both face-stripped),
  ::  so ^-  catalog-page would resolve to the arm. (list catalog-fact) is the
  ::  mold's own definition and does not collide.
  ^-  (list catalog-fact)
  =/  page  `(list catalog-fact)`~
  ::  producers first: the FK target of drinks, so a drink applied after its
  ::  producer is never dangling.
  =/  page  (weld page (turn ~(val by producers) |=(prod=producer `catalog-fact`[%producer prod])))
  ::  then drinks: their producers are already in the page above.
  =/  page  (weld page (turn ~(val by drinks) |=(drk=drink `catalog-fact`[%drink drk])))
  ::  then tags: global, no FK.
  (weld page (turn ~(val by tags) |=(tg=tag `catalog-fact`[%tag tg])))
--
