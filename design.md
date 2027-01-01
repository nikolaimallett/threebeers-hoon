# Design: threebeers (Hoon)

A self-hostable, **federated** alternative to Untappd. Every user is a Urbit ship;
ships replicate a shared drink catalog and a social graph over the network, so booze
tracking is networked and decentralized rather than tied to one server. Server-rendered
pages (rendering approach settled by the M0 spike), deployed as a desk synced to a ship.
Offline tolerance is **deferred** — this plan reaches functional parity with the
original's M1–M4 + 0.6.0 feature set first.

This file is the contract. `flows.md` elaborates it at the screen level; `roadmap.md`
sequences the work; `ui.md` carries the UI rules. Read §4, §5, and §6 before changing
them — changing the contract requires updating this doc in the same commit.

---

## 1. Goals and non-goals

### Goals

- Users track what they drink across categories: beer, cider, wine, mead, spirits, and
  craft pop — search a catalog, add drinks, log check-ins with rating, note, venue, tags.
- **Ship identity:** every user is a Urbit ship. No usernames, no passwords, no signup
  form, no session table. A profile is a ship; "logging in" is the ship's own identity.
- **Federation:** ships replicate a shared catalog (drinks, producers, tags) and a social
  graph (follows). Networked, decentralized booze tracking is an explicit goal — this is
  the one place the Hoon version deliberately goes *beyond* the original.
- Self-hosters sync one desk to one ship; the app is a Gall agent whose state lives in a
  vase. Backups = copying the ship's data.
- Buildable incrementally by AI coding agents with minimal boilerplate.

### Non-goals (for now)

- No native mobile apps.
- No geo/maps features; venue stays free text.
- No importers except Untappd export (nice-to-have, later).
- No monetization.
- **Offline / PWA deferred** — the SQLite-WASM local catalog, outbox, and service worker
  are sketched in §7 but not built in this plan.
- **M5 (barcode + external sources) deferred** — it is only sketched in the original.

## 2. Stack (decided — do not substitute)

- **Hoon on Urbit.** One Gall agent (`app/threebeers/hoon`) holds all application state.
  State persists in a `$vase` via `+on-save` / `+on-load`, versioned so an upgrade can
  migrate it — the vase is the successor to SQLite + Alembic: there is no database file
  and no migration tool, only a versioned state mold and a branch in `+on-load`.
- **Rendering: Sail, served over Eyre scry.** Sail composes a `$manx`
  (`docs/upstream/hoon/sail.md`), and the agent converts it to a `%txt` tape via
  `en-xml:html` — the server-rendered path that matches the original's Jinja2 model and keeps
  pages viewable without JS. The M0 spike confirmed this end-to-end: the agent's `+on-peek`
  arm returns a `%txt` cage, and the page is served over authenticated scry
  (`GET /~/scry/threebeers/home.txt` with the `urbauth` cookie).
  The static glob + JS alternative (`app-school-full-stack`) is the fallback if scry serving
  turns out to be wrong.
- **Transport: Eyre**, the HTTP server vane. Documented browser interface is the channel
  system (JSON pokes + subscriptions over SSE, via `@urbit/http-api`) and scry
  (`GET /~/scry/{agent}{path}.{mark}`). **The scry interface requires an authenticated ship
  session** — the M0 spike confirmed an unauthenticated scry answers `403 missing` (the ship
  sets an `urbauth` cookie; the web login code must be exchanged first). Whether HTML form
  POSTs reach an agent remains *not* documented locally — flagged in §12.
- **Federation transport: Gall ship-to-ship.** Remote pokes, remote subscriptions, and
  remote scry over Ames (encrypted, authenticated — the `.src` ship in `$bowl` is trusted,
  per `app-school/7-sur-and-marks.md`). No custom wire protocol.
- **Offline: deferred.** See §7.

### Hard rules for agents

These come from the repo's `AGENTS.md` (the Hoon rules, which take precedence) and are
repeated here so the contract and the rules live together:

- LF line endings only; no blank lines in `.hoon` (use a `::`-only line); never abbreviate
  names; indentation is semantic.
