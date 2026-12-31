::  /app/threebeers/hoon - the threebeers Gall agent.
::
::  Ship identity, drink catalog, check-ins, timeline. State is a versioned
::  vase; +on-load branches on the version tag - the vase is the migration
::  story (design.md).
::
::  M0 spike: one Sail page over authenticated scry + one catalog write poke.
::  Plus the HTTP form-POST spike (design.md section 12.1): bind /foo via
::  Eyre %connect, accept a POST, echo the body back as hex.
::
::  The desk is standalone (no %base), so octs are built from +trip and +met
::  rather than the base-desk as-octs:mimes:html. octs is [p=@ud q=@]: the
::  byte-length of the data and the data itself.
::
/-  *catalog, *state, *eyre, *settings-action
/+  default-agent, dbug, *catalog, *views
|%
+$  card  card:agent:gall
::
::  read-surface: the data a page renders from. The M1 read surfaces are
::  served as scry paths returning this cage; the HTML layer (Sail pages)
::  consumes it. Kept as data so the surfaces are testable by scry and the
::  pure query logic stays in lib/views (flows.md).
::
+$  read-surface
  $%  [%timeline rows=(list checkin)]
      [%profile ship=@p rows=(list checkin) count=@ud unique=@ud grid=(list [day=@ud count=@ud])]
      [%search q=@t result=search-result]
      [%drink-detail drink=drink stats=[count=@ud avg-rating=(unit @ud)] rows=(list checkin)]
      [%producer-detail producer=producer drinks=(list drink)]
      [%checkin-detail row=checkin]
      [%tag-index tag-id=@ rows=(list checkin)]
  ==
::
::  search-result: named mold for the search arm's return value. Field
::  access on an inline named cell fails (-find.res.drinks); the resolved-checkin
::  pattern (sur/checkin.hoon) proves that a $: mold is needed for field access.
+$  search-result
  $:  drinks=(list drink)
      producers=(list producer)
  ==
::
::  octs: [byte-length data]. +trip converts a cord to a tape; +met 3 counts
::  the bytes of the cord. This is the base-desk-free equivalent of the
::  guide's as-octs:mimes:html.
::
++  as-html
  |=  a=@t
  ^-  octs
  =/  t=tape  (trip a)
  [^-(@ud (met 3 a)) a]
