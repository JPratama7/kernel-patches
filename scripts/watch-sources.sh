#!/usr/bin/env bash
# watch-sources.sh — check upstream sources for new linux-lilium patches.
#
# Sources checked:
#   1. linux-7.3.y stable queue   (kernel.org stable 7.3 releases)
#   2. PREEMPT_RT patchset        (kernel.org/projects/rt/7.3)
#   3. CachyOS kernel-patches     (github.com/CachyOS/kernel-patches, 7.3/)
#   4. Seafoam-Labs "devario"     (github.com/Seafoam-Labs/linux, branch 7.3/devario)
#   5. linux-tkg patches          (Frogging-Family/linux-tkg, 7.3/)
#   6. regzbot watchlist          (linux-regtracking.leemhuis.info)
#   7. patchwork stability scan   (patchwork.kernel.org, last 30 days)
#
# Run it any time to see what changed since the last run. It keeps its
# last-seen state in .watch/state and marks new items with [NEW].

set -u

MAJOR=7.3
STATE_DIR="${WATCH_STATE_DIR:-$(cd "$(dirname "$0")/.." && pwd)/.watch}"
STATE_FILE="$STATE_DIR/state"

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

get() { curl -sL --max-time 30 "$1" 2>/dev/null; }
goog() { printf '%s' "$1" | grep -v '^)]}' | jq -r "$2" 2>/dev/null; }

# ---- previous state ----
if [ -f "$STATE_FILE" ]; then . "$STATE_FILE"; fi
: "${stable_sha:=}"; : "${stable_msg:=}"; : "${rt_ver:=}"
: "${cachy_last:=}"; : "${seafoam_last:=}"; : "${tkg_count:=}"
: "${reg_amd:=}"; : "${reg_xhci:=}"; : "${reg_rt721:=}"
: "${pw_amdgpu:=}"; : "${pw_i915:=}"; : "${pw_xhci:=}"; : "${pw_io_uring:=}"
old_stable_sha=$stable_sha; old_rt_ver=$rt_ver; old_cachy=$cachy_last
old_seafoam=$seafoam_last; old_tkg=$tkg_count
old_reg_amd=$reg_amd; old_reg_xhci=$reg_xhci; old_reg_rt721=$reg_rt721
old_pw_amdgpu=$pw_amdgpu; old_pw_i915=$pw_i915; old_pw_xhci=$pw_xhci; old_pw_io_uring=$pw_io_uring

flag() {
  # runs inside $(...), so bump a shared counter file instead of a var
  if [ -n "$1" ] && [ "$1" != "$2" ]; then printf '1\n' >> "$TMP/newcount"; printf ' [NEW]'; fi
}

echo "== linux-lilium $MAJOR source watch =="

# ---- 1. stable queue (linux-7.3.y) ----
stable_json="$(get "https://kernel.googlesource.com/pub/scm/linux/kernel/git/stable/linux-stable-rc/+log/refs/heads/linux-7.3.y?format=JSON&n=1")"
stable_sha="$(goog "$stable_json" '.log[0].commit')"
stable_msg="$(goog "$stable_json" '.log[0].message | split("\n")[0]')"
[ -n "$stable_sha" ] || { stable_sha=$old_stable_sha; stable_msg=$old_stable_msg; }
echo "stable linux-7.3.y:  ${stable_msg:-unknown}$(flag "$stable_sha" "$old_stable_sha")"
if [[ "$stable_msg" =~ ^Linux\ 7\.3\.[0-9]+$ ]]; then
  echo "  >>> RELEASE: $stable_msg is out - bump pkgver and rebuild."
fi

# ---- 2. PREEMPT_RT patchset ----
rt_ver="$(get "https://www.kernel.org/pub/linux/kernel/projects/rt/$MAJOR/" \
  | grep -oE "patch-$MAJOR-rt[0-9]+\.patch\.xz" | sort -V | tail -1 \
  | sed -E "s/patch-$MAJOR-(rt[0-9]+)\.patch\.xz/\1/")"
