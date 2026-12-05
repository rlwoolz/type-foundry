# Draws the Home Screen icons and favicon: one letter tile (Plain theme
# colours) on the green table. Run again after a rename.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\make_icons.ps1
#       [-Letter F] [-Value 5] [-Face '#C8D7EE'] [-Web web]
#
# -Face is the tile's colour: the Plain theme's colour for the letter's
# rarity (assets/themes/plain/theme.json, colors.rarity). -Value is the
# letter's value (tuning.json, its rarity's baseValue).
param(
  [string] $Letter = 'F',
  [string] $Value = '5',
  [string] $Face = '#C8D7EE',
  [string] $Web = 'web'
)
Add-Type -AssemblyName System.Drawing

function Hex([string] $h) { [System.Drawing.ColorTranslator]::FromHtml($h) }

function RoundRect([float] $x, [float] $y, [float] $w, [float] $h, [float] $r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = 2 * $r
  $p.AddArc($x, $y, $d, $d, 180, 90)
  $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

# $tileShare: tile width as a share of the icon (smaller for maskable icons,
# whose edges may be cut to a circle).
function Draw-Icon([int] $size, [float] $tileShare, [string] $path) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear((Hex '#1F3B2D'))

  $t = $size * $tileShare
  $x = ($size - $t) / 2
  $y = ($size - $t) / 2
  $tile = RoundRect $x $y $t $t ($t * 0.14)
  $g.FillPath((New-Object System.Drawing.SolidBrush (Hex $Face)), $tile)
  $pen = New-Object System.Drawing.Pen (Hex '#6E6A60'), ([Math]::Max(1, $t * 0.05))
  $g.DrawPath($pen, $tile)

  $ink = New-Object System.Drawing.SolidBrush (Hex '#2B2620')
  $center = New-Object System.Drawing.StringFormat
  $center.Alignment = 'Center'
  $center.LineAlignment = 'Center'
  $big = New-Object System.Drawing.Font 'Segoe UI', ($t * 0.56), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawString($Letter, $big, $ink, (New-Object System.Drawing.RectangleF $x, ($y - $t * 0.04), $t, $t), $center)
  if ($size -ge 64) {
    $small = New-Object System.Drawing.Font 'Segoe UI', ($t * 0.17), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($Value, $small, $ink, (New-Object System.Drawing.RectangleF ($x + $t * 0.68), ($y + $t * 0.68), ($t * 0.26), ($t * 0.26)), $center)
  }
  $g.Dispose()
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

$Web = (Resolve-Path $Web).Path
Draw-Icon 192 0.72 (Join-Path $Web 'icons\Icon-192.png')
Draw-Icon 512 0.72 (Join-Path $Web 'icons\Icon-512.png')
Draw-Icon 192 0.56 (Join-Path $Web 'icons\Icon-maskable-192.png')
Draw-Icon 512 0.56 (Join-Path $Web 'icons\Icon-maskable-512.png')
Draw-Icon 180 0.72 (Join-Path $Web 'icons\apple-touch-icon.png')
Draw-Icon 32 0.84 (Join-Path $Web 'favicon.png')
