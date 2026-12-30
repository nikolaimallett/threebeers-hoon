::  /lib/dedupe.hoon - the centralized catalog dedupe routine (design.md §5).
::
::  name-norm is the one normalization every catalog write shares; the
::  find-dup-* arms are the one dedupe check create/merge/import call, so a
::  barcode criterion (M5) is a one-place change later.
::
::  name-norm lowercases with cass (ASCII-only by design), keeps alphanumerics
::  and spaces with skim, then collapses space runs and trims in the trap.
::
::  every condition is a nested ?: - the loobean sugar the compiler rejects
::  here (-find.$) is not used, so the file is all verified runes.
::
/-  *drink
/-  *producer
/-  *tag
|%
++  name-norm
  |=  raw=@t
  ^-  @t
  =/  chars  (cass (trip raw))
  =/  keep-char
    |=  a=@
    ^-  ?
    ?:  =(a ' ')
      %.y
    ?:  (lth a '0')
      %.n
    ?:  (lte a '9')
      %.y
    ?:  (lth a 'a')
      %.n
    ?:  (lte a 'z')
      %.y
    %.n
  =/  kept  (skim chars keep-char)
  =/  out=tape  ~
  |-
  ?~  kept
    (crip (flop out))
  ?:  =(i.kept ' ')
    ?:  =(~ out)
      $(kept t.kept)
      ?~  t.kept
        $(kept t.kept)
        ?:  =(i.t.kept ' ')
          $(kept t.kept)
          $(kept t.kept, out [i.kept out])
    $(kept t.kept, out [i.kept out])
::
++  find-dup-producer
  |=  [producers=(map @ producer) norm=@t]
  ^-  (unit @)
  =/  rows  ~(tap by producers)
  |-
  ^-  (unit @)
  ?~  rows
    ~
  ?:  =(norm name-norm.q.i.rows)
    ?:  =(~ merged-into.q.i.rows)
      (some p.i.rows)
      $(rows t.rows)
    $(rows t.rows)
::
++  find-dup-drink
  |=  [drinks=(map @ drink) producer-id=@ norm=@t]
  ^-  (unit @)
  =/  rows  ~(tap by drinks)
  |-
  ^-  (unit @)
  ?~  rows
    ~
  ?:  =(norm name-norm.q.i.rows)
    ?:  =(producer-id producer-id.q.i.rows)
      ?:  active.q.i.rows
        ?:  =(~ merged-into.q.i.rows)
          (some p.i.rows)
          $(rows t.rows)
        $(rows t.rows)
      $(rows t.rows)
    $(rows t.rows)
::
++  find-dup-tag
  ::  tags are global and never merged, so there is no merged/inactive skip
  ::  here: a name match is always a duplicate (unlike producer/drink above).
  |=  [tags=(map @ tag) norm=@t]
  ^-  (unit @)
  =/  rows  ~(tap by tags)
  |-
  ^-  (unit @)
  ?~  rows
    ~
  ?:  =(norm name-norm.q.i.rows)
    (some p.i.rows)
  $(rows t.rows)
--