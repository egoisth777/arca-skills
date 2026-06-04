# command seed — arca-auto

Paste this to invoke the orchestrator:

> Run **arca-auto** over my brain store/spaces. Take my intent below, run the loop
> INIT->CLASSIFY->EVIDENCE->ROUTE->EXECUTE->VERIFY->REPORT, and classify it against the ROUTE branch table.
> Auto-run only the safe branches — arca-route (always), arca-regen (F: regen/rollup/rebuild), arca-lint (G: verify/lint/check/audit).
> Do NOT guess which artifact to create: if my intent needs a write (new space/wiki/inter, or routing a ref),
> STOP with HUMAN_DECISION_REQUIRED and name the explicit skill to run. Stop on scope words (rewrite/redesign/scrap/merge spaces).
> Return the uniform arca contract.
>
> Intent: "<your intent here>"

Usage example:

```
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-auto/scripts/auto.ps1 -Intent "verify the spaces before commit"
# posix shadow:
bash E:/packs/skills/arca-skills/skills/arca-auto/scripts/auto.sh --intent "regen the space rollups" --until user-intervention
```

A `verify`/`lint`/`check`/`audit` intent runs arca-lint -Strict (branch G); `regen`/`rollup`/`rebuild` runs arca-regen (branch F).
Anything else stops and hands you the explicit write skill — arca-auto never writes a new artifact on its own.
