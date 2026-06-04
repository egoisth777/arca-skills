# orchestration — arca-auto state machine + ROUTE branch table

arca-auto is the orchestrator for the arca-skills family. It runs a fixed loop, classifies the situation, and dispatches to
the right downstream skill. It **only auto-runs the safe read/regen/lint branches**; every write branch terminates in
`HUMAN_DECISION_REQUIRED` naming the explicit skill to invoke. This doc is the runtime contract; the canonical spec is
`brain/buf/sparks/pdrft-brain-v3/s-arca-skills/orchestration.md`.

## state machine

```
INIT --> CLASSIFY --> EVIDENCE --> ROUTE --> EXECUTE --> VERIFY --> RECORD --> REPORT
                                    |                                            |
                                    +--> STOP (HUMAN_DECISION_REQUIRED | BLOCKED)+
```

| state | action | skill called | output |
|---|---|---|---|
| INIT | load A1-A12 + the uniform contract; echo `== arca-auto ==` + the intent | arca-init | invariant set |
| CLASSIFY | run arca-route (read-only) to discover spaces, recent writes, suggested mode | arca-route | situation snapshot |
| EVIDENCE | read target wiki/inter/space frontmatter + the space being routed into | none (direct read) | evidence for ROUTE |
| ROUTE | classify intent keywords against the branch table below | branch table | dispatch decision (A..G / STOP) |
| EXECUTE | call the chosen arca-* skill | one of {space-new, wiki-new, inter-new, space-route, regen, lint} | side-effects + per-skill output |
| VERIFY | lint, and regen if generated content was touched | arca-lint, arca-regen | violations + regen diff |
| RECORD | already done in EXECUTE — the written files ARE the record | (none) | — |
| REPORT | merge per-skill outputs into the auto contract (A12) | (none) | full contract |
| STOP | report HUMAN_DECISION_REQUIRED or BLOCKED with a reason; exit 0 without writing | (none) | terminal |

## ROUTE branch table

Evaluated at the ROUTE state against the route classification + the user intent string. The script matches lowercased intent
keywords; the first match wins, default is STOP.

| branch | trigger (classification / intent keywords) | skill called | auto-runs? |
|---|---|---|---|
| **A** | no space for this topic + `new space` \| `make a space` \| `create space` | arca-space-new | no — STOP, hand off explicit `-Name` |
| **B** | new concept to capture, name + type given | arca-wiki-new | no — STOP, hand off explicit `-Name -Type` |
| **C** | raw blob present, no inter, raw path given | arca-inter-new | no — STOP, hand off explicit `-Raw` |
| **D** | concept exists, belongs in a space (space + target given) | arca-space-route `-Op +` | no — STOP, hand off explicit refs |
| **E** | concept should leave a space (space + target given) | arca-space-route `-Op -` | no — STOP, destructive needs `-Force` |
| **F** | generated rollups stale: `regen` \| `rollup` \| `rebuild` | arca-regen | **yes** |
| **G** | verify / pre-commit: `verify` \| `lint` \| `check` \| `audit` | arca-lint `-Strict` | **yes** |
| **STOP** | ambiguous / multiple plausible branches / type unknown / identity collision (A2) | none | report HUMAN_DECISION_REQUIRED |
| **STOP-SCOPE** | intent has scope-changing words: `rewrite` \| `redesign` \| `scrap` \| `merge spaces` | none | report HUMAN_DECISION_REQUIRED |

Why writes never auto-run: A1-A12 make every write a deliberate, named act with a bidirectional backref (A3) and an identity
decision (A2). The orchestrator refuses to infer which artifact you meant — it prepares the evidence and hands you the explicit
write skill. Only read (route), regen (F, generated-regions-only per A8/A10), and lint (G, never-writes per A9) are safe to fire
autonomously.

## what arca-auto auto-allows (no stop)

- read any store/spaces file
- regen the GENERATED rollup/backref regions (A8 idempotent, A10 byte-stable)
- run lint reports (`-Strict` audit included)

## what always stops

- creating a space / wiki / inter (A, B, C)
- routing a ref in or out of a space (D, E) — A3 bidirectional decision is a human call here
- anything matching the scope-word list (STOP-SCOPE)
- ambiguous intent with no clear branch (STOP)

## related

- `references/stop-rules.md` — terminal states + full stop-condition list
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/orchestration.md`, `skill-contracts.md`, `invariants.md`
