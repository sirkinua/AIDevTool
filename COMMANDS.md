# Command summary

## In a terminal

```bash
./install.sh                        # install the standalone app (asks for API key once)
aidev                               # start the installed app on the current folder
aidev --auto                        # start in Auto mode: no permission prompts
aidev ~/path/to/project             # start the installed app on a named folder
aidev plan [idea...]                # unattended: make PROJECT.md and DESIGN.md
aidev build [task...]               # unattended: team build playbook
aidev review [glob]                 # unattended: parallel review, one report
aidev -h                            # list subcommands and their options
# plan/build/review options: -C DIR, --server NAME, --turns N, --json; plan also --local
start-team.sh                       # start on the current folder
start-team.sh ~/path/to/project     # start the team on a named folder
team-status.sh                      # Abacus credits left and tracked cloud spend
show-ui.sh <url|file|dir>           # open a UI or page in the browser
show-ui.sh --serve <file|dir>       # serve a folder locally and open it
show-ui.sh --stop                   # stop the local preview server
share.sh <file...>                  # open image(s) or document(s) for you
share.sh --to-team <file...>        # give image(s) or document(s) to the team
share.sh --inbox                    # open the project shared/ folder
```

`share.sh --to-team` copies files into `shared/` in the current project.
The user can also drop files into `shared/` directly. The team reads them
from there.

## Auto mode and stop

`aidev --auto` starts in Auto mode. Writes and commands run without approval
prompts, fenced to the project folder. The lead states what it does and
continues. Stop a run with `Esc` `Esc`. Revert the last exchange with `/undo`
(or `apogee undo <session-id>` for an unattended run). The lead delegates to
the cloud lanes itself (`sub_agent` with `run_on: "abacus"` or
`"abacus-low"`) after you agree once.

## Inside apogee

| Command | What it does |
|---|---|
| `/project-plan <idea>` | Read or create `PROJECT.md`, ask questions, write `DESIGN.md`. |
| `/team-build <task>` | Full team playbook for a feature or fix. |
| `/team-review "<glob>"` | Parallel review: one helper per file, one merged report. |
| `/show-ui` | Find the current UI and open it in the browser. |
| `/share` | Open an image or document for the user, or take one from `shared/`. |
| `/server abacus` | Move the session to the cloud lead lane. |
| `/server workstation` | Move the session to the free local lane. |
| `/sub-agents-server` | Pick the delegation lane (default `abacus-low`). |
| `/bg <command>` | Run a command in the background. |
| `/usage` | Show this session's cost per agent and sub-agent. |

## Files

- `COMMANDS.md` — this summary (repo root and installed app folder).
- `README.md` — full guide.
- `AGENTS.md` — team rules.
- Installed app: `~/.local/share/aidevtool` (override with `--prefix DIR`),
  commands: `~/.local/bin/aidev`, `start-team.sh`, `team-status.sh`,
  `show-ui.sh`, `share.sh`.
- API key file: `~/.config/aidevtool/credentials` (owner-only).
- `skills/` — skills: `project-plan`, `team-build`, `team-review`,
  `show-ui`, `share`.
