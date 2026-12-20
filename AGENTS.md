# AGENTS.md

## Patch directory convention

- `<name>-patches/` — a **single merged diff** file (e.g. `0001-<name>-patches.patch`), even if it bundles multiple unrelated upstream patches.
- `<name>-patches-sep/` — the same patches as **separate files** (`0001-…`, `0002-…`, one per upstream patch).
- `-v2` suffix — newer/testing version channel (e.g. `bore-v2-patches` = BORE 7.0.1 testing vs `bore-patches` = 7.0.0 stable). Not every `-patches` dir has a `-sep` twin and vice versa; add both forms when creating a new patch set.

Example pair: `zram-patches/` (merged) and `zram-patches-v2-sep/` (separate).

## Verification

- Patch apply test: extract the target kernel tarball and run `patch --dry-run -p1 < file.patch` inside the tree.
- `scripts/watch-sources.sh` checks upstream sources (stable queue, PREEMPT_RT, CachyOS, Seafoam devario, linux-tkg, regzbot, patchwork) and marks changes `[NEW]`. State lives in `.watch/state`.
- Backports: verify the patch applies to the target kernel version; -next commits often depend on refactors that aren't in stable — prefer the posted list patch if it applies cleanly.
