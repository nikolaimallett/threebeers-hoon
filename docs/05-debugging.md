# Debugging Hoon

## Error messages

| Message | Meaning | Fix |
| --- | --- | --- |
| `syntax error at [line col]` | parse failure | check rune fanout and indentation AT that line; errors cascade - fix the first one |
| `nest-fail` | value does not nest under its type | print the type with `~!('tag' expr)`; check `^+`/`^-` annotations |
| `find.<face>` | unbound name | check imports (`/-` for /sur, `/+` for /lib), `=>` scope, spelling |
| `find.$` | undeclared variable - a limb that is not in the subject | check spelling, pins, imports |
| `mint-vain` | a branch can never be taken (extra `?-` case, never-taken `?+` case, `?^`/`?@` on a known-shaped wing) | remove the dead branch or fix the test |
| `mint-lost` | missing union case in `?-`, or the untaken branch of a degenerate `?:` | add the case |

Traces: `~|('message' expr)` prints `message` when `expr` crashes at runtime
(the runtime counterpart of `~!`). For a crash, read the trace from the
innermost `~|`/`!:` outward.
`!:(trace expr)` does the same but **breaks tail-call optimization** - delete
before shipping. `!.` disables tracing. `~!('tag' expr)` prints the TYPE of
`expr` when compilation fails. `!,` dumps the AST.

Hints (`~&`, `~?`, `~_`, `~|`) have no semantics; they only print. `~&` with
`>`, `>>`, `>>>` sets log level.

Infinite loops: `Ctrl+C` in the dojo. `|verb` makes the kernel print verbose traces.

## Binary-search debugging

Replace suspicious expressions with `!!` (stub) and narrow down: if the file
still compiles, the crash is not in that expression. Peel the file in half.

## Type inference aids

- `?>  (=x y)  expr` crashes unless the test holds - also teaches the compiler.
- `?<` is the negative assertion.
- `?=` with weak patterns (`[%foo *]`) drives branch specialization.
- `?=` does NOT validate atomic auras (`?=(@ud x)` proves nothing about the
  value's range).

## Unit tests

Framework: the `-test` thread and `/lib/test.hoon`.

- Write test arms named `+test-<something>` returning `$tang`.
- `/lib/test.hoon` provides `+expect-eq`, `+expect`, `+expect-fail`,
  `+run-chain`, and `+category`.
- Run with the full path prefix, e.g. `-test %/tests/lib/naive ~`.
- Fences (`?>` assertions) inside libraries double as runtime checks.

Details: `docs/upstream/build-on-urbit/userspace/unit-tests.md`.

## Interactive evaluation

The plain dojo cannot evaluate fas runes (`/-`, `/+`). Use:

```hoon
> =foo -build-file /===/lib/foo/hoon
> (bar:foo)
> (help bar:foo)
```

For agents, Gall virtualizes crashes: a crashing poke yields a nack, so
intentional `!!` on bad input is safe in `on-poke`.
