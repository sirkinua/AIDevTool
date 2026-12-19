---
id: show-ui
displayName: Show UI
summary: Show the current UI (running app, static HTML or mock) to the user in the browser at this stage.
description: >-
  Use when a UI exists or was just changed, or when the user asks to see the
  app, page or screen. Finds the running app or UI file and opens it for the
  user, then asks for feedback.
triggers:
  - show ui
  - show me the ui
  - show the app
  - open the preview
  - preview this
---

# Show UI

Your job in this run is to show the user the current UI. Do not write new
application features unless the user asks.

1. **Find the current UI.**
   - Read `DESIGN.md` and check the workspace for a web app, desktop app or
     static page.
   - If a dev server is already running, check it with `terminal`:
     `curl -fsS -m 2 http://127.0.0.1:<port>/ >/dev/null`. Common ports are
     3000, 5173, 8000, 8080, 8501.
2. **Show it.**
   - Running app: run `show-ui.sh http://127.0.0.1:<port>` with `terminal`.
   - Static HTML/ SVG file: call `present_document` with that file, or run
     `show-ui.sh <path>` with `terminal`.
   - Directory with static files: run `show-ui.sh --serve <dir>` with
     `terminal`. This starts a local server and opens the browser.
   - Desktop app: start it on `workstation` (local display) and tell the user
     it is open.
   - If the app needs a build or start step first, run it on `workstation`,
     wait until it answers, then show it.
3. **Ask for feedback.**
   - Say in one or two sentences what stage this is and what to look at.
   - Use `ask_user` to ask: looks good / change something / stop.
   - If the user asks for changes, record them and tell them to continue the
     build. Do not guess that the UI is correct without showing it.

Never start a server or send files to the cloud lanes (`abacus-low`, `abacus`)
for this. Run servers locally on `workstation` only. Do not expose a preview
server to the network; `show-ui.sh --serve` binds to `127.0.0.1` only.
