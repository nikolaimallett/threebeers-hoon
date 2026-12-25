::  /sur/follow.hoon - a cross-ship follow row.
::
::  The follow feature lands in M3; the mold is defined here per the M1 mold
::  list (roadmap.md). State carries follows from M3 - a version bump.
::
|%
+$  follow
  $:  follower-id=@p
      followee-id=@p
      created-at=@da
  ==
--