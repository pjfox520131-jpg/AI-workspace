Describe "Expand-DcimArchive" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\ZipExtractor.ps1"
        Add-Type -AssemblyName System.IO.Compression.FileSystem

        $script:testRoot = Join-Path $env:TEMP "ZipExtractorTests_$(Get-Random)"
        New-Item -ItemType Directory -Path $testRoot -Force | Out-Null

        $script:sourceDir = Join-Path $testRoot "source"
        New-Item -ItemType Directory -Path $sourceDir -Force | Out-Null
        Set-Content -Path (Join-Path $sourceDir "sample.txt") -Value "hello" -NoNewline

        $script:zipPath = Join-Path $testRoot "sample.zip"
        [System.IO.Compression.ZipFile]::CreateFromDirectory($sourceDir, $zipPath)
    }

    AfterAll {
        Remove-Item -Path $testRoot -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "Extract to non-existent directory" {
        $dest = Join-Path $testRoot "extract1"
        Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest
        Test-Path (Join-Path $dest "sample.txt") | Should Be $true
    }

    It "Skip re-extraction when already extracted" {
        $dest = Join-Path $testRoot "extract2"
        Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest
        { Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest } | Should Not Throw
        Test-Path (Join-Path $dest "sample.txt") | Should Be $true
    }
}