[ -n "$rt_ver" ] || rt_ver=$old_rt_ver
echo "PREEMPT_RT:          ${rt_ver:-unknown}$(flag "$rt_ver" "$old_rt_ver")"

# ---- 3. CachyOS kernel-patches ----
cachy_json="$(get "https://api.github.com/repos/CachyOS/kernel-patches/commits?path=$MAJOR&per_page=5")"
cachy_last="$(printf '%s' "$cachy_json" | jq -r '.[0].sha' 2>/dev/null)"
[ -n "$cachy_last" ] || cachy_last=$old_cachy
echo "CachyOS $MAJOR:      latest$(flag "$cachy_last" "$old_cachy")"
printf '%s' "$cachy_json" \
  | jq -r '.[] | "  " + .commit.committer.date[0:10] + "  " + (.commit.message | split("\n")[0])' 2>/dev/null

# ---- 4. Seafoam-Labs devario (LRU-CAST etc.) ----
seafoam_json="$(get "https://api.github.com/repos/Seafoam-Labs/linux/commits?sha=$MAJOR/devario&per_page=5")"
seafoam_last="$(printf '%s' "$seafoam_json" | jq -r '.[0].sha' 2>/dev/null)"
[ -n "$seafoam_last" ] || seafoam_last=$old_seafoam
echo "Seafoam devario:     latest$(flag "$seafoam_last" "$old_seafoam")"
printf '%s' "$seafoam_json" \
  | jq -r '.[] | "  " + .commit.committer.date[0:10] + "  " + (.commit.message | split("\n")[0])' 2>/dev/null

# ---- 5. linux-tkg patches ----
tkg_json="$(get "https://api.github.com/repos/Frogging-Family/linux-tkg/contents/linux-tkg-patches/$MAJOR")"
tkg_count="$(printf '%s' "$tkg_json" | jq '[.[] | select(.name | endswith(".patch"))] | length' 2>/dev/null)"
[ -n "$tkg_count" ] || tkg_count=$old_tkg
echo "linux-tkg $MAJOR:    ${tkg_count:-?} patch files$(flag "$tkg_count" "$old_tkg")"

# ---- 6. regzbot watchlist ----
regzbot() { # $1 = label, $2 = regression page url -> echoes status
  local txt
  txt="$(get "$2" | sed 's/<[^>]*>//g' | tr -s ' \n' ' \n')"
  if printf '%s' "$txt" | grep -q 'resolve:'; then
    printf 'closed (%s)' "$(printf '%s' "$txt" | grep -oE 'resolve: [a-z]+' | head -1)"
  else
    printf 'open'
  fi
}
reg_amd="$(regzbot "amd" "https://linux-regtracking.leemhuis.info/regzbot/regression/drm/amd/5714/")"
reg_xhci="$(regzbot "xhci" "https://linux-regtracking.leemhuis.info/regzbot/regression/lore/20261010064407.11030-1-yiyu@yiyuzhou.io/")"
rt721_txt="$( { get "https://linux-regtracking.leemhuis.info/regzbot/mainline/"; get "https://linux-regtracking.leemhuis.info/regzbot/stable/"; } | sed 's/<[^>]*>//g' )"
if printf '%s' "$rt721_txt" | grep -qi 'rt721'; then
  reg_rt721="tracked on regzbot lists"
else
  reg_rt721="not listed"
fi
echo "regzbot:"
echo "  amd DCN32 scanout:  $reg_amd$(flag "$reg_amd" "$old_reg_amd")"
echo "  xhci drop-off-bus:  $reg_xhci$(flag "$reg_xhci" "$old_reg_xhci")"
echo "  rt721-sdca audio:   $reg_rt721$(flag "$reg_rt721" "$old_reg_rt721")"

