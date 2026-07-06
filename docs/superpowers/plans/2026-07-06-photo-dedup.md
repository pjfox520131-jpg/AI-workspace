# Fドライブ写真重複整理ツール Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fドライブ内4箇所(dc5-i_photos, DCIM.zip, 悠馬写真, ケータイ写真)に散らばった写真・動画から、内容が完全一致する重複ファイルを検出し、グループ化したCSVレポートを出力するPowerShellツールを作る。

**Architecture:** `photo-dedup/lib/` にコアロジック(重複検出、zip展開)を関数として切り出し、Pesterでユニットテストする。`photo-dedup/Find-DuplicatePhotos.ps1` がそれらをdot-sourceしてオーケストレーションし、Fドライブの実データに対して実行してCSVを出力する。

**Tech Stack:** Windows PowerShell 5.1、Pester 3.4.0(テストフレームワーク、インストール確認済み)、.NET `System.IO.Compression.ZipFile`(zip展開)、`Get-FileHash -Algorithm SHA256`(重複判定)。

## Global Constraints

- 重複判定は**ファイル内容の完全一致(SHA256ハッシュ一致)のみ**。類似画像・リサイズ画像は対象外。(spec: 重複判定基準)
- 削除処理は一切行わない。CSV出力までがこのツールの責務。(spec: 背景・目的)
- 対象は4箇所のみ: `F:\backup\dc5-i_photos`、`F:\バックアップ写真\DCIM.zip`、`F:\Somari\悠馬写真`、`F:\hideki\Pictures\ケータイ写真`。(spec: 対象範囲)
- 0バイトファイルは重複判定から除外する。(spec: エラーハンドリング)
- 読み取り不可能なファイルはスキップして警告を出す。処理は継続する。(spec: エラーハンドリング)
- DCIM.zipの展開先は `photo-dedup\_dcim_extracted\` に固定し、git管理対象外とする。(spec: アーキテクチャ)
- 出力CSVは `photo-dedup\duplicates_YYYYMMDD.csv`、列は `GroupId, Hash, Source, FullPath, SizeMB, LastWriteTime`。(spec: CSV列仕様)

---

## File Structure

```
photo-dedup/
  lib/
    DuplicateFinder.ps1      # Find-DuplicateFileGroups 関数
    ZipExtractor.ps1         # Expand-DcimArchive 関数
  tests/
    DuplicateFinder.Tests.ps1
    ZipExtractor.Tests.ps1
  Find-DuplicatePhotos.ps1   # メインスクリプト(オーケストレーション)
