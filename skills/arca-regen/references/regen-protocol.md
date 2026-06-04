---
time-created: 2026-06-03-00:30:00
time-modified: 2026-06-03-00:30:00
---

# regen protocol

How `arca-regen` rebuilds the GENERATED space ref rollups, and why the rebuild is
also a drift detector. This is the reference behind `scripts/regen.ps1` and its
POSIX shadow `scripts/regen.sh`.

## what is generated

A space file (`spaces/sp/<name>.sp.md`, fileClass `container-idx`) is a refs-only
manifest (A4). The list of member refs inside it is **derived data** — the source of
truth is the `space:` frontmatter backref on each concept/inter (A3). regen rebuilds
the derived list from that source of truth.

The generated block is delimited by sentinel comments:

```
<!-- GENERATED: arca refs -->
- [[/store/k/wiki/what/foo|foo]]
- [[/store/i/doc/spec|spec]]
<!-- /GENERATED -->
```

Only the lines **between** those two markers are ever rewritten (A8). Prose, section
headers, hand-authored notes, and everything outside the markers are left byte-for-byte
intact. If a space file has no marked region, regen appends an empty one (blank line +
opening marker + closing marker) and fills it.

## the build: rollup from backrefs

1. **Resolve roots.** `store/` + `spaces/` via `-Root` / env / cwd ancestor walk.
2. **Index backrefs.** Walk every `*.md` under `store/` whose path contains a
   `k/wiki/` or `i/` segment (concepts and inters — never raws, never scheduler/code,
   A1). For each file, read its `space:` field; for every space name listed, record
   the file's absolute path under that space name. This yields
   `space-name → [member abs paths]`.
3. **Per space, recompute the union.** For each `spaces/sp/<name>.sp.md`, take the
   indexed members for `<name>`, **sort them deterministically**, and render each as a
   store-relative wikilink with the file stem as display text:
   `- [[/store/k/wiki/<type>/<stem>|<stem>]]`. Sorting is what makes the output stable
   regardless of filesystem traversal order.
4. **Splice the region.** Replace the lines inside the existing
   `<!-- GENERATED: arca refs -->` / `<!-- /GENERATED -->` markers with the recomputed
   list.
5. **Change detection.** Compare the old region content to the new. If they are equal,
   the file is left untouched (no write, no `time-modified` bump). If they differ, write
   the file, bump `time-modified` to the stamp (`-Ts` or now), and count the rebuild.

## scope

- `all` (default) — rebuild per-space ref rollups and any generated backref blocks.
- `space` — only the per-space ref rollups in `spaces/sp/*.sp.md`.
- `backref` — only generated backref blocks on targets.

(Per AQ5/a there is no `spaces/INDEX.md` in v1 — the filesystem `ls` of `spaces/sp/`
is the index. regen rebuilds the per-space rollups, not a global index.)

## idempotence as a drift detector (A10)

regen is byte-stable: running it twice on unchanged input produces identical bytes and
reports `hash-stable (no drift)` with zero files written. This is the contract that lets
regen double as a check:

- **0 rebuilt / hash-stable** — every on-disk rollup already matched the live backrefs.
  Routing is consistent; nothing drifted.
- **N rebuilt** — N rollups did not match their backrefs and were corrected. A backref
  was added, removed, or moved without the rollup being refreshed (e.g. a hand-edited
  `space:` field, or a target file added/deleted out of band).

Because the only writes are inside marked regions (A8) and the output is a pure function
of the backref index (A10), a clean second pass is proof the rollups are now in sync.

## hand-edit guard (stop rule)

The marked region is machine-owned. If an operator types notes **inside** the
`<!-- GENERATED: arca refs -->` block, regen will overwrite them. The intended safety
behavior is to detect that the existing region content is not a recomputable ref list and
stop with `BLOCKED: hand edit inside <!-- GENERATED ... --> in <file>` so the manual
content can be backed up and moved outside the markers first. Authored content belongs
above or below the markers, never between them.

## invariants exercised

- **A1** — touches only `store/` + `spaces/`.
- **A3** — the rollup is derived from `space:` backrefs; regen surfaces one-way drift.
- **A4** — output is refs-only wikilinks, no prose.
- **A8** — only `<!-- GENERATED -->` regions are rewritten.
- **A10** — byte-stable on stable input; doubles as the drift detector.
- **A11** — pwsh primary (`regen.ps1`), POSIX shadow (`regen.sh`).
- **A12** — emits the uniform output contract.

## related

- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-regen entry)
- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/invariants.md` (A8, A10)
- `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/layout.md`
