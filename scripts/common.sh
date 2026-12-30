#!/usr/bin/env bash

# シンボリックリンクを作成
__ln() { (
	if [ -L "$2" ]; then
		# リンクがすでに存在すれば削除
		__unlink "$2"
	elif [ -e "$2" ]; then
		# 親ディレクトリのリンク経由でターゲット自身を指している場合は何もしない
		if [ "$2" -ef "$1" ]; then
			echo "skip: \"$2\" is already $1" >&2
			return 0
		fi
		# 実ファイル・実ディレクトリは日時付きの名前へ退避
		__backup "$2" || return 1
	fi

	# シンボリックリンクを作成
	ln -s "$1" "$2" && echo "ln: $1 -> $2" >&2
); }

# 実体を日時付きの名前へ退避
__backup() { (
	backup="$1.bak.$(date +%Y%m%d-%H%M%S)"
	if [ -e "${backup}" ] || [ -L "${backup}" ]; then
		echo "Error: backup already exists: ${backup}" >&2
		return 1
	fi
	mv "$1" "${backup}" && echo "backup: $1 -> ${backup}" >&2
); }

# $1 が $3 配下を指すシンボリックリンクなら真($2 は本来のターゲット)
__is_repo_link() { (
	[ -L "$1" ] || return 1
	[ "$1" -ef "$2" ] && return 0
	case "$(readlink "$1")" in
		"$3"/*) return 0 ;;
		*) return 1 ;;
	esac
); }

# シンボリックリンクを削除
__unlink() { (
	unlink "$1" && echo "unlink: \"$1\""
); }

# ディレクトリを再帰的に作成
__mkdir() { (
	[ ! -e "$1" ] && mkdir -p "$1" && echo "mkdir: \"$1\"" >&2
); }

# linklist.txtのコメントを削除
# ループ処理内で該当行をスキップさせているので、今は使用していない
__remove_linklist_comment() { (
	# '#'以降と空行を削除
	sed -e 's/\s*#.*//' \
		-e '/^\s*$/d' \
		"$1"
); }
