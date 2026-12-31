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
::  The check-in rules (M1) extend this file: new-checkin builds the row,
::  put-checkin enforces the create contract (drink FK, rating bounds, tag
::  count cap), and the tag rules resolve a raw tag name to an id, creating a
::  global tag when it does not exist. Deletes are tombstones:
::  tombstone-checkin flips deleted and refuses a non-owner (owner-only).
::
::  Tag ids are derived from the tag name with +shax, so the same name always
::  yields the same id on every ship - the idempotent-import dedupe key
::  (design.md §5) and the cross-ship convergence key for tags.
::
::  Style: every condition is a nested ?: (like lib/dedupe); the tag loops
::  recurse with $(rows t.rows, ...) multi-limb updates.
::
/-  *catalog, *checkin, *checkin-action, *drink, *profile, *producer, *settings-action, *tag
/+  *dedupe
|%
++  valid-name
  |=  raw=@t
  ^-  ?
  !=((name-norm raw) '')
::
++  valid-tag-name
  |=  raw=@t
  ^-  ?
  =/  norm=@t  (name-norm raw)
  ?:  =(norm '')
    %.n
  ?:  (gth (met 3 norm) 128)
    %.n
  %.y
::
++  valid-rating
  |=  rating=(unit @ud)
  ^-  ?
  ?~  rating
    %.y
  ?:  (gth u.rating 10)
    %.n
  %.y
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
  ?:  !(valid-name name.act)
    ~|  "producer name is empty"  !!
  ?:  (~(has by producers) id.act)
    ~|  "producer id already exists"  !!
  =/  dup  (find-dup-producer producers (name-norm name.act))
  ?~  dup
    (new-producer id.act name.act kind.act location.act notes.act author at)
  ~|  "producer name already exists"  !!
::
++  put-drink
  |=  [producers=(map @ producer) drinks=(map @ drink) act=create-drink author=@p at=@da]
  ^-  drink
  ?:  !(valid-name name.act)
    ~|  "drink name is empty"  !!
  ?:  (~(has by drinks) id.act)
    ~|  "drink id already exists"  !!
  ?:  !(~(has by producers) producer-id.act)
    ~|  "no such producer"  !!
  =/  dup  (find-dup-drink drinks producer-id.act (name-norm name.act))
  ?~  dup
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
::
++  tag-id
  |=  raw=@t
  ^-  @
  (shax raw)
::
++  resolve-tags
  |=  [tags=(map @ tag) raws=(list @t) author=@p at=@da]
  ^-  (map @ tag)
  =/  rows  raws
  |-
  ^-  (map @ tag)
  ?~  rows
    tags
  =/  norm  (name-norm i.rows)
  =/  dup  (find-dup-tag tags norm)
  ?~  dup
    =/  id  (tag-id i.rows)
    =/  row  `tag`[id i.rows norm author at]
    $(rows t.rows, tags (~(put by tags) id row))
  $(rows t.rows, tags tags)
::
++  resolve-ids
  |=  [tags=(map @ tag) raws=(list @t)]
  ^-  (set @)
  =/  rows  raws
  =/  ids  `(set @)`~
  |-
  ^-  (set @)
  ?~  rows
    ids
  =/  norm  (name-norm i.rows)
  =/  dup  (find-dup-tag tags norm)
  ?~  dup
    $(rows t.rows, ids (~(put in ids) (tag-id i.rows)))
  $(rows t.rows, ids (~(put in ids) u.dup))
::
++  new-checkin
  |=  [id=@ user-id=@p drink-id=@ rating=(unit @ud) note=(unit @t) venue=(unit @t) at=@da]
  ^-  checkin
  `checkin`[id user-id drink-id rating note venue at at %.n ~ ~]
::
++  all-tags-valid
  |=  raws=(list @t)
  ^-  ?
  =/  rows  raws
  |-
  ?~  rows
    %.y
  ?:  (valid-tag-name i.rows)
    $(rows t.rows)
  %.n
::
++  put-checkin
  |=  [checkins=(map @ checkin) drinks=(map @ drink) tags=(map @ tag) act=checkin-action author=@p at=@da]
  ^-  resolved-checkin
  ?-  -.act
      %create-checkin
    ?:  (~(has by checkins) id.act)
      ~|  "checkin id already exists"  !!
    ?:  (gth (lent tags.act) 20)
      ~|  "too many tags"  !!
    ?.  (all-tags-valid tags.act)
      ~|  "tag name is empty or too long"  !!
    ?.  (~(has by drinks) drink-id.act)
      ~|  "no such drink"  !!
    ?.  (valid-rating rating.act)
      ~|  "rating out of range"  !!
    ::  resolve the tag map first, then the ids against the resolved map: a
    ::  check-in posting two raw names that normalize equal must collapse to
    ::  one id, not two (one tag per name_norm, design.md §5).
    =/  tag-map  (resolve-tags tags tags.act author at)
    =/  tag-ids  (resolve-ids tag-map tags.act)
    =/  row  (new-checkin id.act author drink-id.act rating.act note.act venue.act at)
    `resolved-checkin`[tag-map tag-ids row]
  ::
      %delete-checkin
    ~|  "put-checkin called with a delete"  !!
  ==
::
++  tombstone-checkin
  |=  [checkins=(map @ checkin) act=checkin-action author=@p]
  ^-  checkin
  ?-  -.act
      %create-checkin
    ~|  "tombstone-checkin called with a create"  !!
  ::
      %delete-checkin
    =/  old  (~(get by checkins) id.act)
    ?~  old
      ~|  "no such checkin"  !!
    =/  row  u.old
    ?:  !=(user-id.row author)
      ~|  "not your checkin"  !!
    `checkin`[id.row user-id.row drink-id.row rating.row note.row venue.row created-at.row logged-at.row %.y imported-from.row source-checkin-id.row]
  ==
::
++  settings-update-display-name
  |=  [prof=profile name=@t]
  ^-  profile
  ?:  !(valid-name name)
    ~|  "display name is empty"  !!
  [ship.prof display-name=(some name) private.prof created-at.prof]
::
++  settings-toggle-private
  |=  prof=profile
  ^-  profile
  [ship.prof display-name.prof private=!private.prof created-at.prof]
--