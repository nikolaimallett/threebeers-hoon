::  /tests/lib/checkin.hoon - unit tests for the check-in write rules.
::
::  These pin the check-in contract: rating bounds (via valid-rating), tag
::  resolution (a typed name that matches nothing becomes a new tag, deduped
::  case-insensitively), the tag caps (20 tags of at most 128 chars), the
::  dangling-drink FK, the duplicate-id refusal, and the owner-only
::  tombstone delete. Each refusal is a `!!` crash with a `~|` reason.
::
::  The settings rules (lib/catalog) are tested here too: display-name set
::  and private-flag flip each rebuild the profile cell (sur/profile.hoon).
::
::  put-checkin returns a resolved-checkin (sur/checkin.hoon): the tag map
::  is tag-map.resolved, the id set is tag-ids.resolved, and the row is
::  row.resolved. Refusals are trapped with `expect-fail`, which expects a
::  crash.
::
::  Actions are the checkin-action union (sur/checkin-action.hoon): each
::  call is a [$% head ...] cell.
::
::  Store maps are (map @ checkin) / (map @ drink) / (map @ tag) built with
::  malt; the nested `~(put by ~(put by ...))` form does not evaluate under
::  the -build-file thread (mull-grow), so each put is bound with =+ first.
::
::  Tag ids are derived from the name with +shax, so a seeded tag and a
::  freshly-resolved tag with the same name share an id; the tests that check
::  resolution compare the id set, not the literal id.
::
/-  *checkin
/-  *checkin-action
/-  *drink
/-  *profile
/-  *producer
/-  *tag
/+  *test, *dedupe, *catalog
|%
++  author  ~zod
::
++  at  ~2023.1.1
::
++  checkins
  ^-  (map @ checkin)
  (malt `(list [@ checkin])`~)
::
++  drinks
  ^-  (map @ drink)
  (malt `(list [@ drink])`~)
::
++  tags
  ^-  (map @ tag)
  (malt `(list [@ tag])`~)
::
++  seeded-drink
  ^-  drink
  (new-drink '0x1' 'Cascade' '0x1' %beer ~ ~ ~ ~ ~ author at)
::
++  seeded-checkin
  ^-  checkin
  (new-checkin '0x1' author '0x1' ~ ~ ~ at)
::
++  seeded-tag
  ^-  tag
  `tag`[(tag-id 'hazy') 'hazy' 'hazy' author at]
::
++  other-ship  ~bud
::
++  test-create-checkin-stamps-fields
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~] author at)
  %+  expect-eq
    !>  at
    !>  created-at.row.resolved
::
++  test-create-checkin-rating-none-allowed
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~] author at)
  %+  expect-eq
    !>  ~
    !>  rating.row.resolved
::
++  test-create-checkin-rating-floor-allowed
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' (some 0) ~ ~ ~] author at)
  %+  expect-eq
    !>  (some 0)
    !>  rating.row.resolved
::
++  test-create-checkin-rating-ceiling-allowed
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' (some 10) ~ ~ ~] author at)
  %+  expect-eq
    !>  (some 10)
    !>  rating.row.resolved
::
++  test-create-checkin-rating-over-ceiling-refused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  (expect-fail |.((put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' (some 11) ~ ~ ~] author at)))
::
++  test-create-checkin-dangling-drink-refused
  (expect-fail |.((put-checkin checkins drinks tags [%create-checkin '0x1' '0x2' ~ ~ ~ ~] author at)))
::
++  test-create-checkin-dup-id-refused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  with-checkin=(~(put by checkins) '0x1' seeded-checkin)
  (expect-fail |.((put-checkin with-checkin with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~] author at)))
::
++  test-create-checkin-new-tag-created
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~['hazy']] author at)
  %+  expect-eq
    !>  (some `tag`[(tag-id 'hazy') 'hazy' 'hazy' author at])
    !>  (~(get by tag-map.resolved) (tag-id 'hazy'))
::
++  test-create-checkin-existing-tag-reused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  with-tag=(~(put by tags) (tag-id 'hazy') seeded-tag)
  =+  resolved=(put-checkin checkins with-drink with-tag [%create-checkin '0x1' '0x1' ~ ~ ~ ~['hazy']] author at)
  %+  expect-eq
    !>  1
    !>  (lent ~(tap in tag-ids.resolved))
