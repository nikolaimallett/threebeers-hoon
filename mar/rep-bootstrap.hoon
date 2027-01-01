::
::::  /hoon/rep-bootstrap/mar
  ::
::
::  The %rep-bootstrap mark (M2): the poke-and-push bootstrap request - the
::  vase is the requesting ship (@p), so the mark is a pure shape declaration
::  and +noun is the identity in both directions.
::
::  A custom mark (not %noun) is required because the agent's %noun branch
::  (the write actions and %bind) catches the poke first and rejects it: the
::  bare @p never reaches the %rep-bootstrap branch. With its own mark, the
::  dispatch in on-poke reaches the branch directly (app/threebeers.hoon).
::
::  Modeled on the %catalog-fact mark: a door with the sample, identity
::  grab/grow, grad delegates to %noun. A remote poke is validated against
::  this file; local pokes do not need it (7-sur-and-marks.md), but the mark
::  exists for the wire either way.
::
::  A door with exactly three arms: +grab converts to our mark from other
::  marks, +grow converts from our mark to other marks, +grad is revision
::  control. Our sample is the bare @p, so the +noun arm is the identity in
::  both directions.
::
|_  requester=@p
++  grab
  |%
  ++  noun  @p
  --
++  grow
  |%
  ++  noun  requester
  --
++  grad  %noun
--