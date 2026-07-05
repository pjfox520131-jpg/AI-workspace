# ref-to-art スキル実装 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** テーマを渡すとWeb上から参考画像を収集し、ユーザーが選別した画像を参照してComfyUIで絵を生成する、Claude Code用スキル `ref-to-art` を作成する。

**Architecture:** `.claude/skills/ref-to-art/` に SKILL.md（エントリポイント）と `references/`（フェーズ別詳細手順）、`scripts/`（ギャラリー生成用PowerShellスクリプト）を配置する。SKILL.mdはClaudeへの実行手順書であり、実際の画像収集・ダウンロード・ComfyUI呼び出しはClaudeがWebSearch/WebFetch/Bash/ComfyUI MCPツールを都度実行することで行う。ギャラリー確認フェーズのみ、サムネイル生成とbase64埋め込みHTML断片の作成を専用PowerShellスクリプトに切り出す（これはテスト可能な決定的ロジックのため）。

**Tech Stack:** Markdown（SKILL.md / references）、PowerShell（`System.Drawing` によるサムネイル生成）、既存のComfyUI MCPツール群

## Global Constraints

- スキル配置場所: `D:\AI\workspace\.claude\skills\ref-to-art\`
- 画像保存先ルート: `D:\AI\workspace\ref-images\<テーマ>\`（`raw/` `selected/` `output/` の3サブフォルダ）
- 収集画像は個人の参考資料限定。生成物の再配布・商用利用はスコープ外（SKILL.md冒頭に明記する）
- 実行環境はWindows / PowerShellを前提とする（サムネイル生成は `System.Drawing` を使い、追加の外部依存パッケージを増やさない）
- 目標収集枚数のデフォルトは10枚、候補検索は15〜20件、再検索リトライは最大3クエリまで
- サムネイル幅は400pxに固定する

---

### Task 1: スキルの土台（ディレクトリとエントリポイントSKILL.md）を作成する

**Files:**
- Create: `D:\AI\workspace\.claude\skills\ref-to-art\SKILL.md`

**Interfaces:**
- Produces: このスキルの呼び出し規約（`references/phase1-collection.md`、`references/phase2-gallery.md`、`references/phase3-generation.md` へのポインタ）。後続タスクはこの3ファイルを実際に作成する。

- [ ] **Step 1: ディレクトリを作成する**

Run: `mkdir -p "D:/AI/workspace/.claude/skills/ref-to-art/references" "D:/AI/workspace/.claude/skills/ref-to-art/scripts"`
Expected: エラーなく終了する

- [ ] **Step 2: SKILL.mdを作成する**

```markdown
---
name: ref-to-art
description: Webから参考画像をテーマ・キーワードで収集し、ユーザーが選別した画像を参考にComfyUIで絵を生成する。「参考画像を集めて描いて」「〇〇のイラストをComfyUIで作って」等のリクエストで使う。
---

# ref-to-art: 参考画像収集 → ComfyUI生成

Web上の画像を個人の参考資料として収集し、ComfyUIでの画像生成に活用するワークフロー。

**前提:** 収集した画像は個人の練習・参考用途に限る。生成物の再配布・商用利用はこのスキルのスコープ外。R-18等の不適切なコンテンツが混入した場合は破棄する。

## 実行手順

1. テーマ・キーワードをユーザーから受け取る（未指定なら質問する）
2. `references/phase1-collection.md` に従って画像を収集する
3. `references/phase2-gallery.md` に従ってギャラリーで確認・選別する
4. `references/phase3-generation.md` に従ってComfyUIで生成する

## フォルダ構成

```
ref-images/<テーマ>/
├── raw/       # 収集した全画像
├── selected/  # ユーザーが選別した画像
└── output/    # ComfyUI生成結果
```

同名テーマで再実行する場合は上書きせず、既存フォルダに追記する。
```

- [ ] **Step 3: ファイルが作成されたことを確認する**

Run: `cat "D:/AI/workspace/.claude/skills/ref-to-art/SKILL.md" | head -5`
Expected: `---` と `name: ref-to-art` を含む出力が表示される

- [ ] **Step 4: コミットする**

```bash
git add ".claude/skills/ref-to-art/SKILL.md"
git commit -m "$(cat <<'EOF'
feat: ref-to-artスキルの土台を追加

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 2: Phase 1（画像収集）の詳細手順を作成する

