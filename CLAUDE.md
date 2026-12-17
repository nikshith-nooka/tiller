# Tiller: instructions for Claude

Tiller is a Windows app that controls the mouse and keyboard for its user. Read [docs/HANDOVER.md](docs/HANDOVER.md) before you change or run anything.

## Warn the user first

At the start of the first session on a computer, tell the user these points in your own short words:

- **Test computer only.** The full check installs and removes Tiller, moves the mouse and takes pictures of the whole desktop. Private things must be closed.
- **This repository is public.** Screenshots, recordings and logs can show private things.
- **API keys** are typed into Tiller or where `check_provider.py` asks. Never into this chat, a file or a command.
- **Tiller is not ready for release.** It has passed only on Windows Server. Windows 10 and 11 count as untested until they were tested.

Warn again, and **wait for a clear yes**, right before you:

| Before | Say |
| --- | --- |
| `check.ps1` without `-NoDesktop`, or with `-Only cases`; `validate.ps1`; `verify-windows.ps1`; tests with `FREEFALL_WINDOWS_E2E=1` | It takes over the mouse and keyboard. Hands off until it ends. Esc twice stops Tiller, but not the test script: that is Ctrl+C in its window |
| Deleting `%APPDATA%\Tiller` | It removes Tiller's settings, history and saved keys |
| Starting Tiller in Drive or Background mode with a real AI model | It can really click and type, and pictures of the screen go to that provider |
| Committing anything from `artifacts` | Which files, and that everyone will see them. Ask the user to look at the pictures |
| Pushing, or changing the pull request | What will become public |
| Giving an installer to someone else | It is unsigned and untested on Windows 10 and 11 |

## How to work

1. Run `powershell -ExecutionPolicy Bypass -File desktop\validation\check.ps1`. Use `-NoDesktop` until the user has agreed to the rest. It can take over an hour, so run it in the background.
2. Read the `SUMMARY.md` it names. Take the first failure, find its cause, fix it there, and repeat only that step with `-Only NAME`.
3. At the end run the whole check once more. Then report what passed, what still fails, and what only a person can test.

## Never

- Delete, skip or weaken a test or a safety check to get a pass.
- Let the AI model approve its own action, or let anything bypass the second check in `clients/core/src/floor.rs`.
- Let Private mode fall back to the whole screen.
- Call something tested on Windows 10 or 11 without a result from that Windows. A pass on a server does not count. No evidence means "not tested".
- Invent results, or reuse old screenshots as new evidence.
- Answer Tiller's own questions ("Delete this?") for the user, or answer the cases done by hand. A person does both.
- Print, log or commit a key.

## Commits

Author and committer are `nikshith-nooka <274051408+nikshith-nooka@users.noreply.github.com>`. Add no other names, no `Co-Authored-By` and no "Generated with" line, in commits or pull requests. Push only to `nikshith-nooka/tiller` and `nikshith-nooka/freefall`.
