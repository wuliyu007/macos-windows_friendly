#!/bin/bash
# Read a known-good two-display layout. Never execute text from displayplacer.
set -euo pipefail
umask 077
export LC_ALL=C
fail() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# -eq 0 || ( $# -eq 1 && "$1" = --replace ) ]] || fail "用法：./scripts/capture-display.sh [--replace]"
dir=${HOME:?}/.hammerspoon/windows_friendly
profile=$dir/desk_profile.lua
[[ -f "$dir/.managed" && ! -L "$dir" && ! -L "$HOME/.hammerspoon" && ! -L "$profile" ]] || fail "请先安装模块，并确认目录和配置不是软链接"
[[ ! -e "$profile" || ( -f "$profile" && ${1:-} = --replace ) ]] || fail "已存在配置。确认要重新采集后使用 --replace"
tool=$(type -P displayplacer) || fail "缺少 displayplacer，请先执行 brew install displayplacer"
# This path will become a local Lua string.
[[ "$tool" =~ ^/[a-zA-Z0-9_./+@-]+/displayplacer$ ]] || fail "请使用标准 Homebrew 安装路径"
tmp=$(mktemp "$dir/.profile.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
if ! "$tool" list | awk -v tool="$tool" '
function uuid(id, parts) {
  return length(id)==36 && split(id,parts,"-")==5 && length(parts[1])==8 && length(parts[2])==4 &&
    length(parts[3])==4 && length(parts[4])==4 && length(parts[5])==12 && id !~ /[^a-fA-F0-9-]/
}
/^Persistent screen id:/ { n++; current=$4; if (!uuid(current)) bad=1 }
/^Type: .*built in screen/ { builtin=current; b++ }
/^Type: .*external screen/ { external=current; e++ }
/^displayplacer "id:/ {
  commands++
  if (split($0,fields,"\"") != 5 || fields[3]!=" " || fields[5]!="") bad=1
  for (i=2; i<=4; i+=2) {
    arg=fields[i]
    id=substr(arg,4,36)
    if (!uuid(id) || arg !~ /^id:[a-fA-F0-9-]+ res:[0-9]+x[0-9]+ / ||
        arg ~ /[^a-zA-Z0-9_ :().,-]|enabled:false/ || arg !~ / enabled:true / ||
        arg !~ / origin:\(-?[0-9]+,-?[0-9]+\)/ || (id in layout)) bad=1
    layout[id]=arg
  }
}
END {
  if (bad || commands!=1 || n!=2 || b!=1 || e!=1 || builtin==external ||
      !(builtin in layout) || !(external in layout) ||
      !index(layout[external]," origin:(0,0)") || index(layout[builtin]," origin:(0,0)")) exit 1
  printf "-- Local only. Contains hardware identifiers.\nreturn {\n"
  printf "  tool = \"%s\",\n  external = \"%s\",\n  builtin = \"%s\",\n",tool,external,builtin
  printf "  layout = {\n    \"%s\",\n    \"%s\",\n  },\n}\n",layout[external],layout[builtin]
}' >"$tmp"; then
  fail "未能采集。请唤醒屏幕，只连接笔记本内屏和一块外屏，设为扩展模式并让外屏作为主屏。原配置未改动。"
fi
if [[ -f "$profile" ]]; then
  backup=$(mktemp "$dir/.previous-profile.XXXXXXXX")
  cp "$profile" "$backup"
  echo "旧配置已保留在同目录的 ${backup##*/}"
fi
mv "$tmp" "$profile"
echo '已将双屏布局写入本机 desk_profile.lua。请 Reload Config。不要提交该文件。'
