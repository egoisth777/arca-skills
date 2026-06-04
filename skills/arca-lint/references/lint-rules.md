# arca-lint rules

Read-only (A9) defect catalogue. `arca-lint` walks `store/k/wiki/**`, `store/i/**`, and
`spaces/sp/*.sp.md` and emits one table row per violation:

```
| severity | rule | path | message | fix-hint |
```

Severity drives the exit code: **any `error` row → exit 1** (commit-gate fail, AQ9/a); a tree
with only `warn` rows still exits 0. A clean tree prints a single `pass` row.

Scope the run with `-Rules A2,A5` (pwsh) / `--rules A2,A5` (posix) to a comma-separated subset of
`A2,A3,A4,A5,A6,dangling`. No `-Rules` means all rules.

## rule-by-rule

| rule | what it checks | applies to | severity | fix-hint |
|---|---|---|---|---|
| **A2** (space alias) | a space file aliases a **bare** stem (alias not ending `-sp`/`.sp`) — the bare name belongs to the concept, not the container | `spaces/sp/*.sp.md` | **error** | rename alias to `<name>-sp` |
| **A2** (concept alias) | a concept wiki is **missing** its own bare alias (`aliases:` should contain the file stem so `[[name]]` resolves to the concept) | `store/k/wiki/<type>/*.md` | **warn** | add `aliases: [<stem>]` |
| **A3** (backref drift) | a target carries `space: <sp>` but `<sp>.sp.md` has **no matching ref** to it — one-way drift; a space link must be bidirectional | `store/k/wiki/**`, `store/i/**` | **error** | run `arca-space-route -Op +` or `arca-regen` |
| **A3** (missing space) | a target carries `space: <sp>` but `<sp>.sp.md` **does not exist** | `store/k/wiki/**`, `store/i/**` | **error** | create the space via `arca-space-new`, or fix the backref |
| **A4** (refs-only) | a space body contains **prose** (a non-blank line outside frontmatter & the `GENERATED` region that is not a heading, `- ` list item, or HTML comment) | `spaces/sp/*.sp.md` | **warn** | move prose to a concept wiki; keep the space refs-only |
| **A5** (space fileClass) | a space file's `fileClass` is **not** `container-idx` | `spaces/sp/*.sp.md` | **error** | set `fileClass: container-idx` |
| **A5** (wiki fileClass) | a wiki's `fileClass` does not match its dir — `store/k/wiki/<type>/` ⇒ `wiki-<type>` | `store/k/wiki/<type>/*.md` | **warn** | set `fileClass: wiki-<type>` or move the file |
| **A5** (inter fileClass) | an inter's `fileClass` is not `inter-*` while it sits under `store/i/<bucket>/` | `store/i/<bucket>/*.md` | **warn** | fix `fileClass` to `inter-<kind>` |
| **A6** (inter↔raw mirror) | an inter has **no raw** under `store/r/<bucket>/<stem>.*` (stem = inter name minus any `.flavor` suffix) — inters mirror a raw 1:1 | `store/i/<bucket>/*.md` | **warn** | land the raw via the ingest skill, or fix the mirror path |
| **dangling** | a `[[/store/...]]` or `[[/spaces/...]]` rooted wikilink whose target file does not exist on disk | `store/k/wiki/**`, `store/i/**` | **warn** | fix the path or create the target |

Notes on dangling-link scope: only **absolute, store/spaces-rooted** targets (`[[/...]]`) are
resolved against disk. Bare `[[concept]]` aliases and external links are left to the human — the
linter does not have a resolver index in v1 (AQ5/a: the filesystem is the index).

## severity rationale

- **error** = a structural identity / routing break that corrupts navigation: a space stealing a
  bare name (A2), a one-way or orphaned space backref (A3), a space that is not a `container-idx`
  (A5). These fail the gate.
- **warn** = a hygiene drift that is recoverable and non-corrupting: missing concept self-alias,
  prose creeping into a space body (A4), a wiki/inter `fileClass` mismatch (A5), a missing raw
  mirror (A6), a dangling absolute link. These report but do not fail the gate.

## lenient default vs -Strict (RQ7/a, AQ9/a)

- **Lenient (default, RQ7/a)** — runs the rule table above only. This is the everyday / pre-commit
  posture: catch the identity + routing defects (A2/A3) that motivated the slice, tolerate the
  in-progress hygiene warnings. The contract reports `Residual risk: lenient (RQ7/a); pass -Strict
  for audit`.
- **`-Strict` (audit)** — adds a spec-compliance layout audit: cross-check the disk tree against
  `buf/sparks/pdrft-brain-v3/s-arca-skills/layout.md` and flag drift (unexpected dirs, topical
  subdirs in `r/` violating A7, buckets with no counterpart). Still **read-only** — `-Strict`
  audits, it never auto-fixes (A9). The contract reports `Residual risk: strict audit run`.
- **Gate-capable (AQ9/a)** — because the process exits 1 on any error-severity row, `lint.ps1` /
  `lint.sh` can be wired into a pre-commit hook to block commits that introduce identity or
  routing breaks.

## what lint does NOT do

- It **never writes** (A9) — no auto-fix, no backref repair, no rollup rebuild. Those are
  `arca-space-route` (set/clear a backref) and `arca-regen` (rebuild a `GENERATED` rollup).
- It does not stop on defects — every defect is a table row, not a halt. The only hard stop is the
  upstream root-resolution `BLOCKED` (no `store/` + `spaces/` resolvable).

## refs

- Spec invariants: `buf/sparks/pdrft-brain-v3/s-arca-skills/invariants.md` (A1-A12)
- Skill contract: `buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-lint entry)
- Open questions: `buf/sparks/pdrft-brain-v3/s-arca-skills/open-questions.md` (RQ7/a lenient
  default, AQ9/a gate decision)
- Disk layout audited by `-Strict`: `buf/sparks/pdrft-brain-v3/s-arca-skills/layout.md`
