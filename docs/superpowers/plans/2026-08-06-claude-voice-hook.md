# Claude Voice Hook Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Claude Codeの1ターンの応答が終わるたびに、VOICEVOX(ずんだもん・ノーマル)がその内容を自動で読み上げる仕組みを、AI-workspaceプロジェクト限定で作る。

**Architecture:** `claude-voice/lib/` にテキスト整形とトランスクリプト解析の純粋関数を置きPesterでテストする。`claude-voice/` 直下の `Speak.ps1`(VOICEVOX API呼び出し+再生)と `Invoke-VoiceHook.ps1`(Stopフックのエントリポイント)はこれらのlib関数を呼び出す薄いドライバースクリプトとし、外部依存(音声API・音声デバイス)があるため手動検証する。最後にプロジェクトの `.claude/settings.json` にStopフックを登録し、`.claude/CLAUDE.md` に「声を出して/止めて」の運用ルールを追記する。

**Tech Stack:** PowerShell 5.1、Pester 3.4.0(既存プロジェクトと同じ)、VOICEVOX Engine HTTP API(`http://127.0.0.1:50021`)。

## Global Constraints

- スピーカーIDは `3`(ずんだもん・ノーマル)固定。実機の `/speakers` エンドポイントで確認済みの値。
- VOICEVOXエンジンに接続できない場合・トランスクリプトが読めない場合は、例外を握りつぶして必ず `exit 0` で正常終了する(作業をブロックしない)。
- このフックは **AI-workspaceプロジェクト限定**。`.claude/settings.json` はプロジェクトローカル(このリポジトリのみ)に置く。
- 読み上げテキストの整形は「コードブロックを簡易フレーズに置換」「Markdown記号除去」「先頭2文に切り詰め」の3点(スペックの整形ルールと同一)。
- 既存の `photo-dedup/` プロジェクトの慣習(`lib/` に純粋関数、ルートにドライバースクリプト、Pester 3系の `Should Be` 構文)に合わせる。

---

### Task 1: テキスト整形ロジック(ConvertTo-SpeakableText)

**Files:**
- Create: `claude-voice/lib/TextCleaner.ps1`
- Test: `claude-voice/tests/TextCleaner.Tests.ps1`

**Interfaces:**
- Produces: `ConvertTo-SpeakableText -Text <string> -MaxSentences <int>` → `<string>`(整形済みテキスト。空入力なら空文字列を返す)

- [ ] **Step 1: テストディレクトリを作成し、失敗するテストを書く**

`claude-voice/tests/TextCleaner.Tests.ps1` を作成:

```powershell
Describe "ConvertTo-SpeakableText" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\TextCleaner.ps1"
    }

    It "コードブロックを簡易フレーズに置換する" {
        $text = @'
説明です。
```powershell
Write-Host 'hi'
```
終わりです。
'@
        $result = ConvertTo-SpeakableText -Text $text -MaxSentences 5
        $result | Should Not Match '```'
        $result | Should Match 'コードを実行しました'
    }

    It "見出しや強調記号を除去する" {
        $text = "# 見出し`n**重要**な内容です。"
        $result = ConvertTo-SpeakableText -Text $text -MaxSentences 5
        $result | Should Not Match '#'
        $result | Should Not Match '\*'
        $result | Should Match '重要な内容です'
    }

    It "長い文章は先頭MaxSentences文だけに切り詰める" {
        $text = "一文目です。二文目です。三文目です。四文目です。"
        $result = ConvertTo-SpeakableText -Text $text -MaxSentences 2
        $result | Should Be "一文目です。二文目です。"
    }

    It "空文字列を渡すと空文字列を返す" {
        $result = ConvertTo-SpeakableText -Text "" -MaxSentences 2
        $result | Should Be ""
    }
}
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `powershell -NoProfile -Command "Invoke-Pester -Script 'D:\AI\workspace\claude-voice\tests\TextCleaner.Tests.ps1'"`
Expected: FAIL(`TextCleaner.ps1` が存在せずドットソースでエラー、または `ConvertTo-SpeakableText` が見つからない)

