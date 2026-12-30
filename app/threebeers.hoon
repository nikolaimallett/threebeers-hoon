::  /app/threebeers/hoon - the threebeers Gall agent.
::
::  Ship identity, drink catalog, check-ins, timeline. State is a versioned
::  vase; +on-load branches on the version tag - the vase is the migration
::  story (design.md).
::
::  M0 spike: one Sail page over authenticated scry + one catalog write poke.
::
/-  *catalog, *state
/+  default-agent, dbug, *catalog
|%
+$  card  card:agent:gall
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
    ::  catalog write: add a producer (M0 slice)
    ::  action is a create-producer mold, jam'd in the vase
    =/  act  !<(create-producer vase)
    =/  new-producer  (put-producer producers.state act our.bowl now.bowl)
    =/  updated-producers  (~(put by producers.state) id.act new-producer)
    `this(state state(producers updated-producers))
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
  ==
::
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--