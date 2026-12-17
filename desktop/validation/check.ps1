<#
One command for everything that can be checked on a Windows computer without a
person: sets up the tools of this repository, runs every test suite, builds the
installers and runs the automated Windows cases. It goes on after a failure and
writes what failed, with the important lines and the logs, to SUMMARY.md.

    powershell -ExecutionPolicy Bypass -File desktop\validation\check.ps1

    -List              the steps and their names
    -Only units,app    only these steps (the setup always runs)
    -NoDesktop         leave out what installs Tiller and uses the real mouse

Use a TEST computer: the last step installs and removes Tiller and moves the
mouse. Do not touch mouse or keyboard meanwhile. Results go to a new folder in
artifacts\windows-check each time. Exit code 1 if anything failed.
Works in Windows PowerShell 5.1 and later. docs/HANDOVER.md says what to do next.
#>
param(
  [string]$Only = "",
  [string]$Out = "",
  [int]$IdleMinutes = 5,
  [switch]$NoDesktop,
  [switch]$List
)
$ErrorActionPreference = "Stop"
$repo = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not $Out) { $Out = "$repo\artifacts\windows-check\$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')" }
$cases = "powershell -NoProfile -ExecutionPolicy Bypass -File desktop\validation\validate.ps1 -Auto -IdleMinutes $IdleMinutes -Out `"$Out\cases`""

# name, what it is, folder, command
$steps = @(
  @("brain", "Brain tests (Python)", ".", "python -m pytest -q -p no:cacheprovider"),
  @("lint", "Client lint (Rust)", ".", "cargo clippy --locked --manifest-path clients\Cargo.toml --workspace --all-targets -- -D warnings"),
  @("client", "Client tests (Rust)", ".", "cargo test --locked --no-fail-fast --manifest-path clients\Cargo.toml --workspace"),
  @("types", "App type-check", "desktop", "npm run typecheck"),
  @("units", "App unit, full-chain and hostile-model tests", "desktop", "npm test"),
  @("app", "The app itself, with a practice desktop", "desktop", "npm run test:app"),
  @("build", "Build both installers", "desktop", "npm run dist"),
  @("cases", "Automated Windows cases", ".", $cases)
)
if ($List) { $steps | ForEach-Object { "{0,-8}{1}" -f $_[0], $_[1] }; exit 0 }
$wanted = @($steps | ForEach-Object { $_[0] })
if ($NoDesktop) { $wanted = @($wanted | Where-Object { $_ -ne "cases" }) }
if ($Only) {
  $wanted = @($Only.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  $unknown = @($wanted | Where-Object { $name = $_; -not ($steps | Where-Object { $_[0] -eq $name }) })
  if ($unknown -or -not $wanted) { throw "no step is called '$($unknown -join ', ')'. See -List." }
}
if ($env:OS -ne "Windows_NT") { throw "BLOCKED: this needs real Windows. Nothing was run and nothing was written." }

# ---- tools ----
$rust = [regex]::Match((Get-Content "$repo\.github\workflows\desktop.yml" -Raw), 'RUST_TOOLCHAIN: "([\d.]+)"').Groups[1].Value
$missing = @()
foreach ($t in @("git", "Git.Git"), @("node", "OpenJS.NodeJS.LTS"), @("npm", "OpenJS.NodeJS.LTS"), @("rustup", "Rustlang.Rustup")) {
  if (-not (Get-Command $t[0] -ErrorAction SilentlyContinue)) { $missing += "$($t[0]): winget install $($t[1])" }
}
# The name alone is not enough: Windows has a "python" that only opens the Store.
$venv = "$repo\.venv\Scripts\python.exe"
if (-not (Test-Path $venv)) {
  cmd /c "python -c `"import sys; sys.exit(sys.version_info < (3, 11))`" >nul 2>&1"
  if ($LASTEXITCODE) { $missing += "Python 3.11 or newer: winget install Python.Python.3.13" }
}
if ($missing) { throw "Missing. Install it, then open a new PowerShell window:`n  $($missing -join "`n  ")" }

New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$env:PATH = "$repo\.venv\Scripts;$env:PATH" # python and uv of this repository
$env:FREEFALL_PYTHON = $venv
$env:RUSTUP_TOOLCHAIN = $rust
$env:TILLER_SHOTS = "$Out\app-pages"

$said = '^(FAILED|ERROR|E  )|error(\[|:| TS)|panicked|^FAIL|Error:|Not passed|does not|No such|not recognized|link\.exe'
$done = @()
function Step($name, $title, $folder, $command) {
  $log = "$Out\$name.log"
  Write-Host ("{0,-9}{1} ..." -f $name, $title) -NoNewline
  $clock = [Diagnostics.Stopwatch]::StartNew()
  # Started from PowerShell 7, Windows PowerShell would look for its modules in
  # the folders of 7. Only the practice-desktop test may use the fake screen.
  $modules = $env:PSModulePath
  $env:PSModulePath = $null
  $env:TILLER_FAKE = $(if ($name -eq "app") { "1" } else { $null })
  cmd /c "cd /d `"$repo\$folder`" && $command > `"$log`" 2>&1"
  $ok = $LASTEXITCODE -eq 0
  $env:PSModulePath = $modules
  $env:TILLER_FAKE = $null
  $lines = @()
  if (-not $ok) {
    $text = @(Get-Content $log -Encoding UTF8 | ForEach-Object { $_ -replace "$([char]27)\[[0-9;]*m", "" })
    $lines = @($text | Where-Object { $_ -cmatch $said } | Select-Object -First 30)
    if (-not $lines) { $lines = @($text | Select-Object -Last 30) }
  }
  Write-Host $(if ($ok) { " PASS" } else { " FAIL" })
  [pscustomobject]@{ name = $name; title = $title; ok = $ok; minutes = [math]::Round($clock.Elapsed.TotalMinutes, 1); lines = $lines; folder = $folder; command = $command }
}

