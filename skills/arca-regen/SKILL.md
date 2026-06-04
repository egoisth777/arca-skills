---
name: arca-regen
description: >-
  Use when you need to rebuild a space's GENERATED ref rollup from the live
  space: backrefs scattered across the store — trigger phrases: "regen the
  spaces", "rebuild the space rollups", "refresh space refs", "regenerate the
  manifest", "check for routing drift", or right after hand-editing a wiki/inter
  space: field. Scans every concept/inter for its space: backrefs, then rewrites
  ONLY the marked <!-- GENERATED: arca refs --> region of each spaces/sp/*.sp.md
  with the union of members as sorted wikilinks (A8). It is byte-stable on stable
  input (A10), so a "0 rebuilt / hash-stable" result doubles as a clean drift
  check and a non-empty result tells you a backref moved out from under a rollup.
  Use after $arca-init and $arca-route; auto-chained by $arca-space-route and the
  *-new skills. Call $arca-lint after to verify bidirectional routing.
---

# arca-regen

Rebuild the GENERATED space ref rollups from each target's `space:` backref. The
generated region of every space file is overwritten with the deterministic union
of members; everything outside the marked region is left untouched (A8). Identical
input yields identical bytes (A10), so regen is also a drift detector: a non-empty
rebuild count means the on-disk rollup no longer matched the live backrefs.

## when to use

- "regen the spaces" / "rebuild the space rollups" / "refresh the space refs".
- After hand-editing a `space:` frontmatter field on a wiki or inter and you want
  the owning space's manifest brought back in sync.
- As a drift check: run it and expect `hash-stable (no drift)`; any rebuilt region
  means the rollup had drifted from the backrefs.
- Auto-chained: invoked by `arca-space-route` and the `*-new` skills after they set
  a backref, to refresh the affected rollup.

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-regen/scripts/regen.ps1 [-Root <brain>] [-Scope all|space|backref] [-Ts <stamp>]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-regen/scripts/regen.sh [--root <brain>] [--scope all|space|backref] [--ts <stamp>]
```

## inputs

| param | flag (posix) | required | default | meaning |
|---|---|---|---|---|
| Root | `--root` | no | env / cwd walk | brain root holding `store/` + `spaces/`. Falls back to `ARCA_STORE_ROOT`+`ARCA_SPACES_ROOT`, then `ARCA_BRAIN_ROOT`, then an ancestor walk from cwd. |
| Scope | `--scope` | no | `all` | `all` rebuilds both rollups and generated backref blocks; `space` rebuilds only the per-space ref rollups; `backref` rebuilds only generated backref blocks on targets. |
| Ts | `--ts` | no | now | timestamp override (`yyyy-MM-dd-HH:mm:ss`) stamped into `time-modified` on any file that actually changes. |

## outputs

Prints `regen: <N> space rollup(s) rebuilt`, then the uniform arca output contract:

```contract
Run mode: single
Files generated: /spaces/sp/<name>.sp.md, ...
Regen result: hash-stable (no drift) | <N> regions rebuilt
Next safe action: arca-lint to verify
```

When `spaces/sp/` does not exist the contract is `Run mode: single` /
`Regen result: no spaces dir` and the skill exits 0 (nothing to rebuild).

## stop rules

- **Hand-edited content inside a generated region (hash drift you did not intend).**
  Treat a region whose existing content differs from the recomputed union as drift:
  print `BLOCKED: hand edit inside <!-- GENERATED: arca refs --> in <file> — back up the region, then re-run` before the contract, so the operator can salvage manual notes that were mistakenly placed inside the marked block. Outside that case regen rewrites the region silently.
- **Roots unresolved.** If `store/`+`spaces/` cannot be located, the engine prints
  `BLOCKED: cannot resolve store+spaces roots ...` and stops.

## composes

- after: `arca-init` (loads invariants + contract), `arca-route` (orients the session).
- triggers: run `arca-lint` afterward to confirm A3 bidirectional routing held; regen
  itself is auto-chained by `arca-space-route` and the `*-new` skills.

## refs

- [references/regen-protocol.md](references/regen-protocol.md) — what is generated, the
  rollup-from-backrefs build, and idempotence as a drift detector (A8/A10).
- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — see `skill-contracts.md`
  (arca-regen entry), `invariants.md` (A8/A10), `model.md`, `layout.md`.
