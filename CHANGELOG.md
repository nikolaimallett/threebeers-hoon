# Changelog

All notable changes to this project are documented here. Newest first.

## 0.3.0

The M2 federation core: catalog replication between ships, ship-verified
with tests passing.

- **Catalog replication**: producers, drinks, and tags replicate
  agent-to-agent over Gall. Each row is one `%catalog-fact` fact on a
  replication subscription path, decoded with `!<` (a custom mark keeps the
  vase intact across the wire). Writes publish the new row as a fact.
- **Bootstrap — poke-and-push**: a new ship pokes a peer with its own ship;
  the peer answers by pushing its whole catalog page as facts on the
  replication subscription path. No remote-scry, no roar, no jael. The
  phase advances to `%replicating` on the first fact received.
- **Never-drop queue**: a row that cannot apply yet (a dangling foreign
  key) stays queued in `pending` with its reason, and is retried when its
  prerequisite lands. A row is never silently dropped.
- **Convergence**: append-only rows with client-generated ids, tombstone
  deletes, and `merged_into` merge pointers. Two ships applying the same
  facts converge regardless of arrival order; re-posts are idempotent.
- **Tests**: 10 unit tests pin per-kind apply, idempotent re-post, stuck
  collection, tombstone re-post, order-independence, and the pending-queue
  retry leg. The two-fake-ship integration test confirms live convergence
  and poke-and-push bootstrap end-to-end.

## 0.2.0

The M1 core loop, single ship: check-ins, timeline, profile, search, detail
pages, and settings, all ship-verified with tests passing.

- **Check-ins**: log a drink with an optional half-step rating (0–5, stored
  doubled 0–10, 0 is the floor), note, venue, and tags. Tags are comma-
  separated, capped at 20 of at most 128 chars each; unknown names become new
  tags, deduped case-insensitively. Delete is an owner-only tombstone.
- **Timeline**: the ship's own check-ins, newest-first, with `?tag=` filtering
  and load-more.
- **Profile**: display name · ship · member since, check-in and unique-drink
  counts, and a server-rendered activity grid; newest-first with load-more.
- **Search**: prefix query over drinks and producers, with a category filter
  (drinks only) and a tag filter that narrows drinks.
- **Detail pages**: drink, producer, and check-in detail with stats and merged
  banners; tag-filtered indexes.
- **Settings**: edit the display name and toggle the private flag. The private
  toggle is the M3 enforcement point — this release lands the toggle and the
  self-view only.
- **Read surfaces** are scry paths returning a `read-surface` union, with the
  query logic in `lib/views.hoon`.

## 0.1.0

The M0 spike and the catalog foundation: the desk skeleton, the versioned
state vase, the catalog molds, and the centralized dedupe routine.

- **Agent skeleton**: a Gall agent whose state lives in a vase
  (`+on-save`/`+on-load`, versioned), with the state mold in `sur/`.
- **Catalog molds**: `profile`, `producer`, `drink`, `checkin`, `tag`,
  `checkin_tag`, `follow`.
- **Dedupe routine**: one live producer per `name_norm`, one active drink per
  (`producer_id`, `name_norm`), one tag per `name_norm` — called by
  create/merge/import.
- **Catalog writes**: create/edit drink and producer, category, dedupe, and
  merge pointers, with tests.
- **Form POST over Eyre**: confirmed empirically that a no-JS form POST works
  (the write property the original relied on).