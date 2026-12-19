# Changelog

All notable changes to AIDevTool are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/).
When you commit a change that users can see, add a line under `Unreleased`.
At a release, move those lines under a new version heading with the date and
name the commit range, for example `git log v0.1.0..v0.2.0 --oneline`.

## [Unreleased]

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
