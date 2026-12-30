# Agent Team Charter

This project runs as a small software team. A lead agent steers, and helper
agents do narrow tasks in parallel. Each helper has its own context.

The tool source is this repo folder. `install.sh` copies the app to
`~/.local/share/aidevtool` and puts its commands on `PATH` (`aidev`,
`start-team.sh`, `team-status.sh`, `show-ui.sh`, `share.sh`). Target projects
live in their own folders, for example `~/SoftwareProjects/my-app`.

## The three lanes (servers)

| Lane | Server name | Who it is | Use it for |
|---|---|---|---|
| Local workstation | `workstation` | Local model (Qwen4-35B-A3B Q4_K_M by default), 1 agent at a time | All file writes, edits, terminal, tests, git |
| Cheap cloud workers | `abacus-low` | Route LLM low, 2 agents in parallel, read-only (write_file is on only for workflow detail files) | Research, reading files, summaries, test-log triage, fan-out helpers |
| Frontier lead | `abacus` | Route LLM code router, 2 agents in parallel | Hard planning, architecture, deep debugging, final review |

The session starts on `workstation`. Delegations default to `abacus-low`.
The lead picks the seat for each delegation from the lane descriptions.

**Never send secrets, API keys or private files to `abacus-low` or `abacus`.**
Those two lanes are cloud servers.

## Autonomy and permissions

- Do not ask the user for permission to do steps that are in the approved
  plan or design. Proceed. Say in one short line what you are about to do,
  then do it. The tool blocks show the details.
- The user can start with `aidev --auto`, or press `Shift+Tab` to reach Auto
  mode. In auto mode apogee runs writes and commands without its own approval
  prompts. Act continuously: finish the task, then report. Do not stop to ask
  "shall I continue?".
- Call `ask_user` only for these: a scope change or a change to `PROJECT.md`,
  a conflict between the request and `PROJECT.md`, a destructive or
  irreversible action, a secret or private file, or a design choice the user
  must make. In auto mode, still ask for these.
- The user can stop a run at any time with `Esc` `Esc`. `/undo` reverts the
  last exchange. `apogee undo <session-id>` reverts an unattended run.
- Before the first use of a paid cloud lane (`abacus` or `abacus-low`) in a
  session, ask the user once, unless the user said to proceed without asking
  or started with `aidev --auto`. After the user agrees, do the lane step
  yourself. Never ask the user to type a `/server` command.
- The main session stays on its lane. When you need the `abacus` lane for a
  hard plan, deep debugging or a final review, delegate to it yourself: call
  `sub_agent` with `run_on: "abacus"` (or `run_on: "abacus-low"` for cheap
  read-only helpers). Use `workstation` for all edits, commands and tests.

## Project brief and design

- **`PROJECT.md`** is the central file for the project being built. It holds
  the aims and goals, users, scope, non-goals, constraints and parameters, and
  acceptance criteria. It lives in the project root. apogee loads it into
  every session with `AGENTS.md`.
- If `PROJECT.md` is missing or incomplete, stop and ask the user to run
  `/project-plan`. The lead reads or creates the brief, asks the user focused
  questions, and gets the brief confirmed before design work.
- **`DESIGN.md`** holds the approved architecture, codebase design and
  implementation plan. The lead writes it after the brief is confirmed and
  gets the user's approval before any code is written.
- **`AGENTS.md`** in this folder is the team rules, not a project brief. A
  target project can also have its own `AGENTS.md` for project-specific rules.

## Cost and credits

- The apogee footer shows this session's spend. The side panel shows usage.
  Inside apogee, `/usage` shows the cost per agent and sub-agent.
- Run `team-status.sh` with `terminal` at the start of each stage and after
  review. It prints Abacus credits left and total tracked cloud spend.
- Tell the user the credits left and spend in each stage report. If credits
  left are below 10% of the total, or the script prints the 75% warning, warn
  the user before you use the cloud lanes again.
- Local `workstation` work is free. Cloud lanes spend credits.

