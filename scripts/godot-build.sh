#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
if [[ "$godot" == godot && -x /Applications/Godot.app/Contents/MacOS/Godot ]]; then
  godot=/Applications/Godot.app/Contents/MacOS/Godot
fi
mkdir -p release/web
cmp LICENSE godot/LICENSE.txt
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
unzip -p release/TurboKartRally-macOS-universal.zip '*.pck' > release/mac.pck
for file in release/TurboKartRally.{exe,x86_64} release/web/index.pck release/mac.pck; do
  check_game --main-pack "$PWD/$file"
done
(
  cd release
  tar -czf TurboKartRally-Linux-x86_64.tar.gz TurboKartRally.x86_64 -C .. LICENSE docs/Godot.md
  test -s web/index.wasm && test -s web/index.html || exit 1
  cmp web/index.png web/index.icon.png
  cp ../LICENSE web/LICENSE.txt
  (cd web && zip -q ../TurboKartRally-Web.zip index.* LICENSE.txt)
  shasum -a 256 TurboKartRally.exe TurboKartRally-Linux-x86_64.tar.gz \
    TurboKartRally-macOS-universal.zip TurboKartRally-Web.zip > Rally-SHA256SUMS.txt
)
