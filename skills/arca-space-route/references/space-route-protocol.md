# arca-space-route protocol

How `arca-space-route` maintains a **space membership edge** — and why both halves must move together.
Source spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-space-route),
`.../invariants.md` (A3, A4).

## the edge has two halves (A3)

A "space membership" is one logical edge stored in two physical places:

1. **the ref** — a wikilink line inside the space manifest `spaces/sp/<space>.sp.md`, living in the
   GENERATED refs region:

   ```
   <!-- GENERATED: arca refs -->
   - [[/store/k/wiki/what/foo|foo]]
   <!-- /GENERATED -->
   ```

2. **the backref** — a `space:` entry in the target's frontmatter, e.g. on
   `store/k/wiki/what/foo.md`:

   ```yaml
   space: [lotus]
   ```

**A3 — bidirectional or it's drift.** A ref with no matching backref (or a backref with no ref) is a
one-way edge. `arca-lint` flags it as an A3 error. `arca-space-route` is the tool that keeps the two
halves in lockstep: every `-Op +` writes both, every `-Op -` clears both.

## `-Op +` (add)

For each target:

1. Resolve the target file (see *target resolution* below).
2. **Backref:** add `<space>` to the target's `space:` inline list if not already present
   (`arca_backref_add` / `Add-ArcaSpaceBackref`). Already-present is a no-op, not a duplicate.
3. **Ref:** insert `- [[<store-rel-link>|<stem>]]` into the space's GENERATED refs block if not already
   present. The block is created (appended) if the space has none yet, keeping the body refs-only (A4).
4. Bump the space's `time-modified`.

## `-Op -` (remove)

For each target:

1. Resolve the target (removal **tolerates a missing target file** — the ref still gets cleaned).
2. **Backref:** remove `<space>` from the target's `space:` list if present.
3. **Ref:** delete every matching ref line from the space's GENERATED refs block.
4. Bump `time-modified`.

## target resolution

A target may be given as either:

- a **bare concept/inter name** (`foo`) — the engine strips any path and `.md`, then searches
  `store/k/wiki/**` and `store/i/**` for `<stem>.md`, taking the first hit; or
- a **store-relative path** (`store/k/wiki/what/foo.md`) — accepted directly if it exists.

The ref line uses a store-relative wikilink (`/store/...` or `/spaces/...`, no `.md`) with the bare stem
as display text. Targets are comma-separated; each is processed independently.

## refs-only manifest (A4)

The space body is a **refs-only manifest** (fileClass `container-idx`): wikilink refs, optionally grouped
under section headings — never prose or inline definitions. This skill only ever edits the GENERATED refs
region; it does not author content. If the space body carries non-ref prose outside the generated region,
that is an A4 violation — report it and suggest `arca-lint`. The `-Section` flag selects the group label
(default `refs`) the ref belongs to.

## generated region (A8) and idempotence (A10)

Only the `<!-- GENERATED: arca refs -->` … `<!-- /GENERATED -->` region is touched. Hand-authored
content elsewhere in the space is never modified (A8). After routing, `arca-regen` normalizes the rollup
from the live `space:` backrefs across the store — and because regen is byte-stable on stable input (A10),
a follow-up regen reporting "0 rebuilt / hash-stable" doubles as a clean A3 drift check.

## stop rules

- **space not found** — `spaces/sp/<space>.sp.md` absent → `BLOCKED space '<space>' not found`; exit 2.
- **target not found on `-Op +`** — no concept/inter resolves → `BLOCKED target '<t>' not found`
  (collected across targets); exit 2 unless `--force`/`-Force`. Land the raw via the `ingest` skill or
  scaffold the concept with `arca-wiki-new` first.
- **A4 prose in space** — non-ref body content → report A4, suggest lint.
- **A3 one-way drift** — re-running `-Op +` re-asserts both halves and heals the edge.

## composition

After `arca-init` + `arca-route`. On success, chains `arca-regen` (normalize rollup) then `arca-lint`
(verify bidirectional). Delegated to by `arca-space-new` (`-Refs` seeding) and the `*-new` skills
(`-Space` joining). Skill chain: `arca-space-route -> arca-regen -> arca-lint`.
