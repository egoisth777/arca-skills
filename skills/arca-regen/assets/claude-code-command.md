# command seed — arca-regen

Paste this to invoke the skill:

> Run **arca-regen** over my brain. Rebuild the GENERATED ref rollups in every
> `spaces/sp/*.sp.md` from the live `space:` backrefs on my wikis and inters,
> touching only the `<!-- GENERATED: arca refs -->` regions (A8). Treat it as a
> drift check: if anything rebuilds, tell me which space drifted; if it is
> hash-stable, confirm zero drift (A10). Stop with BLOCKED if you find a hand
> edit inside a generated region. Then return the arca output contract and tell
> me to run arca-lint to verify bidirectional routing.

Usage example:

```
# default: rebuild all rollups, fixed timestamp for a reproducible run
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-regen/scripts/regen.ps1 -Scope all -Ts 2026-06-03-00:00:00

# posix shadow, only the per-space ref rollups, explicit brain root
bash E:/packs/skills/arca-skills/skills/arca-regen/scripts/regen.sh --root /mnt/brain --scope space
```

Expected: `regen: 0 space rollup(s) rebuilt` + a contract reading
`Regen result: hash-stable (no drift)` when nothing has drifted.
