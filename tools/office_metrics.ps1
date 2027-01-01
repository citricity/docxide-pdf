# Line metrics and advance widths of Office's fonts, read from the installed files on a
# Windows machine with Office: one line a face, for tools/office_metrics.py. No outlines are read.
param([string]$Out = "office_metrics.txt")
$ErrorActionPreference = "SilentlyContinue"
Add-Type -AssemblyName PresentationCore
$families = "Aptos","Aptos Display","Aptos Narrow","Arial Black","Arial Narrow","Book Antiqua","Bookman Old Style",
  "Calibri Light","Cambria","Candara","Century","Century Gothic","Century Schoolbook","Comic Sans MS","Consolas",
  "Constantia","Corbel","Franklin Gothic Book","Franklin Gothic Medium","Garamond","Georgia","Gill Sans MT","Impact",
  "Lucida Console","Lucida Sans","Lucida Sans Unicode","Palatino Linotype","Rockwell","Segoe UI","Segoe UI Light",
  "Segoe UI Semibold","Segoe UI Semilight","Tahoma","Trebuchet MS","Tw Cen MT","Verdana",
  "MS Gothic","MS PGothic","MS UI Gothic","MS Mincho","MS PMincho","Yu Gothic","Yu Gothic Light","Yu Mincho","Meiryo","SimSun","NSimSun","SimHei",
  "Microsoft YaHei","DengXian","Microsoft JhengHei","PMingLiU","MingLiU","Malgun Gothic","Batang","Gulim","Segoe UI Symbol","Segoe UI Emoji",
  "Symbol","Wingdings","Wingdings 2","Wingdings 3","Webdings"
$chars = @(0x20..0x7E) + @(0xA0..0x17F) + @(0x192,0x218,0x219,0x21A,0x21B,0x2C6,0x2C7) + @(0x2D8..0x2DD) +
  @(0x386..0x3CE) + @(0x401..0x45F) + @(0x490,0x491) + @(0x2010..0x2015) + @(0x2018..0x2022) + @(0x2026,0x2030,0x2039,0x203A,0x20AC,0x2116,0x2122) +
  @(0xF020..0xF0FF)
$dirs = "C:\Windows\Fonts","$env:LOCALAPPDATA\Microsoft\FontCache\4\CloudFonts","$env:LOCALAPPDATA\Microsoft\Windows\Fonts","C:\Program Files\Microsoft Office\root\VFS\Fonts"
$seen = @{}; $lines = New-Object System.Collections.Generic.List[string]
foreach ($f in Get-ChildItem $dirs -Recurse -File -Include *.ttf,*.ttc,*.otf) {
  $faces = 1; if ($f.Extension -eq ".ttc") { $faces = 4 }
  for ($i = 0; $i -lt $faces; $i++) {
    $g = $null; $g = New-Object System.Windows.Media.GlyphTypeface ([Uri]("file:///" + $f.FullName.Replace("\","/") + "#$i"))
    if (-not $g) { continue }
    $en = [System.Globalization.CultureInfo]::GetCultureInfo("en-US")
    $family = $g.Win32FamilyNames[$en]; $style = $g.Win32FaceNames[$en]; $key = "$family|$style"
    if ($families -notcontains $family -or $seen[$key]) { continue }
    $seen[$key] = 1
    $b = [IO.File]::ReadAllBytes($f.FullName)
    $u16 = { param($o) [int]$b[$o] * 256 + $b[$o + 1] }; $s16 = { param($o) $v = & $u16 $o; if ($v -gt 32767) { $v - 65536 } else { $v } }
    $u32 = { param($o) [int64](& $u16 $o) * 65536 + (& $u16 ($o + 2)) }
    $base = 0; if ($f.Extension -eq ".ttc") { $base = & $u32 (12 + 4 * $i) }
    $t = @{}; $n = & $u16 ($base + 4)
    for ($k = 0; $k -lt $n; $k++) { $r = $base + 12 + 16 * $k; $t[[Text.Encoding]::ASCII.GetString($b, $r, 4)] = & $u32 ($r + 8) }
    $o = $t["OS/2"]; $h = $t["hhea"]
    $m = @((& $u16 ($t["head"] + 18)), (& $s16 ($h + 4)), (& $s16 ($h + 6)), (& $s16 ($h + 8)), (& $s16 ($o + 68)), (& $s16 ($o + 70)), (& $s16 ($o + 72)),
      (& $u16 ($o + 74)), (& $u16 ($o + 76)), (& $u16 ($o + 62)), (& $s16 ($o + 2)))
    $map = $g.CharacterToGlyphMap; $adv = $g.AdvanceWidths; $gid = [uint16]0
    $w = foreach ($c in $chars) { if ($map.TryGetValue($c, [ref]$gid)) { "{0:x}={1}" -f $c, [int][Math]::Round($adv[$gid] * $m[0]) } }
    $lines.Add("$family|$style|$($m -join ',')|$($w -join ',')")
  }
}
[IO.File]::WriteAllLines($Out, $lines)
"$($lines.Count) faces"
