::  /sur/drink.hoon - a drink in the shared catalog.
::
::  Rows are append-only with client-generated ids; `active` is false for
::  hidden/merged rows; merges are `merged-into` pointers (design.md).
::
|%
+$  category  ?(%beer %cider %wine %mead %spirits %pop)
+$  drink
  $:  id=@
      name=@t
      name-norm=@t
      producer-id=@
      category=category
      style=(unit @t)
      abv=(unit @rd)
      vintage=(unit @ud)
      details=(unit @t)
      notes=(unit @t)
      created-by=@p
      created-at=@da
      updated-at=(unit @da)
      merged-into=(unit @)
      active=?
  ==
--