---
name: ref-to-art
description: Webから参考画像をテーマ・キーワードで収集し、ユーザーが選別した画像を参考にComfyUIで絵を生成する。「参考画像を集めて描いて」「〇〇のイラストをComfyUIで作って」等のリクエストで使う。
---

# ref-to-art: 参考画像収集 → ComfyUI生成

Web上の画像を個人の参考資料として収集し、ComfyUIでの画像生成に活用するワークフロー。

**前提:** 収集した画像は個人の練習・参考用途に限る。生成物の再配布・商用利用はこのスキルのスコープ外。R-18等の不適切なコンテンツが混入した場合は破棄する。

## 実行手順

1. テーマ・キーワードをユーザーから受け取る（未指定なら質問する）
2. `references/phase1-collection.md` に従って画像を収集する
3. `references/phase2-gallery.md` に従ってギャラリーで確認・選別する
4. `references/phase3-generation.md` に従ってComfyUIで生成する

## フォルダ構成

```
ref-images/<テーマ>/
├── raw/       # 収集した全画像
├── selected/  # ユーザーが選別した画像
└── output/    # ComfyUI生成結果
```

同名テーマで再実行する場合は上書きせず、既存フォルダに追記する。
