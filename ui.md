# UI: threebeers (Hoon)

> *"The worst thing you can have in cinema is an unmotivated camera move. If you're panning
> across a scene, you better be following something moving through it, and that thing must
> have importance to the story. Otherwise, it's just 'Look at me, I'm a director' bullshit.
> A dolly-zoom that doesn't convey vertigo is just a director showing off a trick."*

The exact same sickness has infected AI-generated software. LLMs constantly inject the
digital equivalent of unmotivated camera moves: scroll parallax for the sake of parallax,
ambient glowing purple orbs, glassmorphism blur filters, and gratuitous metadata eyebrows.

This guide outlines why models generate UI slop, catalogues the loudest smells, and provides
practical rules for building restrained, human-grade interfaces. It is the same guide the
original threebeers and lights carry — the rules are platform-independent. The last section
adds the Hoon-specific application notes.

---

## 1. The Core Philosophy: The Motivated Move

In filmmaking, camera placement, lighting, and movement exist solely to serve the narrative
and orient the audience. In UI/UX design, visual flourish and layout exist solely to
**orient the user, communicate state, and reduce cognitive friction**.

- **Slop:** Adding an animated gradient border, a glowing backdrop blur, a pulsing green
  dot, and a monospace eyebrow because "it looks like modern software."
- **Craft:** Asking, *"Does this flourish communicate a state change or guide attention to
  a high-priority action?"* If the answer is no, it is unmotivated. Cut it.

If an element does not help a user understand what the tool does, where they are, or what
action to take next, it is visual noise.

---

## 2. Why LLMs Emit Slop

1. **Distributional Convergence (The "Statistical Mean"):** LLMs generate the most probable
   next token. Unconstrained, their visual choices converge on the statistical average of
   every generic Tailwind/Dribbble/tutorial page scraped between 2019 and 2024: purple
   gradients, rounded cards, Inter font, 3-column feature grids.
2. **The RLHF "Flamboyance" Trap:** Models are tuned using human feedback. Evaluators
   scoring responses quickly tend to reward output that *looks* like high-effort, flashy,
   complete work at a glance. Flashy marketing fluff, decorative badges, and whiz-bang
   styling score higher with hasty reviewers than quiet, functional restraint.
3. **Context Leakage (The Agent "Thinking Out Loud" on the Canvas):** When an LLM is
   prompted with implementation details, instructions, or goals, it frequently bleeds that
   internal prompt context into user-facing copy and decorative headers.

---

## 3. The Taxonomy of UI Smells

### Smell 1: Monospace "Eyebrows" & Tactical Furniture
- **The Smell:** A tiny, uppercase, tracking-spaced, monospace label stamped above every
  header or card: `01 — FUNCTION, NOT FORM // ACTIVE | 37 UNITS`.
- **The Fix:** Remove the eyebrow. If the header alone communicates the section, you don't
  need `// 02 — CONFIGURATION MODULE`.

### Smell 2: Context Leakage in Copy & Headers
- **The Smell:** The UI constantly explains its own backend, architecture, or prompt
  parameters: *"Built with Hugo."* / *"All files processed locally in your browser."* /
  *"Real services, no mocks."*
- **The Fix:** Audit every string through the user's eyes. Does the person using this tool
  care about your build tool or architectural constraints? If not, delete it.

### Smell 3: Pulsing Badges & Fake Telemetry
- **The Smell:** Pulsing neon dots beside labels with no reason to pulse: an `ACTIVE` badge
  that is *always* active, a `VERIFIED` pill, `LIVE`/`SYNCED` badges on static pages.
- **The Fix:** Badges are for **exceptional state changes** (`DISCONNECTED`, `ERROR`,
  `SYNCING (3 items left)`). If a state is normal and perpetual, do not display a badge.
  Never animate a badge unless it represents an in-flight background process.

### Smell 4: The Generic Purple / Aurora Monoculture
- **The Smell:** An unprovoked indigo/violet primary button, diagonal gradients, giant
  blurry gradient "aurora" blobs.
- **The Fix:** Ground your palette. High-contrast neutrals with a single, deliberate,
  brand-specific accent. Never a gradient where a flat, confident solid works better.

### Smell 5: "Fingernail" Cards & Card Inception
- **The Smell:** Cards with a curved notch or colored pill tab sticking out, or nesting
  cards inside cards inside cards in a rigid grid.
