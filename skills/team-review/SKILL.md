---
id: team-review
displayName: Team Review
summary: Parallel multi-agent code review — one helper per file, an adversarial verifier per file's findings, one merged report.
description: >-
  Use to review a set of files with the agent team. A recipe: each file is
  reviewed by a fresh helper, each result is checked by an adversarial
  verifier, and a merge helper writes one prioritized report.
inputs:
  - name: scope
    default: "**/*.py"
    description: workspace glob of the files to review, for example "src/**/*.py" or "demo/*.py"
recipe:
  - name: review
    kind: fanout
    over:
      files: "{scope}"
    prompt: prompts/review.md
    tools: [read_file, grep, find_files, list_dir, write_file]
    returns:
      bugs: int
      verdict: "clean|issues"
  - name: verify
    kind: verify
    from: review
    task: "Check each reported bug against the actual file. Refute any finding that cannot be triggered in the code as written."
  - name: report
    kind: merge
    from: review
    prompt: prompts/merge.md
---

# Team Review

A parallel review recipe. Start it with `/team-review <glob>`, for example
`/team-review "src/**/*.py"`.

What it does:

1. **review** — one fresh helper per matched file. It reads the file, looks
   for real bugs (wrong logic, data loss, security holes, bad error handling,
   missing risky tests), writes its detail to `{out}`, and returns `bugs` and
   `verdict`. The helper may only read files and write its detail file.
2. **verify** — one adversarial helper per item. Its job is to refute the
   reported bugs against the actual file.
3. **report** — one merge helper writes `report.md` with the confirmed
   findings in severity order, and drops what was refuted.

The report path is printed on the `report:` line when the workflow ends.
