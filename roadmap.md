# Roadmap: threebeers (Hoon)

Planned work to reach functional parity with the original's M1–M4 + 0.6.0 feature set,
plus the federation work that is new design space. Each milestone ends in a working,
committed state with tests passing — the standing rule. Offline, PWA, and M5 (barcode) are
deferred (see `design.md` §7/§9 and the shelf below).

Milestone numbers are the Hoon plan's own; the mapping to the original's milestones is
given per item so parity is legible.

---

## M0 — Spike: rendering + federation primitive

Settle the platform unknowns before committing the architecture. **Status: complete — the
rendering and auth decisions are settled (`design.md` §2), the write path is settled for
channel pokes and HTML form POSTs (`design.md` §12.1), and the Sail page serving is
confirmed end-to-end on a zod ship.** Definition of done:

- [x] Report what Eyre actually supports: scry requires an authenticated ship session
      (unauthenticated → `403 missing`); writes are documented as channel pokes + scry
      reads; Sail page serving is settled by the docs (scry paths, `%hymn`→`%html`). HTML
      form POSTs are now confirmed empirically (`design.md` §12.1).
- [x] Build a thin vertical slice on a zod ship: one page + one write. *(The agent serves a
      Sail page over authenticated scry and accepts a catalog write poke; the desk mechanics
      and Eyre login are confirmed.)*
- [x] Prove the federation primitive. *(Downgraded to design-only — the wiring is settled
      in `design.md` §4 (push for writes, remote-scry bootstrap + delta catch-up, peer
      discovery by operator config); the empirical multi-ship test is deferred.)*
- [x] Decide the rendering approach (Sail over Eyre scry) and record it in `design.md` §2.
- [x] Decide the federation wiring (push/pull/subscribe, bootstrap) and record it in
      `design.md` §4. *(Settled, design-only: push `%fact` gifts for writes, remote-scry
      bootstrap + delta catch-up, peer discovery by operator config.)*

Outputs: the settled stack section (`design.md` §2), and the open questions in `design.md`
§12 — the form-POST / no-JS write property is now settled empirically (yes, it works); the
Eyre login mechanism is resolved; the rest are settled or deferred.

## M1 — Core loop, single ship  *(original M1, minus auth)*

Ship identity replaces the whole auth stack: no signup, no login, no sessions, no password
hashing, no CSRF-for-login. What remains is the drink-tracking core, on one ship.

- [x] Desk + agent skeleton: `app/threebeers.hoon`, versioned state mold in `sur/`,
      `+on-save`/`+on-load` with a version branch (the vase is the migration story).
- [x] Molds: `profile`, `producer`, `drink`, `checkin`, `tag`, `checkin_tag`, `follow`
      (`design.md` §5).
- [x] Centralized dedupe routine (one live producer per `name_norm`; one active drink per
      (`producer_id`, `name_norm`); one tag per `name_norm`) — called by create/merge/import.
- [x] Catalog: create/edit drink + producer, category, dedupe, merge pointers.
- [x] Check-ins: half-step rating (0–10 doubled), note, venue, tags-attached-to-checkin,
      tombstone delete, owner-only delete.
- [x] Timeline (self-only at this stage), profile (check-ins + unique-drink count +
      activity grid), search (drinks + producers, category filter).
- [x] Drink/producer/check-in detail pages, tag-filtered indexes, load-more.
- [x] Settings: display name, private toggle.
- [x] **AGENTS.md merge** (first item): Hoon template rules take precedence; project
      conventions from the original `AGENTS.md` folded in.
- [x] Tests: every endpoint/arm; dedupe + rating boundary cases; tombstone.

Parity note: the original's signup/login/session/admin-area flows are **removed**, not
ported — identity is the ship. The admin area's surviving piece (merge tool) lands in M3.

## M2 — Catalog replication  *(new: federation, part 1)*

Every ship holds the full catalog and keeps it current. This is the first half of the
federation goal and the foundation the social graph rides on.

