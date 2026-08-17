# コーディング・ワークフロー共通ルール

プロジェクト横断の共通ルール。作業に着手する前に、状況に該当する**スキル**の
本文を読んでから進める（該当するものは必ず読む。常時展開はせず、直前に読み込む）。

- 個別リポジトリの `AGENTS.md` / `CLAUDE.md` に固有ルールがある場合は、
  競合時にそちらを優先する。

- worktree を作成するときは、対象リポジトリで `git wt` が利用可能なら
  `git worktree add` ではなく `git wt <branch>` を使う。

- 一時的なファイルを書くときは `/tmp` ではなく `.tmp/` ディレクトリーを使用する。
  なかったら作る。

## Working Documents

Store all working documents created during development under `.log/` at the project root. This includes plans, design notes, specifications, investigation results, implementation notes, and similar artifacts.

* You may freely create subdirectories under `.log/` as needed.
* Do not create or copy files under `docs/` without explicit user approval.
* If you believe a working document should be published under `docs/`, create it under `.log/` first, then ask the user for approval before copying or moving it to `docs/`.
* Never treat an instruction to "write a plan", "create a specification", "document the design", or similar as permission to write under `docs/`.

## 大きな変更の分割

承認済みの spec/設計から実装計画（writing-plans）に進む前に、その変更が
1 つの pull request として無理なくレビュー・マージできる規模かを確認する。
大きくなりそうなら、writing-plans の前に decomposing-deliveries スキルで
PR 単位の delivery に分割する。分割後は最初の 1 delivery についてのみ
writing-plans を実行し、その delivery がマージされてから次の delivery へ進む。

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
