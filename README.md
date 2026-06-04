# arca-skills

`arca-skills` is a built, working family of Claude Code skills that **automate the brain
knowledge model** — the durable knowledge half of the brain store: `store/` (raw `r/`,
triaged interface `i/`, curated knowledge `k/`) and `spaces/` (refs-only grouping
containers). It is the sibling of the `ratmac-skills` family, which automates the
`scheduler/` task tracker. The partition is clean and load-bearing: **arca touches
`store/` + `spaces/` ONLY (A1); ratmac touches `scheduler/` ONLY.** arca was born because
hand-editing the knowledge model kept breaking the **A2 identity rule** (a space silently
stealing the bare concept name from `[[foo]]`), and no existing family could fix it —
ratmac is forbidden from `store/`/`spaces/` by its own boundary. arca is the family that
owns, enforces, and self-heals the knowledge invariants.

## skills

The family has 9 skills. Load `arca-init` first; orient with `arca-route`; let `arca-auto`
drive the loop when you do not want to pick the write-skill by hand.

| skill | role | writes? |
|---|---|---|
| `arca-init` | Stateless loader — prints the locked A1-A12 invariants + the uniform output contract. Composed-on by every other arca skill. | no (pure reference) |
| `arca-route` | Read-only discovery — lists spaces (the index), surfaces recent `k/wiki` + `i/` writes by mtime, suggests the next-action mode. | no |
| `arca-space-new` | Scaffolds `spaces/sp/<name>.sp.md` as a refs-only container-idx (A4) with `-sp`/`.sp` aliases only — never the bare name (A2). | yes (new space) |
| `arca-wiki-new` | Scaffolds `store/k/wiki/<type>/<name>.md` (one of 7 types) with `wiki-<type>` fileClass and `aliases: [<name>]` so the concept owns its bare name (A2). | yes (new concept) |
| `arca-inter-new` | Scaffolds `store/i/<bucket>/<name>.md` as a 1:1 mirror of a landed raw (A6) with `inter-<kind>` fileClass. Owns generic buckets only (AQ7). | yes (new inter) |
| `arca-space-route` | Adds/removes a concept or inter as a space member, maintaining BOTH the space's refs block AND the matching `space:` backref (A3). | yes (routing) |
| `arca-regen` | Rebuilds each space's `<!-- GENERATED -->` ref rollup from the live `space:` backrefs (A8). Byte-stable on stable input (A10) — doubles as a drift check. | yes (generated regions only) |
| `arca-lint` | Read-only audit (A9) — reports A2/A3/A4/A5/A6 violations and dangling links. Exits 1 on error-severity, so it can gate a commit. | no (strictly read-only) |
| `arca-auto` | Single entry point — runs INIT→CLASSIFY→EVIDENCE→ROUTE→EXECUTE→VERIFY→REPORT, auto-runs only safe read/regen/lint branches, STOPS with `HUMAN_DECISION_REQUIRED` before any create. | delegates only |

## install

Skills are installed by symlinking each `arca-*` skill directory into `~/.claude/skills`
so edits to this repo update the live skill in place (live update / self-evolution).

```pwsh
pwsh -File install.ps1 [-Mode develop|debug] [-Force]
```

- **`-Mode develop`** (default) — per-skill **directory** symlink (whole-skill swap). Falls
  back to a junction if symlink creation is denied. Best for normal use and for letting the
  family evolve itself.
- **`-Mode debug`** — per-**file** symlink (the skill dir is mirrored, each file linked).
  Best for hot single-file edits where you want the dir to be real but files to track source.
- **`-Force`** — relink even if a target already exists (relinks stale links; refuses to
  destroy a *real* dir without `-Force`).

Symlink creation needs Windows developer mode or an elevated shell on first run.

```pwsh
# remove the links (source repo untouched):
pwsh -File uninstall.ps1 [-Force]

# end-to-end smoke test on a throwaway store+spaces tree (PASSES):
pwsh -File scripts/smoke-test.ps1
```

The smoke test exercises space-new → wiki-new (auto-route into space) → inter-new → regen
idempotence → AQ7 refusal → strict lint, asserting A2/A3/A5/A6/A10 and the AQ7 seam.

## invariants (A1-A12)

The skills exist to enforce these. Full text: `skills/arca-init/references/invariants.md`.

- **A1 — store+spaces boundary.** arca mutates only `store/` + `spaces/`. No `scheduler/`, no code, no external systems.
- **A2 — concept owns its name; space does not.** A wiki/inter aliases the bare name; a space takes `-sp`/`.sp` and NEVER the bare name. *(The defect that birthed the family.)*
- **A3 — bidirectional routing or it's drift.** A space ref must have a matching `space:` backref on the target; a one-way link is a lint error.
- **A4 — space entry = refs-only manifest.** Body is wikilink refs only — no prose, no inline defs. fileClass `container-idx`.
- **A5 — fileClass matches directory.** `k/wiki/<type>/` ⇒ `wiki-<type>`; `i/<ext>/` ⇒ `inter-*`; `sp/` ⇒ `container-idx`. Disk layout is authoritative.
- **A6 — inter mirrors raw 1:1.** `i/<ext>/<name>.md` corresponds to `r/<ext>/<name>.<ext>`; multi-inter only via explicit flavor suffix.
- **A7 — no topical subdirs in r/.** Raw is bucketed by file type only; topical grouping lives in a space.
- **A8 — generated regions only.** arca-regen overwrites only `<!-- GENERATED -->` … `<!-- /GENERATED -->` regions; hand-authored content is never touched.
- **A9 — lint never writes.** arca-lint is strictly read-only, even with `-Strict`.
- **A10 — idempotent regen.** arca-regen is byte-stable on stable input, so it doubles as a drift detector.
- **A11 — pwsh primary, POSIX shadow.** Every script ships `<verb>.ps1` (canonical) + `<verb>.sh` (shadow). Windows is priority.
- **A12 — uniform output contract.** Every arca skill returns the shared `contract` block from arca-init — no ad-hoc formats.

## the AQ7 ingest seam

`arca-inter-new` owns **generic knowledge inters only**: `doc, paper, book, media, repo,
api, course`. It **REFUSES** the ingest-owned buckets `exchg, account, secret, task, people`
with `BLOCKED ... owned by the ingest skill`. Those records land via the separate `ingest`
skill (the exchange / people / secret / task pipeline), and arca-inter-new also refuses to
run until the raw is already present in `r/`. This keeps the knowledge-capture family and
the exchange-capture pipeline from clobbering each other's buckets.

## spec

Source spec for the family: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/` — see
`invariants.md`, `skill-contracts.md`, `layout.md`, and `orchestration.md`.
