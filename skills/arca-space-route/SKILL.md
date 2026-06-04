---
name: arca-space-route
description: >-
  Use when you need to link a concept or inter into (or out of) a space — trigger phrases:
  "route X into space Y", "add this wiki to the lotus space", "drop foo from the recite space",
  "put these inters under space Z", "fix the one-way space routing", or any add/remove of a space
  member. It edits the space's GENERATED refs block AND maintains the matching `space:` backref on
  every target, because a one-way link is drift (A3). Add with `-Op +`, remove with `-Op -`; the
  target is a bare concept/inter name or a store-relative path. Use after $arca-init and $arca-route;
  calls $arca-regen to normalize the rollup and $arca-lint to verify the bidirectional routing.
---

# arca-space-route

Add or remove a ref in a space **and** keep the `space:` backref on the target in lockstep. The space
manifest (the `<!-- GENERATED: arca refs -->` block) and the target's `space:` frontmatter field are
two halves of one edge — this skill always writes both, so the routing stays bidirectional. A ref with
no matching backref (or vice versa) is drift and a lint error (A3).

## when to use

- "route `foo` into space `lotus`" / "add this wiki to the `ratm-recite` space"
- "remove `bar` from space `lotus`" / "drop that inter from the space"
- "route these three concepts into space `Z`" (multiple targets, comma-separated)
- right after `arca-wiki-new` / `arca-inter-new` when the new concept needs to join a space
- to repair a one-way edge surfaced by `arca-lint` (A3) — re-route with `-Op +` to set the missing backref
- group a ref under a named section heading inside the space (`-Section`)

Do **not** use this to create the space itself (that is `arca-space-new`) or to author concept content.
This skill only maintains membership edges; it never writes prose into a target or a space body (A4).

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-space-route/scripts/space-route.ps1 `
  -Space lotus -Op + -Target foo,bar [-Section refs] [-Root <brain>] [-Ts <stamp>] [-Force]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-space-route/scripts/space-route.sh \
  --space lotus --op + --target foo,bar [--section refs] [--root <brain>] [--ts <stamp>] [--force]
```

## inputs

| param | flag (pwsh / posix) | required | meaning |
|---|---|---|---|
| Space | `-Space` / `--space` | yes | space short-name; resolves to `spaces/sp/<name>.sp.md` |
| Op | `-Op` / `--op` | yes | `+` to add the ref + set the backref, `-` to remove both |
| Target | `-Target` / `--target` | yes | one or more comma-separated targets — bare concept/inter names or store-relative paths (`store/k/wiki/what/foo.md`) |
| Section | `-Section` / `--section` | no | group label for the ref (default `refs`) |
| Root | `-Root` / `--root` | no | brain root holding `store/` + `spaces/`; else env / cwd-ancestor walk |
| Ts | `-Ts` / `--ts` | no | timestamp override for `time-modified` bumps (else now) |
| Force | `-Force` / `--force` | no | proceed past not-found targets instead of BLOCKED |

A target is resolved by stripping the leading `F/U/A`-free bare stem and searching `store/k/wiki/**`
and `store/i/**` for `<stem>.md`, or by accepting a literal `store/`-relative path. Removal tolerates a
missing target file (it still cleans the dangling ref out of the space).

## outputs

Returns the arca output contract (A12) — a fenced ```contract``` block after a human-readable diff
of the space change and a per-target backref diff:

```contract
Run mode: single
Spaces touched: lotus
Target: foo, bar
Files touched: /spaces/sp/lotus.sp.md, /store/k/wiki/what/foo.md, ...
Skill chain: arca-space-route -> arca-regen -> arca-lint
Next safe action: arca-regen to normalize rollup; arca-lint to verify bidirectional (A3)
```

## stop rules

Printed as a `BLOCKED <reason>` (or `HUMAN_DECISION_REQUIRED`) line **before** the contract block:

- **space not found** — `spaces/sp/<name>.sp.md` is absent → `BLOCKED space '<name>' not found at <path>`; exit 2.
- **target not found on `-Op +`** — no concept/inter resolves for a target → `BLOCKED target '<t>' not found`
  (collected across all targets); exit 2 unless `-Force`. Land the raw via the `ingest` skill or create the
  concept with `arca-wiki-new` first.
- **A4 non-ref prose** — if the space body carries prose / inline definitions outside the GENERATED refs
  block it violates the refs-only manifest rule; report A4 and suggest `arca-lint`.
- **A3 one-way drift** — `-Op +` on a target already listed but missing its `space:` backref (or the reverse):
  re-routing with `-Op +` re-asserts both halves; if the mismatch looks intentional, surface
  `HUMAN_DECISION_REQUIRED` instead of silently overwriting.

## composes

- **after:** `arca-init` (loads A1–A12 + contract), `arca-route` (orient first).
- **triggers on success:** `arca-regen` (normalize the space's GENERATED ref rollup, A8/A10),
  then `arca-lint` (verify bidirectional routing, A3). Skill chain:
  `arca-space-route -> arca-regen -> arca-lint`.
- delegated to by `arca-space-new` (seeding `-Refs`) and the `*-new` skills (joining a `-Space`).

## refs

- [`references/space-route-protocol.md`](references/space-route-protocol.md) — A3 bidirectional discipline,
  the GENERATED refs block, `space:` backref mechanics, `-Op +/-` semantics.
- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-space-route entry),
  `.../invariants.md` (A3, A4), `.../layout.md`.
