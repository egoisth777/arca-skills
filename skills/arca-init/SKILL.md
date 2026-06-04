---
name: arca-init
description: >-
  Load this FIRST whenever you are about to touch the brain knowledge model
  (store/ + spaces/) or run any other arca-* skill. Trigger phrases: "load the arca
  invariants", "what are the arca rules", "init arca", "remind me of A1-A12", "what
  is the arca output contract", or any session where you are about to scaffold a
  wiki/inter/space or route refs. It is a stateless loader — it writes nothing. It
  prints the locked A1-A12 invariants (store+spaces boundary, identity/alias seam,
  bidirectional routing, refs-only spaces, fileClass-matches-dir, generated-regions-only,
  idempotent regen, lint-never-writes, pwsh-primary) and the uniform output-contract
  template every arca skill must return. Other arca-* skills (arca-route, arca-space-new,
  arca-wiki-new, arca-inter-new, arca-space-route, arca-regen, arca-lint, arca-auto)
  load it via composition before they do anything. Use before everything; nothing
  composes after it but everything composes on it.
---

# arca-init

Stateless loader for the arca-skills family. It is the shared preamble: it surfaces the
locked **A1-A12 invariants** and the **uniform output-contract template** so every
downstream skill speaks the same rules and returns the same shaped result. It performs
**no filesystem writes** and has **no script** — it is pure reference.

## when to use

- You are starting a session that will touch `brain/store/` or `brain/spaces/`.
- You are about to run any other arca-* skill and need the shared rule set loaded first.
- Trigger phrases: "load the arca invariants", "what are the arca rules", "init arca",
  "remind me of A1-A12", "what is the arca output contract", "what shape do arca skills return".
- You need to recall the **identity seam (A2)**: concept owns the bare name, the space takes
  the `-sp` suffix and never the bare name.
- You need to recall the **ownership seam (AQ7)**: arca-inter-new owns generic knowledge
  inters (doc/paper/book/media/repo/api/course) and REFUSES ingest-owned buckets
  (exchg/account/secret/task/people).

Do NOT use it to scaffold anything — it never writes. For discovery use `arca-route`; to
create a concept use `arca-wiki-new`; for a container use `arca-space-new`.

## invocation

This skill has **no script** (pure loader). There is no `.ps1` and no `.sh` shadow.

- **manual invocation**: read `references/invariants.md` and `references/output-contract.md`
  (and `references/modes.md` for the quick role map). Recite the A1-A12 list and the
  `contract` block back; that is the entire behavior.
- **composition**: other arca-* skills load arca-init implicitly — they inherit A1-A12 and
  the output contract from these reference docs rather than re-stating them.

```
pwsh:  (no script — read references/invariants.md and references/output-contract.md)
posix: (no script — read references/invariants.md and references/output-contract.md)
```

## inputs

| param | required | description |
|---|---|---|
| — | — | none. arca-init takes no inputs and resolves no roots. |

## outputs

arca-init prints two things, then (when invoked standalone) closes with the contract block:

1. The **A1-A12 invariants** (verbatim from `references/invariants.md`), including the AQ7
   ownership seam and the AQ4 identity tie-break.
2. The **output-contract template** (verbatim from `references/output-contract.md`) — the
   fenced ```contract``` block, terminal-state set, and STOP markers that all arca skills reuse.

When run on its own it returns the arca output contract:

```contract
Run mode: single
Spaces touched: —
Target: —
Files touched: —
Files generated: —
Lint result: not-run
Regen result: not-run
Open questions: —
Human decisions required: —
Blocked items: —
Next safe action: run arca-route to locate yourself, then arca-wiki-new / arca-space-new / arca-inter-new
Residual risk: none — loader is read-only
```

## stop rules

- arca-init **never stops** and **never blocks** — it is a pure load with no side effects
  (A9-adjacent: read-only). It emits no `BLOCKED` and no `HUMAN_DECISION_REQUIRED`.
- The only failure mode is a missing reference doc; if `references/invariants.md` or
  `references/output-contract.md` cannot be read, report that path and stop — there is
  nothing to load.

## composes

- **after**: nothing. arca-init is the root of the composition chain — it is loaded first.
- **triggers**: nothing directly. It does not call arca-regen or arca-lint (it writes nothing
  to lint or regenerate).
- **composed-on-by**: every other arca-* skill — `arca-route`, `arca-space-new`,
  `arca-wiki-new`, `arca-inter-new`, `arca-space-route`, `arca-regen`, `arca-lint`,
  `arca-auto` — loads arca-init before acting so they share A1-A12 and the output contract (A12).

## refs

- `references/invariants.md` — the locked A1-A12 invariants + AQ7 ownership seam + AQ4 identity tie-break.
- `references/output-contract.md` — the uniform ```contract``` block, terminal states, and STOP markers (A12).
- `references/modes.md` — quick role map of all 9 arca skills (who writes, what composes after).
- Spec source: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — see `invariants.md`,
  `skill-contracts.md`, `layout.md`, and `orchestration.md`.
