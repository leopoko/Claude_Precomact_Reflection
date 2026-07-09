# Claude PreCompact Reflection Hook

Claude Code のコンテキストがコンパクト(要約)される**直前**に、そのセッションの反省点を自動で `./反省点/YYYY-MM-DD_HHmm.md` に書き出すフックです。

コンパクトで消えてしまう前の「生の記憶」を使って振り返りを書かせるので、手戻りの原因やユーザーからの指摘が正確に残ります。

## 仕組み

1. コンパクト直前に PreCompact フックが発火します(自動コンパクト・`/compact` どちらでも)。
2. フックが `claude -p --resume <セッションID> --fork-session` で、**同じ会話履歴を持つ使い捨てセッション**を起動します(元のセッションには影響しません)。
3. その子セッションが `reflection-prompt.md` の指示に従い、`反省点` フォルダに Markdown ファイルを保存します。

**コストについて**: コンパクト直前は直近の API 呼び出しから数秒しか経っていないため、Anthropic のプロンプトキャッシュ(TTL 5分)がまだ有効です。同じ履歴をそのまま再送する形になるので、300K を超える長大なコンテキストでも大部分がキャッシュヒット(約1/10のコスト)になります。

## 動作環境

- Windows(PowerShell 5.1 以降)
- Claude Code CLI(`claude` コマンドが PATH に通っていること)

## インストール(プログラム知識不要)

### 方法A: リリースの zip を使う

1. [Releases](https://github.com/leopoko/Claude_Precomact_Reflection/releases) から zip をダウンロードします。
2. **プロジェクトのルートフォルダ**(Claude Code を起動するフォルダ)に展開します。
   展開後、次の配置になっていれば OK です:

   ```
   あなたのプロジェクト/
   └── .claude/
       ├── settings.json          ← フックの登録
       └── hooks/
           ├── precompact-reflection.ps1
           └── reflection-prompt.md
   ```

   > すでに `.claude/settings.json` がある場合は上書きせず、`settings.json.example` の `hooks` の部分を手で追記してください。
3. Claude Code を再起動する(または `/hooks` を一度開く)と有効になります。

### 方法B: 手動でコピーする

1. このリポジトリの `precompact-reflection.ps1` と `reflection-prompt.md` を、プロジェクトの `.claude/hooks/` にコピーします。
2. `settings.json.example` の中身を、プロジェクトの `.claude/settings.json` に追記(ファイルがなければそのままコピーして `settings.json` にリネーム)します。
3. Claude Code を再起動する(または `/hooks` を一度開く)と有効になります。

## プロンプトの編集

反省点の書き方・出力先を変えたいときは **`.claude/hooks/reflection-prompt.md` をメモ帳などで編集するだけ**です(UTF-8 で保存してください)。スクリプト本体を触る必要はありません。

## 動作確認・トラブルシューティング

- Claude Code で `/compact` を実行すると手動で発火させられます。1〜2分ほどで `反省点/` にファイルが作られます。
- 動かないときは `.claude/hooks/precompact-reflection.log` を確認してください(発火時刻・claude の終了コード・出力が記録されます)。
- フックは失敗しても常に正常終了するので、コンパクト自体が止まることはありません。
- フックの登録状況は Claude Code の `/hooks` メニューで確認・無効化できます。

## 注意事項

- コンパクト処理は、反省点の生成が終わるまで待たされます(目安1〜2分、タイムアウト10分)。
- プロンプトキャッシュが効くのは**同じモデル**で再送した場合です。子プロセスはデフォルトモデルで動くため、セッションを別モデルで動かしているとキャッシュヒット率が下がることがあります。
- 子セッションは `--permission-mode acceptEdits` で動くため、プロジェクト内へのファイル作成・編集が確認なしで行われます(プロンプトで「反省点ファイルの作成以外はしない」よう指示しています)。

## リリース手順(メンテナ向け)

GitHub 上で Release を作成(publish)すると、GitHub Actions が自動でフック一式を `.claude/` フォルダ構造の zip にまとめてリリースに添付します(`.github/workflows/release.yml`)。

## ファイル構成

| ファイル | 役割 |
|---|---|
| `precompact-reflection.ps1` | フック本体(PreCompact で claude を再起動して反省点を書かせる) |
| `reflection-prompt.md` | 反省点生成のプロンプト(**自由に編集してよいファイル**) |
| `settings.json.example` | `.claude/settings.json` に登録するフック設定の見本 |
| `.github/workflows/release.yml` | リリース時に zip を自動添付するワークフロー |

## License

MIT
