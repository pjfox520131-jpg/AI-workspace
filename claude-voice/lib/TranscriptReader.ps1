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