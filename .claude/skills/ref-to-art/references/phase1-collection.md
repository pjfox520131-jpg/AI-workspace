# Phase 1: 画像収集

## 手順

1. 目標収集枚数はデフォルト10枚（ユーザーが枚数を指定した場合はそれに従う）。ダウンロード失敗を見込み、15〜20件の候補URLを探す。
2. `WebSearch` でテーマに関連する画像・ギャラリーページを検索する。日本語と英語の両方のクエリを試す（例: `<テーマ> イラスト`, `<テーマ> art reference`, `<テーマ> concept art`）。
3. 検索結果の各ページを `WebFetch` で取得し、次のプロンプトで直接の画像URLを抽出する:
   > "このページ内にある画像の直接URL（.jpg / .jpeg / .png / .webp で終わるもの）を可能な限りリストアップしてください。サムネイルではなく、できるだけ高解像度の画像URLを優先してください。"
4. 抽出できたURLを `ref-images/<テーマ>/raw/` にダウンロードする。連番ファイル名にする:
   ```bash
   mkdir -p "ref-images/<テーマ>/raw"
   curl -sL -o "ref-images/<テーマ>/raw/img_01.jpg" "<画像URL その1>"
   curl -sL -o "ref-images/<テーマ>/raw/img_02.jpg" "<画像URL その2>"
   ```
   拡張子は元URLの拡張子に合わせる（.jpg / .jpeg / .png のいずれか。.webpはPowerShellの`System.Drawing`でデコードできないため対象外）。
5. ダウンロード後、無効なファイル（HTMLエラーページが保存された、または極端に小さい）を除去する:
   ```bash
   find "ref-images/<テーマ>/raw" -type f -size -5k -delete
   ```
6. 有効な画像が目標枚数に届かない場合、検索クエリを変えて再試行する。最大3クエリまで試し、それでも届かなければ「◯枚しか集まりませんでしたが、この枚数で確認フェーズに進めますか？」とユーザーに確認する。
7. JS描画に依存するサイト（Pinterest等）は `WebFetch` での画像URL抽出に失敗しやすい。抽出結果が空・的外れな場合はそのページを諦め、他の候補ページで枚数を補う。ArtStation・Fandom Wiki・Eorzea Collection等、`WebFetch`自体が403/402エラーでブロックされるサイトも同様に諦めて次の候補に移る。
8. DeviantArt（`images-wixmp-*.wixmp.com`）の画像はホットリンク保護がかかっており、`?token=`クエリパラメータ無しのURLは`curl`で`Unauthorized`となり失敗する。`WebFetch`の初回抽出でtokenパラメータが省略されることがあるため、含まれていない場合は「`?token=`パラメータを含む完全なURLをそのまま教えてください」と明示的に聞き直す。
