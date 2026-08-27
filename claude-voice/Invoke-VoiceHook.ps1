$ErrorActionPreference = 'Stop'
$ScriptRoot = $PSScriptRoot
$LogPath = Join-Path $ScriptRoot 'error.log'

function Write-VoiceErrorLog {
    param([string]$Source, [string]$Message)
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path $LogPath -Value "[$timestamp] [$Source] $Message" -Encoding UTF8
}

try {
    $flagPath = Join-Path $ScriptRoot '.enabled'
    if (-not (Test-Path $flagPath)) {
        exit 0
    }

    . (Join-Path $ScriptRoot 'lib\TranscriptReader.ps1')
    . (Join-Path $ScriptRoot 'lib\TextCleaner.ps1')

    $stdinJson = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($stdinJson)) {
        Write-VoiceErrorLog -Source 'Invoke-VoiceHook' -Message 'skip: stdin(JSON)が空でした'
        exit 0
    }

    $hookInput = $stdinJson | ConvertFrom-Json
    $transcriptPath = $hookInput.transcript_path
    if ([string]::IsNullOrWhiteSpace($transcriptPath)) {
        Write-VoiceErrorLog -Source 'Invoke-VoiceHook' -Message 'skip: transcript_pathが空でした'
        exit 0
    }

    $rawText = Get-LastAssistantText -TranscriptPath $transcriptPath
    if ([string]::IsNullOrWhiteSpace($rawText)) {
        Write-VoiceErrorLog -Source 'Invoke-VoiceHook' -Message "skip: 最後のassistantテキストが空でした (transcript_path=$transcriptPath)"
        exit 0
    }

    $speakableText = ConvertTo-SpeakableText -Text $rawText -MaxSentences 1
    if ([string]::IsNullOrWhiteSpace($speakableText)) {
        Write-VoiceErrorLog -Source 'Invoke-VoiceHook' -Message "skip: クリーニング後のテキストが空でした (rawText=$rawText)"
        exit 0
    }

    & (Join-Path $ScriptRoot 'Speak.ps1') -Text $speakableText
}
catch {
    Write-VoiceErrorLog -Source 'Invoke-VoiceHook' -Message ($_ | Out-String).Trim()
    exit 0
}

exit 0
