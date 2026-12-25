::  /sur/tag.hoon - a global tag.
::
::  Tags attach to check-ins, not catalog rows; the catalog is shared, so
::  tags are global, not per-ship (design.md).
::
|%
+$  tag
  $:  id=@
      name=@t
      name-norm=@t
      created-by=@p
      created-at=@da
  ==
--