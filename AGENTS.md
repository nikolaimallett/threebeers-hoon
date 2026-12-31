# AGENTS.md

## Project overview

threebeers is a self-hostable, **federated** app for keeping track of the drinks you
drink, implemented in Hoon for Urbit. Every user is a ship; ships replicate a shared
drink catalog (drinks, producers, tags) and a social graph (follows) over the network,
so booze tracking is networked and decentralized rather than tied to one server. A
person keeps a catalog, logs check-ins (an optional half-step rating, note, venue,
tags), and sees a timeline and profile.

It is a Gall agent whose state lives in a vase (`on-save`/`on-load`, versioned). Pages
are server-rendered — the rendering approach (Sail vs glob+JS) is settled by the M0
spike, not by guessing. There is **no signup, no login, no passwords, no sessions** —
identity is the ship. This repo is a port of `nima/threebeers` (Python/FastAPI/SQLite)
to Hoon, **plus federation**, which is new design space the original deliberately did
not have (its non-goal was single-source-of-truth-per-instance). See `design.md` for
the contract and `roadmap.md` for the sequence.

## Critical rules

These cause crashes, data loss, or security failures if violated:

- **LF line endings only.** Never write CRLF into any `.hoon` file; the parser rejects
  it. The repo's `.gitattributes` forces LF on checkout; do not let editors override it.
- **No blank lines in `.hoon` files.** Hoon has no blank-line syntax. Where a blank
  line would help readability, use a line containing only `::`. Never put two `::`-only
  lines in a row.
- **Never abbreviate names.** Hoon style requires verbose, descriptive names
  (`quantity`, not `qty`). No single-letter variables except in tiny scopes where the
  short name is the documented convention (`a`, `b`, `p`, `q`).
- **Indentation is semantic.** Hoon uses fixed backstep columns; misaligned code is a
  syntax error, not a style issue.
- **Don't invent formulas.** Only stdlib formulas findable in `docs/02-standard-library.md`
  or `docs/upstream/hoon/stdlib*`. If something you need is not in the local docs, **say
  so** rather than guessing. Several things this project needs are not in the local docs;
  they are collected in `design.md` §12 as open questions, not resolved by invention.