- **Don't invent formulas.** Only stdlib formulas findable in `docs/02-standard-library.md`
  or `docs/upstream/hoon/stdlib*`. If something needed is not in the local docs, **say so**
  rather than guessing. Several things this plan needs are not in the local docs — they are
  collected in §12 as open questions, not resolved by invention.
- No SSR frameworks on the client. No React/Svelte/Vue. Keep custom JS small and single
  purpose (this matters only once the offline/glob work lands).

## 3. Architecture overview

- Each ship runs the desk; the Gall agent **is** the app. There is no separate server
  process and no Docker.
- The agent holds: the ship's **profile** (display name, private flag), the **replicated
  catalog** (drinks, producers, tags), the ship's **check-ins**, the **social graph**
  (follows, both directions), and replicas of followed ships' check-ins.
- **Every ship is a replica.** There is no single source of truth — contrast the original,
  where one instance held the only copy. A write on one ship propagates to the ships that
  hold the catalog and to the ships that follow its author. Convergence is made possible,
  not lucky: rows are append-only with client-generated ids, deletes are tombstones, and
  merges are `merged_into` pointers (§4). This is the original's conflict-avoidance
  discipline, carried from one instance to the network.
- Browser clients talk to **their own ship** over Eyre. A client never talks to another
  ship directly; federation happens agent-to-agent.
- The catalog is shared, so catalog rows (drinks, producers, tags) carry a `created_by`
  ship and survive the author leaving — the original's "the id dangles, render a deleted
  user" rule carries over verbatim.

```
[ship A agent] <--Gall pokes/subscriptions/scry over Ames--> [ship B agent]
      |                                                              |
   Eyre (channels/scry)                                          Eyre
      |                                                              |
[browser on A]                                                [browser on B]
```

## 4. Identity and federation

### Identity

- The ship (`@p`) is the user. There is no `users` table, no `sessions` table, no signup,
  no password hashing, no CSRF token for login (there is no login form). A profile is a
  ship with an optional display name and a private flag.
- Browser access to a ship's app is gated by the ship's own web login code — that is Urbit's
  mechanism, not something the app reimplements. The app's own "am I logged in" question is
  answered by the ship identity the request arrives with.
- **Admin** is remapped: there are no app accounts to manage, so the original's admin area
  (user list, password reset, promote, account deletion) mostly dissolves. What survives is
  the ship owner managing their own instance (profile, import) and the **merge tool** —
  catalog dedupe is still useful per-ship and propagates through replication (§5). Whether
  merge is "admin-only" or open-to-all-catalog-writers is an open question (§12).

### Federation: replicated catalog + social graph

Every ship holds the full catalog and the social graph. The replication model:

- **What rides replication:** catalog rows (drinks, producers, tags), the social graph
  (follows), and check-ins. A check-in rides to the ships that follow its author; catalog
  rows and follows ride network-wide (every ship holds them).
