#!/usr/bin/env bash
# skills/ 配下の各スキルディレクトリを以下へ個別にシンボリックリンクする。
#   - ~/.agents/skills/<name>
#   - ~/.claude/skills/<name>
#
# stow は使わない。両ターゲットの親ディレクトリには他ツールがインストールした
# 実体（例: crit, crit-cli）が既に混在しており、stow のディレクトリ丸ごと
# リンクの対象にできないため。
#
# 再実行しても安全（idempotent）。ただし、リンク先に想定外の実体
# （ディレクトリ/ファイル）や別の場所を指す symlink がある場合は、
# 既存データを壊さないよう処理を止めてユーザーに報告する。
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
targets=("$HOME/.agents/skills" "$HOME/.claude/skills")

conflicts=()

link_one() {
  local src="$1" dest="$2"

  if [ -L "$dest" ]; then
    local current
    current="$(readlink "$dest")"
    if [ "$current" = "$src" ]; then
      echo "skip (already linked): $dest"
      return
    fi
    conflicts+=("$dest (別のリンク先を指す symlink: $current)")
    return
  fi

  if [ -e "$dest" ]; then
    conflicts+=("$dest (symlink ではない実体が存在)")
    return
  fi

  ln -s "$src" "$dest"
  echo "linked: $dest -> $src"
}

for target in "${targets[@]}"; do
  mkdir -p "$target"
  for skill_dir in "$script_dir"/*/; do
    name="$(basename "$skill_dir")"
    [ -f "$skill_dir/SKILL.md" ] || continue
    link_one "${skill_dir%/}" "$target/$name"
  done
done

if [ "${#conflicts[@]}" -gt 0 ]; then
  echo
  echo "以下の衝突を検知したため、そのパスへのリンクは作成しませんでした:" >&2
  for c in "${conflicts[@]}"; do
    echo "  - $c" >&2
  done
  echo "既存の実体を確認し、不要なら削除してから再実行してください。" >&2
  exit 1
fi