- [ ] **Step 3: 最小実装を書く**

`claude-voice/lib/TextCleaner.ps1` を作成:

```powershell
function ConvertTo-SpeakableText {
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,
        [int]$MaxSentences = 2
    )

    $result = $Text

    # フェンス付きコードブロックを簡易フレーズに置換
    $result = [regex]::Replace($result, '```[\s\S]*?```', 'コードを実行しました。')

    # インラインコードのバッククォートを除去(中身は残す)
    $result = $result -replace '`([^`]*)`', '$1'

    # 見出し記号を除去(行頭の# )
    $result = $result -replace '(?m)^#+\s*', ''

    # 強調記号(**text**, *text*, __text__, _text_)を除去
    $result = $result -replace '\*\*([^\*]*)\*\*', '$1'
    $result = $result -replace '\*([^\*]*)\*', '$1'
    $result = $result -replace '__([^_]*)__', '$1'
    $result = $result -replace '_([^_]*)_', '$1'

    # Markdownリンク [text](url) -> text
    $result = $result -replace '\[([^\]]*)\]\([^\)]*\)', '$1'

    $result = $result.Trim()

    if ([string]::IsNullOrWhiteSpace($result)) {
        return ''
    }

    # 文単位(。！？または改行区切り)に分割し、先頭MaxSentences文だけ残す
    $sentences = [regex]::Matches($result, '[^。！？\n]+[。！？]?') |
        ForEach-Object { $_.Value.Trim() } |
        Where-Object { $_ -ne '' }

    if ($sentences.Count -eq 0) {
        return ''
    }

    $taken = $sentences | Select-Object -First $MaxSentences
    return ($taken -join '')
}
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `powershell -NoProfile -Command "Invoke-Pester -Script 'D:\AI\workspace\claude-voice\tests\TextCleaner.Tests.ps1'"`
Expected: PASS(4 tests, 0 failed)

- [ ] **Step 5: コミット**

```bash
git add claude-voice/lib/TextCleaner.ps1 claude-voice/tests/TextCleaner.Tests.ps1
git commit -m "feat: Claude応答の読み上げ用テキスト整形関数を追加"
```

---

### Task 2: トランスクリプト解析ロジック(Get-LastAssistantText)

**Files:**
- Create: `claude-voice/lib/TranscriptReader.ps1`
- Test: `claude-voice/tests/TranscriptReader.Tests.ps1`

**Interfaces:**
- Produces: `Get-LastAssistantText -TranscriptPath <string>` → `<string>`(直近のassistantのtextブロック。見つからなければ空文字列)

- [ ] **Step 1: 失敗するテストを書く**

`claude-voice/tests/TranscriptReader.Tests.ps1` を作成:

```powershell
Describe "Get-LastAssistantText" {
    BeforeAll {
        . "$PSScriptRoot\..\lib\TranscriptReader.ps1"
        $script:testDir = Join-Path $env:TEMP "ClaudeVoiceTests_$(Get-Random)"
        New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    }

    AfterAll {
        Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    It "直近のassistantのテキストブロックを取り出す" {
        $transcriptPath = Join-Path $testDir "transcript1.jsonl"
        $lines = @(
            '{"type":"user","message":{"role":"user","content":[{"type":"text","text":"こんにちは"}]}}',
            '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"最初の応答です"}]}}',
            '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"最後の応答です"}]}}'
        )
        Set-Content -Path $transcriptPath -Value $lines -Encoding UTF8

        $result = Get-LastAssistantText -TranscriptPath $transcriptPath
        $result | Should Be "最後の応答です"
    }

    It "tool_useブロックが混ざっていてもtextブロックだけを拾う" {
        $transcriptPath = Join-Path $testDir "transcript2.jsonl"
        $line = '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"調べます"},{"type":"tool_use","name":"Read","input":{}}]}}'
        Set-Content -Path $transcriptPath -Value $line -Encoding UTF8

        $result = Get-LastAssistantText -TranscriptPath $transcriptPath
        $result | Should Be "調べます"
    }

    It "ファイルが存在しない場合は空文字列を返す" {
        $result = Get-LastAssistantText -TranscriptPath (Join-Path $testDir "nonexistent.jsonl")
        $result | Should Be ""
    }

    It "assistantメッセージが無い場合は空文字列を返す" {
        $transcriptPath = Join-Path $testDir "transcript3.jsonl"
        $line = '{"type":"user","message":{"role":"user","content":[{"type":"text","text":"質問です"}]}}'
        Set-Content -Path $transcriptPath -Value $line -Encoding UTF8

        $result = Get-LastAssistantText -TranscriptPath $transcriptPath
        $result | Should Be ""
    }
}
```

- [ ] **Step 2: テストを実行し、失敗することを確認する**

Run: `powershell -NoProfile -Command "Invoke-Pester -Script 'D:\AI\workspace\claude-voice\tests\TranscriptReader.Tests.ps1'"`
Expected: FAIL(`TranscriptReader.ps1` が存在しない)

- [ ] **Step 3: 最小実装を書く**

`claude-voice/lib/TranscriptReader.ps1` を作成:

```powershell
function Get-LastAssistantText {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TranscriptPath
    )

    if (-not (Test-Path $TranscriptPath)) {
        return ''
    }

    $lines = Get-Content -Path $TranscriptPath -Encoding UTF8 -ErrorAction SilentlyContinue
    if (-not $lines) {
        return ''
    }

    $lastText = ''

    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        try {
            $entry = $line | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            continue
        }

        if (-not $entry.message) { continue }
        if ($entry.message.role -ne 'assistant') { continue }
        if (-not $entry.message.content) { continue }

        foreach ($block in $entry.message.content) {
            if ($block.type -eq 'text' -and $block.text) {
                $lastText = $block.text
            }
        }
    }

    return $lastText
}
```

- [ ] **Step 4: テストを実行し、成功することを確認する**

Run: `powershell -NoProfile -Command "Invoke-Pester -Script 'D:\AI\workspace\claude-voice\tests\TranscriptReader.Tests.ps1'"`
Expected: PASS(4 tests, 0 failed)

- [ ] **Step 5: コミット**

```bash
git add claude-voice/lib/TranscriptReader.ps1 claude-voice/tests/TranscriptReader.Tests.ps1
git commit -m "feat: Claude Codeトランスクリプトから直近のassistant発言を抽出する関数を追加"
```

---

### Task 3: VOICEVOX呼び出し+再生スクリプト(Speak.ps1)

**Files:**
- Create: `claude-voice/Speak.ps1`

**Interfaces:**
- Consumes: なし(このタスクは独立して動く。テキストはコマンドライン引数で受け取る)
- Produces: コマンドラインから `-Text <string>` を渡して呼び出せるスクリプト。VOICEVOXエンジン(`http://127.0.0.1:50021`)に接続できない場合は無音のまま `exit 0`。

- [ ] **Step 1: スクリプトを書く**

`claude-voice/Speak.ps1` を作成:

```powershell
param(
    [Parameter(Mandatory = $true)]
    [string]$Text
)

$ErrorActionPreference = 'Stop'
$SpeakerId = 3  # ずんだもん(ノーマル)
$EngineUrl = 'http://127.0.0.1:50021'

try {
    $encodedText = [System.Uri]::EscapeDataString($Text)
    $query = Invoke-RestMethod -Method Post `
        -Uri "$EngineUrl/audio_query?text=$encodedText&speaker=$SpeakerId" `
        -TimeoutSec 5

    $queryJson = $query | ConvertTo-Json -Depth 20 -Compress
    $queryBytes = [System.Text.Encoding]::UTF8.GetBytes($queryJson)

    $tempWav = Join-Path ([System.IO.Path]::GetTempPath()) "claude-voice-$([guid]::NewGuid()).wav"

    Invoke-WebRequest -Method Post `
        -Uri "$EngineUrl/synthesis?speaker=$SpeakerId" `
        -ContentType 'application/json' `
        -Body $queryBytes `
        -OutFile $tempWav `
        -TimeoutSec 15 | Out-Null

    $player = New-Object System.Media.SoundPlayer $tempWav
    $player.PlaySync()

    Remove-Item -Path $tempWav -ErrorAction SilentlyContinue
}
catch {
    exit 0
}

