# AGENTS.md - Hoon development rules

This repository is a Hoon desk template for Urbit. These rules apply to every
file you write or edit here.

## Source of truth

All reference material is local. Do not fetch anything from the internet.

- `docs/01-hoon-language.md` - syntax, runes, cores, auras, subject mechanics.
- `docs/02-standard-library.md` - stdlib formulas by layer.
- `docs/03-gall-agents.md` - Gall agents (the app framework), cards, marks, lifecycle.
- `docs/04-style-guide.md` - mandatory style rules.
- `docs/05-debugging.md` - error messages and how to fix them, unit tests.
- `docs/06-cheatsheet.md` - quick lookup tables.
- `docs/upstream/` (if present) - verbatim mirror of https://docs.urbit.org.
  This is authoritative. If a digest in `docs/01`-`06` and `docs/upstream/`
  disagree, upstream wins. If something you need is not in any of these,
  say so rather than inventing Hoon syntax or stdlib formulas.

## Hard rules (the compiler will reject violations)

1. **LF line endings only.** Never write CRLF into any file.
2. **No blank lines in `.hoon` files.** Hoon has no blank-line syntax. Where a
   blank line would help readability, use a line containing only `::`.
   Never put two `::`-only lines in a row.
3. **Never abbreviate names.** Hoon style requires verbose, descriptive names
   (`quantity`, not `qty`). No single-letter variables except in tiny scopes
   where the short name is the documented convention (`a`, `b`, `p`, `q`).
4. **Indentation is semantic.** Hoon uses fixed backstep columns; misaligned
   code is a syntax error, not a style issue. Read `docs/04-style-guide.md`
   before writing multi-line expressions.
5. **Don't invent formulas.** Only use stdlib formulas you can find in
   `docs/02-standard-library.md` or `docs/upstream/hoon/stdlib*`. If unsure a
   formula exists or its signature, flag it instead of guessing.

## Style you must follow when writing Hoon

- Wide form for short expressions, tall form for anything nested or heavy.
- Use irregular sugar where it is idiomatic (`(add 1 2)` for `%-`, `|(` for
  `?|`), but keep irregular forms only where a Hoon programmer would use them.
- Pin named values with `=+` rather than inlining repeated expressions.
- Use `=>` (tisgar) to change the subject for a block, never mutate globals
  (there are none).
- Traps `|-` for recursion; `$(...)` inside a trap re-evaluates with changes.
- Comment every non-trivial file at the top with a feature comment describing
  what it is: `::  /lib/foo.hoon - description`.
- Grade your code like the style guide: compilable (D) is the floor; aim for
  annotated (B) with `^+` type declarations on arm samples and `^-` on results.

## Debugging workflow

- `!!` is a compile/runtime stub marker: `~|('what happened' !!)` prints a
  trace message. Use it while developing; remove before finishing.
- `!:` adds a trace to an expression (breaks tail-call optimization; only for
  debugging).
- Type errors: `nest-fail` means a type mismatch; `find.<face>` means an
  unbound name; `find.$` means an undeclared variable; `mint-vain` and
  `mint-lost` mean a branch can never be taken / a case is missing. See
  `docs/05-debugging.md`.
- To test a file interactively, build it with the `-build-file` thread
  (`=foo -build-file /===/lib/foo/hoon`, then `(bar:foo)`) because the plain
  dojo does not evaluate Ford runes.

## Repo layout

```
app/   Gall agents (apps), one directory per app: app/<name>/hoon
lib/   libraries imported with /+  (i.e. /lib/foo.hoon)
sur/   molds and data types imported with /-  (i.e. /sur/foo.hoon)
mar/   mark conversion files (data format <-> Hoon types)
gen/   command-line generators
```

Imports: `/-  face` pulls `/sur/face.hoon`; `/+  face` pulls `/lib/face.hoon`.
Both take a single space between names, support `xyz=foo` renaming and `*foo`
face-stripping. See `docs/01-hoon-language.md` section on fas runes.

## When in doubt

Prefer the vendored upstream docs, then the digests, then ask the user.
Never guess Hoon syntax. A wrong rune fanout produces cascading syntax errors
that look like unrelated failures elsewhere in the file.
