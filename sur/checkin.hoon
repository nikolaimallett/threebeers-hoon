::  /sur/checkin.hoon - a drink log entry.
::
::  Rating is the doubled half-step: 0-10, where 7 means 3.5, 0 is the
::  floor, and ~ is none. Deletes are tombstones; rows are never
::  hard-deleted (design.md).
::
::  resolved-checkin is the named result of the check-in write rule
::  (lib/catalog put-checkin): the updated tag map, the checkin's tag-id
::  set, and the new row. It is a named mold, not a bare triple, so the
::  poke layer and the tests reach its pieces by field name.
::
/-  *tag
|%
+$  checkin
  $:  id=@
      user-id=@p
      drink-id=@
      rating=(unit @ud)
      note=(unit @t)
      venue=(unit @t)
      created-at=@da
      logged-at=@da
      deleted=?
      imported-from=(unit @t)
      source-checkin-id=(unit @)
  ==
+$  resolved-checkin
  $:  tag-map=(map @ tag)
      tag-ids=(set @)
      row=checkin
  ==
--