- **Federation never silently drops a row.** A check-in, delete, or catalog row that
  cannot replicate stays queued with the reason shown. Dropping one is data loss. (The
  original's outbox rule, carried to the network.)
- **Rows are append-only with client-generated ids; deletes are tombstones; merges are
  `merged_into` pointers.** Never hard-delete a row or mutate an id. This is what makes
  ships converge without conflict resolution.
- **The contract docs are amended in the same commit as the code.** Changing `design.md`
  §4/§5/§6 or `flows.md` requires updating them in that commit. No drift.

## Source of truth

All reference material is local. Do not fetch anything from the internet.

- `docs/01-hoon-language.md` - syntax, runes, cores, auras, subject mechanics.
- `docs/02-standard-library.md` - stdlib formulas by layer.
- `docs/03-gall-agents.md` - Gall agents (the app framework), cards, marks, lifecycle.
- `docs/04-style-guide.md` - mandatory Hoon style rules.
- `docs/05-debugging.md` - error messages, traces, unit testing.
- `docs/06-cheatsheet.md` - condensed quick reference.
- `docs/upstream/` - verbatim mirror of https://docs.urbit.org. This is authoritative.
  If a digest in `docs/01`-`06` and `docs/upstream/` disagree, upstream wins.

## Commands

The dev loop runs against a fake (zod) ship — no networking, instant:

```sh
urbit -F zod                                  # 1. create a throwaway ship
# in the dojo:
|new-desk %threebeers                         # 2. create the desk
|mount %threebeers                            # 3. mount it (desk dir appears in the pier)
# 4. sync the repo into the desk dir. sys.kelvin is what |new-desk made and
#    the desk needs to mount, but it is not in the repo, so --delete must not
#    touch it; mar/ is vendored into the repo and syncs like any other dir;
#    the remaining exclusions are reference material the pier has no use for:
rsync -a --delete ./ ~/.urbit/spike/zod/threebeers/ \
    --exclude .git --exclude sys.kelvin \
    --exclude docs --exclude scripts --exclude gen \
    --exclude '*.md' --exclude .DS_Store \
    --exclude .gitignore --exclude .gitattributes
|commit %threebeers                           # 5. register the synced files
|install our %threebeers                      # 6. install and boot the agent
-build-file %/app/threebeers/hoon             # 7. build a file, then call its arms
```

- **Booting the agent:** `|install our %threebeers` is what starts it. Observed on
  the spike pier: `|rein %threebeers [& %threebeers]` alone did not. A successful
  boot prints `gall: booted %threebeers`.
- The dojo does not evaluate Ford runes (`/-`, `/+`, ...) directly. Build a file with the
  `-build-file` thread, then call its arms.
- Unit tests live in `-test` threads; see `docs/05-debugging.md`.
- There is no lint/format tooling configured for Hoon — the style guide (`docs/04`) is
  the rules. Match the existing style.

### This dev machine

- The binary is `~/.urbit/urbit` (not on PATH). `~/.urbit/drive.py '<dojo command>' ...`
  drives the dojo through a pty: it reboots ~zod on every run, waits for the ship to
  go quiet before each command, and writes the run's output to
  `~/.urbit/spike/spike.log` (overwritten each run — no history). It sends `|exit`
  and shuts the ship down at the end, unless `--keep`.
- **Never pipe `drive.py` output to `head` or any command that closes early.** SIGPIPE
  kills the ship mid-boot or mid-command. Always redirect to a file:
  `python3 drive.py --keep '<cmds>' > ~/.urbit/spike/run.out 2>&1`.
- **The pier is fragile.** If `drive.py` is interrupted (Ctrl-C, killed, crashed), the
  pier can be left half-initialized or corrupt. Symptoms: `disk: failed to load`,
  `pier: locked by PID`, `no identity`, or the ship dying after `|new-desk`. When this
  happens, wipe it: `rm -rf ~/.urbit/spike/zod` and start over. A corrupted pier cannot
  be recovered — only replaced.
- **`|new-desk` is interactive and `drive.py` does not answer its prompts.** On a fresh
  pier it should just work, but if the desk directory already exists (from a previous
  run), `|new-desk` asks "overwrite it? (y/N)" and `drive.py` cannot answer — the
  command hangs or is skipped. Always wipe the pier before running `|new-desk`.
- **The ship replays its event log on every boot — `spike.log` can show stale
  failures that are not from the current run.** Ship state is derived from a durable
  event log, and Vere replays that log at boot, re-running past dojo commands and
  re-emitting their output. `drive.py` restarts ~zod every run, so history piles up
  and old commands — including old build errors — replay into `spike.log` before the
  current command's output. A restarted pier is **not** a clean run. For one, rebuild
  the fake ship from scratch: `rm -rf ~/.urbit/spike/zod`, then run `drive.py` again —
  it passes `-F` when the pier is absent, so the ship is recreated fresh with an empty
  event log (redo `|new-desk`/`|mount`/rsync/`|commit`/`|install` afterwards). The
  upstream-recommended faster variant is a pristine baseline copied per run
  (`docs/upstream/build-on-urbit/environment.md`, "Faster fake ship booting": boot
  `zod.new` once, then `rm -r zod && cp -r zod.new zod` per run).
- **The ship's files live under `~/.urbit/spike/zod/`; the desks are `base` and
  `threebeers` (the rsync target above is the `threebeers` desk).**

## Verified on the ship

Ship-verified on the spike pier — build on this, do not re-derive:

- The skeleton in `app/threebeers.hoon` compiles, boots, and its state persists
  across ship reboots. The pattern that works: `+$ card card:agent:gall` in the
  `|%` head, `%- agent:dbug` over a `|_` door, `=* state -` tistarring the state,
  `on-init` returning `` `this ``, `on-load` branching on `-.old` against the
  version tag. Check live state with `:threebeers +dbug`.
- `@` (the empty aura) is a valid aura for row ids — the `sur/` molds compile with
  it.
- `/+  *test` resolves desk-locally — `%base`'s `/lib/test.hoon` is not importable
  from other desks, so it is vendored verbatim into `lib/` (stdlib-only, builds in
  any desk). Run the suite with `-test /=threebeers=/tests/lib/dedupe ~`; all three
  `name-norm` arms pass (`ok=%.y`).
- **Vendored base-desk files** (not written for this project; copied verbatim from
  `%base` so the desk builds standalone): `lib/test.hoon`, `lib/dbug.hoon`,
  `lib/default-agent.hoon`, `lib/skeleton.hoon`, and the seven `mar/` defaults
  (`noun`, `txt`, `json`, `mime`, `bill`, `kelvin`, `hoon`). `app/threebeers.hoon`
  depends on `dbug` + `default-agent` via `/+`; do not hand-edit these — re-copy
  from `%base` when upgrading.
- **`lib/views.hoon`** (pure read-side queries) builds clean with 14 arms, and
  `tests/lib/views.hoon` passes all 19 tests (`ok=%.y`). Ship-verified shapes:
  - **Standalone `i.rows` / `q.i.rows` limb access fails** (`-find` / `find-fork`)
    even on an explicitly-typed `=/  rows=(list checkin)`. Limb access only
    resolves *inside* a `|-` trap loop (`$(rows t.rows)` over `i.rows`) — that is
    how `live-checkins`/`tag-checkins` build. In tests, compare whole lists
    (`~[a b]`, `lent`, full-list `expect-eq`) instead of poking `i.rows`.
  - **A list literal is `~[a b c]`, not `[a b c]`.** `[a b]` is a 2-cell `[p q]`;
    `expect-eq` against a `(list X)` needs the `~[...]` form or it nest-fails.
  - **`=(set)` construction:** `` `(set @)`~ `` is the empty set; add with
    `~(put in ...)`. `` `(set @)`[x] `` is a nest-fail (the set mold is a trie,
    not a list). Build a `(map @ (set @))` with `` `(map @ (set @))`~ `` +
    `~(put by ...)` — `malt` cannot infer a pair type from an empty list.
  - **`=+` / `=/` bindings need `name=value`** (or `name=(...)`); a space between
    name and value (`=+  rows  (...)`) is a syntax error.
  - **Field access on a formula result must be bound first:** `=/  rip  (yell at)`
    then `d.rip`; the inline `d.(yell at)` sugar is a syntax error.
  - **`@da` literals** use `~YYYY.M.D..H.M.S..milli` (e.g. `~2023.1.1..12.0.0..0000`);
    a malformed segment is a syntax error, not a type error.
  - **`day-num`** = `d.(yell at)` via a bound `yell` result: a `$tarp`'s `d` field
    is the absolute day number, so same-day check-ins share a day-num. This sidesteps
    the `date` mold's nested field access (`y.a.d` / `y.yr`), which is `-find` on this
    compiler even though `year d` compiles (probed).

## Project layout

```
app/   Gall agents (apps): app/<name>.hoon (flat file, per the desk skeleton)
lib/   libraries imported with /+  (i.e. /lib/foo.hoon)
sur/   molds and data types imported with /-  (i.e. /sur/foo.hoon)
mar/   mark conversion files (data format <-> Hoon types)
gen/   command-line generators
docs/  the local Hoon reference (above)
tests/ unit tests, run as -test threads
```

Imports: `/-  face` pulls `/sur/face.hoon`; `/+  face` pulls `/lib/foo.hoon`. Both take
a single space between names, support `xyz=foo` renaming and `*foo` face-stripping. See
`docs/01-hoon-language.md` section on fas runes.

Root docs are the project's memory:

- `design.md` — the contract: §4 identity/federation, §5 data model, §6 API. Read before
  changing those sections.
- `flows.md` — per-screen flows and the product detail behind `design.md`.
- `roadmap.md` — milestones and the deferred shelf.
- `ui.md` — UI rules: motivated design only, plain literal copy, no context leakage. Read
  before building or changing any user-facing screen.

## Naming conventions

- Hoon files are lowercase; agent/lib/sur/mar names are verbose and descriptive (no
  abbreviations — see Critical rules).
- Marks and molds follow the desk convention: a mold in `sur/` is the type; a mark in
  `mar/` converts it to/from a wire format.
- The app/desk is named `threebeers`.

## Code conventions

- Grade code like the style guide: compilable (D) is the floor; aim for annotated (B)
  with `^+` type declarations on arm samples and `^-` on results.
- Wide form for short expressions; tall form for anything nested or heavy. Use irregular
  sugar where idiomatic (`(add 1 2)`, `|(`), but keep irregular forms only where a Hoon
  programmer would use them.
- Pin named values with `=+` rather than inlining repeated expressions. Use `=>` (tisgar)
  to change the subject for a block; there are no globals to mutate. Traps `|-` for
  recursion; `$(...)` re-evaluates with changes.
- Comment every non-trivial file at the top with a feature comment:
  `::  /lib/foo.hoon - description`.
- No SSR frameworks on the client (no React/Svelte/Vue). Keep custom JS small and single
  purpose. No npm, no bundlers, no CSS frameworks with build steps — plain CSS or a single
  vendored file.
- Every endpoint/arm gets a test; the federation cases (re-post, stuck, tombstone,
  merge-convergence) get tests explicitly, mirroring the original's offline-case testing.

## Testing

- Hoon unit tests run as `-test` threads (see `docs/05-debugging.md` and
  `docs/upstream/build-on-urbit/userspace/unit-tests.md`).
- Full suite: run the `-test` threads on a dev ship. Single test: invoke the arm.
- Expectation: every endpoint/arm is tested, and the federation/dedupe/rating-boundary
  cases are tested explicitly.

## Git

**Always commit directly to the current branch.** Never create feature branches — all work
is done on the active branch. Do not use `git checkout -b` or `git switch -c` unless
explicitly asked.

Never use `git stash` to separate your changes from unrelated working-tree changes; use
`git stash push -- <paths>` or compare against a clean checkout (`git worktree add`) so the
user's in-progress work is not touched.

**Never commit before you have checked that a feature is working.** Check once — tests
pass and the flow runs on a ship — then commit. Do not re-verify after a passing check.
Do not cut a release commit while the milestone it ships is still broken.

### Commit messages

Strict format, no deliberation: `type: subject` — one line, nothing else. No scopes, no
other prefixes.

Types:

- `feat:` a new user-facing feature
- `fix:` a bugfix
- `chore:` maintenance — tooling, config, releases, recurring tasks
- `docs:` documentation-only changes
- `test:` tests only
- `refactor:` a code change with no behavior change

The subject is lowercase, imperative mood ("add picker search", not "added picker
search"), no trailing period, 50 characters or fewer. When two types fit, prefer the more
specific one — a bugfix in feature code is still `fix:`.

The body is optional. When a commit needs more than the subject, leave a blank line and
then explain *why*, not *what*; wrap at 72 characters. Release commits are chores:
`chore: cut the 0.1.0 release`.

This applies to new commits; do not rewrite history to match.

## MCP usage policy

MCP servers may be available, but consume context budget.

**Use MCP only when the task requires**:

- ticket lookup/update
- live API investigation for debugging integration or tool code
- verifying behavior

**Do not use MCP for:**

- codebase discovery (use local search instead)
- implementation pattern lookup (read the repo files)
- routine bugfixes or frontend work
- static configuration changes

When using MCP, prefer targeted calls over broad listings.

## When in doubt

Check the relevant doc once. If the answer is not there, move to the next source — the
vendored upstream docs, then the digests, then ask the user — and say so when blocked.
Do not re-check the same doc. Never guess Hoon syntax: a wrong rune fanout produces
cascading syntax errors that look like unrelated failures elsewhere in the file.