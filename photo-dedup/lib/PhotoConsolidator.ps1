function Get-PhotoYearMonth {
    param(
        [Parameter(Mandatory)]
        [string]$FullPath,
        [Parameter(Mandatory)]
        [datetime]$LastWriteTime,
        [switch]$PreferParentFolderName
    )

    if ($PreferParentFolderName) {
        $parentFolderName = Split-Path (Split-Path $FullPath -Parent) -Leaf
        if ($parentFolderName -match '^\d{4}-\d{2}$') {
            return $parentFolderName
        }
    }

    return $LastWriteTime.ToString('yyyy-MM')
}

function Get-UniqueDestinationPath {
    param(
        [Parameter(Mandatory)]
        [string]$DestinationDir,
        [Parameter(Mandatory)]
        [string]$FileName,
        [Parameter(Mandatory)]
        [string]$SourceHash
    )

    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $ext = [System.IO.Path]::GetExtension($FileName)
    $candidateName = $FileName
    $counter = 1

    while ($true) {
        $candidatePath = Join-Path $DestinationDir $candidateName
        if (-not (Test-Path $candidatePath)) {
            return $candidatePath
        }
        $existingHash = (Get-FileHash -Path $candidatePath -Algorithm SHA256).Hash
        if ($existingHash -eq $SourceHash) {
            return $null
        }
        $counter++
        $candidateName = "${baseName}_${counter}${ext}"
    }
}