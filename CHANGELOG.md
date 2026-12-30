# Changelog

All notable changes to AIDevTool are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/).
When you commit a change that users can see, add a line under `Unreleased`.
At a release, move those lines under a new version heading with the date and
name the commit range, for example `git log v0.1.0..v0.2.0 --oneline`.

## [Unreleased]

### Added
- `qwen4-progress.sh` shows a live progress bar for the Qwen4 model
  download.
- `aidev --auto` starts the team in Auto mode: writes and commands run
  without approval prompts, fenced to the workspace. Stop with `Esc` `Esc`;
  revert with `/undo` (or `apogee undo <session-id>` for unattended runs).

### Changed
- The lead now delegates hard planning, deep debugging and final review to
  the `abacus` lane itself with `sub_agent` (`run_on: "abacus"`), instead of
  asking the user to type `/server abacus`. Cloud use is still asked once per
  session unless Auto mode is on.
- The team rules tell the lead to proceed without asking permission for
  approved plan steps and to state each action. `ask_user` is kept for scope
  changes, destructive actions, secrets and design choices.
- `skills/project-plan` tells the lead to write assumptions into `PROJECT.md`
  in unattended runs instead of asking questions.
- The project folder moved from `~/AIDevTool` to `~/SoftwareProjects/AIDevTool`.
  Nothing in the code or docs assumes that path.
- `install.sh` now puts wrappers for `start-team.sh`, `team-status.sh`,
  `show-ui.sh` and `share.sh` in `~/.local/bin` (or `AIDEV_BIN_DIR`). The
  source folder no longer needs to be on `PATH`.
- `install.sh` no longer has a fixed model path. It uses `--model`,
  `AIDEV_MODEL`, an existing `model_path`, `model/*.gguf`, or downloads the
  default model into the app folder. `AIDEV_MODEL_BASE_URL`,
  `AIDEV_MODEL_NAME`, `AIDEV_ENDPOINT` and `AIDEV_BIN_DIR` override the
  defaults.
- The default local model is now Qwen4-35B-A3B Q4_K_M (3-part split, about
  34 GB) from the `ggml-org` Hugging Face repo, plus the MTP draft model
  `mtp-Qwen4-35B-A3B-Q4_0.gguf` for speculative decoding. `install.sh`
  downloads all parts; `AIDEV_MODEL_BASE_URL` replaces `AIDEV_MODEL_URL`.
- `start-llama.sh` defaults now target Qwen4-35B-A3B: 22 expert layers
  in RAM (`--n-cpu-moe 22`), `-fit off`, and the MTP draft model when
  `mtp-Qwen4-35B-A3B-Q4_0.gguf` sits next to the model. It uses the
  bundled `llama-server` when present and waits up to 180 seconds for
  the server to start.
- `start-llama.sh` no longer has a fixed model path, log path or port:
  `AIDEV_MODEL`, `AIDEV_ENDPOINT`, `AIDEV_HOST`, `AIDEV_LLAMA_ARGS`
  (replaces the built-in GPU/server arguments), and `AIDEV_LLAMA_LOG`
  override them. The default log is in `XDG_STATE_HOME` or
  `~/.local/state/aidevtool/`.
- `start-team.sh` and `team-status.sh` use the app's `apogee-home` when it
  exists; `AIDEV_SERVER` selects the start lane.
- `config.yaml.template` takes the local endpoint from `AIDEV_ENDPOINT`
  at install time.
- Docs use generic paths and describe the new environment options.

### Removed
- The fixed `~/AIDevTool` PATH line in `~/.bashrc` was removed.

## [0.1.0] - 2026-12-19

### Added
- Multi-agent team on apogee with three lanes: local `workstation`
  (Qwen3-14B), cheap cloud `abacus-low` helpers, and cloud `abacus` lead.
- Team rules in `AGENTS.md` and per-project brief in `PROJECT.md`.
- Skills: `project-plan`, `team-build`, `team-review`, `show-ui`, `share`.
- Standalone app installer: `install.sh`, bundled binaries, API key setup,
  and local model download.
- `aidev` launcher and `start-team.sh` with local llama-server startup.
- Custom `aidev` color scheme: dark grey with lime green accents.
- Custom footer layout: host, model, mode, spend, workspace, git.
- `aidev` subcommands: `plan`, `build`, and `review` on the headless harness.
  Options: `-C/--workspace`, `--server`, `--local`, `--turns`, `--json`.
- `CHANGELOG.md`.

### Fixed
- `team-review` review helpers can now write their `{out}` detail files.
  `write_file` is enabled on `abacus-low` for this, and the recipe limits
  the helper to read tools plus `write_file`.
- `aidev plan`, `build`, and `review` sync the installed skills before they
  run.
- `aidev build` no longer asks the model to run `team-status.sh` (it is not
  in the project folder).
