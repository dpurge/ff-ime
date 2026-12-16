$ErrorActionPreference = 'Stop'
$link = Join-Path (Join-Path $env:APPDATA '.emacs.d') 'ffime'
if (Test-Path $link) { (Get-Item -Force $link).Delete() }
