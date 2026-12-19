---
id: share
displayName: Share
summary: Share images and documents between the user and the team.
description: >-
  Use when the user asks to share, send or open an image or document, or when
  the team has an image, screenshot, report or document to show the user.
triggers:
  - share file
  - share image
  - share document
  - open image
  - open document
  - show report
---

# Share images and documents

Use `share.sh` with `terminal`. Keep it local.

1. **Team to user.**
   - Run `share.sh <file...>` with `terminal`. It opens the image or document
     in the user's viewer and prints the path.
   - For a screenshot, report, PDF, diagram or text file, use the real path.
   - Then tell the user what to look at and ask for feedback with `ask_user`.
2. **User to team.**
   - The user can run `share.sh --to-team <file...>` or drop files into
     `shared/` in the project root. `share.sh --inbox` opens that folder.
   - When the user says they shared a file, list `shared/` and read the files
     from there. Copy a file into the workspace when needed.
3. **Rules.**
   - Never share secrets, API keys or private files. The cloud lanes
     (`abacus-low`, `abacus`) must not receive secrets.
   - Do not send shared files to a cloud lane unless the user agrees.
   - Do not upload anything to the internet.
