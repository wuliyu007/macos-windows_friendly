#!/bin/bash
# Only disposable directories and a synthetic displayplacer executable are used.
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d /tmp/wf-test.XXXXXXXX)
trap 'rm -rf "$box"' EXIT
export HOME="$box/test home"
export PATH="$box/bin:$PATH"
mkdir -p "$HOME" "$box/bin"
base=$HOME/.hammerspoon
dest=$base/windows_friendly
init=$base/init.lua
installer=./scripts/install.sh
capture=./scripts/capture-display.sh
reject() {
  if "$@" >/dev/null 2>&1; then echo "unexpected success: $*" >&2; exit 1; fi
}
cat > "$box/bin/displayplacer" <<'SH'
#!/bin/bash
[[ "$*" = list ]] || exit 99
cat "$HOME/list"
SH
chmod +x "$box/bin/displayplacer"
a=00000000-0000-4000-8000-000000000001
b=00000000-0000-4000-8000-000000000002
cat > "$HOME/list" <<EOF
Persistent screen id: $b
Type: MacBook built in screen
Rotation: 0 - example displayplacer "id:$b degree:90"
Persistent screen id: $a
Type: 24 inch external screen
displayplacer "id:$b res:1440x900 hz:60 color_depth:8 enabled:true scaling:on origin:(-1440,0) degree:0" "id:$a res:1600x900 hz:60 color_depth:8 enabled:true scaling:off origin:(0,0) degree:0"
EOF
"$installer" --dry-run
[[ ! -e "$base" ]]
reject "$capture"
"$installer"
"$capture"
grep -Fq "external = \"$a\"" "$dest/desk_profile.lua"
grep -Fq "builtin = \"$b\"" "$dest/desk_profile.lua"
cp "$dest/desk_profile.lua" "$box/saved"
reject "$capture"
"$capture" --replace
cp "$HOME/list" "$box/valid"
for edit in 's/enabled:true/enabled:false/' 's/origin:(0,0)/origin:(10,0)/' 's/degree:0/degree:0;bad/' 's/external screen/built in screen/' 's/^displayplacer /example /'; do
  sed "$edit" "$box/valid" > "$HOME/list"
  reject "$capture" --replace
  cmp "$box/saved" "$dest/desk_profile.lua"
done
echo "Persistent screen id: 00000000-0000-4000-8000-000000000003" >> "$HOME/list"
reject "$capture" --replace
printf 'return {commandTab=false}\n' > "$dest/options.lua"
cp "$init" "$box/original"
"$installer"
cmp "$init" "$box/original"
grep -q 'commandTab=false' "$dest/options.lua"
cmp "$box/saved" "$dest/desk_profile.lua"
"$installer" --uninstall
[[ ! -e "$init" && ! -e "$dest" ]]
"$installer" --uninstall
printf 'local untouched = 42' > "$init"
cp "$init" "$box/original"
reject "$installer"
cmp "$init" "$box/original"
"$installer" --merge
"$installer" --merge
cp "$init" "$box/merged"
echo '-- later changes' >> "$init"
reject "$installer" --uninstall
grep -q 'later changes' "$init"
cp "$box/merged" "$init"
"$installer" --uninstall
cmp "$init" "$box/original"
mv "$init" "$box/previous"
ln -s "$box/previous" "$init"
reject "$installer" --merge
cmp "$box/previous" "$box/original"
echo 'install: capture, invalid layouts, upgrade, merge, rollback and symlink checks passed'
