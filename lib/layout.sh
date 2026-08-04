#!/usr/bin/env bash
# shellcheck shell=bash
# Parsing and planning helpers for tmux-up.

die() {
  printf 'tmux-up: %s\n' "$1" >&2
  exit 1
}

trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

unquote() {
  local value=$1
  if [[ $value == \"*\" && $value == *\" && ${#value} -ge 2 ]]; then
    value=${value:1:${#value}-2}
  fi
  printf '%s' "$value"
}

layout_reset() {
  SESSION=""
  ROOT=""
  ATTACH="false"
  W_NAME=()
  W_LAYOUT=()
  W_PANES=()
}

parse_layout() {
  local file=$1
  local line stripped section="" index=-1 pane
  [[ -f $file ]] || die "layout not found: $file"
  layout_reset
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    stripped=$(trim "$line")
    [[ -z $stripped || $stripped == \#* ]] && continue
    case $stripped in
      session:*) SESSION=$(unquote "$(trim "${stripped#session:}")") ;;
      root:*) ROOT=$(unquote "$(trim "${stripped#root:}")") ;;
      attach:*) ATTACH=$(trim "${stripped#attach:}") ;;
      windows:*) section="windows" ;;
      "- name:"*)
        index=$((index + 1))
        W_NAME[index]=$(unquote "$(trim "${stripped#- name:}")")
        W_LAYOUT[index]=""
        W_PANES[index]=""
        section="window"
        ;;
      layout:*)
        [[ $index -ge 0 ]] || die "layout line outside a window in $file"
        W_LAYOUT[index]=$(unquote "$(trim "${stripped#layout:}")")
        ;;
      panes:*)
        [[ $index -ge 0 ]] || die "panes line outside a window in $file"
        section="panes"
        ;;
      "- "*)
        [[ $section == "panes" && $index -ge 0 ]] || die "unexpected list item in $file"
        pane=$(unquote "$(trim "${stripped#- }")")
        if [[ -n ${W_PANES[index]} ]]; then
          W_PANES[index]+=$'\n'
        fi
        W_PANES[index]+=$pane
        ;;
      *) die "cannot parse line: $stripped" ;;
    esac
  done < "$file"
  [[ -n $SESSION ]] || die "layout is missing session: $file"
  [[ ${#W_NAME[@]} -gt 0 ]] || die "layout has no windows: $file"
}

plan_layout() {
  local attach=${1:-false}
  local root=${ROOT:-$PWD}
  local i n pane_cmd panes first=1
  for ((i = 0; i < ${#W_NAME[@]}; i++)); do
    if [[ $first -eq 1 ]]; then
      printf 'tmux new-session -d -s "%s" -n "%s" -c "%s"\n' "$SESSION" "${W_NAME[i]}" "$root"
      first=0
    else
      printf 'tmux new-window -t "%s:" -n "%s" -c "%s"\n' "$SESSION" "${W_NAME[i]}" "$root"
    fi
    panes=${W_PANES[i]:-}
    n=0
    while IFS= read -r pane_cmd; do
      [[ -z $pane_cmd ]] && continue
      if [[ $n -gt 0 ]]; then
        printf 'tmux split-window -t "%s:%s" -c "%s"\n' "$SESSION" "${W_NAME[i]}" "$root"
      fi
      printf 'tmux send-keys -t "%s:%s.%s" "%s" C-m\n' "$SESSION" "${W_NAME[i]}" "$n" "$pane_cmd"
      n=$((n + 1))
    done <<< "$panes"
    if [[ -n ${W_LAYOUT[i]} ]]; then
      printf 'tmux select-layout -t "%s:%s" "%s"\n' "$SESSION" "${W_NAME[i]}" "${W_LAYOUT[i]}"
    fi
  done
  if [[ $attach == "true" ]]; then
    printf 'tmux attach -t "%s"\n' "$SESSION"
  fi
}
