::  /sur/profile.hoon - the ship's profile.
::
::  The ship is the user: no username, no password, no admin flag. Replaces
::  the original's `users` table minus identity columns (design.md).
::
|%
+$  profile
  $:  ship=@p
      display-name=(unit @t)
      private=?
      created-at=@da
  ==
--