# Installs Snowflake into %LOCALAPPDATA%\Snowflake (Windows 10/11, 64-bit)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$src = Split-Path $PSScriptRoot
$D = "$env:LOCALAPPDATA\Snowflake"
$T = New-Item -ItemType Directory "$env:TEMP\snowflake-$(Get-Random)"
Invoke-WebRequest 'https://download.mozilla.org/?product=firefox-esr-latest-ssl&os=win64&lang=en-US' -OutFile "$T\ff.exe"
$sig = Get-AuthenticodeSignature "$T\ff.exe"
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Mozilla Corporation') { throw 'Download is not signed by Mozilla' }
Start-Process "$T\ff.exe" -Wait -ArgumentList '/S', "/InstallDirectoryPath=$D", '/DesktopShortcut=false', '/StartMenuShortcut=false', '/TaskbarShortcut=false', '/MaintenanceService=false'
New-Item -ItemType Directory -Force "$D\distribution", "$D\defaults\pref", "$D\snowflake" | Out-Null
Copy-Item "$src\policies.json" "$D\distribution"
Copy-Item "$src\autoconfig.js" "$D\defaults\pref"
Copy-Item "$src\snowflake.cfg" $D
Copy-Item "$src\theme.css", "$src\home.html", "$src\logo.png", "$src\flake.png", "$src\tab.png", "$src\tor.html", "$src\ahmia.png", "$src\tor-user.js", "$PSScriptRoot\tor-window.ps1", "$PSScriptRoot\snowflake.ico" "$D\snowflake"
# Rename Firefox inside the app
foreach ($j in "$D\omni.ja", "$D\browser\omni.ja") {
  $o = "$T\o"; Remove-Item $o -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory $o | Out-Null
  tar -xf $j -C $o
  if ($LASTEXITCODE) { Write-Warning "Could not rename inside $j"; continue }
  Get-ChildItem $o -Recurse -Include brand.ftl, brand.properties | ForEach-Object {
    $t = [IO.File]::ReadAllText($_.FullName) -creplace '(?m)^((-brand-[a-z-]*name|brand[A-Za-z]*Name).*?)(Mozilla )?Firefox( ESR)?', '$1Snowflake'
    [IO.File]::WriteAllText($_.FullName, $t)
  }
  Get-ChildItem $o -Recurse -Include *.ftl, *.properties | ForEach-Object {
    [IO.File]::WriteAllText($_.FullName, ([IO.File]::ReadAllText($_.FullName) -creplace '\bFirefox\b', 'Snowflake'))
  }
  Get-ChildItem $o -Recurse -Include icon*.png, about*.png | Where-Object FullName -match 'branding' | ForEach-Object { Copy-Item "$src\logo.png" $_.FullName -Force }
  $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$src\logo.png"))
  Get-ChildItem $o -Recurse -Filter shield*.svg | Where-Object FullName -match 'illustrations' | ForEach-Object {
    [IO.File]::WriteAllText($_.FullName, "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><image width='128' height='128' href='data:image/png;base64,$b64'/></svg>") }
  Get-ChildItem $o -Recurse -Include kit-*.svg, no-connection.svg, security-error.svg, error-malformed-url.svg | ForEach-Object { Copy-Item "$src\melt.svg" $_.FullName -Force }
  Get-ChildItem $o -Recurse -Include *.ftl | ForEach-Object {
    $t = [IO.File]::ReadAllText($_.FullName)
    foreach ($line in Get-Content "$src\errors.pl" -Encoding UTF8) {
      if ($line -match '^s/(.*)/(.*)/g?;$') { $t = [regex]::Replace($t, '(?m)' + $Matches[1], $Matches[2].Replace('$','$$')) }
    }
    [IO.File]::WriteAllText($_.FullName, $t)
  }
  Push-Location $o; tar --format zip -cf "$T\new.ja" *; Pop-Location
  if (-not $LASTEXITCODE) { Move-Item "$T\new.ja" $j -Force }
}
$v = (Invoke-RestMethod https://aus1.torproject.org/torbrowser/update_3/release/downloads.json).version
$u = "https://archive.torproject.org/tor-package-archive/torbrowser/$v"; $f = "tor-expert-bundle-windows-x86_64-$v.tar.gz"
Invoke-WebRequest "$u/$f" -OutFile "$T\$f"
Invoke-WebRequest "$u/sha256sums-signed-build.txt" -OutFile "$T\sums.txt"
if (-not (Select-String -Path "$T\sums.txt" -SimpleMatch "$((Get-FileHash "$T\$f").Hash.ToLower())  $f")) { throw 'Tor checksum mismatch' }
New-Item -ItemType Directory -Force "$D\snowflake\tor" | Out-Null
tar -xzf "$T\$f" -C "$D\snowflake\tor"
$ws = New-Object -ComObject WScript.Shell
foreach ($dir in 'Desktop', 'Programs') {
  $l = $ws.CreateShortcut("$([Environment]::GetFolderPath($dir))\Snowflake.lnk")
  $l.TargetPath = "$D\firefox.exe"; $l.IconLocation = "$D\snowflake\snowflake.ico"; $l.Save()
}
Remove-Item $T -Recurse -Force
Write-Host 'Done. Open Snowflake from the desktop.'
