#!/usr/bin/env bash

# 関数の読み込み
dotfiles_root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=common.sh
. "${dotfiles_root}/scripts/common.sh"

# シンボリックリンクを作成
cd "${dotfiles_root}/dotfiles" || exit 1
linklist="linklist.txt"

# linklist.txt が存在しない場合は終了
if [ ! -r "${linklist}" ]; then
  echo "Error: ${linklist} not found." >&2
  exit 1
fi

# linklist.txt を読み込み、シンボリックリンクを作成
while IFS= read -r line; do
  # 空行やコメント行はスキップ
  if [ -z "${line}" ] || [ "${line:0:1}" = "#" ]; then
    continue
  fi
  # POSIX sh対応
  # case "$line" in
  #   "") continue ;;
  #   \#*) continue ;;
  # esac

  # target と link を分割
  IFS=" " read -r target link <<< "${line}"
  # POSIZ sh対応 変数の格納がメインシェルに反映しないためうまく動作しない
  # echo "$line" | IFS=" " read -r target link

  # 変数を展開
  target="${PWD}/${target}"
  link="${link/#\~/$HOME}"

  # シンボリックリンクを作成
  __mkdir "$(dirname "${link}")"
  if ! __ln "${target}" "${link}"; then
    echo "Error: Failed to create symbolic link: ${link}"
  fi
done < "${linklist}"
