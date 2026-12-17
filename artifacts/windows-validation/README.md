# Evidence from Windows

**No evidence is stored here yet.** Tiller has run only on Windows Server in GitHub's workflow, which keeps its results as a download of each [run](https://github.com/nikshith-nooka/tiller/actions/workflows/desktop.yml). Nothing was collected on Windows 10 or 11.

`desktop/validation/validate.ps1` fills them on a Windows test computer. It also writes `EVIDENCE_MANIFEST.csv` (test ID, file, type, size, SHA-256) and `SHA256SUMS.txt` here. How to run it: [WINDOWS_TEST_CASES.md](../../docs/WINDOWS_TEST_CASES.md).

| Folder | What goes there |
| --- | --- |
| `screenshots` | `WIN-SCREEN-006_2026-12-16_14-30-00.png` |
| `screen-recordings`, `audio` | Recordings, named the same way |
| `logs` | Output of each test, and Tiller's own log after each case |
| `test-results` | `results.json`, with every field of every case |
| `performance` | CPU and memory every 5 seconds, start times |
| `reports` | `results.html`, to read in a browser |
| `metadata` | The computer, Windows version, program versions and git commit |

Pictures here can show a whole desktop. Look through them before you share or commit them.
