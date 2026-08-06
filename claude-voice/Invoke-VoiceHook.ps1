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