- **How it moves (settled; wiring recorded below, mechanics are M2 work):**
  - **Transport — push for writes, pull for catch-up.** The publisher agent on ship A
    `%gives` `%fact` gifts on a replication subscription path; subscribers (`%watch`ed
    peers) receive them via `+on-agent`. This is the one-way push leg — Gall has no
    request/response reply to a `%fact`, so the receiving ship must apply the fact and
    keep its own copy.
  - **Bootstrap — poke-and-push.** A new ship bootstraps by poking a seed ship (a
    `%poke` carrying the requester's own ship as the vase under its own `%rep-bootstrap`
    mark, `mar/rep-bootstrap` — a bare `@p` under `%noun` would be caught by the seed's
    `%noun` branch first and rejected); the seed's `+on-poke` answers by gifting its whole
    catalog page — one `%catalog-fact` per row — as `%fact` gifts on the replication
    subscription path, which the requester (already `%watch`ed on that path) applies through
    its existing `+on-agent` leg. No remote-scry, no `%tune` roar, no `pki:jael`: Gall
    routes `%fact` gifts to existing subscribers of the named path, and a poke recipient
    cannot reply to the poke sender, so the page rides the subscription the requester opens
    *before* it pokes. The `%rep-bootstrap` branch requires a `/rep-catalog` subscription
    from the poking ship (scanned from `sup.bowl`) — without one the facts would be gifted
    into the void — and rejects the poke instead. The single-fact leg rides a custom
    `%catalog-fact` mark (`mar/catalog-fact`), decoded on the subscriber with
    `!< catalog-fact q.cage.sign` (zapgal) — a custom mark keeps the vase intact across
    the wire, so no cue-and-cast is needed (the canonical `app-school/8-subscriptions.md`
    pattern). The phase advances to `%replicating` on the first `%fact` *applied* on
    `/rep-catalog`, not on a gift and not on a stuck row: a stuck fact queues and keeps
    the phase where it is (the never-drop rule, §6).
  - **Delta catch-up on reconnect.** After a `%kick` (or a gap), the subscriber re-scries
    the seed's published delta page using the last-seen `updated_at` as a watermark, then
    re-subscribes. The update-log/delta-catchup pattern from `app-school-full-stack/1-types.md`
    is the shape; `%kick` does not imply intentional eviction — resubscribe first, give up
    only on a negative `%watch-ack`.
  - **Peer discovery.** No central directory. Ships learn peers by operator config (the
    desk or agent state holds a list of peer ships) and/or by being named in the seed's
    published catalog page. The list of peers is part of the ship's own configuration —
    not derived at runtime.
