#!/usr/bin/env bash

# 関数の読み込み
dotfiles_root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=common.sh
. "${dotfiles_root}/scripts/common.sh"

# シンボリックリンクを削除
cd "${dotfiles_root}/dotfiles" || exit 1
linklist="linklist.txt"

# linklist.txt が存在しない場合は終了
if [ ! -r "${linklist}" ]; then
  echo "Error: ${linklist} not found." >&2
  exit 1
fi

# linklist.txtをループ処理
# read -r で\をエスケープとして使用しない
while IFS= read -r line; do
  # 空行やコメント行はスキップ
  if [ -z "${line}" ] || [ "${line:0:1}" = "#" ]; then
    continue
  fi

  # target と link を分割
  IFS=" " read -r target link <<< "${line}"

  # 変数を展開
  target="${PWD}/${target}"
  link="${link/#\~/$HOME}"

  # このリポジトリを指すリンクだけを削除
  if ! __is_repo_link "${link}" "${target}" "${dotfiles_root}"; then
    if [ -e "${link}" ] || [ -L "${link}" ]; then
      echo "skip: \"${link}\" is not a link to this repository" >&2
    fi
    continue
  fi
  if ! __unlink "${link}"; then
    echo "Error: Failed to remove symbolic link: ${link}"
  fi
done < "${linklist}"