- **The Fix:** Separate content with spacing, divider rules, or subtle typographic
  hierarchy. Make the primary workspace large and asymmetric; secondary details compact.

### Smell 6: Emoji & Icon Over-Decoration
- **The Smell:** Every header, nav link, and bullet has an emoji prefix: `🚀 Fast`,
  `✨ Smart`, `💡 Pro Tip`.
- **The Fix:** Ban emojis in UI controls and headings entirely. If an action or nav item
  needs an icon, use a consistent, single-weight icon set and ensure it adds clarity.

### Smell 7: Performative Marketing Copy ("Study-Group Slop")
- **The Smell:** Every screen reads like an insecure startup landing page: *Elevate,
  Supercharge, Unleash, Streamline, Empower, Unlock, Transform.* Taglines like *"It's not
  just a dashboard — it's your command center."*
- **The Fix:** Write literal, humble, human copy. Bad: *"Supercharge your team's
  velocity."* Good: *"Assign bugs, track progress, and ship updates."*

### Smell 8: The Second-Order "Tasteful AI" Trap
- **The Smell:** Over-correcting to a predictable "indie-hacker aesthetic": warm oatmeal
  paper, editorial serif + monospace, terracotta/sage accents, decorative `//` on headings.
- **The Fix:** Match the design language to the actual medium and problem domain. An
  enterprise inventory tracker shouldn't look like a 19th-century apothecary catalogue.

---

## 4. The Filmmaker's Rulebook: Quick Checklist

Before shipping any UI screen or component, run it through this audit:

| Check | Pass Condition | Red Flag |
| :--- | :--- | :--- |
| **Motivation** | Every animation, gradient, and border communicates state or hierarchy. | "It looked too plain without it." |
| **Eyebrows** | Monospace tags/numbers only for genuine terminal output or serial numbers. | `01 // OVERVIEW - ACTIVE` above an H2. |
| **Telemetry** | Badges/pills only for dynamic, critical, or non-default states. | Pulsing green dots on static things. |
| **Leakage** | Copy discusses the user's task, not the developer's stack. | *"Processed client-side in browser."* |
| **Copy Voice** | Direct, plain-spoken, functional nouns and verbs. | *Elevate, Unleash, Supercharge, Seamless.* |
| **Containers** | Whitespace and type contrast structure the layout. | 12 identical rounded bordered cards on a grid. |
| **Iconography** | Clean, monochrome or single-palette icons with functional meaning. | Emojis decorating headers and buttons. |

---

## 5. Summary Rule

> **If a design choice only exists to announce that the creator knew how to make it,
> delete it.**
>
> Build tools that get out of the way. Make every pixel motivated.

---

## 6. Applying this in the Hoon app

The rules above are platform-independent; these notes are the Hoon-specific application.

- **Server-rendered first.** The original requires every page to work with JavaScript
  disabled except the offline features. The M0 spike settled the rendering (Sail over Eyre
  scry, `design.md` §2); the no-JS path is a hard requirement for the core loop — a
  check-in form posts normally; it just fails visibly when offline. Do not let a flourish
  depend on JS.
- **The activity grid is server-rendered.** The profile's GitHub-style activity grid is a
  plain HTML/CSS grid of day-cells — no chart library, no canvas. It is the one place a
  "visualization" is motivated (it communicates check-in activity over time); keep it that
  way.
- **Rating is a number, not a widget.** The rating shows as a number ("3.5"), with a slider
  that appears *only* once its script runs and fills the field that posts. The slider is
  enhancement, never the authoritative control. No star rating — that would be an unmotivated
  flourish over a number the user types.
- **Federation state is honest telemetry.** A `SYNCING`/`stuck`/`merged` indicator is
  motivated *only* when it represents a real in-flight or exceptional state (an outbox item
  that can't flush, a row that was merged). A perpetually-"connected" badge is Smell 3 —
  cut it. When federation lands, its status surfaces follow the same rule: show the
  exception, not the normal.
- **No context leakage about Urbit.** The UI never says "built on Urbit," "Hoon agent,"
  "Gall," or "replicated across ships" in user-facing copy — that is Smell 2. The user
  tracks drinks; the plumbing is invisible. (The ship *is* the identity, shown as a profile,
  not as infrastructure.)
- **Plain CSS.** No CSS framework with a build step, no bundler ceremony. The original's
  rule carries: plain CSS or a single vendored file.