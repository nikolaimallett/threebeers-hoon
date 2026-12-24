# The Hoon language - reference

Condensed from https://docs.urbit.org (hoon/basic, auras, rune/*, limbs,
irregular, generators). If `docs/upstream/` is vendored, it is authoritative.

## 1. Nouns

Everything in Urbit is a **noun**: either an **atom** (an unbounded unsigned
integer) or a **cell** `[p q]` (an ordered pair of two nouns). Nouns are
immutable and structurally shared; there are no pointers to mutate. Hoon
compiles to Nock, a minimal functional computation model over this tree data.

Because everything is a tree of nouns, every data structure (lists, maps, sets,
cores) is just a differently-shaped tree, and every function is a tree rewrite.

## 2. Types

Types are Hoon data (`$type`), checked at compile time. When the compiler
can't reconcile a value with its declared type it reports **nest-fail**.

The type grammar is recursive:

```hoon
$type = ?(atom cell ...)
```

Canonical type forms:

- `$type` - the top type; every noun has it.
- `$atom`, `$cell` - the two base shapes.
- `[%atom p=term q=(unit @)]` - an atom with an optional aura name `p` and
  bitwidth `q`.
- `[%cell p=type q=type]` - a cell of two types.
- `[%core p=type q=(map term hoon)]` - a core: sample type `p`, arms `q`.
- `[%face p=term q=type]` - a named binding of a type.
- `[%fork p=(set type)]` - a union (fork) of types; written `?(%a %b ...)`.
- `[%hold p=type q=hoon]` - a type held with an embedded Hoon expression.
- `$--` - a type-definition header inside core/mold builders.

A **mold** is a type used as a pattern or constraint. Mold builders
(`$:` cells, `$?` unions, `$=` definitions) let you write composite molds:

```hoon
+$  card
  $:  %give
      =ship
      =path
      =vase
  ==
```

Type checking is **structural and compile-time**: a value must nest under its
declared type. `*` is the wet (unchecked) type; use it only at boundaries.

## 3. Auras

An **aura** is a system of nested "soft types" on atoms, used to track how an
atom is to be interpreted - for type checking and pretty printing. Auras nest
by name prefix/substring but never "sideways" (`@ud` nests under `@u` but not
under `@ux`). They are **non-coercive**: conversion between auras goes via the
empty aura `@`, which the irregular cast sugar does implicitly
(`` `@ud`'foo' `` = `^-(@ud ^-(@ 'foo'))`). Capitalized letters at the end of
an aura name give the bitwidth as binary powers of two starting from `A`
(`@udD` = 8-bit decimal, `@tD` = 8-bit text, `@rhE` = 16-bit float,
`@uxG` = 64-bit hex, `@uvJ` = 512-bit unsigned, frequent for entropy).

Official table (verbatim from docs.urbit.org/hoon/auras.md):

```
Aura         Meaning                                 Example Literal Syntax
-------------------------------------------------------------------------
@            empty aura
@c           UTF-32                                  ~-~45fed
@d           date
  @da        absolute date                           ~2018.5.14..22.31.46..1435
  @dr        relative date (ie, timespan)            ~h5.m30.s12
@f           Loobean (for compiler, not castable)    &
@i           Internet address
  @if        IPv4 address                            .195.198.143.90
  @is        IPv6 address                            .0.0.0.0.0.1c.c3c6.8f5a
@n           nil (for compiler, not castable)        ~
@p           phonemic base (ship name)               ~sorreg-namtyv
@q           phonemic base, unscrambled              .~litsyn-polbel
@r           IEEE 754 floating-point
  @rh        half precision (16 bits)                .~~3.14
  @rs        single precision (32 bits)               .6.022141e23
  @rd        double precision (64 bits)               .~6.02214085774e23
  @rq        quad precision (128 bits)                .~~~6.02214085774e23
@s           signed integer, sign bit low
  @sb        signed binary                           --0b11.1000
  @sd        signed decimal                          --1.000.056
  @si        signed decimal, no separator            --1000056
  @sv        signed base32                           -0v1df64.49beg
  @sw        signed base64                           --0wbnC.8haTg
  @sx        signed hexadecimal                      -0x5f5.e138
@t           UTF-8 text (cord)                       'howdy'
  @ta        URL-safe path element text (knot)       ~.howdy
    @tas     short name text (term)                  %howdy
@u           unsigned integer
  @ub        unsigned binary                         0b11.1000
  @ud        unsigned decimal                        1.000.056
  @ui        unsigned decimal, no separator          1000056
  @uv        unsigned base32                         0v1df64.49beg
  @uw        unsigned base64                         0wbnC.8haTg
  @ux        unsigned hexadecimal                    0x5f5.e138
@x           unsigned hexadecimal, no separator      0xf5fe138
```

