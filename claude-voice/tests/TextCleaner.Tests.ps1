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

