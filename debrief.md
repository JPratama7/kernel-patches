# Session debrief — 2026-11-07

Retrospective on the "find updates for all patches" + LRU CAST 0.2.10 update
session. Ordered by severity. Every claim is grounded in commands that ran,
not in agent self-report.

## 1. No map from upstream sources to patch dirs

**Evidence:** `scripts/watch-sources.sh` flagged `Seafoam devario [NEW]` but
could not say which local file that touches. The actual updates lived in
`firelzrd/lru_cast`, `firelzrd/poc-selector`, `firelzrd/bore-scheduler` —
per-project repos the script does not check. Discovery took ~8 curl calls,
and the agent still guessed wrong on zram (user correction: the zram patches
are 7.4 backports, not `zram-ir`).

**Change:** add a per-directory origin manifest — e.g. `7.3/SOURCES.md`
mapping each of the 28 dirs under `7.3/` to its upstream repo, path, and
channel (stable vs testing) — and have `watch-sources.sh` read it so the
script checks the `firelzrd/*` patch dirs directly.

**Class:** information access / navigation. Grounded — missing data produced
a wrong guess and ~8 wasted calls.

## 2. The repo↔PKGBUILD verification script is gone

**Evidence:** HANDOFF.md says "re-run with `/tmp/kpverify.sh`" — the file no
longer exists (`ls /tmp/kpverify.sh` fails). This session hand-edited exactly
what that script verified: a patch filename plus its positional `sha256sums`
entry in the arch-builder PKGBUILD, with zero automated checking. The repo
has no pre-commit hook or CI.

**Change:** commit `scripts/verify-sources.sh` in this repo that parses the
PKGBUILD's `source=()` + `sha256sums` and confirms every `${_patches}` path
exists here and hashes correctly. Mechanical rule — belongs in a check, not
in docs.

**Class:** missing guardrail. Standing risk; the risky edit happened this
session.

## 3. README/HANDOFF describe a repo that no longer exists

**Evidence:** README's layout lists `lru-marie-rc1-patches`, which is absent
from `7.3/`; it omits `xanmod-patches`, `prjc-patches*`, `*-v2*` dirs.
HANDOFF says "33-patch set"; the tree holds 105 patch files across 28 dirs.
Both files are the first docs an agent reads.

**Change:** fix the layout block — or fold a "dir → upstream" column into it
so layout and origin share one source of truth (pairs with #1). Prune
HANDOFF's stale claims or replace it with a short current-state file.

**Class:** navigation accuracy. Grounded — stale listings sit at the front
of the file an agent opens first.

## 4. ~90 lines of generic style prose load every session (hypothesis)

**Evidence:** `~/.codeium/windsurf/memories/global_rules.md` — DRY, small
functions, testability, architecture rules — none of it can fire on
patch-file management, and nothing this session used it.

**Change:** keep the rules that do fire (git/commit), move the engineering
prose out of always-loaded memory.

**Class:** context load. Hypothesis — the benefit is model- and
task-specific; judge by watching whether responses change after trimming,
not by assuming it helps.

## Not a finding

No skill was invoked or edited this session — no skill-quality finding.
