::  /sur/checkin-tag.hoon - the checkin/tag join row.
::
::  A checkin carries tags; this row is the replication wire shape (M2). In
::  state, tags are stored per checkin as a set of tag ids (sur/state.hoon).
::
|%
+$  checkin-tag
  $:  checkin-id=@
      tag-id=@
  ==
--