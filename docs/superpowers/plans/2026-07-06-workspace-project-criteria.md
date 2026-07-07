# 作業のプロジェクト化判断基準 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 雑談から実装になし崩し的に進む前に、判断基準への該当を検知して能動的にプロジェクト化を確認する振る舞いを、プロジェクトCLAUDE.mdとメモリに明文化する。

**Architecture:** コード変更ではなくドキュメント変更のみ。(1) `d:\AI\workspace\.claude\CLAUDE.md` に判断基準・振る舞い・置き場所ルールを追記し、(2) ユーザーのメモリディレクトリにfeedbackメモリを1件追加してMEMORY.mdの索引を更新する。自動テストは対象外。「テスト」は書いた内容を読み返して設計書と整合しているかの目視確認とする。

**Tech Stack:** Markdown

## Global Constraints

- 追記するCLAUDE.mdの文面は `docs/superpowers/specs/2026-07-06-workspace-project-criteria-design.md` の「判断基準」「振る舞い」「専用の置き場所の基準」の内容と矛盾しないこと
- メモリファイルは `C:\Users\dc5-i\.claude\projects\d--AI-workspace\memory\` 配下のfrontmatter形式に従うこと(`name`, `description`, `metadata.type`)

---

### Task 1: CLAUDE.mdに判断基準を追記する

**Files:**
- Modify: `d:\AI\workspace\.claude\CLAUDE.md`

**Interfaces:**
- Consumes: なし(既存ファイルへの追記)
- Produces: プロジェクトCLAUDE.mdの新セクション「作業のプロジェクト化判断基準」。以降のセッションで私(クロコ)がこの内容を読み込んで振る舞いに反映する

- [ ] **Step 1: 現在のCLAUDE.md全文を読む**

読み込んで、既存の「UI・フロントエンド作業」セクションの後ろに新セクションを追加できることを確認する。

- [ ] **Step 2: 新セクションを追記する**

`d:\AI\workspace\.claude\CLAUDE.md` の末尾に以下を追記する。

```markdown

## 作業のプロジェクト化判断基準

雑談的な相談(「こんなことできないかな」)からそのまま実装に進んでしまう前に、以下いずれかに該当したら一度立ち止まり、「プロジェクト化しますか?」とユーザーに確認する。判断材料が出揃うのを待たず、該当に気づいた最初の瞬間に確認する。

1. **規模**: 複数ファイル、または複数セッションにまたがりそうな作業量
2. **資産性**: 使い捨てではなく、後で見返す・再利用する・成果物として残したいもの
3. **曖昧性**: 目的や仕様がまだ固まっておらず、複数の選択肢から設計判断が必要
4. **雑談→実装の切り替わり**: 「こんなことできないかな」の相談から、気づけば実装の話に移っている

「はい」なら `superpowers:brainstorming` を起動し、下記の置き場所基準に従って専用の場所を用意した上でspec→planプロセスに乗せる。「いいえ、このまま」なら会話・実装をそのまま継続する(強制はしない)。一度断られても、規模が想定より大きくなるなど再度基準に触れたら改めて確認する。

**専用の置き場所の基準:**
- 独立した成果物(ノート群・アプリ等)を作る場合 → ワークスペース直下に新しいフォルダを作成する
- 既存の仕組みの拡張(スキル追加、ワークフロー改善など)である場合 → 新規フォルダは作らず `docs/superpowers/plans` / `specs` にspec・planを残すのみとする

詳細設計: `docs/superpowers/specs/2026-07-06-workspace-project-criteria-design.md`
```

- [ ] **Step 3: 内容を読み返して確認する**

`d:\AI\workspace\.claude\CLAUDE.md` を読み返し、以下を目視確認する:
- 既存の「UI・フロントエンド作業」セクションが変更されず残っていること
- 新セクションの判断基準4項目が設計書の文面と一致していること
- 詳細設計へのパスが正しいこと

- [ ] **Step 4: コミットする**

```bash
cd "d:/AI/workspace"
git add .claude/CLAUDE.md
git commit -m "$(cat <<'EOF'
docs: 作業のプロジェクト化判断基準をCLAUDE.mdに追記

雑談から実装になし崩し的に進む前に、判断基準への該当時は
プロジェクト化を確認する振る舞いルールを明文化した。

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 2: feedbackメモリを追加しMEMORY.mdを更新する

**Files:**
- Create: `C:\Users\dc5-i\.claude\projects\d--AI-workspace\memory\feedback_project_criteria.md`
- Modify: `C:\Users\dc5-i\.claude\projects\d--AI-workspace\memory\MEMORY.md`

**Interfaces:**
- Consumes: なし
- Produces: 以降のセッション(他プロジェクトを含む)で読み込まれるfeedbackメモリ `feedback_project_criteria`。`[[feedback_session_wrapup]]` からのリンク関係を持つ

- [ ] **Step 1: メモリファイルを作成する**

`C:\Users\dc5-i\.claude\projects\d--AI-workspace\memory\feedback_project_criteria.md` を新規作成する。

```markdown
---
name: feedback-project-criteria
description: 雑談から実装になし崩し的に進む前に、基準該当時は能動的にプロジェクト化を確認する
metadata:
  type: feedback
---

雑談的な相談(「こんなことできないかな」)からそのまま実装まで進めず、以下いずれかに該当したら一度立ち止まり「プロジェクト化しますか?」と確認する: (1)複数ファイル・複数セッションにまたがる規模、(2)後で見返す・再利用する資産性、(3)設計判断が必要な曖昧性、(4)雑談から実装への切り替わり自体。判断材料が出揃うのを待たず、該当に気づいた最初の瞬間に確認する。

**Why:** ユーザーは雑談のノリでそのまま実装に進めてしまいがちで、後から何を作ったか・何を検討していたか追いにくくなる懸念があった。[[feedback_session_wrapup]] と同系統の、能動的に区切りを提案する振る舞い。

**How to apply:** AI-workspaceでの詳細ルール(置き場所基準など)は `d:\AI\workspace\.claude\CLAUDE.md` に明文化済み。他プロジェクトでも「雑談→実装」の切り替わりに気づいたら、同じ姿勢で一度確認を入れる。
```

- [ ] **Step 2: MEMORY.mdの索引に1行追加する**

`C:\Users\dc5-i\.claude\projects\d--AI-workspace\memory\MEMORY.md` の既存の索引末尾(`worktreeはmainから分岐する`の行の後)に以下の1行を追加する。

```markdown
- [プロジェクト化の判断基準](feedback_project_criteria.md) — 雑談→実装の切り替わり等4基準に該当したら能動的に確認。詳細はAI-workspaceのCLAUDE.md参照。
```

- [ ] **Step 3: 内容を読み返して確認する**

作成した `feedback_project_criteria.md` のfrontmatterが他のメモリファイル(例: `feedback_session_wrapup.md`)と同じ形式になっていること、`MEMORY.md` の追加行が150文字程度に収まっていることを確認する。

メモリディレクトリはgit管理下ではないため、コミットは不要。

---

## 完了確認

- [ ] `d:\AI\workspace\.claude\CLAUDE.md` に新セクションが追加され、コミットされている
- [ ] `feedback_project_criteria.md` が作成され、`MEMORY.md` に索引されている
- [ ] 次回以降のセッションで、雑談から実装に切り替わる場面があれば、この基準に基づいて確認を行う