Text types to keep straight:

- **cord** `@t` - `'single'` quotes.
- **knot** `@ta` - `~.url-safe`, path elements.
- **term** `@tas` - `%shortname`.
- **tape** - NOT an aura: a tape is `(list @c)`, written `"double"` quotes.

Bunting: the bunt value for every aura is `0` except `@da`, which bunts to
`~2000.1.1`. A bunt of 0 is convenient when working with loobeans.

## 4. Cores and the subject

Hoon has no global scope and no traditional environment. Expressions are
evaluated in a **subject** - a tree of values. A **core** is a pair of a
**sample** (the core's data) and **arms** (named computations, a map of
Hoon). A **gate** is a core with a single `$` arm: a function. Calling a gate
produces a new core whose sample is the old sample replaced by the arguments.

- `|=` makes a dry gate (sample type known at compile time).
- `|*` makes a wet gate (unchecked).
- `|_` makes a **door**: sample plus `++` arms; a door is called with `%~`.
- `|-` makes a trap: a recursive gate that can `$(...)` itself.

The subject is changed with tis runes (`=>`, `=+`, `=|`, ...). `=>` evaluates
an expression in a modified subject; `=+` pins a named value; `=|` bunts a mold to its default value.

### Limbs and wings

References into the subject are **limbs** (single tokens) or **wings** (a
sequence of limbs). A wing resolves from inside out. Key limbs:

- `-.` head of a cell, `+.` tail of a cell
- `i.` head of a list, `t.` tail of a list
- `n.` node value of a tree, `l.` / `r.` branches
- `+<` / `+>` / `-<-` and friends address deeper limbs (see limbs docs)
- `+2`, `+6` address core internals: `(foo baz)` desugars to
  `=+(foo =>(%=(+2 +6 baz:+3) $))` - pin `foo`, change its sample slot, call `$`

Wings can be used as `arm:wing`, and `..arm` prepends the whole current core.
Full lark table: `docs/upstream/hoon/limbs/limb.md` and `wing.md`.

## 5. Runes

A rune is a prefix operator written with a punctuation glyph. Every rune has
fixed or variable fanout (argument count); a wrong fanout produces cascading
`syntax error at [line col]` messages. Families:

| Rune | Family | Purpose |
| --- | --- | --- |
| `\|` bar | cores | gates, doors, traps, cores |
| `$` buc | structures | type definitions and validation |
| `%` cen | calls | evaluating `$` arms / door arms |
| `:` col | cells | cell construction |
| `.` dot | nock | scry, equality, increment |
| `/` fas | imports | /sur and /lib imports, mark gates |
| `^` ket | casts | type casting |
| `+` lus | arms | arm and mold definitions in cores |
| `;` mic | make | n-ary calls, monadic bind |
| `~` sig | hints | tracing, printing, jets (no semantics) |
| `=` tis | subject | subject modification |
| `?` wut | conditionals | branching, logic, pattern tests |
| `!` zap | wild | stubs, traces, vase operations |

### bar - cores

| Rune | Name | Meaning |
| --- | --- | --- |
| `\|= bartis` | dry gate | `\|=  a=@  (add a 1)` |
| `\. bardot` | trap | core with one arm `$` |
| `\|- barhep` | recursive trap | self-recursive gate; `$(...)` re-invokes |
| `\|* bartar` | wet gate | unchecked gate |
| `\|$ barbuc` | mold builder | body is in pattern mode |
| `\|_ barcab` | **door** | sample + `++` arms; the agent/app form |
| `\|: barcol` | barcol | gate with a custom sample |
| `\|% barcen` | dry core | core with `++` arms, no sample |
| `\|^ barket` | wet multi-arm core | `$` arm evaluated immediately |
| `\|@ barpat` | wet core | |
| `\|? barwut` | lead trap | |
| `\|~ barsig` | iron gate | |

### tis - subject

