#!/bin/sh
set -eu

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
desktop_dir="${PROMPTER_DESKTOP_DIR:-$HOME/Desktop}"
app_name='大字提词器（离线版）.app'
app_path="$desktop_dir/$app_name"

if [ ! -f "$source_dir/prompter.html" ]; then
  echo '请把 install-macos.command 和 prompter.html 放在同一个文件夹。' >&2
  exit 1
fi
if [ -e "$app_path" ]; then
  echo '桌面已有大字提词器（离线版），请先将旧图标改名后再安装。' >&2
  exit 1
fi

build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT HUP INT TERM
built_app="$build_dir/$app_name"

/usr/bin/osacompile -o "$built_app" <<'APPLESCRIPT'
on run
    set readerPath to POSIX path of (path to resource "prompter.html")
    try
        do shell script "/usr/bin/open -b com.google.Chrome " & quoted form of readerPath
    on error
        do shell script "/usr/bin/open -b com.apple.Safari " & quoted form of readerPath
    end try
end run
APPLESCRIPT

/bin/cp -X "$source_dir/prompter.html" "$built_app/Contents/Resources/prompter.html"
plist="$built_app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Delete :CFBundleIdentifier' "$plist" 2>/dev/null || true
/usr/libexec/PlistBuddy -c 'Add :CFBundleIdentifier string com.paulus.teleprompter.offline' "$plist"
/usr/bin/codesign --force --deep --sign - "$built_app"
/usr/bin/codesign --verify --deep --strict "$built_app"
/bin/mv "$built_app" "$app_path"

echo "已安装：$app_path"
echo '双击桌面的「大字提词器（离线版）」即可使用。'
