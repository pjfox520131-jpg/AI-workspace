# SF6 matchups/fundamentals リサーチ強化 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `sf6/matchups/`配下の全30キャラファイルと`sf6/fundamentals/match-awareness.md`を、Web検索によるリサーチ内容で底上げし、`sf6-replay-review`スキルが参照する知識ベースの質を高める。

**Architecture:** 30キャラを5キャラずつ6バッチに分割し、各バッチをAgent tool経由でgeneral-purposeサブエージェントに並列dispatchしてリサーチ・追記させる。fundamentals強化は独立タスクとして別途実行する。各タスク完了後にメイン会話側でdiffレビューを行ってからコミットする。

**Tech Stack:** Web検索(Agent tool内蔵)、Markdown、git

## Global Constraints

- 対象ファイルは既存の記法(`##### キャラ名`見出し、`-`箇条書き、`**太字**`強調)を踏襲し、新規追加分もその流儀に合わせて追記する(spec: 反映フォーマット)
- 既存記述は原則削除しない。矛盾する場合のみ更新する(spec: 反映フォーマット)
- 追記した項目には鮮度メモを個別に付与する。形式: `(YYYY-MM時点 / verX.Y情報)` または該当パッチバージョンが不明な場合は `(YYYY-MM時点情報)`(spec: 鮮度管理)
- 各追記には出典URLを付記する(実行方針として本plan独自に追加、specの「出典明記」要件を満たすため)
- 情報源はWeb検索中心、英日問わず(spec: リサーチ方針)
- 個人情報・機密情報は扱わない(spec: リサーチ方針)
- ファイル冒頭に一括の日付ヘッダーは置かない(spec: 鮮度管理)

---

## バッチ分割(30キャラ / 5キャラ×6バッチ)

| バッチ | キャラ |
|---|---|
| 1 | aki, akuma, alex, blanka, cammy |
| 2 | chunli, deejay, dhalsim, ed, elena |
| 3 | guile, honda, ingrid, jamie, jp |
| 4 | juri, ken, kimberly, lily, luke |
| 5 | mai, manon, marisa, rashid, ryu |
| 6 | sagat, terry, vega, viper, zangief |

---

### Task 1: バッチ1(aki, akuma, alex, blanka, cammy)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/aki.md`
- Modify: `sf6/matchups/akuma.md`
- Modify: `sf6/matchups/alex.md`
- Modify: `sf6/matchups/blanka.md`
- Modify: `sf6/matchups/cammy.md`

**Interfaces:** なし(他タスクと独立、対象ファイルが重複しない)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ1"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`、完了を待つ):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- aki.md
- akuma.md
- alex.md
- blanka.md
- cammy.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい。フレームデータ系の海外wiki、日本語の攻略note・YouTube解説の概要記事などが対象)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報(技のフレーム有利不利、確定反撃の具体的な技、対空の合わせ方、択への対応、危険な連携など)を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。年月は情報を確認した実際の時点(検索結果の更新日等から判断)を使う。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。既存記述と矛盾する新情報を得た場合のみ、既存記述を残しつつ「(2026年7月時点で変更の可能性あり: ...)」のように注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする。ただし無理に情報を捏造しない。信頼できる情報が少ない場合はその旨を報告に含める。

個人情報・実在の個人の氏名等は扱わない(ゲーム攻略情報のみを対象とする)。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/aki.md sf6/matchups/akuma.md sf6/matchups/alex.md sf6/matchups/blanka.md sf6/matchups/cammy.md
```

以下を確認する:
- 既存の見出し(`#####`)・箇条書き(`-`)・太字(`**`)の記法が保たれているか
- 追記項目に鮮度メモ(「時点」を含む文字列)が付与されているか: `grep -c "時点" sf6/matchups/aki.md` 等で0でないことを確認
- 既存行が削除されていないか(diffで`-`行が意図しない削除になっていないか)

