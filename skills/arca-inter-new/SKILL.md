---
name: arca-inter-new
description: Use when a raw knowledge blob has already landed in store/r/<bucket>/ and now needs its interface digest — trigger phrases: "make an inter for this doc/paper/repo", "digest this raw", "scaffold the inter for store/r/...", "create the interface note for that PDF/book/api/course/media", "mirror this raw into store/i". Scaffolds store/i/<bucket>/<name>[.<flavor>].md as a 1:1 path-mirror of the raw (A6) with the right fileClass inter-<kind> (doc/paper/book/media/repo/api/course), id, sticker, and a raw-link back to the source. It OWNS generic knowledge inters only and REFUSES the ingest-owned buckets exchg/account/secret/task/people with "BLOCKED ... owned by the ingest skill" (AQ7), and it REFUSES to run until the raw is present (land it via the ingest skill first, AQ6/c). Pass -Space to route the inter into a space and set the bidirectional space: backref (A3). Use after $arca-init and $arca-route; consumes the $ingest skill's raw output. On -Space it calls $arca-space-route, which chains $arca-regen + $arca-lint on success.
---

# arca-inter-new

Scaffold `store/i/<bucket>/<name>[.<flavor>].md` mirroring a raw under `store/r/<bucket>/` exactly 1:1 (A6), with `fileClass: inter-<kind>`. Owns the generic knowledge inter kinds only; the ingest skill owns exchange/account/secret/task/people inters (AQ7).

## when to use

- A raw artifact already sits at `store/r/<bucket>/<name>.<ext>` (landed by the `ingest` skill) and you need its digest note.
- "make an inter for this paper", "digest this repo dump", "scaffold the interface for that doc".
- You want multiple digests of one raw — pass `-Flavor` to suffix the inter name (`<stem>.<flavor>`), per F1/b.
- You want the inter immediately grouped — pass `-Space` to route it (sets the A3 backref via arca-space-route).

Do NOT use for exchange/account/secret/task/people inters — those buckets belong to the `ingest` skill (AQ7). Do NOT use to land the raw itself; arca-inter-new consumes raws, it does not create them (AQ6/c).

## invocation

pwsh (primary, A11):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-inter-new/scripts/inter-new.ps1 -Raw r/doc/foo.pdf [-Flavor brief] [-Title "..."] [-Space my-space] [-Root <brain>] [-Ts <stamp>] [-Force]
```

posix (shadow):

```
bash E:/packs/skills/arca-skills/skills/arca-inter-new/scripts/inter-new.sh --raw r/doc/foo.pdf [--flavor brief] [--title "..."] [--space my-space] [--root <brain>] [--ts <stamp>] [--force]
```

`-Raw` accepts any of `r/doc/foo.pdf`, `doc/foo.pdf`, or `store/r/doc/foo.pdf` — the leading `store/` and `r/` are stripped. The first path segment is the bucket.

## inputs

| param | pwsh | posix | required | meaning |
|---|---|---|---|---|
| Raw | `-Raw` | `--raw` | yes | path under `store/r/` to the raw artifact; first segment = bucket |
| Flavor | `-Flavor` | `--flavor` | no | suffix for a secondary digest of the same raw (`<stem>.<flavor>`, F1/b) |
| Title | `-Title` | `--title` | no | digest one-liner; defaults to `TODO: digest of <stem>` |
| Space | `-Space` | `--space` | no | route the new inter into this space + set A3 backref (delegates to arca-space-route) |
| Root | `-Root` | `--root` | no | brain root containing `store/` + `spaces/`; else env / cwd-walk |
| Ts | `-Ts` | `--ts` | no | timestamp override for `id` / `time-created` / `time-modified` (deterministic runs) |
| Force | `-Force` | `--force` | no | bypass raw-missing and inter-exists stops; overwrite |

bucket -> inter-kind / sticker map (knowledge inters only):

| bucket | inter-kind | sticker |
|---|---|---|
| doc | doc | LiFileText |
| paper | paper | LiFileText |
| book | book | LiBook |
| media / img / video | media | LiFileVideo |
| repo | repo | LiGitBranch |
| api | api | LiPlug |
| course | course | LiGraduationCap |
| (anything else) | doc (generic digest) | LiFileText |

## outputs

Writes `store/i/<bucket>/<name>[.<flavor>].md` from `templates/inter.md.tpl` — `fileClass: inter-<kind>`, `aliases: [<name>]`, `tags: [inter/<kind>]`, sticker, `space: [<space>]` if routed, and `raw-link: "r/<bucket>/<name>.<ext>"` pointing back to the mirrored raw (A6). Body is a `# digest` section (seeded with `-Title`) and a `# source` section naming the raw.

Returns the uniform arca output contract (A12):

```contract
Run mode: single
Spaces touched: my-space
Target: foo
Files touched: <abs>/store/i/doc/foo.md
Skill chain: arca-inter-new -> arca-space-route
Next safe action: author # digest body; arca-lint
```

## stop rules

Printed as a `BLOCKED` line followed by a contract block (`exit 2`), before any write:

- **ingest-owned bucket** — bucket is one of `exchg | account | secret | task | people`: `BLOCKED '<bucket>' inters are owned by the ingest skill (AQ7). Use the ingest skill, not arca-inter-new.`
- **raw missing** — no file at `store/r/<bucket>/<name>.<ext>` and no `-Force`: `BLOCKED raw missing at store/r/<rawRel> — land it via the ingest skill first (AQ6/c)`.
- **inter exists** — `store/i/<bucket>/<name>[.<flavor>].md` already present and no `-Force`: `BLOCKED inter already exists: <dest> (use -Force or a -Flavor)`.

This skill never emits `HUMAN_DECISION_REQUIRED` itself — ambiguous-classification decisions are made upstream by arca-auto / arca-route.

## composes

- **after**: `arca-init` (loads A1-A12 + contract), `arca-route` (orient: which raws are un-digested), and the `ingest` skill (which lands the raw this skill mirrors, AQ6/c).
- **triggers**: when `-Space` is given, delegates to `arca-space-route` to add the ref and set the bidirectional `space:` backref (A3); that in turn chains `arca-regen` (rebuild the rollup) and `arca-lint` (verify A3). Run `arca-lint` after authoring the digest body regardless.

## refs

- `references/inter-new-protocol.md` — A6 1:1 mirror rules, the AQ7 ownership seam, bucket->inter-kind map, the AQ6/c raw-required chain from the ingest skill, and stop-rule details.
- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — `skill-contracts.md` (the arca-inter-new contract), `invariants.md` (A1-A12), `open-questions.md` (AQ6/AQ7 seam), `model.md`, `layout.md`.
