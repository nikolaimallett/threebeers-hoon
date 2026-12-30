::  /sur/checkin-action.hoon - check-in write actions (M1).
::
::  Per-operation action molds for the check-in write pokes. Ids are
::  client-generated and ride in the poke; user-id/created-at/logged-at/
::  deleted are server-side, so an action carries only the client-provided
::  fields (design.md §5/§6). The tags are the raw names the check-in form
::  posts (comma-separated); the agent resolves them to tag ids, creating any
::  that do not exist yet, before storing the checkin-tags set.
::
::  The delete action is the tombstone: it carries only the id, and the agent
::  refuses unless the row belongs to the poking ship (owner-only delete).
::
::  A tag name is capped at 128 chars and a check-in at 20 tags (flows.md);
::  those limits are enforced in the write rules, not here.
::
::  The actions are a $% union so the poke layer can decode the whole vase as
::  `checkin-action` and branch on the head term (the canonical poke pattern,
::  app-school/7-sur-and-marks). Each arm is a $: cell carrying the client
::  fields; the head term names the operation.
::
/-  *tag
|%
+$  checkin-action
  $%  [%create-checkin id=@ drink-id=@ rating=(unit @ud) note=(unit @t) venue=(unit @t) tags=(list @t)]
      [%delete-checkin id=@]
  ==
--