$warnings = @(
  "Use a TEST computer. The Windows cases install and remove Tiller, move the mouse and take pictures of the whole desktop.",
  "Close private things first, and keep your hands off the mouse and keyboard during the Windows cases. Ctrl+C here stops the check.",
  "The repository is public. Look through every picture and log before you share or commit it.",
  "Type API keys only into Tiller or where check_provider.py asks. Never into a file, a command or a chat.",
  "A pass here counts only for this computer's Windows. Tiller is not ready for release until Windows 10 and 11, the cases by hand and a real AI provider are done."
)
Write-Host "BEFORE YOU GO ON" -ForegroundColor Yellow
$warnings | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
Write-Host ""

# ---- run ----
$setup = @()
if (-not (Test-Path $venv)) { $setup += , @("python", "Set up Python", ".", "python -m venv .venv") }
$setup += , @("packages", "Python packages", ".", ".venv\Scripts\python -m pip install --disable-pip-version-check uv==0.11.26 -e .[dev]")
$setup += , @("rust", "Rust $rust", ".", "rustup toolchain install $rust --profile minimal --component clippy --no-self-update")
$setup += , @("npm", "App packages", "desktop", "npm ci")
foreach ($s in $setup) {
  $done += Step $s[0] $s[1] $s[2] $s[3]
  if (-not $done[-1].ok) { break }
}
$ready = $done[-1].ok
if ($ready) { foreach ($s in $steps) { if ($wanted -contains $s[0]) { $done += Step $s[0] $s[1] $s[2] $s[3] } } }

# ---- what failed ----
$os = Get-CimInstance Win32_OperatingSystem
$commit = "$(cmd /c "git -C `"$repo`" rev-parse --short HEAD 2>nul")"
$changed = "$(cmd /c "git -C `"$repo`" status --porcelain 2>nul")"
$failed = @($done | Where-Object { -not $_.ok })
$md = @("# Windows check", "", "$($os.Caption) $($os.Version), commit $commit$(if ($changed) { ' with local changes' }), $(Get-Date -Format 'yyyy-MM-dd HH:mm')", "")
$md += "## Warnings", ""
$md += $warnings | ForEach-Object { "- $_" }
$md += "", "## Steps", ""
$md += "| Step | Result | Minutes | Log |", "| --- | --- | --- | --- |"
foreach ($d in $done) { $md += "| $($d.title) | $(if ($d.ok) { 'PASS' } else { 'FAIL' }) | $($d.minutes) | $($d.name).log |" }
foreach ($s in $steps) { if ($done.name -notcontains $s[0]) { $md += "| $($s[1]) | NOT RUN | | |" } }
if (-not $ready) { $md += "", "**The setup failed, so no test ran.**" }
$results = "$Out\cases\test-results\results.json"
if (Test-Path $results) {
  $auto = @((Get-Content "$PSScriptRoot\cases.json" -Raw -Encoding UTF8 | ConvertFrom-Json).cases | Where-Object { $_.auto })
  $rows = @((Get-Content $results -Raw -Encoding UTF8 | ConvertFrom-Json).results | Where-Object { $auto.id -contains $_.id })
  $md += "", "## Automated Windows cases", "", "$(($rows | Group-Object status | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', ')", ""
  foreach ($r in $rows | Where-Object { $_.status -ne "PASS" }) {
    $md += "- **$($r.status) $($r.id)** $($r.name): $($r.actual -replace '[\r\n]+', ' '). Expected: $($r.expected). Test: $(($auto | Where-Object id -eq $r.id).auto). Files: $(@($r.log + $r.screenshot) -join ', ')"
  }
}
foreach ($f in $failed) {
  $md += "", "## FAIL: $($f.title)", "", "Again: ``desktop\validation\check.ps1 -Only $($f.name)``. By hand, in ``$($f.folder)``: ``$($f.command)``", "", '```'
  $md += $f.lines
  $md += '```'
}
if (-not $failed) { $md += "", "Nothing failed in the steps above." }
$md | Set-Content "$Out\SUMMARY.md" -Encoding UTF8

Write-Host "`n$($failed.Count) of $($done.Count) steps failed. Read: $Out\SUMMARY.md"
if ($failed) { exit 1 }
exit 0
