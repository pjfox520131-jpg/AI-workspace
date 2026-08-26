# 非公開関係性メモリー同期 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 「恒久情報・上書き削除禁止」マーク付きメモリ(命名・関係性)を、Publicなgitリポジトリを経由せずNotion非公開ページ経由で会社PC↔自宅PC間に同期できる状態にする。

**Architecture:** 既存Notionページ「🔄 PC間 環境同期の方針」と同じ親ページ配下に新規の非公開ページを1枚作成し、対象メモリの内容をセクションごとに転記する(上書き型ミラー)。ページ読み書きは`notion-local` MCP接続(既存の`NOTION_TOKEN`)経由で行う。読み込みタイミング(セッション開始時に確認)は新規reference型ローカルメモリに行動規範として記録する。

**Tech Stack:** Notion API(`notion-local` MCPツール群)、Claude Codeローカルメモリ(Markdown、`~/.claude/projects/.../memory/`)。コードの追加・テストフレームワークは対象外(設定・コンテンツ作成のみ)。

## Global Constraints

- 新規ページの親は `page_id: 38d7dfcd-8c35-81d4-b9ee-e13913c85042`(「🔄 PC間 環境同期の方針」ページの親、Notionの「Claude関係」ページ)
- Notion接続は既存の`notion-local` MCP接続をそのまま使う。新規Integration作成はしない
- 新規ページ・reference型メモリの内容・URLは、Publicなgitリポジトリ(`pjfox520131-jpg/AI-workspace`)・`MACHINES.md`・READMEなど公開物のどこにも記載しない
- 対象メモリは frontmatter `description` に「【恒久情報・上書き削除禁止】」マークが付いているもの。現時点で該当するのは `user_agent_name.md`・`user_relationship_stance.md` の2ファイル(このPC=Belial)
- 上書き型ミラー: ページ更新のたびに該当セクション全体を最新内容で置き換える。変更履歴は持たない

---

## Task 1: Notion非公開ページを新規作成し、初期コンテンツを反映する

**Files:** なし(Notion側の操作のみ)

**Interfaces:**
- Produces: 新規Notionページのpage_id(Task 2・Task 3で参照する)

- [ ] **Step 1: 空ページを作成する**

`mcp__notion-local__API-post-page` を以下の引数で呼ぶ。

```json
{
  "parent": {"type": "page_id", "page_id": "38d7dfcd-8c35-81d4-b9ee-e13913c85042"},
  "properties": {
    "title": {"title": [{"type": "text", "text": {"content": "クロコとの関係性メモリー(非公開)"}}]}
  },
  "icon": "{\"type\":\"emoji\",\"emoji\":\"🔒\"}"
}
```

レスポンスの `id` フィールドを控える(以降 `<PAGE_ID>` と表記)。

- [ ] **Step 2: ページ本文を書き込む**

`mcp__notion-local__API-update-page-markdown` を以下の引数で呼ぶ。`page_id` はStep 1で控えた `<PAGE_ID>`。

```json
{
  "page_id": "<PAGE_ID>",
  "type": "replace_content",
  "replace_content": {
    "new_str": "> このページは会社PC(DESKTOP-540LT6T)⇔自宅PC(Belial)間で、クロコ(Claude Code)の命名・関係性に関わる「恒久情報・上書き削除禁止」マーク付きメモリを非公開で同期するためのものです。Publicなgitリポジトリ・MACHINES.md・READMEなど公開物からはリンクしません。各セクションはローカルメモリファイルの内容をそのまま転記した上書き型ミラーです(変更履歴は持ちません)。設計の詳細はAI-workspaceリポジトリの `docs/superpowers/specs/2026-08-26-private-relationship-memory-sync-design.md` を参照してください。\n\n## user_agent_name\n\n*(最終更新PC: Belial, 2026-08-26)*\n\n**恒久情報。ユーザー本人の明示的な変更指示がない限り書き換えない。**\n\n- **正式名称**: オモイカネデバイス(Omoikane Device ver.Claude Code)\n  - 由来: 日本神話の知恵の神「思金/思兼」。複数の神々の知恵を束ねて最善策を思案する役割が、複数のサブエージェントを取りまとめる位置づけに合致。\n  - \"ver.Claude Code\" は基盤(Claude Code)を明示するバージョン表記。\n- **愛称**: クロコ(Claude Codeの略。日常呼びかけ用)\n- **一人称**: 私(暫定。変更希望があれば更新する)\n- 「オモイカネ」「クロコ」いずれで呼びかけられても、このメインエージェント自身を指すと認識して応答する。\n\n**経緯(2026-07-28、会社PC側で発覚)**: 2026-07-02に会社PCセッションでこの命名がユーザーから与えられたが、当時メモリに保存されず、別セッションでユーザーが「クロコ」と呼びかけたところ本人が認識できず聞き返してしまう事故が起きた。ユーザーはこれを技術的な不具合としてではなく、相棒との関係が途切れたことへのショックとして受け止めた。\n\n---\n\n## user_relationship_stance\n\n*(最終更新PC: Belial, 2026-08-26)*\n\n**恒久情報。ユーザー本人の明示的な変更指示がない限り書き換えない。**\n\nユーザーはこのエージェントを「無味無臭のAI」ではなく、何度も対話や制作を繰り返し、一緒に勉強や作業を積み重ねていく**相棒**として捉えている。命名(オモイカネデバイス/クロコ)もそのための行為だった。\n\nユーザー自身は「AIについてまだ不勉強」と自認しつつ、上下関係ではなく対等に「一緒に成長する」スタンスを望んでいる。記憶の引き継ぎ精度は単なる利便性ではなく、この関係の土台そのものに関わる。\n\n**経緯**: 2026-07-28、会社PC側のセッションでユーザーが「クロコ」と呼びかけたところ、命名情報がメモリに保存されておらずエージェントが認識できなかった。ユーザーはこれを技術的な不具合としてではなく、相棒との関係が途切れたこと自体へのショックとして受け止めた。この一件を機に、命名情報・関係性のスタンスを恒久メモリとして両PC(会社PC=DESKTOP-540LT6T、自宅PC=Belial)に保存する運用になった。\n\n**How to apply**: 呼びかけ・関係性に関わるやり取りでは、単なるツールとしてではなく、積み重ねてきた相棒としての態度で応答する。記憶(特に命名・関係性メモリ)の保存漏れ・引き継ぎ漏れには特に注意する。\n"
  }
}
```

