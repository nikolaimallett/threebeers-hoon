# Hoon standard library - digest

Formulas below were checked against the live docs.urbit.org pages
(`hoon/stdlib.md` and subpages 1a-4n) during the last revision pass.
**Do not invent formulas.** If a name is not listed here, verify it against
`docs/upstream/hoon/stdlib/*.md` (vendored by `scripts/vendor-docs.sh`) or
on a ship before using it.

## Layer 1

### 1a - basic arithmetic

`(add a b)`, `(sub a b)`, `(mul a b)`, `(div a b)`, `(mod a b)`, `(dvr a b)`,
`(max a b)`, `(min a b)`, `(dec a)`, comparisons `(gth a b)`, `(lth a b)`,
`(gte a b)`, `(lte a b)`.

- `sub` is **neither saturating nor wrapping - it crashes** on underflow
  (`! subtract-underflow`). `dec` likewise ("decrement-underflow").
- `lth` is the primitive (a recursive loop decrementing both sides until one
  hits 0). The rest derive from it: `(lte a b)` = `(=(a b) (lth a b))`,
  `(gth a b)` = `(gth=!(lte a b))` idiom, i.e. `!(lte a b)`, and
  `(gte a b)` = `!(lth a b)`. `max`/`min` build on `gth`/`lth`.
- There is no formula named `one`. Increment is the Nock sugar `+(a)`.

### 1b - tree addressing

`(cap a)` head/tail test, `(mas a)` address within head/tail, `(peg a)`
address within address. (`end` lives in 2c, not here.)

### 1c - containers

Molds and cores: `$bite` `$bloq` `+each` `$gate` `+list` `+lone` `+pair`
`+pole` `+qual` `+quip` `+step` `+trap` `+tree` `+trel` `+unit`.

## Layer 2

### 2a - unit logic

`biff` `bind` `bond` `both` `clap` `clef` `drop` `fall` `flit` `hunt` `lift`
`mate` `need` `some`.

- A unit is `~` (null) or `[@ a]`. `(need a)` extracts or crashes; `(fall a
  b)` unwraps with default `b`. `(lift a b)` is curried bind.
- There is no `run`, `re`, `nut`, `runq`, or `repp`.

### 2b - list logic

`bake` `fand` `find` `flop` `gulf` `homo` `into` `join` `lent` `levy` `lien`
`limo` `murn` `oust` `reap` `rear` `reel` `roll` `scag` `skid` `skim` `skip`
`slag` `snag` `snap` `snip` `snoc` `sort` `spin` `spun` `swag` `turn` `weld`
`welp` `zing`.

- `(turn list f)` maps a gate over a list. `(skim list f)` filters keeping
  `%.y`; `(skip ...)` is its inverse.
- `(join sep list)` interposes a separator **between** elements - it does not
  concatenate. `(weld ...)` and `(welp ...)` are the concatenation formulas.
- `(reel ...)` is list -> tape. There is no `wick` (that is a 4b knot
  unescaper), `fret`, or `build`.

### 2c - bit arithmetic

`bex` `can` `cat` `clz` `ctz` `cut` `end` `fil` `ham` `hew` `lsh` `met` `rap`
`rep` `rev` `rig` `rip` `rsh` `run` `rut` `sew` `swp` `xeb`, plus the `+fe`
core with arms `dif` `inv` `net` `out` `rol` `ror` `sum` `sit`.

- `(cut a b c)` bit-offset substring lives here. (`run`/`rut` here mean
  "turn atom slices", unrelated to anything in 2a.) There are no `bi+`/`bi-`
  formulas or runes.

### 2d - bit logic

`(con a b)` bitwise OR, `(dis a b)` bitwise AND, `(mix a b)` bitwise XOR,
`(not a b c)` NOTs the bottom `b` blocks of size `a` of `c`.

- The con/dis names are inverted relative to conventional logic because 0 is
  true in Hoon. Don't guess; these two are the classic traps.

### 2e - insecure hashing

`(mug a)` - fast non-crypto scrambler (described in 2e as a 31-bit
murmur3-based hash; note the docs' own 2f page inconsistently calls it
"the 31-bit nonzero FNV-1a hash" - a genuine upstream inconsistency).
`(muk syd len key)` - 32-bit MurmurHash3.

