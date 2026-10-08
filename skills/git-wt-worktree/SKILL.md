---
name: git-wt-worktree
description: Use when creating a Git worktree in this environment, especially when a dedicated worktree is needed for implementation, a branch or path may already exist, or the `git wt` command and its arguments are unfamiliar.
---

# Git WT Worktree

## Purpose

この環境で新しい Git worktree を安全に作成するための手順。

このリポジトリでは `git wt` が worktree 作成時のプロジェクト固有処理と `.log` の共有設定を担う。

**Core principle:** worktree の作成は `git wt` に任せ、標準の `git worktree` や手作業で同じ処理を再現しない。

## When to Use

以下の場合にこの Skill を使用する。

* 新しい作業用、delivery 用、feature 用の worktree を作成する。
* branch または worktree path が既に存在する可能性がある。
* `git wt` のサブコマンド、オプション、branch の指定方法が不明である。

既存 worktree の変更を引き継ぐ作業や、既存 worktree の削除・移動だけを行う場合には、新しい worktree を作成しない。

## Rule

通常の worktree 作成には **必ず `git wt` を使用すること**。このルールは時間制約、`git wt --help` の出力不足、標準コマンドの方が簡単であることを理由に変更してはならない。

`git worktree add` を直接使用してはならない。`git worktree add` で作成した後に `.log` を symlink する、path を rename して空ける、別の wrapper で置き換える、といった手作業も `git wt` の代替として実行してはならない。

この環境では `git wt` による worktree 作成時にプロジェクト固有の処理が実行され、`.log` など必要な共有リソースが設定される。

したがって、`git worktree` を直接使用して同等の処理を手動で再現しようとしてはならない。

## Before Creating

まず現在の状態を確認する。

1. 現在の repository root と branch を確認する。
2. `git worktree list --porcelain` で既存 worktree と checkout 済み branch を確認する。
3. `git wt --help` で現在インストールされている `git wt` の使い方を確認する。
4. 必要に応じて、使用する flag の説明を root help で確認する。

`git wt` の使用方法が確認できない場合、推測した引数で実行してはならない。追加の help、既存の repository 設定、利用可能なローカルドキュメントから安全に確認できなければ blocker として報告する。

## Worktree Creation

呼び出し元から指定された目的に対応する、新しい専用 worktree を作成する。親 worktree や無関係な既存 worktree を作業場所として流用してはならない。

branch 名や worktree 名が明示されていない場合は、作業内容から衝突しにくく識別可能な名前を選ぶ。

既存 worktree を、新しい作業のために安易に再利用してはならない。既存 worktree に未コミット変更がある、所有者が不明である、または別の作業に使われている可能性がある場合は、変更を stash、reset、commit、移動せず、新しい worktree を作成するか blocker として報告する。

実行するコマンドは確認した `git wt` の usage に従う。

### よくある作成例

この環境の `git wt [branch|worktree] [start-point] [flags]` では、最初の位置引数は target 名である。新規作成では worktree と branch の名前になり、2番目の位置引数を指定すると、その commit-ish を基点に作成する。

| 用途 | コマンド |
|---|---|
| カレント directory の HEAD を基点に `feature/search` を作成する | `git wt feature/search` |
| 特定 branch `origin/main` を基点に作成する | `git wt feature/search origin/main` |
| 特定 commit を基点に作成する | `git wt investigate/fix a1b2c3d4` |
| directory 名を `search`、branch 名を `feature/search` に分けて作成する | `git wt -b feature/search search origin/main` |

新規作成例を実行する前に、`git worktree list --porcelain`、`git branch --list <name>`、`git branch -r --list origin/<name>` で target 名の衝突がないことを確認する。commit ID の例では、指定した ID が現在の repository で解決できることも確認する。remote branch を基点にする場合は、必要なら先に fetch して参照を最新化する。

### その他の利用例

次の操作も、既存 worktree の状態を確認してから行う。

| 用途 | コマンド |
|---|---|
| 既存の `feature/search` worktree へ移動する | `git wt feature/search` |
| shell の自動 `cd` を行わず、対象 worktree の path だけを得る | `git wt --nocd feature/search origin/main` |
| 現在の subdirectory に相当する path を worktree 出力に付ける | `git wt --relative feature/search origin/main` |

`--relative` は、現在の repository-relative な subdirectory が作成先にも存在するときだけ、その path を出力に付加する。存在しなければ worktree root を返す。出力先への自動 `cd` は shell integration が有効な場合だけ行われる。

`git wt <name>` は、既存 branch、worktree、path の target を解決すると、新規作成ではなくその対象を開く場合がある。新しい worktree を作る目的では、作成前の target 名の衝突確認を省略してはならない。

```sh
git wt feature/search
```

この例の branch 名、start-point、path を、usage を確認せずに他の形式へ置き換えてはならない。

## Verification

作成後、以下を確認する。

* worktree が正常に作成されている。
* 作業対象 branch が期待どおりである。
* 作成された worktree の絶対 path が特定できる。
* 新しい worktree から `.log` が利用可能である。
* `git wt` によって用意されるべきその他の環境が正常である。

検証には `git worktree list --porcelain`、`git branch --show-current`、`pwd`、および `.log` の存在・symlink 状態の確認を使う。検証結果が揃うまで、作成成功や後続 agent への引き渡しを報告してはならない。

呼び出し元が後続処理で利用できるよう、作成された worktree の path を明確にする。

## Safety

既存の worktree や branch を削除・上書き・破壊してはならない。

他の worktree にある未コミットの変更を、新しい worktree の作成や後続作業のために利用してはならない。

名前衝突などが発生した場合、安全に別名で作成できるならその方法を選択する。

既存 worktree や branch の削除・上書きが必要になる場合は、自律的に実行しない。

自力で安全に解決できない場合は blocker として報告する。

## Common Mistakes

| Mistake | Correct response |
|---|---|
| `git wt --help` が不十分なので `git worktree add` を使う | 追加の help やローカル情報を確認し、usage が分からなければ停止する |
| 作成後に `.log` を手動 symlink して同等処理にする | 作成前に `git wt` の正しい usage を確認する |
| 既存 worktree の未コミット変更を stash または reset する | 既存 worktree を変更せず、新しい専用 worktree を作るか blocker にする |
| path が衝突したので `rm -rf` または rename する | 所有者と内容を安全に確認できなければ停止する |
| 作成できたと思って path だけ報告する | branch、`.log`、worktree 一覧まで検証してから報告する |

## Red Flags - STOP

次の考えが出たら、コマンド実行を止めて手順に戻る。

* 「急いでいるので `git worktree add` で先に作る」
* 「作成後に `.log` をリンクすれば同じ」
* 「既存 worktree は古そうなので再利用してよい」
* 「未コミット変更は stash すれば片付く」
* 「所有者は不明だが path を rename してよい」
* 「usage は推測で十分」

**既存の worktree、branch、path を破壊・上書き・変更して解決してはならない。**

## Completion Checklist

作業完了を報告する前に、次を満たす。

* `git wt` を使って新しい専用 worktree を作成した。
* 作成前に repository、branch、既存 worktree、`git wt` の usage を確認した。
* 既存 worktree の未コミット変更を変更していない。
* 新しい worktree の絶対 path と branch を確認した。
* `.log` と `git wt` が用意する環境を確認した。
* blocker や衝突を隠さず、後続処理に必要な情報を報告した。
