$ErrorActionPreference = 'Stop'
$repo = (Get-Location).Path
$link = Join-Path (Join-Path $env:APPDATA '.emacs.d') 'ffime'
if (-not (Test-Path $link)) { throw "Missing: $link" }
$target = (Get-Item -Force $link).Target
if ($target -is [array]) { $target = $target[0] }
if ($null -eq $target -or $target -ne $repo) { throw "Unexpected target for ${link}: $target" }
$elisp = '(progn (require (quote phraseforge-ime)) (unless (assoc "cmn-hans" input-method-alist) (error "cmn-hans not registered")))'
& emacs -Q --batch -L $link --eval $elisp
if ($LASTEXITCODE -ne 0) { throw "emacs load check failed" }
Write-Host 'doctor ok'