::
++  test-create-checkin-tag-deduped-case
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  with-tag=(~(put by tags) (tag-id 'hazy') seeded-tag)
  =+  resolved=(put-checkin checkins with-drink with-tag [%create-checkin '0x1' '0x1' ~ ~ ~ ~['HAZY']] author at)
  %+  expect-eq
    !>  (some seeded-tag)
    !>  (~(get by tag-map.resolved) (tag-id 'hazy'))
::
::  two raw names in one check-in that normalize equal must collapse to one
::  tag (one tag per name_norm): the id set is resolved against the updated
::  tag map, so the second name hits the first.
::
++  test-create-checkin-dup-raw-names-collapse
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  resolved=(put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~['hazy' 'HAZY']] author at)
  %+  expect-eq
    !>  1
    !>  (lent ~(tap in tag-ids.resolved))
::
++  test-create-checkin-empty-tag-name-refused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  (expect-fail |.((put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~['']] author at)))
::
++  test-create-checkin-too-many-tags-refused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  too-many=(reap 21 'tag')
  (expect-fail |.((put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ [too-many]] author at)))
::
++  test-create-checkin-tag-name-too-long-refused
  =+  with-drink=(~(put by drinks) '0x1' seeded-drink)
  =+  long-name=(crip (reap 129 'a'))
  (expect-fail |.((put-checkin checkins with-drink tags [%create-checkin '0x1' '0x1' ~ ~ ~ ~[long-name]] author at)))
::
++  test-delete-checkin-owner-allowed
  =+  with-checkin=(~(put by checkins) '0x1' seeded-checkin)
  =+  row=(tombstone-checkin with-checkin [%delete-checkin '0x1'] author)
  %+  expect-eq
    !>  %.y
    !>  deleted.row
::
++  test-delete-checkin-non-owner-refused
  =+  with-checkin=(~(put by checkins) '0x1' seeded-checkin)
  (expect-fail |.((tombstone-checkin with-checkin [%delete-checkin '0x1'] other-ship)))
::
++  test-delete-checkin-missing-refused
  (expect-fail |.((tombstone-checkin checkins [%delete-checkin '0x1'] author)))
::
::  settings rules (lib/catalog): the profile cell is rebuilt field by field;
::  these pin that the display name is +some'd and the private flag flips.
::  Field access on a formula result must be bound first (the inline
::  `field.(formula)` sugar is a syntax error).
::
++  seeded-profile
  ^-  profile
  [author ~ %.y at]
::
++  test-settings-display-name-set
  =/  prof  (settings-update-display-name seeded-profile 'alice')
  %+  expect-eq
    !>  (some 'alice')
    !>  display-name.prof
::
::  the display name is validated: empty normalizes to '' and is refused
::  (flows.md settings), so a blank or whitespace-only name crashes.
::
++  test-settings-display-name-empty-refused
  (expect-fail |.((settings-update-display-name seeded-profile '')))
::
++  test-settings-display-name-whitespace-refused
  (expect-fail |.((settings-update-display-name seeded-profile '   ')))
::
++  test-settings-display-name-replaces-old
  =/  old  (settings-update-display-name seeded-profile 'alice')
  =/  prof  (settings-update-display-name old 'bob')
  %+  expect-eq
    !>  (some 'bob')
    !>  display-name.prof
::
++  test-settings-private-toggled-once
  =/  prof  (settings-toggle-private seeded-profile)
  %+  expect-eq
    !>  %.n
    !>  private.prof
::
++  test-settings-private-toggled-twice
  =/  flipped  (settings-toggle-private seeded-profile)
  =/  prof  (settings-toggle-private flipped)
  %+  expect-eq
    !>  %.y
    !>  private.prof
::
++  test-settings-ship-preserved
  =/  prof  (settings-update-display-name seeded-profile 'alice')
  %+  expect-eq
    !>  author
    !>  ship.prof
::
++  test-settings-created-at-preserved
  =/  prof  (settings-toggle-private seeded-profile)
  %+  expect-eq
    !>  at
    !>  created-at.prof
--