- **Conflict avoidance (the original's discipline, carried over):**
  - Ids are client-generated (UUIDv7 or ULID) so an offline-or-remote creation needs no
    round-trip and two ships never mint the same id.
  - Rows are append-only. Deletes are tombstones (`deleted`), never hard deletes.
  - Merges are `merged_into` pointers; every read resolves through them (single-hop).
  - Edits stamp `updated_at`, so a delta/delta-catchup can carry them.
  With these in place, two ships applying the same set of rows converge to the same state
  regardless of order — which is what makes "every ship is a replica" safe.
- **Private ships:** a private ship's check-ins leave other ships' surfaces (timeline,
  other viewers' drink pages and the tags they carry, the profile's check-ins/grid/stats).
  The self-view never changes. Private ships drop out of follower/following lists and
  counts, and cannot be followed — the same rules as the original, ship-to-ship.

### What is explicitly new vs. the original

The original had **no** federation (single source of truth per instance was a non-goal).
Everything in this section is new design space. It is kept as deliberately small as the
problem allows: no CRDT library, no conflict resolution — append-only + client-generated
ids + tombstones + merge pointers are the whole concurrency story.

## 5. Data model

Molds live in `sur/`. The mapping from the original's SQL tables is one-to-one except
where identity changed; Hoon legs are hyphenated where the SQL names are underscored
(`name-norm`, `created-at`). IDs: client-generated UUIDv7/ULID atoms for user-created
rows;
server/agent-generated rows use the same scheme. Timestamps: UTC. Categories: `beer`,
`cider`, `wine`, `mead`, `spirits`, `pop` (a validated `$tas`/aura; adding a category is a
code change).

```
profile                       :: per-ship; replaces `users` minus identity columns
  ship            @p          :: the ship is the user (no username/password/is_admin)
  display_name    $:(may @t)  :: optional, editable
  private         ?           :: private account flag
  created_at      @da

producer                      :: brewery/winery/distillery/meadery/cidery/popmaker/other
  id              @           :: client-generated
  name            @t
  name_norm       @t          :: lowercased, punctuation-stripped, whitespace-collapsed, trimmed
  kind            _kind       :: brewery|cidery|winery|meadery|distillery|popmaker|other
  location        $:(may @t)
  notes           $:(may @t)
  created_by      @p          :: no FK on purpose; rows survive account deletion
  created_at      @da
  updated_at      $:(may @da) :: stamped on create, bumped on edit; delta reads it
  merged_into     $:(may @)   :: merge pointer
  :: M5 provenance (deferred): barcode, source, external_id

drink
  id              @
  name            @t
  name_norm       @t
  producer_id     @
  category        _category
  style           $:(may @t)
  abv             $:(may @rd)
  vintage         $:(may @ud) :: wine/mead year
  details         $:(may @t)  :: JSON-ish free-form extras, not queried
  notes           $:(may @t)
  created_by      @p
  created_at      @da
  updated_at      $:(may @da)
  merged_into     $:(may @)
  active          ?           :: 0 = hidden/merged

checkin
  id              @           :: client-generated
  user_id         @p          :: the ship; no FK on purpose (deleted ship => "deleted user")
  drink_id        @
  rating          $:(may @ud) :: 0-10, the doubled half-step (7 == 3.5); 0 is the floor; NULL = none
  note            $:(may @t)
  venue           $:(may @t)
  created_at      @da         :: when the user drank it
  logged_at       @da         :: when the row was created
  deleted         ?           :: tombstone; rows are never hard-deleted or edited
  imported_from   $:(may @t)  :: 'untappd' marker
  source_checkin_id $:(may @) :: idempotent-import dedupe key

tag
  id              @
  name            @t
  name_norm       @t
  created_by      @p
  created_at      @da

checkin_tag                   :: join; tags attach to check-ins, not catalog rows
  checkin_id      @
  tag_id          @

follow                      :: cross-ship
  follower_id     @p
  followee_id     @p
  created_at      @da
```

Notes carried from the original:

- **Name normalization caveat:** `cass`, the lowercaser behind `name_norm`, is
  ASCII-only — non-ASCII letters and underscores are dropped, where the original's
  Unicode-aware `[^\w\s]` strip keeps them. The gap is recorded, not hidden.
- **Uniqueness intent:** one live producer per `name_norm`; one active drink per
  (`producer_id`, `name_norm`); one tag per `name_norm`. Enforced in one centralized dedupe
  routine that create/merge/sync/import all call, so a barcode criterion (M5) is a
  one-place change later. The original backed these with partial unique indexes; the Hoon
  version enforces them in the dedupe routine (there are no SQL indexes).
- **Merge semantics:** merging A into B sets `A.merged_into = B.id`, `A.active = 0`
  (drinks) / `merged_into` set (producers). Check-ins keep pointing at A; every read
  resolves through `merged_into` (single-hop). The merge stamps `updated_at` on both rows.
  The merge tool refuses to merge into a row that is itself merged.
- **Tags attach to check-ins** (the moment a drink was logged, not the catalog row), per
  the original's 0.6.0 move. Producers are not tagged. The catalog is shared, so tags are
  global, not per-ship. A tag id is derived from the tag name with `+shax`, so the same
  name yields the same id on every ship — the cross-ship convergence key for tags and the
  idempotent-import dedupe key.
- **Deleted accounts keep their check-ins, anonymized:** a check-in from a ship that has
  left renders under a "deleted user" placeholder with no profile link.

## 6. Server API

The original split HTML routes (Jinja2) from a JSON API. The Hoon version keeps that
split, mapped onto Eyre:

- **Pages** — Sail-composed HTML (or the glob, per the spike). Route set mirrors the
  original's public/authenticated split, minus the auth routes that identity removed:
  - Public: `GET /drinks`, `GET /drinks/{ref}`, `GET /producers`, `GET /producers/{ref}`,
    `GET /search`, `GET /tags`, drink/producer detail with `?page=` load-more.
  - Ship-authenticated (the ship's own identity): timeline `GET /`, profile `GET /u/{ship}`,
    check-in detail + delete, check-in form + submit, drink/producer create + edit,
    settings (display name, private toggle), follow/unfollow, follower/following lists,
    merge tool, Untappd import.
  - There is **no** signup/login/logout route set — identity is the ship.
- **Reads** — scry: `GET /~/scry/threebeers/{path}.{mark}`. The mark must carry a `+mime`
  arm (per `app-school-full-stack/5-eyre.md`).
- **Writes** — channel pokes with JSON marks (`mar/`), or HTML form POSTs **if** the spike
  verifies Eyre accepts them (§12). State-changing writes carry the same CSRF caution as
  the original *if* form POSTs are used; channel pokes are authenticated by the ship
  session, so the CSRF story changes with the rendering choice.
- **Marks (`mar/`)** — JSON conversion for the API shapes: catalog rows, check-ins, the
  changes/delta shape, the snapshot shape (when offline lands). One mark per wire shape,
  mirroring the original's JSON API.
- **Federation API** — remote pokes/subscriptions/scry for replication (§4). These are
  agent-to-agent marks, distinct from the browser-facing ones.

### Read surfaces (M1, served as scry paths returning `read-surface`)

The read surfaces are scry paths in `+on-peek` returning a `read-surface` union
(`app/threebeers.hoon`), pure query logic in `lib/views.hoon`. M1 is self-only (the
timeline shows the poking ship's own check-ins); M3 widens to followed ships and drops
private ships from other viewers' surfaces. Tombstoned check-ins are hidden from every
surface.

- **Timeline** — `/x/timeline` → `[%timeline rows]`: the ship's own live check-ins,
  newest-first. M3 widens to followed ships.
- **Profile** — `/x/profile/{ship}` → `[%profile ship rows count unique grid]`: the
  given ship's check-ins (newest-first), check-in count, unique-drink count, and a
  server-rendered activity grid (`day`-cells with per-day `count`). A missing ship 404s.
- **Search** — `/x/search/{q}` → `[%search q result]`: prefix query over drinks +
  producers by `name-norm` ("mill" finds "Miller Lite"). The query string rides in the
  path after `%search`; an empty path returns `[%search '' ~ ~]`. Ranking is by the
  agent's own ordering (implementation detail, flagged in `flows.md`).
- **Drink detail** — `/x/drink/{id}` → `[%drink-detail drink stats rows]`: the drink,
  its stats line (check-in count + average rating), and its check-ins (newest-first).
  A missing drink 404s.
- **Producer detail** — `/x/producer/{id}` → `[%producer-detail producer drinks]`: the
  producer and its drinks. A missing producer 404s.
- **Check-in detail** — `/x/checkin/{id}` → `[%checkin-detail row]`: the row. A
  tombstoned row 404s.
- **Tag index** — `/x/tag/{tag-id}` → `[%tag-index tag-id rows]`: check-ins carrying
  the tag. A name matching no tag narrows to nothing.

### Write rules (M1, enforced in `lib/catalog`)

- **Check-in create** — a poke carries `checkin-action` (`sur/checkin-action.hoon`):
  `[%create-checkin id drink-id rating note venue tags]` or `[%delete-checkin id]`, with
  client-generated ids. Rules: the drink must exist; `rating` is 0–10 (the doubled
  half-step; 0 is the floor, `~` is none); `tags` are raw names capped at 20 tags of at
  most 128 chars each, resolved to ids with a new tag created for an unknown name
  (deduped case-insensitively). A check-in id that already exists is refused.
- **Check-in delete** — owner-only tombstone: `tombstone-checkin` flips `deleted` and
  refuses unless the row belongs to the poking ship. Rows are never hard-deleted or
  edited (design.md §5).
- **Tag id** — `(shax name)`: the same name yields the same id on every ship, so tag
  resolution is idempotent across ships and imports.
- **Settings** — a poke carries `settings-action` (`sur/settings-action.hoon`):
  `[%update-display-name name]` or `[%toggle-private flag]`. The ship's `@p` is fixed;
  only the display name is editable. Rules rebuild the whole profile cell (all four
  fields: `ship`, `display-name`, `private`, `created-at`) — `display-name` is `(unit
  @t)`, so the typed name is `+some`'d; the private flag flips with loobean not (`?!`).
  The poke is the self-view; the toggle lands in M3 as the enforcement point for other
  ships' surfaces.

### Sync rules (carried from the original)

- The client outbox (when offline lands) flushes oldest-first; a rejected item is resolved
  drink-exists → re-post-the-drink-first → mark `stuck`, never dropped.
- A stuck catalog row stays queued in the agent's pending queue with its reason, and is
  retried via `apply-facts` whenever a fact that could be its missing prerequisite lands
  (the never-drop rule): an applied fact re-folds the whole queue against the updated maps,
  applied rows leave the queue, still-stuck rows stay queued. Nothing is silently dropped.
- The server never mutates client-generated ids.
- Re-posting an id you own is an accepted no-op (idempotent); an id owned by someone else
  is refused.

## 7. Offline contract — deferred (sketch only)

Deferred out of this plan. When built, it carries the original's contract with one
adaptation:

- The snapshot is served as **JSON**, not a prebuilt SQLite file — building a SQLite binary
  from Hoon is impractical, and the client can load JSON into SQLite-WASM itself.
- Everything else carries: SQLite-WASM local catalog in a Web Worker (OPFS refuses the main
  thread), an IndexedDB outbox that never silently drops, a `venues` mirror, a service
  worker with network-first navigations, and `/api/changes`-style deltas.
- The outbox/sync logic gets explicit tests for the offline cases (re-post, stuck,
  tombstone), as in the original.

## 8. Deployment

- **Desk sync to a ship.** No Docker, no compose, no volume. The repo *is* the desk; sync
  it to a dev (zod) or live ship and it runs (`README.md` dev loop: `urbit -F zod`,
  `|new-desk` + `|mount`, rsync, `|commit`, `-build-file`).
- **Backups:** copying the ship's data is the successor to "copy the volume." The exact
  mechanism (vase export / ship data copy) is an open question (§12).
- **Config:** Urbit has no `.env`/env-var config the way the original did. Operator
  settings (e.g. the admin/bootstrap ship for federation) live in the desk or the agent's
  state. How much config the app needs at all is itself shaped by the federation design.

## 9. PWA — deferred

Manifest, service-worker shell caching, and the install prompt are deferred with offline.
The original's PWA requirements (installable on iOS 17+/Android Chrome, Lighthouse
installability) are noted here so they are not forgotten, not built.

## 10. Milestones

See `roadmap.md`. Summary: M0 spike → M1 core loop (single ship) → M2 catalog replication
→ M3 social graph + merge + import + the non-offline 0.6.0 features. Offline, PWA, and M5
(barcode) are deferred.

## 11. Conventions for coding agents

- `AGENTS.md` is the rules file and **takes precedence** for anything Hoon-specific. It is
  to be a merge of the Hoon template rules (already present) and the project conventions
  from the original `AGENTS.md` — the merge is the first roadmap item.
- Read `design.md` §4/§5/§6 before changing them; changing the contract requires updating
  this doc in the same commit (the standing rule).
- Tests: Hoon `-test` threads (see `docs/05-debugging.md`). Every endpoint/arm gets a test;
  the federation cases (re-post, stuck, tombstone, merge convergence) get tests explicitly,
  mirroring the original's offline-case testing.
- Do not introduce: invented Hoon formulas, blank lines in `.hoon`, CRLF, npm/bundlers, or
  a CSS framework with a build step.

## 12. Platform constraints and open questions

Collected here per the `AGENTS.md` rule — say so rather than invent. The M0 spike ran
against a zod ship: it confirmed the desk mechanics (`|new-desk` + `|mount` + rsync +
`|commit` — the README's `|commit %mydesk` was wrong), ship boot + dojo drive through a pty
wrapper, the scry auth wall, and the Eyre web-login mechanism (`POST /~/login` with
`password=<code>` → `204` + `urbauth` cookie). The Sail page serving is now confirmed
end-to-end (item 2), and the HTML form-POST path is confirmed end-to-end (item 1).

1. **HTML form POSTs over Eyre — settled empirically: yes, works.** A browser can POST a
   plain HTML form to a Gall agent over Eyre and get HTML back. The spike confirmed the full
   loop on a zod ship: the agent binds a path with an Eyre `%connect` task (literal binding
   `` `/'foo' ``), Eyre delivers the request to the agent's `+on-poke` arm as a
   `%handle-http-request` mark whose vase is `[eyre-id=@ta inbound-request]`, and the agent
   replies with `%http-response-header` / `%http-response-data` `%give` facts plus a `%kick`.
   The request body arrives as an `octs` (byte-length + data), not a cord, so the agent hex-
   encodes it with `crip`/`scow` and echoes it back; a `hello` body and a real form body
   (`name=Test+Producer&kind=brewery`) both round-tripped byte-intact with `200` +
   `text/html`. The no-JS write property holds; the CSRF story is settled by the Eyre login
   wall (item 3) gating the bind. One deviation from `data-types.md`: the wire `$method`
   union carries nine terms (`%'PATCH'` included), not the eight the doc lists.
2. **Sail page serving — settled empirically: `%txt` mark, not `%hymn`.** Sail renders
   `$manx`, and the agent converts it to a `%txt` tape via `en-xml:html` (the `%hymn`→`%html`
   conversion path is not available in the desk). The rendering decision (Sail over scry) is
   recorded in §2; the spike confirmed the `%txt` path works end-to-end.
3. **Eyre vane reference — resolved by vendoring.** `docs/upstream/urbit-os/kernel/eyre/`
   now carries the full Eyre vane docs (vendored in the M0 spike). The web-login mechanism is
   documented: `POST /~/login` with body `password=<code>` (the code from `+code` in the dojo)
   returns `204` + an `urbauth-~zod` cookie; the cookie authenticates subsequent scry requests.
   The spike confirmed this works on the public web interface (port 80), though the loopback
   API port (12321) returns `500` for `/~/login` — the public port is the correct one to use.
4. **Federation mechanics — settled (design-only).** Push for writes (`%fact` gifts on a
   replication subscription path), pull for catch-up (remote-scry bootstrap + delta
   resync on `%kick`), peer discovery via operator config. The single-fact leg rides the
   custom `%catalog-fact` mark (`mar/catalog-fact`), decoded with `!<`; the bootstrap
   page is pushed poke-and-push (a `%poke` answered by the seed gifting one
   `%catalog-fact` per row), not remote-scried (§12.8). The wiring is recorded in §4;
   the empirical multi-ship test is deferred to a later milestone.
5. **Merge-tool audience.** With no app accounts, is the merge tool ship-owner-only, or
   open to any catalog writer (since merges propagate)? Open.
6. **Backup mechanism.** Copying the vase / ship data — the exact supported path is open.
7. **Password hashing.** Moot — ship identity means no passwords. Recorded so the earlier
   concern (no argon2/PBKDF2 in stdlib, only the SHA-256 family) is not revisited.
8. **Bootstrap — resolved by poke-and-push (M2).** The remote-scry bootstrap (`%keen` +
   `%tune` roar) is **gone**: the gift-narrowing dead end below proved the roar cage could
   not be decoded in this standalone desk (no `pki:jael`, and the wut.md narrowing rule does
   not reach a leg-of-a-leg). Bootstrap was reworked as poke-and-push instead — a `%poke`
   carrying the requester's ship, answered by the seed pushing its page as `%catalog-fact`
   facts on the replication subscription path (design.md §4). No roar, no jael, no new
   `mar/` file (the poke is plain `%noun`). The phase advances to `%replicating` on the
   first `%fact` on `/rep-catalog`. Ship-verified: the agent boots, all five unit suites
   pass, and the two-fake-ship integration test (`integration.py full`) confirms both live
   convergence and poke-and-push bootstrap. The bootstrap roadmap box is ticked.
    The narrowing question is settled empirically, not by more doc reading: a ship probe
    (`tests/probe-narrowing.hoon`) tested three strategies for reaching the nested
    `gift:ames` → `%tune` limb — (a) head-only `?=` then a typed cast then a second `?=`,
    (b) a full-shape `?+` with `[%ames [%tune *]]`, (c) a `?&` conjunction of the two `?=`
    tests — and **all three fail to compile** (`-find.q.sig` / `find-fork` / `-find.q.q.q.sig`).
    The wut.md narrowing rule (branch specialization fires only when a `?=` tests a leg of
    the subject) does not extend to a leg-of-a-leg: the head-only `?=` narrows the sign-arvo
    union but leaves `q.sig` as the untouchable `gift:ames` fork, and a second `?=` on it is
    itself a `-find`. The only shape the compiler accepts is the one already in the agent's
    `%bind-foo` branch — a head-only `?=` with **no** limb access into the gift. Decoding
    the roar therefore needed the `gift:ames` union exposed as a nameable face, which the
    standalone desk lacks; that concrete blocker is now moot — poke-and-push does not touch
    the roar at all.