| Rune | Name | Meaning |
| --- | --- | --- |
| `=> tisgar` | change subject | evaluates body in modified subject |
| `=< tisgal` | inverted compose | `=>` backwards |
| `=+ tislus` | pin named | `=+  foo  ...` binds `foo` |
| `=- tishep` | re-pin in place | |
| `=/ tisfas` | build+pin | typed or inferred |
| `=; tismic` | subject from a cell of pins | |
| `=\| tisbar` | bunt | pins a mold bunted to its default (expands to `=+(*p q)`) |
| `=. tisdot` | one leg changed, type-preserving | |
| `=: tiscol` | many legs changed | |
| `=? tiswut` | conditional leg change | |
| `=^ tisket` | pin head + change leg | state machines |
| `=* tistar` | deferred pin | `=* state -` idiom |
| `=, tiscom` | expose a namespace | `=,  sole` after `/-  sole` |
| `=~ tissig` | compose many subject changes | |

### cen - calls

| Rune | Name | Meaning |
| --- | --- | --- |
| `%- cenhep` | call gate | `%-  gate  sample`; sugar `(gate a b)` |
| `%~ censig` | call door arm | `~(arm door args)`; `%-` is the same call unsugared |
| `%: cencol` | n-ary call | tall form needs `==` terminator |
| `%. cendot` | inverted call | sample first, gate second |
| `%+ cenlus` | call with cell sample | `` %+(add-triple 1 [2 3]) `` |
| `%^ cenket` | call with triple sample | |
| `%_ cencab` | resolve wing with changes, type-preserving | |
| `%* centar` | evaluate expr, then resolve wing with changes | |
| `%= centis` | resolve wing with changes | `foo(p 42, +3 99)` |

### wut - conditionals and logic

All `?` runes reduce to `?:` and/or `?=`. The compiler specializes branches
when the `?:` condition is a `?=` on a subject leg, and analyzes arbitrary
boolean logic (`?&`/`?|`/`?!`) with full short-circuiting. `.=` equality is
NOT analyzed. The compiler rejects degenerate branches at compile time
(an untaken `?:` branch or missing `?-` case is `mint-lost`; an extra `?-` case, a never-taken `?+` case, or `?^`/`?@` on a wing of known shape is `mint-vain`).

| Rune | Name | Meaning |
| --- | --- | --- |
| `?: wutcol` | if | `?:(p q r)`; p must be loobean |
| `?. wutdot` | inverted if | use when the true branch is heavier |
| `?- wuthep` | switch, no default | matches a union; missing case = mint-lost, extra = mint-vain |
| `?+ wutlus` | switch with default | `?+  p  default  case...  ==` |
| `?^ wutket` | branch on cell | q if wing is a cell, r if atom |
| `?@ wutpat` | branch on atom | q if wing is an atom, r if cell |
| `?~ wutsig` | branch on null | only for true null `~`, never `0` |
| `?= wuttis` | pattern test | `?=(pattern wing)` -> `&`/`\|`; NOT for atomic auras |
| `?> wutgar` | assert true | crashes if false; also aids inference |
| `?< wutgal` | assert false | crashes if true |
| `?& wutpam` | AND | sugar `&(a b c)` |
| `?\| wutbar` | OR | sugar `\|(a b c)` |
| `?! wutzap` | NOT | sugar `!(p)` |

Loobean values are `&` (true) and `\|` (false); they print `%.y` and `%.n`.

### sig - hints (no semantics; Nock 11)

| Rune | Name | Meaning |
| --- | --- | --- |
| `~> siggar` | raw hint | passes a term to the interpreter |
| `~< siggal` | raw hint on product | jet hints only |
| `~\| sigbar` | trace printf | prints on crash: `~\|('msg' !!)` |
| `~_ sigcab` | trace tank | `~_` with a `$tank` |
| `~& sigpam` | debug printf | `>`/`>>`/`>>>` set log level |
| `~? sigwut` | conditional printf | prints only if condition true |
| `~! sigzap` | print type on compile fail | `~!('foo' a)` shows `! @t` in trace |
| `~= sigtis` | dedup identical nouns | avoids O(n) duplicate comparisons |
| `~+ siglus` | cache | memoizes an expensive computation |
| `~% sigcen` | jet registration | registers a core for C jets |
| `~/ sigfas` | gate jet | `~/  %add  \|= ...`; expands to `~%(p +7 ~ q)` |
| `~$ sigbuc` | profiling counter | needs `urbit -P`; results in `.urb/put/profile/` |

### zap - wild

