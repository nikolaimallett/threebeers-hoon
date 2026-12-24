# Hoon style guide (digest)

Source: `docs/upstream/hoon/style.md`. These rules are enforced by human
review and, mechanically, by the compiler (indentation).

## Layout

- **Wide form** `rune(a b c)` for short, flat expressions.
- **Tall form** with backstep indentation for anything nested:

```hoon
?|  p1
    p2
==
```

- Indentation is a fixed backstep from the rune's column; all arguments of one
  rune share a column. Getting a column wrong is a syntax error.
- **Fixed sequences** (fixed-arity runes) are comma-terminated in wide form;
  **variable sequences** end with `==` in tall form.
- Kingside/queenside pairs: in tall form the first argument sits at one
  backstep, remaining arguments at another (`%-  gate` / arg indented).
- Collapsible terminators: a final `)` may replace `==` where shapes match.

## Names

- Verbose, descriptive names. Never abbreviate. `quantity` not `qty`.
- Short names (`a`, `b`, `p`, `q`) only where they are the local convention.

## Whitespace and comments

- **No blank lines anywhere in a Hoon file.** Use a `::`-only line where a
  blank line would go. Never two `::`-only lines in a row.
- No crowded comments (comment jammed against code); keep comments on their
  own lines or separated by spaces.
- No megalithic comments (walls of prose). Prefer short, precise comments.
- Breathing comments: a `::` line between logical sections.
- Formal comments: simple (`::  description`) for one-liners; complex form
  with `::` banner lines for multi-paragraph explanations.
- Feature comments on definitions: `::  $foo: what this is`.
- Product comments: `::  (description of what the expression produces)`.
- Flow comments explain control flow with a legend (`if,` / `then,` /
  `else,`); they are embedded in stack traces, so write them for a debugger's
  reader.
- Development comments flag unfinished or provisional code for maintainers.

## Grading (target B or better)

- **F** - incomplete / broken.
- **D** - compiles.
- **C** - D + conventions (layout, names).
- **B** - C + every face that merits explanation is annotated with a formal
  comment (one of the four types: feature, product, flow, development).
- **A** - B + every `%constant` defined and named at its use site.

Any incorrect comment (wrong `::` usage that changes parsing) drops the file to
D.

## Idiomatic preferences

- Use `?.` when the true branch is much heavier than the false branch.
- Use `?+` (switch with default) over chains of `?:`.
- Prefer `=+` pins over repeated subexpressions.
- Use `~=` on recursive tree rewrites to avoid duplicate-noun O(n) compares.
- Use `~|` traces during development; remove or convert to `?>` assertions.
