# Phase 2: ギャラリー確認

## 手順

1. `ref-images/<テーマ>/raw/` 内の画像から、ギャラリーHTML断片を生成する:
   ```bash
   powershell -File ".claude/skills/ref-to-art/scripts/make-gallery.ps1" \
     -ImageDir "ref-images/<テーマ>/raw" \
     -OutFile "ref-images/<テーマ>/raw/_gallery-fragment.html"
   ```
2. 生成された断片を読み込み、ページ全体のHTML（`<title>` とレイアウトを整えたもの）に埋め込んで、`Artifact` ツールで表示する。ファビコンは絵文字1〜2文字（例: 🖼️）を指定する。
3. 表示後、ユーザーに「使う画像の番号」を聞く（例: 「1, 3, 5番を使う」）。
4. 選ばれた番号に対応するファイルを `ref-images/<テーマ>/selected/` にコピーする:
   ```bash
   mkdir -p "ref-images/<テーマ>/selected"
   cp "ref-images/<テーマ>/raw/img_01.jpg" "ref-images/<テーマ>/selected/"
   cp "ref-images/<テーマ>/raw/img_03.png" "ref-images/<テーマ>/selected/"
   ```
5. `_gallery-fragment.html` は確認用の一時ファイルなので、選別が終わったら削除してよい。
