param(
    [Parameter(Mandatory=$true)][string]$ImageDir,
    [Parameter(Mandatory=$true)][string]$OutFile,
    [int]$ThumbWidth = 400
)

Add-Type -AssemblyName System.Drawing

$files = Get-ChildItem -Path $ImageDir -File |
    Where-Object { $_.Extension -match '^\.(jpg|jpeg|png|webp)$' } |
    Sort-Object Name

$figures = @()
$i = 1
foreach ($f in $files) {
    $img = $null
    $thumb = $null
    $ms = $null
    try {
        $img = [System.Drawing.Image]::FromFile($f.FullName)

        $ratio = $ThumbWidth / $img.Width
        $newH = [int]($img.Height * $ratio)
        $thumb = New-Object System.Drawing.Bitmap $img, $ThumbWidth, $newH

        $ms = New-Object System.IO.MemoryStream
        $thumb.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        $b64 = [Convert]::ToBase64String($ms.ToArray())

        $figures += "<figure><img src='data:image/jpeg;base64,$b64' alt='$i'><figcaption>${i}: $($f.Name)</figcaption></figure>"
    } catch {
        continue
    } finally {
        if ($img) { $img.Dispose() }
        if ($thumb) { $thumb.Dispose() }
        if ($ms) { $ms.Dispose() }
        $i++
    }
}

$html = "<div style='display:flex;flex-wrap:wrap;gap:16px;'>`n" + ($figures -join "`n") + "`n</div>"

$html | Out-File -FilePath $OutFile -Encoding utf8

Write-Output "Generated gallery with $($files.Count) images: $OutFile"
