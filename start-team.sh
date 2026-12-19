#!/usr/bin/env bash
# Open the agent team on a project workspace.
# Usage: start-team.sh [--auto] [workspace-dir] [extra apogee flags...]
# --auto starts in Auto mode: writes and commands run without approval
# prompts, fenced to the workspace. Stop with Esc Esc; undo with /undo.
# With no workspace argument, use the current directory
# (or the tool folder when run from ~).
set -euo pipefail

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${APOGEE_HOME:-}" ]; then
  if [ -d "$TOOL_DIR/apogee-home" ]; then
    APOGEE_HOME="$TOOL_DIR/apogee-home"
  else
    APOGEE_HOME="$HOME/.apogee"
  fi
fi
export APOGEE_HOME
APOGEE_BIN="${APOGEE_BIN:-apogee}"
LLAMA_SERVER_BIN="${LLAMA_SERVER_BIN:-llama-server}"

if [ -d "$TOOL_DIR/lib" ]; then
  export LD_LIBRARY_PATH="$TOOL_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

# apogee loads skills from its home's skills folder in every workspace, and it
# ignores symlinked folders there. Copy each skill so it stays global.
SKILLS_DST="$APOGEE_HOME/skills"
mkdir -p "$SKILLS_DST"
for skill in "$TOOL_DIR"/skills/*/; do
  [ -f "$skill/SKILL.md" ] || continue
  name="$(basename "$skill")"
  rm -rf "$SKILLS_DST/$name"
  cp -r "$skill" "$SKILLS_DST/$name"
done

# Pull out --auto so it does not reach apogee, which has no such flag.
AUTO_MODE=0
ARGS=()
for arg in "$@"; do
  case "$arg" in
    --auto) AUTO_MODE=1 ;;
    *) ARGS+=("$arg") ;;
  esac
done
set -- ${ARGS[@]+"${ARGS[@]}"}

if [ "$#" -gt 0 ] && [ "${1#-}" = "$1" ]; then
  WORKSPACE="$1"
  shift
else
  WORKSPACE="$PWD"
  if [ "$WORKSPACE" = "$HOME" ]; then
    WORKSPACE="$TOOL_DIR"
  fi
fi
mkdir -p "$WORKSPACE"
WORKSPACE="$(cd "$WORKSPACE" && pwd)"

if [ -x "$TOOL_DIR/start-llama.sh" ]; then
  "$TOOL_DIR/start-llama.sh"
fi

if [ -z "${ABACUS_API_KEY:-}" ]; then
  CRED_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool/credentials"
  if [ -f "$CRED_FILE" ]; then
    ABACUS_API_KEY="$(head -n 1 "$CRED_FILE" | tr -d '\r\n')"
  else
    ABACUS_API_KEY="$(grep -oP 'ABACUS_API_KEY=["'"'"']?\K[^"'"'"' ]+' "$HOME/.bashrc" 2>/dev/null | tail -1 || true)"
  fi
  export ABACUS_API_KEY
fi
if [ -z "${ABACUS_API_KEY:-}" ]; then
  echo "ABACUS_API_KEY is not set. The cloud lanes (abacus, abacus-low) need it." >&2
fi

# Show credits and tracked cloud spend at every start.
if [ -x "$TOOL_DIR/team-status.sh" ]; then
  "$TOOL_DIR/team-status.sh"
fi

MODE="${APOGEE_TEAM_MODE:-ask-before}"
if [ "$AUTO_MODE" = "1" ]; then
  MODE="auto"
fi

echo "Workspace: $WORKSPACE"
if [ "$MODE" = "auto" ]; then
  echo "Auto mode: the team proceeds without permission prompts. Stop: Esc Esc. Undo: /undo."
fi
echo "Commands: aidev | start-team.sh | team-status.sh | show-ui.sh | share.sh (full list: $TOOL_DIR/COMMANDS.md)"
if [ ! -f "$WORKSPACE/PROJECT.md" ]; then
  if [ "$WORKSPACE" = "$TOOL_DIR" ] || [ "$WORKSPACE" = "$HOME" ]; then
    echo "No project selected. Run aidev from a project folder, or name one: aidev ~/path/to/project"
  else
    echo "No PROJECT.md here yet. Inside apogee, run: /project-plan <your idea>"
  fi
fi

exec "$APOGEE_BIN" --config "$APOGEE_HOME" --workspace "$WORKSPACE" \
  --server "${AIDEV_SERVER:-workstation}" --mode "$MODE" "$@"
