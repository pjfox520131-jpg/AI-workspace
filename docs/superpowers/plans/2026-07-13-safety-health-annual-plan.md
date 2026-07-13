# 2026年安全衛生活動計画(工事課)改訂版シート追加 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 工事課の「2026年安全衛生活動計画・進捗管理表」ブックに、既存12項目を引き継ぎつつ安全衛生方針・不具合点レビューを反映した新規4項目を追加した`2026年度(改訂版)`シートを作成する。

**Architecture:** Windows COM経由でExcel本体を操作し、`2026年度`シートを複製→新規4項目分の行を挿入→内容を書き込む。Node.js(xlsxパッケージ、読み取り専用)で処理前後の内容を比較し、既存シートが無傷であることと新シートの内容を検証する。まずバックアップの複製ファイルに対して一連の処理をリハーサルしてから、本番ファイルに適用する。

**Tech Stack:** PowerShell (`New-Object -ComObject Excel.Application`)、Node.js + `xlsx`パッケージ(検証専用、`C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread`に導入済み)

## Global Constraints

- 対象ファイル: `C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx`
- 既存4シート(`2026年度`・`ブランク`・`記入例(現業部門)`・`記入例 (間接部門)`)の内容は一切変更しない
- 新シート名は`2026年度(改訂版)`、配置はブック末尾
- 作業中は対象ファイルをExcelで開かない(COM自動化と競合するため)
- 数値目標(KPI)はすべて仮置きの草案であり、最終的に御社側で確認・調整する前提であることをユーザーに申し送る
- スクリプトは`C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad`配下に保存する

---

### Task 1: バックアップとリハーサル用コピーの作成

**Files:**
- Create: `C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課)_backup_20260713.xlsx`(本番バックアップ)
- Create: `C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx`(リハーサル用コピー)

**Interfaces:**
- Produces: 後続タスクが読み書きする3つのファイルパス(本番ファイル・本番バックアップ・リハーサル用コピー)

- [ ] **Step 1: 元ファイルの存在を確認する**

```powershell
Test-Path "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx"
```

期待結果: `True`

- [ ] **Step 2: 本番バックアップとリハーサル用コピーを作成する**

```powershell
Copy-Item "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx" "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課)_backup_20260713.xlsx"
Copy-Item "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx" "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx"
```

- [ ] **Step 3: 3ファイルのサイズが一致することを確認する**

```powershell
Get-ChildItem "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課)*.xlsx", "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx" | Select-Object Name, Length
```

期待結果: すべて同じ`Length`(バイト数)であること

---

### Task 2: 検証スクリプト(比較・内容チェック)を書く

**Files:**
- Create: `C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread\compare_unchanged.js`
- Create: `C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread\verify_new_sheet.js`

**Interfaces:**
- Consumes: `xlsx`パッケージ(`node_modules`にインストール済み)
- Produces: `node compare_unchanged.js <fileA> <fileB>` (終了コード0=既存4シート一致/1=不一致)、`node verify_new_sheet.js <file>` (終了コード0=新シート内容OK/1=NG)。Task 4・6で使用する

- [ ] **Step 1: 既存4シート比較スクリプトを書く**

```javascript
// compare_unchanged.js
const XLSX = require('xlsx');
const [,, pathA, pathB] = process.argv;
const wbA = XLSX.readFile(pathA);
const wbB = XLSX.readFile(pathB);
const sheetsToCompare = ['2026年度', 'ブランク', '記入例(現業部門)', '記入例 (間接部門)'];

function dumpSheet(ws) {
  const range = XLSX.utils.decode_range(ws['!ref']);
  const out = {};
  for (let R = range.s.r; R <= range.e.r; R++) {
    for (let C = range.s.c; C <= range.e.c; C++) {
      const addr = XLSX.utils.encode_cell({ r: R, c: C });
      const cell = ws[addr];
      if (cell && cell.v !== undefined && cell.v !== '') out[addr] = cell.v;
    }
  }
  return out;
}

let allMatch = true;
for (const name of sheetsToCompare) {
  const wsA = wbA.Sheets[name];
  const wsB = wbB.Sheets[name];
  if (!wsA || !wsB) {
    console.log(name + ': MISSING (A=' + !!wsA + ', B=' + !!wsB + ')');
    allMatch = false;
    continue;
  }
  const a = JSON.stringify(dumpSheet(wsA));
  const b = JSON.stringify(dumpSheet(wsB));
  const match = a === b;
  console.log(name + ': ' + (match ? 'MATCH' : 'DIFFERS'));
  if (!match) allMatch = false;
}
process.exit(allMatch ? 0 : 1);
```

