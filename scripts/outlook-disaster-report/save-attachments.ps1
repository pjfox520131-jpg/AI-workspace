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
                if ($att.FileName -match '[\\/]|\.\.') {
                    Write-Log "エラー: 不正なファイル名のためスキップ (Subject=$($item.Subject), FileName=$($att.FileName))"
                    $errorCount++
                    continue
                }
                $destPath = Join-Path $yearFolder $att.FileName
                if (Test-Path $destPath) {
                    $skippedCount++
                    Write-Log "スキップ(既存): $destPath"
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
