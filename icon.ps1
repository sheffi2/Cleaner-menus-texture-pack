param([string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
function Col([string]$h) { [Drawing.Color]::FromArgb([Convert]::ToInt32($h, 16)) }
function RR($x, $y, $w, $h, $r) {
  $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = 2 * $r
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90); $p.CloseFigure(); , $p
}
function Grad($x, $y, $w, $h, $a, $b, $ang) { New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.RectangleF $x, $y, $w, $h), (Col $a), (Col $b), [single]$ang) }
function Solid($c) { New-Object Drawing.SolidBrush (Col $c) }
function Line($c, $w) { New-Object Drawing.Pen((Col $c), $w) }
function Glow($x, $y, $w, $h, $c) {
  $e = New-Object Drawing.Drawing2D.GraphicsPath; $e.AddEllipse($x, $y, $w, $h)
  $q = New-Object Drawing.Drawing2D.PathGradientBrush $e; $q.CenterColor = (Col $c); $q.SurroundColors = @((Col ('00' + $c.Substring(2)))); $g.FillPath($q, $e)
}
$b = New-Object Drawing.Bitmap 1024, 1024; $g = [Drawing.Graphics]::FromImage($b)
$g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
$card = RR 0 0 1024 1024 200
$g.FillPath((Grad 0 0 1024 1024 'FF2B3FA8' 'FF0E1A3A' 65), $card); $g.SetClip($card)
# out-of-focus world behind the glass
Glow -220 -240 820 760 'E05FB4FF'; Glow 480 -160 800 700 'C0805CFF'; Glow -260 520 860 800 'D02FC48D'; Glow 480 560 840 800 'C02B4BFF'
# creative tabs
foreach ($i in 0..3) {
  $p = RR (150 + $i * 186) 150 166 140 44
  if ($i -eq 0) { $g.FillPath((Grad 150 150 166 140 'FF6483FF' 'FF2B4BFF' 90), $p); $g.DrawPath((Line 'C0DCE4FF' 5), $p) }
  else { $g.FillPath((Solid 'C0141821'), $p); $g.DrawPath((Line '60FFFFFF' 4), $p) }
}
foreach ($r in 0..1) { foreach ($c in 0..1) { $g.FillPath((Solid 'FFFFFFFF'), (RR (197 + $c * 38) (184 + $r * 38) 32 32 8)) } }
# panel
$g.FillPath((Solid '50000000'), (RR 136 334 752 586 72))
$panel = RR 136 314 752 586 72
$g.FillPath((Grad 136 314 752 586 'D0222838' 'E010131B' 75), $panel)
$g.SetClip($panel, 'Intersect'); $sheen = New-Object Drawing.Drawing2D.GraphicsPath
$sheen.AddPolygon([Drawing.PointF[]]@((New-Object Drawing.PointF 136, 314), (New-Object Drawing.PointF 560, 314), (New-Object Drawing.PointF 250, 900), (New-Object Drawing.PointF 136, 900)))
$g.FillPath((Solid '12FFFFFF'), $sheen); $g.SetClip($card)
$g.DrawPath((Line 'A8FFFFFF' 6), $panel)
foreach ($r in 0..2) { foreach ($c in 0..3) {
  $x = 190 + $c * 166; $y = 366 + $r * 166; $p = RR $x $y 146 146 34
  if ($r -eq 1 -and $c -eq 2) { $g.FillPath((Solid '60FFFFFF'), $p); $g.DrawPath((Line 'FFFFFFFF' 7), $p) }
  else { $g.FillPath((Solid '1EFFFFFF'), $p); $g.DrawPath((Line '58FFFFFF' 4), $p) }
} }
# cursor on the highlighted slot
$cur = [Drawing.PointF[]](@(@(612, 618), @(612, 778), @(652, 742), @(680, 802), @(712, 788), @(684, 730), @(738, 728)) | ForEach-Object { New-Object Drawing.PointF $_[0], $_[1] })
$pen = Line 'FF10131B' 16; $pen.LineJoin = 'Round'; $g.DrawPolygon($pen, $cur); $g.FillPolygon((Solid 'FFFFFFFF'), $cur)
$g.Dispose()
foreach ($s in @(@(512, 'icon.png'), @(128, 'pack.png'))) {
  $o = New-Object Drawing.Bitmap $s[0], $s[0]; $q = [Drawing.Graphics]::FromImage($o); $q.InterpolationMode = 'HighQualityBicubic'; $q.PixelOffsetMode = 'HighQuality'
  $q.DrawImage($b, 0, 0, $s[0], $s[0]); $q.Dispose(); $o.Save((Join-Path $Out $s[1]), [Drawing.Imaging.ImageFormat]::Png); $o.Dispose()
}
$b.Dispose()
