# command seed — arca-space-route

Paste this to invoke the skill:

> Use the **arca-space-route** skill to add or remove a member of a brain space and keep the
> bidirectional routing intact. Given a space short-name, an op (`+` add / `-` remove), and one or more
> target concept/inter names (or `store/`-relative paths), edit the space's `<!-- GENERATED: arca refs -->`
> block AND set/clear the matching `space:` backref on each target (A3 — one-way is drift). Stop with
> `BLOCKED` if the space (`spaces/sp/<name>.sp.md`) is missing, or if a `-Op +` target can't be resolved;
> report A4 if the space body has non-ref prose. On success, chain `arca-regen` then `arca-lint` and return
> the arca output contract.

## usage example

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-space-route/scripts/space-route.ps1 `
  -Space lotus -Op + -Target ppv-component-chain,affordance-graph

# POSIX shadow:
bash E:/packs/skills/arca-skills/skills/arca-space-route/scripts/space-route.sh \
  --space lotus --op + --target ppv-component-chain,affordance-graph
```

Removes are symmetric: `-Op -` / `--op -`. Then run arca-regen + arca-lint to verify (A3).
