---
name: crit-usage
description: crit でレビューを見せるときの正しい起動方法。引数なしの bare crit を原則とし、ファイルパスを列挙しない。既定ブランチ上でファイルパスを指定すると diff の基準（base_ref）が失われ、ブラウザに変更点ではなくファイル全体が表示されてレビューできなくなる。コミット済みの変更を見せたいときは --range を使う。crit でレビューを開始するとき、crit / crit-guard スキルと合わせて読む。crit 本体のスキルはインストール物で更新時に上書きされるため、この知識は別スキルとして分離している。
---

# crit の起動方法（diff を見せるために）

## 原則: 引数なしで起動する

```bash
crit
```

**ファイルパスを列挙しない。** bare `crit` は git から変更を自動検出し、
diff の基準（`base_ref`）を決めてくれる。

- 未コミットの変更があれば、それを対象にする
- コミット済みなら `origin/HEAD`（既定ブランチ）からの差分を対象にする

## なぜパスを列挙してはいけないか

**既定ブランチ（main 等）上でファイルパスを指定すると、`base_ref` が空になり
ブラウザに diff ではなくファイル全体が表示される。**

新規ファイル以外は変更点が分からず、レビューが成立しない。

### 条件

事故は次の2つが重なったときに起きる。

1. **既定ブランチ上で作業している**（branch diff の基準が自分自身になり成立しない）
2. **かつファイルパスを明示した**（uncommitted diff の自動検出も使われない）

feature ブランチなら `origin/main..HEAD` が基準になるため、パス指定でも diff は出る。
**既定ブランチ上での作業が危険。**

### 実測での裏付け

`~/.crit/reviews/<id>/review.json` の `base_ref` を見れば判別できる。

| branch | パス指定 | base_ref | 表示 |
|--------|---------|----------|------|
| main | あり | **空** | **ファイル全体（事故）** |
| main | なし | SHA（`origin/main`） | diff |
| feature | あり | SHA | diff |
| feature | なし | SHA | diff |

main 上で bare `crit` を実行すると `base_ref` に `origin/main` の SHA が入り、
そこからの全コミットが diff として見える（実測で確認済み）。

**パス指定は「対象を絞り込む」手段であって、「diff の基準を作る」手段ではない。**

## 状況別のコマンド

| 見せたいもの | コマンド |
|------------|---------|
| 変更の diff（通常） | `crit` |
| 既定ブランチ上でコミット済みの範囲 | `crit --range origin/main..HEAD` |
| 特定の commit 範囲 | `crit --range <base>..<head>` |
| GitHub の PR | `crit --pr <番号\|URL>` |
| plan ファイル | `crit <plan-file>` |
| 新規ファイルだけ・全体を見せたい | パス指定でよい（diff の基準が不要なため） |

`--range` を使うと range モードになり、作業ツリーではなく固定のコミット範囲が対象になる。

## 起動後に確認する

意図した表示になっているかは `base_ref` で判定できる。

```bash
RF=$(crit status 2>/dev/null | rg -o '/home/\S+review\.json' | head -1)
python3 -c "
import json,sys
r=json.load(open('$RF'))
print('base_ref =', repr(r.get('base_ref')) or '(空 → ファイル全体表示になる)')
"
```

`review.json` はコメントが付くまで書かれないことがあるため、起動直後は存在しない場合がある。
その場合は `crit status` でセッションが立っていることだけ確認する。

## ユーザーから「diff になっていない」と指摘されたら

パス指定で起動していないか確認する。していたら `crit stop` して bare `crit`
（または `--range`）で起動し直す。

## 関連スキル

- 起動前のポート確認・opencode での実行方法 → `crit-guard`（**起動前に必ず読む**）
- コメントの読み書き・返信・共有 → `crit` / `crit-cli`
