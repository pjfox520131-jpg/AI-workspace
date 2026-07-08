# Outlook【災害速報】メール添付ファイル自動保存 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Outlookの3アカウント(受信トレイ)に届く件名「【災害速報】」メールの添付ファイルを、共有フォルダ`M:\...\05-07_他社災害事例\<年>\`へ自動保存する。過去分の一括保存と、PCログオン時の自動継続保存を同じPowerShellスクリプトで実現する。

**Architecture:** Outlook COM (`Outlook.Application`) を1本のPowerShellスクリプトから操作し、対象3ストアの受信トレイをSQLフィルタで検索、添付ファイルを年別フォルダへコピーする。保存先に同名ファイルがあればスキップすることで状態管理なしに冪等性を担保する。今回の手動実行(過去分一括保存)と、Windowsタスクスケジューラ経由のログオン時自動実行の両方でこのスクリプトをそのまま使う。

**Tech Stack:** Windows PowerShell 5.1, Outlook COM automation (`Outlook.Application` / `Namespace("MAPI")`), Windows タスクスケジューラ (`schtasks`)

## Global Constraints

- 対象メール: 件名に「【災害速報】」を含む(受信トレイのみ、括弧なしの類似件名は対象外)
- 対象ストア: `hideki.takeuchi@nikkaiplant.com` / `nikkait@viola.ocn.ne.jp - outlook` / `info`(2026-07-08 実行時に判明した実際の表示名に修正済み)
- 保存先: `M:\全社共有\file\05_安全衛生推進室_フォルダ整理及び管理者_takeuchi_arimune\05-07_他社災害事例\<受信年(西暦4桁)>\`(フラット格納)
- 重複ファイル名は上書きせずスキップする
- 状態管理(処理済みフラグ等)は持たない
- 通知は出さず、テキストログのみに記録する
- スクリプト本体は `scripts/outlook-disaster-report/save-attachments.ps1` に置きgit管理する
- 参照設計書: `docs/superpowers/specs/2026-07-08-outlook-disaster-report-attachment-save-design.md`

---

### Task 1: 添付保存スクリプトを作成する

**Files:**
- Create: `scripts/outlook-disaster-report/save-attachments.ps1`

**Interfaces:**
- Produces: スクリプト実行時に `scripts/outlook-disaster-report/log.txt` へ追記でログを出力する。スクリプトは引数なしで実行可能。

- [ ] **Step 1: スクリプトファイルを作成する**

`scripts/outlook-disaster-report/save-attachments.ps1` を以下の内容で作成する。

```powershell
$ErrorActionPreference = "Stop"

$TargetStores = @(
    "hideki.takeuchi@nikkaiplant.com",
    "nikkait@viola.ocn.ne.jp - outlook",
    "info"
)
$SubjectKeyword = "【災害速報】"
$DestinationBase = "M:\全社共有\file\05_安全衛生推進室_フォルダ整理及び管理者_takeuchi_arimune\05-07_他社災害事例"
$LogPath = Join-Path $PSScriptRoot "log.txt"
$PR_ATTACH_HIDDEN = "http://schemas.microsoft.com/mapi/proptag/0x7FFE000B"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timestamp $Message" | Out-File -FilePath $LogPath -Append -Encoding UTF8
}

function Test-IsHiddenAttachment {
    param($Attachment)
    try {
        return [bool]$Attachment.PropertyAccessor.GetProperty($PR_ATTACH_HIDDEN)
    } catch {
        return $false
    }
}

function Get-InboxItems {
    param($Store, [string]$SubjectKeyword)
    $root = $Store.GetRootFolder()
    foreach ($f in $root.Folders) {
        if ($f.Name -match "受信トレイ|Inbox") {
            $filter = "@SQL=" + '"urn:schemas:httpmail:subject" LIKE ' + "'%$SubjectKeyword%'"
            return $f.Items.Restrict($filter)
        }
    }
    return $null
}

$savedCount = 0
$skippedCount = 0
$errorCount = 0

try {
    $ol = New-Object -ComObject Outlook.Application
    $ns = $ol.GetNamespace("MAPI")
    Write-Log "Outlook COM接続成功"
} catch {
    Write-Log "エラー: Outlook COM接続失敗 - $($_.Exception.Message)"
    exit 1
}

