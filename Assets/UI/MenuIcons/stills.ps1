# HUD nav-button icons  ->  transparent 256x256 PNGs for Roblox
#
#   1. Dump the video's frames (Blender ships the video decoder):
#        blender -b --factory-startup --python extract_frames.py -- <video.mp4> <frames_dir>
#   2. powershell -ExecutionPolicy Bypass -File stills.ps1 <frames_dir>\frame_0001.png
#
# The video shows four icons on a painted checkerboard: Play (top left), Party (top right),
# Teleport (bottom left), Quests (bottom right). ../CheckerKey.cs removes the checkerboard from
# the chosen frame and each icon is cropped to a square <Name>.png next to this file.
# Also writes preview.png (the four icons on a coloured background) for a quick check.
param([Parameter(Mandatory = $true)][string]$Frame)

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -Path (Join-Path $here '..\CheckerKey.cs')

$bmp = New-Object System.Drawing.Bitmap $Frame
# ~21.5px squares; square edges at x = 16, y = 18
$keyed = [CheckerKey]::Key($bmp, 21.54, 5.54, 3.54)
$bmp.Dispose()

$icons = @(
	@{ Name = 'Play';     Area = New-Object System.Drawing.Rectangle 0, 0, 640, 360 },
	@{ Name = 'Party';    Area = New-Object System.Drawing.Rectangle 640, 0, 640, 360 },
	@{ Name = 'Teleport'; Area = New-Object System.Drawing.Rectangle 0, 360, 640, 360 },
	@{ Name = 'Quests';   Area = New-Object System.Drawing.Rectangle 640, 360, 640, 360 }
)
$preview = New-Object System.Drawing.Bitmap 1024, 256
$gr = [System.Drawing.Graphics]::FromImage($preview)
$gr.Clear([System.Drawing.Color]::FromArgb(40, 120, 220))
for ($n = 0; $n -lt $icons.Count; $n++) {
	$icon = $icons[$n]
	$box = [CheckerKey]::Square([CheckerKey]::BBox($keyed, $icon.Area, 0.5), 1.04)
	$img = [CheckerKey]::Crop($keyed, $icon.Area, $box, 256)
	$img.Save((Join-Path $here "$($icon.Name).png"), [System.Drawing.Imaging.ImageFormat]::Png)
	$gr.DrawImage($img, $n * 256, 0, 256, 256)
	$img.Dispose()
	"wrote $($icon.Name).png"
}
$gr.Dispose()
$preview.Save((Join-Path $here 'preview.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$preview.Dispose()