- [ ] **Step 2: 新シート内容検証スクリプトを書く**

```javascript
// verify_new_sheet.js
const XLSX = require('xlsx');
const path = process.argv[2];
const wb = XLSX.readFile(path);
const names = wb.SheetNames;

function dumpSheet(ws) {
  const range = XLSX.utils.decode_range(ws['!ref']);
  const out = {};
  for (let R = range.s.r; R <= range.e.r; R++) {
    for (let C = range.s.c; C <= range.e.c; C++) {
      const addr = XLSX.utils.encode_cell({ r: R, c: C });
      const cell = ws[addr];
      if (cell && cell.v !== undefined && cell.v !== '') out[addr] = cell.v;
    }
  }
  return out;
}

const results = { pass: [], fail: [] };
function check(name, cond) {
  (cond ? results.pass : results.fail).push(name);
}

check('sheet count is 5', names.length === 5);
check('new sheet exists', names.includes('2026年度(改訂版)'));

if (names.includes('2026年度(改訂版)')) {
  const data = dumpSheet(wb.Sheets['2026年度(改訂版)']);
  check('R2 date updated', data['R2'] === '2026年　7月　13日');
  check('item1 policy carried over', data['D10'] === 'フォークリフト運転による災害撲滅。');
  check('item5 policy unchanged', data['D18'] === '熱中症による災害の撲滅。');
  check('item5 activity expanded', typeof data['E18'] === 'string' && data['E18'].includes('メンタルヘルス') && data['E18'].includes('こまめな水分'));
  check('item12 policy carried over', data['D30'] === '衛生管理');
  check('new item13 number', data['C34'] === 13);
  check('new item13 content', typeof data['D34'] === 'string' && data['D34'].includes('バッドニュース'));
  check('new item13 PD labels', data['I34'] === '計画(P)' && data['I35'] === '実績(D)');
  check('new item14 number', data['C36'] === 14);
  check('new item14 content', typeof data['D36'] === 'string' && data['D36'].includes('リスクアセスメント'));
  check('new item15 number', data['C38'] === 15);
  check('new item15 content', typeof data['D38'] === 'string' && data['D38'].includes('安全衛生委員会'));
  check('new item16 number', data['C40'] === 16);
  check('new item16 content', typeof data['D40'] === 'string' && data['D40'].includes('協力会社'));
  const values = Object.values(data);
  check('footer comment label present', values.includes('確認結果(C)と活動見直し(A)のコメント'));
  check('responsible person carried over', values.includes('森田'));
} else {
  results.fail.push('new sheet missing - skipped further checks');
}

console.log(JSON.stringify(results, null, 2));
process.exit(results.fail.length > 0 ? 1 : 0);
```

- [ ] **Step 3: リハーサル用コピーに対して両スクリプトを実行し、まだ新シートが無いことを確認する(red)**

```bash
cd "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread"
node verify_new_sheet.js "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx"
```

期待結果: 終了コード1、`fail`に`"new sheet exists"`等が含まれる(まだCOMスクリプトを実行していないため)

---

### Task 3: Excel COM自動化スクリプトを書く

**Files:**
- Create: `C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\build_revised_sheet.ps1`

**Interfaces:**
- Consumes: `-FilePath`パラメータ(処理対象のxlsxパス)
- Produces: 対象ファイルに`2026年度(改訂版)`シートを追加して保存する。Task 4(リハーサル実行)・Task 5(本番実行)から同一スクリプトを呼び出す

- [ ] **Step 1: スクリプトファイルをUTF-8(BOM付き)で作成する**

Windows PowerShell 5.1はBOM無しUTF-8のスクリプトファイル中の日本語文字列を正しく読めないことがあるため、`Set-Content -Encoding UTF8`(BOM付与)で保存する。