**Files:**
- Create: `D:\AI\workspace\.claude\skills\ref-to-art\references\phase1-collection.md`

**Interfaces:**
- Consumes: Task 1で定義したフォルダ構成（`ref-images/<テーマ>/raw/`）
- Produces: `raw/` フォルダに収集済み画像が並んだ状態。Task 3のギャラリー生成スクリプトはこの `raw/` ディレクトリを入力として使う。

- [ ] **Step 1: phase1-collection.md を作成する**

```markdown
# Phase 1: 画像収集

## 手順

1. 目標収集枚数はデフォルト10枚（ユーザーが枚数を指定した場合はそれに従う）。ダウンロード失敗を見込み、15〜20件の候補URLを探す。
2. `WebSearch` でテーマに関連する画像・ギャラリーページを検索する。日本語と英語の両方のクエリを試す（例: `<テーマ> イラスト`, `<テーマ> art reference`, `<テーマ> concept art`）。
3. 検索結果の各ページを `WebFetch` で取得し、次のプロンプトで直接の画像URLを抽出する:
   > "このページ内にある画像の直接URL（.jpg / .jpeg / .png / .webp で終わるもの）を可能な限りリストアップしてください。サムネイルではなく、できるだけ高解像度の画像URLを優先してください。"
4. 抽出できたURLを `ref-images/<テーマ>/raw/` にダウンロードする。連番ファイル名にする:
   ```bash
   mkdir -p "ref-images/<テーマ>/raw"
   curl -sL -o "ref-images/<テーマ>/raw/img_01.jpg" "<画像URL その1>"
   curl -sL -o "ref-images/<テーマ>/raw/img_02.jpg" "<画像URL その2>"
   ```
   拡張子は元URLの拡張子に合わせる（.png / .webp 等）。
5. ダウンロード後、無効なファイル（HTMLエラーページが保存された、または極端に小さい）を除去する:
   ```bash
   find "ref-images/<テーマ>/raw" -type f -size -5k -delete
   ```
6. 有効な画像が目標枚数に届かない場合、検索クエリを変えて再試行する。最大3クエリまで試し、それでも届かなければ「◯枚しか集まりませんでしたが、この枚数で確認フェーズに進めますか？」とユーザーに確認する。
7. JS描画に依存するサイト（Pinterest等）は `WebFetch` での画像URL抽出に失敗しやすい。抽出結果が空・的外れな場合はそのページを諦め、他の候補ページで枚数を補う。
```

- [ ] **Step 2: ファイルが作成されたことを確認する**

Run: `test -f "D:/AI/workspace/.claude/skills/ref-to-art/references/phase1-collection.md" && echo OK`
Expected: `OK` が出力される

- [ ] **Step 3: コミットする**

```bash
git add ".claude/skills/ref-to-art/references/phase1-collection.md"
git commit -m "$(cat <<'EOF'
feat: ref-to-artスキルにPhase1(画像収集)の手順を追加

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 3: ギャラリー生成PowerShellスクリプトをTDDで作成する

**Files:**
- Create: `D:\AI\workspace\.claude\skills\ref-to-art\scripts\make-gallery.ps1`
- Test: `D:\AI\workspace\.claude\skills\ref-to-art\scripts\test-make-gallery.ps1`

**Interfaces:**
- Consumes: 画像が入ったディレクトリパス（`ref-images/<テーマ>/raw/`）
- Produces: `make-gallery.ps1 -ImageDir <dir> -OutFile <html> [-ThumbWidth <int>]` — 実行すると、`<dir>` 内の画像ファイル（.jpg/.jpeg/.png/.webp）ごとに `<figure>` タグ（`data:image/jpeg;base64,...` を埋め込んだ `<img>` と連番キャプション）を含むHTML断片を `<html>` に書き出す。Task 4（Phase 2手順書）はこのスクリプトをそのまま呼び出す前提で書く。

- [ ] **Step 1: テスト用のサンプル画像を用意し、失敗するテストを書く**

`test-make-gallery.ps1` を作成する（この時点では `make-gallery.ps1` はまだ存在しないため実行に失敗する）:

```powershell
$ErrorActionPreference = "Stop"