問題があれば該当ファイルをEditで手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/aki.md sf6/matchups/akuma.md sf6/matchups/alex.md sf6/matchups/blanka.md sf6/matchups/cammy.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(aki/akuma/alex/blanka/cammy)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 2: バッチ2(chunli, deejay, dhalsim, ed, elena)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/chunli.md`
- Modify: `sf6/matchups/deejay.md`
- Modify: `sf6/matchups/dhalsim.md`
- Modify: `sf6/matchups/ed.md`
- Modify: `sf6/matchups/elena.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ2"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- chunli.md
- deejay.md
- dhalsim.md
- ed.md
- elena.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。特にdhalsim.mdは現状2行しかないため、ほぼ新規に近い形で充実させる。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報(技のフレーム有利不利、確定反撃の具体的な技、対空の合わせ方、択への対応、危険な連携など)を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする(dhalsim.mdは最低5項目)。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/chunli.md sf6/matchups/deejay.md sf6/matchups/dhalsim.md sf6/matchups/ed.md sf6/matchups/elena.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/chunli.md sf6/matchups/deejay.md sf6/matchups/dhalsim.md sf6/matchups/ed.md sf6/matchups/elena.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(chunli/deejay/dhalsim/ed/elena)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 3: バッチ3(guile, honda, ingrid, jamie, jp)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/guile.md`
- Modify: `sf6/matchups/honda.md`
- Modify: `sf6/matchups/ingrid.md`
- Modify: `sf6/matchups/jamie.md`
- Modify: `sf6/matchups/jp.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ3"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- guile.md
- honda.md
- ingrid.md
- jamie.md
- jp.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。特にingrid.mdは現状3行、honda.mdは9行しかないため、大きく充実させる。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする(ingrid.md・honda.mdは最低5項目)。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/guile.md sf6/matchups/honda.md sf6/matchups/ingrid.md sf6/matchups/jamie.md sf6/matchups/jp.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/guile.md sf6/matchups/honda.md sf6/matchups/ingrid.md sf6/matchups/jamie.md sf6/matchups/jp.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(guile/honda/ingrid/jamie/jp)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 4: バッチ4(juri, ken, kimberly, lily, luke)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/juri.md`
- Modify: `sf6/matchups/ken.md`
- Modify: `sf6/matchups/kimberly.md`
- Modify: `sf6/matchups/lily.md`
- Modify: `sf6/matchups/luke.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ4"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- juri.md
- ken.md
- kimberly.md
- lily.md
- luke.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/juri.md sf6/matchups/ken.md sf6/matchups/kimberly.md sf6/matchups/lily.md sf6/matchups/luke.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/juri.md sf6/matchups/ken.md sf6/matchups/kimberly.md sf6/matchups/lily.md sf6/matchups/luke.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(juri/ken/kimberly/lily/luke)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 5: バッチ5(mai, manon, marisa, rashid, ryu)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/mai.md`
- Modify: `sf6/matchups/manon.md`
- Modify: `sf6/matchups/marisa.md`
- Modify: `sf6/matchups/rashid.md`
- Modify: `sf6/matchups/ryu.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ5"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- mai.md
- manon.md
- marisa.md
- rashid.md
- ryu.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/mai.md sf6/matchups/manon.md sf6/matchups/marisa.md sf6/matchups/rashid.md sf6/matchups/ryu.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/mai.md sf6/matchups/manon.md sf6/matchups/marisa.md sf6/matchups/rashid.md sf6/matchups/ryu.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(mai/manon/marisa/rashid/ryu)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 6: バッチ6(sagat, terry, vega, viper, zangief)のリサーチ・追記

**Files:**
- Modify: `sf6/matchups/sagat.md`
- Modify: `sf6/matchups/terry.md`
- Modify: `sf6/matchups/vega.md`
- Modify: `sf6/matchups/viper.md`
- Modify: `sf6/matchups/zangief.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6キャラ対策リサーチ バッチ6"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)のキャラ対策ノートを充実させるリサーチタスクを担当する。

対象は以下5キャラのMarkdownファイル(d:\AI\workspace\sf6\matchups\ 配下):
- sagat.md
- terry.md
- vega.md
- viper.md
- zangief.md

各ファイルについて、以下の手順で作業せよ。

1. まずファイルをReadで読み、既存の記法(見出しは `##### キャラ名`、箇条書きは `-`、強調は `**太字**`)と内容を把握する。特にviper.mdは現状3行しかないため、大きく充実させる。
2. そのキャラについて、SF6の技表・フレームデータ・確定反撃・高段位帯(マスターランク上位、MR1300相当)で意識すべき立ち回りや択のケアについてWeb検索する(英語・日本語のソース両方を検索してよい)。
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報を選び、既存の記法を踏襲した箇条書きで追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。1ファイルにつき最低3項目以上の新規追記を目安とする(viper.mdは最低5項目)。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、5ファイルそれぞれについて「何を追記したか」を1〜2行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/matchups/sagat.md sf6/matchups/terry.md sf6/matchups/vega.md sf6/matchups/viper.md sf6/matchups/zangief.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/matchups/sagat.md sf6/matchups/terry.md sf6/matchups/vega.md sf6/matchups/viper.md sf6/matchups/zangief.md
git commit -m "$(cat <<'EOF'
docs: SF6キャラ対策ノート(sagat/terry/vega/viper/zangief)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 7: fundamentals(match-awareness.md)のリサーチ・追記