```powershell
$scriptContent = @'
param(
    [Parameter(Mandatory=$true)]
    [string]$FilePath
)

$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false

try {
    $wb = $excel.Workbooks.Open($FilePath)
    $srcSheet = $wb.Sheets.Item("2026年度")

    # 1. シートを複製し、末尾に配置してリネーム
    $srcSheet.Copy([System.Reflection.Missing]::Value, $wb.Sheets.Item($wb.Sheets.Count))
    $newSheet = $wb.Sheets.Item($wb.Sheets.Count)
    $newSheet.Name = "2026年度(改訂版)"

    # 2. 活動計画作成日を更新
    $newSheet.Range("R2").Value2 = "2026年　7月　13日"

    # 3. 項目5(熱中症災害ゼロ)の活動内容に健康リスク拡充を追記
    $existingE18 = $newSheet.Range("E18").Value2
    $addition = "`r`n【健康リスク管理の拡充】過重労働防止(労働時間の適正管理)、メンタルヘルス不調の早期発見、睡眠不足対策、高年齢労働者への配慮、持病のある社員の体調管理にも取り組む。"
    $newSheet.Range("E18").Value2 = $existingE18 + $addition

    # 4. 項目12の直後・進捗確認欄の直前に新規4項目分(8行)を挿入
    $newSheet.Rows("34:41").Insert()

    # 5. 項目1(独立結合)の書式を新規4項目分にコピー
    $newSheet.Range("C10:W11").Copy()
    $newSheet.Range("C34:W35").PasteSpecial(-4122) | Out-Null
    $newSheet.Range("C36:W37").PasteSpecial(-4122) | Out-Null
    $newSheet.Range("C38:W39").PasteSpecial(-4122) | Out-Null
    $newSheet.Range("C40:W41").PasteSpecial(-4122) | Out-Null
    $excel.CutCopyMode = $false

    # 6. 「維持管理項目」ラベルの結合範囲を新規4項目まで拡張
    $newSheet.Range("B20:B33").UnMerge()
    $newSheet.Range("B20:B41").Merge() | Out-Null
    $newSheet.Range("B20").Value2 = "維持管理項目"

    # 7. 計画(P)/実績(D)ラベルを新規4項目に設定
    $newSheet.Range("I34").Value2 = "計画(P)"
    $newSheet.Range("I35").Value2 = "実績(D)"
    $newSheet.Range("I36").Value2 = "計画(P)"
    $newSheet.Range("I37").Value2 = "実績(D)"
    $newSheet.Range("I38").Value2 = "計画(P)"
    $newSheet.Range("I39").Value2 = "実績(D)"
    $newSheet.Range("I40").Value2 = "計画(P)"
    $newSheet.Range("I41").Value2 = "実績(D)"

    # 8. 新規項目13: バッドニュース・ファースト
    $newSheet.Range("C34").Value2 = 13
    $newSheet.Range("D34").Value2 = "バッドニュース(悪い情報)の報告・共有の徹底"
    $newSheet.Range("E34").Value2 = "事故兆候・設備異常・体調不良などの「悪い情報」ほど、速やかに、ありのまま報告・共有する「第一報ルール」を運用する。バッドニュース報告制度について朝礼等で周知し、報告事例は安全衛生委員会で共有する。"
    $newSheet.Range("G34").Value2 = "バッドニュース報告件数　年間◯件以上(仮目標・要調整)"
    $newSheet.Range("H34").Value2 = "工事課"

    # 9. 新規項目14: リスクアセスメント実施計画
    $newSheet.Range("C36").Value2 = 14
    $newSheet.Range("D36").Value2 = "リスクアセスメント(RA)の計画的な実施"
    $newSheet.Range("E36").Value2 = "現場ごとに危険源および熱中症・過重労働等の健康リスクを事前に特定・評価するリスクアセスメントを実施する。作業内容に変化点が生じた際は都度RAを見直す(変化点管理)。RAの実施方法を安全衛生教育に組み込む。"
    $newSheet.Range("G36").Value2 = "RA実施率　100%(仮目標・要調整)"
    $newSheet.Range("H36").Value2 = "工事課"

    # 10. 新規項目15: 安全衛生委員会活動
    $newSheet.Range("C38").Value2 = 15
    $newSheet.Range("D38").Value2 = "安全衛生委員会(推進委員会)の運営"
    $newSheet.Range("E38").Value2 = "毎月1回、安全衛生委員会を開催する。バッドニュース報告事例の審議・改善事項の決定を行い、議事録を作成・管理する。"
    $newSheet.Range("G38").Value2 = "委員会開催率　100%(仮目標・要調整)"
    $newSheet.Range("H38").Value2 = "工事課"

    # 11. 新規項目16: 協力会社の参加
    $newSheet.Range("C40").Value2 = 16
    $newSheet.Range("D40").Value2 = "協力会社(関係請負人)との連携強化"
    $newSheet.Range("E40").Value2 = "協力会社にもバッドニュース・ヒヤリハットの報告への参加を求め、事例を共有する。協力会社向けの安全教育を実施し、安全衛生委員会にも協力会社の参加を求める。"
    $newSheet.Range("G40").Value2 = "協力会社の委員会参加率・ヒヤリハット共有件数(仮目標・要調整)"
    $newSheet.Range("H40").Value2 = "工事課"

    $wb.Save()
    $wb.Close($true)
    Write-Output "DONE"
}
finally {
    $excel.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
    [GC]::Collect()
    [GC]::WaitForPendingFinalizers()
}
'@

Set-Content -Path "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\build_revised_sheet.ps1" -Value $scriptContent -Encoding UTF8
```

