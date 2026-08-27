# ObsidianセッションログSync 設計書

**日付:** 2026-07-02  
**ステータス:** 承認済み

---

## 概要

現在Notionのみに保存しているClaudeセッションログを、Obsidianにも転記する。
過去ログの一括移行と、今後のセッション終了フロー更新の2フェーズで対応する。

---

## ファイル形式

**保存先:** `G:\マイドライブ\obsidian\オブシディアン保管\Claude\セッションログ\`

**ファイル名:** `YYYY-MM-DD-<作業内容>.md`
- Notionタイトル「作業内容 セッションログ（YYYY-MM-DD）」から日付と作業内容を抽出して生成
- 例: `2026-07-01-セッションログObsidian転記.md`

**フォーマット:**

```markdown
---
date: YYYY-MM-DD
tags: [claude, session-log]
category: カテゴリ名
---

# Notionタイトル

## 概要
Notionの「概要」フィールドの内容

## 関連プロジェクト
Notionの「関連プロジェクト」フィールドの内容
```

既存テンプレート（`Claude/テンプレート.md`）のfrontmatter形式に準拠。

---

## フェーズ1: 過去ログの一括転記（一回限り）

1. Notion DB（データソースID: `2b3bd873-b0ba-47f8-a066-4a0ffee8dd2a`）から全ページを取得
2. 各ページの `Name`・`日付`・`カテゴリ`・`概要`・`関連プロジェクト` を読み取る
3. `Write` ツールで上記フォーマットのMarkdownファイルを書き出す
4. ファイルが既に存在する場合はスキップ（上書きしない）

---

## フェーズ2: 今後のセッション終了フロー

セッション終了時の手順（変更後）:

1. Notionにページ作成（現行通り）
2. **追加:** 同じ内容を `Write` ツールで `Claude/セッションログ/` に書き出す

### 更新するメモリファイル

- `notion_session_log.md` — Obsidianへの保存パスと手順を追記
- `feedback_session_wrapup.md` — 「NotionとObsidian両方に保存」に更新

---

## 対象外

- ObsidianからNotionへの逆方向同期
- Obsidianファイルの自動更新（上書きは手動のみ）
- スクリプトや外部ツールの導入
