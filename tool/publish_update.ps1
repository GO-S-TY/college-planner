# Publishes a new version of the desktop app. Everyone who has the app gets an
# "Update" button; new users get this version from the same download link.
#
#   powershell -ExecutionPolicy Bypass -File tool\publish_update.ps1 -Notes "What changed"
#
# It raises the version, runs the tests, builds the installer, saves the code to
# GitHub and publishes the release. -Version picks the number yourself, -DryRun
# stops before anything goes online.
param([Parameter(Mandatory)][string]$Notes, [string]$Version, [switch]$DryRun)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
Set-Location $root
function Assert-Ok($what) { if ($LASTEXITCODE) { throw "$what failed. Nothing was published." } }

# tools may sit next to the project folder instead of on the PATH
foreach ($d in 'flutter\bin', 'nodejs', 'gh\bin') {
  $p = Join-Path (Split-Path $root) $d
  if (Test-Path $p) { $env:Path = "$p;$env:Path" }
}
foreach ($t in 'git', 'flutter', 'npm', 'gh') {
  if (-not (Get-Command $t -ErrorAction SilentlyContinue)) { throw "$t is not installed or not on the PATH." }
}

# --- checks ---
gh auth status | Out-Null; Assert-Ok 'Signing in to GitHub (run: gh auth login)'
if ((git branch --show-current) -ne 'main') { throw 'Switch to the main branch first.' }
$new = git ls-files --others --exclude-standard
if ($new) { throw "These new files are not in git yet. Run 'git add' on them, or delete them:`n$($new -join "`n")" }
git fetch -q origin main; Assert-Ok 'Reading GitHub'
if ([int](git rev-list --count HEAD..origin/main)) { throw 'GitHub has newer code. Run: git pull' }
$tags = @(gh release list --limit 200 --json tagName --jq '.[].tagName'); Assert-Ok 'Reading the releases'

# --- version ---
$current = (Get-Content desktop\package.json -Raw | ConvertFrom-Json).version
if (-not $Version) {
  $Version = $current
  # after a failed run the raised number was never published, so use it now
  if ($tags -contains "v$current") { $v = [version]$current; $Version = "$($v.Major).$($v.Minor).$($v.Build + 1)" }
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw 'The version must look like 1.2.3' }
foreach ($t in $tags) {
  if ($t -match '^v(\d+\.\d+\.\d+)$' -and [version]$Matches[1] -ge [version]$Version) { throw "Version $Version must be higher than $t, or the apps will not see it." }
}
Write-Host "Publishing version $Version" -ForegroundColor Cyan
if ($Version -ne $current) {
  Push-Location desktop
  npm version $Version --no-git-tag-version | Out-Null
  Pop-Location
  Assert-Ok 'Setting the version'
}
$text = [IO.File]::ReadAllText("$root\pubspec.yaml")
$text = [regex]::Replace($text, '(?m)^version: (\S+?)\+(\d+)', { param($m) if ($m.Groups[1].Value -eq $Version) { $m.Value } else { "version: $Version+$([int]$m.Groups[2].Value + 1)" } })
[IO.File]::WriteAllText("$root\pubspec.yaml", $text)

# --- build ---
flutter test; Assert-Ok 'Testing'
Push-Location desktop
try {
  npm install --no-audit --no-fund; Assert-Ok 'Installing Electron'
  npm run site; Assert-Ok 'Building the planner'
  npm run build; Assert-Ok 'Building the installer'
} finally { Pop-Location }
$files = 'College-Planner-Setup.exe', 'College-Planner-Setup.exe.blockmap', 'latest.yml' | ForEach-Object { "desktop\dist\$_" }
foreach ($f in $files) { if (-not (Test-Path $f)) { throw "$f is missing. Nothing was published." } }
if ((Get-Content desktop\dist\latest.yml -Raw) -notmatch "(?m)^version: $([regex]::Escape($Version))\s*$") { throw 'The installer has the wrong version. Nothing was published.' }
if ($DryRun) { Write-Host "Version $Version is built in desktop\dist. Nothing was published." -ForegroundColor Yellow; return }

# --- publish ---
$note = [IO.Path]::GetTempFileName()
try {
  [IO.File]::WriteAllText($note, "Version ${Version}: $Notes")
  git add -u
  git diff --cached --quiet
  if ($LASTEXITCODE) { git commit -q -F $note; Assert-Ok 'Saving the code' }
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -q origin main; Assert-Ok 'Uploading the code'
  [IO.File]::WriteAllText($note, "$Notes`n`n**Already have the app?** Click the update button in it. Versions 1.0.0 and 1.1.0 have no button yet: download the file below once and open it. Your data stays.`n`n**New here?** Download **College-Planner-Setup.exe** below and open it (64-bit Windows 10 or 11). If Windows says the publisher is unknown, choose **More info**, then **Run anyway**.")
  gh release create "v$Version" @files --target (git rev-parse HEAD) --title "College Planner $Version" --notes-file $note
  Assert-Ok 'Uploading the release'
} finally { Remove-Item $note }
Write-Host "Version $Version is online. Open apps show the update button within 6 hours, others the next time they start." -ForegroundColor Green