exit 0
```

- [ ] **Step 2: VOICEVOXエンジンを起動して手動実行し、音声が再生されることを確認する**

VOICEVOXアプリ(`VOICEVOX.exe`、またはエンジン単体 `vv-engine\run.exe --host 127.0.0.1 --port 50021`)を起動した状態で:

Run: `powershell -NoProfile -File "D:\AI\workspace\claude-voice\Speak.ps1" -Text "これはテストです"`
Expected: ずんだもんの声で「これはテストです」相当の音声が再生される(実際に聞いて確認)

- [ ] **Step 3: エンジンを止めた状態でも安全に終了することを確認する**

VOICEVOXアプリ/エンジンを終了した状態で:

Run: `powershell -NoProfile -File "D:\AI\workspace\claude-voice\Speak.ps1" -Text "これはテストです"`
Expected: エラー表示なく即座に終了する(`echo $LASTEXITCODE` で `0`)

- [ ] **Step 4: コミット**

```bash
git add claude-voice/Speak.ps1
git commit -m "feat: VOICEVOX APIでテキストを音声化して再生するスクリプトを追加"
```

---

### Task 4: Stopフックエントリポイント(Invoke-VoiceHook.ps1)

**Files:**
- Create: `claude-voice/Invoke-VoiceHook.ps1`

**Interfaces:**
- Consumes: `ConvertTo-SpeakableText`(Task 1)、`Get-LastAssistantText`(Task 2)、`claude-voice/Speak.ps1`(Task 3)
- Produces: 標準入力からStopフックのJSON(`transcript_path` を含む)を受け取り、`claude-voice/.enabled` があれば読み上げを実行するスクリプト。

- [ ] **Step 1: スクリプトを書く**

`claude-voice/Invoke-VoiceHook.ps1` を作成:

```powershell
$ErrorActionPreference = 'Stop'
$ScriptRoot = $PSScriptRoot

