::  /sur/checkin.hoon - a drink log entry.
::
::  Rating is the doubled half-step: 0-10, where 7 means 3.5, 0 is the
::  floor, and ~ is none. Deletes are tombstones; rows are never
::  hard-deleted (design.md).
::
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
--