# SF6リプレイレビュー機能 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** SF6のリプレイ動画(mp4)を渡すとフレーム抽出→分析→ノート保存を一気通貫で行う専用スキル `sf6-replay-review` を構築する。

**Architecture:** `ffmpeg` でリプレイ動画から静止画を段階的に抽出し(全体は粗く、気になる区間は細かく)、Claudeが画像として読み込んで分析、結果を `sf6/reviews/` にMarkdownで保存する。コードは書かず、環境構築(ffmpeg導入)・フォルダ構成・スキル定義(SKILL.md)のみで完結する。

**Tech Stack:** ffmpeg、Markdown、PowerShell/Bash、Git

## Global Constraints

- 設計書: `docs/superpowers/specs/2026-07-12-sf6-replay-review-design.md`
- 動画ファイルは `sf6/replays/` に置き、git管理対象外にする
- 分析結果は `sf6/reviews/<日付>-vs-<相手キャラ>.md` としてgit管理する
- 使用キャラは基本キャミィを前提とする
- コミットメッセージは日本語

---

## Task 1: ffmpeg導入

**Files:** なし（システムへのツール導入のみ）

- [ ] **Step 1: ffmpegをインストールする**

```powershell
winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements
```

- [ ] **Step 2: 新しいシェルセッションでインストールを確認する**

PATHの反映のため、新しいPowerShell/Bashセッションで実行する。

```powershell
ffmpeg -version
```

期待される出力: `ffmpeg version ...` から始まるバージョン情報が表示される（エラーが出る場合はPCの再起動、またはシステム環境変数PATHへの手動追加が必要）。

---

## Task 2: フォルダ構成の作成

**Files:**
- Create: `sf6/replays/.gitkeep`
- Create: `sf6/reviews/.gitkeep`
- Modify: `.gitignore`

- [ ] **Step 1: フォルダを作成する**

```powershell
New-Item -ItemType Directory -Force "d:\AI\workspace\sf6\replays"
New-Item -ItemType Directory -Force "d:\AI\workspace\sf6\reviews"
```

- [ ] **Step 2: `.gitignore` に replays/ を除外設定する**

`d:\AI\workspace\.gitignore` の末尾に以下を追記する:

```
sf6/replays/*
!sf6/replays/.gitkeep
```

- [ ] **Step 3: .gitkeep ファイルを作成する**

`sf6/replays/.gitkeep`:
```
```
（空ファイル）

`sf6/reviews/.gitkeep`:
```
```
（空ファイル）

- [ ] **Step 4: フォルダ構成を確認する**

```powershell
Get-ChildItem -Recurse "d:\AI\workspace\sf6\replays", "d:\AI\workspace\sf6\reviews"
```

期待される出力: 各フォルダに `.gitkeep` が1つずつ存在する

- [ ] **Step 5: コミット**

```bash
git add sf6/replays/.gitkeep sf6/reviews/.gitkeep .gitignore
git commit -m "chore: SF6リプレイレビュー用のフォルダ構成を追加"
```

---

## Task 3: sf6-replay-review スキルの作成

**Files:**
- Create: `.claude/skills/sf6-replay-review/SKILL.md`

- [ ] **Step 1: SKILL.md を作成する**

`.claude/skills/sf6-replay-review/SKILL.md`:

```markdown
---
name: sf6-replay-review
description: ストリートファイター6のリプレイ動画(mp4)を渡すと、ffmpegでフレームを抽出して分析し、改善点をsf6/reviews/にMarkdownで保存する。「このリプレイをレビューして」「この動画を見て改善点を教えて」等のSF6動画分析依頼で使う。
---

# SF6リプレイレビュー

ユーザーから渡された、または `sf6/replays/` 配下にあるSF6のリプレイ動画(mp4)を分析し、改善点をまとめる。

## 前提

- `ffmpeg` がインストールされていること（`ffmpeg -version` で確認）
- 対象動画は `sf6/replays/` 配下に置かれている想定（パスが分かればどこでもよい）
- 使用キャラは基本キャミィ

## 処理フロー

### 1. 対象動画の確認

ユーザーから動画ファイルのパスを確認する。複数試合が1本に入っている、または長すぎる（目安5分超）場合は、範囲やラウンド区切りをユーザーに確認してから進める。

### 2. 全体像の粗い抽出

一時フォルダ `sf6/replays/.tmp/<動画名>/` を作成し、3秒間隔でフレームを抽出する:

```bash
mkdir -p "sf6/replays/.tmp/<動画名>"
ffmpeg -i "sf6/replays/<動画ファイル>" -vf fps=1/3 "sf6/replays/.tmp/<動画名>/wide_%03d.png"
```

### 3. 全体傾向の把握

抽出した `wide_*.png` を順番に読み込み、試合全体を通した傾向（良かった点・気になる点）を把握する。立ち回り・対空・コンボ選択・ドライブゲージ管理・択への対応など観点は絞らず自由に見る。可能であれば `sf6/fundamentals/` や `sf6/matchups/` の既存の意識項目とも照らし合わせる。

### 4. 気になる区間の深掘り

ステップ3で気になった場面があれば、該当区間（前後2〜3秒）を0.5秒間隔で再抽出する:

```bash
ffmpeg -ss <開始秒> -i "sf6/replays/<動画ファイル>" -t <長さ秒> -vf fps=2 "sf6/replays/.tmp/<動画名>/detail_<連番>_%03d.png"
```

抽出した画像を読み込み、具体的な状況・指摘・改善案を整理する。

### 5. レビュー結果の保存

`sf6/reviews/<日付>-vs-<相手キャラ>.md` に以下のテンプレートで保存する:

```markdown
# <日付> vs <相手キャラ>

