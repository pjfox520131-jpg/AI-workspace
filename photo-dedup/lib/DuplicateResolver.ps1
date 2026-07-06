function Select-FilesToDelete {
    param(
        [Parameter(Mandatory)]
        [object[]]$DuplicateGroups
    )

    $result = foreach ($group in ($DuplicateGroups | Group-Object GroupId)) {
        $sorted = $group.Group | Sort-Object { [System.IO.Path]::GetFileName($_.FullPath).Length }, FullPath
        $sorted | Select-Object -Skip 1
    }

    return ,@($result)
}

function Remove-DuplicateFiles {
    param(
        [Parameter(Mandatory)]
        [object[]]$FilesToDelete
    )

    $removed = 0
    foreach ($file in $FilesToDelete) {
        try {
            Remove-Item -Path $file.FullPath -Force -ErrorAction Stop
            Write-Host "削除しました: $($file.FullPath)"
            $removed++
        } catch {
            Write-Warning "削除に失敗しました: $($file.FullPath) - $($_.Exception.Message)"
        }
    }
    Write-Host "削除件数: $removed / $($FilesToDelete.Count)"
}