- [ ] **Step 2: ファイルの先頭にBOMが付与されていることを確認する**

```powershell
$bytes = [System.IO.File]::ReadAllBytes("C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\build_revised_sheet.ps1")[0..2]
($bytes -join ',') -eq '239,187,191'
```

期待結果: `True`(UTF-8 BOMのバイト列と一致)

---

### Task 4: リハーサル用コピーに対してスクリプトを実行・検証する(green)

**Files:**
- Modify: `C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx`

**Interfaces:**
- Consumes: Task 3の`build_revised_sheet.ps1`、Task 2の`compare_unchanged.js` / `verify_new_sheet.js`

- [ ] **Step 1: リハーサル用コピーに対してCOMスクリプトを実行する**

```powershell
powershell -File "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\build_revised_sheet.ps1" -FilePath "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx"
```

期待結果: `DONE`が出力される。エラーが出た場合はTask 3のスクリプトを修正し、Task 1のCopy-Itemでリハーサル用コピーを作り直してから再実行する

- [ ] **Step 2: 既存4シートが無傷であることを検証する**

```bash
cd "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread"
node compare_unchanged.js "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課)_backup_20260713.xlsx" "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx"
```

期待結果: 終了コード0、4シートすべて`MATCH`

- [ ] **Step 3: 新シートの内容を検証する(green)**

```bash
node verify_new_sheet.js "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\rehearsal.xlsx"
```

期待結果: 終了コード0、`fail`配列が空

- [ ] **Step 4: すべて green になるまで Task 3〜4 を繰り返す**

Step 2または3が失敗した場合は、原因(セル座標のズレ・文言の誤り・結合エラー等)を特定してTask 3のスクリプトを修正し、Task 1のCopy-Itemでリハーサル用コピーを作り直し、Step 1から再実行する。

---

### Task 5: 本番ファイルに適用する

**Files:**
- Modify: `C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx`

**Interfaces:**
- Consumes: Task 4で検証済みの`build_revised_sheet.ps1`

- [ ] **Step 1: 本番ファイルがExcelで開かれていないことを確認する**

```powershell
Get-Process EXCEL -ErrorAction SilentlyContinue
```

期待結果: 何も表示されない(Excelプロセスが起動していない)。表示された場合はユーザーにExcelを閉じてもらってから次に進む

- [ ] **Step 2: 本番ファイルに対してCOMスクリプトを実行する**

```powershell
powershell -File "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\build_revised_sheet.ps1" -FilePath "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx"
```

期待結果: `DONE`が出力される

---

### Task 6: 本番ファイルの最終検証とユーザーへの申し送り

**Files:**
- Read: `C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx`

**Interfaces:**
- Consumes: Task 2の`compare_unchanged.js` / `verify_new_sheet.js`

- [ ] **Step 1: 既存4シートが無傷であることを本番ファイルで検証する**

```bash
cd "C:\Users\hidek\AppData\Local\Temp\claude\G---------AIworkspace\573bbe6e-1f83-4d6c-94c2-67d417960287\scratchpad\xlsxread"
node compare_unchanged.js "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課)_backup_20260713.xlsx" "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx"
```

期待結果: 終了コード0、4シートすべて`MATCH`

- [ ] **Step 2: 新シートの内容を本番ファイルで検証する**

```bash
node verify_new_sheet.js "C:\Users\hidek\Desktop\2026年安全衛生活動計画・進捗管理表_ブランクフォーマット付(工事課).xlsx"
```

期待結果: 終了コード0、`fail`配列が空

- [ ] **Step 3: ユーザーに結果を報告する**

以下を伝える:
- `2026年度(改訂版)`シートが末尾に追加されたこと
- 既存4シートは変更していないこと(バックアップとの比較で確認済み)
- 新規4項目(バッドニュース・ファースト/リスクアセスメント実施計画/安全衛生委員会活動/協力会社の参加)と、項目5(熱中症)の拡充内容
- 数値目標(KPI)はすべて仮置きの草案であり、御社側で数値・担当・月別スケジュールを確認・調整してほしい旨
- バックアップファイルの場所(`...(工事課)_backup_20260713.xlsx`)
