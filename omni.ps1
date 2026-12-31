# Rewrites Firefox's omni.ja safely: unchanged files are copied byte for byte.
Add-Type -AssemblyName System.IO.Compression
function Update-Omni($path, $src) {
  $b = [IO.File]::ReadAllBytes($path)
  $u16 = { param($o) [BitConverter]::ToUInt16($b, $o) }
  $u32 = { param($o) [BitConverter]::ToUInt32($b, $o) }
  $e = $b.Length - 22
  while ($e -ge 0 -and (& $u32 $e) -ne 0x06054b50) { $e-- }
  if ($e -lt 0) { throw "Not a zip: $path" }
  $count = & $u16 ($e + 10); $c = [int](& $u32 ($e + 16))
  $utf8 = New-Object Text.UTF8Encoding $false
  $rules = Get-Content "$src/errors.pl" -Encoding UTF8 | Where-Object { $_ -match '^s/' }
  $logo = [IO.File]::ReadAllBytes("$src/round.png")
  $melt = [IO.File]::ReadAllBytes("$src/melt.svg")
  $shield = $utf8.GetBytes("<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><image width='128' height='128' href='data:image/png;base64,$([Convert]::ToBase64String($logo))'/></svg>")
  $out = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter $out
  $dir = New-Object IO.MemoryStream; $d = New-Object IO.BinaryWriter $dir
  for ($i = 0; $i -lt $count; $i++) {
    if ((& $u32 $c) -ne 0x02014b50) { throw "Unexpected layout in $path" }
    $method = & $u16 ($c + 10); $crc = & $u32 ($c + 16); $csize = [int](& $u32 ($c + 20)); $size = & $u32 ($c + 24)
    $nlen = & $u16 ($c + 28); $local = [int](& $u32 ($c + 42))
    $nameBytes = New-Object byte[] $nlen; [Array]::Copy($b, $c + 46, $nameBytes, 0, $nlen)
    $name = $utf8.GetString($nameBytes)
    $c += 46 + $nlen + (& $u16 ($c + 30)) + (& $u16 ($c + 32))
    $start = $local + 30 + (& $u16 ($local + 26)) + (& $u16 ($local + 28))
    $data = New-Object byte[] $csize; [Array]::Copy($b, $start, $data, 0, $csize)

    $new = $null
    if ($name -match 'content/branding/(icon|about)[^/]*\.png$') { $new = $logo }
    elseif ($name -match 'content/branding/about-logo[^/]*\.svg$' -or $name -match 'illustrations/shield[^/]*\.svg$') { $new = $shield }
    elseif ($name -match 'illustrations/(kit-[^/]*|no-connection|security-error|error-malformed-url)\.svg$') { $new = $melt }
    elseif ($name -match '\.(ftl|properties)$') {
      if ($method -eq 8) {
        $in = New-Object IO.Compression.DeflateStream((New-Object IO.MemoryStream(,$data)), [IO.Compression.CompressionMode]::Decompress)
        $plain = New-Object IO.MemoryStream; $in.CopyTo($plain); $in.Dispose(); $bytes = $plain.ToArray()
      } else { $bytes = $data }
      $old = $utf8.GetString($bytes)
      $text = [regex]::Replace($old, '\b(Mozilla )?Firefox( ESR)?\b', 'Snowflake')
      if ($name -match '\.ftl$') {
        foreach ($r in $rules) {
          if ($r -match '^s/(.*)/(.*)/g?;$') { $text = [regex]::Replace($text, '(?m)' + $Matches[1], $Matches[2]) }
        }
      }
      if ($text -cne $old) { $new = $utf8.GetBytes($text) }
    }
    if ($null -ne $new) {
      # gzip gives both the compressed bytes and the checksum a zip needs
      $gz = New-Object IO.MemoryStream
      $z = New-Object IO.Compression.GZipStream($gz, [IO.Compression.CompressionMode]::Compress, $true)
      $z.Write($new, 0, $new.Length); $z.Dispose(); $g = $gz.ToArray()
      $method = 8; $crc = [BitConverter]::ToUInt32($g, $g.Length - 8); $size = $new.Length; $csize = $g.Length - 18
      $data = New-Object byte[] $csize; [Array]::Copy($g, 10, $data, 0, $csize)
    }
    $offset = [uint32]$out.Position
    $w.Write([uint32]0x04034b50); $w.Write([uint16]20); $w.Write([uint16]0x800); $w.Write([uint16]$method); $w.Write([uint32]0x00210000)
    $w.Write([uint32]$crc); $w.Write([uint32]$csize); $w.Write([uint32]$size); $w.Write([uint16]$nlen); $w.Write([uint16]0)
    $w.Write($nameBytes); $w.Write($data)
    $d.Write([uint32]0x02014b50); $d.Write([uint16]20); $d.Write([uint16]20); $d.Write([uint16]0x800); $d.Write([uint16]$method); $d.Write([uint32]0x00210000)
    $d.Write([uint32]$crc); $d.Write([uint32]$csize); $d.Write([uint32]$size); $d.Write([uint16]$nlen)
    $d.Write([byte[]](New-Object byte[] 12)); $d.Write([uint32]$offset); $d.Write($nameBytes)
  }
  $at = [uint32]$out.Position; $cd = $dir.ToArray(); $w.Write($cd)
  $w.Write([uint32]0x06054b50); $w.Write([uint32]0); $w.Write([uint16]$count); $w.Write([uint16]$count)
  $w.Write([uint32]$cd.Length); $w.Write($at); $w.Write([uint16]0)
  [IO.File]::WriteAllBytes($path, $out.ToArray())
}
