---
name: arca-auto
description: >-
  Use as the single entry point when you want the brain-knowledge skills to drive themselves — trigger phrases:
  "arca auto", "auto-route this", "run the arca pipeline", "orchestrate the knowledge ops", "what should I do with
  store/spaces", "drive the spaces end to end". Runs the orchestration loop INIT->CLASSIFY->EVIDENCE->ROUTE->EXECUTE->VERIFY->REPORT,
  classifies your intent against the ROUTE branch table, and only AUTO-RUNS the safe read/regen/lint branches; it
  delegates to arca-route, arca-regen, and arca-lint and STOPS with HUMAN_DECISION_REQUIRED rather than guess which
  artifact to create. Use after $arca-init and $arca-route. Calls $arca-regen and $arca-lint on the safe branches; for
  any write it hands you the explicit skill to invoke ($arca-space-new / $arca-wiki-new / $arca-inter-new / $arca-space-route).
---

# arca-auto

Orchestrator for the arca-skills family. It is the one skill you invoke when you don't want to pick a skill yourself — it
classifies the situation and dispatches. Critically, it **never guesses which artifact to write**: writes always require an
explicit downstream skill invocation, so the autonomous part is bounded to read/regen/lint.

## when to use

- "arca auto" / "run the arca pipeline" / "auto-route this for me".
- You hand over an intent string and want the loop to classify + dispatch the safe branches.
- Pre-commit / pre-handoff: "verify the spaces", "lint and regen everything", "check for routing drift".
- You're unsure whether the next step is a new space, a wiki, an inter, a route, a regen, or a lint — let auto classify and tell you (it will STOP and name the explicit skill when a write is needed).
- NOT for: writing a specific artifact you already know you want — invoke that skill ($arca-space-new / $arca-wiki-new / $arca-inter-new / $arca-space-route) directly.

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-auto/scripts/auto.ps1 `
  -Intent "verify the spaces before commit" `
  -Until user-intervention `
  [-Root <brain>] [-Ts <stamp>]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-auto/scripts/auto.sh \
  --intent "regen the space rollups" \
  --until user-intervention \
  [--root <brain>] [--ts <stamp>]
```

## inputs

| param | flag (pwsh / posix) | required | default | meaning |
|---|---|---|---|---|
| Intent | `-Intent` / `--intent` | no | empty | free-text intent; keyword-classified into a ROUTE branch (A/F/G/STOP/STOP-SCOPE) |
| Until | `-Until` / `--until` | no | `user-intervention` | loop terminator: `next-write` \| `space-routed` \| `user-intervention` |
| Root | `-Root` / `--root` | no | resolved | brain root holding `store/` + `spaces/` (else env `ARCA_*` / cwd ancestor walk) |
| Ts | `-Ts` / `--ts` | no | now | timestamp override, forwarded to delegated skills for deterministic runs |

Intent classification keywords (from the branch table): `new space|make a space|create space` → A; `regen|rollup|rebuild` → F;
`verify|lint|check|audit` → G; `rewrite|redesign|scrap|merge spaces` → STOP-SCOPE; anything else → STOP.

## outputs

Always runs `arca-route` first (CLASSIFY), then dispatches. Returns the uniform arca output contract (A12). Branch F prints the
regen result, branch G prints the lint table, STOP branches print a `HUMAN_DECISION_REQUIRED` line before the contract:

```contract
Run mode: auto
Classification: F
Skill chain: arca-route -> arca-regen
Next safe action: review output; invoke a write skill explicitly if a new artifact is needed
```

## stop rules

arca-auto emits a terminal line then the contract, and exits without writing, when:

- **STOP (default / ambiguous)** — intent does not map to a safe branch. Prints `HUMAN_DECISION_REQUIRED arca-auto will not infer which artifact to create.` and names the explicit write skill to run (`arca-space-new` / `arca-wiki-new` / `arca-inter-new` / `arca-space-route`).
- **STOP-SCOPE** — intent contains scope-changing words (`rewrite`, `redesign`, `scrap`, `merge spaces`). Prints `HUMAN_DECISION_REQUIRED intent contains scope-changing words` — a redesign needs a human call.
- **BLOCKED** — store/spaces root cannot be resolved (delegated `arca-route`/`_common` reports it), or an inter is requested whose raw is absent in `store/r/` (AQ6/c — surfaced by the downstream skill). Destructive ops (ref removal, delete) without explicit `-Force` also stop.

Writes are NEVER autonomous: only the read (route), regen (F), and lint (G) branches auto-run. A, B (wiki), C (inter), and D/E
(space-route) all terminate in HUMAN_DECISION_REQUIRED with the explicit skill to call.

## composes

- **after:** `arca-init` (loads A1-A12 + the contract template), `arca-route` (CLASSIFY step is a literal `arca-route` call).
- **triggers:** `arca-regen` (branch F), `arca-lint` (branch G, `-Strict`). On a write branch it hands off to the named write skill, which in turn auto-chains `arca-regen` + `arca-lint`.

## refs

- `references/orchestration.md` — the state machine + ROUTE branch table (A=space-new, B=wiki-new, C=inter-new, D/E=space-route, F=regen, G=lint, STOP on ambiguous/scope-words).
- `references/stop-rules.md` — closed-loop terminal states (`completed-in-scope` | `blocked` | `human-decision-required`) and the full stop-condition list.
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — `orchestration.md`, `skill-contracts.md`, `invariants.md`.
