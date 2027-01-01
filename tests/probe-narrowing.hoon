::  /tests/probe-narrowing.hoon - empirical probe for nested gift narrowing.
::
::  RESULT (ship-verified, 2026-12-31): none of the three narrowing strategies
::  resolves the nested gift:ames limb chain. The compiler will not narrow a
::  union nested one level below the subject's own union head, no matter how
::  the head is tested:
::
::    A. ?=([%ames *] sig) then ?=([%tune *] gift)  ->  -find.q.sig / find-fork
::    B. ?+ sig  [%ames [%tune *]]                   ->  -find.q.q.q.sig
::    C. ?& (?=([%ames *] sig) ?=([%tune *] q.sig))  ->  build error at the ?&
::
::  The wut.md narrowing rule (branch specialization fires only when a ?= tests
::  a leg of the subject) does not extend to a leg-of-a-leg. The head-only
::  ?=([%ames *] sig) narrows the sign-arvo union but leaves q.sig as the
::  untouchable gift:ames fork; a second ?= on it is itself a -find.
::
::  The only shape the compiler accepts is the one already in the agent's
::  %bind-foo branch: a head-only ?=([%ames *] sign-arvo) with NO limb access
::  into the gift (the committed baseline logs -.sign-arvo and moves the
::  phase). Decoding the %tune gift's (unit roar) needs the gift:ames union
::  exposed as a nameable face, which the standalone desk does not have
::  (gift:ames is a jael/ames face, not vendored). That is the blocker the
::  probe was written to find; it is recorded here so the next pass does not
::  re-derive it.
::
::  Mock shape (all from vendored docs):
::    sign-arvo = $% [%ames gift:ames] ...
::    gift:ames = $% [%tune spar roar=(unit roar)] ...   (a $% union)
::    spar      = [ship path]
::    roar      = [dat=[path (unit cask)] syg=(map ship ...)]
::    cask      = [mark noun]
::
::  Each strategy below is a gate taking a sign-arvo and returning the decoded
::  page (a catalog-page) it extracts, or ~ on failure. The build is the
::  probe: an arm that compiles resolves the limb; one that -finds does not.
::
::  Run with: -test /=threebeers=/tests/probe-narrowing ~
::
/-  *replication, *drink, *producer, *state
/+  *test
|%
::
::  mock-page: the empty catalog page the mock cask carries.
::
++  mock-page
  ^-  catalog-page
  (malt `(list catalog-fact)`~)
::
::  mock-sign-arvo: the full sign-arvo wrapping the %tune gift.
::  gift:ames = [%tune [~zod /g/x/0/threebeers//1/catalog] (some roar)]
::  roar = [dat=[/catalog (some [%noun mock-page])] syg=~]
::
++  mock-sign-arvo
  ^-  sign-arvo
  [%ames [%tune [~zod /g/x/0/threebeers//1/catalog] (some [[/catalog (some [%noun mock-page])] ~])]]
::
::  probe-a: head-only ?= on the vane, typed =/ cast of the gift, ?= on the
::  gift head. Does the typed cast retype the nested union?  (RESULT: no.)
::
++  probe-a-typed-cast
  |=  sig=sign-arvo
  ^-  (unit catalog-page)
  ?.  ?=([%ames *] sig)
    ~
  =/  gift  ^-  ?  q.sig
  ?.  ?=([%tune *] gift)
    ~
  ::  gift narrowed to [%tune spar (unit roar)]; roar-unit is q.q.gift
  ?~  q.q.gift
    ~
  =/  roar  u.q.q.gift
  =/  dat  p.roar
  ?~  q.dat
    ~
  =/  cask  u.q.dat
  ?.  =(%noun p.cask)
    ~
  (some !<(catalog-page q.cask))
::
::  probe-b: full-shape ?+ with [%ames [%tune *]].  (RESULT: no.)
::
++  probe-b-full-shape
  |=  sig=sign-arvo
  ^-  (unit catalog-page)
  ?+    sig  ~
      [%ames [%tune *]]
    ::  full shape matched; roar-unit is q.q.q.sig
    ?~  q.q.q.sig
      ~
    =/  roar  u.q.q.q.sig
    =/  dat  p.roar
    ?~  q.dat
      ~
    =/  cask  u.q.dat
    ?.  =(%noun p.cask)
      ~
    (some !<(catalog-page q.cask))
  ==
::
::  probe-c: ?& conjunction of the two ?= tests.  (RESULT: no.)
::
++  probe-c-conjunction
  |=  sig=sign-arvo
  ^-  (unit catalog-page)
  ?.  ?&  ?=([%ames *] sig)
          ?=([%tune *] q.sig)
      ==
    ~
  ::  both tests passed; roar-unit is q.q.q.sig
  ?~  q.q.q.sig
    ~
  =/  roar  u.q.q.q.sig
  =/  dat  p.roar
  ?~  q.dat
    ~
  =/  cask  u.q.dat
  ?.  =(%noun p.cask)
    ~
  (some !<(catalog-page q.cask))
::
++  test-probe-a
  %+  expect-eq
    !>  (some mock-page)
    !>  (probe-a-typed-cast mock-sign-arvo)
::
++  test-probe-b
  %+  expect-eq
    !>  (some mock-page)
    !>  (probe-b-full-shape mock-sign-arvo)
::
++  test-probe-c
  %+  expect-eq
    !>  (some mock-page)
    !>  (probe-c-conjunction mock-sign-arvo)
--