if (-not (Test-Path $DestinationBase)) {
    Write-Log "エラー: 保存先ドライブに接続できません ($DestinationBase)"
    exit 1
}

foreach ($storeName in $TargetStores) {
    $store = $ns.Stores | Where-Object { $_.DisplayName -eq $storeName }
    if (-not $store) {
        Write-Log "エラー: ストアが見つかりません ($storeName)"
        $errorCount++
        continue
    }

    $items = Get-InboxItems -Store $store -SubjectKeyword $SubjectKeyword
    if (-not $items) {
        Write-Log "エラー: 受信トレイが見つかりません ($storeName)"
        $errorCount++
        continue
    }

    foreach ($item in $items) {
        try {
            $year = $item.ReceivedTime.Year
            $yearFolder = Join-Path $DestinationBase "$year"
            if (-not (Test-Path $yearFolder)) {
                New-Item -ItemType Directory -Path $yearFolder | Out-Null
            }
            foreach ($att in $item.Attachments) {
                if (Test-IsHiddenAttachment -Attachment $att) {
                    continue
                }
                $destPath = Join-Path $yearFolder $att.FileName
                if (Test-Path $destPath) {
                    $skippedCount++
                } else {
                    $att.SaveAsFile($destPath)
                    $savedCount++
                    Write-Log "保存: $destPath"
                }
            }
        } catch {
            Write-Log "エラー: メール処理失敗 (Subject=$($item.Subject)) - $($_.Exception.Message)"
            $errorCount++
        }
    }
}

