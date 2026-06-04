# arca-wiki-new — command seed

Paste this to invoke the skill:

> Use the **arca-wiki-new** skill to scaffold a new concept note in the brain store. I'll give you a
> bare kebab `-Name`, one of the 7 `-Type`s (`what`=def, `how`=flow, `synth`=principle, `why`, `comp`,
> `prob`, `instance`), and optionally a `-Title` seed line and a `-Space` to route it into. Create
> `store/k/wiki/<type>/<name>.md` with fileClass `wiki-<type>` and `aliases: [<name>]` so the concept
> owns its bare name (A2). If `-Space` is set, route it in with the bidirectional `space:` backref (A3)
> and let it chain regen + lint. STOP with `BLOCKED` on a bad type, an absent target dir (A5 drift), or
> a space already claiming the bare name (A2). Return the arca output contract.

## usage example

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-wiki-new/scripts/wiki-new.ps1 `
  -Name commodity-decay -Type what -Title "rate a motive falls over time" -Space lotus

bash E:/packs/skills/arca-skills/skills/arca-wiki-new/scripts/wiki-new.sh \
  --name commodity-decay --type what --title "rate a motive falls over time" --space lotus
```

Creates `store/k/wiki/what/commodity-decay.md` (fileClass `wiki-what`, alias `commodity-decay`,
body header `# def`), routes it into the `lotus` space, and prints the contract.
