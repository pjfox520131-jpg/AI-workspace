# 写真統合(フェーズ2・3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fドライブの4箇所(dc5-i_photos, DCIM.zip, 悠馬写真, ケータイ写真)にある写真・動画を`F:\Photos\`に年月別で統合コピーし(フェーズ2)、統合先での重複を検出して実際に削除する(フェーズ3)ツールを作る。

**Architecture:** 既存の`photo-dedup`プロジェクト(フェーズ1で作成済みの`Find-DuplicateFileGroups`, `Expand-DcimArchive`)に2つの新しいコアロジック(`PhotoConsolidator.ps1`: 年月判定とコピー先パス決定、`DuplicateResolver.ps1`: 削除対象ファイルの選定と実削除)を追加し、それぞれをPesterでTDD実装する。その後、コピー実行用メインスクリプト`Merge-PhotosToLibrary.ps1`と削除実行用メインスクリプト`Remove-DuplicatePhotos.ps1`を作り、実データに対して順に実行する。

**Tech Stack:** Windows PowerShell 5.1、Pester 3.4.0(`Should Be`構文)、既存の`photo-dedup/lib/DuplicateFinder.ps1`・`photo-dedup/lib/ZipExtractor.ps1`を再利用。

## Global Constraints

- 元の4箇所(`F:\backup\dc5-i_photos`, `F:\バックアップ写真\DCIM.zip`, `F:\Somari\悠馬写真`, `F:\hideki\Pictures\ケータイ写真`)は**一切変更・削除しない**。フェーズ2はコピーのみ。(spec: フェーズ2冒頭)
- フェーズ3の削除は`F:\Photos\`配下のみに限定する。(spec: フェーズ3「安全策」)
- 年月フォルダの判定: dc5-i_photos由来のファイルは既存の親フォルダ名がYYYY-MM形式ならそれを使う。それ以外(親フォルダ名がYYYY-MM形式でない、または他の3ソース)はファイルの`LastWriteTime`から`yyyy-MM`を算出する。(spec: フェーズ2「コピー元と年月判定」)
- コピー先は`F:\Photos\YYYY-MM\<元のファイル名>`。(spec: フェーズ2「コピー元と年月判定」)
- 同一年月フォルダ内で同名ファイルが衝突した場合: 中身のハッシュが異なれば`<ベース名>_2<拡張子>`のように連番サフィックスを付ける。中身のハッシュが同じならコピーをスキップする。(spec: フェーズ2「ファイル名衝突時の扱い」)
- 読み取り不可能なファイルはスキップしてコンソールに警告を出し、処理を継続する。(spec: フェーズ2「エラーハンドリング(フェーズ2)」)
- フェーズ3の重複判定はフェーズ1と同じ`Find-DuplicateFileGroups`(SHA256完全一致)をそのまま使う。(spec: フェーズ3冒頭)
- 重複グループ内で「残すファイル」は、ファイル名(拡張子込み)が最も短いものとする。(spec: フェーズ3「残すファイルの選び方」)
- 削除前に削除対象ファイル一覧をログ出力してから実削除に入り、削除件数を報告する。(spec: フェーズ3「安全策」)

---

## File Structure

```
photo-dedup/
  lib/
    DuplicateFinder.ps1          # 既存(フェーズ1)
    ZipExtractor.ps1              # 既存(フェーズ1)
    PhotoConsolidator.ps1         # 新規(Task 1): 年月判定・コピー先パス決定
    DuplicateResolver.ps1         # 新規(Task 2): 削除対象選定・実削除
  tests/
    DuplicateFinder.Tests.ps1     # 既存
    ZipExtractor.Tests.ps1        # 既存
    PhotoConsolidator.Tests.ps1   # 新規(Task 1)
    DuplicateResolver.Tests.ps1   # 新規(Task 2)
  Find-DuplicatePhotos.ps1        # 既存(フェーズ1)
  Merge-PhotosToLibrary.ps1       # 新規(Task 3): フェーズ2メインスクリプト
  Remove-DuplicatePhotos.ps1      # 新規(Task 4): フェーズ3メインスクリプト
