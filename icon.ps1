# Puts the Snowflake icon and name inside firefox.exe (keeps a backup)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$D = "$env:LOCALAPPDATA\Snowflake"
$exe = "$D\firefox.exe"
$tool = "$env:TEMP\rcedit-x64.exe"
Invoke-WebRequest 'https://github.com/electron/rcedit/releases/download/v2.0.0/rcedit-x64.exe' -OutFile $tool
if ((Get-FileHash $tool).Hash -ne '3e7801db1a5edbec91b49a24a094aad776cb4515488ea5a4ca2289c400eade2a') { throw 'rcedit download does not match the expected checksum' }
Get-Process firefox -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$D\*" } | Stop-Process -Force
Start-Sleep 2
Copy-Item $exe "$exe.bak" -Force
& $tool $exe --set-icon "$D\snowflake\snowflake.ico" --set-version-string FileDescription Snowflake --set-version-string ProductName Snowflake
if ($LASTEXITCODE) { Copy-Item "$exe.bak" $exe -Force; throw 'Could not change the icon, nothing was modified' }
ie4uinit.exe -show
Start-Process $exe -ArgumentList '-purgecaches'
Write-Host 'Done. Snowflake has its own icon now.'
