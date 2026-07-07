# Notionホーム作成計画 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Notionワークスペースの散在したページを整理し、①案件メモ専用データベースへの集約と、②全体を一元管理する
ホームダッシュボードの構築を行う。

**Architecture:** Notion MCPツール（`mcp__claude_ai_Notion__*`）を使い、(1)新規「案件メモ」データベースを作成して
既存の施工メモページをそこに移行、(2)既存のトップレベル「ホーム」ページを再構築し、案件メモDB・マイタスクDBへの
リンクドビューとページナビゲーションを配置する。コードやテストは存在しないため、各タスクの検証は
`notion-fetch` / `notion-query-data-sources` によるNotion側の状態確認で行う。

**Tech Stack:** Notion（`mcp__claude_ai_Notion__*` MCPツール群）。ローカルのgitリポジトリは存在しないため、
コミットステップはなし。

## 実装時の設計変更（Task 5実行中に判明）

既存トップレベル「ホーム」ページ（`38fcc237fcae4d6b8e22c1c4e2763c13`）はNotion組み込みの
`personal_home_page`特殊ブロックタイプであり、**Notion API経由ではデータベース／リンクドビューを
一切追加できない**ことが判明した（`notion-create-view`が`"Parent block type personal_home_page cannot
contain databases."`で拒否）。ユーザー承認のもと、Task 5以降は「ホーム」ページの代わりに新規作成した
通常ページ「🏠 ダッシュボード」（`3927dfcd8c3581e59561e280c9e4314d`、ワークスペース直下・作成済み）を
対象とする。以降のタスクで「ホーム」ページIDへの言及は全て「🏠 ダッシュボード」ページ
（`3927dfcd8c3581e59561e280c9e4314d`）に読み替える。「起動時に開くページ」設定は通常ページでも指定可能
なため、UX上の支障はない。既存「ホーム」ページの4データベース（マイタスク含む）はそのまま変更せず残置する。

また、「マイタスク」DB（Notion組み込みTasksアプリの特殊DB）はdata source IDがAPI経由で取得できないことも
判明した。取得できる場合はそのままリンクドビューとして埋め込むが、できない場合はマイタスクDBのページへの
通常のページリンク（`<mention-page>`）で代替する。

## Global Constraints

- 対象Notionワークスペースは接続済みの1つのみ。ページ/DB IDは以下のタスク内に確定値として記載済み — 探索は不要。
- 削除操作（`notion-move-pages`での退避や実際のアーカイブ）を行う前に、必ず対象ページの中身を`notion-fetch`で
  再確認し、意図しないデータ（他人が使っている可能性のある未確認コンテンツ）が入っていないことを確かめる。
- プロパティ値が不明な項目（客先名・工期など）は空欄のままにし、推測で埋めない。
- 各タスックの完了確認は`notion-fetch`または`notion-query-data-sources`で行い、その出力をタスク完了の根拠とする。

---

### Task 1: 案件メモDBの新規作成

**Files（Notionエンティティ）:**
- Create: データベース「📋 案件メモ」（親ページ: 「⭐ 💼 仕事・ワーク」 `38a7dfcd8c35810997b6ccf1355ae027`）

**Interfaces:**
- Consumes: 工事案件DBのdata source ID `0e9bacf6-a47d-41f7-a84d-9e8d81f11af7`（リレーション先として使用）
- Produces: 新規「案件メモ」DBのdata source ID（以降のタスクで`<案件メモ_DS_ID>`として参照。Step 1実行後に
  実際のIDへ置き換えること）

- [ ] **Step 1: `notion-create-database`で案件メモDBを作成する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-create-database",
  "input": {
    "parent": { "page_id": "38a7dfcd8c35810997b6ccf1355ae027" },
    "title": "📋 案件メモ",
    "schema": "CREATE TABLE (\"案件名\" TITLE, \"ステータス\" SELECT('進行中':blue, '完了':green, '保留':gray), \"客先名\" RICH_TEXT, \"工期\" DATE, \"関連工事案件\" RELATION('0e9bacf6-a47d-41f7-a84d-9e8d81f11af7'))"
  }
}
```

- [ ] **Step 2: レスポンスから新しいdata source IDを控える**

ツール出力の`<data-source url="collection://...">`からIDを取得し、以降のタスクで`<案件メモ_DS_ID>`として使う。

- [ ] **Step 3: 作成結果を確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "<案件メモ_DS_ID>" }
}
```

