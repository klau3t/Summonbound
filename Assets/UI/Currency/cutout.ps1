# Currency icons  ->  transparent 512x512 PNGs for Roblox
#
#     powershell -ExecutionPolicy Bypass -File cutout.ps1 <source.jpg>
#
# The source art has a fake "transparent" checkerboard painted into the JPG; ../CheckerKey.cs
# removes it. The three icons (ticket, gem, coin, left to right) are cropped to square PNGs next
# to this file. Also writes preview.png (the three icons on a coloured background) for a check.
param([Parameter(Mandatory = $true)][string]$Source)

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -Path (Join-Path $here '..\CheckerKey.cs')

$bmp = New-Object System.Drawing.Bitmap $Source
# 46px squares (2752 / 60); the first row is cut to 40px
$keyed = [CheckerKey]::Key($bmp, 45.87, 0, 5.87)
$H = $bmp.Height
$cuts = 0, 943, 1803, $bmp.Width # the gaps between the three icons
$bmp.Dispose()

$names = 'ticket.png', 'gem.png', 'coin.png'
$preview = New-Object System.Drawing.Bitmap 1536, 512
$gr = [System.Drawing.Graphics]::FromImage($preview)
$gr.Clear([System.Drawing.Color]::FromArgb(40, 120, 220))
for ($n = 0; $n -lt 3; $n++) {
	$area = New-Object System.Drawing.Rectangle $cuts[$n], 0, ($cuts[$n + 1] - $cuts[$n]), $H
	# sized to the solid body; the faintest glow may be clipped
	$box = [CheckerKey]::Square([CheckerKey]::BBox($keyed, $area, 0.5), 1.06)
	$icon = [CheckerKey]::Crop($keyed, $area, $box, 512)
	$icon.Save((Join-Path $here $names[$n]), [System.Drawing.Imaging.ImageFormat]::Png)
	$gr.DrawImage($icon, $n * 512, 0, 512, 512)
	$icon.Dispose()
	"wrote $($names[$n])"
}
$gr.Dispose()
$preview.Save((Join-Path $here 'preview.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$preview.Dispose()
