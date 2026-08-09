# コーディング・ワークフロー共通ルール

プロジェクト横断の共通ルール。作業に着手する前に、状況に該当する**スキル**の
本文を読んでから進める（該当するものは必ず読む。常時展開はせず、直前に読み込む）。

- 個別リポジトリの `AGENTS.md` / `CLAUDE.md` に固有ルールがある場合は、
  競合時にそちらを優先する。

## 表記のルール

出力・コメント・文書のすべてに適用する。

- 丸付き数字の代わりに括弧つき数字を使う。1)や(1)を使う
- そのほか、ターミナルでの視認性を優先し、見づらくなる特殊文字の利用は避ける

<!-- END COMMON -->

## Compact Instructions

When compacting, always preserve: modified file paths,
test/build status, current task context,
key architectural decisions made this session.

## ツールについて

- **`WebSearch` は使わない。** この環境では常に API エラー（400、モデルグループ
  `claude-haiku-4-5` に起因）で失敗する。代わりに `WebFetch` を使う。
  - 目的のページが分かっているなら、公式ソースの URL を直接 `WebFetch` する
  - 検索が必要なら `https://duckduckgo.com/html/?q=<query>` を `WebFetch` する。
    JS 不要の静的 HTML が返るため結果を読める。
    **Bing と Google は使えない**（Bing はボット判定、Google は JS リダイレクトを要求し、
    どちらも結果が取得できない。実測で確認済み）