期待結果: スキーマに「案件名」(title)・「ステータス」(select: 進行中/完了/保留)・「客先名」(rich_text)・
「工期」(date)・「関連工事案件」(relation)の5プロパティが表示されること。

---

### Task 2: 移行対象ページの最終スキャン

**Files（Notionエンティティ）:**
- Read only: 「⭐ 💼 仕事・ワーク」 `38a7dfcd8c35810997b6ccf1355ae027` とその子ページ全体

**Interfaces:**
- Consumes: Task 1の完了（DBが存在すること）
- Produces: 移行対象ページIDの最終リスト（Task 3で使用）

- [ ] **Step 1: 「⭐ 💼 仕事・ワーク」直下を再取得する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38a7dfcd8c35810997b6ccf1355ae027" }
}
```

- [ ] **Step 2: 既知の移行対象と突き合わせる**

以下は設計書（`docs/specs/2026-07-03-notion-home-design.md`）で確定済みの移行対象。Step 1の出力に
これら以外の「案件らしきページ」（自由記述の現場メモで、会議名・ツール名・DB名でないもの）が
新たに見つかった場合はリストに追加する。判断基準: 客先名・現場名が入ったタイトルで、本文が
作業手順/道工具/搬入計画などの現場作業メモであること。安全会議・見積用ページ・施工要領書プロンプト保管・
Claude関係・見積依頼メール管理DB・工事案件DB・サーバーに繋がらないときは対象外。

確定移行リスト（ページタイトル / ページID）:
1. 品川圧力容器線巻作業 / `3727dfcd8c3580239d41ec2d20558476`
2. 日産自動車追浜CHEF容器更新 / `3897dfcd8c3580f6956eddcadf5eb12b`
3. KRI Dr.CHEF据付工事 / `32c7dfcd8c35800ca96ef5a37e043643`
4. (株)十六興業ロボット改造工事 / `3897dfcd8c358053a25fffe12bf0230d`
5. 日産自動車（株）総合研究所 / `1a17dfcd8c358021889bc0f07b498f56`
6. NitteraMaterials　横浜 / `3337dfcd8c3580488fbaee98626952c6`
7. 三井金属鉱業（株）　大牟田 / `1a17dfcd8c358092ac6ad52fd981b749`
8. ニッカトー / `1a17dfcd8c35808aa0a3cb026a8252e6`
9. 黒木コンポジット / `21b7dfcd8c3580bf97b1c829dc7a1463`
10. はざまふなつ / `3647dfcd8c35800a809ad995bbdf026a`

親ページ（1〜9の親、移行完了後に削除対象）: 「2026年案件別情報」 `38b7dfcd8c3580c8bae5e16618d986c5`

- [ ] **Step 3: 最終リストを確定する**

Step 1で新規発見があれば上記リストに追記し、10件（または追記後の件数）を確定リストとしてTask 3に渡す。

---

### Task 3: 案件ページの移行（親付け替え＋プロパティ設定）

**Files（Notionエンティティ）:**
- Modify: Task 2で確定した各ページ（親を「案件メモ」DBへ付け替え、プロパティを設定）

**Interfaces:**
- Consumes: `<案件メモ_DS_ID>`（Task 1）、移行対象ページIDリスト（Task 2）
- Produces: 「案件メモ」DB内の10件のエントリ

- [ ] **Step 1: 10ページを一括で案件メモDBへ移動する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-move-pages",
  "input": {
    "page_or_database_ids": [
      "3727dfcd8c3580239d41ec2d20558476",
      "3897dfcd8c3580f6956eddcadf5eb12b",
      "32c7dfcd8c35800ca96ef5a37e043643",
      "3897dfcd8c358053a25fffe12bf0230d",
      "1a17dfcd8c358021889bc0f07b498f56",
      "3337dfcd8c3580488fbaee98626952c6",
      "1a17dfcd8c358092ac6ad52fd981b749",
      "1a17dfcd8c35808aa0a3cb026a8252e6",
      "21b7dfcd8c3580bf97b1c829dc7a1463",
      "3647dfcd8c35800a809ad995bbdf026a"
    ],
    "new_parent": { "type": "data_source_id", "data_source_id": "<案件メモ_DS_ID>" }
  }
}
```

