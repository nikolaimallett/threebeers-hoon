::  /tests/lib/dedupe.hoon - unit tests for the catalog dedupe routine.
::
::  name-norm is the one normalization every catalog write shares, so these
::  pin its contract: ASCII-lowercase, keep alnum + space, collapse runs, trim.
::  The find-dup-* arms are the one dedupe check create/merge/import call, so
::  these pin the merge/inactive skip rules: a merged or (for drinks) inactive
::  row never counts as a duplicate, and a drink duplicate is scoped to its
::  producer. find-dup-tag has no merge/inactive concept (tags are global and
::  never merged), so a name match is always a duplicate.
::
/-  *drink
/-  *producer
/-  *tag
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
++  tags
  ^-  (map @ tag)
  (malt `(list [@ tag])`~)
::
++  seeded-producer
  ^-  producer
  (new-producer '1' 'Miller Lite' %brewery ~ ~ author at)
::
++  merged-producer
  ^-  producer
  `producer`['1' 'Miller Lite' 'miller lite' %brewery ~ ~ author at (some at) (some '2')]
::
++  seeded-drink
  ^-  drink
  (new-drink '1' 'Cascade' '1' %beer ~ ~ ~ ~ ~ author at)
::
++  inactive-drink
  ^-  drink
  `drink`['2' 'Sierra Nevada' 'sierra nevada' '1' %beer ~ ~ ~ ~ ~ author at (some at) ~ %.n]
::
++  merged-drink
  ^-  drink
  `drink`['3' 'Heady Topper' 'heady topper' '1' %beer ~ ~ ~ ~ ~ author at (some at) (some '4') %.y]
::
++  seeded-tag
  ^-  tag
  `tag`['1' 'hazy' 'hazy' author at]
::
++  test-name-norm-lowercase
  %+  expect-eq
    !>  'miller lite'
    !>  (name-norm 'Miller Lite')
++  test-name-norm-collapse
  %+  expect-eq
    !>  'brewery co'
    !>  (name-norm 'BREWERY  Co')
++  test-name-norm-punctuation
  %+  expect-eq
    !>  'hello world 123'
    !>  (name-norm 'Hello   World 123!')
::
++  test-find-dup-producer-match
  =+  with-one=(~(put by producers) '1' seeded-producer)
  %+  expect-eq
    !>  (some '1')
    !>  (find-dup-producer with-one 'miller lite')
++  test-find-dup-producer-skip-merged
  =+  with-merged=(~(put by producers) '1' merged-producer)
  %+  expect-eq
    !>  ~
    !>  (find-dup-producer with-merged 'miller lite')
++  test-find-dup-drink-match
  =+  with-one=(~(put by drinks) '1' seeded-drink)
  %+  expect-eq
    !>  (some '1')
    !>  (find-dup-drink with-one '1' 'cascade')
++  test-find-dup-drink-skip-inactive
  =+  with-inactive=(~(put by drinks) '2' inactive-drink)
  %+  expect-eq
    !>  ~
    !>  (find-dup-drink with-inactive '1' 'sierra nevada')
++  test-find-dup-drink-skip-merged
  =+  with-merged=(~(put by drinks) '3' merged-drink)
  %+  expect-eq
    !>  ~
    !>  (find-dup-drink with-merged '1' 'heady topper')
++  test-find-dup-drink-scoped-to-producer
  =+  with-one=(~(put by drinks) '1' seeded-drink)
  %+  expect-eq
    !>  ~
    !>  (find-dup-drink with-one '2' 'cascade')
++  test-find-dup-tag-match
  =+  with-one=(~(put by tags) '1' seeded-tag)
  %+  expect-eq
    !>  (some '1')
    !>  (find-dup-tag with-one 'hazy')
--