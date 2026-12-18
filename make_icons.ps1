$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot "icons"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Draw-SwirlBackdrop($g, [int]$size) {
    $g.Clear([System.Drawing.Color]::FromArgb(255, 10, 22, 30))
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse(-$size * 0.25, -$size * 0.25, $size * 1.50, $size * 1.50)
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb(255, 24, 62, 54)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(255, 10, 18, 28))
    $g.FillRectangle($pgb, 0, 0, $size, $size)
    $pgb.Dispose()
    $path.Dispose()

    # Subtle Art Deco gold corner filigree
    $pGold = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 238, 192, 64), [float]($size * 0.015))
    $m = $size * 0.08
    $g.DrawRectangle($pGold, $m, $m, $size - $m * 2, $size - $m * 2)
    $pGold.Dispose()
}

function Draw-SetlatroIcon([int]$size, [bool]$withBg, [bool]$mono) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

    if ($withBg) {
        Draw-SwirlBackdrop $g $size
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }

    $cw = [float]($size * 0.44)
    $ch = [float]($size * 0.62)
    $cx = $size * 0.5
    $cy = $size * 0.5

    # Back tilted card (left)
    $st1 = $g.Save()
    $g.TranslateTransform($cx - $size * 0.10, $cy + $size * 0.02)
    $g.RotateTransform(-14.0)
    $p1 = New-RoundedRectPath (-$cw * 0.5) (-$ch * 0.5) $cw $ch ($size * 0.06)
    if ($mono) {
        $b1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(190, 255, 255, 255))
        $g.FillPath($b1, $p1)
        $b1.Dispose()
    } else {
        $b1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 240, 234, 220))
        $g.FillPath($b1, $p1)
        $pen1 = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 212, 168, 56), [float]($size * 0.02))
        $g.DrawPath($pen1, $p1)
        $b1.Dispose(); $pen1.Dispose()
    }
    $p1.Dispose()
    $g.Restore($st1)

    # Front tilted card (right) with 3 Set symbols
    $st2 = $g.Save()
    $g.TranslateTransform($cx + $size * 0.06, $cy - $size * 0.01)
    $g.RotateTransform(8.0)
    $p2 = New-RoundedRectPath (-$cw * 0.5) (-$ch * 0.5) $cw $ch ($size * 0.06)
    if ($mono) {
        $b2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $g.FillPath($b2, $p2)
        $b2.Dispose()
    } else {
        $b2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 248, 244, 235))
        $g.FillPath($b2, $p2)
        $pen2 = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 248, 194, 42), [float]($size * 0.025))
        $g.DrawPath($pen2, $p2)
        $b2.Dispose(); $pen2.Dispose()

        $rx = $cw * 0.28
        $ry = $ch * 0.11

        # Top: Red Solid Diamond
        $y1 = -$ch * 0.26
        $d1 = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF(0, ($y1 - $ry))),
            (New-Object System.Drawing.PointF($rx, $y1)),
            (New-Object System.Drawing.PointF(0, ($y1 + $ry))),
            (New-Object System.Drawing.PointF((-$rx), $y1))
        )
        $br1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 229, 57, 53))
        $g.FillPolygon($br1, $d1)
        $br1.Dispose()

        # Mid: Green Solid Oval
        $ovPath = New-RoundedRectPath (-$rx) (-$ry) ($rx * 2) ($ry * 2) $ry
        $br2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 34, 160, 85))
        $g.FillPath($br2, $ovPath)
        $br2.Dispose(); $ovPath.Dispose()

        # Bot: Purple Open Diamond
        $y3 = $ch * 0.26
        $d3 = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF(0, ($y3 - $ry))),
            (New-Object System.Drawing.PointF($rx, $y3)),
            (New-Object System.Drawing.PointF(0, ($y3 + $ry))),
            (New-Object System.Drawing.PointF((-$rx), $y3))
        )
        $pr3 = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 126, 58, 242), [float]($size * 0.024))
        $g.DrawPolygon($pr3, $d3)
        $pr3.Dispose()
    }
    $p2.Dispose()
    $g.Restore($st2)

    $g.Dispose()
    return $bmp
}

foreach ($sz in @(48, 72, 96, 144, 192)) {
    $bmp = Draw-SetlatroIcon $sz $true $false
    $bmp.Save((Join-Path $outDir "icon_$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

foreach ($sz in @(108, 162, 216, 324, 432)) {
    $fg = Draw-SetlatroIcon $sz $false $false
    $fg.Save((Join-Path $outDir "fg_$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $fg.Dispose()

    $bg = New-Object System.Drawing.Bitmap($sz, $sz)
    $g = [System.Drawing.Graphics]::FromImage($bg)
    Draw-SwirlBackdrop $g $sz
    $g.Dispose()
    $bg.Save((Join-Path $outDir "bg_$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bg.Dispose()

    $mn = Draw-SetlatroIcon $sz $false $true
    $mn.Save((Join-Path $outDir "mono_$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $mn.Dispose()
}

$sp = Draw-SetlatroIcon 432 $false $false
$sp.Save((Join-Path $outDir "splash_432.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$sp.Dispose()
Write-Output "Generated Art Deco Setlatro icons in $outDir"
