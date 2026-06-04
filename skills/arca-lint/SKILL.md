---
name: arca-lint
description: >-
  Use when you need to catch knowledge-model defects in the brain store/ + spaces/ tree WITHOUT
  changing anything — trigger phrases: "lint the spaces", "check arca invariants", "audit the
  knowledge model", "find routing drift", "any dangling links?", "is this space refs-only?", or
  as a pre-commit / post-write gate (AQ9/a — gate-capable). It is strictly read-only (A9): it
  scans every space, concept wiki, and inter and reports a violations table covering A2 (identity
  / bare-alias collision), A3 (bidirectional space: backref vs ref drift), A4 (space body is
  refs-only), A5 (fileClass matches its directory), A6 (inter mirrors a raw 1:1), and dangling
  [[ ]] links. Default is lenient (RQ7/a); pass -Strict for a full layout audit and -Rules to
  scope to specific checks. Exits 1 if any error-severity violation, so it can fail a commit hook.
  Use after arca-init and arca-route; it is auto-called by arca-space-new, arca-wiki-new, and
  arca-space-route on success, and pairs with arca-regen (regen fixes drift, lint proves it gone).
---

# arca-lint

Read-only defect catcher for the arca knowledge model (A9 — it never writes). It walks the
`store/` + `spaces/` tree and emits a uniform violations table plus the shared output contract.
It is the gate counterpart to `arca-regen`: regen *repairs* generated regions and backref drift;
lint *proves* the tree is clean and fails loudly (exit 1) when it is not.

## when to use

- "lint the spaces" / "check the arca invariants" / "audit the knowledge model"
- "find routing drift" / "did a backref fall out from under a rollup?" (A3)
- "is this space refs-only?" (A4) / "does the fileClass match the dir?" (A5)
- "any dangling `[[ ]]` links?" / "is this inter missing its raw?" (A6)
- as a **pre-commit or post-write gate** — exit 1 on any error blocks the commit (AQ9/a)
- right after a hand-edit to a `space:` field, or after `arca-regen`, to confirm zero drift

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-lint/scripts/lint.ps1 [-Root <brain>] [-Strict] [-Rules A2,A5] [-Ts <stamp>]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-lint/scripts/lint.sh [--root <brain>] [--strict] [--rules A2,A5] [--ts <stamp>]
```

Roots resolve the same way for every arca skill: explicit `-Root`/`--root` (a brain dir holding
both `store/` and `spaces/`) → `ARCA_STORE_ROOT` + `ARCA_SPACES_ROOT` → `ARCA_BRAIN_ROOT` →
ancestor walk from cwd. No root resolvable → `BLOCKED`.

## inputs

| param | pwsh | posix | required | default | meaning |
|---|---|---|---|---|---|
| Root | `-Root <path>` | `--root <path>` | no | env / cwd walk | brain dir containing `store/` + `spaces/` |
| Strict | `-Strict` | `--strict` | no | off | add a spec-compliance layout audit (cross-check `layout.md` tree vs disk) |
| Rules | `-Rules A2,A5` | `--rules A2,A5` | no | all | scope checks to a comma-separated subset (`A2,A3,A4,A5,A6,dangling`) |
| Ts | `-Ts <stamp>` | `--ts <stamp>` | no | now | timestamp override (deterministic runs; lint touches no files) |

## outputs

A markdown violations table, then the uniform arca output contract. Each row is
`severity | rule | path | message | fix-hint`. A clean tree prints a single `pass` row.

```contract
Run mode: single
Files touched: — (read-only, A9)
Lint result: 1 error, 2 warn
Residual risk: lenient (RQ7/a); pass -Strict for audit
```

`Lint result` is `pass`, `N warn`, or `N error, M warn`. Process exit code is **1 if any
error-severity violation exists**, else 0 — that is what makes it usable as a commit gate.

## stop rules

`arca-lint` **never stops to report defects** — by A9 it is a reporter, not a mutator, so every
defect lands in the table rather than halting. The only hard halt is upstream of the scan:

- store/spaces roots cannot be resolved → engine prints `BLOCKED: cannot resolve store+spaces
  roots ...` and exits non-zero before any scan. (Set `-Root`, the env vars, or run inside a brain tree.)

There is no `HUMAN_DECISION_REQUIRED` path: lint defers all decisions to the human reading the
table. It does not auto-fix (that is `arca-regen` / `arca-space-route`).

## composes

- **after**: `arca-init` (loads A1-A12 + the contract), `arca-route` (orients you in the tree)
- **auto-invoked by**: `arca-space-new`, `arca-wiki-new`, `arca-space-route` on success
- **pairs with**: `arca-regen` — run regen to repair generated rollups / backref drift, then run
  lint to confirm A3 bidirectional routing holds and nothing dangles
- **gate**: drop `lint.ps1` / `lint.sh` into a pre-commit hook; non-zero exit fails the commit (AQ9/a)

## refs

- [references/lint-rules.md](references/lint-rules.md) — rule-by-rule table (A2, A3, A4, A5, A6,
  dangling): what each checks, severity, fix-hint; lenient default vs `-Strict` audit.
- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — `invariants.md` (A1-A12),
  `skill-contracts.md` (the arca-lint contract), `open-questions.md` (RQ7/a lenient default,
  AQ9/a gate decision), `layout.md` (the disk tree `-Strict` audits against).
