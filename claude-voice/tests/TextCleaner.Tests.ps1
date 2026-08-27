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

    It "句点まで届く前に文字数上限に達したら打ち切る" {
        $text = "読点が続いて句点がなかなか来ない長い一文です、まだまだ続きます、これでもまだです、ようやくここで終わります。"
        $result = ConvertTo-SpeakableText -Text $text -MaxSentences 1 -MaxChars 10
        $result.Length | Should Be 10
        $result | Should Be "読点が続いて句点がな"
    }

    It "文が文字数上限より短ければ句点まで含めてそのまま返す" {
        $text = "短い文です。次の文です。"
        $result = ConvertTo-SpeakableText -Text $text -MaxSentences 1 -MaxChars 40
        $result | Should Be "短い文です。"
    }
}

