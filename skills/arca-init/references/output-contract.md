# arca output contract (A12)

Every arca-* skill returns a fenced `contract` block. Omit fields that don't apply; keep the order. Machine-parseable, human-readable.

```contract
Run mode: <single | auto>
Spaces touched: <space names, or —>
Target: <wiki/inter/space refs, or —>
Classification: <branch letter, auto only>
Skill chain: <arca-route -> arca-wiki-new -> ...>
Files touched: <abs/rel paths>
Files generated: <paths regen overwrote>
Lint result: <pass | N warn | N error | not-run>
Regen result: <hash-stable | N regions rebuilt | not-run>
Open questions: <...>
Human decisions required: <...>
Blocked items: <...>
Next safe action: <...>
Residual risk: <...>
```

## terminal states (closed-loop)

A run is closed iff it ends in exactly one of:

- `completed-in-scope` — skill reported success + lint passed + regen consistent
- `blocked` — named missing artifact (e.g. raw absent), decision, or authority
- `human-decision-required` — options + evidence prepared, no decision made

## STOP markers

When a skill cannot proceed it prints, before the contract block, one of:

- `BLOCKED <reason>` — missing artifact / authority
- `HUMAN_DECISION_REQUIRED <reason>` — ambiguous, needs a human call
