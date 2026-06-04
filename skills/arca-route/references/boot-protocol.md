# arca-route boot protocol

How `arca-route` discovers "where am I in knowledge land?" — the read-only orientation step that runs before any write. It never mutates state (A9-adjacent: route is strictly read-only); it reads the filesystem, summarizes, and recommends.

## 1. resolve roots

Both engines (`route.ps1`, `route.sh`) resolve `store/` + `spaces/` via the shared `_common` API in this precedence:

1. explicit `-Root` / `--root` — a brain dir that contains BOTH `store/` and `spaces/`.
2. env `ARCA_STORE_ROOT` + `ARCA_SPACES_ROOT` (both must be set).
3. env `ARCA_BRAIN_ROOT` → `<root>/store` + `<root>/spaces`.
4. ancestor walk of the cwd: climb parents until a dir holds both `store/` and `spaces/`.

If neither root can be resolved or either is missing → **BLOCKED** (see §5). This is the only stop.

## 2. spaces = the filesystem index (AQ5/a)

There is no generated `spaces/INDEX.md` in v1. The design chose Z — **the filesystem IS the index**. Discovery therefore does:

```
ls spaces/sp/*.sp.md   →   strip the `.sp.md` suffix   →   sort   →   the space list
```

The bare stem of each `<name>.sp.md` is the space's display name (e.g. `lotus.sp.md` → `lotus`). Per A2 the space's *alias* is `<name>-sp` / `<name>.sp`, never the bare `<name>` (that belongs to the concept) — but for the index listing we show the stem. A missing `spaces/sp/` directory is not an error; it just yields an empty space list.

## 3. recent writes by mtime

Two rollups, newest-first, capped at 5 each:

- **recent concept writes** — `store/k/wiki/**/*.md`, ranked by file mtime descending.
- **recent inter writes** — `store/i/**/*.md`, ranked by file mtime descending.

Ranking is mtime only (no frontmatter parse) — cheap, and good enough to answer "what did I just touch?". Missing subtrees yield empty lists rather than stopping. The posix shadow uses `find -printf '%T@'` where available and falls back to `stat -f '%m'` on BSD/macOS find.

## 4. classify intent → suggest next-action mode

Discovery ends by proposing one of four modes. The agent (or `arca-auto`) picks based on what the user is trying to do; route only *suggests* — it does not branch or write.

| mode | when it fits | next skill |
|---|---|---|
| `new-concept` | capturing a fresh idea/concept that has no wiki yet | `arca-wiki-new -Type what\|how\|synth\|why\|comp\|prob\|instance` |
| `new-raw-inter` | a raw blob already landed in `store/r/<ext>/` and needs its inter digest | `arca-inter-new -Raw <path>` (raw must exist — land it via the `ingest` skill first, AQ6/c) |
| `route-into-space` | an existing concept/inter should join (or leave) a space | `arca-space-route -Space <s> -Op +\|- -Target <t>` |
| `new-space` | several concepts need a new grouping container that does not exist yet | `arca-space-new -Name <kebab>` |

Heuristics for classification:

- New idea, no matching wiki in the recent list or under `store/k/wiki/<type>/` → `new-concept`.
- Mentioned a file under `store/r/` (a raw) with no mirror under `store/i/` → `new-raw-inter`.
- The concept/inter already exists and the ask is about grouping/linking → `route-into-space`.
- The grouping target itself is absent from the space list → `new-space` first, then route into it.

## 5. stop rules

- store or spaces root missing / unresolvable → print `BLOCKED store/spaces root missing`, then the contract block with `Blocked items: store=<path> spaces=<path>`, exit non-zero. No discovery is attempted.
- No other stops. Route is read-only: empty subtrees, no spaces, or zero recent writes are all reported as normal (empty) results.

## 6. output contract (A12)

Read-only, so the contract reflects no mutation:

```contract
Run mode: single
Spaces touched: <space names>
Files touched: — (read-only)
Lint result: not-run
Next safe action: pick a mode; invoke the matching arca-* skill
```

`Lint result: not-run` and the absence of `Files generated` / `Regen result` are intentional — arca-route does NOT trigger `arca-regen` or `arca-lint`. Those are triggered later by whichever write-skill the suggested mode points at.

## refs

- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-route entry).
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/open-questions.md` (AQ2 split route vs space-route; AQ5/a filesystem-as-index).
- sibling: `references/output-contract.md` and `references/modes.md` under `skills/arca-init/`.
