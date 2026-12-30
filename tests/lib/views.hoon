::  /tests/lib/views.hoon - unit tests for the read-side queries.
::
::  These pin the read-surface contract (flows.md): the timeline is the
::  ship's own live check-ins newest-first, tombstoned rows are hidden from
::  every surface, the profile stats count check-ins and unique drinks, the
::  search is a prefix query over drinks + producers by name-norm, the
::  tag-filtered checkin list narrows to check-ins carrying a tag, and the
::  activity grid counts check-ins per day.
::
::  Store maps are (map @ checkin) / (map @ drink) / (map @ producer) /
::  (map @ tag) built with malt; the nested `~(put by ~(put by ...))` form
::  does not evaluate under the -build-file thread (mull-grow), so each put
::  is bound with =+ first. Row ids with @ aura are hex literals ('0x1').
::
::  The checkin row is built with new-checkin (lib/catalog) so the seeded
::  rows carry the same field shape the write rules produce; the rating is
::  the doubled half-step (0-10, 0 is the floor). Tombstones are built by
::  flipping deleted on a copy of the row with the = update sugar.
::
::  day-num is probed against +yell: a $tarp's d field is the absolute day
::  number, so two check-ins on the same day share a day-num and different
::  days never collide (lib/views.hoon).
::
/-  *checkin
/-  *drink
/-  *producer
/-  *tag
/+  *test, *dedupe, *catalog, *views
|%
++  author  ~zod
::
++  at  ~2023.1.1
::
++  checkins
  ^-  (map @ checkin)
  (malt `(list [@ checkin])`~)
::
++  drinks
  ^-  (map @ drink)
  (malt `(list [@ drink])`~)
::
++  producers
  ^-  (map @ producer)
  (malt `(list [@ producer])`~)
::
++  tags
  ^-  (map @ tag)
  (malt `(list [@ tag])`~)
::
++  other-ship  ~bud
::
++  seeded-drink
  ^-  drink
  (new-drink '0x1' 'Cascade' '0x1' %beer ~ ~ ~ ~ ~ author at)
::
++  seeded-producer
  ^-  producer
  (new-producer '0x1' 'Sierra Nevada' %brewery ~ ~ author at)
::
++  seeded-checkin
  ^-  checkin
  (new-checkin '0x1' author '0x1' ~ ~ ~ at)
::
++  tombstoned-checkin
  ^-  checkin
  =/  row  (new-checkin '0x2' author '0x1' ~ ~ ~ at)
  row(deleted %.y)
::
++  checkin-with-tag
  ^-  checkin
  (new-checkin '0x2' author '0x1' ~ ~ ~ at)
::
++  test-live-checkins-hides-tombstone
  =+  with-row=(~(put by checkins) '0x1' seeded-checkin)
  =+  with-tomb=(~(put by with-row) '0x2' tombstoned-checkin)
  %+  expect-eq
    !>  1
    !>  (lent (live-checkins with-tomb))
::
++  test-live-checkins-empty
  %+  expect-eq
    !>  0
    !>  (lent (live-checkins checkins))
::
++  test-timeline-newest-first
  =+  older=(new-checkin '0x1' author '0x1' ~ ~ ~ ~2023.1.1)
  =+  newer=(new-checkin '0x2' author '0x1' ~ ~ ~ ~2023.6.1)
  =+  with-older=(~(put by checkins) '0x1' older)
  =+  with-both=(~(put by with-older) '0x2' newer)
  %+  expect-eq
    !>  ~[newer older]
    !>  (timeline with-both author)
::
++  test-checkin-count
  =+  with-row=(~(put by checkins) '0x1' seeded-checkin)
  %+  expect-eq
    !>  1
    !>  (checkin-count with-row author)
::
++  test-checkin-count-excludes-other-ship
  =+  theirs=(new-checkin '0x1' other-ship '0x1' ~ ~ ~ at)
  =+  with-theirs=(~(put by checkins) '0x1' theirs)
  %+  expect-eq
    !>  0
    !>  (checkin-count with-theirs author)