.gitignore                   # ワークスペース直下に新規作成
```

---

### Task 1: プロジェクト初期化と.gitignore設定

**Files:**
- Create: `d:\AI\workspace\photo-dedup\lib\` (空フォルダ)
- Create: `d:\AI\workspace\photo-dedup\tests\` (空フォルダ)
- Create: `d:\AI\workspace\.gitignore`

**Interfaces:**
- Consumes: なし
- Produces: フォルダ構造。以降のタスクはこの配下にファイルを作成する。

- [ ] **Step 1: フォルダを作成する**

PowerShellで実行:
```powershell
New-Item -ItemType Directory -Path "d:\AI\workspace\photo-dedup\lib" -Force
New-Item -ItemType Directory -Path "d:\AI\workspace\photo-dedup\tests" -Force
```

Expected: 2つのディレクトリが作成される(`PSIsContainer: True`の出力)。

- [ ] **Step 2: .gitignoreを作成する**

`d:\AI\workspace\.gitignore` を作成:
```
photo-dedup/_dcim_extracted/
photo-dedup/duplicates_*.csv
```

- [ ] **Step 3: コミット**

```bash
git add photo-dedup/.gitkeep .gitignore
git commit -m "chore: photo-dedupプロジェクトの雛形を作成"
```

> 注: `lib/`と`tests/`は空のままだとgitに追跡されないため、このタスク単独ではコミット対象がない場合がある。その場合は Task 2, 3 のファイル作成後にまとめてコミットしてよい。`.gitignore` だけ先にコミットする:

```bash
git add .gitignore
git commit -m "chore: photo-dedup用の.gitignoreを追加"
```

---

### Task 2: Find-DuplicateFileGroups 関数(コアロジック)をTDDで実装

**Files:**
- Create: `d:\AI\workspace\photo-dedup\lib\DuplicateFinder.ps1`
- Test: `d:\AI\workspace\photo-dedup\tests\DuplicateFinder.Tests.ps1`

**Interfaces:**
- Consumes: なし(標準の`Get-FileHash`, `Group-Object`のみ使用)
- Produces: `Find-DuplicateFileGroups -Files <object[]>` 関数。
  - 入力: 各要素が `FullPath`(string), `Length`(long), `Source`(string), `LastWriteTime`(datetime) プロパティを持つオブジェクトの配列。
  - 出力: 各要素が `GroupId`(int), `Hash`(string, 16文字), `Source`(string), `FullPath`(string), `SizeMB`(double), `LastWriteTime`(datetime) プロパティを持つオブジェクトの配列。重複が1件もなければ空配列。

- [ ] **Step 1: テストフォルダとサンプルファイルを用意するテストコードを書く**

`d:\AI\workspace\photo-dedup\tests\DuplicateFinder.Tests.ps1` を作成:

```powershell
BeforeAll {
    . "$PSScriptRoot\..\lib\DuplicateFinder.ps1"

    $script:testDir = Join-Path $env:TEMP "DuplicateFinderTests_$(Get-Random)"
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null

    # 内容が同じファイル2つ(別名・別ソース)
    Set-Content -Path (Join-Path $testDir "photoA_source1.jpg") -Value "SAME_CONTENT" -NoNewline
    Set-Content -Path (Join-Path $testDir "photoA_source2.jpg") -Value "SAME_CONTENT" -NoNewline

    # 内容が異なる単独ファイル
    Set-Content -Path (Join-Path $testDir "photoB_unique.jpg") -Value "DIFFERENT_CONTENT" -NoNewline

    # 0バイトファイル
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

Describe "Find-DuplicateFileGroups" {
    It "内容が同一の2ファイルを同じGroupIdでまとめる" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        $group = $result | Where-Object { $_.FullPath -like "*photoA_source1.jpg" }
        $group.GroupId | Should Not BeNullOrEmpty
        $matching = $result | Where-Object { $_.GroupId -eq $group.GroupId }
        $matching.Count | Should Be 2
        ($matching.FullPath -like "*photoA_source2.jpg") -contains $true | Should Be $true
    }

    It "内容が異なる単独ファイルは結果に含まれない" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        ($result.FullPath -like "*photoB_unique.jpg") -contains $true | Should Be $false
    }

    It "0バイトファイルは結果に含まれない" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        ($result.FullPath -like "*empty.jpg") -contains $true | Should Be $false
    }

    It "出力オブジェクトが期待するプロパティを持つ" {
        $result = Find-DuplicateFileGroups -Files $testFiles
        $first = $result | Select-Object -First 1
        $first.PSObject.Properties.Name | Should Contain "GroupId"
        $first.PSObject.Properties.Name | Should Contain "Hash"
        $first.PSObject.Properties.Name | Should Contain "Source"
        $first.PSObject.Properties.Name | Should Contain "SizeMB"
        $first.Hash.Length | Should Be 16
    }
}
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\DuplicateFinder.Tests.ps1"`

Expected: `DuplicateFinder.ps1`が存在しないためエラー、または`Find-DuplicateFileGroups`が見つからずFAIL。

- [ ] **Step 3: 最小実装を書く**

`d:\AI\workspace\photo-dedup\lib\DuplicateFinder.ps1` を作成:

```powershell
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
    foreach ($hashGroup in $byHash) {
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
}
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\DuplicateFinder.Tests.ps1"`

Expected: `Tests completed` で4件すべて `Passed`(Failed 0)。

- [ ] **Step 5: コミット**

```bash
git add photo-dedup/lib/DuplicateFinder.ps1 photo-dedup/tests/DuplicateFinder.Tests.ps1
git commit -m "feat: 重複ファイル検出のコアロジックを実装"
```

---

### Task 3: Expand-DcimArchive 関数(zip展開)をTDDで実装

**Files:**
- Create: `d:\AI\workspace\photo-dedup\lib\ZipExtractor.ps1`
- Test: `d:\AI\workspace\photo-dedup\tests\ZipExtractor.Tests.ps1`

**Interfaces:**
- Consumes: なし(`System.IO.Compression.ZipFile`のみ使用)
- Produces: `Expand-DcimArchive -ZipPath <string> -DestinationDir <string>` 関数。
  - `DestinationDir`が存在しないか空なら展開する。
  - `DestinationDir`に既にファイルが1件以上あれば何もせず戻る(再実行時の二重展開・上書きエラーを防ぐ)。

- [ ] **Step 1: テストを書く**

`d:\AI\workspace\photo-dedup\tests\ZipExtractor.Tests.ps1` を作成:

```powershell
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

Describe "Expand-DcimArchive" {
    It "展開先が存在しない場合、zipを展開してファイルを作る" {
        $dest = Join-Path $testRoot "extract1"
        Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest
        Test-Path (Join-Path $dest "sample.txt") | Should Be $true
    }

    It "既に展開済み(ファイルが存在する)場合は再展開せずエラーにならない" {
        $dest = Join-Path $testRoot "extract2"
        Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest
        { Expand-DcimArchive -ZipPath $zipPath -DestinationDir $dest } | Should Not Throw
        Test-Path (Join-Path $dest "sample.txt") | Should Be $true
    }
}
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\ZipExtractor.Tests.ps1"`