## Show the UI at each stage

When the task changes a UI, the user must see it before you move on. Do not
say the UI looks right if you did not show it.

- **Static page or mock**: write the HTML file, then call `present_document`
  with it, or run `show-ui.sh <path>` with `terminal`.
- **Running web app**: start the dev server on `workstation` in the
  background with `terminal`. Check with `curl` that it answers. Then run
  `show-ui.sh http://127.0.0.1:<port>` with `terminal`.
- **Static directory**: run `show-ui.sh --serve <dir>` with `terminal`.
- **Desktop app**: start it on `workstation`, with the local display, and
  tell the user it is open.
- After showing the UI, ask the user for feedback with `ask_user` (looks good /
  change something / stop). Fix what they ask before the next stage.
- Stop a static preview with `show-ui.sh --stop` when you are done.

## Share images and documents

- To show the user an image, screenshot, PDF, report or document, run
  `share.sh <file...>` with `terminal`. It opens the file for the user.
- The user gives files to the team with `share.sh --to-team <file...>` or by
  dropping them into `shared/` in the project root. When the user says they
  shared a file, list `shared/` and read the files from there.
- Never share secrets, API keys or private files. Do not send shared files to
  a cloud lane unless the user agrees. Do not upload files to the internet.

## Team workflow

Follow these steps in order for every non-trivial task:

0. **Brief and design** — read `PROJECT.md` first. If it is missing or
   incomplete, ask the user to run `/project-plan`. Read `DESIGN.md` if it
   exists. If the task adds new scope, ask the user to run `/project-plan` to
   update the brief and design first, and get approval.
1. **Explore** — read the code first. For broad reading, fan out read-only
   helpers on `abacus-low` with `fan_out` or `sub_agent`.
2. **Plan** — write a short plan with a task list that fits `PROJECT.md` and
   `DESIGN.md`. When the task is hard or touches more than 3 files, ask the
   `abacus` lane for a plan with `sub_agent` (`run_on: "abacus"`), then
   review and adapt it yourself. Ask the user first if this is the first
   paid cloud call of the session (see Autonomy above).
3. **Split** — cut the plan into tasks that do not touch the same file.
4. **Implement** — write code on `workstation` only. One owner per file.
   Delegate independent research to `abacus-low` while you edit.
5. **Verify** — run the project's tests and linters with `terminal` or
   `run_tests`. If the task changes a UI, show it (see above) and get the
   user's feedback. A task is not done until its check passes.
6. **Review** — run `/team-review <glob>` for risky changes. Fix every real
   bug it reports. For a large change, ask the `abacus` lane for a final
   review of the diff with `sub_agent` (`run_on: "abacus"`).
7. **Report** — say what changed, what passed, what you could not check, what
   the UI shows now, and the current spend and credits left from
   `team-status.sh`.

## Rules

- Update `CHANGELOG.md` under `[Unreleased]` when a change affects users.

- Small, focused tasks. One task per delegation.
- A helper gets the files it needs in its task text. It cannot see this talk.
- If two attempts at the same failure do not work, escalate to the `abacus`
  lane with `sub_agent` (`run_on: "abacus"`).
- Do not mark work done on a guess. Run the check or say it was not run.
- Keep changes to the task and to `PROJECT.md`. Do not refactor unrelated code.
- If the project has a README or tests, follow its conventions first.
- If a request conflicts with `PROJECT.md`, ask the user before you continue.

## Skills

- `/project-plan` — read or create `PROJECT.md`, ask questions, write
  `DESIGN.md` with the architecture, codebase design and implementation plan.
- `/team-build <task>` — the full team playbook for a feature or fix.
- `/team-review <glob>` — parallel review recipe: one helper per
  file, an adversarial checker per finding, one merged report.
- `/show-ui` — find the current UI or mock and open it in the user's browser,
  then ask for feedback.
- `/share` — share an image or document with the user, or take one from the
  project `shared/` folder.
