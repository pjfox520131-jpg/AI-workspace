param(
    [string]$OutputDir = $PSScriptRoot
)

. "$PSScriptRoot\lib\DuplicateFinder.ps1"
. "$PSScriptRoot\lib\ZipExtractor.ps1"

$dcimZipPath = "F:\バックアップ写真\DCIM.zip"
$dcimExtractDir = Join-Path $PSScriptRoot "_dcim_extracted"

Write-Host "DCIM.zip を展開しています..."
Expand-DcimArchive -ZipPath $dcimZipPath -DestinationDir $dcimExtractDir

$sources = @(
    @{ Name = "dc5-i_photos"; Path = "F:\backup\dc5-i_photos" }
    @{ Name = "DCIM.zip";      Path = $dcimExtractDir }
    @{ Name = "悠馬写真";       Path = "F:\Somari\悠馬写真" }
    @{ Name = "ケータイ写真";    Path = "F:\hideki\Pictures\ケータイ写真" }
)

Write-Host "対象ファイルを収集しています..."
$allFiles = foreach ($source in $sources) {
    if (-not (Test-Path -Path $source.Path)) {
        Write-Warning "収集元フォルダが見つかりません: $($source.Name) ($($source.Path))"
        continue
    }
    Get-ChildItem -Path $source.Path -Recurse -File -ErrorAction SilentlyContinue |
        ForEach-Object {
            [PSCustomObject]@{
                FullPath      = $_.FullName
                Length        = $_.Length
                Source        = $source.Name
                LastWriteTime = $_.LastWriteTime
            }
        }
}

Write-Host "$($allFiles.Count) 件のファイルを検出。重複を判定しています..."
$duplicates = Find-DuplicateFileGroups -Files $allFiles

$outputPath = Join-Path $OutputDir "duplicates_$(Get-Date -Format 'yyyyMMdd').csv"
$duplicates | Export-Csv -Path $outputPath -NoTypeInformation -Encoding UTF8

$groupCount = if ($duplicates) { ($duplicates | Select-Object -ExpandProperty GroupId -Unique).Count } else { 0 }
Write-Host "完了: $groupCount 件の重複グループを検出しました。出力先: $outputPath"
