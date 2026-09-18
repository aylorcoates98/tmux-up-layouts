# tmux-up-layouts

tmux sessions are easy to lose. This repo keeps layouts as small yaml files and
builds them with one script, so a new box takes seconds instead of a scrollback
archaeology session.

```sh
./bin/tmux-up --layout nginx-logs --dry-run
```

Drop `--dry-run` to create the session and attach. `--session NAME` overrides
the name in the file, `--no-attach` leaves you where you are.

Layouts live in `layouts/` (`nginx-logs`, `api-stack`). Each file lists a
session name, a root directory, and windows with their panes; panes are plain
shell commands sent to tmux.

Tests: `./tests/test_layouts.sh`
