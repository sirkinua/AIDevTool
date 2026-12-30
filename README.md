# AIDevTool

A local multi-agent software team built on apogee and three model lanes:
the local model (`workstation`, Qwen4-35B-A3B Q4_K_M by default), cheap cloud workers
(`abacus-low`, read-only except their detail files), and the frontier router
(`abacus`). See `AGENTS.md` for the
team rules.

This repository is the source. It can live in any folder. `install.sh` copies
the app to your user folder and puts its commands on your `PATH`, so the
commands work from any project folder.

## Install as a standalone app (Linux x86_64)

This folder is also a standalone package. On a Linux PC, run:

```bash
./install.sh
```

It does all of this in one command:

1. Copies the app to `~/.local/share/aidevtool`:
   - `bin/` — the `apogee` and `llama-server` binaries.
   - `lib/` — the shared libraries that `llama-server` needs.
   - `apogee-home/` — the app config, skills and sessions. It does not touch
     `~/.apogee`.
   - the scripts, skills, templates and docs.
2. Adds `aidev` and wrappers for `start-team.sh`, `team-status.sh`,
   `show-ui.sh` and `share.sh` to `~/.local/bin` (or `AIDEV_BIN_DIR`).
3. Asks for your Abacus AI API key, checks it, and saves it in
   `~/.config/aidevtool/credentials` (owner-only: `chmod 600`). This is the
   only thing you must supply. To skip the prompt, set `ABACUS_API_KEY` first.
4. Uses the local model from `--model PATH`, `AIDEV_MODEL`, an existing
   `model_path`, or `model/*.gguf`. If none is found, it downloads the
   default Qwen4-35B-A3B Q4_K_M GGUF (about 34 GB, 3-part split plus the MTP
   draft model) into the app's `model/` folder.
   Set `AIDEV_MODEL_BASE_URL` and `AIDEV_MODEL_NAME` to use another download.
5. Starts the team on the current folder.

Options: `--no-start` (install and set up only), `--prefix DIR` (another
install folder), `--model PATH`, `--no-download`.

Environment overrides: `AIDEV_ENDPOINT` (local server URL, default
`http://127.0.0.1:8080`), `AIDEV_BIN_DIR` (where wrappers go),
`AIDEV_APOGEE_HOME` (config home), `AIDEV_SERVER` (start lane).

After install, start the team from any project folder:

```bash
aidev
aidev ~/path/to/project
```

The installed app has its own config at
`~/.local/share/aidevtool/apogee-home/config.yaml` and its own sessions.
To refresh the bundled binaries from this PC, run `./make-bundle.sh`.

## Start (from the source folder)

```bash
cd ~/path/to/project
start-team.sh
```

That opens apogee on the current folder. You can also name the folder:

```bash
start-team.sh ~/path/to/project
```

From the repo folder, `./start-team.sh` does the same. Run from `~`, it opens
the app folder itself. The script checks `AIDEV_ENDPOINT` (default
`http://127.0.0.1:8080`) and starts `llama-server` only when nothing answers
there. The model log is at
`${XDG_STATE_HOME:-$HOME/.local/state}/aidevtool/llama-server.log`; override
it with `AIDEV_LLAMA_LOG`. On a PC with a different GPU backend, set
`AIDEV_LLAMA_ARGS` to replace the default llama-server arguments. It reads
`ABACUS_API_KEY` from the environment, the credentials file, or `~/.bashrc`.

If the shell says `start-team.sh: command not found`, run `source ~/.bashrc`
or open a new terminal.

## New project: brief, design, plan

Each project has a central brief, `PROJECT.md`, in its root. It states the
goals, users, scope, constraints and acceptance criteria. apogee loads
`AGENTS.md` and `PROJECT.md` from the project root into every session.

Start a project like this:

```bash
mkdir -p ~/SoftwareProjects/my-app
cd ~/SoftwareProjects/my-app
start-team.sh
```

A short summary of all commands is in `COMMANDS.md` (repo root and installed
app folder).

### Auto mode and stop

Use `aidev --auto` to start in Auto mode. Writes and commands run without
approval prompts, fenced to the project folder. The lead states what it is
about to do and continues without asking permission for steps in the plan.
It asks only for scope changes, destructive actions, secrets or real design
choices. It also delegates hard planning and review to the `abacus` lane
itself (`sub_agent` with `run_on: "abacus"`), after you agree once to cloud
use. You do not need to type `/server`.

