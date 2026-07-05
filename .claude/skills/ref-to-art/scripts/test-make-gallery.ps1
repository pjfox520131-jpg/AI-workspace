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
}

# --- Test case 2: 壊れた画像ファイルが混在していてもクラッシュせず、正常な画像だけがギャラリーに含まれる ---
$testDir2 = Join-Path $env:TEMP "ref-to-art-test-$(Get-Random)"
New-Item -ItemType Directory -Path $testDir2 -Force | Out-Null

foreach ($name in @("valid_a.png", "valid_b.png")) {
    $bmp = New-Object System.Drawing.Bitmap 20, 20
    $bmp.Save((Join-Path $testDir2 $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

# 拡張子はpngだが中身は有効な画像データではない壊れたファイル
Set-Content -Path (Join-Path $testDir2 "broken.png") -Value "this is not a valid image" -Encoding ascii

$outFile2 = Join-Path $testDir2 "gallery.html"

& "$PSScriptRoot\make-gallery.ps1" -ImageDir $testDir2 -OutFile $outFile2

$html2 = Get-Content $outFile2 -Raw

$failures2 = @()
if (($html2 | Select-String -Pattern "<figure>" -AllMatches).Matches.Count -ne 2) {
    $failures2 += "expected 2 <figure> tags (broken image should be excluded)"
}
if ($html2 -notmatch "data:image/jpeg;base64,") {
    $failures2 += "expected base64-embedded jpeg data URIs"
}
if ($html2 -notmatch "valid_a.png") {
    $failures2 += "expected caption containing 'valid_a.png'"
}
if ($html2 -notmatch "valid_b.png") {
    $failures2 += "expected caption containing 'valid_b.png'"
}
if ($html2 -match "broken.png") {
    $failures2 += "broken.png should not appear in the gallery"
}

Remove-Item $testDir2 -Recurse -Force

if ($failures2.Count -gt 0) {
    Write-Error ("FAILED (broken image test):`n" + ($failures2 -join "`n"))
    exit 1
}

# --- Test case 3: .webp拡張子のファイルは収集・処理対象から除外される(GDI+がWebPをデコードできないため) ---
$testDir3 = Join-Path $env:TEMP "ref-to-art-test-$(Get-Random)"
New-Item -ItemType Directory -Path $testDir3 -Force | Out-Null

foreach ($name in @("valid_c.png", "valid_d.png")) {
    $bmp = New-Object System.Drawing.Bitmap 20, 20
    $bmp.Save((Join-Path $testDir3 $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

# 中身は正常なPNGバイト列だが拡張子が.webpのファイル(拡張子フィルタで除外されるべき)
$bmpWebp = New-Object System.Drawing.Bitmap 20, 20
$bmpWebp.Save((Join-Path $testDir3 "sneaky.webp"), [System.Drawing.Imaging.ImageFormat]::Png)
$bmpWebp.Dispose()

$outFile3 = Join-Path $testDir3 "gallery.html"

& "$PSScriptRoot\make-gallery.ps1" -ImageDir $testDir3 -OutFile $outFile3

$html3 = Get-Content $outFile3 -Raw

$failures3 = @()
if (($html3 | Select-String -Pattern "<figure>" -AllMatches).Matches.Count -ne 2) {
    $failures3 += "expected 2 <figure> tags (.webp file should be excluded)"
}
if ($html3 -match "sneaky") {
    $failures3 += "sneaky.webp should not appear in the gallery"
}
if ($html3 -match "\.webp") {
    $failures3 += ".webp should not appear anywhere in the gallery output"
}

Remove-Item $testDir3 -Recurse -Force

if ($failures3.Count -gt 0) {
    Write-Error ("FAILED (webp exclusion test):`n" + ($failures3 -join "`n"))
    exit 1
}

Write-Output "PASSED"
