::  /sur/checkin-tag.hoon - the checkin/tag join row.
::
::  A checkin carries tags; this row is the replication wire shape for the
::  M3 checkin/tag join (design.md §4). In state, tags are stored per
::  checkin as a set of tag ids (sur/state.hoon).
::
::  M3 replication reconciles the two shapes: the state set is exploded into
::  one wire row per (checkin-id, tag-id) for the network, and inbound rows
::  are collapsed back into the set. The shape difference is deliberate - the
::  set is the storage form, the row is the transfer form.
::
|%
+$  checkin-tag
  $:  checkin-id=@
      tag-id=@
  ==
--