--
%-  agent:dbug
=|  state-0
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %.n) bowl)
::
++  on-init
  ^-  (quip card _this)
  `this
::
++  on-save
  ^-  vase
  !>(state)
::
++  on-load
  |=  old-state=vase
  ^-  (quip card _this)
::  %0 is the only version; older versions migrate here as they are added
  =/  old  !<(versioned-state old-state)
  ?-  -.old
    %0
      `this(state old)
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
      %noun
    ::  the poke carries a write action, %bind (the Eyre spike trigger), or
    ::  garbage. q.vase is an atom for %bind; a cell for a write action.
    ::  Write actions come in three shapes: the bare create-producer cell (M0,
    ::  head is the @ id), the head-tagged checkin-action cell (M1, head is the
    ::  @tas operation), and the head-tagged settings-action cell (M1 settings,
    ::  head is the @tas operation). Discriminate on the head's membership in
    ::  the action terms - not its aura, since any atom nests into @tas.
    ?.  ?=(@ q.vase)
      ?.  ?|  ?=(%create-checkin -.q.vase)
              ?=(%delete-checkin -.q.vase)
              ?=(%update-display-name -.q.vase)
              ?=(%toggle-private -.q.vase)
          ==
        ::  bare create-producer (M0 slice): the rules build the row, the
        ::  poke layer just stores it (lib/catalog).
        =/  act  !<(create-producer vase)
        =/  new-producer  (put-producer producers.state act our.bowl now.bowl)
        =/  updated-producers  (~(put by producers.state) id.act new-producer)
        `this(state state(producers updated-producers))
      ::  head-tagged action (M1): branch on the operation
      ?+    -.q.vase  (on-poke:def mark vase)
          %create-checkin
        ::  the rules resolve the tags and build the row, returning the
        ::  updated tag map, the checkin-tags set, and the row (lib/catalog).
        =/  act  !<(checkin-action vase)
        =/  resolved  (put-checkin checkins.state drinks.state tags.state act our.bowl now.bowl)
        =/  tag-map  tag-map.resolved
        =/  tag-ids  tag-ids.resolved
        =/  row  row.resolved
        =/  updated-checkins  (~(put by checkins.state) id.row row)
        =/  updated-checkin-tags  (~(put by checkin-tags.state) id.row tag-ids)
        `this(state state(checkins updated-checkins, checkin-tags updated-checkin-tags, tags tag-map))
      ::
          %delete-checkin
        ::  the rule tombstones the row and refuses a non-owner (lib/catalog).
        =/  act  !<(checkin-action vase)
        =/  row  (tombstone-checkin checkins.state act our.bowl)
        =/  updated-checkins  (~(put by checkins.state) id.row row)
        `this(state state(checkins updated-checkins))
      ::
          %update-display-name
        ::  settings actions (flows.md): the rules set the display name and
        ::  rebuild the profile (lib/catalog); the poke layer just stores it.
        ::  The poke is the self-view, so the ship is fixed (our.bowl).
        ::  the inner ?- must list every head of the union (mint-lost), even
        ::  though the outer switch already fixed it to %update-display-name;
        ::  the toggle branch is unreachable and crashes if ever reached.
        =/  act  !<(settings-action vase)
        ?-  -.act
            %update-display-name
          =/  updated-profile  (settings-update-display-name profile.state name.act)
          `this(state state(profile updated-profile))
            %toggle-private
          ~|  "update-display-name called with a toggle"  !!
        ==
      ::
          %toggle-private
        ::  settings action (flows.md): the rule flips the private flag and
        ::  rebuilds the profile (lib/catalog); the poke layer stores it.
        ::  No field access on the decoded union, so no inner switch.
        =/  updated-profile  (settings-toggle-private profile.state)
        `this(state state(profile updated-profile))
      ==
    ::  Eyre spike trigger: q.vase is %bind, so bind /foo
    ?.  =(q.vase %bind)
      %-  (slog leaf+"Bad argument." ~)
      `this
    %-  (slog leaf+"Attempting to bind /foo." ~)
    :_  this
    [%pass /bind-foo %arvo %e %connect `/'foo' %threebeers]~
  ::
      %handle-http-request
    ::  Eyre delivered an HTTP request; echo the body back (design.md 12.1)
    =/  req  !<  (pair @ta inbound-request)  vase
    ?+    method.request.q.req
      ::  not a POST: 405 with an Allow header
      =/  data=octs  (as-html '<h1>405 Method Not Allowed</h1>')
      =/  content-length=@t  (scot %ud p.data)
      =/  =response-header
        :-  405
        :~  ['Content-Length' content-length]
            ['Content-Type' 'text/html']
            ['Allow' 'POST']
        ==
      :_  this
      :~
        [%give %fact [/http-response/[p.req]]~ %http-response-header !>(response-header)]
        [%give %fact [/http-response/[p.req]]~ %http-response-data !>(`data)]
        [%give %kick [/http-response/[p.req]]~ ~]
      ==
    ::
      %'POST'
      ::  echo the raw body bytes, hex-encoded (body is octs, not a cord)
      =/  body=(unit octs)  body.request.q.req
      =/  data=octs
        ?~  body
          (as-html '<h1>400 Bad Request</h1>')
        (as-html (crip (scow %ux q.u.body)))
      =/  content-length=@t  (scot %ud p.data)
      =/  =response-header
        :-  200
        :~  ['Content-Length' content-length]
            ['Content-Type' 'text/html']
        ==
      :_  this
      :~
        [%give %fact [/http-response/[p.req]]~ %http-response-header !>(response-header)]
        [%give %fact [/http-response/[p.req]]~ %http-response-data !>(`data)]
        [%give %kick [/http-response/[p.req]]~ ~]
      ==
    ==
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  [~ ~]
      [%x %home ~]
    ::  home page: Sail-rendered HTML (M0 spike)
    ::  convert manx to tape via en-xml:html, return %txt mark
    =/  page=manx
      ;html
        ;head
          ;title: ThreeBeers
          ;meta(charset "utf-8");
        ==
        ;body
          ;h1: ThreeBeers
          ;p: A federated drink tracking app for Urbit.
          ;p: Ship: {<our.bowl>}
        ==
      ==
    =/  html=tape  (en-xml:html page)
    ``[%txt !>(html)]
  ::
      [%x %timeline ~]
    ::  timeline data: the ship's own live check-ins, newest-first (M1 is
    ::  self-only; M3 widens to followed ships). Pure query in lib/views.
    =/  rows  (timeline checkins.state our.bowl)
    ``[%noun !>(`read-surface`[%timeline rows])]
  ::
      [%x %profile *]
    ::  profile data: the given ship's check-ins, counts, and activity grid.
    ::  The ship rides in the path after %profile; an empty path 404s.
    ::  path is [%x %profile <ship>], so the ship is i.t.t.path.
    ?~  t.t.path
      [~ ~]
    =/  who=@p  (slav %p i.t.t.path)
    =/  rows  (timeline checkins.state who)
    =/  grid  (activity-grid checkins.state who)
    ``[%noun !>(`read-surface`[%profile ship=who rows=rows count=(lent rows) unique=(unique-drinks checkins.state who) grid=grid])]
  ::
      [%x %search *]
    ::  search data: prefix query over drinks + producers by name-norm.
    ::  The query string rides in the path after %search.
    ?~  t.t.path
      [~ ~]
    =/  q=@t  i.t.t.path
    ::  search returns a named-limb cell; the search-result mold annotation
    ::  makes the field names resolve (an inline named cell does not - the
    ::  resolved-checkin pattern in sur/checkin.hoon is the same shape).
    =/  res=search-result
      (search drinks.state producers.state q)
    ``[%noun !>(`read-surface`[%search q=q result=res])]
  ::
      [%x %drink *]
    ::  drink detail data: the drink, its stats line, and its check-ins.
    ::  A missing drink 404s (flows.md).
    ?~  t.t.path
      [~ ~]
    =/  did=@  i.t.t.path
    ?~  (~(has by drinks.state) did)
      [~ ~]
    =/  drk  (~(got by drinks.state) did)
    =/  rows  (drink-checkins checkins.state did)
    ``[%noun !>(`read-surface`[%drink-detail drink=drk stats=(drink-stats checkins.state did) rows=rows])]
  ::
      [%x %producer *]
    ::  producer detail data: the producer and its drinks.
    ::  A missing producer 404s (flows.md).
    ?~  t.t.path
      [~ ~]
    =/  pid=@  i.t.t.path
    ?~  (~(has by producers.state) pid)
      [~ ~]
    =/  prod  (~(got by producers.state) pid)
    ``[%noun !>(`read-surface`[%producer-detail producer=prod drinks=(producer-drinks drinks.state pid)])]
  ::
      [%x %tag *]
    ::  tag-filtered index: check-ins carrying the tag. The tag id rides in
    ::  the path; a name matching no tag narrows to nothing (flows.md).
    ?~  t.t.path
      [~ ~]
    =/  tid=@  i.t.t.path
    ``[%noun !>(`read-surface`[%tag-index tag-id=tid rows=(tag-checkins checkins.state checkin-tags.state tid)])]
  ::
      [%x %checkin *]
    ::  check-in detail data: the row. A tombstoned row 404s (flows.md).
    ?~  t.t.path
      [~ ~]
    =/  cid=@  i.t.t.path
    ?~  (~(has by checkins.state) cid)
      [~ ~]
    =/  row  (~(got by checkins.state) cid)
    ::  deleted is a loobean, so invert with ?., not ?~ (a null test on an
    ::  atom of known aura is a mint-vain shape, wut.md).
    ?.  deleted.row
      [~ ~]
    ``[%noun !>(`read-surface`[%checkin-detail row=row])]
  ==
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+    path  (on-watch:def path)
      [%http-response *]
    %-  (slog leaf+"Eyre subscribed to {(spud path)}." ~)
    `this
  ==
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?.  ?=([%bind-foo ~] wire)
    (on-arvo:def [wire sign-arvo])
  ?>  ?=([%eyre %bound *] sign-arvo)
  ?:  accepted.sign-arvo
    %-  (slog leaf+"/foo bound successfully!" ~)
    `this
  %-  (slog leaf+"Binding /foo failed!" ~)
  `this
++  on-fail  on-fail:def
--