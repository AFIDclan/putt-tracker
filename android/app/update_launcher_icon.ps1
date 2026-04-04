Add-Type -AssemblyName System.Drawing

$source = 'c:\git\putt-tracker-garmin\resources\images\icon.png'
$targets = @{
    'mipmap-mdpi' = 48
    'mipmap-hdpi' = 72
    'mipmap-xhdpi' = 96
    'mipmap-xxhdpi' = 144
    'mipmap-xxxhdpi' = 192
}

$src = [System.Drawing.Image]::FromFile($source)

foreach ($entry in $targets.GetEnumerator()) {
    $dest = "c:\git\putt-tracker\android\app\src\main\res\$($entry.Key)\ic_launcher.png"
    $bmp = New-Object System.Drawing.Bitmap $entry.Value, $entry.Value
    $graphics = [System.Drawing.Graphics]::FromImage($bmp)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $graphics.DrawImage($src, 0, 0, $entry.Value, $entry.Value)
    $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bmp.Dispose()
}

$src.Dispose()
Write-Host 'ICONS_UPDATED'