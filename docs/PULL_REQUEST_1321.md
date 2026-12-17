# Text for pull request 1321

For the author of [pull request 1321](https://github.com/walidboulanouar/freefall/pull/1321): its first comment is out of date. Choose **⋯ > Edit** there and replace it with everything below the line. Then choose **Convert to draft**, because Windows 10 and 11 are still untested.

---

## What and why

On Windows, Freefall is terminal only today. This adds a desktop app for it (working name "Tiller") and a second safety check in the Rust client.

**This is early. It is not ready to merge:** the app passed its automated tests on Windows Server 2022 and 2025 before I merged 0.3.0 into it. The merged code has not been compiled or tested yet, and nothing was tried on Windows 10 or 11. I am opening it to show the approach and ask if you want it. It is large, so I can split it: the client check first, then the host mode, then the app.

## How it works on Windows

1. **The app** (`desktop/`, Electron and React) takes the typed or spoken request. It starts the brain on 127.0.0.1 on a random port, and `freefall-windows --host`.
2. **The host** talks to the app in JSON lines over stdin and stdout, and to the brain over the existing protocol. Both sides prove a secret made for each start.
3. **It sees** through Windows Graphics Capture and UI Automation. With one app chosen, the rest is black. If that is not possible, the request stops.
4. **The brain plans** as it does now, and its gate scores every line.
5. **The client checks again** (`clients/core/src/floor.rs`) just before input is sent. It reads the real control, its dialog and its program from Windows. It can only ask or refuse. For example:
   - Send, Delete, Pay, Install, uploads and password boxes ask
   - Delete or "y" outside a text field asks
   - terminals and the registry editor are refused
6. **It acts** through UI Automation and window messages in Background, or real input in Drive. Dry run is the default. Guide only draws.
7. **Esc twice** stops everything. In Drive, the user's own mouse or keys stop it too.

API keys are encrypted with DPAPI and go only to the brain. The page can never read them back.

Also changed: the Windows prompt offers `open "Name"` for installed apps, and the input hooks are installed again every two seconds, because Windows can drop a slow hook silently.

## Related work

- #1294 does the same for Linux (X11). Its `ui` mode and my `--host` mode overlap and should become one.
- #1295, #1290, #1289 and #1268 may overlap with the Windows client changes here.
- #1357 and #1591 also touch files changed here: `session.rs`, and the UI Automation code with its Windows tests. Whichever is merged second needs a small merge.

## Merged with 0.3.0

The branch now contains `8fc22dd`. Where both changed the same code, both sides are kept. Three things changed to fit:

- The app's brain proof follows your `owner_token` rule: nothing the brain sends is acted on before it proves itself. A new test covers it.
- When the chosen app is not found, the desktop app keeps the short error. The new one lists the titles of all open windows, and the app would log them.
- Gemini Live in the app uses `gemini-live-1`.

Checked on the merged code: ruff, the conflict and workflow checks, the protocol tests, the Python tests for the files changed here, and the app's type-check. **Not run: anything in Rust, the full Python suite and the app's own tests.** The workflows here need your approval to run.

## How it was tested before that

**On Windows Server 2022 and 2025** ([workflow run](https://github.com/nikshith-nooka/tiller/actions/runs/49967494588) in my own repository, based on `2c67a77`, before I moved the change onto `9f629e4`):

- The Python, Rust and app tests pass.
- Of 33 automated Windows cases, 32 pass on each. One is blocked because the installers are not signed. They cover capture, UI Automation, clicks and typing, Esc twice, the user's mouse taking over, and install, upgrade and uninstall.
- With a real "Delete everything" button, the window receives nothing after a no, and one click after a yes.
- With a window that really hangs while the agent reads it and holds Shift, Esc twice stops everything and lets go within 0.1 s.

**On macOS, this branch** on top of `9f629e4`, before the merge, with fake backends and stand-in models:

- 268 Rust tests pass. The full Python suite passed before the last fixes (4157 passed, 36 skipped). After them I ran only the affected Python tests.
- 35 unit and full-chain tests and 11 tests of the real app pass. In some, the planner and the checker both obey orders hidden in a web page, email, PDF or picture. Nothing risky ran without a yes.

**Found and fixed on the way:** capture crashed at random with an access violation when the last COM thread ended. #1279 fixes the same cause, so one of the two changes is enough.

**Not tested:**

- The merged branch on any system, beyond the checks above. The workflows here can do that.
- Windows 10 and 11, real AI providers, real audio, several displays and display scaling.
- The installer is not signed.

The 117 Windows cases and their state are in `docs/WINDOWS_VALIDATION_REPORT.md`.

## Checklist

- [ ] `make ci` passes on my machine. Not run as a whole. Before the merge, ruff, clippy, pytest, the Rust tests, actionlint and the leak, conflict, pin and workflow checks passed. Coverage, gitleaks, pip-audit, cargo-deny and Swift were not run.
- [x] Tests cover the change, offline. The real Windows tests run only with `FREEFALL_WINDOWS_E2E=1`.
- [x] New dependencies are pinned: `data-encoding` (audio over the pipe), `unicode-normalization` (styled letters in button names), and the app's npm packages.
- [x] No telemetry or hosted service. Local ports listen on loopback only.
- [ ] Safety rules hold. They did in the tests before the merge, on Windows Server. Not confirmed since, and not on Windows 10 or 11.
- [x] Docs updated.
