#!/usr/bin/env bash
# Start the AIDevTool team. Installed as the `aidev` launcher.
# Usage: aidev [--auto] [workspace-dir] [extra apogee flags...]
#        aidev plan|build|review [options] [text]
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$APP_DIR/bin:$PATH"
if [ -d "$APP_DIR/lib" ]; then
  export LD_LIBRARY_PATH="$APP_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

case "${1:-}" in
  plan|build|review)
    exec "$APP_DIR/aidev-cli.sh" "$@" ;;
  -h|--help|help)
    cat <<'EOF'
Usage: aidev [--auto] [workspace-dir] [apogee flags...]  Start the interactive team UI.
       aidev plan|build|review [options] [text]         Run an unattended team task.

Options:
  --auto                Start in Auto mode: act without permission prompts.
                        Stop with Esc Esc. Undo with /undo.

Commands:
  plan [idea...]     Read or create PROJECT.md, then write DESIGN.md.
  build [task...]    Team build playbook: local edits, read-only cloud helpers.
  review [glob]      Parallel review of files (default glob: **/*.py).

Common options for plan, build, review:
  -C, --workspace DIR   Project folder (default: current folder).
  --server NAME         Start lane: abacus | workstation | abacus-low.
  --local               plan only: use workstation instead of abacus.
  --turns N             Stop after N turns.
  --json                Print JSONL events instead of text.
  -h, --help            Show this help.

Examples:
  aidev
  aidev --auto
  aidev ~/my-project
  aidev plan --local "a small CLI that renames files"
  aidev build "add the login form"
  aidev review "src/**/*.ts"
EOF
    exit 0 ;;
esac

CRED_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool/credentials"
if [ -z "${ABACUS_API_KEY:-}" ] && [ -f "$CRED_FILE" ]; then
  ABACUS_API_KEY="$(head -n 1 "$CRED_FILE" | tr -d '\r\n')"
  export ABACUS_API_KEY
fi
if [ -z "${ABACUS_API_KEY:-}" ]; then
  "$APP_DIR/setup.sh"
fi

export APOGEE_HOME="${AIDEV_APOGEE_HOME:-$APP_DIR/apogee-home}"
if [ -z "${AIDEV_MODEL:-}" ] && [ -f "$APP_DIR/model_path" ]; then
  AIDEV_MODEL="$(head -n 1 "$APP_DIR/model_path" | tr -d '\r\n')"
  export AIDEV_MODEL
fi

exec "$APP_DIR/start-team.sh" "$@"
