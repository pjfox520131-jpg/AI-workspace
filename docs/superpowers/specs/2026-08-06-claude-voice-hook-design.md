# Claude Voice Hook 設計書

## 背景・目的

VOICEVOXをインストールしたことをきっかけに、Claudeの応答テキストを自動で読み上げる仕組みを作る。AITuber的な常駐システムではなく、「Claudeの応答を自動で音声化する」という機能単体をまず実現する。

## ゴール

- Claude Code(AI-workspaceプロジェクト限定)で、私(Claude)が1ターンの応答を終えるたびに、VOICEVOXが自動で内容を読み上げる
- 声はずんだもん(ノーマル)
- 会話内で「声を出して」「声を止めて」と言うだけでON/OFFを切り替えられる(設定ファイルの手編集不要)

## 全体構成

新規フォルダ `claude-voice/`(ワークスペース直下)を作成する。

```
claude-voice/
├── Speak.ps1              # VOICEVOX API呼び出し+再生の中核スクリプト
├── Invoke-VoiceHook.ps1   # Stopフックのエントリポイント
└── .enabled               # 存在すればON、無ければOFF(gitignore対象)
```

### Speak.ps1

- 引数でテキストを受け取る
- VOICEVOX Engine API(`http://localhost:50021`)に対して
  1. `POST /audio_query?text=...&speaker=<id>` でクエリ生成
  2. `POST /synthesis?speaker=<id>` (bodyに上記クエリのJSON)でwavを取得
- 取得したwavを一時ファイルに保存し、`System.Media.SoundPlayer` 等で再生後、一時ファイルを削除
- 話者はずんだもん(ノーマル)固定。スピーカーIDは実装時に `/speakers` エンドポイントから確認して定数化する
- VOICEVOX側に接続できない場合は例外を握りつぶして正常終了(exit 0)

### Invoke-VoiceHook.ps1

- Claude CodeのStopフックから呼ばれる(標準入力にJSON、`transcript_path` を含む)
- `claude-voice/.enabled` の存在チェック → 無ければ即終了
- `transcript_path` のJSONL(1行1JSON)を読み、直近の `role: assistant` の `text` タイプのcontentブロックを抽出
- テキスト整形:
  - Markdown記号(`#`, `*`, `` ` ``, `_` など)を除去
  - フェンス付きコードブロック(` ``` `で囲まれた範囲)は「コードを実行しました」のような簡易フレーズに置換
  - 整形後のテキストが長い場合、句点・改行等で区切って先頭1〜2文だけを読み上げ対象にする
- 整形済みテキストを `Speak.ps1` に渡す
- トランスクリプトが読めない/該当メッセージが無い等の異常時も例外を握りつぶして正常終了

## データフロー

1. ユーザーが会話中で「声を出して」と発言 → 私が `claude-voice/.enabled` を作成
2. 通常通り会話が進み、私が1ターンの応答を終える
3. Claude CodeのStopフックが発火し `Invoke-VoiceHook.ps1` が起動
4. `.enabled` の有無を確認、あれば直近の応答テキストを抽出・整形
5. `Speak.ps1` に渡してVOICEVOX APIで音声化・再生
6. ユーザーが「声を止めて」と発言 → 私が `.enabled` を削除、以降読み上げなし

## フック登録

`.claude/settings.json`(プロジェクトローカル、AI-workspace限定)の `Stop` フックに以下を追加する。既存の設定内容とマージする形で追記する。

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

Windows専用環境のため、bash経由のポリグロットディスパッチャは使わずpowershellを直接呼び出す。

## 「声を出して/止めて」の運用ルール

プロジェクトの `.claude/CLAUDE.md` に一言追記し、どのセッションでもこの合言葉に反応して `.enabled` を作成/削除できるようにする。

## エラー処理方針

- VOICEVOXエンジン未起動(API接続失敗) → 無視して正常終了。作業は一切ブロックしない
- トランスクリプト読み取り失敗・該当メッセージなし → 同様に無視して正常終了
- 自動起動やリトライは行わない

## 適用範囲

AI-workspaceプロジェクトの `.claude/settings.json` のみに設定する。他プロジェクトでは発火しない。

## テスト・確認方法

音声デバイス・外部アプリ(VOICEVOX)に依存するため自動テストは組まない。以下を手動で確認する。

1. `Speak.ps1` を直接実行し、サンプルテキストがずんだもんの声で再生されること
2. `.enabled` の有無でフックの読み上げ動作が切り替わること
3. VOICEVOXを終了した状態でフックを実行してもエラーなく処理が継続すること

## スコープ外

- 常時待機のAITuber的な配信システム
- Live2D/VRM等の見た目との連携
- コメント欄など外部入力の取り込み
- ずんだもん以外のキャラクターへの切り替えUI(将来必要になれば別途検討)
