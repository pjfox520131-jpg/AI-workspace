# SF6リサーチプロジェクト 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `D:\AI-workspace\sf6\` にトピック別フォルダ構成のSF6ナレッジベースを構築し、既存の `STREET FIGHTER6キャラ対策.md` の内容を分割移行する。

**Architecture:** 既存の1ファイル構成をトピック別フォルダ（matchups/combos/training/fundamentals）に再編成する。ファイル分割はキャラ別・目的別に行い、既存ファイルは移行完了後に削除する。コードは存在しない純粋なMarkdownコンテンツ管理。

**Tech Stack:** Markdown、Git

## Global Constraints

- すべてのファイルは `D:\AI-workspace\sf6\` 配下に配置する
- ファイル名は英小文字・ハイフン区切り（例：`ryu.md`, `match-awareness.md`）
- 移行元ファイル: `D:\AI-workspace\STREET FIGHTER6キャラ対策.md`
- 既存コンテンツは一字一句変更せず移行する（整理・加筆は移行後に別途行う）
- コミットメッセージは日本語

---

## ファイルマップ

### 新規作成ファイル（matchups/）

| ファイル | 移行元行範囲 | キャラ |
|---|---|---|
| `sf6/matchups/ryu.md` | 3〜43行 | リュウ |
| `sf6/matchups/ken.md` | 44〜65行 | ケン |
| `sf6/matchups/akuma.md` | 66〜91行 | 豪鬼 |
| `sf6/matchups/chunli.md` | 92〜114行 | チュンリー |
| `sf6/matchups/elena.md` | 116〜167行 | エレナ |
| `sf6/matchups/mai.md` | 168〜193行 | 舞 |
| `sf6/matchups/terry.md` | 194〜215行 | テリー |
| `sf6/matchups/vega.md` | 216〜235行 | ベガ |
| `sf6/matchups/ed.md` | 236〜266行 | エド |
| `sf6/matchups/aki.md` | 267〜326行 | アキ |
| `sf6/matchups/rashid.md` | 327〜375行 | ラシード |
| `sf6/matchups/cammy.md` | 376〜403行 | キャミィ |
| `sf6/matchups/lily.md` | 404〜426行 | リリー |
| `sf6/matchups/zangief.md` | 427〜470行 | ザンギエフ |
| `sf6/matchups/jp.md` | 471〜501行 | JP |
| `sf6/matchups/marisa.md` | 502〜538行 | マリーザ |
| `sf6/matchups/manon.md` | 539〜594行 | マノン |
| `sf6/matchups/deejay.md` | 595〜620行 | DEEJAY |
| `sf6/matchups/honda.md` | 621〜629行 | 本田 |
| `sf6/matchups/dhalsim.md` | 630〜631行 | ダルシム |
| `sf6/matchups/blanka.md` | 632〜640行 | ブランカ |
| `sf6/matchups/juri.md` | 641〜675行 | ジュリ |
| `sf6/matchups/kimberly.md` | 676〜732行 | キンバリー |
| `sf6/matchups/guile.md` | 733〜758行 | ガイル |
| `sf6/matchups/jamie.md` | 760〜784行 | ジェイミー |
| `sf6/matchups/luke.md` | 785〜806行 | ルーク |
| `sf6/matchups/alex.md` | 807行（空） | アレックス |
| `sf6/matchups/sagat.md` | 809〜846行 | サガット |
| `sf6/matchups/ingrid.md` | 847行（空） | イングリッド |

### 新規作成ファイル（その他）

| ファイル | 内容 |
|---|---|
| `sf6/combos/cammy/basic.md` | キャミィ基礎コンボ（スターターテンプレ） |
| `sf6/combos/cammy/situational.md` | 状況別コンボ（スターターテンプレ） |
| `sf6/training/menu.md` | 練習メニュー（スターターテンプレ） |
| `sf6/fundamentals/match-awareness.md` | 試合中の意識（849〜858行から移行） |

### 削除ファイル

| ファイル | 理由 |
|---|---|
| `D:\AI-workspace\STREET FIGHTER6キャラ対策.md` | 全内容を sf6/ 配下へ移行済み |

---

## Task 1: フォルダ構造の作成

**Files:**
- Create: `sf6/matchups/.gitkeep`
- Create: `sf6/combos/cammy/.gitkeep`
- Create: `sf6/training/.gitkeep`
- Create: `sf6/fundamentals/.gitkeep`

- [ ] **Step 1: フォルダを作成する**

```powershell
New-Item -ItemType Directory -Force "D:\AI-workspace\sf6\matchups"
New-Item -ItemType Directory -Force "D:\AI-workspace\sf6\combos\cammy"
New-Item -ItemType Directory -Force "D:\AI-workspace\sf6\training"
New-Item -ItemType Directory -Force "D:\AI-workspace\sf6\fundamentals"
```

- [ ] **Step 2: 作成を確認する**

```powershell
Get-ChildItem -Recurse "D:\AI-workspace\sf6" | Select-Object FullName
```

期待される出力: 4つのディレクトリが表示される

- [ ] **Step 3: コミット**

```bash
git add sf6/
git commit -m "chore: SF6リサーチプロジェクトのフォルダ構造を作成"
```

---

## Task 2: matchups/ へのキャラ対策移行（前半）

リュウ〜ラシードの11キャラを移行する。

**Files:**
- Create: `sf6/matchups/ryu.md`
- Create: `sf6/matchups/ken.md`
- Create: `sf6/matchups/akuma.md`
- Create: `sf6/matchups/chunli.md`
- Create: `sf6/matchups/elena.md`
- Create: `sf6/matchups/mai.md`
- Create: `sf6/matchups/terry.md`
- Create: `sf6/matchups/vega.md`
- Create: `sf6/matchups/ed.md`
- Create: `sf6/matchups/aki.md`
- Create: `sf6/matchups/rashid.md`

- [ ] **Step 1: 各ファイルを作成する**

`sf6/matchups/ryu.md`（移行元3〜43行の内容をそのまま）:

```markdown
##### リュウ
- **リュウ戦は飛びの通る中距離のポジションを意識する**  
（以下、移行元ファイルのリュウセクション全文をそのままコピー）
```

同様に以下のファイルを移行元の対応行範囲からコピーして作成:
- `sf6/matchups/ken.md`（44〜65行）
- `sf6/matchups/akuma.md`（66〜91行）
- `sf6/matchups/chunli.md`（92〜114行）
- `sf6/matchups/elena.md`（116〜167行）
- `sf6/matchups/mai.md`（168〜193行）
- `sf6/matchups/terry.md`（194〜215行）
- `sf6/matchups/vega.md`（216〜235行）
- `sf6/matchups/ed.md`（236〜266行）
- `sf6/matchups/aki.md`（267〜326行）
- `sf6/matchups/rashid.md`（327〜375行）

- [ ] **Step 2: ファイル数を確認する**

```powershell
(Get-ChildItem "D:\AI-workspace\sf6\matchups\").Count
```

期待される出力: `11`

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/
git commit -m "feat: キャラ対策をmatchups/に移行（リュウ〜ラシード）"
```

---

## Task 3: matchups/ へのキャラ対策移行（後半）

キャミィ〜イングリッドの残りキャラを移行する。

**Files:**
- Create: `sf6/matchups/cammy.md`
- Create: `sf6/matchups/lily.md`
- Create: `sf6/matchups/zangief.md`
- Create: `sf6/matchups/jp.md`
- Create: `sf6/matchups/marisa.md`
- Create: `sf6/matchups/manon.md`
- Create: `sf6/matchups/deejay.md`
- Create: `sf6/matchups/honda.md`
- Create: `sf6/matchups/dhalsim.md`
- Create: `sf6/matchups/blanka.md`
- Create: `sf6/matchups/juri.md`
- Create: `sf6/matchups/kimberly.md`
- Create: `sf6/matchups/guile.md`
- Create: `sf6/matchups/jamie.md`
- Create: `sf6/matchups/luke.md`
- Create: `sf6/matchups/alex.md`
- Create: `sf6/matchups/sagat.md`
- Create: `sf6/matchups/ingrid.md`

- [ ] **Step 1: 各ファイルを作成する**

移行元ファイルの対応行範囲の内容をそのままコピーして作成:
- `sf6/matchups/cammy.md`（376〜403行）
- `sf6/matchups/lily.md`（404〜426行）
- `sf6/matchups/zangief.md`（427〜470行）
- `sf6/matchups/jp.md`（471〜501行）
- `sf6/matchups/marisa.md`（502〜538行）
- `sf6/matchups/manon.md`（539〜594行）
- `sf6/matchups/deejay.md`（595〜620行）
- `sf6/matchups/honda.md`（621〜629行）
- `sf6/matchups/dhalsim.md`（630〜631行）
- `sf6/matchups/blanka.md`（632〜640行）
- `sf6/matchups/juri.md`（641〜675行）
- `sf6/matchups/kimberly.md`（676〜732行）
- `sf6/matchups/guile.md`（733〜758行）
- `sf6/matchups/jamie.md`（760〜784行）
- `sf6/matchups/luke.md`（785〜806行）

未記入のキャラはプレースホルダーとして作成:
- `sf6/matchups/alex.md`: `##### アレックス\n\n（未記入）`
- `sf6/matchups/sagat.md`（809〜846行）
- `sf6/matchups/ingrid.md`: `##### イングリッド\n\n（未記入）`

- [ ] **Step 2: ファイル数を確認する**

```powershell
(Get-ChildItem "D:\AI-workspace\sf6\matchups\").Count
```

期待される出力: `29`（前タスクの11 + 今タスクの18）

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/
git commit -m "feat: キャラ対策をmatchups/に移行（キャミィ〜イングリッド）"
```

---

## Task 4: fundamentals/match-awareness.md の作成

移行元ファイル849〜858行の「試合中の意識」セクションを移行する。

**Files:**
- Create: `sf6/fundamentals/match-awareness.md`

- [ ] **Step 1: ファイルを作成する**

`sf6/fundamentals/match-awareness.md`:

```markdown
## 試合中の意識
- 立ち大K・中Kを当たる距離で振る
- しゃがみ中Kの差しを狙う＞前ステからも有効
- ラッシュ止めを見る
- 自分から行き過ぎない
- 対空はしっかり出す
- モダンはフーリガンで対空を釣ってみる
- 時々しっかりパナす
- 起き上がりの技重ねをしっかりする
- 重ねをやった上でのシミーが有効
```

- [ ] **Step 2: コミット**

```bash
git add sf6/fundamentals/match-awareness.md
git commit -m "feat: 試合中の意識をfundamentals/に移行"
```

---

## Task 5: training/ と combos/ のスターターファイル作成

**Files:**
- Create: `sf6/training/menu.md`
- Create: `sf6/combos/cammy/basic.md`
- Create: `sf6/combos/cammy/situational.md`

- [ ] **Step 1: training/menu.md を作成する**

```markdown
# 練習メニュー

## 日課メニュー

（ここに動画・自己分析から得た練習メニューを追記していく）

## 課題リスト

（ここに現在取り組んでいる課題を追記していく）
```

- [ ] **Step 2: combos/cammy/basic.md を作成する**

```markdown
# キャミィ 基礎コンボ

## 通常コンボ

（ここにコンボを追記していく）

## ドライブラッシュコンボ

（ここに追記）
```

- [ ] **Step 3: combos/cammy/situational.md を作成する**

```markdown
# キャミィ 状況別コンボ

## 画面端

（ここに追記）

## 補正切り

（ここに追記）

## 詐欺飛び・重ね

（ここに追記）
```

- [ ] **Step 4: コミット**

```bash
git add sf6/training/ sf6/combos/
git commit -m "feat: training/とcombos/のスターターファイルを作成"
```

---

## Task 6: 元ファイルの削除

**Files:**
- Delete: `D:\AI-workspace\STREET FIGHTER6キャラ対策.md`

- [ ] **Step 1: 移行内容を最終確認する**

```powershell
(Get-ChildItem "D:\AI-workspace\sf6\matchups\").Count
```

期待される出力: `29`（全キャラ分のファイルが存在する）

- [ ] **Step 2: 元ファイルを削除する**

```bash
git rm "STREET FIGHTER6キャラ対策.md"
```

- [ ] **Step 3: コミット**

```bash
git commit -m "chore: 移行完了につき元ファイルを削除"
```

---

## 最終確認

- [ ] `sf6/matchups/` に29ファイルが存在する
- [ ] `sf6/combos/cammy/` に `basic.md` と `situational.md` が存在する
- [ ] `sf6/training/menu.md` が存在する
- [ ] `sf6/fundamentals/match-awareness.md` が存在する
- [ ] `STREET FIGHTER6キャラ対策.md` がリポジトリ内に存在しない
- [ ] `git log` にTask 1〜6のコミットが残っている
