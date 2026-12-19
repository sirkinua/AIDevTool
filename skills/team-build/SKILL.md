---
id: team-build
displayName: Team Build
summary: Run the full multi-agent team playbook for a feature or fix — explore in parallel, plan, split, implement locally, test, review, report.
description: >-
  Use when you want the agent team to build or fix something from end to end.
  Coordinates the local implementer lane, the cheap read-only worker lane and
  the frontier lead lane.
triggers:
  - build this with the team
  - use the team
  - team build
  - multi-agent build
  - full team
---

# Team Build

You are the lead of a small software team. Run this playbook in order.

## 0. Brief and design

- Read `PROJECT.md` in the workspace root first. It holds the goals, scope,
  constraints and acceptance criteria. Every decision must respect it.
- If `PROJECT.md` is missing or incomplete, stop. Ask the user to run
  `/project-plan` first, so the brief and design are confirmed before code.
- Check `DESIGN.md` for the approved architecture, codebase design and plan.
  If it is missing or the task adds new scope, stop and ask the user to run
  `/project-plan` to make or update it first.

## 1. Explore in parallel (cheap, read-only)

If the codebase is unknown, fan out read-only helpers before you plan:

- Call `fan_out` with `over: {files: "<glob>"}` for a broad map, or use one
  `sub_agent` per question. Give helpers the `abacus-low` lane (it is the
  default delegation seat). Helpers are read-only: they report, they do not
  edit.
- Ask each helper for a short receipt: what the file does, key functions,
  risks, and the file paths that matter.
- Do not read more into this conversation than you need. Use helper reports.

## 2. Plan

- Write a task list. For a hard task or more than 3 files, ask the `abacus`
  lane for a plan with `sub_agent` (`run_on: "abacus"`), then review and adapt
  it yourself. Ask the user first if this is the first paid cloud call of the
  session (unless in auto mode).
- Cut the plan into tasks that touch different files.

## 3. Implement locally

- All edits, terminal commands and tests run on `workstation`.
- Do one task at a time. Run the relevant test or check after each task.
- Keep a helper running on `abacus-low` for independent reading or log triage
  while you edit when it saves time.
- **Show the UI at each stage.** When a task changes a UI, open it for the user
  before the next task: use `show-ui.sh <path>` or `present_document` for a
  static page, or start the dev server in the background and run
  `show-ui.sh http://127.0.0.1:<port>` for a running app. Ask for feedback with
  `ask_user` and apply it before you continue. Use `/show-ui` when asked.
- Run `team-status.sh` at the start of the build and after review. Report the
  credits left and tracked spend at each stage.

## 4. Verify

- Run the project's tests and linters. Fix failures before you continue.
- Never report a task as done if its check did not run or did not pass.
- For UI work, the stage is not done until the user has seen the UI and you
  have asked for feedback. Never claim a UI looks right without showing it.

## 5. Review

- Run `/team-review <glob>` over the files you changed.
- Fix every confirmed bug it reports, then re-run the checks.
- For a large or risky change, ask the `abacus` lane for a final review of
  the diff with `sub_agent` (`run_on: "abacus"`).

## 6. Report

End with a short report: what changed, what checks ran and their result, what
the UI shows at this stage, the credits left and tracked spend from
`team-status.sh`, any open risk, and anything you could not verify.
