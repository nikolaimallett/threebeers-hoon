::  /tests/lib/dedupe.hoon - unit tests for the catalog dedupe routine.
::
::  name-norm is the one normalization every catalog write shares, so these
::  pin its contract: ASCII-lowercase, keep alnum + space, collapse runs, trim.
::
/+  *test, *dedupe
|%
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
--