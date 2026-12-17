# Tutto auto-push
# Watches this folder. When index.html or a card image changes, it rebuilds
# docs/index.html (the site version with the card images built in). When any
# file changes and then stays unchanged for a few seconds, it commits and pushes
# to GitHub, and GitHub Pages serves docs/ at https://jupiicham.github.io/tutto/
#
#   powershell -File tools\autopush.ps1             keep watching (what the login task runs)
#   powershell -File tools\autopush.ps1 -Once       build, commit and push once, then stop
#   powershell -File tools\autopush.ps1 -BuildOnly  only rebuild docs/index.html
param([switch]$Once, [switch]$BuildOnly)

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$git  = 'C:\Program Files\Git\cmd\git.exe'
$log  = Join-Path $PSScriptRoot 'autopush.log'
$utf8 = New-Object System.Text.UTF8Encoding $false
$cards = 'bonus_200','bonus_300','bonus_400','bonus_500','bonus_600','stop','fireworks','straight','double','plus_minus','clover','card_back','winner'

function Write-Log($msg) {
  $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $msg
  Add-Content -Path $log -Value $line -Encoding UTF8
  if ($Once -or $BuildOnly) { Write-Host $line }
  if ((Get-Item $log).Length -gt 200KB) { Get-Content $log -Tail 500 | Set-Content $log -Encoding UTF8 }
}

function Test-NeedsBuild {
  $out = Join-Path $root 'docs\index.html'
  if (-not (Test-Path $out)) { return $true }
  $built = (Get-Item $out).LastWriteTimeUtc
  $src = @(Get-Item (Join-Path $root 'index.html')) + @(Get-ChildItem (Join-Path $root 'cards') -Filter *.jpg -ErrorAction SilentlyContinue)
  return [bool]($src | Where-Object { $_.LastWriteTimeUtc -gt $built })
}

function Build-Site {
  $t = [IO.File]::ReadAllText((Join-Path $root 'index.html'), $utf8)
  $a = 'const SVG_KEY='
  $b = '.card>svg{display:block;width:100%;height:100%}'
  $ia = $t.IndexOf($a); $ib = $t.IndexOf($b)
  if ($ia -lt 0 -or $ib -lt 0) { Write-Log 'build skipped: index.html no longer has "const SVG_KEY=" or the ".card>svg" rule'; return }
  $parts = foreach ($n in $cards) {
    $f = Join-Path $root "cards\$n.jpg"
    if (Test-Path $f) { $n + ":'<img alt=`"`" src=`"data:image/jpeg;base64," + [Convert]::ToBase64String([IO.File]::ReadAllBytes($f)) + "`">'" }
  }
  $line = 'Object.assign(CARD_SVGS,{' + ($parts -join ',') + '});'
  # insert the later marker first so the earlier index stays valid
  $css = "`n.card>img{display:block;width:100%;height:100%;border-radius:inherit}"
  if ($ia -gt $ib) { $t = $t.Insert($ia, "$line`n").Insert($ib + $b.Length, $css) }
  else             { $t = $t.Insert($ib + $b.Length, $css).Insert($ia, "$line`n") }
  New-Item -ItemType Directory -Force (Join-Path $root 'docs') | Out-Null
  [IO.File]::WriteAllText((Join-Path $root 'docs\index.html'), $t, $utf8)
  Write-Log 'rebuilt docs/index.html'
}

function Invoke-Git {
  $out = & $git -C $root @args 2>&1 | ForEach-Object { "$_" }
  $script:gitOk = ($LASTEXITCODE -eq 0)
  return ($out -join "`n")
}

function Sync-Repo {
  Invoke-Git add -A | Out-Null
  $pending = Invoke-Git status --porcelain
  if ($pending) {
    $files = ($pending -split "`n" | ForEach-Object { $_.Substring(3) }) -join ', '
    Invoke-Git commit -q -m ("Auto-update {0:yyyy-MM-dd HH:mm}" -f (Get-Date)) | Out-Null
    if (-not $gitOk) { Write-Log 'commit failed'; return }
    Write-Log "committed: $files"
  }
  $ahead = Invoke-Git rev-list --count '@{u}..HEAD'
  if ($gitOk -and $ahead -eq '0') { return }
  $r = Invoke-Git pull -q --rebase origin main
  if (-not $gitOk) { Write-Log "pull failed, will retry: $r"; Invoke-Git rebase --abort | Out-Null; return }
  $r = Invoke-Git push -q origin main
  if ($gitOk) { Write-Log 'pushed to GitHub' } else { Write-Log "push failed, will retry: $r" }
}

if ($BuildOnly) { Build-Site; return }
if ($Once) { if (Test-NeedsBuild) { Build-Site }; Sync-Repo; return }

$mutex = New-Object System.Threading.Mutex($false, 'Local\TuttoAutoPush')
if (-not $mutex.WaitOne(0)) { return }
Write-Log 'watcher started'
$lastSig = ''; $retryAt = Get-Date
while ($true) {
  try {
    if (Test-NeedsBuild) { Build-Site }
    $status = Invoke-Git status --porcelain
    $newest = Get-ChildItem $root -Recurse -File -Force |
      Where-Object { $_.FullName -notlike "$root\.git\*" -and $_.Name -ne 'autopush.log' } |
      Measure-Object -Property LastWriteTimeUtc -Maximum
    $sig = "$status|$($newest.Maximum.Ticks)"
    if ($status -and $sig -eq $lastSig) { Sync-Repo; $lastSig = '' }
    elseif (-not $status -and (Get-Date) -ge $retryAt) { Sync-Repo; $retryAt = (Get-Date).AddMinutes(2); $lastSig = $sig }
    else { $lastSig = $sig }
  } catch { Write-Log "error: $_" }
  Start-Sleep -Seconds 4
}
