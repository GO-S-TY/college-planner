# Builds the website and puts it online with GitHub Pages (the gh-pages branch).
# Run from the project folder:  powershell -File tool\publish_website.ps1
$ErrorActionPreference = 'Stop'
$repo = git remote get-url origin
$name = [IO.Path]::GetFileNameWithoutExtension($repo)
flutter build web --release --base-href "/$name/" --no-web-resources-cdn
if ($LASTEXITCODE) { throw 'The build failed' }

$site = Join-Path ([IO.Path]::GetTempPath()) "site-$([guid]::NewGuid())"
Copy-Item build\web $site -Recurse
Get-ChildItem $site -Recurse -Filter *.symbols | Remove-Item   # debug files
New-Item "$site\.nojekyll" -ItemType File | Out-Null
$who = git config user.name; $mail = git config user.email; $from = git rev-parse --short HEAD
Push-Location $site
try {
  git init -q -b gh-pages
  git config core.autocrlf false
  git add -A
  git -c "user.name=$who" -c "user.email=$mail" commit -q -m "Website built from $from"
  git push -f $repo gh-pages   # only the built site lives on this branch
  if ($LASTEXITCODE) { throw 'The upload failed' }
} finally { Pop-Location; Remove-Item $site -Recurse -Force }