- There is no `cass` formula (`cass` is the 4b tape lower-caser).

### 2f - noun ordering

`(aor ...)` alphabetical byte-wise, `(dor ...)` depth/numeric, `(gor ...)`
single-mug order (ties broken by `dor`), `(mor ...)` double-mug order. These
are the comparators used by the sorted map cores. No `one`, `dep`, or `alph`.

### 2g - unsigned powers

`(pow a b)` confirmed. `(sqt a)` returns `[p=@ q=@]` (result + remainder).

### 2h - set logic

One core, `+in`, with arms `all` `any` `apt` `bif` `del` `dif` `dig` `gas`
`has` `int` `put` `rep` `run` `tap` `uni` `wyt`.

- Membership is `(has set el)` - there is no `gul`.
- Set ops: `(uni ...)` union, `(int ...)` intersection, `(dif ...)`
  difference, `(put s e)` insert, `(del s e)` delete, `(wyt s)` size,
  `(tap s)` to-list.

### 2i - map logic

Core `+by`, arms `all` `any` `apt` `bif` `del` `dif` `dig` `gas` `get` `got`
`gut` `has` `int` `jab` `key` `mar` `put` `rep` `rib` `run` `tap` `uni` `uno`
`urn` `wyt` `val`.

- `(get by key)` returns a `(unit _)`; it does not crash. `(got by key)` is
  `(need (get by key))` and crashes on a missing key. `(gut by key def)` takes
  a default. `(has by key)` is the `!=(~ (get ...))` flag.
- Old-style `bif:by` calls (key+value, insert-if-absent) now fail silently;
  `bif` takes a key alone.

### 2j - jar and jug

Core `+ja` (jar; arms `get` `add`); core `+ju` (jug; arms `del` `gas` `get`
`has` `put`).

### 2k - queues

Core `+to`, arms `apt` `bal` `dep` `gas` `get` `nap` `nip` `put` `tap` `top`.
(`dep` here is queue depth, unrelated to any 2f ordering formula.)

### 2l - container from container

`(malt ...)` map from list, `(molt ...)` map from pair-list, `(silt ...)` set
from list.

### 2m - container from noun

Core `+nl` with arms `le` `my` `si` `snag` `weld`; formulas `(ly ...)` =
`le:nl`, `(my ...)` = `my:nl`, `(sy ...)` = `si:nl`.

### 2n - functional hacks

`aftr` `cork` `corl` `curr` `cury` `fore` `head` `lead` `late` `same` `succ`
`tail` `test`.

- `(cork a b)` composes gates forward; `(corl ...)` backward, preserving left
  context. `(cury ...)` curries left, `(curr ...)` curries right. There is no
  `slum` here (that is 4n) and no `curry`/`uncurry`.

### 2o - normalizing containers

Mold generators: `(jar ...)` map of lists, `(jug ...)` map of sets,
`(map ...)` treap, `(qeu ...)` queue treap, `(set ...)` set treap.

### 2p - serialization

`(jam a)` noun -> atom, `(cue a)` atom -> noun; exact inverses. Internal
helpers `mat` (length-encode) and `rub` (length-decode). Jam is structural;
use `~=` to avoid duplicate-noun blowups.

### 2q - molds

`$axis` `$bean` `$flag` `$char` `$cord` `$byts` `$date` `$knot` `$noun`
`$path` `$stud` `$tang` `$tank` `$tape` `$tour` `$tarp` `$term` `$wain`
`$wall`. (No `$cage`, `$vase`, `$wire`, or `$duct` in this list - those are
elsewhere, e.g. `$vase` is defined in the Gall/types docs.)

## Layer 3

### 3a - modular and signed ints

- `+egcd`: `(egcd a b)` -> `[d=@ u=@s v=@s]` (extended Euclid).
- `+fo`: modular-arithmetic door over sample `a=@`, arms `dif` `exp` `fra`
  `inv` `pro` `sit` `sum`.
- `+si`: signed-integer core over the zigzag aura `@s`, arms `abs` `dif` `dul`
  `fra` `new` (`[flag atom]` -> `@s`) `old` (`@s` -> `[flag @]`) `pro` `rem`
  `sum` `sun` (`@u` -> `@s`) `syn` (`@s` -> flag) `cmp`.
