#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmux_up=$repo_root/bin/tmux-up
failures=0

check() {
  local label=$1 expected=$2 actual=$3
  if [[ $actual != *"$expected"* ]]; then
    printf 'FAIL %s\n  wanted: %s\n  got: %s\n' "$label" "$expected" "$actual" >&2
    failures=$((failures + 1))
  fi
}

out=$("$tmux_up" --help)
check "help mentions layout" "--layout" "$out"

out=$("$tmux_up" --layout nginx-logs --dry-run)
check "creates session" 'tmux new-session -d -s "nginx-logs"' "$out"
check "splits panes" "tmux split-window" "$out"
check "sends pane command" "tail -F /var/log/nginx/access.log" "$out"
check "applies layout" 'tmux select-layout -t "nginx-logs:logs" "main-vertical"' "$out"
check "attaches" 'tmux attach -t "nginx-logs"' "$out"

out=$("$tmux_up" --layout nginx-logs --session scratch --dry-run)
check "session override" '-s "scratch"' "$out"

out=$("$tmux_up" --layout nginx-logs --dry-run --no-attach)
if [[ $out == *"tmux attach"* ]]; then
  printf 'FAIL no-attach still attaches\n' >&2
  failures=$((failures + 1))
fi

out=$("$tmux_up" --layout api-stack --dry-run)
check "second layout loads" 'tmux new-session -d -s "api-stack"' "$out"

if "$tmux_up" --layout missing-layout --dry-run >/dev/null 2>&1; then
  printf 'FAIL missing layout should fail\n' >&2
  failures=$((failures + 1))
fi

if [[ $failures -ne 0 ]]; then
  printf '%d checks failed\n' "$failures" >&2
  exit 1
fi
printf 'all checks passed\n'
