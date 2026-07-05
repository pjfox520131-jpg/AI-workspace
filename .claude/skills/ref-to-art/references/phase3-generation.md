# Phase 3: ComfyUI生成

## 手順

1. `ref-images/<テーマ>/selected/` の画像内容を確認し、以下の観点で参照方式を判断する:
   - 画像が主に色使い・画風・雰囲気の参考 → IP-Adapter（`mcp__comfyui__generate_with_ip_adapter`）
   - 画像が主にポーズ・構図・輪郭の参考 → ControlNet（`mcp__comfyui__generate_with_controlnet`）
   - 画像をベースにそのまま変換したい → img2img（`mcp__comfyui__generate_image` のimage-to-imageパラメータ、または `mcp__comfyui__modify_workflow` でi2iワークフローを組む）
2. ComfyUIが起動しているか `mcp__comfyui__health_check` で確認する。未起動なら `mcp__comfyui__start_comfyui` で起動してから進める。同時に、`health_check` の出力で選んだ方式に必要なノード・モデルが実際に揃っているか確認する（IP-Adapterなら対応モデル、ControlNetなら`controlnet`カテゴリのモデル）。未導入の場合はその方式を選ばず、導入済みの方式にフォールバックする（例: IP-Adapter/ControlNetが無ければ、参照画像から読み取った特徴を文章化したテキストプロンプトのみのtxt2imgで代替する）。
3. 判断した参照方式とその理由（環境上の制約でフォールバックした場合はその旨も）をユーザーに提案し、合意を得てから実行する。
4. 合意した方式のツールを実行する。参照画像を使う方式（IP-Adapter/ControlNet/img2img）の場合は `ref-images/<テーマ>/selected/` 内のファイルを渡す。テキストプロンプトのみで代替する場合は、選別画像から読み取った特徴（画風・配色・題材・雰囲気等）を具体的な文章プロンプトに起こす。
5. 生成結果を `ref-images/<テーマ>/output/` にコピーする:
   ```bash
   mkdir -p "ref-images/<テーマ>/output"
   cp "<ComfyUIの出力パス>" "ref-images/<テーマ>/output/"
   ```
6. `mcp__comfyui__view_image` で生成結果をユーザーに提示する。
7. 気に入らない場合はプロンプト・パラメータを変えてステップ4〜6を繰り返す。参照画像を変えたい場合はPhase 2からやり直す。
