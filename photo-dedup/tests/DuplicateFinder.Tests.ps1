Describe "Find-DuplicateFileGroups" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\DuplicateFinder.ps1"

        $script:testDir = Join-Path $env:TEMP "DuplicateFinderTests_$(Get-Random)"
        New-Item -ItemType Directory -Path $testDir -Force | Out-Null

        # Same content files
        Set-Content -Path (Join-Path $testDir "photoA_source1.jpg") -Value "SAME_CONTENT" -NoNewline
        Set-Content -Path (Join-Path $testDir "photoA_source2.jpg") -Value "SAME_CONTENT" -NoNewline

        # Different content file
        Set-Content -Path (Join-Path $testDir "photoB_unique.jpg") -Value "DIFFERENT_CONTENT" -NoNewline

        # Empty file
        New-Item -ItemType File -Path (Join-Path $testDir "empty.jpg") -Force | Out-Null

        function New-TestFileEntry {
            param([string]$Name, [string]$Source)
            $fullPath = Join-Path $testDir $Name
            $item = Get-Item $fullPath
            [PSCustomObject]@{
                FullPath      = $item.FullName
                Length        = $item.Length
                Source        = $Source
                LastWriteTime = $item.LastWriteTime
            }
        }

        $script:testFiles = @(
            New-TestFileEntry -Name "photoA_source1.jpg" -Source "SourceOne"
            New-TestFileEntry -Name "photoA_source2.jpg" -Source "SourceTwo"
            New-TestFileEntry -Name "photoB_unique.jpg" -Source "SourceOne"
            New-TestFileEntry -Name "empty.jpg" -Source "SourceOne"
        )
    }

    AfterAll {
        Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "Groups duplicate files with same GroupId" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        $group = $result | Where-Object { $_.FullPath -like "*photoA_source1.jpg" }
        $group.GroupId | Should Not BeNullOrEmpty
        $matching = $result | Where-Object { $_.GroupId -eq $group.GroupId }
        $matching.Count | Should Be 2
        @($matching | Where-Object { $_.FullPath -like "*photoA_source2.jpg" }).Count | Should Be 1
    }

    It "Excludes single unique files from result" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        @($result | Where-Object { $_.FullPath -like "*photoB_unique.jpg" }).Count | Should Be 0
    }

    It "Excludes empty files from result" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        @($result | Where-Object { $_.FullPath -like "*empty.jpg" }).Count | Should Be 0
    }

    It "Output objects have expected properties" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        $first = $result | Select-Object -First 1
        ($first.PSObject.Properties.Name -contains "GroupId") | Should Be $true
        ($first.PSObject.Properties.Name -contains "Hash") | Should Be $true
        ($first.PSObject.Properties.Name -contains "Source") | Should Be $true
        ($first.PSObject.Properties.Name -contains "SizeMB") | Should Be $true
        $first.Hash.Length | Should Be 16
    }
}
