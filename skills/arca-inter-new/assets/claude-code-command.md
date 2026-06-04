# arca-inter-new — command seed

Paste this to invoke the skill:

> Use the **arca-inter-new** skill. A raw artifact has already landed under `store/r/<bucket>/`
> (via the ingest skill) and I need its interface digest. Scaffold the inter at
> `store/i/<bucket>/<name>.md` as a 1:1 mirror of the raw (A6), with the right `fileClass: inter-<kind>`.
> First load arca-init and run arca-route to orient. Remember: arca-inter-new owns generic knowledge
> buckets only (doc/paper/book/media/repo/api/course) — if the bucket is exchg/account/secret/task/people,
> STOP and tell me to use the ingest skill (AQ7). If the raw is missing, STOP and tell me to land it via
> ingest first (AQ6/c). If I give you `--space`, route the inter into that space and set the bidirectional
> `space:` backref (A3). Return the uniform arca contract.

## usage example

```
# raw already at store/r/paper/transformer.pdf (landed by ingest)
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-inter-new/scripts/inter-new.ps1 `
  -Raw r/paper/transformer.pdf -Title "Attention Is All You Need — skim" -Space ml-reading

# POSIX shadow, second flavored digest of the same raw:
bash E:/packs/skills/arca-skills/skills/arca-inter-new/scripts/inter-new.sh \
  --raw r/paper/transformer.pdf --flavor deep --title "transformer — deep read"
```

Creates `store/i/paper/transformer.md` (and `transformer.deep.md`) with `raw-link` back to the raw, routes into `ml-reading`, then chains arca-regen + arca-lint.
