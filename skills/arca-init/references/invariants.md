# arca invariants (A1–A12)

Locked rules for the arca-skills family. Inline copy (resilient to spec moves). Source spec: `brain/buf/sparks/pdrft-brain-v3/s-arca-skills/invariants.md`.

- **A1 — store+spaces boundary.** arca skills mutate only `brain/store/` and `brain/spaces/`. No edits to `brain/scheduler/` (ratmac's R5 turf), source code, or external systems. The two families partition the brain cleanly.
- **A2 — concept owns its name; space does not.** A wiki/inter aliases the bare concept name (`foo`). A space grouping it aliases `foo-sp` / `foo.sp`, **never** the bare name. `[[foo]]` must resolve to the concept, not the container. *(The defect that motivated the family.)*
- **A3 — bidirectional routing or it's drift.** Adding a ref to a space MUST also set/maintain the `space:` frontmatter field on the target. A one-way link is a lint error. Removing a ref clears the backref.
- **A4 — space entry = refs-only manifest.** Body is wikilink refs (optionally section-grouped), no prose, no inline definitions. fileClass `container-idx`.
- **A5 — fileClass matches directory.** `store/k/wiki/<type>/` ⇒ `wiki-<type>`; `store/i/<ext>/` ⇒ `inter-*`; `spaces/sp/` ⇒ `container-idx`. A mismatch is a lint error. Disk layout is authoritative.
- **A6 — inter mirrors raw 1:1.** `store/i/<ext>/<name>.md` corresponds to `store/r/<ext>/<name>.<ext>`. Multi-inter per raw only via explicit flavor suffix.
- **A7 — no topical subdirs in r/.** Raw bucketed by file type only. Topical grouping lives in a space, never in `r/` folders.
- **A8 — generated regions only.** arca-regen overwrites only `<!-- GENERATED ... -->` … `<!-- /GENERATED -->` marked regions (rollups, INDEX, backref blocks). Hand-authored concept content is never touched.
- **A9 — lint never writes.** arca-lint is read-only; reports alias/identity/dangling/fileClass/backref violations. `--strict` audits, never auto-fixes.
- **A10 — idempotent regen.** arca-regen is byte-stable on stable input (drift detector), mirroring ratmac-regen.
- **A11 — pwsh primary, POSIX shadow.** Every script ships `<verb>.ps1` (canonical) + `<verb>.sh` (shadow at verb parity). Windows priority.
- **A12 — output contract uniform.** Every arca skill returns the shared contract template from arca-init. No ad-hoc formats.

## ownership seam (AQ7, resolved)

arca-inter-new owns **generic knowledge inters** only: `doc, paper, book, media, repo, api, course`. It REFUSES the `ingest`-owned buckets: `exchg, account, secret, task, people`. Those land via the `ingest` skill (msect/ exchange + people/secret/task records). If a raw lands in an ingest-owned bucket, arca-inter-new stops with `BLOCKED — <kind> inters are owned by the ingest skill`.

## identity tie-break (AQ4, resolved)

The bare stem is reserved for the **concept** always; the space takes the `-sp` suffix even if the concept doesn't exist yet (dangling, to be filled). Deterministic; matches the fix applied to ratm-recite.