Task 2 Step 3で追加ページが見つかった場合は配列に追記してから実行する。

- [ ] **Step 2: 移動結果を確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-query-data-sources",
  "input": {
    "data": {
      "data_source_urls": ["<案件メモ_DS_ID>"],
      "query": "SELECT url, \"案件名\" FROM \"<案件メモ_DS_ID>\""
    }
  }
}
```

期待結果: 10件（追加分があればその件数）のURLと案件名が返ること。

- [ ] **Step 3: 各エントリのステータス・客先名・工期をページ本文から読み取り設定する**

各ページを`notion-fetch`で開いて本文を確認し、わかる範囲でプロパティを更新する。例（日産自動車追浜CHEF容器更新は
本文に工事日「6/30〜7/1」の記載があるため）:

```json
{
  "tool": "mcp__claude_ai_Notion__notion-update-page",
  "input": {
    "page_id": "3897dfcd8c3580f6956eddcadf5eb12b",
    "command": "update_properties",
    "properties": {
      "ステータス": "完了",
      "客先名": "日産自動車株式会社",
      "date:工期:start": "2026-06-30",
      "date:工期:end": "2026-07-01"
    }
  }
}
```

本文に工期・客先名の手がかりがないページ（例: 品川圧力容器線巻作業、はざまふなつなど）は「ステータス」を
「進行中」（本文が未完了の作業メモであれば）または妥当な値に設定し、「客先名」「工期」は空欄のまま残す。
全10件について同様に確認・設定する。ステータスの判断に迷う場合は、本文に「完了」「済み」等の記載がなければ
「進行中」をデフォルトとする。

- [ ] **Step 4: 全件のプロパティ設定を確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-query-data-sources",
  "input": {
    "data": {
      "data_source_urls": ["<案件メモ_DS_ID>"],
      "query": "SELECT \"案件名\", \"ステータス\", \"客先名\", \"date:工期:start\" FROM \"<案件メモ_DS_ID>\""
    }
  }
}
```

期待結果: 全件に「ステータス」が設定されていること（客先名・工期は空欄可）。

---

### Task 4: 旧ページのクリーンアップ

**Files（Notionエンティティ）:**
- Delete: 「2026年案件別情報」 `38b7dfcd8c3580c8bae5e16618d986c5`

**Interfaces:**
- Consumes: Task 3完了（対象9ページが「2026年案件別情報」から移動済みであること）

- [ ] **Step 1: 「2026年案件別情報」が空になっていることを確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38b7dfcd8c3580c8bae5e16618d986c5" }
}
```

期待結果: `<content>`内に子ページが残っていないこと（Task 2で追加発見したページを移し忘れていないか確認）。

- [ ] **Step 2: 空であることを確認できたら、ページをアーカイブ（削除）する**

Notion MCPには直接的な削除ツールがないため、`notion-move-pages`でワークスペース直下の非表示領域へ移すのではなく、
ユーザーに最終確認を取った上でNotion UI上から手動削除するか、`notion-update-page`の`update_verification`等では
削除できない点に注意。**このステップは実装時にユーザーへ「削除してよいか」を一度確認してから実施する**
（設計書では削除許可は得ているが、実際に空になった内容を見せた上で最終確認するのが安全）。

---

### Task 5: ホーム画面のヘッダー・進行中案件セクション構築

**Files（Notionエンティティ）:**
- Modify: 「🏠 ダッシュボード」ページ `3927dfcd8c3581e59561e280c9e4314d`（設計変更によりホームページから変更。上記「実装時の設計変更」参照）

**Interfaces:**
- Consumes: `<案件メモ_DS_ID>`（Task 1〜3で構築済み）

- [ ] **Step 1: ホームページの既存コンテンツを確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38fcc237fcae4d6b8e22c1c4e2763c13" }
}
```