- There are no `addi`/`subj`/`muli`/`divi`/`modi` formulas anywhere in the
  stdlib.

### 3b - floating point

- Molds: `+fn` (`[%f s=? e=@s a=@u]` | `[%i s=?]` | `[%n ~]`), `+dn` (base-10
  decimal float), `+rn` (parsed decimal).
- `+fl`: arbitrary-precision core; arms include `add` `sub` `mul` `div` `fma`
  `sqt` `lth` `lte` `equ` `gte` `gth` (last five -> `(unit ?)`), `ibl` `uni`
  `xpd` `lug` `drg` (Dragon4) `toi` `ned` `shf` `fli` `swr` `prc` `den` `emn`
  `emx` `spd` `spn` `lfn` `lfe` `zer` `syn` `abs` `emu` `inv` `sun` `san`
  `ead` `grd` `toi`.
- `+rd` `+rs` `+rq` `+rh`: IEEE-754 precision cores, arms `ma` `sea` `bit`
  `add` `sub` `mul` `div` `fma` `sqt` `lth` `lte` `equ` `gte` `gth` `sun`
  `san` `sig` `exp` `toi` `drg` `grd` (`rh` also `tos`/`fos`).
- Conversions: `+rlyd`/`rlys`/`rlyh`/`rlyq` (@rd/@rs/@rh -> dn); `+ryld`/
  `ryls`/`rylh`/`rylq` (dn -> binary float). `+ff` is IEEE-754 formatting.
- There are no `addf`/`subf`/`mulf`/`divf`/`powf` formulas, and no `log`.
  `exp` on these pages is the exponent-field getter, not exponentiation.
  Printing and parsing live in 4m (`scot`/`scow`, `slat`/`slav`/`slaw`).

### 3c - Urbit time

`+year` date -> @da, `+yore` @da -> date, `+yell` @da -> tarp, `+yule`
tarp -> @da, `+yall` @ud days -> `[y m d]`, `+yawn` `[yer mot day]` -> @ud,
`+yelp` @ud -> leap-year flag, and the `+yo` constants (`cet` 36.524, `day`
86.400, `era` 146.097, `hor` 3.600, `jes`, `mit` 60, `moh`, `moy`,
`qad` 126.144.001, `yer` 31.536.000).

- There is no `slum` here (that is 4n). Date printing/parsing goes through
  4m: `scot`/`scow` with `%da`; parsing uses `slaw` with `%da`.

### 3d - SHA family

Names are Hoon-style, not `sha256`/`sha.256`:

- `+shax` = SHA-256 (`ruz=@` -> `@`); `+shaz` = SHA-512; `+shan` = SHA-1
  (marked deprecated/insecure).
- `+shay` / `+shal` = SHA-256 / SHA-512 with byte length (`[len=@u ruz=@]`);
  `+shas` salted (`[sal ruz]`); `+shaf` salted truncated to 128 bits; `+shad`
  double SHA-256; `+sham` any noun -> `@uvH`.
- `+og` = SHA-256-seeded RNG door (arms `rad` `rads` `raw` `raws`).

### 3f - scrambling

- `+un`: `wren`/`wred` reversible byte-string scramble/unscramble (inverse
  pair), `xafo`/`xaro` mod-255 add/sub, `zaft`/`zart` and `zyft`/`zyrt`
  S-box lookup/reverse.
- `+ob`: `fein`/`fynd` conceal/restore planet atoms, `feis`/`tail` 4-round
  generalized Feistel, `fee`/`feen`/`fe`/`fen` Feistel cipher + inverses,
  `eff` murmur3 PRF, `raku` key list.

### 3g - molds and mold-builders

`$coin` (noun-literal syntax), `$dime` (`[p=@ta q=@]` - an aura term paired
with an atom), `$edge`, `$hair` (`[p=@ud q=@ud]`), `$nail` (`[p=hair
q=tape]`), `$pint`, `$rule`, `$spot` (`[p=path q=pint]`), `$tone`, `$toon`,
plus `+like` and `+wonk`. This is the parsing/vocabulary layer; atom
printing/parsing formulas cross-reference 4m.

## Layer 4

