# YouTube channel banner for Humbit / Static Bound.
# Drawn as pixel art on a 640x360 canvas, then scaled x4 to 2560x1440 with hard pixels.
# Everything important sits inside YouTube's always-visible safe area (1546x423 in the middle).
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$S = Join-Path $root "Assets\Sprites"
$out = Join-Path $PSScriptRoot "assets\branding\humbit_banner_2560x1440.png"

$W = 640; $H = 360
$c = New-Object System.Drawing.Bitmap $W, $H
$g = [System.Drawing.Graphics]::FromImage($c)
$g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
function Hx($h) { [System.Drawing.ColorTranslator]::FromHtml("#$h") }
function Box($x, $y, $w, $h, $col) { $g.FillRectangle((New-Object System.Drawing.SolidBrush $col), $x, $y, $w, $h) }
function Spr($bmp, $frame, $fw, $fh, $x, $y, $scale, [bool]$flip = $false) {
    $dst = if ($flip) { New-Object System.Drawing.Rectangle ([int]($x + $fw * $scale)), ([int]$y), (-$fw * $scale), ($fh * $scale) }
           else { New-Object System.Drawing.Rectangle ([int]$x), ([int]$y), ($fw * $scale), ($fh * $scale) }
    $g.DrawImage($bmp, $dst, (New-Object System.Drawing.Rectangle ($frame * $fw), 0, $fw, $fh), 'Pixel')
}

# --- dusk sky in hard bands, with stars
$bands = "1a1438", "221a48", "2e2058", "3d2766", "553070", "7a3a78", "a8487a", "d06a78", "f09a78"
$horizon = 214
for ($i = 0; $i -lt $bands.Count; $i++) {
    $y0 = [int]($horizon * $i / $bands.Count); $y1 = [int]($horizon * ($i + 1) / $bands.Count)
    Box 0 $y0 $W ($y1 - $y0) (Hx $bands[$i])
}
$rng = New-Object System.Random 7
for ($i = 0; $i -lt 90; $i++) {
    $sx = $rng.Next(0, $W); $sy = $rng.Next(0, 110)
    Box $sx $sy 1 1 ($(if ($rng.NextDouble() -lt 0.25) { Hx "8ff4ff" } else { Hx "fbf1dc" }))
}

# --- Oakhaven skyline sitting on the horizon (houses, arcade, diner, trees, and the Broadcast Spire far off)
$world = [System.Drawing.Bitmap]::FromFile("$S\World_3D_Structures.png")
$hood = [System.Drawing.Bitmap]::FromFile("$S\Neighborhood_Structures.png")
$sky = @(@($hood, 0, -20), @($world, 3, 52), @($world, 0, 98), @($hood, 2, 176), @($world, 1, 250), @($world, 3, 318),
         @($world, 2, 360), @($hood, 4, 430), @($world, 3, 500), @($hood, 1, 548), @($world, 4, 604))
foreach ($b in $sky) { Spr $b[0] $b[1] 96 96 $b[2] ($horizon - 86) 1 }

# --- ground: grass verge, sidewalk, road (from the game's own street strip)
$strip = [System.Drawing.Bitmap]::FromFile((Join-Path $PSScriptRoot "assets\scenes\walk_strip.png"))
for ($x = 0; $x -lt $W; $x += 960) { $g.DrawImage($strip, (New-Object System.Drawing.Rectangle $x, ($horizon), 960, 192), (New-Object System.Drawing.Rectangle 0, 0, 960, 192), 'Pixel') }
Box 0 ($horizon - 1) $W 2 (Hx "141020")

