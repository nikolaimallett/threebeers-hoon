::  /sur/state.hoon - the threebeers agent state, versioned.
::
::  The vase is the migration story: +on-load branches on the version tag
::  (design.md). state-0 is M1 (single ship): profile, catalog, check-ins,
::  tags. M2 adds replication; M3 adds follows and replicated check-ins -
::  each a new version with a branch in +on-load.
::
/-  *checkin
/-  *drink
/-  *profile
/-  *producer
/-  *tag
|%
+$  state-0
  $:  %0
      profile=profile
      producers=(map @ producer)
      drinks=(map @ drink)
      checkins=(map @ checkin)
      tags=(map @ tag)
      checkin-tags=(map @ (set @))
  ==
+$  versioned-state
  $%  state-0
  ==
--