# Stops and removes the "Tutto auto-push" login task. Your files and the GitHub repo are not touched.
Stop-ScheduledTask -TaskName 'Tutto auto-push' -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName 'Tutto auto-push' -Confirm:$false
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*tools\autopush.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Write-Host 'Tutto auto-push is removed.'
