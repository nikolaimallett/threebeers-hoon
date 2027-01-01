::  /sur/replication.hoon - the catalog replication wire shapes (M2).
::
::  What rides replication (design.md §4): catalog rows - producers, drinks,
::  tags. Check-ins ride to followers only once follows exist (M3), so they
::  are not in this union yet.
::
::  A catalog-fact is one row: a head-tagged cell naming the kind and
::  carrying the row. Rows are append-only with client-generated ids;
::  deletes are tombstones (drink.active / merged-into), merges are
::  merged-into pointers. The wire shape is the same as the state shape -
::  there is no separate transfer form for catalog rows (unlike checkin-tag,
::  which explodes a set into rows).
::
::  The mark on the wire for a single fact is %catalog-fact (mar/catalog-fact):
::  a custom mark keeps the vase intact across the wire, so the subscriber
::  decodes it with !< catalog-fact q.cage.sign - no cue-and-cast. The
::  bootstrap page is pushed poke-and-push (a %poke answered by the seed
::  gifting one %catalog-fact per row on the replication subscription path);
::  nothing remote-scries a page (design.md §12.8).
::  (docs/upstream/build-on-urbit/app-school/8-subscriptions.md).
::
::  apply-result / apply-facts-result / pending-fact are the shapes the pure
::  apply rules (lib/replication) return and the state queue stores. They
::  live here so both the library and the agent see one definition.
::
/-  *drink
/-  *producer
/-  *tag
|%
::
::  catalog-fact: one replicated catalog row.
::
+$  catalog-fact
  $%  [%producer producer]
      [%drink drink]
      [%tag tag]
  ==
::
::  catalog-page: the full catalog as a list of facts (the bootstrap page a
::  seed pushes to a new ship, poke-and-push - design.md §4).
::
+$  catalog-page
  (list catalog-fact)
::
::  pending-fact: a row that could not be applied yet, held in the state's
::  pending queue with the reason it is stuck (the federation never-drop
::  rule, design.md §6). reason is shown, never silently dropped; fac is
::  retried when its prerequisites land.
::
+$  pending-fact
  $:  reason=@t
      fac=catalog-fact
  ==
::
::  apply-result: the outcome of applying one fact. %applied carries the
::  updated maps and %fact (the fact applied, for the publish leg); %stuck
::  carries the reason the row could not be applied (a dangling foreign
::  key, e.g. a drink whose producer has not arrived).
::
+$  apply-result
  $%  [%applied fact=catalog-fact producers=(map @ producer) drinks=(map @ drink) tags=(map @ tag)]
      [%stuck reason=@t]
  ==
::
::  apply-facts-result: the outcome of applying a list of facts (a bootstrap
::  page or a pending-queue retry). The maps carry every row that applied;
::  stuck collects the rows that could not, each with its reason, to be
::  queued and retried.
::
+$  apply-facts-result
  $:  producers=(map @ producer)
      drinks=(map @ drink)
      tags=(map @ tag)
      stuck=(list pending-fact)
  ==
--