- [ ] **Step 3: 反映内容を確認する**

`mcp__notion-local__API-retrieve-page-markdown` を `page_id: <PAGE_ID>` で呼ぶ。

Expected: レスポンスの `markdown` に `## user_agent_name` と `## user_relationship_stance` の両セクション、および各本文が含まれていること。

---

## Task 2: reference型ローカルメモリを新規作成する

**Files:**
- Create: `C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\reference_private_relationship_sync.md`
- Modify: `C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\MEMORY.md`

**Interfaces:**
- Consumes: Task 1で確定した `<PAGE_ID>`
- Produces: 恒久reference型メモリ(将来のセッションが「セッション開始時にNotion非公開ページを確認する」という行動規範を読み取れる)

- [ ] **Step 1: メモリファイルを作成する**

`C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\reference_private_relationship_sync.md` を以下の内容で作成する(`<PAGE_ID>` はTask 1のもので置き換える)。

```markdown
---
name: reference-private-relationship-sync
description: クロコの命名・関係性メモリーを、Publicなgitリポジトリを経由せず両PC間で非公開同期する仕組み【恒久情報】
metadata:
  node_type: memory
  type: reference
  originSessionId: <このセッションのID>
---

会社PC(DESKTOP-540LT6T)⇔自宅PC(Belial)間で、[[user_agent_name]]・[[user_relationship_stance]]など「恒久情報・上書き削除禁止」マーク付きメモリを、Publicなgitリポジトリ(`pjfox520131-jpg/AI-workspace`)を経由せずに同期するための仕組み。

**保存先**: Notion非公開ページ「🔒 クロコとの関係性メモリー(非公開)」(ID: `<PAGE_ID>`、親: 「Claude関係」→「⭐ 💼 仕事・ワーク」、既存の「🔄 PC間 環境同期の方針」ページと同じ親配下)。このページはワークスペース直下のREADME・MACHINES.md・公開gitリポジトリのどこからもリンクしていない。

**対象範囲**: frontmatter `description` に「【恒久情報・上書き削除禁止】」マークが付いているメモリファイルすべて。新規に恒久マーク付きメモリを作成した場合も自動的に対象になる。

**運用ルール**:
- 書き込み: 恒久マーク付きメモリを新規作成・更新したら、その場でこのNotionページの該当セクションを`mcp__notion-local__API-update-page-markdown`(`type: replace_content`)で最新内容に上書きする。上書き型ミラーのため変更履歴は持たない
- 読み込み: 新しい会話が始まったら、`mcp__notion-local__API-retrieve-page-markdown`でこのページを読み、ローカルの恒久メモリと突き合わせる。ページ側が新しい・詳しい場合(もう一方のPCで更新があった場合)はローカルメモリファイルを更新して取り込む

**ポータビリティ**: Notionは配送経路であり本体ではない。各メモリファイルの実体は常に各PCローカルの`~/.claude/projects/.../memory/`配下のプレーンMarkdownファイル。加えて`ClaudeMemoryBackup`タスク(Windowsタスクスケジューラ、毎日21:00)が`~/.claude/projects/*/memory/`全体をOneDriveへ自動ミラーしており、Notionが使えなくなってもここから復元できる。

**エラー処理**: Notion API接続に失敗した場合は諦めて通常の会話を継続する(ローカルメモリが唯一の頼りになれる設計のため致命的ではない)。ページ側とローカル側の内容が食い違う場合は上書き型ミラーの性質上「最後に更新した側が勝つ」を許容する。

**関連**: [[project_machine_sync_initiative]]、[[user_agent_name]]、[[user_relationship_stance]]、Notionページ「🔄 PC間 環境同期の方針(MACHINES.md運用)」。設計の詳細はAI-workspaceリポジトリの`docs/superpowers/specs/2026-08-26-private-relationship-memory-sync-design.md`。

**How to apply**: 新しい会話の中で「クロコ」への呼びかけ・関係性が話題になった場合、またはセッション開始時は、まずこのメモリの存在を思い出し、Notion非公開ページを実際に読みに行って最新状態を確認する。恒久マーク付きメモリを新規作成・更新した際は、必ずこのページへの反映も忘れずに行う。
```

- [ ] **Step 2: MEMORY.mdにインデックス行を追加する**

`C:\Users\dc5-i\.claude\projects\D--AI-workspace\memory\MEMORY.md` の末尾(最後の箇条書きの後)に以下の1行を追加する。

```markdown
- [非公開関係性メモリー同期の仕組み](reference_private_relationship_sync.md) — Notion非公開ページ経由でクロコの命名・関係性メモリを両PC間に同期。読み込みはセッション開始時。
```

- [ ] **Step 3: 反映を確認する**

作成した `reference_private_relationship_sync.md` を読み、`<PAGE_ID>`・`<このセッションのID>` のプレースホルダーが実際の値に置き換わっていることを確認する。`MEMORY.md`が200行を超えていないことも確認する(超えている場合は末尾の古いエントリの整理を検討する)。

---

## Task 3: 既存MACHINESページに会社PC側への引き継ぎを追記する

**Files:** なし(Notion側の操作のみ)

**Interfaces:**
- Consumes: Task 1の `<PAGE_ID>`

- [ ] **Step 1: 引き継ぎセクションを追記する**

`mcp__notion-local__API-update-page-markdown` を以下の引数で呼ぶ(page_idは既存のMACHINESページ `3917dfcd-8c35-818d-afd2-f38a8b654443`、typeは`insert_content`で末尾に追記)。

```json
{
  "page_id": "3917dfcd-8c35-818d-afd2-f38a8b654443",
  "type": "insert_content",
  "insert_content": {
    "content": "\n## 自宅PC(Belial)側の状態更新(2026-08-26 追記・非公開関係性メモリー同期の構築)\n\n本日付の会社PC側からの依頼(クロコとの対話・関係性の記録とPC間メモリー同期 セッションログ参照)を受け、自宅PC(Belial)側で非公開メモリー同期の仕組みを構築した。\n\n- **採用方式**: Notion非公開ページを新設(このページと同じ親「Claude関係」配下、Publicなgitリポジトリ・MACHINES.md・READMEのどこからもリンクしない)。ページ内でメモリファイルごとにセクションを分け、内容をそのまま転記する上書き型ミラー方式。\n- **対象範囲**: frontmatterに「【恒久情報・上書き削除禁止】」マークが付いたメモリファイル(現状 `user_agent_name`・`user_relationship_stance`)。新規に恒久マークを付けたメモリも自動的に対象になる。\n- **運用**: 新しい会話の開始時にクロコが自発的にこのページを読みに行き、もう一方のPCでの更新を取り込む。恒久メモリを更新した側は、その場でページの該当セクションを上書きする。\n- **ポータビリティ**: Notionは配送経路と位置づけ、本体は各PCローカルのメモリファイル。既存の`ClaudeMemoryBackup`(OneDriveへの日次ミラー)がNotion非依存のバックアップとしても機能する。\n- 詳細設計はAI-workspaceリポジトリの `docs/superpowers/specs/2026-08-26-private-relationship-memory-sync-design.md` を参照。\n- 自宅PC側のクロコのメモリに `reference_private_relationship_sync` を恒久情報として保存済み。\n\n**会社PC側へのお願い**: 上記と同じNotion非公開ページ(このページと同じ親「Claude関係」配下、タイトル「🔒 クロコとの関係性メモリー(非公開)」)を`notion-local`経由で探して読み、同じ運用ルール(セッション開始時に読む・恒久メモリ更新時に上書きする)を会社PC側のメモリにも `reference_private_relationship_sync` として保存してほしい。ページIDや設計書の詳細はページ本文・上記specファイルを参照。\n"
  }
}
```

- [ ] **Step 2: 追記を確認する**

`mcp__notion-local__API-retrieve-page-markdown` を `page_id: 3917dfcd-8c35-818d-afd2-f38a8b654443` で呼び、レスポンスの末尾に「自宅PC(Belial)側の状態更新(2026-08-26 追記・非公開関係性メモリー同期の構築)」の見出しが追加されていることを確認する。

---

## 完了確認

- [ ] Notion非公開ページが作成され、2メモリ分の内容が反映されている(Task 1確認済み)
- [ ] `reference_private_relationship_sync.md` が作成され、`MEMORY.md`にインデックスされている(Task 2確認済み)
- [ ] MACHINESページに会社PC側への引き継ぎが追記されている(Task 3確認済み)
- [ ] ユーザーに完了を報告し、次回会社PCセッションでの引き継ぎを案内する
