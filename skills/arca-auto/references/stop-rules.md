# stop-rules — arca-auto closed-loop terminal states

arca-auto is a closed loop: every run ends in exactly one terminal state and a single uniform contract (A12). It never leaves
work half-done and never guesses past an ambiguity. The canonical spec is the "closed-loop rules" + "stop conditions" sections
of `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/orchestration.md`.

## terminal states

A run is closed iff the routed branch resolves to one of:

| terminal state | meaning | how it prints |
|---|---|---|
| **completed-in-scope** | the routed safe branch succeeded — regen consistent (F) or lint clean (G) | per-skill output + contract with `Classification` + `Skill chain` |
| **blocked** | a named missing artifact / authority prevents progress (raw absent, root missing, destructive op without `-Force`) | `BLOCKED <reason>` line, then contract with `Blocked items` |
| **human-decision-required** | options + evidence prepared, but a decision only a human can make is pending | `HUMAN_DECISION_REQUIRED <reason>` line, then contract with `Human decisions required` |

Only F (regen) and G (lint) can reach `completed-in-scope` autonomously. Every write branch (A/B/C/D/E) and every scope-word
intent resolves to `human-decision-required` instead — the orchestrator stages the evidence and names the explicit skill, but
does not write.

## stop conditions (stop + report instead of continuing)

The loop stops and reports rather than proceeding when any of these hold:

- **root unresolved / malformed** — store/spaces root missing, or a target has a malformed `fileClass` frontmatter (surfaced by `arca-route` / `_common`). → `BLOCKED`.
- **identity collision (A2)** — a space would claim, or already claims, a bare concept name. The bare stem is reserved for the concept. → `HUMAN_DECISION_REQUIRED` (A2 tie-break).
- **one-way route (A3 drift)** — a ref exists on a space without a matching `space:` backref on the target, or vice versa. → stop; route via arca-space-route or regen.
- **fileClass mismatch (A5)** — fileClass does not match its directory. → stop.
- **inter without raw (AQ6/c)** — an inter is requested but its raw is absent in `store/r/`. → `BLOCKED` (land the raw via the ingest skill first).
- **non-ref prose in a space body (A4)** — a space manifest contains prose instead of refs-only. → stop.
- **hand-edit inside a generated region (A8)** — regen detects edits inside a `<!-- GENERATED -->` block. → stop; do not clobber.
- **concurrency conflict** — two skills want to write the same file. → stop.
- **scope-changing intent (STOP-SCOPE)** — intent contains `rewrite` / `redesign` / `scrap` / `merge spaces`. → `HUMAN_DECISION_REQUIRED intent contains scope-changing words`.
- **destructive op without `-Force`** — removing a ref or deleting a file. → stop; require explicit `-Force`.
- **ambiguous intent (STOP)** — no clear branch / multiple plausible branches / wiki type unknown. → `HUMAN_DECISION_REQUIRED arca-auto will not infer which artifact to create.` plus the explicit op list (arca-space-new / arca-wiki-new / arca-inter-new / arca-space-route).

## auto-allowed (no stop)

- read any store/spaces file
- regen the GENERATED regions (A8 / A10 — byte-stable on stable input)
- run lint reports (A9 — never writes; `-Strict` audit included)

These three are the only side-effects arca-auto performs without a human in the loop. The first is read-only, the second is
bounded to marked regions and idempotent, the third never writes.

## related

- `references/orchestration.md` — the state machine + ROUTE branch table
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/orchestration.md` (closed-loop rules + stop conditions), `invariants.md` (A1-A12)
