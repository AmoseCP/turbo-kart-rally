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
for platform in Windows Linux macOS; do
  "$godot" --headless --path godot --export-release "$platform"
done
# Keep the entry URL stable but give every build its own asset URLs.
revision="${GITHUB_SHA:-$(git rev-parse HEAD 2>/dev/null || echo local)}"
web="rally-${revision:0:12}"
"$godot" --headless --path godot --export-release Web "../release/web/$web.html"
mv "release/web/$web.html" release/web/index.html
unzip -p release/TurboKartRally-macOS-universal.zip '*.pck' > release/mac.pck
for file in release/TurboKartRally.{exe,x86_64} "release/web/$web.pck" release/mac.pck; do
  check_game --main-pack "$PWD/$file"
done
(
  cd release
  tar -czf TurboKartRally-Linux-x86_64.tar.gz TurboKartRally.x86_64 -C .. LICENSE docs/Godot.md
  test -s "web/$web.wasm" && test -s web/index.html || exit 1
  test -s "web/$web.icon.png"
  grep -Fq "src=\"$web.js\"" web/index.html
  grep -Fq 'window.rallyReady' web/index.html
  cp ../LICENSE web/LICENSE.txt
  (cd web && zip -q -FS ../TurboKartRally-Web.zip index.html "$web".* LICENSE.txt)
  shasum -a 256 TurboKartRally.exe TurboKartRally-Linux-x86_64.tar.gz \
    TurboKartRally-macOS-universal.zip TurboKartRally-Web.zip > Rally-SHA256SUMS.txt
)
