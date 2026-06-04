---
name: arca-wiki-new
description: >-
  Use when capturing a NEW concept into the brain knowledge model — trigger phrases:
  "make a what wiki for X", "create a how/synth/why/comp/prob/instance wiki", "scaffold a concept note",
  "new wiki page", "stub a definition for X", or "capture this idea as a concept". Scaffolds
  store/k/wiki/<type>/<name>.md with the right fileClass wiki-<type>, an id, tags, sticker, and
  aliases: [<name>] so the concept owns its bare name (A2). Picks one of 7 types
  (what/how/synth/why/comp/prob/instance), each with its own body header (# def, # flow, # principle,
  # why, # compare, # problem, # instance). If you pass -Space it routes the concept into that space and
  sets the bidirectional space: backref (A3). Use after $arca-init and $arca-route; on -Space it calls
  $arca-space-route, which chains $arca-regen + $arca-lint on success.
---

# arca-wiki-new

Scaffold a new concept note in the store: `store/k/wiki/<type>/<name>.md`. The concept owns the bare
name (A2) via `aliases: [<name>]`; the file's `fileClass` is `wiki-<type>` matching its directory (A5).
Optionally route it straight into a space with a bidirectional backref (A3).

## when to use

- "make a **what** wiki for `commodity-decay`" — a definition / what-is note.
- "create a **how** wiki for `posture-graph-traversal`" — a process / flow note.
- "stub a **synth** for `agent-autonomy`" — a synthesis tying concepts together.
- "new **why** wiki" — rationale / motivation. "**comp** wiki" — a comparison. "**prob** wiki" — a problem
  statement. "**instance** wiki" — a concrete instance/example of a pattern.
- Right after `arca-route` told you the next-action mode is `new-concept`.
- You have a concept name and want a correctly-classed, alias-clean stub you can fill in later.

Do NOT use for: raw-source digests (use `arca-inter-new`), grouping containers (use `arca-space-new`),
or anything outside `store/` + `spaces/` (A1).

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-wiki-new/scripts/wiki-new.ps1 `
  -Name <kebab-name> -Type what|how|synth|why|comp|prob|instance `
  [-Title "<one-line def>"] [-Space <space-name>] [-Root <brain>] [-Ts <stamp>] [-Force]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-wiki-new/scripts/wiki-new.sh \
  --name <kebab-name> --type what|how|synth|why|comp|prob|instance \
  [--title "<one-line def>"] [--space <space-name>] [--root <brain>] [--ts <stamp>] [--force]
```

## inputs

| param | pwsh / posix | required | meaning |
|---|---|---|---|
| Name | `-Name` / `--name` | yes | bare kebab concept name; becomes the filename and the sole alias (A2). |
| Type | `-Type` / `--type` | yes | one of `what how synth why comp prob instance`. Selects directory, fileClass, sticker, and body header. |
| Title | `-Title` / `--title` | no | one-line seed under the body header. Defaults to `TODO: define <name>`. |
| Space | `-Space` / `--space` | no | space to route the concept into; sets `space:` on the wiki and the ref on the space (A3). |
| Root | `-Root` / `--root` | no | brain root containing `store/` + `spaces/`. Else resolved via env or cwd ancestor walk. |
| Ts | `-Ts` / `--ts` | no | timestamp override for `time-created` / `time-modified` / `id` (deterministic runs). |
| Force | `-Force` / `--force` | no | overwrite an existing wiki at the target path. |

## outputs

Prints `created: <path>  (fileClass wiki-<type>, alias '<name>')`, then the uniform arca output contract
(A12) — a fenced `contract` block:

```contract
Run mode: single
Spaces touched: <space or —>
Target: <name>
Skill chain: arca-wiki-new[ -> arca-space-route]
Files touched: store/k/wiki/<type>/<name>.md
Next safe action: author # def/# flow body; arca-lint
```

When `-Space` is given the route chains `arca-space-route -> arca-regen -> arca-lint`, so the space's
GENERATED rollup and the bidirectional backref are normalized as a side effect.

## stop rules

Before writing anything, the skill prints a `BLOCKED` line + a contract with `Blocked items`, then exits 2:

- **bad `-Type`** — type not in the 7 valid set → `BLOCKED invalid -Type '<t>' ...`.
- **target dir absent (A5)** — `store/k/wiki/<type>/` missing → `BLOCKED target dir absent: <dir> (layout drift, A5)`. Run `arca-init` to lay down the layout.
- **identity collision (A2)** — a space's `*.sp.md` already aliases the bare `<name>` → `BLOCKED A2 identity: space <file> aliases bare '<name>'`. The space must take `-sp`, not the bare stem.
- **already exists** — file present without `-Force` → `BLOCKED wiki '<name>' already exists ...`.

This skill does not emit `HUMAN_DECISION_REQUIRED`; ambiguous classification (which type) is the caller's
call before invoking.

## composes

- **after:** `arca-init` (loads A1-A12 + contract), `arca-route` (tells you `new-concept` is the next mode).
- **triggers (only with -Space):** `arca-space-route`, which auto-chains `arca-regen` then `arca-lint`.
- **verify:** run `arca-lint` after to confirm fileClass↔dir (A5), alias identity (A2), and bidirectional
  routing (A3) are clean.

## refs

- `references/wiki-new-protocol.md` — the 7 wiki types, their body headers, sticker palette, frontmatter
  fields, and per-type template files under `templates/`.
- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — `skill-contracts.md` (arca-wiki-new contract),
  `invariants.md` (A1-A12), `layout.md` (store/spaces tree).
