::  /sur/catalog.hoon - catalog write actions (M1).
::
::  Per-operation action molds for the catalog write pokes. Ids are
::  client-generated and ride in the poke; created-by/created-at/updated-at/
::  merged-into/active/name-norm are server-side, so an action carries only
::  the client-provided fields (design.md §5/§6).
::
/-  *drink
/-  *producer
|%
+$  create-producer
  $:  id=@
      name=@t
      kind=kind
      location=(unit @t)
      notes=(unit @t)
  ==
+$  edit-producer
  $:  id=@
      name=@t
      kind=kind
      location=(unit @t)
      notes=(unit @t)
  ==
+$  create-drink
  $:  id=@
      name=@t
      producer-id=@
      category=category
      style=(unit @t)
      abv=(unit @rd)
      vintage=(unit @ud)
      details=(unit @t)
      notes=(unit @t)
  ==
+$  edit-drink
  $:  id=@
      name=@t
      producer-id=@
      category=category
      style=(unit @t)
      abv=(unit @rd)
      vintage=(unit @ud)
      details=(unit @t)
      notes=(unit @t)
  ==
--