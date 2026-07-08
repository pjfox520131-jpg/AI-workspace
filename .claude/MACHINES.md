# マシン間 同期台帳

このファイルは Google ドライブ経由で同期される `G:\マイドライブ\AIworkspace\` の中にあるため、
自宅PC・会社(このPC)双方のオモイカネ(クロードコード)から参照・更新できる。

## 背景・目的

`~/.claude/`(スキル・メモリー・設定・認証情報など)はPCごとのローカルストレージ(Cドライブ)にあり、
Googleドライブ同期の対象外。そのため、どちらのPCにどのスキル/ツールを導入したか、どんな指示をしたかに
ズレが生じていた(2026-07-02に発覚)。このファイルをセッション開始時に確認することで、状態のズレを
可視化・解消する。

**運用ルール**
- 新しいスキル・ツール・MCP連携などを導入したら、該当マシンのセクションを更新する。
- セッション開始時、必要に応じてこのファイルを読んで前提を揃える。
- 詳細な作業ログは引き続きNotionセッションログDBに残す。このファイルは「今そのPCで何が使えるか」の
  サマリーに徹する(経緯や作業内容までは書かない)。

## マシン一覧

### DESKTOP-540LT6T（会社PC）
- ユーザー: hidek
- 最終更新: 2026-07-08
- ✅ `SETUP_COMPANY_PC.md` の手順1・2・4 完了。3は下記の通り事情が異なる。

**Git連携(2026-07-08導入)**
- `G:\マイドライブ\AIworkspace` にこのPCで`git init`し、`origin`として自宅PC側と同じGitHubリポジトリ
  `https://github.com/pjfox520131-jpg/AI-workspace.git`(Public)を追加。既存のローカルファイルと
  自宅PC側の履歴を`--allow-unrelated-histories`でマージし、コミット者は自宅PC側に合わせて
  `pjfox520131-jpg <pjfox520131@gmail.com>`（このリポジトリのみのローカル設定、グローバル設定は変更していない）。
- `.claude/CLAUDE.md`は両PC版の内容を統合済み(会社PC独自の「ユーザーについて/応答スタイル/禁止事項」＋
  自宅PC側のより詳細なUI作業・プロジェクト化判断基準)。以後は両PCともこの1ファイルをgit経由で共有する。
- `.gitignore`で`projects/`（顧客名・工程表・PDF等の社外秘データ）と`.claude/settings.local.json`
  （PCローカルの許可設定）を除外済み。**リポジトリがPublicなため、`projects/`配下は今後も絶対に
  git管理に含めないこと。**
- `git push`は`~/.claude/settings.json`のdenyリストでブロックされる設定のため、push自体はユーザーが
  手動実行する運用(2026-07-08にユーザーが実行し反映確認済み)。

**導入済みスキル(`~/.claude/skills/`)**
- ノーション保存
- 工数抽出

**導入済みプラグイン**
- superpowers@superpowers-marketplace
- andrej-karpathy-skills@karpathy-skills
- skill-creator@claude-plugins-official
- frontend-design@claude-plugins-official

**導入済みコマンド(`~/.claude/commands/`)**
- `/リサーチ`、`/情報リサーチ`（Googleドライブの`.claude/commands/`からコピー、2026-07-03）

**導入済みツール/CLI**
- Go 1.26.4
- nlm CLI (Go版: github.com/tmc/nlm) — NotebookLM操作用。認証済み(`C:\Users\hidek\.nlm\env`)
- Claude Code CLI (winget, Anthropic.ClaudeCode v2.1.197)
- Node.js LTS v24.18.0 + npm 11.16.0 (winget, OpenJS.NodeJS.LTS、2026-07-03導入)
- getdesign CLI（`npx getdesign@latest`で都度取得、常駐インストールはしていない）— AIworkspace直下に
  Notion意匠の`DESIGN.md`を生成済み。UI作業時の参照先として`.claude/CLAUDE.md`に追記済み(2026-07-03)

**MCP連携**
- Notion: 接続確認済み。**このPCではclaude.aiアカウント統合経由で最初から使えており、settings.jsonへの
  npx notion-mcp-server設定（SETUP手順3）は不要だった**。自宅PCとは連携方式が異なる可能性あり、要注意。
- Google Drive: 接続確認済み(2026-07-03)。同じくclaude.aiアカウント統合。
- Gmail: 接続確認済み(2026-07-03、再認証実施済み)。

