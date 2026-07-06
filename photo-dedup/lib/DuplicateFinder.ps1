function Find-DuplicateFileGroups {
    param(
        [Parameter(Mandatory)]
        [object[]]$Files
    )

    $candidates = $Files | Where-Object { $_.Length -gt 0 }
    $bySize = $candidates | Group-Object Length | Where-Object { $_.Count -gt 1 }

    $hashed = foreach ($sizeGroup in $bySize) {
        foreach ($file in $sizeGroup.Group) {
            try {
                $hash = (Get-FileHash -Path $file.FullPath -Algorithm SHA256 -ErrorAction Stop).Hash
            } catch {
                Write-Warning "ハッシュ計算に失敗したためスキップ: $($file.FullPath)"
                continue
            }
            [PSCustomObject]@{
                Hash          = $hash
                Source        = $file.Source
                FullPath      = $file.FullPath
                SizeMB        = [math]::Round($file.Length / 1MB, 2)
                LastWriteTime = $file.LastWriteTime
            }
        }
    }

    $byHash = $hashed | Group-Object Hash | Where-Object { $_.Count -gt 1 } | Sort-Object Name

    $groupId = 0
    $result = foreach ($hashGroup in $byHash) {
        $groupId++
        foreach ($item in $hashGroup.Group) {
            [PSCustomObject]@{
                GroupId       = $groupId
                Hash          = $item.Hash.Substring(0, 16)
                Source        = $item.Source
                FullPath      = $item.FullPath
                SizeMB        = $item.SizeMB
                LastWriteTime = $item.LastWriteTime
            }
        }
    }

    return ,@($result)
}
