# 会社PC（DESKTOP-540LT6T）環境セットアップ手順

自宅PC（Belial）の環境を会社PCに揃えるための手順書。
作成: 2026-07-02（自宅PCのオモイカネより）

---

## 1. プラグインのインストール

Claude Code CLIで以下を順番に実行する。

```
/plugins add superpowers@superpowers-marketplace
/plugins add andrej-karpathy-skills@karpathy-skills
/plugins add skill-creator@claude-plugins-official
/plugins add frontend-design@claude-plugins-official
```

または Claude Code の設定画面（/config）からプラグインを追加する。

---

## 2. コマンドファイルのコピー

GoogleドライブからCドライブの commands フォルダにコピーする。

```
Copy-Item "G:\マイドライブ\AIworkspace\.claude\commands\リサーチ.md" "C:\Users\hidek\.claude\commands\リサーチ.md"
Copy-Item "G:\マイドライブ\AIworkspace\.claude\commands\情報リサーチ.md" "C:\Users\hidek\.claude\commands\情報リサーチ.md"
```

コピー後、Claude Code を再起動すると `/リサーチ` と `/情報リサーチ` が使えるようになる。

---

## 3. Notion MCP の設定確認

`C:\Users\hidek\.claude\settings.json` に以下が含まれているか確認する。
含まれていなければ追記する（APIトークンは自分で発行したものを使う）。

```json
{
  "mcpServers": {
    "notion": {
      "command": "npx",
      "args": ["-y", "@notionhq/notion-mcp-server"],
      "env": {
        "OPENAPI_MCP_HEADERS": "{\"Authorization\": \"Bearer <Notion_APIトークン>\", \"Notion-Version\": \"2022-06-28\"}"
      }
    }
  }
}
```

Notion APIトークンは https://www.notion.so/my-integrations で確認・発行できる。

---

## 4. Gmail / Google Drive MCP の確認

これはClaude.aiのアカウント統合機能のため、claude.ai にログインして
「接続済みアプリ」からGmail・Google Driveを有効化するだけでOK。
settings.json の編集は不要。

---

## 5. MACHINES.md の更新

セットアップ完了後、`G:\マイドライブ\AIworkspace\.claude\MACHINES.md` の
会社PCセクション（DESKTOP-540LT6T）を更新する。
