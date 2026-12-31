::  /sur/settings-action.hoon - settings write actions (M1).
::
::  The settings form carries two actions: display-name update and private
::  toggle. Each is a $: cell carrying the client-provided field; the head
::  term names the operation (the same pattern as checkin-action).
::
::  The ship's identity (@p) is fixed; only the display name is editable.
::  The private flag controls whether the ship's check-ins leave other
::  ships' surfaces (design.md §4, flows.md).
::
::  The actions are a $% union so the poke layer can decode the whole vase as
::  `settings-action` and branch on the head term. Each arm is a $: cell
::  carrying the client field; the head term names the operation.
::
|%
+$  settings-action
  $%  [%update-display-name name=@t]
      [%toggle-private flag=?]
  ==
--