既存の4データベース（inline `8b81b40a-d5ec-445f-b4a8-c98b1f7a085f`、マイタスク `a6da8d8e915a4b52bab2c5f2c8e2d998`、
ホームビュー `c53e7ea28361437bb17302f78a34b902`、inline `2d0e42f3-a76a-43d5-9159-cb0628e7b1e9`）それぞれを
`notion-fetch`で個別に開き、中身にユーザーが入力したデータが無いこと（Notion既定のサンプルデータのみである
こと）を確認する。データが入っている場合は削除せず、ユーザーに扱いを確認する。

- [ ] **Step 2: マイタスク以外の未使用デフォルトDBを削除し、ヘッダー見出しを追加する**

Step 1で「マイタスク」以外が空/未使用と確認できた場合、`replace_content`でページ本文を書き換える
（`allow_deleting_content: true`が必要 — Step 1の確認結果に基づいてのみ実行すること。「マイタスク」DBの
ブロックはこのタイミングでは`new_str`に含めず一旦削除し、Step 3で改めてリンクドビューとして追加し直す）:

```json
{
  "tool": "mcp__claude_ai_Notion__notion-update-page",
  "input": {
    "page_id": "38fcc237fcae4d6b8e22c1c4e2763c13",
    "command": "replace_content",
    "allow_deleting_content": true,
    "new_str": "/today\n\n## 🚧 進行中の案件\n\n## ✅ タスク\n"
  }
}
```

- [ ] **Step 3: 「進行中の案件」リンクドビューを`notion-create-view`で作成する**

`notion-create-view`の`parent_page_id`モードは、UIの「/リンクドビュー」と同じ動作でページ末尾にリンクドビューを
追加する。ステータス=進行中でフィルターしたリスト表示を作成する:

```json
{
  "tool": "mcp__claude_ai_Notion__notion-create-view",
  "input": {
    "parent_page_id": "38fcc237fcae4d6b8e22c1c4e2763c13",
    "data_source_id": "<案件メモ_DS_ID>",
    "name": "進行中の案件",
    "type": "list",
    "configure": "FILTER \"ステータス\" = \"進行中\""
  }
}
```

ページ末尾に追加されるため、Step 4で「## 🚧 進行中の案件」見出しの直後に来るよう`update_content`で
ブロック位置を調整する（`notion://docs/enhanced-markdown-spec`のブロック移動構文に従う）。

- [ ] **Step 4: 「タスク」リンクドビューを`notion-create-view`で作成する**

Step 1で確認した既存「マイタスク」DBのdata source IDを使い、同様にリンクドビューを作成する:

```json
{
  "tool": "mcp__claude_ai_Notion__notion-create-view",
  "input": {
    "parent_page_id": "38fcc237fcae4d6b8e22c1c4e2763c13",
    "data_source_id": "<マイタスクDBのdata_source_id（Step1のnotion-fetch結果から取得）>",
    "name": "タスク",
    "type": "list"
  }
}
```

同様に「## ✅ タスク」見出しの直後に来るよう`update_content`でブロック位置を調整する。

- [ ] **Step 5: 追加後の内容を確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38fcc237fcae4d6b8e22c1c4e2763c13" }
}
```

期待結果: `/today`日付ブロック、「進行中の案件」見出し、案件メモDBへのリンク（またはリンクドビュー）、
「タスク」見出しとマイタスクDBが本文に含まれること。

---

### Task 6: ナビゲーションセクション構築

**Files（Notionエンティティ）:**
- Modify: 「🏠 ダッシュボード」ページ `3927dfcd8c3581e59561e280c9e4314d`（設計変更によりホームページから変更。上記「実装時の設計変更」参照）

**Interfaces:**
- Consumes: Task 5完了（ヘッダー・進行中案件・タスクセクションが存在すること）

- [ ] **Step 1: 「⭐ 🏠 プライベート」配下を再取得し、リンク先の最終リストを確定する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38a7dfcd8c3581e49305e11163b61491" }
}
```

