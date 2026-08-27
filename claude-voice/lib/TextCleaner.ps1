function ConvertTo-SpeakableText {
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,
        [int]$MaxSentences = 2,
        [int]$MaxChars = 40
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
    $joined = $taken -join ''

    # 句読点まで届く前に文字数上限に達した場合はそこで打ち切る
    if ($joined.Length -gt $MaxChars) {
        $joined = $joined.Substring(0, $MaxChars)
    }

    return $joined
}