```

---

### Task 1: PhotoConsolidator(年月判定・コピー先パス決定)をTDDで実装

**Files:**
- Create: `d:\AI\workspace\photo-dedup\lib\PhotoConsolidator.ps1`
- Test: `d:\AI\workspace\photo-dedup\tests\PhotoConsolidator.Tests.ps1`

**Interfaces:**
- Consumes: なし(標準の`Get-FileHash`, `Test-Path`, `Join-Path`のみ使用)
- Produces:
  - `Get-PhotoYearMonth -FullPath <string> -LastWriteTime <datetime> [-PreferParentFolderName]` — 戻り値: `yyyy-MM`形式の文字列。
  - `Get-UniqueDestinationPath -DestinationDir <string> -FileName <string> -SourceHash <string>` — 戻り値: 使用可能なコピー先フルパス(string)。同一内容の既存ファイルがある場合は`$null`。

- [ ] **Step 1: テストを書く**

`d:\AI\workspace\photo-dedup\tests\PhotoConsolidator.Tests.ps1` を作成:

```powershell
BeforeAll {
    . "$PSScriptRoot\..\lib\PhotoConsolidator.ps1"

    $script:testRoot = Join-Path $env:TEMP "PhotoConsolidatorTests_$(Get-Random)"
    New-Item -ItemType Directory -Path $testRoot -Force | Out-Null
}

