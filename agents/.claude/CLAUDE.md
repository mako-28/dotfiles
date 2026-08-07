# コーディング・ワークフロー共通ルール

作業に着手する前に、状況に応じて以下の**スキル**を必ず使うこと（プロジェクト横断の共通ルール）。
状況に合致するスキルがあれば、その本文を読んでから作業を進める。

## いつどれを使うか

| 状況 | 使うスキル |
|------|-----------|
| 非自明な変更を始める前（調査 → 計画 → 承認 → 実装 → 記録） | `coding-workflow` |
| コードやコメントを書く・修正するとき（How/What/Why/Why not の書き分け） | `coding-rules` |
| 設計判断を記録するとき・`docs/` を整備するとき（ADR） | `design-docs` |
| `.log/` に計画・作業ログ（plan/work）を書くとき | `work-log` |
| コミットするとき（メッセージ形式・粒度・ステージング） | `git-commit` |

**設計判断・議論の結果・検討経緯をコードコメントに書かないこと。**
これらは `docs/adr/` に残す（`coding-rules` / `design-docs` 参照）。

- スキルの実体は `~/.config/agents/skills/` にあり、各ツールの設定ディレクトリから
  シンボリックリンクで参照されている。
- 個別リポジトリの `AGENTS.md` / `CLAUDE.md` や `.rules/` に固有ルールがある場合は、
  競合時にそちらを優先する。
- スキル本文は作業の直前に読み込む（常時展開はしない）。

## コメント、文書を記述するときのルール
- 丸付き数字の代わりに括弧つき数字を使う。1)や(1)を使う
- そのほか、ターミナルでの視認性を優先し、見づらくなる特殊文字の利用は避ける

## Compact Instructions
When compacting, always preserve: modified file paths,
test/build status, current task context,
key architectural decisions made this session.

# ツールについて
- "Web Search" は制限によって利用できないので、fetchで代替してください
