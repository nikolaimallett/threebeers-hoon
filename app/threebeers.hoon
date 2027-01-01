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
/-  *catalog, *replication, *state, *eyre, *settings-action
/+  default-agent, dbug, *catalog, *views, *replication, rep-cards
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
=|  state-1
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %.n) bowl)
::
::  replication wires (M2): the agent gifts each catalog row as a %fact on
::  the replication subscription path; a peer bootstraps by poking the seed
::  (poke-and-push) and subscribes for live updates. Paths and wires are
::  code, not configuration (design.md §4).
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
::  the vase is the migration story: branch on the version tag. %0 is M1
::  (single ship); %1 is M2 (catalog replication). state-0 and state-1 share
::  the first six fields (profile, producers, drinks, checkins, tags,
::  checkin-tags), so a %0 upgrade just re-heads to %1 and initialises the
::  replication legs: no peers, phase %idle, empty pending queue.
  =/  old  !<(versioned-state old-state)
  ?-  -.old
    %0
      `this(state [%1 profile=profile.old producers=producers.old drinks=drinks.old checkins=checkins.old tags=tags.old checkin-tags=checkin-tags.old peers=~ phase=%idle pending=~])
    %1
      `this(state old)
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
      %noun
    ::  self-view only (7-sur-and-marks.md: permissions): the write actions
    ::  and the %bind trigger are the operator's own pokes - a remote ship
    ::  has no business writing our catalog or rebinding our Eyre paths.
    ::  src.bowl is cryptographically validated by Ames, so this is sound.
    ?>  =(src.bowl our.bowl)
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
        ::  poke layer just stores it (lib/catalog). The publish leg (M2)
        ::  rep-publishes the new row as a catalog-fact so peers replicate.
        =/  act  !<(create-producer vase)
        =/  new-producer  (put-producer producers.state act our.bowl now.bowl)
        =/  updated-producers  (~(put by producers.state) id.act new-producer)
        =/  fac  `catalog-fact`[%producer new-producer]
        ^-  (quip card _this)
        :_  this(state state(producers updated-producers))
        (rep-publish:rep-cards fac)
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
        ::  the publish leg (M2): rep-publish the tags this checkin newly
        ::  created (ids in the resolved map that were not in the old one).
        =/  tag-cards  (rep-publish-tags:rep-cards tags.state tag-map tag-ids)
        ^-  (quip card _this)
        :_  this(state state(checkins updated-checkins, checkin-tags updated-checkin-tags, tags tag-map))
        tag-cards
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
      %rep-bootstrap
    ::  a peer poked us for the catalog page (poke-and-push bootstrap, M2).
    ::  q.vase is our ship (@p): the peer that asked. Gift the whole page as
    ::  %catalog-fact facts on the replication subscription path, so the peer
    ::  (already subscribed via rep-subscribe before this poke) applies them.
    ::  No roar, no jael - the %tune remote-scry bootstrap is gone (design.md
    ::  §12.8). The page is pushed one fact per row; a row that cannot apply
    ::  yet is queued, never dropped (the never-drop rule).
    ::  the page is the whole catalog: producers, drinks, tags - one fact each.
    ::
    ::  the guard: src.bowl is the peer that poked us. The page rides a
    ::  subscription, so the peer must have one on /rep-catalog before the
    ::  page can be gifted (rep-subscribe precedes this poke in the %replicate
    ::  leg). sup.bowl is the incoming-subscription map (bitt = map duct
    ::  (pair ship path)): scan it for a subscription from src.bowl on
    ::  /rep-catalog. Without one the facts would be gifted into the void -
    ::  reject the poke instead. (Self-view is exempt: a poke from our own
    ::  ship is the operator's, and the subscription may not exist yet.)
    ::  the scan: murn over the bitt cells, the same idiom lib/dbug.hoon
    ::  uses to render incoming subscriptions. The gate's sample is the
    ::  cell shape [duct [ship path]]; it returns (some %) for a
    ::  /rep-catalog subscription from the poking ship, ~ otherwise.
    ::  A non-empty result list means a match.
    =/  peer=@p  src.bowl
    =/  matched=(list ?)
      %+  murn
        ~(tap by sup.bowl)
      |=  [=duct [=ship =path]]
      ^-  (unit ?)
      ?.  =(peer ship)
        ~
      ?.  =(/rep-catalog path)
        ~
      (some %.y)
    ?>  ?|  =(peer our.bowl)
            ?~(matched %.n %.y)
        ==
    =/  page  (catalog-page producers.state drinks.state tags.state)
    ^-  (quip card _this)
    :_  this
    (rep-bootstrap-serve:rep-cards page)
  ::
      %replicate
    ::  configure peers (M2): q.vase is a (set @p) of peer ships. Store them,
    ::  set the phase to %bootstrap, and emit the subscribe + bootstrap cards
    ::  for each peer. The phase moves to %replicating once the first page
    ::  lands (the first %fact on /rep-catalog). Peers are operator config
    ::  (design.md §4).
    ::  self-view only (7-sur-and-marks.md: permissions): peers are the
    ::  operator's configuration, not a remote request - a foreign ship has
    ::  no business repointing our replication legs. src.bowl is validated
    ::  by Ames, so this is sound.
    ::  Order matters: a %fact rides an existing subscription, so the peer is
    ::  subscribed (rep-subscribe) BEFORE it is poked for the page
    ::  (rep-bootstrap) - the poke alone carries no page.
    ?>  =(src.bowl our.bowl)
    =/  peers  !<  (set @p)  vase
    ::  ~(tap in ...) turns the peer set into a list to map over. Each peer
    ::  gets a subscribe card and a bootstrap-poke card; the poke carries our
    ::  own ship so the peer knows who to gift the page to. The gate binds
    ::  peer and calls rep-bootstrap with it and our.bowl.
    =/  sub-cards  (turn ~(tap in peers) rep-subscribe:rep-cards)
    =/  boot-cards  (turn ~(tap in peers) |=(peer=@p (rep-bootstrap:rep-cards peer our.bowl)))
    ^-  (quip card _this)
    :_  this(state state(peers peers, phase %bootstrap))
    (welp sub-cards boot-cards)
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
    ::
      [%rep-catalog *]
    ::  the replication subscription path (M2): a peer subscribed for live
    ::  catalog facts. Accept the subscription (the publisher just accepts; the
    ::  facts are pushed by rep-publish's %give %fact). Without this branch the
    ::  watch is rejected and no fact ever flows (the integration test hit
    ::  exactly this: "unexpected subscription to %threebeers on /rep-catalog").
    %-  (slog leaf+"replication subscribed to {(spud path)}." ~)
    `this
  ==
++  on-leave  on-leave:def
::
::  on-agent: the receive leg (M2). A %fact on the /rep-catalog path is a
::  catalog-fact a peer published; apply it (lib/replication). The apply is
::  idempotent, so a re-post or a duplicate delivery converges. A stuck row
::  (dangling FK) is not dropped - it queues in pending with its reason (the
::  never-drop rule). For the minimal receive we apply and log; the pending
::  retry is a follow-up.
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?+    -.sign  (on-agent:def [wire sign])
      %fact
    ::  the replication fact rides the %catalog-fact mark (mar/catalog-fact):
    ::  a custom mark keeps the vase intact across the wire, so decode it with
    ::  !< catalog-fact q.cage.sign (zapgal) - the canonical cross-ship idiom
    ::  (docs/upstream/build-on-urbit/app-school/8-subscriptions). No cue, no
    ::  backtick cast, no atom guard. A fact arriving here is a peer's row:
    ::  apply it, and move the phase to %replicating on the first one (the
    ::  bootstrap page has landed - poke-and-push, design.md §4).
    ?+    p.cage.sign  (on-agent:def [wire sign])
        %catalog-fact
      =/  fac  !<  catalog-fact  q.cage.sign
      =/  res  (apply-one producers.state drinks.state tags.state fac)
      ?-  -.res
        %applied
        ::  the row that just applied may be the missing prerequisite of a
        ::  queued row (a drink's producer landing after the drink was stuck),
        ::  so retry the pending queue now: apply-facts over the queued facs
        ::  against the updated maps, merge the results, and keep the
        ::  still-stuck rows queued with their reasons (the never-drop rule,
        ::  design.md §6). An empty queue makes apply-facts a no-op.
        =/  retry-facts  (turn pending.state |=(row=pending-fact fac.row))
        =/  retried  (apply-facts producers.res drinks.res tags.res retry-facts)
        %-  (slog leaf+"applied {<-.fac>}" ~)
        `this(state state(producers producers.retried, drinks drinks.retried, tags tags.retried, pending stuck.retried, phase %replicating))
        %stuck
        ::  a stuck fact is not a landed bootstrap page: the phase stays where
        ::  it is (the row queues, the reason shows, the never-drop rule). Only
        ::  an %applied fact advances the phase to %replicating.
        %-  (slog leaf+"stuck {<-.fac>}: {<reason.res>}" ~)
        `this(state state(pending :_(pending.state [reason=reason.res fac=fac])))
      ==
    ==
  ::
      %watch-ack
    ::  a %watch-ack: p.sign is null on a positive ack (subscription
    ::  succeeded) and non-null on a nack (a crash trace). Log the failure
    ::  only on a nack; a positive ack just falls through (the peer's
    ::  on-watch accepted the subscription). Resubscribe on a nack is the
    ::  delta-catch-up rule (design.md §4); minimal receive just logs.
    ?~  p.sign
      %-  (slog leaf+"subscribe ok on {<wire>}" ~)
      (on-agent:def [wire sign])
    %-  (slog leaf+"subscribe failed on {<wire>}: {<p.sign>}" ~)
    (on-agent:def [wire sign])
  ==
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ::  the bootstrap wire is gone: M2 bootstrap is poke-and-push (a %poke
  ::  carrying our ship, answered by the peer pushing its page as facts), so
  ::  there is no %keen / %tune remote-scry leg and no arvo wire to handle.
  ::  The old %rep-bootstrap arvo branch is removed (design.md §12.8). Only
  ::  the %bind-foo Eyre leg remains from the desk skeleton.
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