- Stop a run: press `Esc` `Esc`.
- Revert the last exchange: `/undo` (or `apogee undo <session-id>` for an
  unattended run).
- Leave Auto mode: `Shift+Tab` cycles the mode.

Inside apogee:

1. `/project-plan <your idea>` — the lead reads `PROJECT.md` if it exists, or
   creates it from `templates/PROJECT.md`. It asks you focused questions with
   the question tool, writes `PROJECT.md`, and asks you to confirm it. Then it
   writes `DESIGN.md` with the architecture, codebase design and an
   implementation plan, and asks you to approve that too.
2. `/team-build <task>` — the team implements the plan: explore, plan, edit on
   the local lane, test, review, report.
3. `/team-review "src/**/*.py"` — parallel review: one helper per
   file, an adversarial verifier, one merged `report.md`.

Other commands inside apogee:

- `/server abacus` / `/server workstation` — move the main session between
  lanes if you want that. The lead delegates to `abacus` by itself when needed.
  `/sub-agents-server` picks the default delegation lane (default `abacus-low`).
- `/bg /team-review "src/**/*.py"` — run the review in the background.
- `/show-ui` — find the current UI and open it in your browser for review.
- `/share` — open an image or document for you, or read one you shared.
- `/usage` — show this session's cost per agent and sub-agent in USD.

The start script prints credits left and total tracked spend. Run
`team-status.sh` at any time to see them again. The apogee footer shows this
session's spend, and the side panel pins the usage section. The local
`workstation` lane is free. Cloud lanes use Abacus credits.

## Show the UI at each stage

When a task changes a UI, the lead opens it for you and asks for feedback
before the next task. You can also open a preview yourself in any terminal:

```bash
show-ui.sh http://127.0.0.1:5173        # running web app
show-ui.sh path/to/page.html            # static HTML file
show-ui.sh --serve path/to/site         # serve a folder locally and open it
show-ui.sh --stop                       # stop the local preview server
```

The preview server binds to `127.0.0.1` only. It writes no files. The user
can also start the team again later; credits and spend print at each start.

## Share images and documents

Show an image, screenshot, PDF or document in your viewer:

```bash
share.sh ~/Pictures/screenshot.png
share.sh reports/review.pdf notes.txt
```

Give a file to the team (it copies the file into `shared/` in the current
project):

```bash
share.sh --to-team ~/Documents/spec.pdf
share.sh --inbox                # open the project shared/ folder
```

You can also drop files into `shared/` in the project root yourself. Never
share secrets, API keys or private files. Files are not uploaded anywhere.

Headless (for scripts):

```bash
apogee headless --recipe team-review "scope=src/*.py" --no-save
```

## Files

- `AGENTS.md` — the team rules (lanes, workflow, safety rules). This is not
  the project brief; the brief is `PROJECT.md` in each project.
- `templates/PROJECT.md` — the project brief template.
- `templates/DESIGN.md` — the architecture, codebase design and plan template.
- `skills/` — team skills: `project-plan`, `team-build`, `team-review`,
  `show-ui`, `share`. `start-team.sh` copies them into the apogee home's
  `skills` folder at each start, so they work in any workspace. apogee
  ignores symlinked folders there, so the copies are real files.
- `install.sh` — one-command installer and first-run setup.
- `launcher.sh` — installed as the `aidev` launcher.
- `setup.sh` — asks for the Abacus API key, checks it and saves it.
- `config.yaml.template` — the app's apogee config template.
- `bundle/` — bundled `apogee` and `llama-server` binaries and libraries.
- `make-bundle.sh` — refreshes `bundle/` from this PC.
- `start-team.sh` — starts the team, on your `PATH`. It prints credits and
  tracked spend at each start.
- `team-status.sh` — prints Abacus credits left and total tracked cloud spend.
  It reads the API key from the environment, the app credentials file or
  `~/.bashrc`.
- `show-ui.sh` — opens a URL, HTML file or static folder in the browser.
- `share.sh` — opens an image or document, or copies files to `shared/`.
- `demo/` — two small Python files with made-up bugs, only for testing
  `/team-review`. Delete it when you do not need it.
