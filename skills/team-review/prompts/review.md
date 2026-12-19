Review the file `{item}` for real defects.

Read `{item}` with read_file. Look only for issues that can actually bite:
wrong logic, data loss or corruption, security holes, missing error handling,
resource leaks, concurrency bugs, and missing tests on risky paths.

Ignore style, naming, formatting and speculation.

For each finding, write four lines in `{out}`:
- Where: `{item}:<line>`
- What: the defect in one sentence
- When: the trigger and the consequence
- Fix: the smallest change that removes it

If the file has no real bugs, write "No findings." to `{out}`.

Then end your turn by calling the `finish` tool with:
- status: `ok`
- summary: one line of at most 20 words
- bugs: the number of findings you wrote
- verdict: `clean` when bugs is 0, otherwise `issues`
