Describe "Get-PhotoYearMonth" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\PhotoConsolidator.ps1"
        $script:testRoot = Join-Path $env:TEMP "PhotoConsolidatorTests_$(Get-Random)"
        New-Item -ItemType Directory -Path $testRoot -Force | Out-Null
    }

    AfterAll {
        Remove-Item -Path $testRoot -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "PreferParentFolderName指定時、親フォルダ名がYYYY-MM形式ならそれを返す" {
        $path = Join-Path $testRoot "dc5-i_photos\Pictures\2015-03\IMG_0001.JPG"
        $result = Get-PhotoYearMonth -FullPath $path -LastWriteTime (Get-Date "2020-01-01") -PreferParentFolderName
        $result | Should Be "2015-03"
    }

    It "PreferParentFolderName指定時でも、親フォルダ名がYYYY-MM形式でなければLastWriteTimeを使う" {
        $path = Join-Path $testRoot "dc5-i_photos\Pictures\Camera Roll\IMG_0002.JPG"
        $result = Get-PhotoYearMonth -FullPath $path -LastWriteTime (Get-Date "2020-06-15") -PreferParentFolderName
        $result | Should Be "2020-06"
    }

    It "PreferParentFolderName未指定時は常にLastWriteTimeを使う" {
        $path = Join-Path $testRoot "100APPLE\IMG_0003.JPG"
        $result = Get-PhotoYearMonth -FullPath $path -LastWriteTime (Get-Date "2018-11-20")
        $result | Should Be "2018-11"
    }
}

Describe "Get-UniqueDestinationPath" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\PhotoConsolidator.ps1"
        $script:testRoot = Join-Path $env:TEMP "PhotoConsolidatorTests_$(Get-Random)"
        New-Item -ItemType Directory -Path $testRoot -Force | Out-Null
    }

    AfterAll {
        Remove-Item -Path $testRoot -Recurse -Force -ErrorAction SilentlyContinue
    }

    BeforeEach {
        $script:destDir = Join-Path $testRoot "dest_$(Get-Random)"
    }

    It "衝突がなければそのままのパスを返す" {
        $result = Get-UniqueDestinationPath -DestinationDir $destDir -FileName "photo.jpg" -SourceHash "ABC123"
        $result | Should Be (Join-Path $destDir "photo.jpg")
    }

    It "既存ファイルと同じ内容(ハッシュ一致)ならnullを返す" {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        $existingPath = Join-Path $destDir "photo.jpg"
        Set-Content -Path $existingPath -Value "SAME_CONTENT" -NoNewline
        $hash = (Get-FileHash -Path $existingPath -Algorithm SHA256).Hash

        $result = Get-UniqueDestinationPath -DestinationDir $destDir -FileName "photo.jpg" -SourceHash $hash
        $result | Should Be $null
    }

    It "既存ファイルと内容が異なれば連番サフィックス付きパスを返す" {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        $existingPath = Join-Path $destDir "photo.jpg"
        Set-Content -Path $existingPath -Value "EXISTING_CONTENT" -NoNewline

        $result = Get-UniqueDestinationPath -DestinationDir $destDir -FileName "photo.jpg" -SourceHash "DIFFERENT_HASH_VALUE"
        $result | Should Be (Join-Path $destDir "photo_2.jpg")
    }

    It "連番1つ目も衝突していればさらに次の連番を返す" {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        Set-Content -Path (Join-Path $destDir "photo.jpg") -Value "CONTENT_A" -NoNewline
        Set-Content -Path (Join-Path $destDir "photo_2.jpg") -Value "CONTENT_B" -NoNewline

        $result = Get-UniqueDestinationPath -DestinationDir $destDir -FileName "photo.jpg" -SourceHash "DIFFERENT_HASH_VALUE"
        $result | Should Be (Join-Path $destDir "photo_3.jpg")
    }
}