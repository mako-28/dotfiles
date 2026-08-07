---
name: crit-guard
description: crit のレビューデーモンを起動する前に確認する制約。(1) mac から SSH 接続した Linux ではトンネルの都合で固定ポート（既定 7474）しか参照できず crit は同時に1つしか動かせないため、他プロジェクトのデーモンが動いていたら起動せずユーザーに確認する（mac ローカルではこの制約はない）。(2) opencode では bash が120秒で打ち切るため foreground 実行が失敗し、バックグラウンド起動してユーザーの完了報告を待つ必要がある（Claude Code は hook がブロックするため不要）。「crit で見せて」「レビューして」等でレビューを開始するとき、crit / crit-usage スキルと合わせて起動前に読む。crit 本体のスキルはインストール物で更新時に上書きされるため、この制約は別スキルとして分離している。
---

# crit 起動前のガード

**このスキルは事故を防ぐための条件付き制約を扱う。**
diff を正しく表示させる起動方法（bare `crit` を使う等）は `crit-usage` を読む。

制約は2つあり、それぞれ適用条件が違う。**まず自分がどの環境で動いているか判定する。**

```bash
[ -n "$SSH_CONNECTION" ] && echo "SSH 経由 → (1) ポート確認が必要"
[ -n "$OPENCODE" ]       && echo "opencode → (2) foreground 実行が不可"
[ -n "$CLAUDECODE" ]     && echo "Claude Code → (2) は該当しない"
```

`OPENCODE` / `CLAUDECODE` はそれぞれのツールが子プロセスに設定する
（`CLAUDECODE=1` は Claude Code の公式仕様）。

---

# (1) ポート占有の確認【SSH 経由のときのみ】

## なぜこの制約があるか

mac から Linux へ SSH 接続して使う構成では、crit の画面は SSH トンネルで開けた
**ポート1つ**を通して参照している。そのため:

- ポートは `~/.crit.config.json` で固定されている（既定 7474、`no_open: true`）
- **crit は同時に1つしか動かせない**。別のポートで起動しても手元から参照できない

**mac でローカルに動かす場合はこの制約がない。** ブラウザが同じマシンで開くため、
ポートが埋まっていれば別のポートを使えばよい。

## 適用判定

- **`SSH_CONNECTION` がセットされている**（SSH 経由 = Linux 側）→ 以下の確認を必ず行う
- **未設定**（mac でローカル）→ ポート占有の確認は省略してよい

**判定に迷ったら確認する側に倒す。** コストが非対称なため。

| 誤り | 損失 |
|------|------|
| 不要な確認をした | コマンド1回分。数秒 |
| 必要な確認を飛ばした | **他人のレビューを壊す。または起動失敗を見逃し、参照できない URL をユーザーに渡す** |

マシン固有の事情が `~/.config/local/agents/` に書かれている場合は、そちらを優先する。

## 確認コマンド

```bash
PORT=$(crit config 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin).get('port') or 7474)")
if command -v ss >/dev/null 2>&1; then
  PID=$(ss -tlnp 2>/dev/null | grep ":$PORT " | grep -oP 'pid=\K[0-9]+' | head -1)
else
  PID=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | head -1)
fi
[ -n "$PID" ] && echo "占有: PID=$PID" || echo "空き"
```

`ss` は Linux のみ。mac には無いので `lsof` にフォールバックする。

占有者のプロジェクトを特定すると、ユーザーが判断しやすい。

```bash
readlink /proc/$PID/cwd                                      # Linux
lsof -a -p $PID -d cwd -Fn 2>/dev/null | sed -n 's/^n//p'    # mac / 汎用
```

### 占有されていたら

**起動せずにユーザーに確認する。** 勝手に停止しない（他プロジェクトのレビュー中の可能性がある）。

> 7474 は別プロジェクト（`resident-bousai-mail` の worktree）の crit が使用中です。
> 停止して今回のレビューを表示してよいですか？

ユーザーが了解したら `crit stop --all` で停止してから起動する。

### 空いていたら

そのまま起動してよい（起動方法は `crit-usage` に従う）。

## 検知に使う手段の注意

| 手段 | 判定 |
|------|------|
| `ss -tlnp`（Linux）/ `lsof -nP -iTCP:<port> -sTCP:LISTEN`（mac） | **これを使う**。占有 PID まで取れる |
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

---

# (2) foreground 実行の禁止【opencode のときのみ】

crit 付属の `crit.md`（`/crit` コマンド）には次のように書かれているが、
**これは Claude Code 前提の記述であり opencode では従えない。**

> Run `crit` in the foreground and block until it exits.
> Do NOT ask the user to type anything.

opencode の bash ツールは既定 **120 秒**でコマンドを打ち切る。レビューが2分で終わる
はずもなく、foreground 実行は必ず失敗する（実測で確認済み）。

```
shell tool terminated command after exceeding timeout 120000 ms
```

## opencode での正しい手順

```bash
nohup crit > /tmp/opencode/crit.log 2>&1 &
sleep 6
crit status          # Daemon: running とポート番号を確認
```

そのうえで URL をユーザーに伝え、**レビュー完了の報告を待つ**。
`crit comments` で未解決コメントを読むのは、ユーザーが「終わった」と言ってから。

`-q` を付けると起動メッセージ（`Started crit daemon at http://localhost:<port>`）が
出なくなる。ポート番号を確認したいときは付けない。

## なぜツールによって違うのか

| | Claude Code | opencode |
|---|---|---|
| 仕組み | `PermissionRequest` hook が `ExitPlanMode` を横取りし `crit plan-hook` を実行 | `tool.execute.before` フックで**トースト通知のみ** |
| ブロック | hook が最大 345600 秒（96時間）ブロックする | ブロックしない |
| 結果 | ブラウザの Finish Review で自動的に処理が進む | **ユーザーの完了報告が必要** |

opencode のプラグイン API には「エージェントの外側で長時間ブロックする」仕組みがない。
crit 側の実装不足ではないため、`crit install opencode --force` で更新しても解決しない
（追加される `tool.execute.before` は通知のみで、戻り値を await しない）。

---

## レビューが終わったら停止する

次のプロジェクトでレビューできるよう、レビュー完了後は `crit stop` で停止する。
ポートが解放されたことを確認する。

```bash
crit stop
if command -v ss >/dev/null 2>&1; then
  ss -tlnp 2>/dev/null | grep ':7474 ' || echo "解放済み"
else
  lsof -nP -iTCP:7474 -sTCP:LISTEN 2>/dev/null || echo "解放済み"
fi
```

## 関連スキル

- **diff を正しく表示させる起動方法 → `crit-usage`（起動時に必ず読む）**
- コメントの読み書き・返信・共有 → `crit` / `crit-cli`
