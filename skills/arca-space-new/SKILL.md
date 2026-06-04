---
name: arca-space-new
description: >-
  Use when you need a NEW grouping container in the brain — trigger phrases:
  "make a space for X", "create a space", "new space", "I need a container/index
  for these concepts", "group these wikis under one space". Scaffolds
  spaces/sp/<name>.sp.md as a container-idx, refs-only manifest (A4) with aliases
  <name>-sp + <name>.sp ONLY — never the bare <name>, which is reserved for the
  concept (A2) — and a space: [<name>] self-field. Optionally seeds initial -Refs
  by delegating to arca-space-route (which sets the bidirectional backref, A3).
  Use after $arca-init and $arca-route. Calls $arca-space-route per -Ref and
  $arca-lint on success.
---

# arca-space-new

Scaffold a new space container at `spaces/sp/<name>.sp.md`. A space is a
**refs-only manifest** (A4): its body holds nothing but a `<!-- GENERATED: arca refs -->`
block of wikilinks to the concepts/inters it groups. It owns the `-sp` / `.sp`
aliases and **must never** claim the bare `<name>` — that name belongs to the
concept it groups (A2).

## when to use

- "make a space for X" / "create a space called X" / "new space X"
- you have (or are about to write) several wikis/inters that share a theme and
  want one container to route them into
- you are bootstrapping a project/topic grouping and want the `-sp` container in
  place before routing concepts via `arca-space-route`

Do **not** use this to create a concept (that is `arca-wiki-new`) or to link an
existing concept into an existing space (that is `arca-space-route`).

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-space-new/scripts/space-new.ps1 -Name <kebab> -Description <text> [-Refs a,b] [-Root <brain>] [-Ts <stamp>] [-Force]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-space-new/scripts/space-new.sh --name <kebab> --description <text> [--refs a,b] [--root <brain>] [--ts <stamp>] [--force]
```

## inputs

| param | pwsh | posix | required | meaning |
|---|---|---|---|---|
| name | `-Name` | `--name` | yes | kebab stem; becomes `<name>.sp.md`, aliases `<name>-sp` / `<name>.sp`, self `space: [<name>]` |
| description | `-Description` | `--description` | yes | one-line summary, written into the body as an HTML comment under the `# <name>` heading |
| refs | `-Refs` | `--refs` | no | comma-separated concept/inter bare names (or store-rel paths) to seed; each delegated to `arca-space-route -Op +` |
| root | `-Root` | `--root` | no | brain root containing `store/` + `spaces/`; else env `ARCA_STORE_ROOT`/`ARCA_SPACES_ROOT`/`ARCA_BRAIN_ROOT`, else cwd ancestor walk |
| ts | `-Ts` | `--ts` | no | timestamp override for `id` + `time-created`/`time-modified` (test/idempotency) |
| force | `-Force` | `--force` | no | overwrite an existing `<name>.sp.md` |

## outputs

Prints the created file path, the alias set, and the **arca output contract** (A12):

```contract
Run mode: single
Spaces touched: <name>
Target: <name>
Files touched: <abs path to spaces/sp/<name>.sp.md>
Skill chain: arca-space-new[ -> arca-space-route]
Next safe action: route concepts in via arca-space-route; then arca-lint
```

## stop rules

Before emitting the success contract, the skill prints `BLOCKED` and exits non-zero when:

- **space file exists** — `spaces/sp/<name>.sp.md` already present and `-Force`/`--force` not given.
  `BLOCKED space '<name>' already exists at <path> (use -Force)`
- **A2 identity collision** — some existing `spaces/sp/*.sp.md` already aliases the
  bare `<name>`. A space may never own the bare name; this is the exact defect the
  slice prevents. `BLOCKED A2 identity: a space already aliases bare '<name>'`

This skill does not emit `HUMAN_DECISION_REQUIRED`; ambiguous-intent gating lives in `arca-auto`.

## composes

- **after**: `arca-init` (loads invariants + contract), `arca-route` (tells you a new space is the suggested next action)
- **triggers**: per `-Ref`, `arca-space-route -Op +` (which maintains the bidirectional `space:` backref on each target, A3, and auto-chains `arca-regen`); `arca-lint` on success to verify identity + bidirectional routing

## refs

- [[references/space-new-protocol]] — the A2 identity rule in full, the `space.sp.md.tpl` template, and how `-Refs` seeds via `arca-space-route`
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — `invariants.md` (A2/A3/A4), `skill-contracts.md` (arca-space-new entry), `layout.md`, `model.md`
