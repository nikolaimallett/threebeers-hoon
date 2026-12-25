::  /sur/producer.hoon - a drink's producer.
::
::  A brewery/winery/distillery/meadery/cidery/popmaker/other. Rows are
::  append-only with client-generated ids; merges are `merged-into` pointers
::  (design.md).
::
|%
+$  kind  ?(%brewery %cidery %winery %meadery %distillery %popmaker %other)
+$  producer
  $:  id=@
      name=@t
      name-norm=@t
      kind=kind
      location=(unit @t)
      notes=(unit @t)
      created-by=@p
      created-at=@da
      updated-at=(unit @da)
      merged-into=(unit @)
  ==
--