try {
    $flagPath = Join-Path $ScriptRoot '.enabled'
    if (-not (Test-Path $flagPath)) {
        exit 0
    }

    . (Join-Path $ScriptRoot 'lib\TranscriptReader.ps1')
    . (Join-Path $ScriptRoot 'lib\TextCleaner.ps1')

    $stdinJson = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($stdinJson)) {
        exit 0
    }

    $hookInput = $stdinJson | ConvertFrom-Json
    $transcriptPath = $hookInput.transcript_path
    if ([string]::IsNullOrWhiteSpace($transcriptPath)) {
        exit 0
    }

    $rawText = Get-LastAssistantText -TranscriptPath $transcriptPath
    if ([string]::IsNullOrWhiteSpace($rawText)) {
        exit 0
    }

    $speakableText = ConvertTo-SpeakableText -Text $rawText -MaxSentences 2
    if ([string]::IsNullOrWhiteSpace($speakableText)) {
        exit 0
    }

    & (Join-Path $ScriptRoot 'Speak.ps1') -Text $speakableText
}
catch {
    exit 0
}

exit 0
```

- [ ] **Step 2: フラグ無しでは何もしないことを手動確認する**

まず `claude-voice/tests/fixtures/sample_transcript.jsonl` を用意する(Task 2のテストと同じ形式で1行):

```
{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"これはフック経由のテストです。"}]}}
```

`claude-voice/.enabled` が存在しない状態で、Bashから標準入力にJSONを流し込んで実行する:

Run:
```bash
echo '{"transcript_path":"D:/AI/workspace/claude-voice/tests/fixtures/sample_transcript.jsonl"}' | powershell -NoProfile -File "D:/AI/workspace/claude-voice/Invoke-VoiceHook.ps1"; echo "exit: $?"
```

Expected: 何も再生されず、`exit: 0` が表示される

- [ ] **Step 3: フラグありで読み上げられることを手動確認する**

VOICEVOXアプリを起動した状態で `claude-voice/.enabled` を空ファイルとして作成してから、Step 2と同じコマンドを実行する。

Run:
```bash
touch "D:/AI/workspace/claude-voice/.enabled"
echo '{"transcript_path":"D:/AI/workspace/claude-voice/tests/fixtures/sample_transcript.jsonl"}' | powershell -NoProfile -File "D:/AI/workspace/claude-voice/Invoke-VoiceHook.ps1"; echo "exit: $?"
```

Expected: 「これはフック経由のテストです」相当の音声が再生され、`exit: 0` が表示される

- [ ] **Step 4: フラグを整理する**

Run: `rm -f "D:/AI/workspace/claude-voice/.enabled"`

テスト用フィクスチャ(`claude-voice/tests/fixtures/sample_transcript.jsonl`)は残してよい(次タスクの動作確認でも使えるため)。

- [ ] **Step 5: コミット**

```bash
git add claude-voice/Invoke-VoiceHook.ps1 claude-voice/tests/fixtures/sample_transcript.jsonl
git commit -m "feat: Stopフックから読み上げを実行するエントリポイントを追加"
```

---

### Task 5: フック登録・トグル運用ルール・エンドツーエンド確認

**Files:**
- Create: `.claude/settings.json`
- Modify: `.gitignore`
- Modify: `.claude/CLAUDE.md`

**Interfaces:**
- Consumes: `claude-voice/Invoke-VoiceHook.ps1`(Task 4)
- Produces: Claude CodeのStopフックとして本機能が有効化された状態

- [ ] **Step 1: `.claude/settings.json` を作成する**

`.claude/settings.json`(新規作成):

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"D:\\AI\\workspace\\claude-voice\\Invoke-VoiceHook.ps1\""
          }
        ]
      }
    ]
  }
}
```

