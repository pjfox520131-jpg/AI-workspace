param(
    [string]$TargetRoot = "F:\Photos"
)

. "$PSScriptRoot\lib\DuplicateFinder.ps1"
. "$PSScriptRoot\lib\DuplicateResolver.ps1"

if (-not (Test-Path $TargetRoot)) {
    Write-Warning "対象フォルダが見つかりません: $TargetRoot"
    exit
}

Write-Host "対象ファイルを収集しています..."
$rawFiles = Get-ChildItem -Path $TargetRoot -Recurse -File -ErrorAction SilentlyContinue -ErrorVariable enumErrors
if ($enumErrors) {
    foreach ($err in $enumErrors) {
        Write-Warning "列挙中にエラーが発生したためスキップ: $($err.TargetObject) - $($err.Exception.Message)"
    }
}

$files = $rawFiles | ForEach-Object {
    [PSCustomObject]@{
        FullPath      = $_.FullName
        Length        = $_.Length
        Source        = "Photos"
        LastWriteTime = $_.LastWriteTime
    }
}

Write-Host "$($files.Count) 件のファイルを検出。重複を判定しています..."
$duplicates = Find-DuplicateFileGroups -Files $files

if (-not $duplicates -or @($duplicates).Count -eq 0) {
    Write-Host "重複は見つかりませんでした。"
    exit
}

$groupCount = ($duplicates | Select-Object -ExpandProperty GroupId -Unique).Count
Write-Host "$groupCount 件の重複グループを検出しました。削除対象を選定しています..."

$toDelete = Select-FilesToDelete -DuplicateGroups $duplicates
Write-Host "削除対象: $(@($toDelete).Count) 件"
foreach ($f in $toDelete) {
    Write-Host "  削除予定: $($f.FullPath)"
}

Remove-DuplicateFiles -FilesToDelete $toDelete
