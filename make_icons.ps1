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

function Draw-SetlatroIcon([int]$size, [bool]$withBg, [bool]$mono) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

    if ($withBg) {
        $bgRect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
        $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
            $bgRect,
            [System.Drawing.Color]::FromArgb(255, 22, 34, 58),
            [System.Drawing.Color]::FromArgb(255, 12, 16, 28),
            45.0
        )
        $g.FillRectangle($bgBrush, $bgRect)
        $bgBrush.Dispose()
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }

    # Card body in center
    $cw = [float]($size * 0.56)
    $ch = [float]($size * 0.72)
    $cx = ($size - $cw) * 0.5
    $cy = ($size - $ch) * 0.5
    $cardPath = New-RoundedRectPath $cx $cy $cw $ch ($size * 0.08)

    if ($mono) {
        $cBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $g.FillPath($cBrush, $cardPath)
        $cBrush.Dispose()
    } else {
        $cBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 248, 245, 238))
        $g.FillPath($cBrush, $cardPath)
        $cPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 248, 194, 42), [float]($size * 0.03))
        $g.DrawPath($cPen, $cardPath)
        $cBrush.Dispose()
        $cPen.Dispose()

        # 3 Set symbols inside card: Red Diamond, Green Oval, Purple Diamond
        $sx = $size * 0.5
        $rx = $cw * 0.28
        $ry = $ch * 0.11

        # Top: Red Diamond
        $y1 = $cy + $ch * 0.24
        $d1 = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF($sx, ($y1 - $ry))),
            (New-Object System.Drawing.PointF(($sx + $rx), $y1)),
            (New-Object System.Drawing.PointF($sx, ($y1 + $ry))),
            (New-Object System.Drawing.PointF(($sx - $rx), $y1))
        )
        $b1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 229, 57, 53))
        $g.FillPolygon($b1, $d1)
        $b1.Dispose()

        # Mid: Green Oval
        $y2 = $cy + $ch * 0.50
        $ovPath = New-RoundedRectPath ($sx - $rx) ($y2 - $ry) ($rx * 2) ($ry * 2) $ry
        $b2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 34, 160, 85))
        $g.FillPath($b2, $ovPath)
        $b2.Dispose()
        $ovPath.Dispose()

        # Bot: Purple Open Diamond
        $y3 = $cy + $ch * 0.76
        $d3 = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF($sx, ($y3 - $ry))),
            (New-Object System.Drawing.PointF(($sx + $rx), $y3)),
            (New-Object System.Drawing.PointF($sx, ($y3 + $ry))),
            (New-Object System.Drawing.PointF(($sx - $rx), $y3))
        )
        $p3 = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 126, 58, 242), [float]($size * 0.025))
        $g.DrawPolygon($p3, $d3)
        $p3.Dispose()
    }

    $cardPath.Dispose()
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
    $g.Clear([System.Drawing.Color]::FromArgb(255, 16, 24, 42))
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
Write-Output "Generated Setlatro icons in $outDir"