| Rune | Meaning |
| --- | --- |
| `!!` | zapzap: deliberate crash (stub) (used inside `~\|` traces) |
| `!: p q` | print `p` in the trace when `q` fails - breaks tail-call optimization |
| `!. p` | zapdot: turn off stack tracing for `p` |
| `!, p` | dump the AST of `p` |
| `!< p` | decel: convert a vase to a typed noun |
| `!> p` | zapgar (accel): wrap a noun in its type (`$vase`) |
| `!< p` | zapgal (decel): extract a vase to a mold, else `nest-fail` |
| `!; p` | zapmic: wrap a noun in its type (raw vase) |
| `!= p` | zaptis: the Nock formula for a Hoon expression |
| `!? v p` | zapwut: restrict Hoon version (versions count down; current is 140) |
| `!@ p q r` | zappat: branch on whether a wing exists - `q` missing, `r` found (order reversed in 2025; old code compiles but takes the wrong branch) |

### ket - casts

- `^-  type  expr` casts `expr` to `type`. Irregular sugar: `` `type`expr ``.
- Use casts only when the value provably nests under the type; otherwise nest-fail.

### dot - nock

- `.=` dottis (Nock 5) tests equality. NOT analyzed by branch inference.
- `.+` dotlus (Nock 4) is the increment sugar `+(x)`; the product has no aura.
  Decrement via `(dec x)`.
- `.?` dotwut (Nock 3) tests cell vs atom.
- `.*` dottar (Nock 2) evaluates with Nock, bypassing the type system.
- `.^` dotket (Nock 12) scrys the global namespace.

### mic - make

- `;<` micgal monadic bind, used by strands/threads.
- `;:` miccol calls a binary gate as an n-ary function.
- `;~` micsig glues a pipeline together (a Kleisli arrow).
- `;;` micmic molds a noun; in current Hoon molds always crash on failure, so
  micmic is strictly unnecessary.
- Sail runes `;/` `;=` `;*` `;+` build XML nodes.
- Note `(f a b c)` is `%:` (cencol) sugar, not a mic rune.

### fas - imports (build runes, handled by Clay now; Ford runes historically)

- `/-  foo, bar` - import structure libraries from `/sur` (molds/types).
- `/+  foo, bar` - import libraries from `/lib` (cores).
- `xyz=foo` renames; `*foo` strips the face (use wings directly).
- Hyphenated `foo-abc` resolves `/sur/foo-abc.hoon`, else `/sur/foo/abc.hoon`.
- `/=  face  /path/to/file` - build and import any `%hoon` file (omit `%hoon`).
- `/*  face  %mark  /path/to/file` - import a file as a mark (a `%hoon` file
  becomes a `@t` of its contents; it is NOT built).
- `/$  face  %from  %to` - mark conversion gate `$-(type-1 type-2)` built from `/mar`.
- `/~  face  $type  /dir` - build+eval every hoon file in a directory into a
  `(map knot type)`.
- `/%  face  %mark` - build the static mark core (`$nave:clay`) for a mark.

The plain dojo does not evaluate fas runes. Workaround:

```hoon
> =foo -build-file /===/lib/foo/hoon
> (bar:foo)
```

## 6. Generators

A generator is a gate the dojo/CLI runs. Bare generator:

```hoon
|=  n=@ud
(add n 1)
```

`%say` generator (access to system knowledge; Dojo appends `~` to collections):

```hoon
:-  %say
|=  [[now=@da eny=@uvJ bec=beak] [args ~] [named ~]]
:-  %noun
...
```

`%ask` generator: `:-  %ask` with the same sample; its product is the sole
effect. Invocation from the dojo: `+dice 6` / `=bet 2`.

## 7. Tall vs wide forms; terminators

Every multi-argument rune has a **wide** form `rune(a b c)` and a **tall** form
with backstep-indented arguments. Fixed sequences are comma-terminated in wide
form; variable sequences end with `==` in tall form. Collapsible terminators:
a trailing `)` can replace `==` when the shapes match. Full rules:
`docs/04-style-guide.md` and `docs/upstream/hoon/rune/terminators.md`.

## 8. Common error messages

- `syntax error at [line col]` - usually a wrong rune fanout; errors cascade,
  so find the FIRST error.
- `nest-fail` - value/type mismatch; use `~!` to print the offending type.
- `find.<face>` - unbound name; check imports and `=>` scope.
- `find.$` - an undeclared variable (a limb that is not in the subject).
- `mint-vain` - a branch that can never be taken: an extra `?-` case, a
  never-taken `?+` case, or `?^`/`?@` on a wing of known shape.
- `mint-lost` - a missing union case in `?-`, or the untaken branch of a
  degenerate `?:`.
- `~\|`, `~|`, `~&`, `~?` are hints, not errors - they only print.

Infinite loops: `Ctrl+C` in the dojo. `!:` traces break tail-call optimization,
so remove them before real work.
