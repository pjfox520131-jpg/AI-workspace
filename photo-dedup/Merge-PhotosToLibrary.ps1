param(
    [string]$DestinationRoot = "F:\Photos"
)

. "$PSScriptRoot\lib\ZipExtractor.ps1"
. "$PSScriptRoot\lib\PhotoConsolidator.ps1"

$dcimZipPath = "F:\バックアップ写真\DCIM.zip"
$dcimExtractDir = Join-Path $PSScriptRoot "_dcim_extracted"

Write-Host "DCIM.zip を展開しています..."
Expand-DcimArchive -ZipPath $dcimZipPath -DestinationDir $dcimExtractDir

$sources = @(
    @{ Name = "dc5-i_photos"; Path = "F:\backup\dc5-i_photos"; PreferParentFolderName = $true }
    @{ Name = "DCIM.zip";      Path = $dcimExtractDir; PreferParentFolderName = $false }
    @{ Name = "悠馬写真";       Path = "F:\Somari\悠馬写真"; PreferParentFolderName = $false }
    @{ Name = "ケータイ写真";    Path = "F:\hideki\Pictures\ケータイ写真"; PreferParentFolderName = $false }
)

$copied = 0
$skipped = 0
$errors = 0

foreach ($source in $sources) {
    if (-not (Test-Path $source.Path)) {
        Write-Warning "収集元フォルダが見つかりません: $($source.Name) ($($source.Path))"
        continue
    }

    $files = Get-ChildItem -Path $source.Path -Recurse -File -ErrorAction SilentlyContinue -ErrorVariable enumErrors
    if ($enumErrors) {
        foreach ($err in $enumErrors) {
            Write-Warning "列挙中にエラーが発生したためスキップ: $($err.TargetObject) - $($err.Exception.Message)"
        }
    }
    Write-Host "$($source.Name): $($files.Count) 件を処理します..."

    foreach ($file in $files) {
        try {
            $hash = (Get-FileHash -Path $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
        } catch {
            Write-Warning "ハッシュ計算に失敗したためスキップ: $($file.FullName)"
            $errors++
            continue
        }

        $yearMonth = Get-PhotoYearMonth -FullPath $file.FullName -LastWriteTime $file.LastWriteTime -PreferParentFolderName:$source.PreferParentFolderName
        $destDir = Join-Path $DestinationRoot $yearMonth

        if (-not (Test-Path $destDir)) {
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        }

        $destPath = Get-UniqueDestinationPath -DestinationDir $destDir -FileName $file.Name -SourceHash $hash

        if ($null -eq $destPath) {
            $skipped++
            continue
        }

        try {
            Copy-Item -Path $file.FullName -Destination $destPath -ErrorAction Stop
            $copied++
        } catch {
            Write-Warning "コピーに失敗しました: $($file.FullName) - $($_.Exception.Message)"
            $errors++
        }
    }
}

Write-Host "完了: コピー $copied 件、スキップ(同一内容) $skipped 件、エラー $errors 件"