## 試合概要
- 対戦相手キャラ: <相手キャラ>
- 結果: <分かれば勝敗>

## 全体の傾向
- 良かった点
  - ...
- 気になる点
  - ...

## 気になるシーンの深掘り
### シーン1（目安タイムスタンプ: <mm:ss>付近）
- 状況: ...
- 指摘: ...
- 改善案: ...

## 次回への課題
- ...
```

### 6. 後片付け

`sf6/replays/.tmp/<動画名>/` 配下の抽出画像を削除する。

## エラー時の扱い

- ffmpegがフレーム抽出に失敗した場合、エラーメッセージをそのまま提示しパスやコーデックの確認を促す。実行を止めて次に進まない。
- 動画が長すぎる・複数試合が混在している場合は、機械的に処理せず範囲をユーザーに確認する。
```

- [ ] **Step 2: フロントマターが正しくパースされることを確認する**

```powershell
Get-Content "d:\AI\workspace\.claude\skills\sf6-replay-review\SKILL.md" -TotalCount 5
```

期待される出力: `---` で始まり `name: sf6-replay-review` と `description:` を含む5行が表示される

- [ ] **Step 3: コミット**

```bash
git add .claude/skills/sf6-replay-review/SKILL.md
git commit -m "feat: SF6リプレイレビュー用のスキルを追加"
```

---

## Task 4: ダミー動画によるフレーム抽出動作確認

Task 1〜3で作った ffmpeg 環境とコマンドが実際に動くことを、テスト用のダミー動画で検証する（実際のSF6リプレイ動画はまだ手元にないため）。

**Files:** なし（一時ファイルのみ、検証後に削除する）

- [ ] **Step 1: テスト用の一時フォルダとダミー動画を作成する**

```powershell
New-Item -ItemType Directory -Force "d:\AI\workspace\sf6\replays\.tmp_test\frames"
ffmpeg -f lavfi -i "testsrc=duration=6:size=640x480:rate=10" -y "d:\AI\workspace\sf6\replays\.tmp_test\dummy.mp4"
```

期待される出力: `d:\AI\workspace\sf6\replays\.tmp_test\dummy.mp4` が作成される（6秒のテストパターン動画）

- [ ] **Step 2: SKILL.md と同じコマンドでフレーム抽出を実行する**

```powershell
ffmpeg -i "d:\AI\workspace\sf6\replays\.tmp_test\dummy.mp4" -vf fps=1/3 "d:\AI\workspace\sf6\replays\.tmp_test\frames\wide_%03d.png"
```

期待される出力: `frames\wide_001.png`, `wide_002.png` の2枚が生成される（6秒 ÷ 3秒間隔 = 2枚）

- [ ] **Step 3: 生成された枚数を確認する**

```powershell
(Get-ChildItem "d:\AI\workspace\sf6\replays\.tmp_test\frames").Count
```

期待される出力: `2`

- [ ] **Step 4: 生成された画像を1枚読み込んで内容を確認する**

Readツールで `d:\AI\workspace\sf6\replays\.tmp_test\frames\wide_001.png` を開き、画像として正しく表示されることを確認する。

- [ ] **Step 5: テスト用の一時フォルダを削除する**

```powershell
Remove-Item -Recurse -Force "d:\AI\workspace\sf6\replays\.tmp_test"
```

期待される出力: エラーなく削除される（`sf6/replays/` には `.gitkeep` のみが残る）

---

## 最終確認

- [ ] `ffmpeg -version` が動作する
- [ ] `sf6/replays/.gitkeep` と `sf6/reviews/.gitkeep` が存在する
- [ ] `.gitignore` に `sf6/replays/*` の除外設定がある
- [ ] `.claude/skills/sf6-replay-review/SKILL.md` が存在し、フロントマターが正しい
- [ ] ダミー動画でのフレーム抽出検証が成功し、一時ファイルは削除済み
- [ ] `git log` に Task 2〜3 のコミットが残っている