$testDir = Join-Path $env:TEMP "ref-to-art-test-$(Get-Random)"
New-Item -ItemType Directory -Path $testDir -Force | Out-Null

Add-Type -AssemblyName System.Drawing
foreach ($name in @("sample_a.png", "sample_b.png")) {
    $bmp = New-Object System.Drawing.Bitmap 20, 20
    $bmp.Save((Join-Path $testDir $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$outFile = Join-Path $testDir "gallery.html"

& "$PSScriptRoot\make-gallery.ps1" -ImageDir $testDir -OutFile $outFile

$html = Get-Content $outFile -Raw

$failures = @()
if (($html | Select-String -Pattern "<figure>" -AllMatches).Matches.Count -ne 2) {
    $failures += "expected 2 <figure> tags"
}
if ($html -notmatch "data:image/jpeg;base64,") {
    $failures += "expected base64-embedded jpeg data URIs"
}
if ($html -notmatch "1: sample_a.png") {
    $failures += "expected caption '1: sample_a.png'"
}
if ($html -notmatch "2: sample_b.png") {
    $failures += "expected caption '2: sample_b.png'"
}

Remove-Item $testDir -Recurse -Force

if ($failures.Count -gt 0) {
    Write-Error ("FAILED:`n" + ($failures -join "`n"))
    exit 1
} else {
    Write-Output "PASSED"
}
```

- [ ] **Step 2: テストを実行して失敗を確認する**

Run: `powershell -File "D:/AI/workspace/.claude/skills/ref-to-art/scripts/test-make-gallery.ps1"`
Expected: `make-gallery.ps1` が存在しないためエラーで終了する（例: `The term '...\make-gallery.ps1' is not recognized` 相当のエラー）

- [ ] **Step 3: make-gallery.ps1 を実装する**

```powershell
param(
    [Parameter(Mandatory=$true)][string]$ImageDir,
    [Parameter(Mandatory=$true)][string]$OutFile,
    [int]$ThumbWidth = 400
)

Add-Type -AssemblyName System.Drawing

$files = Get-ChildItem -Path $ImageDir -File |
    Where-Object { $_.Extension -match '^\.(jpg|jpeg|png|webp)$' } |
    Sort-Object Name

$figures = @()
$i = 1
foreach ($f in $files) {
    try {
        $img = [System.Drawing.Image]::FromFile($f.FullName)
    } catch {
        $i++
        continue
    }

    $ratio = $ThumbWidth / $img.Width
    $newH = [int]($img.Height * $ratio)
    $thumb = New-Object System.Drawing.Bitmap $img, $ThumbWidth, $newH

    $ms = New-Object System.IO.MemoryStream
    $thumb.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg)
    $b64 = [Convert]::ToBase64String($ms.ToArray())

    $figures += "<figure><img src='data:image/jpeg;base64,$b64' alt='$i'><figcaption>${i}: $($f.Name)</figcaption></figure>"

    $img.Dispose()
    $thumb.Dispose()
    $ms.Dispose()
    $i++
}

$html = "<div style='display:flex;flex-wrap:wrap;gap:16px;'>`n" + ($figures -join "`n") + "`n</div>"

$html | Out-File -FilePath $OutFile -Encoding utf8

Write-Output "Generated gallery with $($files.Count) images: $OutFile"
```

- [ ] **Step 4: テストを実行して成功を確認する**

Run: `powershell -File "D:/AI/workspace/.claude/skills/ref-to-art/scripts/test-make-gallery.ps1"`
Expected: `PASSED` が出力される

- [ ] **Step 5: コミットする**

```bash
git add ".claude/skills/ref-to-art/scripts/make-gallery.ps1" ".claude/skills/ref-to-art/scripts/test-make-gallery.ps1"
git commit -m "$(cat <<'EOF'
feat: ref-to-artスキルにギャラリー生成スクリプトを追加

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 4: Phase 2（ギャラリー確認）とPhase 3（ComfyUI生成）の詳細手順を作成する

**Files:**
- Create: `D:\AI\workspace\.claude\skills\ref-to-art\references\phase2-gallery.md`
- Create: `D:\AI\workspace\.claude\skills\ref-to-art\references\phase3-generation.md`

**Interfaces:**
- Consumes: Task 3で作成した `scripts/make-gallery.ps1`（`-ImageDir` / `-OutFile` / `-ThumbWidth` パラメータ）
- Produces: `ref-images/<テーマ>/selected/`（Phase 3の入力）、`ref-images/<テーマ>/output/`（最終成果物）

- [ ] **Step 1: phase2-gallery.md を作成する**

```markdown
# Phase 2: ギャラリー確認

## 手順

1. `ref-images/<テーマ>/raw/` 内の画像から、ギャラリーHTML断片を生成する:
   ```bash
   powershell -File ".claude/skills/ref-to-art/scripts/make-gallery.ps1" \
     -ImageDir "ref-images/<テーマ>/raw" \
     -OutFile "ref-images/<テーマ>/raw/_gallery-fragment.html"
   ```
2. 生成された断片を読み込み、ページ全体のHTML（`<title>` とレイアウトを整えたもの）に埋め込んで、`Artifact` ツールで表示する。ファビコンは絵文字1〜2文字（例: 🖼️）を指定する。
3. 表示後、ユーザーに「使う画像の番号」を聞く（例: 「1, 3, 5番を使う」）。
4. 選ばれた番号に対応するファイルを `ref-images/<テーマ>/selected/` にコピーする:
   ```bash
   mkdir -p "ref-images/<テーマ>/selected"
   cp "ref-images/<テーマ>/raw/img_01.jpg" "ref-images/<テーマ>/selected/"
   cp "ref-images/<テーマ>/raw/img_03.png" "ref-images/<テーマ>/selected/"
   ```
5. `_gallery-fragment.html` は確認用の一時ファイルなので、選別が終わったら削除してよい。
```

- [ ] **Step 2: phase3-generation.md を作成する**

```markdown
# Phase 3: ComfyUI生成

## 手順

1. `ref-images/<テーマ>/selected/` の画像内容を確認し、以下の観点で参照方式を判断する:
   - 画像が主に色使い・画風・雰囲気の参考 → IP-Adapter（`mcp__comfyui__generate_with_ip_adapter`）
   - 画像が主にポーズ・構図・輪郭の参考 → ControlNet（`mcp__comfyui__generate_with_controlnet`）
   - 画像をベースにそのまま変換したい → img2img（`mcp__comfyui__generate_image` のimage-to-imageパラメータ、または `mcp__comfyui__modify_workflow` でi2iワークフローを組む）
2. 判断した参照方式とその理由をユーザーに提案し、合意を得てから実行する。
3. ComfyUIが起動しているか `mcp__comfyui__health_check` で確認する。未起動なら `mcp__comfyui__start_comfyui` で起動してから進める。
4. 合意した方式のツールを実行する。参照画像には `ref-images/<テーマ>/selected/` 内のファイルを渡す。
5. 生成結果を `ref-images/<テーマ>/output/` にコピーする:
   ```bash
   mkdir -p "ref-images/<テーマ>/output"
   cp "<ComfyUIの出力パス>" "ref-images/<テーマ>/output/"
   ```
6. `mcp__comfyui__view_image` で生成結果をユーザーに提示する。
7. 気に入らない場合はプロンプト・パラメータを変えてステップ4〜6を繰り返す。参照画像を変えたい場合はPhase 2からやり直す。
```

- [ ] **Step 3: ファイルが作成されたことを確認する**

Run: `test -f "D:/AI/workspace/.claude/skills/ref-to-art/references/phase2-gallery.md" && test -f "D:/AI/workspace/.claude/skills/ref-to-art/references/phase3-generation.md" && echo OK`
Expected: `OK` が出力される

- [ ] **Step 4: コミットする**

```bash
git add ".claude/skills/ref-to-art/references/phase2-gallery.md" ".claude/skills/ref-to-art/references/phase3-generation.md"
git commit -m "$(cat <<'EOF'
feat: ref-to-artスキルにPhase2/Phase3の手順を追加

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 5: エンドツーエンドの手動検証を行い、必要なら手順を修正する

**Files:**
- Modify: 検証中に問題が見つかった場合、Task 1〜4で作成した該当ファイル（`SKILL.md` / `references/*.md` / `scripts/make-gallery.ps1`）

**Interfaces:**
- Consumes: Task 1〜4で作成した全ファイル
- Produces: 実際に動作確認済みの `ref-to-art` スキル一式

- [ ] **Step 1: テストテーマ「猫」でPhase 1を手動実行する**

`ref-to-art` スキルの実行者（Claude自身）として、テーマ「猫」で `references/phase1-collection.md` の手順1〜7を実際に実行する。

Expected: `ref-images/猫/raw/` に有効な画像ファイルが5枚以上保存されている。

Run: `ls -la "D:/AI/workspace/ref-images/猫/raw" | wc -l`
Expected: 5以上のファイルが存在する

- [ ] **Step 2: Phase 2を手動実行する**

`references/phase2-gallery.md` の手順に従い、`make-gallery.ps1` を実行してArtifactでギャラリーを表示し、実際にユーザーに番号を聞いて選別する。

Expected: `ref-images/猫/selected/` にユーザーが選んだ枚数のファイルが存在する。

Run: `ls -la "D:/AI/workspace/ref-images/猫/selected"`
Expected: 選んだ枚数分のファイルが存在する

- [ ] **Step 3: Phase 3を手動実行する**

`references/phase3-generation.md` の手順に従い、ComfyUIで実際に1枚生成する。

Expected: `ref-images/猫/output/` に生成画像が保存され、`view_image` でユーザーに提示できる。

Run: `ls -la "D:/AI/workspace/ref-images/猫/output"`
Expected: 1枚以上のファイルが存在する

- [ ] **Step 4: 検証中に見つかった問題を該当ファイルに反映する**

手順が曖昧だった箇所、実際のツール呼び出しと食い違っていた箇所があれば、該当する `SKILL.md` / `references/*.md` / `scripts/make-gallery.ps1` を修正する。問題がなければこのステップはスキップする。

- [ ] **Step 5: 検証用に作成した一時データを整理する**

Run: `rm -rf "D:/AI/workspace/ref-images/猫"`
Expected: テスト用フォルダが削除される（ユーザーが実データとして残したい場合は削除せず確認を取る）

- [ ] **Step 6: 修正があればコミットする**

```bash
git add ".claude/skills/ref-to-art"
git commit -m "$(cat <<'EOF'
fix: 動作確認を踏まえてref-to-artスキルの手順を調整

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

修正がなければこのステップはスキップする。

---

### Task 6: writing-skillsの観点で最終レビューする

**Files:**
- Modify: 必要に応じて `D:\AI\workspace\.claude\skills\ref-to-art\SKILL.md` および `references/*.md`

**Interfaces:**
- Consumes: Task 1〜5で完成した `ref-to-art` スキル一式
- Produces: デプロイ可能な状態のスキル

- [ ] **Step 1: superpowers:writing-skills スキルを呼び出し、SKILL.mdのfrontmatter・構成・粒度がガイドラインに沿っているか確認する**

チェック観点: `name`/`description` の妥当性、1スキル1責務になっているか、`references/` への分割が適切か、冗長な記述がないか。

- [ ] **Step 2: 指摘があれば該当ファイルを修正する**

- [ ] **Step 3: 最終状態をコミットする**

```bash
git add ".claude/skills/ref-to-art"
git commit -m "$(cat <<'EOF'
docs: ref-to-artスキルをwriting-skillsの観点でレビュー・調整

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

修正がなければこのステップはスキップする。
