::  /lib/catalog.hoon - pure catalog write rules (M1).
::
::  Row construction and the create/edit refusal rules live here, away from
::  the ship and the vase, so the poke layer stays thin and the same rules
::  are unit-testable. Every create/edit runs the centralized dedupe routine
::  (lib/dedupe); refusals are crashes, so Gall nacks the poke with the
::  reason in the trace (design.md §6). The nack carries a reason only -
::  never data - per app-school/6-pokes.
::
::  updated-at is stamped on create and bumped on edit (design.md §5); the
::  merge arms added in the merge commit stamp it on both rows too. An edit
::  that moves a drink to a missing producer is as dangling as a create that
::  does, so the FK refusal applies to both.
::
::  valid-rating pins the check-in rating contract (design.md §5): the doubled
::  half-step is 0-10 (0 is the floor, 10 == 5.0), ~ is none. The check-in
::  write path (M1) calls this before storing a rating; a rating outside
::  0-10 is a refusal, not a stored value.
::
/-  *catalog
/-  *drink
/-  *producer
/+  *dedupe
|%
++  valid-name
  |=  raw=@t
  ^-  ?
  !=((name-norm raw) '')
::
++  valid-rating
  |=  rating=(unit @ud)
  ^-  ?
  ?~  rating  %.y            ::  ~ is none - always valid
  (lte u.rating 10)          ::  0-10 doubled half-step; 0 is the floor
::
++  new-producer
  |=  [id=@ name=@t kind=kind location=(unit @t) notes=(unit @t) author=@p at=@da]
  ^-  producer
  `producer`[id name (name-norm name) kind location notes author at (some at) ~]
::
++  new-drink
  |=  [id=@ name=@t producer-id=@ category=category style=(unit @t) abv=(unit @rd) vintage=(unit @ud) details=(unit @t) notes=(unit @t) author=@p at=@da]
  ^-  drink
  `drink`[id name (name-norm name) producer-id category style abv vintage details notes author at (some at) ~ %.y]
::
++  amended-producer
  |=  [old=producer name=@t kind=kind location=(unit @t) notes=(unit @t) at=@da]
  ^-  producer
  `producer`[id.old name (name-norm name) kind location notes created-by.old created-at.old (some at) merged-into.old]
::
++  amended-drink
  |=  [old=drink name=@t producer-id=@ category=category style=(unit @t) abv=(unit @rd) vintage=(unit @ud) details=(unit @t) notes=(unit @t) at=@da]
  ^-  drink
  `drink`[id.old name (name-norm name) producer-id category style abv vintage details notes created-by.old created-at.old (some at) merged-into.old active.old]
::
++  put-producer
  |=  [producers=(map @ producer) act=create-producer author=@p at=@da]
  ^-  producer
  =/  norm  (name-norm name.act)
  ?:  !(valid-name name.act)
    ~|  "producer name is empty"  !!
  ?:  (~(has by producers) id.act)
    ~|  "producer id already exists"  !!
  ?~  dup=(find-dup-producer producers norm)
    (new-producer id.act name.act kind.act location.act notes.act author at)
  ~|  "producer name already exists"  !!
::
++  put-drink
  |=  [producers=(map @ producer) drinks=(map @ drink) act=create-drink author=@p at=@da]
  ^-  drink
  =/  norm  (name-norm name.act)
  ?:  !(valid-name name.act)
    ~|  "drink name is empty"  !!
  ?:  (~(has by drinks) id.act)
    ~|  "drink id already exists"  !!
  ?:  !(~(has by producers) producer-id.act)
    ~|  "no such producer"  !!
  ?~  dup=(find-dup-drink drinks producer-id.act norm)
    (new-drink id.act name.act producer-id.act category.act style.act abv.act vintage.act details.act notes.act author at)
  ~|  "drink name already exists"  !!
::
++  amend-producer
  |=  [producers=(map @ producer) act=edit-producer at=@da]
  ^-  producer
  =/  old  (~(get by producers) id.act)
  ?~  old
    ~|  "no such producer"  !!
  =/  row  u.old
  ?:  !=(~ merged-into.row)
    ~|  "producer is merged"  !!
  ?:  !(valid-name name.act)
    ~|  "producer name is empty"  !!
  =/  dup  (find-dup-producer producers (name-norm name.act))
  ?~  dup
    (amended-producer row name.act kind.act location.act notes.act at)
  ?:  =(id.act u.dup)
    (amended-producer row name.act kind.act location.act notes.act at)
  ~|  "producer name already exists"  !!
::
++  amend-drink
  |=  [producers=(map @ producer) drinks=(map @ drink) act=edit-drink at=@da]
  ^-  drink
  =/  old  (~(get by drinks) id.act)
  ?~  old
    ~|  "no such drink"  !!
  =/  row  u.old
  ?:  !=(~ merged-into.row)
    ~|  "drink is merged"  !!
  ?:  !(valid-name name.act)
    ~|  "drink name is empty"  !!
  ?:  !(~(has by producers) producer-id.act)
    ~|  "no such producer"  !!
  =/  dup  (find-dup-drink drinks producer-id.act (name-norm name.act))
  ?~  dup
    (amended-drink row name.act producer-id.act category.act style.act abv.act vintage.act details.act notes.act at)
  ?:  =(id.act u.dup)
    (amended-drink row name.act producer-id.act category.act style.act abv.act vintage.act details.act notes.act at)
  ~|  "drink name already exists"  !!
--