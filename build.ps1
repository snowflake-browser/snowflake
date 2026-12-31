# Installs Snowflake into %LOCALAPPDATA%\Snowflake (Windows 10/11, 64-bit)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$src = $PSScriptRoot
$D = "$env:LOCALAPPDATA\Snowflake"
$T = New-Item -ItemType Directory "$env:TEMP\snowflake-$(Get-Random)"
Invoke-WebRequest 'https://download.mozilla.org/?product=firefox-esr-latest-ssl&os=win64&lang=en-US' -OutFile "$T\ff.exe"
$sig = Get-AuthenticodeSignature "$T\ff.exe"
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Mozilla Corporation') { throw 'Download is not signed by Mozilla' }
# Start clean so no damaged files from an earlier run are left behind
if (Test-Path $D) {
  Get-Process firefox -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$D\*" } | Stop-Process -Force
  Start-Sleep 2
  Remove-Item $D -Recurse -Force
}
Start-Process "$T\ff.exe" -Wait -ArgumentList '/S', "/InstallDirectoryPath=$D", '/DesktopShortcut=false', '/StartMenuShortcut=false', '/TaskbarShortcut=false', '/MaintenanceService=false'
New-Item -ItemType Directory -Force "$D\distribution", "$D\defaults\pref", "$D\snowflake" | Out-Null
Copy-Item "$src\policies.json" "$D\distribution"
Copy-Item "$src\autoconfig.js" "$D\defaults\pref"
Copy-Item "$src\snowflake.cfg" $D
Copy-Item "$src\theme.css", "$src\home.html", "$src\logo.png", "$src\flake.png", "$src\tab.png", "$src\tor.html", "$src\ahmia.png", "$src\tor-user.js", "$PSScriptRoot\tor-window.ps1", "$PSScriptRoot\snowflake.ico" "$D\snowflake"
# Window and taskbar icon
New-Item -ItemType Directory -Force "$D\browser\chrome\icons\default" | Out-Null
Copy-Item "$src\snowflake.ico" "$D\browser\chrome\icons\default\main-window.ico"
# Rename Firefox to Snowflake in menus, settings, logos and error pages
. "$src\omni.ps1"
foreach ($j in "$D\omni.ja", "$D\browser\omni.ja") { Update-Omni $j $src }
# Tor. If it cannot be downloaded, install everything else anyway
try {
  $j = "$T\tor.json"
  curl.exe -fsSL --retry 3 -o $j https://aus1.torproject.org/torbrowser/update_3/release/downloads.json
  if ($LASTEXITCODE) { throw 'cannot reach torproject.org' }
  $v = (Get-Content $j -Raw | ConvertFrom-Json).version
  $u = "https://archive.torproject.org/tor-package-archive/torbrowser/$v"; $f = "tor-expert-bundle-windows-x86_64-$v.tar.gz"
  curl.exe -fsSL --retry 3 -o "$T\$f" "$u/$f"
  if ($LASTEXITCODE) { throw 'download failed' }
  curl.exe -fsSL --retry 3 -o "$T\sums.txt" "$u/sha256sums-signed-build.txt"
  if ($LASTEXITCODE -or -not (Select-String -Path "$T\sums.txt" -SimpleMatch "$((Get-FileHash "$T\$f").Hash.ToLower())  $f")) { throw 'checksum mismatch' }
  New-Item -ItemType Directory -Force "$D\snowflake\tor" | Out-Null
  tar -xzf "$T\$f" -C "$D\snowflake\tor"
} catch {
  Write-Warning "Tor was not installed ($_). Your network may block Tor. The rest of Snowflake will work; the Tor window will not."
}
$ws = New-Object -ComObject WScript.Shell
foreach ($dir in 'Desktop', 'Programs') {
  $l = $ws.CreateShortcut("$([Environment]::GetFolderPath($dir))\Snowflake.lnk")
  $l.TargetPath = "$D\firefox.exe"; $l.IconLocation = "$D\snowflake\snowflake.ico"; $l.Save()
}
Remove-Item $T -Recurse -Force
& "$src\icon.ps1"
Start-Process "$D\firefox.exe" -ArgumentList '-purgecaches'
Write-Host 'Done. Snowflake is opening.'