- [ ] **Step 2: ナビゲーションセクションを追記する（`insert_content`で末尾に追加）**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-update-page",
  "input": {
    "page_id": "38fcc237fcae4d6b8e22c1c4e2763c13",
    "command": "insert_content",
    "position": { "type": "end" },
    "content": "## 🧭 ナビゲーション\n\n### 💼 仕事\n<mention-page url=\"https://app.notion.com/p/38a7dfcd8c35810997b6ccf1355ae027\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/3087dfcd8c358025a2a8e528ad68d1ce\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/1a07dfcd8c35805786c2db4f6f67bdab\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/38b7dfcd8c35808bb8d8e1d46d935704\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/38b7dfcd8c3580ea860ccaf16520992d\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/38d7dfcd8c3580a9b0f4d818b6d6b68f\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/38d7dfcd8c3581d4b9eee13913c85042\"></mention-page>\n\n### 🏠 プライベート\n<mention-page url=\"https://app.notion.com/p/3032c49c8fb7411d90a11cbe55bbd8d2\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/3747dfcd8c3580668d89ca19f04cedbb\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/8cdee7a2ff8548c5852326006be2406b\"></mention-page>\n<mention-page url=\"https://app.notion.com/p/38c7dfcd8c3580bc9fb9d10af9ac5d99\"></mention-page>\n"
  }
}
```

「⭐ 💼 仕事・ワーク」自体へのリンクも先頭に含め、Step 1で新たに見つかったプライベート配下のページがあれば
プライベートグループに追記する。`<mention-page>`タグの構文は実装時に
`notion://docs/enhanced-markdown-spec`で最新仕様を確認してから使うこと（Task実施時点の仕様と差異がある場合は
そちらを優先する）。

- [ ] **Step 3: 2カラムレイアウトになっているか確認し、必要ならcolブロックで整形する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38fcc237fcae4d6b8e22c1c4e2763c13" }
}
```

見た目が縦一列で読みにくい場合は、`update_content`で「💼 仕事」と「🏠 プライベート」の2見出しを
2カラムブロック内に収める形へ調整する（Notion Markdown仕様のカラム構文を確認して適用）。

---

### Task 7: 起動設定・最終確認・メモリ更新

**Files（Notionエンティティ）:**
- Notion設定（アプリ内、APIからは操作不可）
- Update: `C:\Users\hidek\.claude\projects\G---------AIworkspace\memory\project_notion_home_design.md`

**Interfaces:**
- Consumes: Task 1〜6完了

- [ ] **Step 1: ユーザーに起動時ページ設定を依頼する**

Notion APIには「起動時に開くページ」を設定するエンドポイントがないため、ユーザー自身にNotionアプリの
「設定 → 通知と設定 → 起動時に開く」からホームページを選択してもらう。あわせてサイドバーのお気に入り
最上部への登録も依頼する。

- [ ] **Step 2: 完成したホームページ全体を最終確認する**

```json
{
  "tool": "mcp__claude_ai_Notion__notion-fetch",
  "input": { "id": "38fcc237fcae4d6b8e22c1c4e2763c13" }
}
```

期待結果: ①日付ヘッダー ②進行中の案件（案件メモDBの進行中フィルター） ③タスク（マイタスクDB）
④ナビゲーション（仕事/プライベート2グループ）の4セクションが全て揃っていること。

- [ ] **Step 3: プロジェクトメモリを更新する**

`project_notion_home_design.md`に実装完了日・最終構成・削除したページ/DBの一覧を追記する
（削除記録は今後同様の整理をする際の参考になる）。

- [ ] **Step 4: ユーザーに完了報告する**

ホームページのURL、案件メモDBのURL、削除したページの一覧を提示し、実際に使ってみての違和感がないか
確認を依頼する。
