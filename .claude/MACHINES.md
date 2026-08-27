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
- 最終更新: 2026-08-06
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
- Notion ローカルMCP(`notion-local`, `npx -y @notionhq/notion-mcp-server`): 2026-08-06導入。自宅PC(Belial)が
  2026-08-04に作成したIntegration Tokenを使い回して`claude mcp add`で登録(NOTION_TOKEN環境変数)、
  `claude mcp list`で✔ Connected確認済み。API疎通テスト(get-self等)は新規MCPサーバーがセッション再起動後
  でないとツールとして読み込まれないため未実施、次回セッションで確認予定。上記claude.ai経由のNotionとは
  別の独立した接続として併存。
- Google Drive: 接続確認済み(2026-07-03)。同じくclaude.aiアカウント統合。
- Gmail: 接続確認済み(2026-07-03、再認証実施済み)。

**音声読み上げ(claude-voice)は対象外(2026-08-25)**
自宅PC(Belial)が2026-08-06に開発したVOICEVOX読み上げ連携(claude-voice、Stopフック経由)は、
会社PC(このPC)には導入しない方針をユーザーが明示。会社環境のため音声出力は不要。
今後MACHINES.md/Notion同期ページの差分チェックで「自宅PC側のclaude-voiceが未同期」と検出しても、
これは意図的な対象外であり同期を促す必要はない。

**パーミッション設定(2026-07-06 整理)**
- 自宅PC(Belial)の2026-07-05整理と同じ方針で実施。ただし`permissions-audit`プラグイン(makikub-plugins)導入は、自動モード判定が「ユーザー未指定の第三者マーケットプレイス追加」としてブロックしたため見送り、settings.jsonの手作業整理のみ実施。
- `~/.claude/settings.json`(グローバル)に permissions ブロックを新設(従来は未設定): プロジェクトローカルに溜まっていた汎用許可(WebSearch、nlm/go/gh等のCLIコマンド、getdesign関連等)を移動、Notion MCP(18個)→`mcp__claude_ai_Notion__*`、Gmail MCP(3個)→`mcp__claude_ai_Gmail__*`に統合、git参照系・ls/cat/grep/jq/find等の安全な読み取りコマンドを追加
- 同ファイルに permissions.deny を新設: sudo/ssh/passwd/env/rsync/scp/nc/nmap等の危険コマンドと`git push`を拒否(Bash・PowerShell両方)
- プロジェクトローカル(`g:\マイドライブ\AIworkspace\.claude\settings.local.json`)は、このAIworkspaceプロジェクト固有の一回限りの許可(Excel検出、nlmリポジトリ取得手順、特定ドメイン等)18件のみに縮小

