# Registers the "Tutto auto-push" task: it starts tools\autopush.ps1 hidden whenever you log in,
# and starts it right now too. Run tools\uninstall-autopush.ps1 to remove it.
$script = Join-Path $PSScriptRoot 'autopush.ps1'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`""
$trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'Tutto auto-push' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Builds and pushes Documents\tutto to GitHub when files change.' -Force | Out-Null
Start-ScheduledTask -TaskName 'Tutto auto-push'
Write-Host 'Tutto auto-push is installed and running.'
