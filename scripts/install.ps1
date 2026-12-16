$ErrorActionPreference = 'Stop'
$repo = (Get-Location).Path
$emacsDir = Join-Path $env:APPDATA '.emacs.d'
New-Item -ItemType Directory -Force -Path $emacsDir | Out-Null
$link = Join-Path $emacsDir 'ffime'
if (Test-Path $link) { (Get-Item -Force $link).Delete() }
New-Item -ItemType Junction -Path $link -Target $repo | Out-Null
Write-Host "Linked $link -> $repo"
