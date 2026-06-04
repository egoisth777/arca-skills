# arca-route — command seed

Paste this to invoke the skill:

> Run **arca-route** to orient me in knowledge land before I write anything. Resolve the brain roots (`store/` + `spaces/`), list every space (`ls spaces/sp` — that filesystem listing IS the index, AQ5/a), show the 5 most recent `store/k/wiki` concept writes and the 5 most recent `store/i` inter writes by mtime, then suggest a next-action mode (`new-concept | new-raw-inter | route-into-space | new-space`). This is read-only: do not write, regen, or lint anything. If `store/` or `spaces/` is missing, stop with `BLOCKED store/spaces root missing` and return the contract.

Usage example:

```
# pwsh (primary)
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-route/scripts/route.ps1 -Root E:/packs/brain

# posix (shadow)
bash E:/packs/skills/arca-skills/skills/arca-route/scripts/route.sh --root E:/packs/brain
```

Expect a `Spaces: [...]` line, two recent-writes lists, a suggested-mode line, then a fenced `contract` block (`Files touched: — (read-only)`, `Lint result: not-run`). Then pick the suggested mode and invoke its write-skill (arca-wiki-new / arca-inter-new / arca-space-new / arca-space-route).