# --- title block, left side of the safe area, in the game's own pixel font
$src = Get-Content (Join-Path $root "Src\Graphics\SmoothFontGlyphs.cs") -Raw
$glyphs = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
foreach ($m in [regex]::Matches($src, "\['(.)'\]\s*=\s*G\((\d+),\s*((?:""[01]+"",?\s*)+)\)")) {
    $rows = @([regex]::Matches($m.Groups[3].Value, '"([01]+)"') | ForEach-Object { $_.Groups[1].Value })
    $glyphs[$m.Groups[1].Value] = @{ W = [int]$m.Groups[2].Value; Rows = $rows }
}
function Text($str, $x, $y, $dot, $col, $shadowCol) {
    $cx = $x
    foreach ($chr in $str.ToCharArray()) {
        $k = [string]$chr
        if (-not $glyphs.ContainsKey($k)) { $k = $k.ToUpperInvariant() }
        if (-not $glyphs.ContainsKey($k)) { $cx += 4 * $dot; continue }
        $gl = $glyphs[$k]; $gw = $gl.W
        $on = { param($px, $py) $px -ge 0 -and $py -ge 0 -and $px -lt $gw -and $py -lt 11 -and $gl.Rows[$py][$px] -eq '1' }
        foreach ($pass in 0, 1, 2) {
            for ($py = -1; $py -le 11; $py++) { for ($px = -1; $px -le $gw; $px++) {
                $isOn = & $on $px $py
                if ($pass -eq 2) { if ($isOn) { Box ($cx + $px * $dot) ($y + $py * $dot) $dot $dot $col } ; continue }
                if ($isOn) { continue }
                $near = $false
                for ($dy = -1; $dy -le 1; $dy++) { for ($dx = -1; $dx -le 1; $dx++) { if (& $on ($px + $dx) ($py + $dy)) { $near = $true } } }
                if (-not $near) { continue }
                if ($pass -eq 0) { Box ($cx + ($px + 1) * $dot) ($y + ($py + 1) * $dot) $dot $dot $shadowCol }
                else { Box ($cx + $px * $dot) ($y + $py * $dot) $dot $dot (Hx "141020") }
            } }
        }
        $cx += ($gw + 2) * $dot
    }
}
# safe area on the canvas: x 127..513, y 127..233
# title sits in a pixel window, same style as the game's UI (stepped corners, 1px border, accent line)
function Window($x, $y, $w, $h, $border, $fill) {
    Box ($x + 2) ($y + 2) $w $h ([System.Drawing.Color]::FromArgb(110, 0, 0, 0))
    Box ($x + 1) $y ($w - 2) $h $border; Box $x ($y + 1) $w ($h - 2) $border
    Box ($x + 2) ($y + 1) ($w - 4) ($h - 2) $fill; Box ($x + 1) ($y + 2) ($w - 2) ($h - 4) $fill
    Box ($x + 4) ($y + 2) ($w - 8) 1 ([System.Drawing.Color]::FromArgb(150, $border.R, $border.G, $border.B))
}
Window 130 128 176 102 (Hx "4fd4e6") (Hx "16112c")
Text "STATIC" 140 136 3 (Hx "4fd4e6") (Hx "141020")
Text "BOUND" 140 172 3 (Hx "ff47a3") (Hx "141020")
Text "A pixel RPG by Humbit" 142 212 1 (Hx "fbf1dc") (Hx "141020")

# --- the club walking right, standing on the sidewalk on the right side of the safe area
$kip = [System.Drawing.Bitmap]::FromFile("$S\Kip_spritesheet.png")
$roxy = [System.Drawing.Bitmap]::FromFile("$S\Roxy_spritesheet.png")
$milo = [System.Drawing.Bitmap]::FromFile("$S\Milo_spritesheet.png")
$feetY = 238
Spr $milo 5 48 48 326 ($feetY - 31 * 2) 2 $true
Spr $roxy 6 48 48 378 ($feetY - 31 * 2) 2 $false
Spr $kip 4 48 48 430 ($feetY - 31 * 2) 2 $true

$g.Dispose()
$big = New-Object System.Drawing.Bitmap ($W * 4), ($H * 4)
$g2 = [System.Drawing.Graphics]::FromImage($big)
$g2.InterpolationMode = 'NearestNeighbor'; $g2.PixelOffsetMode = 'Half'
$g2.DrawImage($c, 0, 0, $big.Width, $big.Height)
$g2.Dispose()
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
$big.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
foreach ($b in $c, $big, $world, $hood, $strip, $kip, $roxy, $milo) { $b.Dispose() }
"wrote $out"
