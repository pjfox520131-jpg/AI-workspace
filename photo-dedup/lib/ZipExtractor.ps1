function Expand-DcimArchive {
    param(
        [Parameter(Mandatory)]
        [string]$ZipPath,
        [Parameter(Mandatory)]
        [string]$DestinationDir
    )

    $alreadyExtracted = (Test-Path $DestinationDir) -and
        ((Get-ChildItem -Path $DestinationDir -Recurse -File -ErrorAction SilentlyContinue).Count -gt 0)

    if ($alreadyExtracted) {
        Write-Host "既に展開済みのためスキップ: $DestinationDir"
        return
    }

    if (-not (Test-Path $DestinationDir)) {
        New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $DestinationDir)
}
