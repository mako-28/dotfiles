---
name: crit-guard
description: crit のレビューデーモンを起動する前に必ず確認する制約。crit は固定ポート（既定 7474）でしか参照できないため、同時に1つしか動かせない。他のプロジェクトのデーモンが動いていたら起動せずにユーザーに確認する。「crit で見せて」「レビューして」等でレビューを開始するとき、crit スキルを使う直前に読む。crit 本体のスキルはインストール物で更新時に上書きされるため、この制約は別スキルとして分離している。
---

# crit 起動前の確認ルール

## なぜこの制約があるか

crit の画面は SSH トンネルで開けた**ポート1つ**を通して参照している。そのため:

- ポートは `~/.crit.config.json` で固定されている（既定 7474）
- **crit は同時に1つしか動かせない**。別のポートで起動しても手元から参照できない

## 起動前に必ず確認する

`crit`（デーモンを起動するコマンド）を実行する前に、ポートの占有を確認する。

```bash
PORT=$(crit config 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin).get('port') or 7474)")
PID=$(ss -tlnp 2>/dev/null | grep ":$PORT " | grep -oP 'pid=\K[0-9]+' | head -1)
[ -n "$PID" ] && echo "占有: PID=$PID cwd=$(readlink /proc/$PID/cwd)" || echo "空き"
```

### 占有されていたら

**起動せずにユーザーに確認する。** 勝手に停止しない（他プロジェクトのレビュー中の可能性がある）。

占有者を特定してから聞く。`/proc/<pid>/cwd` でどのプロジェクトのデーモンかが分かるので、
それを添えると判断しやすい。

> 7474 は別プロジェクト（`resident-bousai-mail` の worktree）の crit が使用中です。
> 停止して今回のレビューを表示してよいですか？

ユーザーが了解したら `crit stop --all` で停止してから起動する。

### 空いていたら

そのまま `crit` を起動してよい。

## 検知に使う手段の注意

| 手段 | 判定 |
|------|------|
| `ss -tlnp` でポートを見る | **これを使う**。占有 PID まで取れる |
| `crit status` | **使えない**。セッション単位のため、他プロジェクトのデーモンが動いていても `Daemon: not running` と表示される（`--json` の `sessions` も空） |
| `pgrep -f crit` | 誤検知する。自分自身のコマンド行にマッチする |

## 起動失敗は見逃しやすい

ポートが埋まっているまま起動すると、コマンド自体は正常終了したように見え、
ログに1行出るだけで終わる。

```
daemon exited: Error starting server: listen tcp 127.0.0.1:7474: bind: address already in use
```

「起動した」と報告してしまいやすいので、事前確認を省略しない。
起動後は `crit status` で `Daemon: running` を確認する。

## レビューが終わったら停止する

次のプロジェクトでレビューできるよう、レビュー完了後は `crit stop` で停止する。
ポートが解放されたことを確認する。

```bash
crit stop
ss -tlnp 2>/dev/null | grep ':7474 ' || echo "解放済み"
```
