# arca-wiki-new protocol — the 7 wiki types

A concept note lives at `store/k/wiki/<type>/<name>.md`. There are exactly 7 types. Each maps to a
directory under `store/k/wiki/`, a `fileClass` of `wiki-<type>` (A5 — fileClass matches dir), a `tags:`
entry `wiki/<type>`, a sticker (Obsidian Iconize), and a single body header. The `aliases:` list contains
ONLY the bare `<name>` — the concept owns its name (A2); a space grouping it takes `-sp`, never bare.

## type table

| -Type | dir `store/k/wiki/<type>/` | fileClass | tag | body header | sticker / color | use for |
|---|---|---|---|---|---|---|
| `what` | `what/` | `wiki-what` | `wiki/what` | `# def` | `LiHelpCircle` / green | a definition — what a thing *is*. |
| `how` | `how/` | `wiki-how` | `wiki/how` | `# flow` | `LiCog` / violet | a process / procedure / mechanism — how it *works*. |
| `synth` | `synth/` | `wiki-synth` | `wiki/synth` | `# principle` | `LiNetwork` / violet | a synthesis tying several concepts into a principle. |
| `why` | `why/` | `wiki-why` | `wiki/why` | `# why` | `LiTarget` / green | rationale / motivation — why it exists or matters. |
| `comp` | `comp/` | `wiki-comp` | `wiki/comp` | `# compare` | `LiScale` / green | a comparison between alternatives / approaches. |
| `prob` | `prob/` | `wiki-prob` | `wiki/prob` | `# problem` | `LiAlertTriangle` / violet | a problem statement / open issue / failure mode. |
| `instance` | `instance/` | `wiki-instance` | `wiki/instance` | `# instance` | `LiPuzzle` / lightblue | a concrete instance/example of a pattern. |

Every type also gets a trailing `# related` section for hand-authored links to neighbouring concepts.

## body header per type

The seed `-Title` (or `TODO: define <name>` when omitted) is written on the line after the header:

- `what` → `# def`
- `how` → `# flow`
- `synth` → `# principle`
- `why` → `# why`
- `comp` → `# compare`
- `prob` → `# problem`
- `instance` → `# instance`

## frontmatter (shared)

All 7 templates share this frontmatter shape (expanded from `{{ID}} {{NAME}} {{STAMP}} {{SPACE}} {{TITLE}}`):

```yaml
---
fileClass: wiki-<type>
id: "<14-digit id>"
aliases:
  - <name>            # bare name only — A2
tags:
  - wiki/<type>
sticker: <Li...>
sticker-color: <color>
time-created: <stamp>
time-modified: <stamp>
space: [<space>]      # empty [] unless -Space routed it
solver:
instantiated-from:
synthesized-from:
steps:
link:
rel:
---
```

`instance` carries two extra fields ahead of `solver:` — `instance-origin:` and `difficulty:`.

The `space:` field is the target side of the bidirectional routing contract (A3): when the concept is
routed into a space it lists that space here, and the space's GENERATED ref rollup lists the concept back.
`arca-regen` rebuilds the rollup from these `space:` backrefs; `arca-lint` flags any one-way drift.

## per-type template files

Templates live under `skills/arca-wiki-new/templates/` and are selected by `<type>.md.tpl`:

```
templates/what.md.tpl       # def
templates/how.md.tpl        # flow
templates/synth.md.tpl      # principle
templates/why.md.tpl        # why
templates/comp.md.tpl       # compare
templates/prob.md.tpl       # problem
templates/instance.md.tpl   # instance  (+ instance-origin, difficulty)
```

Both `wiki-new.ps1` and `wiki-new.sh` resolve the template by type and expand `{{...}}` placeholders.
Do not hand-edit the template directory names — they are load-bearing for A5 (fileClass matches dir).

## stop rules (recap)

- **bad `-Type`** → `BLOCKED invalid -Type` (only the 7 above are valid).
- **dir absent** → `BLOCKED target dir absent ... (layout drift, A5)`; run `arca-init` to lay it down.
- **A2 collision** → `BLOCKED A2 identity: space <file> aliases bare '<name>'`; the space must use `-sp`.
- **exists w/o -Force** → `BLOCKED wiki '<name>' already exists`.

## related

- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` — the arca-wiki-new contract.
- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/invariants.md` — A1-A12 (esp. A2, A3, A5).
- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/layout.md` — the store/spaces tree.
