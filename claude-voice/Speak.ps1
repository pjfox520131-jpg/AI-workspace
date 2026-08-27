param(
    [Parameter(Mandatory = $true)]
    [string]$Text
)

$ErrorActionPreference = 'Stop'
$SpeakerId = 3  # ずんだもん(ノーマル)
$EngineUrl = 'http://127.0.0.1:50021'
$LogPath = Join-Path $PSScriptRoot 'error.log'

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
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path $LogPath -Value "[$timestamp] [Speak] $(($_ | Out-String).Trim())" -Encoding UTF8
    exit 0
}

exit 0
