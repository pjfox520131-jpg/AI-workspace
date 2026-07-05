$ErrorActionPreference = "Stop"

$testDir = Join-Path $env:TEMP "ref-to-art-test-$(Get-Random)"
New-Item -ItemType Directory -Path $testDir -Force | Out-Null

Add-Type -AssemblyName System.Drawing
foreach ($name in @("sample_a.png", "sample_b.png")) {
    $bmp = New-Object System.Drawing.Bitmap 20, 20
    $bmp.Save((Join-Path $testDir $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$outFile = Join-Path $testDir "gallery.html"

& "$PSScriptRoot\make-gallery.ps1" -ImageDir $testDir -OutFile $outFile

$html = Get-Content $outFile -Raw

$failures = @()
if (($html | Select-String -Pattern "<figure>" -AllMatches).Matches.Count -ne 2) {
    $failures += "expected 2 <figure> tags"
}
if ($html -notmatch "data:image/jpeg;base64,") {
    $failures += "expected base64-embedded jpeg data URIs"
}
if ($html -notmatch "1: sample_a.png") {
    $failures += "expected caption '1: sample_a.png'"
}
if ($html -notmatch "2: sample_b.png") {
    $failures += "expected caption '2: sample_b.png'"
}

Remove-Item $testDir -Recurse -Force

if ($failures.Count -gt 0) {
    Write-Error ("FAILED:`n" + ($failures -join "`n"))
    exit 1
} else {
    Write-Output "PASSED"
}
