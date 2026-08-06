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