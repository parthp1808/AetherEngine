#!/usr/bin/env bash
# Orvix playback regression: plays each case through the whole engine headless (aetherctl play, with
# Orvix's load options) and checks it starts in time, keeps playing, routes audio as expected and
# needs no item revive or software rebuild unless the case allows one.
#
#   Orvix/regress.sh [path/to/aetherctl]
#
# Cases: Orvix/cases.tsv (public, synthetic fixtures from Orvix/make-fixtures.sh) plus
# $AETHER_FIXTURES/cases.tsv when present (private clips that are never committed).
# Columns: name, file (under $AETHER_FIXTURES), start seconds, audio index or -, expected audio
# (copy|bridge|any), seconds allowed to start, revive (no|ok).
set -u
cd "$(dirname "$0")/.."
CTL=${1:-.build/release/aetherctl}
FIX=${AETHER_FIXTURES:-$HOME/dev/local/aether-fixtures}
LOGS=${AETHER_REGRESS_LOGS:-$(mktemp -d)}
mkdir -p "$LOGS"
pass=0; fail=0
cases() { cat Orvix/cases.tsv; [ -f "$FIX/cases.tsv" ] && cat "$FIX/cases.tsv"; true; }
while IFS=$'\t' read -r name file start audio expect budget revive; do
  [[ -z "$name" || "$name" == \#* ]] && continue
  [ -f "$FIX/$file" ] || { echo "SKIP $name (no $FIX/$file)"; continue; }
  log="$LOGS/$name.log"
  args=(play --start-position "$start" --seconds 8 --lossless-bridge --vod-starts-promptly)
  [ "$audio" != "-" ] && args+=(--audio-index "$audio")
  timeout 90 "$CTL" "${args[@]}" "$FIX/$file" >"$log" 2>&1
  started=$(grep -m1 -oE "PHASE playing t\+[0-9.]+" "$log" | grep -oE "[0-9.]+$")
  last=$(grep -oE "^  t=[0-9]+ .* cur=[0-9.]+" "$log" | tail -1 | grep -oE "cur=[0-9.]+" | cut -d= -f2)
  deaths=$(grep -c "failedToPlayToEndTime" "$log" || true)
  route=$(grep -m1 -oE "audio delivery=[a-zA-Z]+" "$log" | cut -d= -f2)
  why=""
  [ -z "$started" ] && why+=" never started;"
  [ -n "$started" ] && awk "BEGIN{exit !($started > $budget)}" && why+=" started after ${started}s (budget ${budget}s);"
  [ -n "$last" ] && awk "BEGIN{exit !($last < $start + 3)}" && why+=" playhead stuck at ${last}s;"
  [ -z "$last" ] && why+=" no playhead;"
  [ "$revive" = "no" ] && [ "$deaths" -gt 0 ] && why+=" $deaths item death(s);"
  case "$expect" in
    copy) [ "$route" = "streamCopy" ] || why+=" audio $route, expected stream copy;" ;;
    bridge) [ "$route" = "bridged" ] || why+=" audio $route, expected bridge;" ;;
  esac
  if [ -z "$why" ]; then pass=$((pass+1)); echo "PASS $name (start ${started}s, audio $route)"
  else fail=$((fail+1)); echo "FAIL $name:$why log $log"; fi
done < <(cases)
echo "== $pass passed, $fail failed (logs in $LOGS)"
[ "$fail" -eq 0 ]
