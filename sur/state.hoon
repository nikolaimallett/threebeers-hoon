::  /sur/state.hoon - the threebeers agent state, versioned.
::
::  The vase is the migration story: +on-load branches on the version tag
::  (design.md). state-0 is M1 (single ship): profile, catalog, check-ins,
::  tags. state-1 is M2 (catalog replication): state-0 plus the replication
::  legs - the operator-configured peers, the bootstrap phase, and the
::  pending-fact queue (the federation never-drop rule). M3 adds follows and
::  replicated check-ins - each a new version with a branch in +on-load.
::
::  The pending queue holds pending-fact rows (sur/replication.hoon): a row
::  that could not be applied yet, with the reason it is stuck, retried when
::  its prerequisites land. A replication wire is not stored: the agent
::  subscribes to the peer's fixed /x/catalog path on a fixed wire, so the
::  path is code, not configuration.
::
/-  *checkin
/-  *drink
/-  *profile
/-  *producer
/-  *replication
/-  *tag
|%
::
+$  replication-phase
  $%  %bootstrap        ::  peers configured, catalog not yet acquired
      %replicating      ::  subscribed, applying facts (steady state)
      %idle             ::  no peers configured - nothing to do
  ==
::
+$  state-0
  $:  %0
      profile=profile
      producers=(map @ producer)
      drinks=(map @ drink)
      checkins=(map @ checkin)
      tags=(map @ tag)
      checkin-tags=(map @ (set @))
  ==
::
+$  state-1
  $:  %1
      profile=profile
      producers=(map @ producer)
      drinks=(map @ drink)
      checkins=(map @ checkin)
      tags=(map @ tag)
      checkin-tags=(map @ (set @))
      peers=(set @p)
      phase=replication-phase
      pending=(list pending-fact)
  ==
::
+$  versioned-state
  $%  state-0
      state-1
  ==
--