- [ ] **Step 2: `.gitignore` にフラグファイルを追加する**

`.gitignore` の末尾に追記:

```
claude-voice/.enabled
```

- [ ] **Step 3: `.claude/CLAUDE.md` に運用ルールを追記する**

`.claude/CLAUDE.md` の末尾に以下のセクションを追記:

```markdown

## 音声読み上げ(VOICEVOX連携)

会話中にユーザーが「声を出して」と言ったら `claude-voice/.enabled` を空ファイルとして作成し、「声を止めて」と言ったら削除する。このファイルの有無でStopフックによる自動読み上げがON/OFFされる。

詳細設計: `docs/superpowers/specs/2026-08-06-claude-voice-hook-design.md`
```

- [ ] **Step 4: コミット**

```bash
git add .claude/settings.json .gitignore .claude/CLAUDE.md
git commit -m "feat: VOICEVOX読み上げのStopフックを登録し運用ルールを追記"
```

- [ ] **Step 5: エンドツーエンドで動作確認する**

VOICEVOXアプリを起動した状態で、Claude Codeとの会話内で以下を行う(これはこのタスクを実行しているエージェント自身の次のターンで検証できる):

1. `claude-voice/.enabled` を空ファイルとして作成する
2. 何らかの短い応答を1ターン行い、Stopフックが発火した際にずんだもんの声で応答冒頭が読み上げられることを確認する
3. `claude-voice/.enabled` を削除する
4. 再度応答を1ターン行い、今度は読み上げが発生しないことを確認する

Expected: 手順2で音声が再生され、手順4では再生されない。両方とも作業自体はブロックされない。