- [x] Replication of catalog rows (drinks, producers, tags) agent-to-agent, per the wiring
      settled in M0. (Settled: single-fact leg rides the custom `%catalog-fact` mark,
      decoded with `!<`; the vestigial `%grow /catalog` card was removed - nothing reads
      a /catalog page, bootstrap is poke-and-push.)
- [x] Bootstrap: a new ship acquires the full catalog. *(Settled as poke-and-push, not
      remote-scry: a `%poke` carrying the requester's ship is answered by the seed pushing
      its page as `%catalog-fact` facts on the replication subscription path - no roar, no
      jael, no new `mar/` file. The phase advances to `%replicating` on the first `%fact`.
      Ship-verified: agent boots, five unit suites pass, and `integration.py full` confirms
      both live convergence and poke-and-push bootstrap. The old `%tune`/pki:jael dead end
      is recorded in design.md §12.8 and is now moot.)*
- [x] Convergence guarantees: append-only + client-generated ids + tombstones + merge
      pointers, so two ships applying the same rows converge regardless of order.
      *(apply rules are pure and idempotent; order-independence argued in
      lib/replication and pinned by the idempotency tests.)*
- [x] Tests: re-post, stuck, and tombstone cases explicitly (the original's offline-case
      testing, applied to federation). *(The 10 unit tests pin per-kind apply, idempotent
      re-post, stuck collection, a tombstone fact re-post, order-independence across
      arrival orders, and the pending-queue retry leg - a queued row is retried via
      apply-facts when its prerequisite lands, never dropped.)*

## M3 — Social graph, community, and the non-offline 0.6.0 features  *(original M4 + 0.6.0)*

- [ ] **Follows** (cross-ship): follow/unfollow, follower/following lists, profile counts.
- [ ] **Feed**: timeline widened to followed ships + self.
- [ ] **Private ships**: check-ins leave other ships' surfaces; drop out of lists/counts;
      cannot be followed; self-view unchanged.
- [ ] **Merge tool** and **merge propagation**: worklist of detected duplicates, survivor
      pick, every read resolves through the merge, and a merge on one ship resolves reads
      on every ship. (Audience per `design.md` §12.5.) Moved here from M2: the M2 scope is
      catalog-row replication only; merge propagation rides the same `%catalog-fact` wire
      once merges exist, so it lands with the merge tool rather than ahead of it.
- [ ] **Untappd import**: JSON + CSV, preview/confirm under a one-shot token, idempotent
      re-imports, the "imported" badge. Imported rows replicate.
- [ ] **Tags-on-check-ins** read surfaces: tags page counts check-ins; timeline `?tag=`;
      search/drink filters narrow to drinks having a check-in with the tag.
- [ ] Tests: follows, private-account surfaces, merge, import idempotency.

Parity note: the original's 0.6.0 "offline venue suggestions" and "network-first service
worker / UI refresh" are offline-adjacent and **defer with offline** (shelf below). The
remaining 0.6.0 items (tags-on-check-ins, private accounts) land here.

---

## Deferred (the shelf)

Not in this plan; recorded so they are not lost.

- **Offline contract** (original M3 + the offline half of 0.6.0): SQLite-WASM local
  catalog + FTS5, IndexedDB outbox, `venues` mirror, service worker, JSON snapshot +
  deltas. Sketch in `design.md` §7. When built, the snapshot is JSON, not a SQLite file.
- **PWA** (original M2): manifest, service-worker shell caching, install prompt,
  Lighthouse installability. Deferred with offline.
- **M5 — barcode + external sources**: barcode scanning, external-source proxy, provenance
  fields, barcode dedupe criterion. Only sketched in the original; deferred here too.
- **Docker deployment**: replaced by desk sync; not coming back.

## Cross-cutting — releases

Cutting a release is one commit: bump the version, write the `CHANGELOG.md` entry (newest
first, hand-written and plain — what a user can notice plus anything an operator must do),
and — once the service worker exists — bump its `VERSION` when the app shell changed.

Standing rule: each milestone ends in a working, committed state with tests passing. The
contract docs (`design.md` §4/§5/§6, `flows.md`) are amended in the same commits as the
code — the standing rule.