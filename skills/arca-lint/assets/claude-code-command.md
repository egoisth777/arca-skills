# command seed: arca-lint

Paste this to invoke the skill:

> Run **arca-lint** over my brain knowledge model (store/ + spaces/) — read-only, A9. Scan every
> space, concept wiki, and inter and report a violations table covering A2 (identity / bare-alias
> collision), A3 (bidirectional `space:` backref drift), A4 (space body refs-only), A5 (fileClass
> matches its directory), A6 (inter mirrors a raw 1:1), and dangling `[[ ]]` links. Resolve roots
> from `-Root`, the `ARCA_*` env vars, or the cwd ancestor walk. Default is lenient (RQ7/a); add
> `-Strict` for the full layout audit and `-Rules` to scope checks. Exit 1 if any error-severity
> row so it can gate a commit. Return the table plus the uniform arca output contract. Do not write
> anything.

## usage example

```
# lenient, whole tree (pwsh primary)
pwsh -NoProfile -File E:/packs/skills/arca-skills/skills/arca-lint/scripts/lint.ps1

# strict audit, only the identity + fileClass rules (posix shadow)
bash E:/packs/skills/arca-skills/skills/arca-lint/scripts/lint.sh --root /path/to/brain --strict --rules A2,A5

# pre-commit gate: non-zero exit (any error row) fails the commit
pwsh -NoProfile -File .../scripts/lint.ps1 || exit 1
```
