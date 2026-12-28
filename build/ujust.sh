#!/usr/bin/env bash
# Debbie's own ujust wrapper (no Bluefin Common): run the system recipes
# shipped in /usr/share/debbie/just, with user recipes from
# ~/.config/debbie/just imported when present.
set -euo pipefail
recipes="/usr/share/debbie/just/ujust.just"
if [[ $# -eq 0 ]]; then
    exec just --justfile "${recipes}" --list
fi
exec just --justfile "${recipes}" "$@"
