# コーディング・ワークフロー共通ルール

プロジェクト横断の共通ルール。作業に着手する前に、下表で状況に該当する**スキル**の
本文を読んでから進める（該当するものは必ず読む。常時展開はせず、直前に読み込む）。

## いつどれを使うか

| 状況 | 使うスキル |
|------|-----------|
| 非自明な変更を始める前（調査 → 計画 → 承認 → 実装 → 記録） | `coding-workflow` |
| コードやコメントを書く・修正するとき（How/What/Why/Why not の書き分け） | `coding-rules` |
| 設計判断を記録するとき・`docs/` を整備するとき（ADR） | `design-docs` |
| `.log/` に計画・作業ログ（plan/work）を書くとき | `work-log` |
| コミットするとき（メッセージ形式・粒度・ステージング） | `git-commit` |
| crit でレビューを開始するとき（起動前の確認と diff 表示） | `crit-guard` → `crit-usage` |

**設計判断・議論の結果・検討経緯をコードコメントに書かないこと。**
これらは `docs/adr/` に残す（`coding-rules` / `design-docs` 参照）。

**crit は起動前に必ず `crit-guard` と `crit-usage` の両方に従う。**
ポート衝突の見逃しと、diff ではなくファイル全体が表示される事故を防ぐため。

- スキルの実体は `~/.config/agents/skills/` にあり、各ツールの設定ディレクトリから
  シンボリックリンクで参照されている。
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
