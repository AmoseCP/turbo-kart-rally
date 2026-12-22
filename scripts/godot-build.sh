#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
if [[ "$godot" == godot && -x /Applications/Godot.app/Contents/MacOS/Godot ]]; then
  godot=/Applications/Godot.app/Contents/MacOS/Godot
fi
mkdir -p release/web
"$godot" --headless --path godot --import
check_game() {
  local output
  output=$("$godot" --headless --path godot "$@" --quit-after 8 -- --test 2>&1)
  echo "$output"
  [[ "$output" == *"TEST results"* && "$output" != *"ERROR:"* ]]
}
check_game
for platform in Windows Linux Web macOS; do
  "$godot" --headless --path godot --export-release "$platform"
done
unzip -p release/TurboKartRally-Godot-macOS-universal.zip '*.pck' > release/mac.pck
for file in release/TurboKartRally-Godot.{exe,x86_64} release/web/index.pck release/mac.pck; do
  check_game --main-pack "$PWD/$file"
done
(
  cd release
  zip -q -j TurboKartRally-Godot-Windows-x64.zip TurboKartRally-Godot.exe ../LICENSE ../docs/Godot.md
  tar -czf TurboKartRally-Godot-Linux-x64.tar.gz TurboKartRally-Godot.x86_64 -C .. LICENSE docs/Godot.md
  test -s web/index.wasm && test -s web/index.html || exit 1
  cp ../LICENSE web/LICENSE.txt
  (cd web && zip -q ../TurboKartRally-Godot-Web.zip index.* LICENSE.txt)
  shasum -a 256 TurboKartRally-Godot-*.zip TurboKartRally-Godot-*.tar.gz > Godot-SHA256SUMS.txt
)
