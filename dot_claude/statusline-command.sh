#!/usr/bin/env bash
# Claude Code statusLine command (dev-focused).
# 1. Feeds the status JSON payload to `subwatch claude-ingest` (quota collection,
#    emits no output by design) without letting it block or break the statusline.
# 2. Renders: cwd basename | git branch + dirty marker | model | context usage
#    e.g. "chat main* Opus 5 44k/1M (4%)"
# Never exits non-zero.

input="$(cat 2>/dev/null || true)"

# --- 1. Feed subwatch (best-effort, never blocks/breaks the statusline) ---
SUBWATCH_BIN="$HOME/.cargo/bin/subwatch"
if [ -x "$SUBWATCH_BIN" ]; then
  if command -v timeout >/dev/null 2>&1; then
    printf '%s' "$input" | timeout 2 "$SUBWATCH_BIN" claude-ingest >/dev/null 2>&1 &
  else
    printf '%s' "$input" | "$SUBWATCH_BIN" claude-ingest >/dev/null 2>&1 &
  fi
  disown 2>/dev/null || true
fi

# --- helpers ---------------------------------------------------------------

# jq_get <exact-path> : read one scalar at an EXACT path. Exact paths matter:
# a recursive search for e.g. `used_percentage` also matches
# `.rate_limits.five_hour.used_percentage` and reports the wrong number.
jq_get() {
  command -v jq >/dev/null 2>&1 || return 0
  printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null | head -n1
}

# format_tokens <n> : 512 -> "512", 43645 -> "44k", 1000000 -> "1M",
# 1250000 -> "1.2M".
format_tokens() {
  n="$1"
  [ -z "$n" ] && { printf ''; return; }
  awk -v n="$n" 'BEGIN {
    if (n < 1000) { printf "%d", n; exit }
    if (n < 1000000) { printf "%dk", int((n / 1000) + 0.5); exit }
    m = n / 1000000
    if (m == int(m)) { printf "%dM", m } else { printf "%.1fM", m }
  }'
}

# --- colors ------------------------------------------------------------
BOLD_CYAN=$'\e[1;36m'
ITALIC_CYAN=$'\e[3;36m'
YELLOW=$'\e[33m'
DIM=$'\e[2m'
RESET=$'\e[0m'

# --- 2. cwd basename -----------------------------------------------------
cwd="$(jq_get '.cwd')"
[ -z "$cwd" ] && cwd="$(jq_get '.workspace.current_dir')"
[ -z "$cwd" ] && cwd="$(pwd 2>/dev/null || true)"
dir_display="$(basename "$cwd" 2>/dev/null || true)"
[ -z "$dir_display" ] && dir_display="$cwd"

# --- 3. git branch + dirty marker ----------------------------------------
branch=""
dirty=""
if [ -n "$cwd" ] && command -v git >/dev/null 2>&1 \
  && git -C "$cwd" --no-optional-locks rev-parse --show-toplevel >/dev/null 2>&1; then
  branch="$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null || true)"
  if [ -n "$(git -C "$cwd" --no-optional-locks status --porcelain --untracked-files=normal 2>/dev/null)" ]; then
    dirty="*"
  fi
fi

# --- 4. model display name -------------------------------------------------
model_display="$(jq_get '.model.display_name')"

# --- 4b. effort level -------------------------------------------------------
effort_level="$(jq_get '.effort.level')"

# --- 4c. output style name -------------------------------------------------
output_style="$(jq_get '.output_style.name')"

# --- 5. context usage: tokens used / window size (+ %) --------------------
tokens_used="$(jq_get '.context_window.total_input_tokens')"
window_size="$(jq_get '.context_window.context_window_size')"
used_pct="$(jq_get '.context_window.used_percentage')"

context_display=""
if [ -n "$tokens_used" ] && [ -n "$window_size" ]; then
  context_display="$(format_tokens "$tokens_used")/$(format_tokens "$window_size")"
  if [ -n "$used_pct" ]; then
    pct_display=$(awk -v p="$used_pct" 'BEGIN { printf "%.0f", p }')
    context_display="${context_display} (${pct_display}%)"
  fi
fi

# --- 5b. prompt cache: time left while warm, rewrite size once cold ---------
# Uses .prompt_cache.* from the status payload. Warm: "cache 1h · 42m left".
# Cold: "cache cold · next prompt rewrites 182k". Hidden before the first request.
cache_display=""
cache_cold=""
if command -v jq >/dev/null 2>&1; then
  IFS=$'\x1f' read -r pc_observed pc_warm pc_ttl pc_expires pc_recache < <(
    printf '%s' "$input" | jq -r '[(.prompt_cache.caching_observed // false | tostring),
      (.prompt_cache.warm // false | tostring), (.prompt_cache.ttl // ""),
      (.prompt_cache.expires_at // "" | tostring),
      (.prompt_cache.recache_tokens_if_cold // "" | tostring)] | join("\u001f")' 2>/dev/null
  )
  if [ "$pc_observed" = "true" ]; then
    now="$(date +%s)"
    left=""
    if [ "$pc_warm" = "true" ] && [ -n "$pc_expires" ]; then
      left=$(( (${pc_expires%.*} - now + 59) / 60 ))
    fi
    if [ -n "$left" ] && [ "$left" -gt 0 ]; then
      cache_display="cache ${pc_ttl:+${pc_ttl} · }${left}m left"
    else
      rewrite="$pc_recache"
      [ -z "$rewrite" ] || [ "$rewrite" = "0" ] && rewrite="$tokens_used"
      cache_display="cache cold${rewrite:+ · next prompt rewrites $(format_tokens "$rewrite")}"
      cache_cold=1
    fi
  fi
fi

# --- assemble ---------------------------------------------------------------
SEP="   "

segments=""
[ -n "$dir_display" ] && segments="${BOLD_CYAN}${dir_display}${RESET}"

if [ -n "$branch" ]; then
  branch_colored="${ITALIC_CYAN}${branch}${RESET}"
  [ -n "$dirty" ] && branch_colored="${branch_colored}${YELLOW}${dirty}${RESET}"
  segments="${segments:+${segments}${SEP}}${branch_colored}"
fi

model_part="$model_display"
[ -n "$effort_level" ] && model_part="${model_part:+${model_part} }[${effort_level}]"
[ -n "$model_part" ] && segments="${segments:+${segments}${SEP}}${DIM}${model_part}${RESET}"
[ -n "$context_display" ] && segments="${segments:+${segments}${SEP}}${DIM}${context_display}${RESET}"
if [ -n "$cache_display" ]; then
  if [ -n "$cache_cold" ]; then segments="${segments:+${segments}${SEP}}${YELLOW}${cache_display}${RESET}"
  else segments="${segments:+${segments}${SEP}}${DIM}${cache_display}${RESET}"; fi
fi
[ -n "$output_style" ] && segments="${segments:+${segments}${SEP}}${DIM}${output_style}${RESET}"

printf '%s' "$segments"
exit 0
