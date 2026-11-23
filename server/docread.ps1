# Reads the text out of a PDF or a picture, using only what is built into Windows 11
# (Windows.Data.Pdf to draw each PDF page, Windows.Media.Ocr to read the words). Nothing is sent anywhere.
# Must run in Windows PowerShell 5.1 (powershell.exe), which can use these Windows parts.
# Usage:  powershell.exe -NoProfile -ExecutionPolicy Bypass -File docread.ps1 -Path C:\file.pdf
# Prints JSON: {"pages": ["text of page 1", ...], "error": ""}
param([Parameter(Mandatory = $true)][string]$Path, [int]$MaxPages = 30)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]

# Windows' "async" calls, waited for one at a time
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asTaskAction = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
function Await($op, [Type]$type) { $t = $asTaskGeneric.MakeGenericMethod($type).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result }
function AwaitAction($op) { $t = $asTaskAction.Invoke($null, @($op)); $t.Wait(-1) | Out-Null }

$ocr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if (-not $ocr) { $ocr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new('en-US')) }

function Read-Bitmap($stream) {
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $bmp = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $res = Await ($ocr.RecognizeAsync($bmp)) ([Windows.Media.Ocr.OcrResult])
    # Rebuild the page row by row from where each word sits, so table rows stay together
    # ("Total Cholesterol  5.9  mmol/L  < 5.2  HIGH") instead of coming out column by column.
    $words = foreach ($l in $res.Lines) { foreach ($w in $l.Words) {
        $r = $w.BoundingRect
        [pscustomobject]@{ x = $r.X; y = $r.Y + $r.Height / 2; h = $r.Height; right = $r.X + $r.Width; t = $w.Text } } }
    if (-not $words) { return '' }
    $rows = @(); $cur = @(); $cy = -1; $ch = 0
    foreach ($w in ($words | Sort-Object y)) {
        if ($cy -ge 0 -and [Math]::Abs($w.y - $cy) -gt [Math]::Max(6, 0.55 * $ch)) { $rows += , $cur; $cur = @() }
        $cur += $w; $cy = ($cur | Measure-Object y -Average).Average; $ch = ($cur | Measure-Object h -Average).Average
    }
    if ($cur) { $rows += , $cur }
    $text = foreach ($row in $rows) {
        $line = ''; $prev = $null
        foreach ($w in ($row | Sort-Object x)) {
            if ($prev) { $gap = $w.x - $prev.right; $line += $(if ($gap -gt 2.2 * $w.h) { '  |  ' } else { ' ' }) }
            $line += $w.t; $prev = $w
        }
        $line
    }
    $text -join "`n"
}

$out = @{ pages = @(); error = '' }
try {
    # Open the file as a plain .NET stream (works in the background startup task, where Windows'
    # StorageFile API is refused), then hand it to the Windows reader as a "random access stream".
    $fs = [System.IO.File]::OpenRead((Resolve-Path $Path).Path)
    $mem = New-Object System.IO.MemoryStream
    $fs.CopyTo($mem); $fs.Dispose(); $mem.Position = 0
    function New-RAStream { $mem.Position = 0; [System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($mem) }
    if ($Path -match '\.pdf$') {
        $pdf = Await ([Windows.Data.Pdf.PdfDocument]::LoadFromStreamAsync((New-RAStream))) ([Windows.Data.Pdf.PdfDocument])
        $n = [Math]::Min([int]$pdf.PageCount, $MaxPages)
        for ($i = 0; $i -lt $n; $i++) {
            $page = $pdf.GetPage($i)
            $opts = New-Object Windows.Data.Pdf.PdfPageRenderOptions
            # draw the page about 2x so small print reads well (OCR limit is about 10000 px)
            $w = [Math]::Min(2400, [int]($page.Size.Width * 2.2))
            $opts.DestinationWidth = $w
            $stream = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
            AwaitAction ($page.RenderToStreamAsync($stream, $opts))
            $out.pages += (Read-Bitmap $stream)
            $page.Dispose()
        }
    } else {
        $out.pages += (Read-Bitmap (New-RAStream))
    }
} catch {
    # show the real reason (Windows wraps it inside "One or more errors occurred")
    $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
    $out.error = $e.Message
}
$out | ConvertTo-Json -Compress -Depth 3