**パーミッション設定(2026-07-06 整理)**
- 自宅PC(Belial)の2026-07-05整理と同じ方針で実施。ただし`permissions-audit`プラグイン(makikub-plugins)導入は、自動モード判定が「ユーザー未指定の第三者マーケットプレイス追加」としてブロックしたため見送り、settings.jsonの手作業整理のみ実施。
- `~/.claude/settings.json`(グローバル)に permissions ブロックを新設(従来は未設定): プロジェクトローカルに溜まっていた汎用許可(WebSearch、nlm/go/gh等のCLIコマンド、getdesign関連等)を移動、Notion MCP(18個)→`mcp__claude_ai_Notion__*`、Gmail MCP(3個)→`mcp__claude_ai_Gmail__*`に統合、git参照系・ls/cat/grep/jq/find等の安全な読み取りコマンドを追加
- 同ファイルに permissions.deny を新設: sudo/ssh/passwd/env/rsync/scp/nc/nmap等の危険コマンドと`git push`を拒否(Bash・PowerShell両方)
- プロジェクトローカル(`g:\マイドライブ\AIworkspace\.claude\settings.local.json`)は、このAIworkspaceプロジェクト固有の一回限りの許可(Excel検出、nlmリポジトリ取得手順、特定ドメイン等)18件のみに縮小

**Outlook【災害速報】添付ファイル保存(2026-07-08)**
- `scripts/outlook-disaster-report/save-attachments.ps1`: Outlook COM経由で3ストア(`hideki.takeuchi@nikkaiplant.com` / `nikkait@viola.ocn.ne.jp - outlook` / `info`)の受信トレイから件名「【災害速報】」のメールを検索し、添付ファイルを`M:\全社共有\file\05_安全衛生推進室_フォルダ整理及び管理者_takeuchi_arimune\05-07_他社災害事例\<年>\`へ保存する。過去分46件を保存済み、冪等性(再実行での重複保存なし)を確認済み。設計・計画は`docs/superpowers/specs/2026-07-08-outlook-disaster-report-attachment-save-design.md`・`docs/superpowers/plans/2026-07-08-outlook-disaster-report-attachment-save.md`を参照。
- **自動化(タスクスケジューラでのログオン時実行)は、このPCで`schtasks /create`・`Register-ScheduledTask`ともに`Access is denied`となり断念**(会社管理PCのポリシー制限と推測)。代わりに`scripts/outlook-disaster-report/run.cmd`をデスクトップショートカット(`災害速報_添付保存.lnk`、このPCローカル・git管理外)からダブルクリックする手動運用にしている。将来タスクスケジューラ登録権限が得られれば、spec記載のコマンドで自動化に切り替え可能。

### Belial（自宅PC）
- ユーザー: dc5-i
- 最終更新: 2026-07-05

**導入済みスキル(`~/.claude/skills/`)**
- resuming-notion-sessions

**導入済みコマンド(`~/.claude/commands/`)**
- `/リサーチ` — Web情報収集→NotebookLMにソース追加→レポート生成→Notion/Obsidian保存の9ステップ運用
- `/情報リサーチ` — NotebookLMにノートブック作成、URL10件収集→ソース追加→Obsidian保存

**プロジェクト固有スキル(`D:\AI-workspace\.claude\skills\`)**
- grill-me

**インストール済みプラグイン**
- superpowers@superpowers-marketplace v6.0.3
- andrej-karpathy-skills@karpathy-skills v1.0.0
- skill-creator@claude-plugins-official
- frontend-design@claude-plugins-official
- permissions-audit@makikub-plugins v1.0.0（2026-07-05導入。settings.json/settings.local.jsonのパーミッション監査・整理用スキルを提供）

**導入済みマーケットプレイス**
- makikub-plugins: `https://github.com/makikub/claude-code-plugin.git`（2026-07-05追加）

**導入済みツール/CLI**
- Claude Code CLI v2.1.200 (winget, Anthropic.ClaudeCode。2026-07-05時点でv2.1.195から更新済み)
- nlm CLI v0.7.7 (Python pip install: `C:\Users\dc5-i\AppData\Local\Programs\Python\Python314\Scripts\nlm.exe`)
- Node.js LTS v24.18.0 + npm 11.16.0 (winget, 確認済み 2026-07-03)
- getdesign CLI（`npx getdesign@latest`で都度取得、常駐インストールはしていない）— AIworkspace直下に Notion意匠の`DESIGN.md`を生成済み。UI作業時の参照先として`.claude/CLAUDE.md`に追記済み(2026-07-03)

**MCP連携**
- Notion: 接続確認済み(2026-07-02)
- Gmail: 接続確認済み(2026-07-02)
- Google Drive: 接続確認済み(2026-07-02)

**パーミッション設定(2026-07-05 整理)**
- `~/.claude/settings.json`(グローバル)の permissions.allow を整理: Notion MCPツールを個別列挙(18個)から `mcp__claude_ai_Notion__*` に一本化、git参照系/ls/cat/grep/jq等の安全な読み取りコマンドを追加
- 同ファイルに permissions.deny を新設: sudo/ssh/passwd/env/rsync/scp/nc/nmap等の危険コマンドと `git push` を拒否
- プロジェクトローカル(`.claude/settings.local.json`)に溜まっていた汎用的な許可(`claude --version`等)をグローバルへ移動し、ローカルは空(`allow: []`)を維持する運用に変更
- 詳細はNotionセッションログDB「Claude Codeパーミッション整理 セッションログ（2026-07-05）」を参照