::
++  test-unique-drinks
  =+  a=(new-checkin '0x1' author '0x1' ~ ~ ~ at)
  =+  b=(new-checkin '0x2' author '0x1' ~ ~ ~ ~2023.2.1)
  =+  with-a=(~(put by checkins) '0x1' a)
  =+  with-b=(~(put by with-a) '0x2' b)
  %+  expect-eq
    !>  1
    !>  (unique-drinks with-b author)
::
++  test-unique-drinks-distinct
  =+  a=(new-checkin '0x1' author '0x1' ~ ~ ~ at)
  =+  b=(new-checkin '0x2' author '0x2' ~ ~ ~ at)
  =+  with-a=(~(put by checkins) '0x1' a)
  =+  with-b=(~(put by with-a) '0x2' b)
  %+  expect-eq
    !>  2
    !>  (unique-drinks with-b author)
::
++  test-drink-checkins
  =+  with-row=(~(put by checkins) '0x1' seeded-checkin)
  %+  expect-eq
    !>  1
    !>  (lent (drink-checkins with-row '0x1'))
::
++  test-drink-checkins-excludes-tombstone
  =+  with-row=(~(put by checkins) '0x1' seeded-checkin)
  =+  with-tomb=(~(put by with-row) '0x2' tombstoned-checkin)
  %+  expect-eq
    !>  1
    !>  (lent (drink-checkins with-tomb '0x1'))
::
++  test-drink-stats-count-and-avg
  =+  rated=(new-checkin '0x1' author '0x1' (some 6) ~ ~ at)
  =+  with-row=(~(put by checkins) '0x1' rated)
  %+  expect-eq
    !>  [count=1 avg-rating=(some 6)]
    !>  (drink-stats with-row '0x1')
::
++  test-drink-stats-no-rating
  =+  with-row=(~(put by checkins) '0x1' seeded-checkin)
  %+  expect-eq
    !>  [count=1 avg-rating=~]
    !>  (drink-stats with-row '0x1')
::
++  test-sum-ratings
  =+  a=(new-checkin '0x1' author '0x1' (some 4) ~ ~ at)
  =+  b=(new-checkin '0x2' author '0x1' (some 6) ~ ~ at)
  =+  with-a=(~(put by checkins) '0x1' a)
  =+  with-b=(~(put by with-a) '0x2' b)
  %+  expect-eq
    !>  10
    !>  (sum-ratings (live-checkins with-b))
::
++  test-producer-drinks
  =+  with-producer=(~(put by producers) '0x1' seeded-producer)
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  %+  expect-eq
    !>  1
    !>  (lent (producer-drinks with-drink '0x1'))
::
++  test-prefix-match
  %+  expect-eq
    !>  %.y
    !>  (prefix-match 'mill' 'miller lite')
::
++  test-prefix-match-no
  %+  expect-eq
    !>  %.n
    !>  (prefix-match 'lite' 'miller lite')
::
++  test-search-drinks
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  res=(search with-drink producers 'casc')
  %+  expect-eq
    !>  [drinks=~[seeded-drink] producers=~]
    !>  res
::
++  test-tag-checkins
  =+  with-row=(~(put by checkins) '0x2' checkin-with-tag)
  =+  checkin-tags=(~(put by `(map @ (set @))`~) '0x2' (~(put in `(set @)`~) (tag-id 'hazy')))
  %+  expect-eq
    !>  1
    !>  (lent (tag-checkins with-row checkin-tags (tag-id 'hazy')))
::
++  test-day-num-same-day
  %+  expect-eq
    !>  (day-num ~2023.1.1)
    !>  (day-num ~2023.1.1..12.0.0..0000)
::
++  test-day-num-different-day
  =/  day-num-a=@ud  (day-num ~2023.1.1)
  =/  day-num-b=@ud  (day-num ~2023.1.2)
  %+  expect-eq
    !>  %.n
    !>  =(day-num-a day-num-b)
::
++  test-activity-grid
  =+  a=(new-checkin '0x1' author '0x1' ~ ~ ~ ~2023.1.1)
  =+  b=(new-checkin '0x2' author '0x1' ~ ~ ~ ~2023.1.1)
  =+  with-a=(~(put by checkins) '0x1' a)
  =+  with-b=(~(put by with-a) '0x2' b)
  %+  expect-eq
    !>  ~[[day=(day-num ~2023.1.1) count=2]]
    !>  (activity-grid with-b author)
--