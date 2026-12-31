# Flows: threebeers (Hoon)

This doc elaborates `design.md` at the screen level — entry points, fields, validation,
and error/empty/permission states — for every user-facing flow. `design.md` remains the
contract (§4 identity/federation, §5 data model, §6 API); this file cross-references it
and adds the product detail.

Conventions:

- **Identity stance:** every user is a ship. There is no signup, login, or logout flow —
  those are removed, not ported. See the [Identity](#identity--first-run) section.
- **Federation** is new: flows note where a screen's data crosses ships. See
  [Federation flows](#federation-flows).
- **Milestone tags** `(M1)`…`(M3)` say when a flow lands; offline/PWA/M5 are deferred
  (`design.md` §7/§9, `roadmap.md` shelf).
- "Offline" variants are deferred and marked as such.

Flow list:

| Cluster | Flows |
|---|---|
| Identity (M1) | ship identity · first-run · settings |
| Core loop (M1) | check-in · create drink · create producer · edit drink/producer · search · drink detail · producer detail · check-in detail · timeline · profile |
| Community (M3) | follow/unfollow · merge · Untappd import |
| Cross-cutting | privacy model · error & edge states |
| Federation | replication (settled wiring) |

---

## Identity & first-run (M1)

### Ship identity

**Stance:** the ship is the user. A browser reaches a ship's app gated by the ship's own
web login code (Urbit's mechanism, not reimplemented). There is no `users` table, no
password, no session table, no CSRF-for-login.

**Exit:** the app knows which ship it is talking to; that ship's profile and data are in
scope.

### First-run / onboarding (M1)

**Entry:** right after the desk is synced and the app opened, on a fresh ship.

**Happy path:**

1. Empty timeline → welcome + primary CTA **"Log your first drink."**
2. The catalog is also empty, so search returns nothing.
3. The CTA opens the check-in form → no results → offered **"Create this drink."**
4. The user creates a producer + drink, completes the check-in.
5. The timeline shows their first check-in; empty states retire.

**Variants:** empty timeline with an existing ship → same CTA. There is no onboarding
wizard — empty states + CTAs only.

**Exit:** first check-in logged.

### Settings (M1)

**Entry:** settings link in the nav (or from your own profile).

**Sections:** profile (display name, editable) · privacy (private-account toggle). The
original's "change password" section is **removed** — there is no password.

**Happy path:** open settings → change display name → save → toggle private → save.

**Variants:** validation error → inline error, form preserved.

**Exit:** settings saved. Saving redirects back with a confirmation banner
(`?saved=profile|privacy`), allowlisted.

**Notes:** the ship's identity (its `@p`) is fixed — only the display name is editable.
The display name is validated: non-empty after trimming (a blank or whitespace-only name
is a validation error, inline, form preserved). Account deletion is not self-serve in the
original (admin-mediated); with ship identity there is no account to delete — a ship
leaving the network is a federation concern, not an admin action. Recorded as removed.

**Write shape:** each section saves via a `settings-action` poke (`sur/settings-action.hoon`)
— `[%update-display-name name]` / `[%toggle-private flag]`. The agent rebuilds the whole
profile cell and returns it; the `?saved=` banner rides the redirect. The private toggle
is the M3 enforcement point — 0.2.0 lands the toggle and self-view only.

---

## Core loop (M1)

### Check-in (M1)

**Entry points:** "Log a drink" on the timeline or profile · "log this" from a search
result or drink page · the first-run CTA.

**Happy path:**

1. Open the check-in form. Fields:
   - **Drink** (required) — searchable combobox with JS; plain text input without.
   - **Rating** (optional) — number field, `step=0.5`, empty = no rating. Range 0–5 in
     0.5 steps; 0 is the valid floor. Stored doubled as 0–10. Shown as a number — no star
     widget. With JS a slider appears beside the field and fills it; the field stays the
     one that posts.
   - **Note** (optional) — free text.
   - **Venue** (optional) — free text. (Typeahead from the person's own past venues is an
     offline feature — deferred.)
   - **Tags** (optional) — comma-separated free text with typeahead over existing tags. A
     typed name that matches nothing becomes a new tag, deduped case-insensitively. At most
     20 tags of at most 128 chars each.
2. Drink picker: search local-then-server, merge, local wins on id. Pick a drink, or
   **"Create this drink"** when nothing matches. No-JS: plain text input; the server
   resolves the typed name on submit.
3. Set rating, add note/venue/tags.
4. Submit → the check-in appears on the timeline. (Offline queueing is deferred.)
5. Return to the timeline with the new check-in at the top.

**Variants:** drink not found → offer **"Create this drink"** inline; validation error →
inline error, form preserved.

**Exit:** timeline showing the new check-in.

### Create drink (M1)

**Entry:** "Create this drink" from the check-in flow · "add a drink" from the drinks
index / search.

**Happy path:**

1. Open the drink form: **name** (required), **producer** (required), **category**
   (required), style / ABV / vintage / notes (optional).
2. **Dedupe check:** existing active drink with the same (`producer`, `name_norm`)? If
   found → **"this already exists — use it instead?"** + jump to check-in with it. The
   dedupe check is centralized in one routine (so a barcode criterion is a one-place
   change later).
3. Producer: search picker, or **"create a new producer"**. No-JS: producer-name text
   input; producer names are deduped, so a name matches at most one producer.
4. Submit → drink created (`name_norm` computed) → return to check-in with the drink
   filled in (or the drink page).

**Variants:** duplicate found → use-instead prompt; validation error → form preserved.

**Exit:** back in the check-in flow (drink filled), or on the new drink's page.

### Create producer (M1)

**Entry:** "create a new producer" from drink creation · "add a producer" from the
producers index.

**Happy path:**

1. Open the producer form: **name** (required), **kind** (required:
   brewery/cidery/winery/meadery/distillery/popmaker/other), location / notes (optional).
2. Submit → producer created (`name_norm` computed) → return to drink creation filled in
   (or the producer page).

**Variants:** duplicate found → use-instead prompt; validation error → form preserved.

**Exit:** back in drink creation (producer filled), or on the new producer's page.

### Edit drink / producer (M1)

**Entry:** "Edit" on a drink or producer page. The catalog is shared, so any ship's user
can edit a row (the original: any logged-in user).

**Happy path:**

1. Open the edit form: same fields as creation, pre-filled. A drink's producer is
   editable — moving it re-runs the dedupe check against the target producer.
2. Submit → row updated (`name_norm` recomputed, `updated_at` stamped) → back to the row's
   page. The edit propagates through replication (`design.md` §4).

**Variants:** a rename — or a move onto a producer that already has a drink with this
name — colliding → inline error, form preserved. A merged row is refused (it has been
replaced, not edited). (Offline edit queueing is deferred.)

**Exit:** on the edited row's page.

### Search (M1)

**Engine:** the original ran FTS5 over drinks + producers with a LIKE fallback. The Hoon
version searches in the agent (no FTS5); each typed token is a prefix query ("mill" finds
"Miller Lite"). Ranking is by the agent's own ordering — exact mechanics are an
implementation detail, flagged rather than specified here.

**Surface 1 — search page** (`GET /search?q=&category=&tag=`): plain GET form (works with
JS disabled). Results in two sections — Drinks and Producers. Category filter applies to
drinks only; tag filter narrows drink results to drinks whose check-ins carry the tag (a
name matching no tag narrows to nothing; an unknown category is ignored). Served as
`/x/search/{q}` returning `[%search q result]` (design.md §6); the HTML layer renders the
two sections.

**Surface 2 — check-in drink picker** and **Surface 3 — drink-form producer picker**: same
engine, different shell (covered under their flows).

**Variants:** no results → empty state + **"can't find it? add a drink"** CTA; empty query
→ don't search, show a prompt. (Offline local-catalog search is deferred.)

**Exit:** drink detail or producer detail.

### Drink detail (M1)

**Entry:** tap a drink from search · from a check-in · from a producer page · a slug URL.

**Happy path:**

1. Header: drink name · producer (link) · category · style · ABV · vintage · tags (each
   with its count, linking to the tag-filtered catalog) · notes.
2. **Stats line:** check-in count + average rating (if any).
3. Check-in list, newest first: user · rating · note · venue · time. Capped, with
   **"load more."**
4. **"Log a drink"** CTA → check-in form pre-filled with this drink.
5. If merged: **"this drink was merged into [X]"** banner + link.

**Variants:** no check-ins → empty state + CTA. The check-in list is login-gated in the
original; with ship identity the gating is the ship's own access. A private ship's
check-ins — and the tags they carry — are hidden from non-owner viewers; the stats line is
a public aggregate and excludes them for everyone. Ambiguous slug (two producers share the
drink name) → redirect to search. A merged drink's slug resolves to the survivor; the
survivor pools the drinks merged into it.

**Served as:** `/x/drink/{id}` returning `[%drink-detail drink stats rows]` (design.md
§6); the HTML layer renders the drink detail.

**Exit:** tap a check-in → check-in detail · "Log a drink" → check-in.

### Producer detail (M1)

**Entry:** tap a producer from search · from a drink page · a slug URL.

**Happy path:**

1. Header: producer name · kind · location · notes.
2. **Stats line:** average rating + rated check-in count (if any), pooled over the
   producer's live drinks.
3. List of that producer's drinks (name · category · style).
4. **"Add a drink"** CTA → drink creation with this producer pre-filled.

**Variants:** no drinks → empty state + CTA. A merged producer's page redirects to the
survivor; the drinks of producers merged into it resolve under the survivor (the drink list
and stats pool them).

**Served as:** `/x/producer/{id}` returning `[%producer-detail producer drinks]`
(design.md §6); the HTML layer renders the producer detail.

**Exit:** tap a drink → drink detail.

### Check-in detail (M1)

**Entry:** tap a check-in from the drink detail · from the timeline · from a profile.

**Happy path:**

1. Show the check-in: **drink** (link) · **user** (link) · rating · note · venue · time.
2. If it's **your own** check-in: **"delete"** action (soft-delete → tombstone).

**Variants:** not found → plain 404. Only the owner sees delete. A private ship's check-in
is a 404 for everyone but its author.

**Served as:** `/x/checkin/{id}` returning `[%checkin-detail row]` (design.md §6); the
HTML layer renders the check-in detail.

**Exit:** tap a drink → drink detail · tap a user → profile.

### Timeline (M1)

**Entry:** `GET /` — the home page.

**Happy path:**

1. A feed of check-ins, newest first. **M1 is self-only**; M3 widens it to followed ships
   + self.
2. Each entry: user (link) · drink (link) · rating · note · venue · time.
3. Tap an entry → check-in detail · user → profile · drink → drink detail.
4. **"Log a drink"** CTA.

**Variants:** empty feed → first-run state + CTA. Tag filter `/?tag=` narrows the feed. A
followed **private** ship's check-ins are dropped (M3); your own stay (the self-view never
changes). Pagination → "load more." (Offline cached page + queued indicator deferred.)

**Served as:** `/x/timeline` returning `[%timeline rows]` (design.md §6); the HTML layer
renders the feed.

**Exit:** tap through to check-in / profile / drink detail.

### Profile (M1)

**Entry:** `GET /u/{ship}` — profile.

**Happy path:**

1. User info: **display name · ship · member since**.
2. **Stats line:** check-in count + unique drinks count + a server-rendered activity grid
   (day-cells colored by check-in count) — plain HTML/CSS so pages work with JS disabled.
3. That user's check-ins, newest first. Capped, with **"load more."**
4. *[M3]* **Follow/unfollow** button.

**Variants:** user not found → plain 404. No check-ins → empty state. A **private**
ship's profile shows **"This account is private."** in place of the check-ins, grid, and
stats — to everyone but its owner. (Profile pics are generated algorithmically,
custom-built — deferred, as in the original.)

**Served as:** `/x/profile/{ship}` returning `[%profile ship rows count unique grid]`
(design.md §6); the HTML layer renders the profile.

**Exit:** tap a check-in → check-in detail · tap a drink → drink detail.

---

## Community (M3)

### Follow / unfollow (M3)

**Entry:** the **Follow** button on a ship's profile.

**Happy path:**

1. Tap **Follow** → row inserted into `follow (follower_id, followee_id)`.
2. Button flips to **Unfollow** in place; without JS the form posts and the page comes back
   flipped.
3. The timeline (widened in M3) includes that ship's check-ins.
4. Tap **Unfollow** → row removed; their check-ins leave your timeline.

**Variants:** already following → button shows **Unfollow**; your own profile → no Follow
button; a private profile → no Follow button unless you already follow (then Unfollow
stays).

**Notes:** follows are cross-ship and ride replication (`design.md` §4). Private ships drop
out of the lists and counts, and cannot be followed; an unfollow always works.

### Merge (M3)

**Entry:** the merge tool — audience per `design.md` §12.5 (open).

**Happy path:**

1. Open the merge tool.
2. **Auto-listed worklist** of **detected duplicates** — drinks sharing
   (`producer`, `name_norm`), and separately producers sharing `name_norm`. Each group is a
   form; the oldest row is picked by default.
3. Choose the **survivor**; every other row of the group merges into it.
4. Confirm. Merge a drink: `merged.merged_into = survivor.id`, `merged.active = 0`. Every
   read resolves through `merged_into` (single-hop). The merge stamps `updated_at` on both
   rows and **propagates through replication** — a device/ship holding a replaced row drops
   it.
5. Producers merge the same way minus the `active` flag (they have none): only
   `merged_into` is set.

**Variants:** survivor is itself already merged → refuse (single-hop). Survivor without
duplicates → refuse (the tool is limited to detected duplicates). Empty → honest empty
state ("No duplicates found.").

**Notes:** the worklist is a recovery surface — in normal operation the dedupe checks make
the duplicate state impossible, so the empty state is the expected one.

### Untappd import (M3)

**Entry:** settings → "Import from Untappd."

**Context:** Untappd has no usable public API, so the user exports their own data and
uploads it. Export is JSON or CSV.

**Routes:** `GET /import/untappd` (instructions + upload), `POST /import/untappd` (parse →
stash → preview), `GET /import/untappd/preview?token=`, `POST /import/untappd/preview`
(confirm → summary). Login-only (the ship's own identity); upload capped at 10 MB.

**Happy path:**

1. Open the import page: instructions + upload form.
2. Upload (JSON or CSV). Parse leniently (export shapes have shifted), stash under a random
   token, show a **preview**: N check-ins, M unique beers/breweries, date range.
3. Confirm → per check-in extract beer name, brewery, rating, comment, timestamp, venue;
   match through the centralized dedupe routine; unmatched → create producer + drink inline
   (kind "brewery", category "beer"); insert check-ins with original timestamps, marked
   imported. **Imported rows replicate** (`design.md` §4).
4. Summary banner: **X imported · Y drinks created · Z matched · W skipped**.

**Mapping decisions:** `rating_score` 0 → NULL (not the floor); finer scores clamp to 0–5
and round half-up. Venue: name + city/state joined with ", "; "Untappd at Home" strips;
coordinates ignored. Rows missing a beer name/brewery/readable timestamp — or carrying a
timestamp more than five minutes in the future — are skipped and counted.

**Variants:** unparseable → inline error; oversized file refused whole. Stale/foreign/
expired token → the import page with a banner. Re-import is idempotent (source
`checkin_id` is the idempotency key; tombstoned rows still count as imported).

**Exit:** imported history on the user's timeline/profile, each with an **"imported"**
badge.

---

## Cross-cutting

### Privacy model

**Stance:** the catalog is public; everything about people is ship-mediated. A ship can go
**private**: its check-ins leave other ships' surfaces, it drops out of the follower and
following lists and counts, and it cannot be followed. The self-view never changes.

| Surface | Other ships | Self |
|---|---|---|
| Drink/producer pages · search · tags | Public — aggregates exclude private ships' check-ins | Public |
| Timeline | Your check-ins plus those you follow; a followed private ship's check-ins dropped | Your check-ins always |
| Profiles · lists | Private ship shows a notice in place of check-ins/grid/stats; hidden from lists/counts | Unchanged |
| Check-in detail | A private ship's check-in is a 404 for non-authors | Visible |

**Not in scope (explicit):** block/mute · per-check-in visibility controls · email.

**Deletion:** deleted check-in → tombstone, stats recalculate. A ship leaving the network is
a federation concern, not an admin action — recorded as removed from the original's
admin-mediated account deletion.

### Error & edge states

| State | Handling |
|---|---|
| Not found (drink/producer/user/check-in) | Plain **404 page** |
| Validation error | Inline error, form preserved |
| Non-owner acting on a check-in | Denied — action hidden or rejected |
| Invalid/absent ship identity | Urbit's own gating (ship login code), not an app form |
| Server error | Friendly error page |
| Re-post an existing id | Idempotent no-op (`accepted`) |
| Federation row can't converge | Surface it; never silently drop (mirrors the outbox rule) |

**Notes:** a 500 gets a plain friendly page, not a stack trace.

---

## Federation flows (settled wiring)

New design space — the original had none. The wiring is settled in `design.md` §4 (push
`%fact` gifts for writes, remote-scry bootstrap + delta catch-up, peer discovery by
operator config); empirical multi-ship testing is deferred. The shape, as decided:

- **Catalog replication:** a drink/producer/tag created or edited on one ship rides
  replication to every ship; merges and tombstones ride too, so a replaced row is dropped
  and a deleted row stops counting.
- **Social replication:** follows ride network-wide; a check-in rides to the ships that
  follow its author.
- **Bootstrap:** a new ship acquires the full catalog (remote-scry a seed, then subscribe
  for live updates), then keeps current via replication.
- **Convergence:** append-only + client-generated ids + tombstones + merge pointers mean
  two ships applying the same rows converge regardless of order. No conflict resolution —
  that is the whole story.

---

## M5 sketch (deferred)

*M5 (barcode + external sources) is deferred and not flowed out.* Its shape, as decided in
the original: barcode scanning → pull in a drink → rate it; a server-side external-source
proxy; provenance fields (`barcode`, `source`, `external_id`); a barcode dedupe criterion
added to the centralized dedupe routine. Deferrable without rewriting the model — an
additive layer, as long as the dedupe check stays centralized in one routine.