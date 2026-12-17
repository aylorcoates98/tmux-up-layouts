#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmux_up=$repo_root/bin/tmux-up

out=$("$tmux_up" --help)
[[ $out == *"--dry-run"* ]] || { printf 'help is missing --dry-run\n' >&2; exit 1; }

if "$tmux_up" --bogus >/dev/null 2>&1; then
  printf 'unknown option should fail\n' >&2
  exit 1
fi

if "$tmux_up" >/dev/null 2>&1; then
  printf 'missing layout should fail\n' >&2
  exit 1
fi

printf 'cli checks passed\n'
