#!/bin/bash
# No root, downloads, service changes or automatic restarts. Bash 3.2+.
set -euo pipefail
umask 077
fail() { printf '%s\n' "$*" >&2; exit 1; }
root=$(cd "$(dirname "$0")/.." && pwd -P)
home=${HOME:?}/.hammerspoon
init=$home/init.lua
dest=$home/windows_friendly
marker='-- macos-windows_friendly: managed entry'
loader='dofile(hs.configdir .. "/windows_friendly/start.lua")'
mode=${1:-install}
[[ $# -le 1 ]] || fail "只接受一个选项"
case "$mode" in
  install|--dry-run|--merge|--uninstall) ;;
  *) fail "用法：./scripts/install.sh [--dry-run|--merge|--uninstall]" ;;
esac
[[ "$HOME" = /* && "$HOME" != / ]] || fail "HOME 无效"
for path in "$home" "$init" "$dest" "$home/windows_friendly_backups"; do
  [[ ! -L "$path" ]] || fail "发现软链接，请按文档手动合并：$path"
done
[[ ! -e "$init" || -f "$init" ]] || fail "init.lua 必须是普通文件"
if [[ -e "$dest" ]]; then
  [[ -f "$dest/.managed" && ! -L "$dest/.managed" ]] || fail "目标目录不归此脚本管理，已停止"
  for file in start.lua shortcuts.lua desk.lua options.lua desk_profile.lua; do
    [[ ! -L "$dest/$file" ]] || fail "请先检查目标目录内的软链接 $file"
  done
fi
entry() { printf '\n%s\n%s\n' "$marker" "$loader"; }
managed=no
if [[ -f "$init" ]] && grep -Fq -e "$marker" "$init"; then
  [[ -f "$dest/.managed" ]] || fail "入口存在但模块目录不完整，请先检查备份"
  [[ $(grep -Fxc -e "$marker" "$init") == 1 && $(grep -Fxc "$loader" "$init") == 1 ]] || fail "入口被修改或重复，请手动检查"
  managed=yes
elif [[ -f "$init" ]] && grep -Fq 'windows_friendly/start.lua' "$init"; then
  fail "已有手动入口，请先检查，避免重复加载"
fi

if [[ "$mode" = --dry-run ]]; then
  printf '目标 %s\n' "$dest"
  if [[ "$managed" = yes ]]; then echo '更新已管理模块，保留 options.lua、屏幕配置和 init.lua'
  elif [[ -s "$init" ]]; then echo '已有 init.lua，请先检查冲突与顶层 return；合并需要 --merge'
  else echo '可新装，默认只开启快捷键和窗口切换'; fi
  exit 0
fi

if [[ "$mode" = --uninstall ]]; then
  if [[ ! -e "$dest" && "$managed" = no ]]; then echo '未安装'; exit 0; fi
  if [[ "$managed" = yes ]]; then
    size=$(entry | wc -c)
    tail -c "$size" "$init" | cmp -s - <(entry) || fail "入口后还有其他内容，请仅手动移除托管的两行再重试"
  fi
elif [[ "$managed" = no && -s "$init" && "$mode" != --merge ]]; then
  fail "发现非空 init.lua，未修改。确认没有冲突后使用 --merge"
fi

mkdir -p "$home/windows_friendly_backups"
backup=$(mktemp -d "$home/windows_friendly_backups/run.XXXXXXXX")
printf '备份目录 %s\n' "$backup"
if [[ -f "$init" ]]; then cp -p "$init" "$backup/init.lua"; fi
if [[ -d "$dest" && "$mode" != --uninstall ]]; then cp -Rp "$dest" "$backup/windows_friendly"; fi
tmp=$(mktemp -d "$home/.wf.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT

if [[ "$mode" = --uninstall ]]; then
  if [[ "$managed" = yes ]]; then
    length=$(( $(wc -c < "$init") - size ))
    if [[ "$length" -eq 0 && -e "$dest/.created-init" ]]; then
      mv "$init" "$backup/removed-entry.lua"
    else
      head -c "$length" "$init" > "$tmp/init.lua"
      mv "$tmp/init.lua" "$init"
    fi
  fi
  mv "$dest" "$backup/removed-modules"
  echo '已移除入口和模块。请重新加载 Hammerspoon 配置。'
  exit 0
fi

# Stage only the published modules. Never replace locally captured settings.
for file in shortcuts.lua desk.lua start.lua; do cp "$root/hammerspoon/$file" "$tmp/$file"; done
if [[ ! -f "$dest/options.lua" ]]; then cp "$root/hammerspoon/options.example.lua" "$tmp/options.lua"; fi
mkdir -p "$dest"
touch "$dest/.managed"
for f in "$tmp"/*.lua; do mv "$f" "$dest/"; done
if [[ "$managed" = no ]]; then
  if [[ -e "$init" ]]; then cat "$init" > "$tmp/init.lua"
  else touch "$dest/.created-init"; fi
  entry >> "$tmp/init.lua"
  mv "$tmp/init.lua" "$init"
fi
echo '安装完成。请打开 Hammerspoon 或执行 Reload Config。'