# ---- 7. patchwork: stability patches (last 30 days) ----
# Pulls recent patches per subsystem, keeps only fix-style subjects,
# drops RFCs, dedupes by series. Prints "date|id|name", newest first.
pw_scan() { # $1 = project id, $2 = search keyword
  local cutoff today
  cutoff="$(date -u -d '30 days ago' +%Y-%m-%d)"
  today="$(date -u +%Y-%m-%d)"
  get "https://patchwork.kernel.org/api/1.2/patches/?project=$1&q=$2&order=-date&max=200" \
    | jq -r --arg cutoff "$cutoff" --arg today "$today" '[
        .[] | select(
          (.name | test("\\[RFC"; "i") | not) and
          (.name | test("fix|fixes|regression|crash|hang|null|deadlock|uaf|leak|overflow|race|corrupt|deref|revert|oops|warn|fault"; "i")) and
          (.date >= $cutoff) and (.date <= $today)
        )
      ] | unique_by(.series[0].id // .id) | sort_by(.date) | reverse | .[] | .date[0:10] + "|" + (.id|tostring) + "|" + .name'
}
pw_show() { # $1 = label, $2 = old newest id, $3 = lines ("date|id|name")
  local top
  if [ -z "$3" ]; then
    echo "  $1: no stability patches in the last 30 days"
    return
  fi
  top="$(printf '%s\n' "$3" | head -1 | cut -d'|' -f2)"
  echo "  $1:$(flag "$top" "$2")"
  printf '%s\n' "$3" | cut -d'|' -f1,3 --output-delimiter='  ' | sed 's/^/    /'
}

pw_amdgpu_lines="$(pw_scan 21 amdgpu)"
pw_i915_lines="$(pw_scan 14 i915)"
pw_xhci_lines="$(pw_scan 363 xhci)"
pw_io_uring_lines="$(pw_scan 412 io_uring)"
echo "patchwork (stability patches, 30 days):"
pw_show amdgpu "$old_pw_amdgpu" "$pw_amdgpu_lines"
pw_show i915 "$old_pw_i915" "$pw_i915_lines"
pw_show xhci "$old_pw_xhci" "$pw_xhci_lines"
pw_show io_uring "$old_pw_io_uring" "$pw_io_uring_lines"
[ -n "$pw_amdgpu_lines" ] && pw_amdgpu="$(printf '%s\n' "$pw_amdgpu_lines" | head -1 | cut -d'|' -f2)"
[ -n "$pw_i915_lines" ] && pw_i915="$(printf '%s\n' "$pw_i915_lines" | head -1 | cut -d'|' -f2)"
[ -n "$pw_xhci_lines" ] && pw_xhci="$(printf '%s\n' "$pw_xhci_lines" | head -1 | cut -d'|' -f2)"
[ -n "$pw_io_uring_lines" ] && pw_io_uring="$(printf '%s\n' "$pw_io_uring_lines" | head -1 | cut -d'|' -f2)"

# ---- summary ----
if [ -f "$TMP/newcount" ]; then new="$(wc -l < "$TMP/newcount")"; else new=0; fi
echo
if [ "$new" -gt 0 ]; then
  echo "$new new item(s) since last run."
else
  echo "No changes since last run."
fi

# ---- save state ----
mkdir -p "$STATE_DIR"
{
  printf 'stable_sha=%q\n' "$stable_sha"
  printf 'stable_msg=%q\n' "$stable_msg"
  printf 'rt_ver=%q\n' "$rt_ver"
  printf 'cachy_last=%q\n' "$cachy_last"
  printf 'seafoam_last=%q\n' "$seafoam_last"
  printf 'tkg_count=%q\n' "$tkg_count"
  printf 'reg_amd=%q\n' "$reg_amd"
  printf 'reg_xhci=%q\n' "$reg_xhci"
  printf 'reg_rt721=%q\n' "$reg_rt721"
  printf 'pw_amdgpu=%q\n' "$pw_amdgpu"
  printf 'pw_i915=%q\n' "$pw_i915"
  printf 'pw_xhci=%q\n' "$pw_xhci"
  printf 'pw_io_uring=%q\n' "$pw_io_uring"
} > "$STATE_FILE"