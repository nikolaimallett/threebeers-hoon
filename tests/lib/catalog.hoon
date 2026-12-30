::  /tests/lib/catalog.hoon - unit tests for the catalog write rules.
::
::  These pin the create/edit contract: name rules, duplicate refusal,
::  dangling-FK refusal, merged-row refusal, and the edit no-op allowance.
::  Each refusal is a `!!` crash with a `~|` reason; each success stamps
::  updated-at and normalizes the name through the shared dedupe routine.
::
::  Actions are built with literal client-generated ids so a producer can be
::  seeded by `put-producer` and then edited by `amend-producer`; rows are
::  seeded with `producer`[...] values for the dangling-FK and merged cases.
::
::  The write arms take one cell sample, so calls use the irregular form.
::  Refusals are trapped with `expect-fail`, which expects a crash.
::
::  updated-at is a direct field of the row mold; access it as `updated-at.row`.
::
::  Store maps are (map @ producer) / (map @ drink) built with malt. The
::  nested `~(put by ~(put by ...))` form does not evaluate under the
::  -build-file thread (mull-grow), so each put is bound with =+ first.
::
/-  *catalog, *drink, *producer
/+  *test, *dedupe, *catalog
|%
++  author  ~zod
::
++  at  ~2023.1.1
::
++  producers
  ^-  (map @ producer)
  (malt `(list [@ producer])`~)
::
++  drinks
  ^-  (map @ drink)
  (malt `(list [@ drink])`~)
::
++  seeded-producer
  ^-  producer
  (new-producer '1' 'Miller Lite' %brewery ~ ~ author at)
::
++  seeded-drink
  ^-  drink
  (new-drink '1' 'Cascade' '1' %beer ~ ~ ~ ~ ~ author at)
::
++  merged-producer
  ^-  producer
  `producer`['1' 'Miller Lite' 'miller lite' %brewery ~ ~ author at (some at) (some '2')]
::
++  test-create-producer-stamps-fields
  =+  row=(put-producer producers (create-producer '1' 'Miller Lite' %brewery ~ ~) author at)
  %+  expect-eq
    !>  (some at)
    !>  updated-at.row
::
++  test-create-producer-empty-name-refused
  (expect-fail |.((put-producer producers (create-producer '1' '' %brewery ~ ~) author at)))
::
++  test-create-producer-dup-name-refused
  =+  with-one=(~(put by producers) '1' seeded-producer)
  (expect-fail |.((put-producer with-one (create-producer '2' 'miller lite' %cidery ~ ~) author at)))
::
++  test-edit-producer-allows-own-id
  =+  with-one=(~(put by producers) '1' seeded-producer)
  =+  row=(amend-producer with-one (edit-producer '1' 'miller lite' %brewery ~ ~) at)
  %+  expect-eq
    !>  (some at)
    !>  updated-at.row
::
++  test-edit-producer-dup-name-refused
  =+  with-one=(~(put by producers) '1' seeded-producer)
  =+  with-two=(~(put by with-one) '2' (new-producer '2' 'Sierra Nevada' %cidery ~ ~ author at))
  (expect-fail |.((amend-producer with-two (edit-producer '2' 'Miller Lite' %cidery ~ ~) at)))
::
++  test-edit-producer-merged-row-refused
  =+  with-merged=(~(put by producers) '1' merged-producer)
  (expect-fail |.((amend-producer with-merged (edit-producer '1' 'miller lite' %brewery ~ ~) at)))
::
++  test-create-drink-dangling-producer-refused
  (expect-fail |.((put-drink producers drinks (create-drink '1' 'Cascade' '2' %beer ~ ~ ~ ~ ~) author at)))
::
++  test-create-drink-own-producer-stamps
  =+  with-one=(~(put by producers) '1' seeded-producer)
  =+  row=(put-drink with-one drinks (create-drink '1' 'Cascade' '1' %beer ~ ~ ~ ~ ~) author at)
  %+  expect-eq
    !>  (some at)
    !>  updated-at.row
::
++  test-edit-drink-dangling-producer-refused
  =+  with-drink=(~(put by drinks) '1' seeded-drink)
  (expect-fail |.((amend-drink producers with-drink (edit-drink '1' 'Cascade' '2' %beer ~ ~ ~ ~ ~) at)))
::
++  test-edit-drink-own-producer-stamps
  =+  with-producer=(~(put by producers) '1' seeded-producer)
  =+  with-drink=(~(put by drinks) '1' seeded-drink)
  =+  row=(amend-drink with-producer with-drink (edit-drink '1' 'cascade' '1' %beer ~ ~ ~ ~ ~) at)
  %+  expect-eq
    !>  (some at)
    !>  updated-at.row
::
++  test-valid-rating-none-allowed
  %+  expect-eq
    !>  %.y
    !>  (valid-rating ~)
::
++  test-valid-rating-floor-allowed
  %+  expect-eq
    !>  %.y
    !>  (valid-rating (some 0))
::
++  test-valid-rating-ceiling-allowed
  %+  expect-eq
    !>  %.y
    !>  (valid-rating (some 10))
::
++  test-valid-rating-over-ceiling-refused
  %+  expect-eq
    !>  %.n
    !>  (valid-rating (some 11))
--