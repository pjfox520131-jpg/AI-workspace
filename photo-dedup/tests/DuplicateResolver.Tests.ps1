$PSScriptRoot | Out-Null
. "$PSScriptRoot\..\lib\DuplicateResolver.ps1"

$testDir = Join-Path $env:TEMP "DuplicateResolverTests_$(Get-Random)"

Describe "Select-FilesToDelete" {
    BeforeEach {
        if (-not (Test-Path $testDir)) {
            New-Item -ItemType Directory -Path $testDir -Force | Out-Null
        }
    }

    AfterEach {
        Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "各グループでファイル名が最も短いものを残し、それ以外を削除対象にする" {
        $groups = @(
            [PSCustomObject]@{ GroupId = 1; FullPath = "C:\a\IMG_0001_2.JPG"; Hash = "H1" }
            [PSCustomObject]@{ GroupId = 1; FullPath = "C:\a\IMG_0001.JPG";   Hash = "H1" }
            [PSCustomObject]@{ GroupId = 2; FullPath = "C:\b\photo_3.jpg";    Hash = "H2" }
            [PSCustomObject]@{ GroupId = 2; FullPath = "C:\b\photo.jpg";      Hash = "H2" }
            [PSCustomObject]@{ GroupId = 2; FullPath = "C:\b\photo_2.jpg";    Hash = "H2" }
        )

        $result = Select-FilesToDelete -DuplicateGroups $groups

        @($result).Count | Should Be 3
        ($result.FullPath -contains "C:\a\IMG_0001.JPG") | Should Be $false
        ($result.FullPath -contains "C:\a\IMG_0001_2.JPG") | Should Be $true
        ($result.FullPath -contains "C:\b\photo.jpg") | Should Be $false
        ($result.FullPath -contains "C:\b\photo_2.jpg") | Should Be $true
        ($result.FullPath -contains "C:\b\photo_3.jpg") | Should Be $true
    }
}

Describe "Remove-DuplicateFiles" {
    BeforeEach {
        if (-not (Test-Path $testDir)) {
            New-Item -ItemType Directory -Path $testDir -Force | Out-Null
        }
    }

    AfterEach {
        Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "指定されたファイルを実際に削除する" {
        $file1 = Join-Path $testDir "delete_me_1.jpg"
        $file2 = Join-Path $testDir "delete_me_2.jpg"
        Set-Content -Path $file1 -Value "x" -NoNewline
        Set-Content -Path $file2 -Value "y" -NoNewline

        $toDelete = @(
            [PSCustomObject]@{ FullPath = $file1 }
            [PSCustomObject]@{ FullPath = $file2 }
        )

        Remove-DuplicateFiles -FilesToDelete $toDelete

        Test-Path $file1 | Should Be $false
        Test-Path $file2 | Should Be $false
    }

    It "存在しないファイルを渡されても警告を出して処理を継続する" {
        $missing = Join-Path $testDir "does_not_exist.jpg"
        $toDelete = @(
            [PSCustomObject]@{ FullPath = $missing }
        )

        { Remove-DuplicateFiles -FilesToDelete $toDelete } | Should Not Throw
    }
}