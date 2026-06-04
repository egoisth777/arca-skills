# arca-inter-new protocol

How arca-inter-new scaffolds an interface digest that mirrors a raw artifact 1:1, what it owns, and what it refuses. Authoritative behavior lives in `scripts/inter-new.ps1` (pwsh primary, A11); `scripts/inter-new.sh` is the POSIX shadow.

## what an inter is

An **inter** (interface) is the structured, navigable digest of a raw blob. The store splits three concerns:

- `store/r/<bucket>/<name>.<ext>` — the **raw** artifact, immutable, bucketed by file type only (A7: no topical subdirs in `r/`).
- `store/i/<bucket>/<name>.md` — the **inter**, the digest + metadata that the knowledge graph navigates.
- `spaces/sp/<space>.sp.md` — topical grouping lives here, never in `r/` (A7).

arca-inter-new creates the middle layer. It does not create the raw (that is the `ingest` skill's job) and it does not create the space.

## A6 — inter mirrors raw 1:1

The inter path mirrors the raw path exactly:

```
store/r/<bucket>/<stem>.<ext>   ->   store/i/<bucket>/<stem>.md
```

- The **bucket** is the first path segment under `r/` — the file-type grouping (I5). It is preserved verbatim into `i/`.
- The inter **name** is the raw **stem** (filename minus extension). `r/doc/foo.pdf` -> inter name `foo` -> `store/i/doc/foo.md`.
- `-Raw` is tolerant of how you spell the path: `r/doc/foo.pdf`, `doc/foo.pdf`, and `store/r/doc/foo.pdf` all normalize to bucket `doc`, stem `foo`.
- The written inter carries `raw-link: "r/<bucket>/<stem>.<ext>"` and a `# source` section naming the raw, so the mirror is traceable in both directions.

### multi-inter per raw (F1/b) — the only fan-out

One raw may have more than one digest only via an explicit `-Flavor` suffix:

```
store/r/paper/transformer.pdf  --flavor skim   ->  store/i/paper/transformer.skim.md
store/r/paper/transformer.pdf  --flavor deep   ->  store/i/paper/transformer.deep.md
```

Without `-Flavor` there is exactly one inter per raw. This keeps the 1:1 default intact and makes fan-out deliberate.

## AQ7 — the ownership seam (what arca owns vs what ingest owns)

`store/i/` is shared between two skill families, split by **bucket**:

| owner | buckets | inter kinds |
|---|---|---|
| **arca-inter-new** (this skill) | doc, paper, book, media, img, video, repo, api, course, and any other generic bucket | inter-doc, inter-paper, inter-book, inter-media, inter-repo, inter-api, inter-course |
| **ingest skill** | exchg, account, secret, task, people | exchange/account/secret/task/people inters |

arca-inter-new owns **generic knowledge inters only**. If the bucket is `exchg`, `account`, `secret`, `task`, or `people`, it REFUSES and points you at the ingest skill:

```
BLOCKED '<bucket>' inters are owned by the ingest skill (AQ7). Use the ingest skill, not arca-inter-new.
```

This seam is intentional and load-bearing: the `ingest` skill already runs a capture-triage-route-promote pipeline for exchanges (Slack, meetings, PR comments) and lands those into `store/i/exchg` plus scheduler/ks/memory. arca must not collide with it.

## bucket -> inter-kind map

```
doc                -> inter-doc      sticker LiFileText
paper              -> inter-paper    sticker LiFileText
book               -> inter-book     sticker LiBook
media | img | video-> inter-media    sticker LiFileVideo
repo               -> inter-repo     sticker LiGitBranch
api                -> inter-api      sticker LiPlug
course             -> inter-course   sticker LiGraduationCap
(any other bucket) -> inter-doc      sticker LiFileText   (generic digest fallback)
```

`fileClass: inter-<kind>` always matches the directory `store/i/<bucket>/` per A5. `img` and `video` buckets both collapse to the `media` kind.

## AQ6/c — requires the raw to be present; chains FROM ingest

arca-inter-new **consumes** raws, it does not land them. The raw must already exist at `store/r/<bucket>/<stem>.<ext>` before this skill runs. If it is missing:

```
BLOCKED raw missing at store/r/<rawRel> — land it via the ingest skill first (AQ6/c)
```

The intended chain is: **ingest skill lands the raw -> arca-inter-new digests it -> (optional) arca-space-route groups it**. The `ingest` skill owns raw landing; arca-inter-new is downstream of it. `-Force` bypasses the raw-presence check for edge cases (e.g. scaffolding an inter ahead of a raw you are about to drop), but the default is strict.

## stop rules (BLOCKED, exit 2)

Each prints a `BLOCKED` line then the contract block, and writes nothing:

1. **ingest-owned bucket** — bucket in `{exchg, account, secret, task, people}`. Not bypassable by `-Force`; the seam is hard.
2. **raw missing** — no file at `store/r/<bucket>/<stem>.<ext>`. Bypassable with `-Force`.
3. **inter exists** — `store/i/<bucket>/<stem>[.<flavor>].md` already present. Bypassable with `-Force`, or sidestep with a distinct `-Flavor`.

## written file shape

From `templates/inter.md.tpl`:

```yaml
---
fileClass: inter-<kind>
id: "<14-digit timestamp>"
aliases:
  - <name>
tags:
  - inter/<kind>
sticker: <sticker>
sticker-color: blue
time-created: <stamp>
time-modified: <stamp>
space: [<space-or-empty>]
raw-link: "r/<bucket>/<stem>.<ext>"
---

# digest

<title or "TODO: digest of <stem>">

# source

raw: `r/<bucket>/<stem>.<ext>`
```

The body is intentionally a stub — author the digest under `# digest`, then run arca-lint.

## space routing (optional, A3)

With `-Space <name>`, after writing the inter the skill delegates to `arca-space-route -Op + -Target <interName>`, which:

- adds the ref into the space's `<!-- GENERATED: arca refs -->` block, and
- sets the bidirectional `space:` backref on the inter (A3 — a one-way link is drift).

That delegation also chains arca-regen + arca-lint. Without `-Space`, the inter is created with whatever `space:` you passed (empty by default) and no routing happens — run arca-space-route later.

## determinism + parity

- `-Ts` overrides the stamp/id for byte-stable runs (mirrors the regen drift-detector philosophy, A10).
- pwsh is primary (A11). The `.sh` shadow is a faithful best-effort port: same flags (long-form `--raw`, `--flavor`, `--title`, `--space`, `--root`, `--ts`, `--force`), same bucket map, same three stop rules, same contract. It sources the shared `scripts/_common.sh` engine.

## refs

- Spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-inter-new contract), `invariants.md` (A1-A12, esp. A5/A6/A7), `open-questions.md` (AQ6 raw-required, AQ7 ownership seam), `model.md`, `layout.md`.
- Sibling skills: `arca-space-route` (routing + backref engine this skill delegates to), the `ingest` skill (upstream raw lander for the exchange buckets).
