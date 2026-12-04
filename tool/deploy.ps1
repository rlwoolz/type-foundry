# Publishes the web app to GitHub Pages: builds it for the repository's
# sub-path and force-pushes the build as the only commit on the gh-pages
# branch (the site's source). Run only with Robert's go-ahead.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\deploy.ps1
#       [-Repo type-foundry] [-AllowDirty] [-SkipBuild]
#
# Needs the `origin` remote. The first push asks GitHub to sign in (Git
# Credential Manager opens a browser window); Robert signs in himself.
# The commit uses this repository's own user.name and user.email.
# -SkipBuild publishes build\web as it is, if it was built for the same
# sub-path (e.g. built by Claude's tool shell, whose package cache Robert's
# own shell cannot see, and pushed from Robert's Terminal, which can sign in).
param(
  [string] $Repo = 'type-foundry',
  [switch] $AllowDirty,
  [switch] $SkipBuild
)
# Native commands are checked by exit code (Invoke-Native); Windows
# PowerShell would treat their progress output on stderr as errors.
$ErrorActionPreference = 'Continue'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
  [Environment]::GetEnvironmentVariable('Path', 'User')
Set-Location (Split-Path $PSScriptRoot -Parent)

function Invoke-Native([string] $what) {
  if ($LASTEXITCODE -ne 0) { throw "$what failed (exit $LASTEXITCODE)" }
}

$dirty = git status --porcelain
if ($dirty -and -not $AllowDirty) {
  throw 'Uncommitted changes would be published. Commit first, or pass -AllowDirty.'
}
$url = git remote get-url origin; Invoke-Native 'Reading the origin remote'
$name = git config user.name
$email = git config user.email
if (-not $name -or -not $email) { throw 'Set this repository''s user.name and user.email first.' }
$sha = git rev-parse --short HEAD

$site = 'build\web'
if ($SkipBuild) {
  $index = Join-Path $site 'index.html'
  if (-not (Test-Path $index) -or
      -not (Select-String -Path $index -SimpleMatch "<base href=`"/$Repo/`">" -Quiet)) {
    throw "No build for /$Repo/ in $site. Build it first: flutter build web --release --base-href /$Repo/"
  }
} else {
  flutter build web --release --base-href "/$Repo/"; Invoke-Native 'flutter build web'
}

Push-Location $site
try {
  if (Test-Path .git) { Remove-Item -Recurse -Force .git -ErrorAction Stop }
  # GitHub Pages must serve the files as they are (no Jekyll processing).
  New-Item -ItemType File .nojekyll -Force -ErrorAction Stop | Out-Null
  git init -q; Invoke-Native 'git init'
  git checkout -q -b gh-pages; Invoke-Native 'git checkout'
  git config user.name $name
  git config user.email $email
  git add -A; Invoke-Native 'git add'
  git commit -q -m "Publish $sha"; Invoke-Native 'git commit'
  git push -f $url gh-pages; Invoke-Native 'git push'
} finally {
  if (Test-Path .git) { Remove-Item -Recurse -Force .git }
  Pop-Location
}
$owner = ($url -replace '.*github\.com[:/]', '') -replace '/.*', ''
Write-Output "Published $sha to https://$owner.github.io/$Repo/"
