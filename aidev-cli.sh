#!/usr/bin/env bash
# Headless subcommands for aidev: plan, build, review.
# Usage: aidev plan|build|review [options] [text]
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$APP_DIR/bin:$PATH"
if [ -d "$APP_DIR/lib" ]; then
  export LD_LIBRARY_PATH="$APP_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
APOGEE_BIN="${APOGEE_BIN:-apogee}"
export APOGEE_HOME="${AIDEV_APOGEE_HOME:-$APP_DIR/apogee-home}"

# Keep the global skills current on headless runs too.
SKILLS_DST="$APOGEE_HOME/skills"
mkdir -p "$SKILLS_DST"
for skill in "$APP_DIR"/skills/*/; do
  [ -f "$skill/SKILL.md" ] || continue
  name="$(basename "$skill")"
  rm -rf "$SKILLS_DST/$name"
  cp -r "$skill" "$SKILLS_DST/$name"
done

usage() {
  cat <<'EOF'
Usage: aidev <command> [options] [text]

Commands:
  plan [idea...]      Read or create PROJECT.md, then write DESIGN.md
                      (uses the abacus lane unless --local).
  build [task...]     Run the team build playbook (workstation edits,
                      abacus-low read-only helpers).
  review [glob]       Review files in parallel and write one report.
                      The glob defaults to **/*.py.

Options:
  -C, --workspace DIR  Project folder (default: current folder).
  --server NAME        Start lane: abacus | workstation | abacus-low.
  --local              plan only: use workstation instead of abacus.
  --turns N            Stop after N turns.
  --json               Print JSONL events instead of text.
  -h, --help           Show this help.

Examples:
  aidev plan "a small CLI that renames files"
  aidev plan --local "add login to my app"
  aidev build "add the login form"
  aidev review "src/**/*.ts"
  aidev build --json "fix the failing test"
EOF
}

CMD="${1:-}"
case "$CMD" in
  plan|build|review) shift ;;
  -h|--help|help) usage; exit 0 ;;
  *) echo "Unknown command: $CMD (use: plan, build, review)" >&2; exit 2 ;;
esac

WORKSPACE="$PWD"
SERVER=""
TURNS=""
FORMAT="text"
case "$CMD" in
  plan) SERVER="abacus" ;;
  *) SERVER="workstation" ;;
esac

POS=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    -C|--workspace) shift; WORKSPACE="${1:?--workspace needs a folder}" ;;
    --server) shift; SERVER="${1:?--server needs a lane name}" ;;
    --local)
      if [ "$CMD" != "plan" ]; then
        echo "--local is only for plan" >&2; exit 2
      fi
      SERVER="workstation" ;;
    --turns) shift; TURNS="${1:?--turns needs a number}" ;;
    --json) FORMAT="json" ;;
    -h|--help) usage; exit 0 ;;
    --) shift; while [ "$#" -gt 0 ]; do POS+=("$1"); shift; done; break ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) POS+=("$1") ;;
  esac
  shift
done
set -- ${POS[@]+"${POS[@]}"}

if [ "$WORKSPACE" = "$HOME" ]; then
  echo "Run this from a project folder, or pass -C DIR." >&2
  exit 2
fi
mkdir -p "$WORKSPACE"
WORKSPACE="$(cd "$WORKSPACE" && pwd)"

CRED_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool/credentials"
if [ -z "${ABACUS_API_KEY:-}" ] && [ -f "$CRED_FILE" ]; then
  ABACUS_API_KEY="$(head -n 1 "$CRED_FILE" | tr -d '\r\n')"
  export ABACUS_API_KEY
fi
if [ -z "${ABACUS_API_KEY:-}" ] && [ "$SERVER" != "workstation" ]; then
  echo "ABACUS_API_KEY is not set. The cloud lanes need it." >&2
fi

# The local lane is needed by build and by the plan assistant lane.
"$APP_DIR/start-llama.sh"

EXTRA=()
if [ -n "$TURNS" ]; then
  EXTRA+=(--max-turns "$TURNS")
fi

if [ "$CMD" = "review" ]; then
  SCOPE="${1:-**/*.py}"
  exec "$APOGEE_BIN" headless \
    --config "$APOGEE_HOME" \
    --workspace "$WORKSPACE" \
    --server "$SERVER" \
    --mode auto \
    --format "$FORMAT" \
    "${EXTRA[@]}" \
    --recipe team-review "$SCOPE"
fi

TEXT="$*"
case "$CMD" in
  plan)
    PROMPT="Use the project-plan skill (project-plan) for this workspace. You are running unattended with no human present: do not ask questions. Read PROJECT.md if it exists. If it is missing or has gaps, create or update it, and write each assumption and open question clearly in it. Then write DESIGN.md with the architecture, the codebase design, and a small ordered implementation plan that respects PROJECT.md. End with a short summary of the brief, the design, and the open questions."
    if [ -n "$TEXT" ]; then
      PROMPT="$PROMPT The user's idea or request: $TEXT"
    fi
    ;;
  build)
    TASK="${TEXT:-implement the next task in DESIGN.md}"
    PROMPT="Use the team-build skill (team-build) for this workspace. Task: $TASK. Read PROJECT.md and DESIGN.md first. If either is missing or incomplete, stop and say to run: aidev plan. Do all edits, commands and tests on the workstation lane. Use read-only helpers on abacus-low. Run the checks and fix failures. End with a short report: what changed, what checks ran, and any risks or unverified items."
    ;;
esac

exec "$APOGEE_BIN" headless \
  --config "$APOGEE_HOME" \
  --workspace "$WORKSPACE" \
  --server "$SERVER" \
  --mode auto \
  --format "$FORMAT" \
  "${EXTRA[@]}" \
  "$PROMPT"