AfterAll {
    Remove-Item -Path $testRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Describe "Get-PhotoYearMonth" {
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
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\PhotoConsolidator.Tests.ps1"`

Expected: `PhotoConsolidator.ps1`が存在せずFAIL。

- [ ] **Step 3: 実装を書く**

`d:\AI\workspace\photo-dedup\lib\PhotoConsolidator.ps1` を作成(UTF-8 BOM付きで保存すること — フェーズ1で日本語メッセージのエンコーディング事故が発生しているため):

```powershell
function Get-PhotoYearMonth {
    param(
        [Parameter(Mandatory)]
        [string]$FullPath,
        [Parameter(Mandatory)]
        [datetime]$LastWriteTime,
        [switch]$PreferParentFolderName
    )

    if ($PreferParentFolderName) {
        $parentFolderName = Split-Path (Split-Path $FullPath -Parent) -Leaf
        if ($parentFolderName -match '^\d{4}-\d{2}$') {
            return $parentFolderName
        }
    }

    return $LastWriteTime.ToString('yyyy-MM')
}

function Get-UniqueDestinationPath {
    param(
        [Parameter(Mandatory)]
        [string]$DestinationDir,
        [Parameter(Mandatory)]
        [string]$FileName,
        [Parameter(Mandatory)]
        [string]$SourceHash
    )

    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $ext = [System.IO.Path]::GetExtension($FileName)
    $candidateName = $FileName
    $counter = 1

    while ($true) {
        $candidatePath = Join-Path $DestinationDir $candidateName
        if (-not (Test-Path $candidatePath)) {
            return $candidatePath
        }
        $existingHash = (Get-FileHash -Path $candidatePath -Algorithm SHA256).Hash
        if ($existingHash -eq $SourceHash) {
            return $null
        }
        $counter++
        $candidateName = "${baseName}_${counter}${ext}"
    }
}
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\PhotoConsolidator.Tests.ps1"`

Expected: 7件すべて `Passed`(Failed 0)。

- [ ] **Step 5: コミット**

```bash
git add photo-dedup/lib/PhotoConsolidator.ps1 photo-dedup/tests/PhotoConsolidator.Tests.ps1
git commit -m "feat: 写真統合先の年月判定・コピー先パス決定ロジックを実装"
```

---

### Task 2: DuplicateResolver(削除対象選定・実削除)をTDDで実装

**Files:**
- Create: `d:\AI\workspace\photo-dedup\lib\DuplicateResolver.ps1`
- Test: `d:\AI\workspace\photo-dedup\tests\DuplicateResolver.Tests.ps1`

**Interfaces:**
- Consumes: `Find-DuplicateFileGroups`の出力形式(各要素が`GroupId`, `Hash`, `Source`, `FullPath`, `SizeMB`, `LastWriteTime`を持つオブジェクト配列) — Task 1(既存フェーズ1実装)で定義済み。
- Produces:
  - `Select-FilesToDelete -DuplicateGroups <object[]>` — 戻り値: 各グループから「残すファイル以外」を集めたオブジェクト配列(各要素は入力と同じプロパティを持つ)。
  - `Remove-DuplicateFiles -FilesToDelete <object[]>` — 戻り値なし。実際に`Remove-Item`でファイルを削除し、成功件数をコンソールに出力する。

- [ ] **Step 1: テストを書く**

`d:\AI\workspace\photo-dedup\tests\DuplicateResolver.Tests.ps1` を作成:

```powershell
BeforeAll {
    . "$PSScriptRoot\..\lib\DuplicateResolver.ps1"

    $script:testDir = Join-Path $env:TEMP "DuplicateResolverTests_$(Get-Random)"
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
}

AfterAll {
    Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
}

Describe "Select-FilesToDelete" {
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
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\DuplicateResolver.Tests.ps1"`

Expected: `DuplicateResolver.ps1`が存在せずFAIL。

- [ ] **Step 3: 実装を書く**

`d:\AI\workspace\photo-dedup\lib\DuplicateResolver.ps1` を作成(UTF-8 BOM付きで保存すること):

```powershell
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
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `Invoke-Pester -Path "d:\AI\workspace\photo-dedup\tests\DuplicateResolver.Tests.ps1"`

Expected: 3件すべて `Passed`。

- [ ] **Step 5: コミット**

```bash
git add photo-dedup/lib/DuplicateResolver.ps1 photo-dedup/tests/DuplicateResolver.Tests.ps1
git commit -m "feat: 重複削除対象の選定・実削除ロジックを実装"
```

---

### Task 3: Merge-PhotosToLibrary.ps1(フェーズ2メインスクリプト)の実装と実行

**Files:**
- Create: `d:\AI\workspace\photo-dedup\Merge-PhotosToLibrary.ps1`

**Interfaces:**
- Consumes: `Expand-DcimArchive`(既存), `Get-PhotoYearMonth`・`Get-UniqueDestinationPath`(Task 1)
- Produces: `F:\Photos\YYYY-MM\...` 配下にコピーされたファイル群(実行成果物、gitignore対象外の外部ドライブなのでgit管理外)

- [ ] **Step 1: メインスクリプトを書く**

`d:\AI\workspace\photo-dedup\Merge-PhotosToLibrary.ps1` を作成(UTF-8 BOM付きで保存すること):

```powershell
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

    $files = Get-ChildItem -Path $source.Path -Recurse -File -ErrorAction SilentlyContinue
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
```

- [ ] **Step 2: 実データに対して実行する**

Run: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "d:\AI\workspace\photo-dedup\Merge-PhotosToLibrary.ps1"`

Expected: コンソールに`DCIM.zip を展開しています...` → 各ソースごとの処理件数 → `完了: コピー N 件、スキップ M 件、エラー E 件` が出力され、エラーなく終了する。対象は約6,700ファイル・66GB程度のため、数分〜十数分かかる見込み。

- [ ] **Step 3: コピー結果を確認する**

PowerShellで実行:
```powershell
Get-ChildItem -Path "F:\Photos" -Directory | Select-Object Name | Sort-Object Name
(Get-ChildItem -Path "F:\Photos" -Recurse -File).Count
```

Expected: `F:\Photos`配下に`YYYY-MM`形式のフォルダが複数作成されており、合計ファイル数が「コピー件数 + スキップ件数」と概ね一致する(スキップされたファイルは元々コピー不要だったもの)。

- [ ] **Step 4: コミット**

```bash
git add photo-dedup/Merge-PhotosToLibrary.ps1
git commit -m "feat: 写真統合コピー(フェーズ2)メインスクリプトを実装"
```

---

### Task 4: Remove-DuplicatePhotos.ps1(フェーズ3メインスクリプト)の実装と実行

**Files:**
- Create: `d:\AI\workspace\photo-dedup\Remove-DuplicatePhotos.ps1`

**Interfaces:**
- Consumes: `Find-DuplicateFileGroups`(既存フェーズ1), `Select-FilesToDelete`・`Remove-DuplicateFiles`(Task 2)
- Produces: `F:\Photos\`配下から重複ファイルが実際に削除された状態

- [ ] **Step 1: メインスクリプトを書く**

`d:\AI\workspace\photo-dedup\Remove-DuplicatePhotos.ps1` を作成(UTF-8 BOM付きで保存すること):

```powershell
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
$files = Get-ChildItem -Path $TargetRoot -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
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
```

- [ ] **Step 2: 実データに対して実行する**

Run: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "d:\AI\workspace\photo-dedup\Remove-DuplicatePhotos.ps1" *> "d:\AI\workspace\photo-dedup\_remove_output.log"`

Expected: ログに`対象ファイルを収集しています...` → 検出件数 → `N 件の重複グループを検出しました。削除対象を選定しています...` → 削除予定ファイルの一覧 → `削除しました: ...`(件数分) → `削除件数: X / X` が記録され、エラーなく終了する。

- [ ] **Step 3: 削除結果を確認する**

PowerShellで実行:
```powershell
(Get-ChildItem -Path "F:\Photos" -Recurse -File).Count
```

Expected: Task 3のStep 3で確認した合計ファイル数から、削除件数を引いた数と一致する。念のため、`F:\Photos`配下に対して`Find-DuplicateFileGroups`相当のロジックをもう一度かけて重複が0件になっていることを確認してもよい(必須ではない)。

- [ ] **Step 4: コミット**

```bash
git add photo-dedup/Remove-DuplicatePhotos.ps1
git commit -m "feat: 統合先での重複削除(フェーズ3)メインスクリプトを実装"
```

---

## Self-Review

**Spec coverage:**
- フェーズ2の年月判定(dc5-i_photos優先、他はLastWriteTime) → Task 1の`Get-PhotoYearMonth`。
- フェーズ2のコピー先パス(`F:\Photos\YYYY-MM\`) → Task 3のメインスクリプトで`Join-Path $DestinationRoot $yearMonth`として実装。
- ファイル名衝突時の連番サフィックス・同一内容スキップ → Task 1の`Get-UniqueDestinationPath`。
- フェーズ2のエラーハンドリング(読み取り不可スキップ+警告) → Task 3のtry/catch。
- フェーズ3の重複判定(既存ロジック再利用) → Task 4で`Find-DuplicateFileGroups`をそのまま呼び出し。
- 残すファイルの選定(ファイル名が短い方) → Task 2の`Select-FilesToDelete`。
- 削除前のログ出力・削除件数報告 → Task 4のメインスクリプトと`Remove-DuplicateFiles`。
- 元4箇所への不干渉・削除は`F:\Photos\`のみ → Task 3はコピーのみ、Task 4は`$TargetRoot`(デフォルト`F:\Photos`)配下のみを操作。

**Placeholder scan:** なし。全ステップに実行可能なコードとコマンドを記載。

**Type consistency:** `Get-PhotoYearMonth`・`Get-UniqueDestinationPath`(Task 1)のパラメータ名・戻り値は、Task 3のメインスクリプトでの呼び出し方と一致している。`Select-FilesToDelete`・`Remove-DuplicateFiles`(Task 2)のインターフェースも、Task 4での呼び出しと一致している(`Find-DuplicateFileGroups`の出力オブジェクトのプロパティ名`FullPath`, `GroupId`をそのまま受け渡す設計)。
