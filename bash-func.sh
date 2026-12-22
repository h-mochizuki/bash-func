#!/bin/bash
# =====================================
#  bash-func使用ライブラリを読み込みます
# =====================================
base="$(cd "$(dirname "${BASH_SOURCE:-$0}")"; pwd)"

__bash_func_failed=''
if [[ -d "$base/lib" ]];then
  for f in "$base/lib"/*;do
    source "$f" || __bash_func_failed+=" $(basename "$f")"
  done
else
  __bash_func_failed=" $base/lib がありません"
fi
if [[ -n "${__bash_func_failed}" ]];then
  echo "bash-func使用ライブラリの読み込みに失敗しました:${__bash_func_failed}" >&2
  unset __bash_func_failed
  # 読み込み元で検出できるよう、終了コードを 1 にする
  false
else
  unset __bash_func_failed
fi
