---
name: arca-route
description: Use FIRST at the start of any knowledge-management session, or whenever you are unsure "where am I in knowledge land?" — trigger on "what spaces exist", "show recent wiki/inter writes", "where should this go", "route me", or before deciding to make a new concept/space/inter. Read-only discovery that lists spaces (ls spaces/sp = the index per AQ5/a), surfaces the most recent k/wiki and i/ writes by mtime, and suggests the next-action mode (new-concept | new-raw-inter | route-into-space | new-space). It writes nothing and touches nothing, so it is always safe to run. Use after $arca-init to orient before any write; it gates which write-skill you reach for next and does NOT call $arca-regen or $arca-lint (read-only).
---

# arca-route

Read-only discovery for the brain knowledge model. Answers "where am I in knowledge land?" by reading the filesystem index (no `INDEX.md` — `ls spaces/sp` IS the index, AQ5/a), listing spaces, surfacing recent writes by mtime, and recommending which write-skill to reach for next. It never mutates state.

## when to use

- Session boot: first orientation step before any knowledge write. `arca-auto` invokes it first.
- "What spaces exist?" / "list the spaces" / "show me the space index".
- "What did I write recently?" / "recent concept (wiki) writes" / "recent inter writes".
- "Where should this go?" / "route me" / "what mode should I be in?" — you want a next-action suggestion before committing to a write.
- Before choosing between `arca-wiki-new`, `arca-inter-new`, `arca-space-new`, or `arca-space-route` and you need the lay of the land.

## invocation

pwsh (primary, A11):
```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-route/scripts/route.ps1 [-Root <path>] [-Ts <stamp>]
```

posix (shadow):
```
bash E:/packs/skills/arca-skills/skills/arca-route/scripts/route.sh [--root <path>] [--ts <stamp>]
```

Roots resolve in this order (both engines): explicit `-Root`/`--root` (a brain dir containing both `store/` and `spaces/`) → env `ARCA_STORE_ROOT` + `ARCA_SPACES_ROOT` → env `ARCA_BRAIN_ROOT` → ancestor walk of the cwd for a dir holding both `store/` and `spaces/`.

## inputs

| param | flag (pwsh / posix) | required | default | meaning |
|---|---|---|---|---|
| Root | `-Root` / `--root` | no | resolved via env / cwd walk | brain root holding `store/` + `spaces/` |
| Ts | `-Ts` / `--ts` | no | `Get-Date` / `date` | timestamp override (accepted for engine parity; read-only run does not stamp files) |

## outputs

Human-readable discovery block, then the arca output contract (A12). Read-only, so `Files touched` is `— (read-only)` and `Lint result` is `not-run`.

```
Spaces: [<space names from ls spaces/sp>]
Recent concept writes:
  <up to 5 newest store/k/wiki/**/*.md by mtime>
Recent inter writes:
  <up to 5 newest store/i/**/*.md by mtime>

Suggested next-action mode: new-concept | new-raw-inter | route-into-space | new-space
```

```contract
Run mode: single
Spaces touched: <space names>
Files touched: — (read-only)
Lint result: not-run
Next safe action: pick a mode; invoke the matching arca-* skill
```

## stop rules

- store or spaces root missing / unresolvable → print `BLOCKED store/spaces root missing`, then a contract block with `Blocked items: store=<path> spaces=<path>`, and exit non-zero (exit 2). No discovery is attempted.
- Otherwise never stops — it is read-only and reports whatever it finds (a missing `spaces/sp`, `k/wiki`, or `i/` subtree simply yields empty lists, not a stop).

## composes

- after: `arca-init` (load A1–A12 + the output contract), then `arca-route` for orientation.
- triggers: none. arca-route is read-only and does NOT call `arca-regen` or `arca-lint`. It only suggests the next mode; the chosen write-skill (`arca-wiki-new` / `arca-inter-new` / `arca-space-new` / `arca-space-route`) is what later triggers regen + lint.

## refs

- `references/boot-protocol.md` — how discovery works: `ls spaces/sp` as the index (AQ5/a), recent-writes-by-mtime, and intent classification into `new-concept | new-raw-inter | route-into-space | new-space`.
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — see `skill-contracts.md` (arca-route entry), `open-questions.md` (AQ2 split route vs space-route, AQ5 filesystem-as-index), `invariants.md`, `layout.md`, `model.md`.
