# Turbo Kart Rally • Godot 4.7

On Windows x64, download and run [TurboKartRally.exe](https://github.com/AmoseCP/turbo-kart-rally/releases/latest/download/TurboKartRally.exe) directly. All game data is embedded.
On macOS or Linux, extract the archive and open the app or run `./TurboKartRally.x86_64`. On Steam Deck, add the Linux
executable as a non-Steam game in Desktop Mode and use the Gamepad layout.
Leave Proton off. Pass `-- --handheld` on high-resolution handhelds to cap
3D rendering at 1280 by 800 and disable MSAA. Use `-- --windowed` for a window.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Select | Arrows | D-pad or left stick |
| Confirm / back | Enter / Esc | A / B |
| Gas / brake | W / S | RT / LT or A / B |
| Steer | A / D | Left stick or D-pad |
| Drift | Space | RB or X |
| Item | E | LB or Y |
| Rear view | C | L3 or R3 |
| Pause | Esc | Start |
| Mute | M | View |
| Exit from title | Esc | Y |

Confirm a driver to focus RACE. Move up to change class and laps.
Begin accelerating during the last second of the countdown for a boost.
Hold drift while turning and release when charged for a mini-turbo.
Steering follows the course with lateral control and an outward force on bends.

## Development

Import godot/project.godot into Godot 4.7.2 and press F5. The scene is built
by GDScript at runtime. The GLBs, portraits and race.json are already included.
scripts/godot-assets.js records the original browser-side asset conversion.
The native game uses no JS or browser runtime.

Install the Godot 4.7.2 release templates and run bash scripts/godot-build.sh
from the repository. Set GODOT to the engine executable if needed. The script
runs a seeded race and checks the embedded game data in all four exports with
the local Godot engine. This check does not execute foreign platform binaries.

Engine license and third-party notices are available at https://godotengine.org/license/
and https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt.


## Publishing

The Publish Godot game workflow builds Windows x64, Linux x64, universal macOS
and single-threaded Web. Changes to the game on main deploy the web build to
GitHub Pages. A manual run on main also redeploys Pages. Push a new v-prefixed
version tag to publish the standalone Windows executable, three archives and SHA-256 checksums to GitHub Releases.
The macOS app is ad hoc signed and has no Apple notarization.

To host the Web ZIP locally, extract it and run `python3 -m http.server 8080`
inside the extracted folder. Visit http://localhost:8080 in a WebGL 2 browser.