Write-Log "完了: 保存=$savedCount 件, スキップ=$skippedCount 件, エラー=$errorCount 件"
```

- [ ] **Step 2: 構文エラーがないことを確認する**

Run:
```
powershell -NoProfile -Command "$errors = $null; [void][System.Management.Automation.Language.Parser]::ParseFile('scripts/outlook-disaster-report/save-attachments.ps1', [ref]$null, [ref]$errors); if ($errors.Count -eq 0) { 'OK' } else { $errors }"
```
Expected: `OK`(この時点ではOutlookにもM:ドライブにもアクセスしない、純粋な構文チェック)

- [ ] **Step 3: コミットする**

```bash
git add scripts/outlook-disaster-report/save-attachments.ps1
git commit -m "feat: Outlook【災害速報】メール添付ファイル保存スクリプトを追加"
```

---

### Task 2: 過去分を一括保存する(初回本番実行)

**Files:**
- (実行のみ、ファイル変更なし。`scripts/outlook-disaster-report/log.txt` が新規生成される)

**Interfaces:**
- Consumes: Task 1で作成した `save-attachments.ps1`

- [ ] **Step 1: スクリプトを実行する**

Run:
```
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\outlook-disaster-report\save-attachments.ps1"
```
Expected: エラーなく終了する(数分かかる可能性がある。Outlookが未起動なら自動的に起動する)

- [ ] **Step 2: ログ内容を確認する**

Run:
```
powershell -NoProfile -Command "Get-Content scripts\outlook-disaster-report\log.txt -Tail 20"
```
Expected: 最終行が `完了: 保存=N 件, スキップ=0 件, エラー=0 件` の形式で、`N` が概ね65件前後(受信トレイの該当メール数と添付本数に依存。エラーが0件であること)

- [ ] **Step 3: 保存先フォルダの中身を確認する**

Run:
```
powershell -NoProfile -Command "Get-ChildItem 'M:\全社共有\file\05_安全衛生推進室_フォルダ整理及び管理者_takeuchi_arimune\05-07_他社災害事例' -Directory | Sort-Object Name"
```
Expected: `2022`, `2023`, `2025`, `2026` など、実際にメールが存在する年のフォルダが作成されており、各フォルダの中に日付・会社名を含むPDF等のファイルが入っている

- [ ] **Step 4: `.gitignore`にログファイルを追加する**

`scripts/outlook-disaster-report/log.txt` は実行のたびに増え続けるローカルログであり、git管理対象にしない。リポジトリ直下の`.gitignore`に以下を追記する。

```
scripts/outlook-disaster-report/log.txt
```

- [ ] **Step 5: コミットする**

```bash
git add .gitignore
git commit -m "chore: Outlook添付保存スクリプトのログファイルをgitignoreに追加"
```

---

### Task 3: 再実行して冪等性を確認する

**Files:**
- (実行のみ、ファイル変更なし)

**Interfaces:**
- Consumes: Task 1の`save-attachments.ps1`、Task 2で保存済みのファイル群

- [ ] **Step 1: スクリプトをもう一度実行する**

Run:
```
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\outlook-disaster-report\save-attachments.ps1"
```
Expected: エラーなく終了する

- [ ] **Step 2: 今回は新規保存が0件であることを確認する**

Run:
```
powershell -NoProfile -Command "Get-Content scripts\outlook-disaster-report\log.txt -Tail 5"
```
Expected: 最終行が `完了: 保存=0 件, スキップ=N 件, エラー=0 件` の形式で、`スキップ`の件数がTask 2で保存した合計件数と一致する(=同じファイルを再保存していない)

---

### Task 4: Windowsタスクスケジューラへログオン時実行として登録する

**Files:**
- (システム設定のみ、リポジトリ内のファイル変更なし)

**Interfaces:**
- Consumes: Task 1の`save-attachments.ps1`の絶対パス

- [ ] **Step 1: タスクを登録する**

Run:
```
schtasks /create /tn "OutlookDisasterReportSave" /tr "powershell.exe -NoProfile -ExecutionPolicy Bypass -File \"G:\マイドライブ\AIworkspace\scripts\outlook-disaster-report\save-attachments.ps1\"" /sc onlogon /delay 0005:00 /rl limited
```
Expected: `成功: 予約タスク "OutlookDisasterReportSave" は正しく作成されました。`
(`/sc onlogon`はログオンユーザーのセッション内でのみ動作するトリガーのため、追加のログオン要否設定は不要。`/delay 0005:00`でログオンから5分待ってOutlookの起動猶予を作る)

- [ ] **Step 2: 登録内容を確認する**

Run:
```
schtasks /query /tn "OutlookDisasterReportSave" /v /fo list
```
Expected: `トリガー`が`ログオン時`、`遅延時間`が`0005:00`相当になっていること、`実行するタスク`にTask 1のスクリプトパスが含まれていること

- [ ] **Step 3: 手動でタスクを起動して動作確認する**

Run:
```
schtasks /run /tn "OutlookDisasterReportSave"
```
数秒〜数分待ってから:
```
powershell -NoProfile -Command "Get-Content scripts\outlook-disaster-report\log.txt -Tail 5"
```
Expected: 新しい実行時刻のログ行が追記されている(`完了: 保存=0 件, ...`であれば正常。この時点で新規メールがなければ0件保存が正しい結果)

---

### Task 5: MACHINES.mdに記録してコミットする

**Files:**
- Modify: `.claude/MACHINES.md`(DESKTOP-540LT6T セクション)

**Interfaces:**
- (なし。ドキュメント更新のみ)

- [ ] **Step 1: MACHINES.mdのDESKTOP-540LT6Tセクションに追記する**

`.claude/MACHINES.md`の`### DESKTOP-540LT6T（会社PC）`セクション末尾に、以下の見出しと内容を追加する(既存の`**パーミッション設定**`見出しの後ろに追加):

```markdown

**登録済みタスクスケジューラ(2026-07-08)**
- タスク名: `OutlookDisasterReportSave`
- 内容: `scripts/outlook-disaster-report/save-attachments.ps1` をログオン時(5分遅延)に自動実行し、Outlookの【災害速報】メール添付を`M:\全社共有\file\05_安全衛生推進室_フォルダ整理及び管理者_takeuchi_arimune\05-07_他社災害事例\<年>\`へ保存する。設計は`docs/superpowers/specs/2026-07-08-outlook-disaster-report-attachment-save-design.md`を参照。
- このタスクはこのPC固有のローカル設定であり、他PCには登録されていない。
```

- [ ] **Step 2: 更新後の`最終更新`日付を確認する**

`### DESKTOP-540LT6T（会社PC）`セクション内の`- 最終更新: 2026-07-08`が現在の作業日と一致していることを確認する(既に2026-07-08であれば変更不要)

- [ ] **Step 3: コミットする**

```bash
git add .claude/MACHINES.md
git commit -m "docs: OutlookDisasterReportSaveタスクスケジューラ登録をMACHINES.mdに記録"
```
