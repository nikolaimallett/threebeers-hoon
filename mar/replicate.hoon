::
::::  /hoon/replicate/mar
  ::
/?    310
!:
::::  The %replicate poke mark (M2): configures replication peers. The vase
::::  is a plain Hoon noun ((set @p) of peer ships), so the mark is a pure
::::  shape declaration - +mime is the mandatory conversion, +noun is the
::::  identity. Modeled on the base-desk /mar/noun.hoon.
|_  non=*
++  grab  |%
          ++  noun  *
          --
++  grow  |%
          ++  mime  [/application/x-urb-jam (as-octs:mimes:html (jam non))]
          --
++  grad
  |%
  ++  form  %noun
  ++  diff  |=(* +<)
  ++  pact  |=(* +<)
  ++  join  |=([* *] *(unit *))
  ++  mash  |=([[ship desk *] [ship desk *]] `*`~|(%replicate-mash !!))
  --
--