$s = Get-CimInstance Win32_PageFileSetting | Where-Object { $_.Name -like 'C:*pagefile.sys' }
if (-not $s) { Write-Host 'No encontre la configuracion de C:\pagefile.sys'; exit 1 }
Set-CimInstance -InputObject $s -Property @{ InitialSize = [uint32]16000; MaximumSize = [uint32]16000 }
Get-CimInstance Win32_PageFileSetting | Format-Table Name, InitialSize, MaximumSize
