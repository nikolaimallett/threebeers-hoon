::
::::  /hoon/replicate/mar
  ::
/?    310
!:
::::  The %replicate poke mark (M2): configures replication peers. The vase
::::  is a plain Hoon noun ((set @p) of peer ships), so the mark is a pure
::::  shape declaration - +mime is the mandatory conversion, +noun is the
::::  identity. Modeled on the base-desk /mar/noun.hoon.
::::
::::  The +grad arms below are pass-through stubs, deliberately: M2 pokes
::::  %replicate only as a self-view config write (the agent's %replicate
::::  on-poke branch cues the vase as a (set @p) and never diffs it), so the
::::  mark never has to convert between two versions of itself. M3 widens
::::  replication to follows and check-ins (design.md section 4); when a wire
::::  must carry versioned state - a diff of two peer states, a join of
::::  divergent rows - these are the arms that grow past pass-through. Their
::::  semantics are not invented here ahead of that (AGENTS.md: don't invent
::::  formulas); the stubs fail loudly rather than guess.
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