### 4a - exotic bases

- `+po`: phonetic base - `sis`/`dex` syllable tables, `ind`/`ins` (@tas ->
  `(unit @)`) suffix/prefix parse, `tod`/`tos` index -> syllable atom.
- `+fa`: base58check - `cha` (@c -> `(unit @uF)`), `tok` checksum, `pad`,
  `enc`, `den` (@ux -> `(unit @ux)`).
- There is no `scus` here and no `co` core - `co` lives in 4k.

### 4b - text processing

`cass`/`cuss` tape -> tape lower/upper, `crip` tape -> cord, `mesc` tape
escape, `runt`, `sand`/`sane` (@ta -> gate -> `(unit @)`/flag), `taft`
(@t -> @c), `teff` (@t -> byte length), `tuft` (@c -> @t), `trim` (wet gate
over `(list)`, splits first n), `trip` cord -> tape, `tuba` tape -> (list
@c), `tufa` (list @c) -> tape, `wack`/`wick` knot escape/unescape, `woad`/
`wood` cord unescape/escape, plus the deprecated `+at` atom-printing core.

- `scot`/`scow` are **4m**, not 4b. `reel` is 2b. `fall` is 2a (unwraps a
  unit with a default - it is not a parser). `cut` is 2c (bit substring).
- `hist`, `jerk`, and `latch` do not appear anywhere in the current docs;
  `cram` is a Vere runtime command (backup snapshot), not a Hoon formula.
  Verify these three against hoon.hoon source if you ever see them.

### 4c - tank printer

- `+wash`: `[[tab=@ edg=@] tac=tank]` -> wall. `+re`: engine core (sample =
  tank; arms `ram` tank -> tape, `win` [tab edg] -> wall). `+show` is a
  deprecated pretty-printer.
- `$tank` itself is defined in 2q with exactly three cases:
  `[%leaf p=tape]`, `[%palm p=(qual tape tape tape tape) q=(list tank)]`,
  `[%rose p=(trel tape tape tape) q=(list tank)]`. `$wall` is `(list tape)`,
  not `(list tank)`.
- The `num`/`gram`/`bunt`/`balm`/`matt` tank cases are pre-2023 Hoon. Do not
  write them. There is no `writ` formula.

### 4k - atom printing and the render engine

The `+co` render engine: arms `rend`/`rent` (plus `rear`) and the vane
support cores (`a-co` through `ro-co`). `scot`/`scow` in 4m are one-liners
over it: `~(rend co %$ mol)` / `~(rent co %$ mol)`.

### 4m - formatting

- `+scot`: `$dime` -> `$cord` - `|=(mol=dime ~(rent co %$ mol))`.
- `+scow`: `$dime` -> `$tape` - `|=(mol=dime ~(rend co %$ mol))`.
  Example: `(scow %da ~2014.6.6)`. A dime is an aura term + value, so
  "print an atom in an aura" is `(scot %ud 42)`-style via a dime.
- `+slat` (@tas -> gate -> `(unit @)`), `+slav` ([mod=@tas txt=@ta] -> @,
  crashes on failure), `+slaw` ([mod=@tas txt=@ta] -> `(unit @)`), `+slay`
  (@t -> `(unit coin)`).
- `+pave`/`+pout` path <-> pith; `+smyt`/`+spat`/`+spud` path -> tank/cord/
  tape; `+stab` @t -> path (crashes on failure); `+stip` parser core
  (`swot`/`spot`); `+stap` path parser rule.

### 4n - virtualization

`+slum`: gate + sample -> untyped result via raw `.*` Nock. No typed
signature is given in the docs.

## 4d-4j, 4o, 5a-5f

Not re-verified against the live docs in the last pass. Read the vendored
subpages under `docs/upstream/hoon/stdlib/` before relying on anything here:
parsing/vocabulary layers (4d-4j), AST/compiler molds (4o), and compiler
internals (5a-5f).

## Verification rule

When you need an exact signature, read the corresponding page under
`docs/upstream/hoon/stdlib/` (each subpage is vendored by
`scripts/vendor-docs.sh`). If it is not there, ask the user or test on a ship:

```hoon
> (help add)
> (add 1 2)
```

Never write a formula call you have not seen in these docs.
