# arca-space-new — protocol

How `arca-space-new` scaffolds a space container, why the alias rule is the way it
is (A2), what the template produces, and how `-Refs` seeds initial members.

## the A2 identity rule (in detail)

> **A2 — concept owns its name; space does not.** A wiki/inter aliases the bare
> concept name (`foo`). A space grouping it aliases `foo-sp` / `foo.sp`, **never**
> the bare name. `[[foo]]` must resolve to the concept, not the container.

This is *the* defect that motivated the whole arca slice: when a project space and
its lead concept share a stem, a naive scaffolder would let the container grab the
bare `[[foo]]`, and every reference to the concept would silently resolve to the
index instead. So:

- A space file is **always** `spaces/sp/<name>.sp.md`.
- Its `aliases:` block is **exactly two entries**: `<name>-sp` and `<name>.sp`.
- The bare `<name>` is **reserved for the concept** — even if that concept wiki
  does not exist yet. A dangling `[[<name>]]` is acceptable (it signals future
  work); a `[[<name>]]` that resolves to a *container* is a violation.

### the collision stop-rule

Before writing anything, the skill scans every existing `spaces/sp/*.sp.md` and
reads each file's `aliases:` block. If **any** space already aliases the bare
`<name>` we were asked to create, that is itself the A2 violation we exist to
prevent — so the skill refuses:

```
BLOCKED A2 identity: a space already aliases bare '<name>'
```

(There is no auto-rename. The fix is a human/lint decision — see `arca-lint` rule
A2, whose fix-hint is "rename alias to '<name>-sp'".)

The other stop-rule is the plain existence guard: if `spaces/sp/<name>.sp.md`
already exists and `-Force` was not passed, the skill blocks rather than clobber:

```
BLOCKED space '<name>' already exists at <path> (use -Force)
```

## the template: `space.sp.md.tpl`

Lives at `skills/arca-space-new/templates/space.sp.md.tpl`. Placeholders
(`{{KEY}}`) are filled by the engine (`Expand-ArcaTemplate` / `arca_expand`):

```
---
fileClass: container-idx          # A5: spaces/sp/ ⇒ container-idx, always
id: "{{ID}}"                      # 14-digit timestamp id
aliases:
  - {{NAME}}-sp                   # the ONLY two aliases — A2
  - {{NAME}}.sp
tags:
  - container/idx
sticker: LiList
sticker-color: orange
time-created: {{STAMP}}
time-modified: {{STAMP}}
space: [{{NAME}}]                 # self-membership / space identity field
canvas:
---

# {{NAME}}
<!-- {{DESCRIPTION}} -->

<!-- GENERATED: arca refs -->
{{REFS}}
<!-- /GENERATED -->
```

Key points:

- **fileClass `container-idx`** — matches the `spaces/sp/` directory (A5). Lint
  flags any mismatch.
- **refs-only body (A4)** — the body is the `# <name>` heading, the description as
  an HTML comment, and the `<!-- GENERATED: arca refs -->` region. **No prose, no
  inline definitions.** Members are wikilinks only, and they live inside the
  generated region so `arca-regen` can rebuild them (A8) and stay idempotent (A10).
- **`{{REFS}}` is seeded empty** by the scaffolder itself. Members are added *after*
  creation by `arca-space-route`, never written directly into the body here — that
  keeps the single writer of ref lines (and of the bidirectional backref) in one
  place.

`{{ID}}` / `{{STAMP}}` come from `-Ts`/`--ts` when given (accepts an ISO
`yyyy-MM-dd-HH:mm:ss` stamp or a raw 14-digit id), else from the current clock.
Passing `-Ts` makes a run reproducible for tests.

## seeding `-Refs` via arca-space-route

`-Refs a,b,c` is a convenience: after the empty container is written, the skill
calls `arca-space-route -Space <name> -Op + -Target <each>` once per ref. That
delegation is deliberate, because `arca-space-route` is the component that:

1. resolves the target file by bare name across `store/k/wiki/**` and `store/i/**`
   (or accepts a store-relative path),
2. inserts the wikilink ref into the space's `<!-- GENERATED: arca refs -->` block,
3. **sets the `space: [<name>]` backref on the target** — the bidirectional half
   that A3 demands ("a one-way link is drift"),
4. auto-chains `arca-regen` to normalize the rollup.

So `arca-space-new -Refs ...` is exactly equivalent to creating the empty space and
then running `arca-space-route -Op +` for each member — no ref logic is duplicated
in the scaffolder. If a `-Ref` target cannot be resolved, `arca-space-route` reports
its own `BLOCKED target '<t>' not found`; the space file itself is still created.

On success the skill chain is reported as `arca-space-new -> arca-space-route`, and
the recommended next action is to run `arca-lint` to confirm identity (A2) and
bidirectional routing (A3) are clean.

## POSIX shadow parity (A11)

`scripts/space-new.sh` is a faithful port of `scripts/space-new.ps1`: same flags
(long-form `--name/--description/--refs/--root/--ts/--force`), same two stop-rules
(existence, A2 alias collision), same empty-`REFS` seeding through
`space-route.sh`, same uniform contract (A12). Windows/pwsh is primary; the shadow
is best-effort but real. Do not edit the `.ps1`.

## related

- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/invariants.md` (A2/A3/A4/A5)
- spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/skill-contracts.md` (arca-space-new)
- sibling: `arca-space-route` (the ref + backref engine), `arca-regen`, `arca-lint`