**Files:**
- Modify: `sf6/fundamentals/match-awareness.md`

**Interfaces:** なし(他タスクと独立)

- [ ] **Step 1: Agent toolでリサーチ・追記を実行する**

`description: "SF6汎用知識リサーチ fundamentals"` で以下のプロンプトを渡し、general-purposeエージェントを1体dispatchする(`run_in_background: false`):

```
あなたはストリートファイター6(SF6)の汎用的な立ち回り・高段位帯の駆け引き知識をまとめるリサーチタスクを担当する。

対象ファイル: d:\AI\workspace\sf6\fundamentals\match-awareness.md

1. まずファイルをReadで読み、既存の記法(見出しは `##`、箇条書きは `-`)と内容(現状9行、リード管理・対空・ラッシュ止め等の意識項目のメモ)を把握する。
2. SF6のキャラ非依存の汎用知識について、以下の観点でWeb検索する(英語・日本語のソース両方を検索してよい):
   - ドライブゲージ・バーンアウト管理の高段位帯でのセオリー
   - リード管理・タイムアップ狩り等のラウンド終盤の立ち回り
   - 起き攻めの型(重ね・シミー・遅らせグラップ・バクステ狩り等)
   - 確定反撃を取り逃さないための基礎(インパクト・パニカン運用の考え方)
   - マスターランク上位(MR1300相当)で通用しにくくなるプレイングパターンとその対策
3. 検索で得た情報のうち、既存ファイルに書かれていない・具体性のある情報を選び、既存の記法(`-` 箇条書き)を踏襲して追記する。
4. 追記した各項目には、末尾に鮮度メモを付与する。形式は `(YYYY-MM時点 / verX.Y情報)`。パッチバージョンが特定できない場合(汎用的なセオリーの場合は多くがこれに該当する)は `(YYYY-MM時点情報)` とする。
5. 追記した項目には、参照した出典URLも併記する(例: `(出典: https://...)`)。
6. 既存の記述は削除しない。矛盾する新情報を得た場合のみ、既存記述を残しつつ注記を添えて更新する。
7. Editツールでファイルに追記する。最低8項目以上の新規追記を目安とする。無理に情報を捏造しない。

個人情報・実在の個人の氏名等は扱わない。

作業完了後、「何を追記したか」を3〜5行で簡潔に報告せよ。
```

- [ ] **Step 2: diffレビュー**

```bash
git diff -- sf6/fundamentals/match-awareness.md
```

既存記法の保持・鮮度メモの有無・既存行の非削除を確認する。問題があれば手直しする。

- [ ] **Step 3: コミット**

```bash
git add sf6/fundamentals/match-awareness.md
git commit -m "$(cat <<'EOF'
docs: SF6 fundamentals(match-awareness)をリサーチ内容で強化

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"
```

---

### Task 8: 全体の完了基準チェック

**Files:** なし(検証のみ)

**Interfaces:** Task 1〜7で更新された全34ファイルを対象とする

- [ ] **Step 1: 全対象ファイルに鮮度メモが存在することを確認する**

```bash
cd "/d/AI/workspace/sf6" && for f in matchups/*.md fundamentals/match-awareness.md; do
  count=$(grep -c "時点" "$f")
  echo "$f: $count"
done
```

Expected: 全ファイルで1以上のカウントが出力される(dhalsim.md, alex.md, ingrid.md, viper.md, honda.md, blanka.mdは特に複数件あることを目視確認する)。0件のファイルがあれば該当タスクの追記が漏れているため、該当バッチの担当ファイルを見直す。

- [ ] **Step 2: 直近7コミットの内容を確認する**

```bash
git log --oneline -8
```

Expected: Task1〜7で作成した7件のコミット(バッチ1〜6 + fundamentals)が並んでいる。

- [ ] **Step 3: ユーザーへの完了報告**

以下を含めて報告する:
- 更新した34ファイルの一覧
- 各ファイルで追記した項目数の概算(Step 1の出力を利用)
- 情報源にばらつきがある場合はその旨(信頼度が低いソースしか見つからなかったキャラがあれば明記)
