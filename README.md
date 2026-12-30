# threebeers

A self-hostable, **federated** app for keeping track of the drinks you drink,
implemented in Hoon for Urbit. Every user is a ship; ships replicate a shared
drink catalog (drinks, producers, tags) and a social graph (follows) over the
network. It is a Gall agent whose state lives in a vase (`on-save`/`on-load`,
versioned). There is no signup, no login, no passwords, no sessions - identity
is the ship. See `design.md` for the contract and `roadmap.md` for the sequence.

This repo **is** the desk: sync it to a dev ship and it runs.

## What is in here

```
AGENTS.md                  instructions for AI coding agents (auto-loaded by OpenCode)
design.md                  the contract: identity/federation, data model, API
flows.md                   per-screen flows and product detail
roadmap.md                 milestones and the deferred shelf
ui.md                      UI rules
.gitattributes             forces LF line endings on all text files (Hoon requires LF)
.gitignore                 ignores editor junk, node_modules, build output
app/threebeers.hoon        the Gall agent
lib/                       Hoon libraries (/lib) - core computation
sur/                       structure libraries (/sur) - molds and data types
mar/                       mark conversion files (/mar) - data format conversion
gen/                       generators (/gen) - CLI tools
tests/                     unit tests, run as -test threads
docs/01-hoon-language.md   full Hoon language reference (syntax, runes, cores, auras)
docs/02-standard-library.md  stdlib reference by layer
docs/03-gall-agents.md     Gall agent development (the app framework)
docs/04-style-guide.md     official Hoon style rules
docs/05-debugging.md       error messages, traces, unit testing
docs/06-cheatsheet.md      condensed quick reference
docs/upstream/             verbatim mirror of docs.urbit.org (authoritative)
scripts/vendor-docs.sh     one-time updater for docs/upstream/ (not part of the build)
```

The top-level directories (`app/`, `lib/`, `sur/`, `mar/`, `gen/`) are the desk
layout. `AGENTS.md` is the rules file and takes precedence for anything
Hoon-specific; read it before changing code.

## Dev loop (fake ship)

Build a throwaway ship and sync this desk into it. The full, ship-verified loop
lives in `AGENTS.md` ("Commands"); the short version:

```
# 1. create a fake (zod) ship - no networking, instant
urbit -F zod

# 2. in the dojo, create the desk, then mount it
#    (mounting is what makes the desk directory appear in the pier)
|new-desk %threebeers
|mount %threebeers

# 3. sync the repo into the desk directory inside the pier. --delete removes
#    stale files but must not touch sys.kelvin (what |new-desk made, not in
#    the repo); mar/ is vendored into the repo and syncs like any other dir.
rsync -a --delete ./ ~/.urbit/spike/zod/threebeers/ \
    --exclude .git --exclude sys.kelvin \
    --exclude docs --exclude scripts --exclude gen \
    --exclude '*.md' --exclude .DS_Store \
    --exclude .gitignore --exclude .gitattributes

# 4. in the dojo, register the synced files, then install and boot the agent
|commit %threebeers
|install our %threebeers

# 5. build a file, then call its arms (the dojo does not evaluate Ford runes)
-build-file %/app/threebeers/hoon
```

Notes:
- Hoon files MUST use LF line endings. `.gitattributes` enforces this in git;
  editors must not convert them (the Hoon parser rejects CRLF).
- The dojo does not support Ford runes (`/-`, `/+`, ...) directly. Use the
  `-build-file` thread to build a file, then call its arms.
- Unit tests live in `tests/` and run as `-test` threads; see
  `docs/05-debugging.md`. Run one with
  `-test /=threebeers=/tests/lib/dedupe ~`.
- `docs/upstream/build-on-urbit/environment.md` has the full environment setup
  guide.
- The docs source itself is `github.com/urbit/docs.urbit.org` (Markdown in
  `content/`, GitBook-hosted; the old `urbit/docs` repo was archived in 2021).
  `scripts/vendor-docs.sh` mirrors those pages into `docs/upstream/`; it is a
  one-time updater for refreshing the vendored copy, not part of the build.

## Build tooling status

The old `urbit/mill` build tool repository no longer exists on GitHub (404 as of
this writing); do not build workflows around it. Ford runes are now handled by
the Clay vane inside Urbit itself. Desk builds happen via dojo/Clay as above.
