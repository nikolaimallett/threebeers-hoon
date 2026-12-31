::  /lib/views.hoon - pure read-side queries (M1).
::
::  The read surfaces - timeline, profile, and the detail-page aggregations -
::  are pure functions of the state maps, so they live here, away from the
::  ship and the vase, and are unit-testable like lib/catalog. Every arm takes
::  the pieces it needs from state-0 (sur/state.hoon); the agent's +on-peek
::  wires them up.
::
::  M1 is self-only (flows.md): the timeline shows the poking ship's own
::  check-ins; the profile shows the given ship's. M3 widens the timeline to
::  followed ships and drops private ships from other viewers' surfaces.
::  Tombstoned check-ins are hidden from every surface (design.md).
::
::  Style: every condition is a nested ?: (like lib/dedupe); the map/list
::  loops recurse with $(...) multi-limb updates. Imports are one face per
::  /- line and container refs are unwrapped (~(tap by x), not (~(tap by
::  x))), matching lib/dedupe - the comma-separated /- face list and the
::  wrapped (~(...)) form both failed to build here (-find.$).
::
::  Formula sources (all in docs/upstream/hoon/stdlib): +tap:by 2i,
::  +skip/+skim/+sort 2b, +silt 2l, +wyt:in 2h, +gth 1a. The map has no
::  skip/skim arms, so live-checkins listifies with ~(tap by) first.
::
/-  *checkin
/-  *drink
/-  *producer
|%
+$  search-result
  $:  drinks=(list drink)
      producers=(list producer)
  ==
::
++  live-checkins
  |=  checkins=(map @ checkin)
  ^-  (list checkin)
  =/  rows  ~(tap by checkins)
  =/  live=(list checkin)  ~
  |-
  ?~  rows
    live
  ?:  deleted.q.i.rows
    $(rows t.rows)
  $(rows t.rows, live [q.i.rows live])
::
++  user-checkins
  |=  [checkins=(map @ checkin) ship=@p]
  ^-  (list checkin)
  (skim (live-checkins checkins) |=(c=checkin =(user-id.c ship)))
::
++  timeline
  |=  [checkins=(map @ checkin) ship=@p]
  ^-  (list checkin)
  =/  rows  (user-checkins checkins ship)
  (sort rows |=([a=checkin b=checkin] (gth created-at.a created-at.b)))
::
++  checkin-count
  |=  [checkins=(map @ checkin) ship=@p]
  ^-  @ud
  (lent (user-checkins checkins ship))
::
++  unique-drinks
  |=  [checkins=(map @ checkin) ship=@p]
  ^-  @ud
  =/  ids  (turn (user-checkins checkins ship) |=(c=checkin drink-id.c))
  ~(wyt in (silt ids))
::
++  drink-checkins
  |=  [checkins=(map @ checkin) want-drink-id=@]
  ^-  (list checkin)
  (skim (live-checkins checkins) |=(c=checkin =(drink-id.c want-drink-id)))
::
++  sum-ratings
  |=  rated=(list checkin)
  ^-  @ud
  =/  rows  rated
  =/  sum=@ud  0
  |-
  ^-  @ud
  ?~  rows
    sum
  $(rows t.rows, sum (add sum (need rating.i.rows)))
::
++  drink-stats
  |=  [checkins=(map @ checkin) drink-id=@]
  ^-  [count=@ud avg-rating=(unit @ud)]
  =/  rows  (drink-checkins checkins drink-id)
  =/  rated  (skim rows |=(c=checkin ?~(rating.c %.n %.y)))
  ?:  =(0 (lent rated))
    [(lent rows) ~]
  =/  sum  (sum-ratings rated)
  [(lent rows) (some (div sum (lent rated)))]
::
++  producer-drinks
  |=  [drinks=(map @ drink) producer-id=@]
  ^-  (list drink)
  =/  rows  ~(tap by drinks)
  |-
  ^-  (list drink)
  ?~  rows
    ~
  ?:  =(producer-id producer-id.q.i.rows)
    [q.i.rows $(rows t.rows)]
  $(rows t.rows)
::
++  prefix-match
  |=  [q=@t b=@t]
  ^-  ?
  =/  q-chars  (trip q)
  =/  b-chars  (trip b)
  ?:  (gth (lent q-chars) (lent b-chars))
    %.n
  =(q-chars (scag (lent q-chars) b-chars))
::
++  search
  |=  [drinks=(map @ drink) producers=(map @ producer) q=@t]
  ^-  search-result
  =/  drink-rows  ~(tap by drinks)
  =/  producer-rows  ~(tap by producers)
  =/  matching-drinks=(list drink)  ~
  =/  matching-producers=(list producer)  ~
  |-
  ^-  search-result
  ?~  drink-rows
    ?~  producer-rows
      [matching-drinks matching-producers]
    ?:  (prefix-match q name-norm.q.i.producer-rows)
      $(producer-rows t.producer-rows, matching-producers [q.i.producer-rows matching-producers])
      $(producer-rows t.producer-rows)
  ?:  (prefix-match q name-norm.q.i.drink-rows)
    $(drink-rows t.drink-rows, matching-drinks [q.i.drink-rows matching-drinks])
    $(drink-rows t.drink-rows)
::
++  tag-checkins
  |=  [checkins=(map @ checkin) checkin-tags=(map @ (set @)) tag-id=@]
  ^-  (list checkin)
  =/  rows  (live-checkins checkins)
  =/  with-tag=(list checkin)  ~
  |-
  ^-  (list checkin)
  ?~  rows
    with-tag
  =/  tags=(set @)  (~(gut by checkin-tags) id.i.rows `(set @)`~)
  ?:  (~(has in tags) tag-id)
    $(rows t.rows, with-tag [i.rows with-tag])
    $(rows t.rows)
::
::  day-num converts a check-in's created-at @da into a unique per-day @ud,
::  for the profile's activity grid. It avoids the `date` mold's nested field
::  access (y.a.d / y.yr), which fails to resolve through a limb on this
::  compiler (probed: `year d` compiles, but `y.a.d` is -find). Instead it
::  reads the @da with +yell: a $tarp's `d` field is the absolute day number,
::  so two check-ins on the same day share a day-num and different days never
::  collide. Pure and testable (docs/upstream/hoon/stdlib 3c + 2q).
::
++  day-num
  |=  at=@da
  ^-  @ud
  =/  rip  (yell at)
  d.rip
::
++  activity-grid
  |=  [checkins=(map @ checkin) ship=@p]
  ^-  (list [day=@ud count=@ud])
  =/  rows  (user-checkins checkins ship)
  =/  days  (turn rows |=(c=checkin (day-num created-at.c)))
  =/  counted=(map @ud @ud)  (malt `(list [@ud @ud])`~)
  =/  remaining=(list @ud)  days
  |-
  ^-  (list [day=@ud count=@ud])
  ?~  remaining
    ~(tap by counted)
  =/  cur  (~(gut by counted) i.remaining 0)
  =/  new  (add cur 1)
  =/  updated  (~(put by counted) i.remaining new)
  $(remaining t.remaining, counted updated)
--