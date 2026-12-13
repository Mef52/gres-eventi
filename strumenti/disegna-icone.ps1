# Disegna le icone dell'app: una G stilizzata, arco cobalto (#2340c9) e barra terracotta (#bf5416) su fondo crema.
# Uso (dalla cartella del sito):  powershell -ExecutionPolicy Bypass -File strumenti\disegna-icone.ps1
Add-Type -AssemblyName System.Drawing
$out = Join-Path (Split-Path $PSScriptRoot -Parent) "icone"
New-Item -ItemType Directory -Force $out | Out-Null

$cobalto = [Drawing.Color]::FromArgb(0x23,0x40,0xc9)
$terra   = [Drawing.Color]::FromArgb(0xbf,0x54,0x16)
$crema   = [Drawing.Color]::FromArgb(0xf3,0xef,0xe7)

function Disegna([int]$size, [bool]$maskable, [string]$file) {
  $bmp = New-Object Drawing.Bitmap $size, $size
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.Clear([Drawing.Color]::Transparent)
  $bg = New-Object Drawing.SolidBrush $crema
  if ($maskable) {
    # a tutto campo: il sistema la ritaglia (cerchio, goccia, quadrato)
    $g.FillRectangle($bg, 0, 0, $size, $size)
    $scale = 0.62   # la G resta dentro la zona sicura (cerchio dell'80%)
  } else {
    $r = $size * 0.22
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $d = 2 * $r; $w = $size
    $p.AddArc(0, 0, $d, $d, 180, 90); $p.AddArc($w - $d, 0, $d, $d, 270, 90)
    $p.AddArc($w - $d, $w - $d, $d, $d, 0, 90); $p.AddArc(0, $w - $d, $d, $d, 90, 90)
    $p.CloseFigure(); $g.FillPath($bg, $p)
    $scale = 0.78
  }
  $c = $size / 2
  $R = $size * $scale / 2            # raggio esterno della G
  $t = $R * 0.36                     # spessore del tratto
  $rc = $R - $t / 2                  # raggio della linea centrale
  # arco della G (cobalto): apertura in alto a destra
  $pen = New-Object Drawing.Pen $cobalto, $t
  $pen.StartCap = [Drawing.Drawing2D.LineCap]::Round
  $pen.EndCap = [Drawing.Drawing2D.LineCap]::Flat
  $g.DrawArc($pen, [float]($c - $rc), [float]($c - $rc), [float](2*$rc), [float](2*$rc), -42, -318)
  # barra della G (terracotta): orizzontale, attaccata sotto la fine dell'arco
  $pen2 = New-Object Drawing.Pen $terra, $t
  $pen2.StartCap = [Drawing.Drawing2D.LineCap]::Round
  $pen2.EndCap = [Drawing.Drawing2D.LineCap]::Flat
  $y = $c + $t / 2 - [Math]::Max(1, $size * 0.004)
  $g.DrawLine($pen2, [float]($c + $t * 0.1), [float]$y, [float]($c + $R), [float]$y)
  $g.Dispose()
  $bmp.Save((Join-Path $out $file), [Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  Write-Host "creata icone\$file"
}

Disegna 192 $false "icona-192.png"
Disegna 512 $false "icona-512.png"
Disegna 192 $true  "icona-maskable-192.png"
Disegna 512 $true  "icona-maskable-512.png"
Disegna 180 $true  "apple-touch-icon.png"
Disegna 48  $false "favicon-48.png"