Expected: `ZipExtractor.ps1`が存在せずFAIL。

- [ ] **Step 3: 最小実装を書く**

`d:\AI\workspace\photo-dedup\lib\ZipExtractor.ps1` を作成:

```powershell
function Expand-DcimArchive {
    param(
        [Parameter(Mandatory)]
        [string]$ZipPath,
        [Parameter(Mandatory)]
        [string]$DestinationDir
    )

    $alreadyExtracted = (Test-Path $DestinationDir) -and
        ((Get-ChildItem -Path $DestinationDir -Recurse -File -ErrorAction SilentlyContinue).Count -gt 0)

    if ($alreadyExtracted) {
        Write-Host "既に展開済みのためスキップ: $DestinationDir"
        return
    }

    if (-not (Test-Path $DestinationDir)) {
        New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $DestinationDir)
}
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\ZipExtractor.Tests.ps1"`

Expected: 2件すべて `Passed`。

- [ ] **Step 5: コミット**

```bash
git add photo-dedup/lib/ZipExtractor.ps1 photo-dedup/tests/ZipExtractor.Tests.ps1
git commit -m "feat: DCIM.zip展開ロジックを実装"
```

---

### Task 4: メインスクリプトの実装と実データでの実行

**Files:**
- Create: `d:\AI\workspace\photo-dedup\Find-DuplicatePhotos.ps1`

**Interfaces:**
- Consumes: `Find-DuplicateFileGroups`(Task 2), `Expand-DcimArchive`(Task 3)
- Produces: `photo-dedup\duplicates_YYYYMMDD.csv`(実行成果物、gitignore対象)

- [ ] **Step 1: メインスクリプトを書く**

`d:\AI\workspace\photo-dedup\Find-DuplicatePhotos.ps1` を作成:

```powershell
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
```

- [ ] **Step 2: 実データに対して実行する**

Run: `& "d:\AI\workspace\photo-dedup\Find-DuplicatePhotos.ps1"`

Expected: コンソールに `DCIM.zip を展開しています...` → `対象ファイルを収集しています...` → `N 件のファイルを検出。重複を判定しています...` → `完了: M 件の重複グループを検出しました。出力先: ...` の順で出力され、エラーなく終了する。処理には数分かかる見込み(全体で約6,700ファイル・66GB程度、SHA256計算対象はサイズが一致するファイルのみ)。

- [ ] **Step 3: 出力CSVの内容を確認する**

PowerShellで実行:
```powershell
Import-Csv "d:\AI\workspace\photo-dedup\duplicates_$(Get-Date -Format 'yyyyMMdd').csv" | Select-Object -First 20 | Format-Table -AutoSize
Import-Csv "d:\AI\workspace\photo-dedup\duplicates_$(Get-Date -Format 'yyyyMMdd').csv" | Group-Object GroupId | Measure-Object | Select-Object -ExpandProperty Count
```

Expected: 各GroupIdに2件以上の行があり、`Source`列に4種類の出所ラベル(`dc5-i_photos`, `DCIM.zip`, `悠馬写真`, `ケータイ写真`)のいずれかが入っている。特に`dc5-i_photos`と`DCIM.zip`の間、および`ケータイ写真`との間で重複グループが見つかっていることを目視確認する(spec上、これらは同一人物の異なる時期のバックアップである可能性が高いため)。

- [ ] **Step 4: コミット**

```bash
git add photo-dedup/Find-DuplicatePhotos.ps1
git commit -m "feat: 重複写真検出メインスクリプトを実装"
```

---

## Self-Review

**Spec coverage:**
- 対象範囲4箇所 → Task 4のsourcesに反映済み。
- 重複判定基準(完全一致) → Task 2のSHA256ハッシュ比較。
- CSV列仕様 → Task 2の出力オブジェクトプロパティがそのままExport-Csvの列になる。
- DCIM.zip展開先とgitignore → Task 1(.gitignore)、Task 4(`_dcim_extracted`固定パス)。
- エラーハンドリング(読み取り不可スキップ、0バイト除外) → Task 2の実装に含む。
- 実行方法(手動実行、パラメータ化) → Task 4の`$OutputDir`パラメータ、対象パスの配列管理。

**Placeholder scan:** なし。全ステップに実行可能なコードとコマンドを記載。

**Type consistency:** `Find-DuplicateFileGroups`の出力プロパティ名(`GroupId`, `Hash`, `Source`, `FullPath`, `SizeMB`, `LastWriteTime`)はTask 2定義後、Task 4のCSV出力・確認コマンドまで一貫している。`Expand-DcimArchive`のパラメータ名(`ZipPath`, `DestinationDir`)もTask 3定義後、Task 4呼び出し箇所まで一致している。