**Outlook【災害速報】添付ファイル保存 — 既存VBAマクロが正、新規PowerShell版は撤回(2026-07-08)**
- **正の仕組みはOutlook VBAマクロ**: `ThisOutlookSession`に実装済みの`Application_NewMailEx`イベントで、件名「災害速報」(括弧なし)かつ差出人が特定のkobelco担当者のメールを検知し、添付PDFを`C:\Users\hidek\Documents\他社災害事例`へ`yyyyMMdd_元名.pdf`形式で自動保存する(Outlook起動中は常時稼働、PNG除外、同名は`_1`連番)。2025-07-01から現在まで継続稼働中(2025年当初はOneDriveの容量問題でローカル保存に切替済み)。詳細は2026-07-01付Notionセッションログ「Outlook 災害速報メール 添付自動保存」参照。
- **2026-07-08、上記の存在を把握しないまま同じ依頼が来て、別方式(PowerShell + `M:\全社共有\...\05-07_他社災害事例\<年>\`への保存、`scripts/outlook-disaster-report/`)を新規構築してしまった。** 判明後、ユーザー判断で「ローカルDocumentsを正とし、M:ドライブ版の仕組みは削除」となった。
  - `scripts/outlook-disaster-report/`配下のスクリプト一式・run.cmd・デスクトップショートカット(`災害速報_添付保存.lnk`)は削除済み
  - **M:ドライブへ保存した46件のファイルはユーザーの指示によりそのまま残置**(削除していない)。今後はここへの新規保存は行われない(仕組みを撤去したため)
  - 設計・計画書(`docs/superpowers/specs/2026-07-08-...`・`docs/superpowers/plans/2026-07-08-...`)は経緯記録として残している
- **教訓**: 同種の依頼を受けたら、まずNotionセッションログDB(`カテゴリ`=メール自動化、`関連プロジェクト`)を検索し、既存の仕組みがないか確認してから着手すること。[[notion-session-log]]参照。

**✅ クロコの関係性メモリーの非公開PC間同期(2026-08-26、自宅PC側が構築・会社PC側で受領確認済み)**
命名・関係性の恒久メモリ([[user_agent_naming]]・[[user_relationship_stance]])は、Notion非公開ページ「🔒 クロコとの関係性メモリー(非公開)」(https://app.notion.com/p/3c87dfcd8c358116b74ce76fed0e9997、Publicなgit/MACHINES.md/READMEからはリンクしない)経由で同期する運用になった。セッション開始時に読みに行き、恒久メモリ更新時はページも上書きする。会社PC側はこのメモリを`reference_private_relationship_sync`として保存済み。詳細設計(`docs/superpowers/specs/2026-08-26-private-relationship-memory-sync-design.md`)は2026-08-28に会社PC側でmerge済み。

### Belial（自宅PC）
- ユーザー: dc5-i
- 最終更新: 2026-08-27

**導入済みスキル(`~/.claude/skills/`)**
- resuming-notion-sessions

**導入済みコマンド(`~/.claude/commands/`)**
- `/リサーチ` — Web情報収集→NotebookLMにソース追加→レポート生成→Notion/Obsidian保存の9ステップ運用
- `/情報リサーチ` — NotebookLMにノートブック作成、URL10件収集→ソース追加→Obsidian保存

**プロジェクト固有スキル(`D:\AI-workspace\.claude\skills\`)**
- grill-me
- ref-to-art（2026-07-05導入。参考画像を集めてComfyUIで絵を生成）
- sf6-replay-review（2026-07-12導入。SF6リプレイ動画をffmpegで分析し`sf6/reviews/`にMarkdown保存）

**音声読み上げ(claude-voice、2026-08-06導入)**
VOICEVOX APIでClaude応答を読み上げるStopフック連携。自宅PC限定機能として運用(会社PCは対象外と明示済み、上記「DESKTOP-540LT6T」セクション参照)。`claude-voice/.enabled`ファイルの有無でON/OFF切替。

**クロコの関係性メモリー非公開同期(2026-08-26構築、会社PC側で受領確認済み)**
Notion非公開ページ「🔒 クロコとの関係性メモリー(非公開)」経由で命名・関係性の恒久メモリを両PC間同期。詳細はこのファイルの会社PCセクション、または設計書`docs/superpowers/specs/2026-08-26-private-relationship-memory-sync-design.md`参照。

**✅ git同期状況(2026-08-28 会社PC側追記)**
2026-08-27時点でBelial側に溜まっていた未pushコミット(非公開メモリ同期設計書・claude-voice実装・sf6-replay-reviewスキル・photo-dedupツール・sekou-youryoプロジェクト等、53件)が`origin/main`にpush済みであることを会社PC側で確認し、`git merge origin/main`でローカルmainに取り込んだ(衝突なし)。会社PC独自の21件(施工要領書・安全衛生活動計画・Outlook添付保存等)と合わせて、ローカルmainは現時点で`origin/main`より22コミット進んでいる状態。`git push`は会社PC側denyリストの対象のため、ユーザーの手動実行待ち。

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
- Notion: 接続確認済み(2026-07-02、claude.aiアカウント統合経由)
- Notion ローカルMCP(`notion-local`, `npx -y @notionhq/notion-mcp-server`): 2026-08-04導入・動作確認済み(API-get-self/API-post-search/API-post-pageで疎通確認)。上記claude.ai経由のNotionとは別の独立した接続として併存
- Gmail: 接続確認済み(2026-07-02)
- Google Drive: 接続確認済み(2026-07-02)

**パーミッション設定(2026-07-05 整理)**
- `~/.claude/settings.json`(グローバル)の permissions.allow を整理: Notion MCPツールを個別列挙(18個)から `mcp__claude_ai_Notion__*` に一本化、git参照系/ls/cat/grep/jq等の安全な読み取りコマンドを追加
- 同ファイルに permissions.deny を新設: sudo/ssh/passwd/env/rsync/scp/nc/nmap等の危険コマンドと `git push` を拒否
- プロジェクトローカル(`.claude/settings.local.json`)に溜まっていた汎用的な許可(`claude --version`等)をグローバルへ移動し、ローカルは空(`allow: []`)を維持する運用に変更
- 詳細はNotionセッションログDB「Claude Codeパーミッション整理 セッションログ（2026-07-05）」を参照
