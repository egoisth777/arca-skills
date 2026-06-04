# arca skill roles (quick map)

| skill | role | writes | composes after |
|---|---|---|---|
| arca-init | load A1–A12 + output contract | no | — |
| arca-route | discovery: where am I in knowledge land | no | init |
| arca-space-new | scaffold spaces/sp/<n>.sp.md (refs-only, -sp alias) | yes | init, route |
| arca-wiki-new | scaffold store/k/wiki/<type>/<n>.md (7 types) | yes | init, route |
| arca-inter-new | scaffold store/i/<ext>/<n>.md mirroring a raw | yes | init, route |
| arca-space-route | add/remove ref + bidirectional backref (A3) | yes | init, route |
| arca-regen | rebuild GENERATED ref rollups (idempotent) | generated only | — |
| arca-lint | defect catcher; --strict audits | no | — |
| arca-auto | orchestrator: state machine + closed-loop | delegates | init, route |
