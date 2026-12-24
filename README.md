# Hoon desk template

A repository template for developing Hoon applications for Urbit, with a complete
offline Hoon language reference so AI agents (OpenCode, etc.) and humans can look
everything up from local files instead of the internet.

## What is in here

```
AGENTS.md                  instructions for AI coding agents (auto-loaded by OpenCode)
.gitattributes             forces LF line endings on all text files (Hoon requires LF)
.gitignore                 ignores editor junk, node_modules, build output
app/hello/hoon             a working Gall agent skeleton to start from
lib/                       Hoon libraries (/lib) - core computation
sur/                       structure libraries (/sur) - molds and data types
mar/                       mark conversion files (/mar) - data format conversion
gen/                       generators (/gen) - CLI tools
docs/01-hoon-language.md   full Hoon language reference (syntax, runes, cores, auras)
docs/02-standard-library.md  stdlib reference by layer
docs/03-gall-agents.md     Gall agent development (the app framework)
docs/04-style-guide.md     official Hoon style rules
docs/05-debugging.md       error messages, traces, unit testing
docs/06-cheatsheet.md      condensed quick reference
scripts/vendor-docs.sh     mirrors the official docs into docs/upstream/ (optional)
```

The top-level directories (`app/`, `lib/`, `sur/`, `mar/`, `gen/`) are the desk
layout. This repo **is** the desk: sync it to a dev ship and it runs.

## Using this template

1. In Forgejo, click **+ New Repo** and import/push this repo (or use it as the
   org template repository and click "Use this template").
2. Clone it locally and open it in OpenCode. OpenCode reads `AGENTS.md`
   automatically, so the agent already knows the Hoon rules and where the local
   docs are.
3. Optionally run `scripts/vendor-docs.sh` once to mirror the full official
   documentation from https://docs.urbit.org into `docs/upstream/`. Commit it.
   The vendored copy is authoritative; `docs/01`-`06` are a curated digest.
4. Rename the desk/app: `app/hello/` is an example agent - rename the directory
   and adjust `docs/` references as needed.

## Dev loop (fake ship)

Build a throwaway ship and sync this desk into it:

```
# 1. create a fake (zod) ship - no networking, instant
urbit -F zod

# 2. in the dojo, create a desk named after your repo, then mount it
#    (mounting is what makes the desk directory appear in the pier)
|new-desk %mydesk
|mount %mydesk

# 3. sync the repo into the desk directory inside the pier. --delete
#    removes stale files but must not touch what |new-desk made:
#    sys.kelvin and mar/ are the desk's minimum - it needs them to mount.
rsync -a --delete ./ ~/.urbit/zod/mydesk/ --exclude .git \
    --exclude sys.kelvin --exclude mar

# 4. in the dojo, register the synced files, then build and test
|commit %mydesk
-build-file %/app/hello/hoon
```

Notes:
- Hoon files MUST use LF line endings. `.gitattributes` enforces this in git;
  editors must not convert them (the Hoon parser rejects CRLF).
- The dojo does not support Ford runes (`/-`, `/+`, ...) directly. Use the
  `-build-file` thread to build a file, then call its arms.
- Unit tests live in `lib/test.hoon`-style `-test` threads; see
  `docs/05-debugging.md`.
- `docs/upstream/build-on-urbit/environment.md` (after vendoring) has the full
  environment setup guide.
- The docs source itself is `github.com/urbit/docs.urbit.org` (Markdown in
  `content/`, GitBook-hosted; the old `urbit/docs` repo was archived in 2021).
  Cloning it is a valid alternative to `scripts/vendor-docs.sh`.

## Build tooling status

The old `urbit/mill` build tool repository no longer exists on GitHub (404 as of
this writing); do not build workflows around it. Ford runes are now handled by
the Clay vane inside Urbit itself. Desk builds happen via dojo/Clay as above.
