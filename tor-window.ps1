$D = "$env:LOCALAPPDATA\SnowflakeTor"
New-Item -ItemType Directory -Force "$D\profile", "$D\data" | Out-Null
Copy-Item "$PSScriptRoot\tor-user.js" "$D\profile\user.js" -Force
$h = ([Uri]"$PSScriptRoot\tor.html").AbsoluteUri
Add-Content "$D\profile\user.js" "`nuser_pref(`"browser.startup.homepage`", `"$h`");"
$ff = Start-Process "$PSScriptRoot\..\firefox.exe" -PassThru -ArgumentList '-no-remote', '-wait-for-browser', '-profile', "`"$D\profile`""
if (-not (Get-NetTCPConnection -LocalPort 9250 -State Listen -ErrorAction SilentlyContinue)) {
  Start-Process "$PSScriptRoot\tor\tor\tor.exe" -WindowStyle Hidden -ArgumentList '--SocksPort', '9250', '--DataDirectory', "`"$D\data`"", '--__OwningControllerProcess', $ff.Id
}
