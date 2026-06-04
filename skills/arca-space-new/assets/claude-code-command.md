# command seed: arca-space-new

Paste this to invoke the skill:

> Use **arca-space-new** to scaffold a new brain space container. Create
> `spaces/sp/<name>.sp.md` as a `container-idx`, refs-only manifest: aliases
> `<name>-sp` and `<name>.sp` ONLY — never the bare `<name>` (that's reserved for
> the concept, A2) — and set `space: [<name>]`. If I give you starter refs, seed
> them by delegating to arca-space-route (which sets the bidirectional backref on
> each target, A3). Block if the space file already exists (unless I say force) or
> if some space already aliases the bare name (A2). Run arca-lint on success and
> return the arca output contract.

## usage

pwsh (primary):

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-space-new/scripts/space-new.ps1 -Name lotus -Description "Lotus project knowledge space" -Refs sim-bridge,posture-graph
```

posix shadow:

```
bash E:/packs/skills/arca-skills/skills/arca-space-new/scripts/space-new.sh --name lotus --description "Lotus project knowledge space" --refs sim-bridge,posture-graph
```

Creates `spaces/sp/lotus.sp.md` (aliases `lotus-sp` / `lotus.sp`), seeds the two
refs via arca-space-route, then reports the contract. Re-run with `-Force` /
`--force` to overwrite an existing space file.
