::
::::  /hoon/catalog-fact/mar
  ::
::
::  The %catalog-fact mark (M2): one replicated catalog row on the wire. The
::  vase is a plain Hoon noun (the catalog-fact itself), so the mark is a pure
::  shape declaration - +noun is the identity in both directions. The agent
::  decodes the fact with !< catalog-fact q.cage.sign (zapgal), the canonical
::  cross-ship idiom (docs/upstream/build-on-urbit/app-school/8-subscriptions).
::
::  Modeled on the %todo-update mark: a custom mark (not %noun) keeps the vase
::  intact across the wire, so no cue-and-cast is needed.
::
/-  *replication
|_  fac=catalog-fact
++  grab
  |%
  ++  noun  catalog-fact
  --
++  grow
  |%
  ++  noun  fac
  --
++  grad  %noun
--