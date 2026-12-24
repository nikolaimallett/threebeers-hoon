# Hoon cheatsheet (condensed)

## Data

```
[1 2]            cell
~[1 2 3]         list (sugar for nested cells ending ~)
%foo             term (@tas)
~.foo            knot (@ta), URL-safe path element
'foo'            cord (@t), single quotes
"foo"            tape - NOT an aura: (list @c), double quotes
2023.1.1         @da absolute date (~2023.1.1..0.0.0..0)
~h5.m30.s12      @dr relative date / timespan
~zod             @p ship
&  |             loobeans: true / false (print %.y / %.n)
```

## Core runes

```
|=  a=@  (add a 1)        dry gate
|*  a=@  (add a 1)        wet gate
|-  ...                   trap (recursive)
$(a (dec a))              re-evaluate trap with changes
|_  =bowl:gall            door (sample + ++ arms)
|%  ++  arm  ...          dry core
++  name  expr            define arm
+$  name  mold            define mold/type
```

## Subject

```
=>  [a 1]  expr           change subject for expr
=+  a  expr               pin a
=|  a=@  expr             bunt mold to its default
^_  this(count +(count))  produce next agent state
```

## Calls

```
(f 1 2)                   call gate with many args (%:)
%-  f  sample             call gate with one sample
~(arm door arg)           call arm in door (%~)
f(p 1, +3 2)              change legs (%=)
(cork f g)                compose
```

## Conditionals

```
?:(p q r)                 if
?.(p q r)                 inverted if (heavy true branch)
?-  p  %a  x  %b  y  ==   switch, no default
?+  p  default  %a  x  == switch, with default
?~  l  yes  no            null branch (only ~)
?=  [%foo *]  p           pattern test (weak patterns!)
?>  (=x y)  expr          assert true
&(...)  |(...)  !(...)    AND / OR / NOT
```

## Hints / debug

```
~|('msg' expr)            trace msg on crash
~&  'msg'  expr           printf (level with >, >>, >>>)
~?  (gth 1 0)  'msg'  r   conditional printf
~!  ('tag' expr)          print type on compile fail
~=(a b)                   dedup identical nouns
~+  expr                  cache
!:  msg  expr             trace on failure (breaks TCO)
!!                        crash stub
```

## Imports

```
/-  foo                   /sur/foo.hoon (molds)
/+  foo                   /lib/foo.hoon (cores)
/-  xyz=foo               rename
/-  *foo                  strip face
/=  face  /path           build+import any hoon file
```

## Types (molds)

```
$                        any noun
@                       any atom
@ud                     unsigned decimal
@t                     cord ('foo')
@ta                    knot (~.foo)
@tas                   term (%foo)
(list @c)               tape ("foo")
?(%a %b)                 union of terms
[$p @ud $q (list @)]     mold builder cell
(unit a)                 ~ or [a]
(list a)                 ~[a ...]
(map a b)                sorted key-value
(set a)                  sorted dedup
(tank)                   pretty-print structure
(vase)                   [mark noun]
(cage)                   [mark vase]
(wire)                   async response tag
(duct)                   subscription handle
```

## Agent arm returns

```
on-init/poke/watch/leave/agent/arvo/fail/load: (quip card _this)
on-save: vase
on-peek: (unit (unit cage))
```

## Dojo

```
|new-desk %desk           create a desk
|mount %desk              mount it (dir appears in the pier)
|commit %desk             register files in the desk
-build-file %/lib/foo/hoon  build with imports
-test                     run unit tests
Ctrl+C                    kill a runaway loop
```
