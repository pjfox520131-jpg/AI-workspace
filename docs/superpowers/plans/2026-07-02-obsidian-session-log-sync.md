# ObsidianセッションログSync 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** NotionのセッションログDBを全件Obsidianに転記し、今後のセッション終了フローでも自動的にObsidianに保存されるようにする。

**Architecture:** フェーズ1でNotion DBから全ページを取得してMarkdownファイルとして書き出す一括転記を行い、フェーズ2でメモリファイルを更新して今後のフローに組み込む。追加ツール・スクリプト不要。

**Tech Stack:** Notion MCP tools (`notion-query-data-sources`, `notion-fetch`), Write tool, Markdownファイル

## Global Constraints

- Obsidian Vault: `G:\マイドライブ\obsidian\オブシディアン保管`
- 保存先フォルダ: `Claude/セッションログ/`
- Notion データソースID: `2b3bd873-b0ba-47f8-a066-4a0ffee8dd2a`
- ファイルが既に存在する場合はスキップ（上書きしない）
- ファイル名形式: `YYYY-MM-DD-作業内容.md`（Notionタイトル「作業内容 セッションログ（YYYY-MM-DD）」から生成）

---

### Task 1: 過去ログの一括転記

**Files:**
- Create: `G:\マイドライブ\obsidian\オブシディアン保管\Claude\セッションログ\*.md`（ログ1件につき1ファイル）

**Interfaces:**
- Consumes: Notion DB（データソースID: `2b3bd873-b0ba-47f8-a066-4a0ffee8dd2a`）の全ページ
- Produces: Obsidian `Claude/セッションログ/` 以下のMarkdownファイル群

---

- [ ] **Step 1: Notion DBから全ページ一覧を取得する**

`notion-query-data-sources` ツールを使って以下のクエリを実行する:
```
データソースID: 2b3bd873-b0ba-47f8-a066-4a0ffee8dd2a
フィルタ: なし（全件取得）
取得プロパティ: Name, 日付, カテゴリ, 概要, 関連プロジェクト
```
期待される結果: ページIDと基本プロパティの一覧

- [ ] **Step 2: 各ページの内容を読み取る**

ページ一覧の各IDに対して `notion-fetch` を使い、`概要` と `関連プロジェクト` の全文を取得する。

- [ ] **Step 3: ファイル名を生成する**

Notionタイトル「{作業内容} セッションログ（{YYYY-MM-DD}）」から以下のルールでファイル名を生成する:
- タイトルから日付部分（括弧内）を取り出す → `YYYY-MM-DD`
- タイトルから作業内容部分（「セッションログ（...）」の前）を取り出す → `作業内容`
- ファイル名: `YYYY-MM-DD-作業内容.md`
- 例: `Obsidian転記設計 セッションログ（2026-07-02）` → `2026-07-02-Obsidian転記設計.md`
- ファイルが既に存在する場合はスキップ

- [ ] **Step 4: 各ページをMarkdownファイルとして書き出す**

ページごとに以下のフォーマットで `Write` ツールを使いファイルを書き出す:

```markdown
---
date: YYYY-MM-DD
tags: [claude, session-log]
category: {カテゴリプロパティの値}
---

# {Notionタイトル}

## 概要
{概要プロパティの内容}

## 関連プロジェクト
{関連プロジェクトプロパティの内容（空の場合はこのセクションを省略）}
```

保存先: `G:\マイドライブ\obsidian\オブシディアン保管\Claude\セッションログ\{ファイル名}`

- [ ] **Step 5: 転記結果を確認する**

Obsidianの `Claude/セッションログ/` フォルダを確認し、Notionのページ数とファイル数が一致していることを確認する。

---

### Task 2: 今後のフロー用メモリファイルを更新する

**Files:**
- Modify: `C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\notion_session_log.md`
- Modify: `C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\feedback_session_wrapup.md`
- Modify: `C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\MEMORY.md`（必要に応じて）

**Interfaces:**
- Consumes: Task 1で確定したファイル形式・保存先
- Produces: 更新されたメモリファイル（次回セッション以降から有効）

---

- [ ] **Step 1: notion_session_log.md にObsidian保存手順を追記する**

`notion_session_log.md` の「運用ルール」セクションに以下を追加する:

```markdown
## Obsidian保存ルール

セッション終了時、Notionへのページ作成と同時に以下の手順でObsidianにも保存する。

**保存先:** `G:\マイドライブ\obsidian\オブシディアン保管\Claude\セッションログ\`

**ファイル名:** `YYYY-MM-DD-作業内容.md`
- Notionタイトル「{作業内容} セッションログ（YYYY-MM-DD）」から生成

**フォーマット:**
\`\`\`markdown
---
date: YYYY-MM-DD
tags: [claude, session-log]
category: {カテゴリ}
---

# {Notionタイトル}

## 概要
{概要}

## 関連プロジェクト
{関連プロジェクト（空の場合はセクション省略）}
\`\`\`

**ツール:** `Write` ツールで直接ファイルを書き出す（確認不要）
```

- [ ] **Step 2: feedback_session_wrapup.md を更新する**

現在の内容「タスク完了・話題転換時にセッションログ保存を能動的に提案」に加えて、保存先がNotionとObsidianの両方であることを明記する。

```markdown
## 保存先
- Notion DB「📝 セッションログ」（notion-*ツール）
- Obsidian `Claude/セッションログ/` フォルダ（Writeツール）
の両方に保存する。どちらか片方だけではなく必ず両方。
```

- [ ] **Step 3: 動作確認**

メモリファイルの記述を読み返し、次のセッション終了時に自分が迷わずObsidianへも保存できる内容になっているかを確認する。

---

## 完了基準

- [ ] Notionの全セッションログが `Claude/セッションログ/` にMarkdownファイルとして存在する
- [ ] `notion_session_log.md` にObsidian保存手順が記載されている
- [ ] `feedback_session_wrapup.md` に「NotionとObsidian両方に保存」が明記されている
