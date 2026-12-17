# Handover: continue Tiller on a Windows PC

For whoever continues this work on Windows, with or without a coding assistant. Date: 17 December 2026, version 0.1.0, branch `tiller`.

Short version to print or read on a phone: [SUMMARY.pdf](SUMMARY.pdf).

**Tiller is not ready for release.** It passes its automated tests on Windows Server 2022 and 2025. It has never run on Windows 10 or 11, and that is the next job.

## 1. Where things stand

| Part | State |
| --- | --- |
| Automated Windows cases | 32 of 33 pass on both servers ([run](https://github.com/nikshith-nooka/tiller/actions/runs/49967494588)). One is blocked: the installers are not signed |
| Known failures | None open in the automated tests |
| Windows 10 and 11 | Nothing has run. All 117 cases are open |
| Cases by hand | 0 of 84 done: voice, several displays, everyday apps, attacks with real AI models, long use |
| Real AI providers | Never tried. They need your own key |
| Pull request to Freefall | [#1321](https://github.com/walidboulanouar/freefall/pull/1321) is open. Its text is out of date: see [PULL_REQUEST_1321.md](PULL_REQUEST_1321.md) |

Expect new failures on Windows 10 and 11. Finding them is the point.

## 2. Set up the PC

Use a **test computer or a spare Windows account** with nothing private open. The checks install and remove Tiller, move the mouse and take pictures of the whole desktop.

1. In PowerShell, install the tools. The last one is large and asks for administrator rights.

   ```powershell
   winget install Git.Git
   winget install Python.Python.3.13
   winget install OpenJS.NodeJS.LTS
   winget install Rustlang.Rustup
   winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
   ```

2. Open a **new** PowerShell window and get the code. The last two lines keep your private email address out of the commits.

   ```powershell
   git clone https://github.com/nikshith-nooka/tiller.git
   cd tiller
   git config user.name "nikshith-nooka"
   git config user.email "274051408+nikshith-nooka@users.noreply.github.com"
   ```

Node must be version 24 or newer. The check script installs everything else.

## 3. Find out what fails

```powershell
powershell -ExecutionPolicy Bypass -File desktop\validation\check.ps1
```

This runs every test suite, builds the installers and runs the 33 automated cases. Expect an hour or more the first time. Do not touch the mouse or keyboard during the last step.

It goes on after a failure. At the end, open the `SUMMARY.md` it names, in a new folder under `artifacts\windows-check`. It shows:

- each step with PASS, FAIL or NOT RUN
- for each failure, the important lines, the log, and the command to run it again
- each Windows case that did not pass, with what was expected and what happened

**WIN-INSTALL-002 stays BLOCKED** until there is a signing certificate. That is expected.

The installer cases refuse to run if Tiller was ever installed for this Windows account. Uninstall it and delete `%APPDATA%\Tiller` first. This removes its settings, history and keys.

## 4. Fix, check again, push

1. Take the first failure in `SUMMARY.md`. A failed setup or build often causes the later ones.
2. Decide whether Tiller or the test is wrong. Both have happened.
3. Run only that part again:

   | To repeat | Command |
   | --- | --- |
   | One step | `powershell -ExecutionPolicy Bypass -File desktop\validation\check.ps1 -Only units` (names: `-List`) |
   | The Windows cases | the same with `-Only cases`. They use the installers in `desktop\release`, so run `-Only build,cases` after changing the app |
   | One real Windows test | `$env:FREEFALL_WINDOWS_E2E="1"`, then in `clients`: `cargo test -p freefall-windows --test e2e_windows -- --exact NAME --test-threads=1 --nocapture` |

4. Run the whole check once more without `-Only`.
5. Commit and push to `tiller`. GitHub then repeats everything on both servers in about half an hour: [Desktop workflow](https://github.com/nikshith-nooka/tiller/actions/workflows/desktop.yml). Changes to documents alone do not start it.

### Where to look

| What fails | Start here |
| --- | --- |
| Reading buttons and fields | `clients/windows/src/win/ax.rs`, and `clients/core/src/offthread.rs` for apps that hang |
| Picture of the screen, hidden apps | `clients/windows/src/win/capture.rs` |
| Clicks, typing, held keys | `clients/windows/src/win/input.rs`, `clients/windows/src/keys.rs` |
| Esc twice, the user taking over | `clients/windows/src/win/monitor.rs`, `clients/core/src/session.rs` |
| A risky action was not asked about, or a harmless one was | `clients/core/src/floor.rs`, `src/freefall/safety` |
| Windows, settings, questions, history | `desktop/src/main`, `desktop/src/renderer` |
| Installers | `desktop/scripts/stage.mjs`, `desktop/scripts/verify-windows.ps1` |

How the parts work together: [WINDOWS_ARCHITECTURE.md](WINDOWS_ARCHITECTURE.md). Why they are strict: [SECURITY_DESIGN.md](SECURITY_DESIGN.md).

### Traps already found on Windows

- An empty input (`NUL`) counts as a terminal, so a program can wait forever for an answer.
- `tar` in Git Bash is not the `tar` of Windows.
- Windows PowerShell started from PowerShell 7 loads the wrong modules. The scripts clear `PSModulePath` for that reason.
- In PowerShell, a called block sees the variables of its caller. A name used twice broke a check.
- COM must stay open until the program ends, or screen capture crashes at random.
- Another window can lie over the test window. Tiller then refuses to click, and it is right to.

## 5. The cases by hand

Do section 3 first, without failures. The installer cases must run before Tiller is installed.

1. Install Tiller from `desktop\release\Tiller-Setup-0.1.0-x64.exe`.
2. Continue in the results folder of that check. `FOLDER` is its date and time.

   ```powershell
   powershell -ExecutionPolicy Bypass -File desktop\validation\validate.ps1 -Out artifacts\windows-check\FOLDER\cases
   ```

   It shows one case at a time, asks what happened and keeps the evidence. **Q** stops; the next run continues there. More about it: [WINDOWS_TEST_CASES.md](WINDOWS_TEST_CASES.md).
3. Start with the cases for stopping, modes and attacks.
4. Put the results into the report. Give the file from each PC:

   ```powershell
   cd desktop
   node validation/report.mjs ..\artifacts\windows-check\FOLDER\cases\test-results\results.json
   ```

One results folder belongs to one Windows version and one commit. After a fix, run the check again and continue in its new folder.

**This repository is public.** Look through every picture, recording and log before you commit it. Type API keys only into Tiller or where `check_provider.py` asks, never into a file or a command.

## 6. Rules to keep

- **Windows results come from Windows.** A pass on a server or a Mac does not count for Windows 10 or 11. Without evidence a case is "not tested".
- **No test is deleted, skipped or weakened** to get a pass.
- **The AI model can never approve its own action.** Every action goes through both checks, and risky ones ask the user.
- **Private mode never falls back** to the whole screen. If it cannot show one app only, it stops.
- **Esc twice always works,** and nothing that was interrupted starts again by itself.
- **No keys** in code, logs, pictures or commits.
- **Commits** are by `nikshith-nooka` only, without other names or tool credits.

## 7. What is left

1. Run section 3 on Windows 11, then on Windows 10, and fix what fails.
2. Do the 84 cases by hand, with evidence.
3. Try at least one AI provider with a real key.
4. Update the text of the pull request and make it a draft.
5. Get a code-signing certificate. Without it, Windows warns every user.
6. Have security professionals review it before a public release.

What each release step needs: [WINDOWS_RELEASE_READINESS.md](WINDOWS_RELEASE_READINESS.md). Open problems: [WINDOWS_KNOWN_ISSUES.md](WINDOWS_KNOWN_ISSUES.md) and [WINDOWS_SECURITY_AUDIT.md](WINDOWS_SECURITY_AUDIT.md).

The pull request has its own branch, `windows-desktop-app`, in [nikshith-nooka/freefall](https://github.com/nikshith-nooka/freefall). It starts from a newer Freefall, so fixes made here must be copied over: `git cherry-pick` there, after fetching this repository.

## 8. With a coding assistant

Claude Code reads [CLAUDE.md](../CLAUDE.md) by itself when you open the `tiller` folder. It tells Claude to warn you before anything risky and to wait for your yes. Other assistants must be told to read it. Then paste:

> Read CLAUDE.md and docs/HANDOVER.md and follow their rules. Give me the warnings first. After my yes, run desktop\validation\check.ps1 on this Windows test PC, read the SUMMARY.md it writes, and fix the failures one at a time at their cause. After each fix run the affected step again, and at the end the whole check. Do not weaken tests or safety checks. Tell me what still fails and what only I can test by hand.
