# Browser build

The Web preset uses Godot 4.7.2's single-threaded WebAssembly engine and WebGL 2.
It needs no cross-origin isolation. This is a desktop browser game with a locked
viewport. The mobile viewport rules do not add touch controls or mobile texture
exports. Keep several GiB of memory and free disk space available: the browser
downloads the entire game before play, including all three cities. Close other
game tabs before launching on a memory-constrained Mac.

## Build and run

Use Node.js 20+, Python 3 with Pillow and Godot 4.7.2 Standard. Install the
official export templates in the editor, or install just the release template
from the [standard template archive](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)
on macOS with:

```sh
unzip -jo Godot_v4.7.2-stable_export_templates.tpz templates/web_nothreads_release.zip -d "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
```

Run from the repository root:

```sh
sh tools/play_web.sh                         # build, publish locally and open
sh tools/web/build.sh                        # build only
"$HOME/Veil-browser/Play Veil.command"       # open an existing bundle
node "$HOME/Veil-browser/serve.mjs" "$HOME/Veil-browser/page" --port 8766
```

The last command runs in the foreground; stop it with Ctrl+C. The double-click
launcher leaves its localhost server running so a reload works. To stop it,
identify the listener with `lsof -nP -iTCP:8766 -sTCP:LISTEN`, confirm the Node
process is this bundle's server, then `kill PID`. Never run a second listener on
the same port. Use `VEIL_BROWSER` to change the output directory and `GODOT`
to select the engine binary. Optional private sharing on a configured tailnet:
`tailscale serve --bg --https=8451 http://127.0.0.1:8766`. This changes the
browser origin and therefore the save location.

## Sound and combat practice

If the title shows **Click or press a key for sound**, click the city or press
an arrow key. A fresh browser profile may block audio until that gesture.
The hint disappears when the game's audio context starts. If it remains
silent, check the tab's mute setting and Settings → Sound and words.

On Web and desktop, choose **Combat practice** at the title. Market practice
starts with four guards, Surrounded with six, Endless pressure with six and
five pairs in reserve, and Market brawl with four street fighters. The existing
pressure drill ends after the last pair. Each round starts in Lingzhou with all
seven moves learned. Enter restarts the same drill, even after defeat. Escape
opens Resume, Restart practice, Controls, Settings and Back to title. Practice
disables campaign saves, including quicksave and autosave. Back to title
restores the campaign slots.

## Delivery

`tools/release.sh web OUT` prepares a disposable project from tracked files.
Stage any new assets first. On macOS it uses copy-on-write clones where
available. `tools/lighter.py` applies the existing Web texture caps only there.
The source textures, native imports and Forward+ settings stay intact. Allow
at least 3 GiB free, more on filesystems without cloning or under swap pressure.
The build removes its work directories on exit.

`node tools/web/pack.mjs OUT PACKED --lean` reads a fresh `index.html` export
and writes to an empty directory. It splits the pack at 16 MiB, writes the
decoded sizes into `pieces.js` and compresses with Brotli. `steady.js` rebuilds
the stream for Godot. `courier.js` verifies each decoded length and retries each
interrupted piece up to five times, keeping earlier pieces. WASM streams directly.
The packer makes the 4.7.2 JavaScript progress wrapper return its read promise
so failed streams reach the engine's retry logic and eventually the shell's
Retry button. If the template changes, check this patch before repacking.
The shell uses the same `init` and `preloadFile` calls as Godot's `startGame`,
then paints a separate preparation message before `start` calls synchronous
WebAssembly code. On first launch the browser can spend tens of seconds linking
the city shaders. The progress percentage measures transfer only. A rising
`veilSteady.retries` indicates a transfer problem. The Web export skips the
editor's artwork preflight, which otherwise loads and drops large textures
before the city loads them again.

`node tools/web/publish.mjs PACKED PAGE --lean` hashes the files, installs
`v-<hash>` before replacing the root HTML and keeps previous versions for open tabs.
Remove old version folders only after those tabs are closed. The lean page requires
`serve.mjs`: it negotiates Brotli, decompresses for identity clients and marks
versioned assets immutable. Omit `--lean` from both steps to retain raw files too.

The shell, renderer hooks and delivery pattern follow Wanderlust. `renderer.js`
patches known GLES3 shader text and packed vertex attributes before Godot starts.
Check `veilRenderer` in the console after any engine update: unexpected text
increments `strange`. No Wanderlust shader recordings are bundled. Veil compiles
its own shaders on first use, so a cold launch may pause after transfer.

## Audio path

`audio/general/default_playback_type.web=0` selects **Stream** in Godot
4.7.2's project settings. The default Web value, 1, selects **Sample**, which
plays buffers through browser nodes separately from the engine mixer. Stream
keeps the QOA recordings, procedural impacts, reverb and limiter in the same
Godot mix. Both `index.audio.position.worklet.js` and `index.audio.worklet.js`
must load as JavaScript under the versioned base URL.

`pack.mjs` exposes the engine's own context to the shell at initialization.
The shell listens for state changes and calls `resume()` inside the gesture.
The packer also prepends Wanderlust's `bridge.js` to the output processor only.
It uses the last 170 ms of audio to cover silent blocks between slow frames,
fading over 350 ms and crossfading back over 5 ms. This can briefly extend
a sound into intentional silence. Direct, unpacked Godot exports omit these
packer hooks. Recheck the JavaScript initialization match when upgrading Godot.

For a browser check, attach an `AnalyserNode` to the `godot-processor`
worklet in parallel with its destination. In a fresh profile verify that
`AudioContext.state` changes to `running` after interaction. Inspect
`getFloatTimeDomainData` for nonzero RMS at the title, on a menu selection
and when a guard lands a hit. Check for processor errors and failed requests
as well. A successful HTTP response alone cannot verify playback.

## Terrain texture units

Godot 4.7.2 GLES3 numbers material textures in declaration order, including
samplers later optimized out by the driver. On a 16-unit WebGL 2 device the
shadow atlas uses unit 13. In the original export `m_dusk_b` (`sampler2D`)
and `directional_shadow_atlas` (`sampler2DShadow`) both used 13. Chrome rejected
the lit terrain's `drawElements(TRIANGLES, 1920, UNSIGNED_SHORT, 0)` with
`INVALID_OPERATION`. The depth pass could still draw, leaving flat pale ground.
The BPTC arrays and their mip chains uploaded successfully.

Keep `surface_maps.gdshaderinc` and the five land textures before the air
include in both `country.gdshader` (Lingzhou and Yunjing) and `dryland.gdshader`
(Last Well). This puts `dusk_b` on 9 and the sky lookup on 10; the remaining
three cloud maps are unused by terrain. The sky functions must still precede
the surface varyings because they share local names. No change to scan sizes,
light equations or the vendored sky is needed. After an engine upgrade inspect
the **lit** program's active sampler values with `getUniform` at draw time.

## Verification

Run `node tools/web/test.mjs` for the pack, HTTP negotiation, ETags, a truncated
piece retry, byte-for-byte reassembly, startup order, gesture resume,
stereo gap bridging, terrain sampler order and WebGL hooks. With the bundle running
on port 8766, `node tools/web/check-live.mjs` checks the published HTML, scripts,
WASM and every decoded piece against the export manifest. On a machine with a GPU:

```sh
shots=$(mktemp -d)
bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/scene_views.gd -- "$shots" world 'found#0'
bash tools/godot.sh --rendering-method forward_plus --fixed-fps 60 --script res://tests/game_views.gd -- "$shots" world street title
```

Check the log for shader and script errors and inspect the stills. For browser
acceptance open the published root in a fresh GPU-enabled profile and check the
title. Start a campaign, skip the convoy with Escape twice, then press Enter at
the act card. Look for cracked soil, the shaded bank and cast shadows when Lan
finds the soldier. After waking in Stone Ford, click the game to lock the pointer
(the scene transition itself has no browser user gesture). Check mouse look and
WASD, save in the pause menu, allow IndexedDB to sync, reload and choose Continue
in the same profile and origin. Check the WebGL console and `veilRenderer.strange`.
Godot sends warnings to stderr; the shell displays them as warnings, including
the existing Lingzhou navigation mesh overlap diagnostic.

For pointer capture, verify `document.pointerLockElement` is the canvas after
the click and `null` in the pause menu. Chrome on macOS requires the window to
be active. A locked desktop can still accept automated input and turn the
camera without granting capture. A rejected request logs a warning; refocus
the game and click again. Keyboard prompts use the physical binding on Web,
where Godot cannot look up the active keyboard layout.

Measure startup from navigation through removal of `#wait`, recording when
the preparation message first appears. Note whether the profile and driver
cache are cold. For frame times sample `requestAnimationFrame` intervals with
new WebGL draws for ten seconds after the scene settles. Record the canvas
size, location, mean and p95, and report first-use shader stalls separately.

### M2 reference run, 2026-12-28

Chrome 159, ANGLE Metal, 1280×720, local `v-6dba2674b8cf`: preparation at
18.65 s, title at 47.80 s in a fresh profile, title at 25.89 s on reload.
The OS shader cache may have been warm. The convoy, roadside rescue, wake,
farmhouse and yard rendered; the ground had visible texture and shadows in
all three places. Web was darker than Forward+ in the rescue and market.
Across five loads, zero WebGL errors, console errors, retries or unexpected
renderer matches. Mouse look, movement and same-profile save/Continue worked.
Successful pointer capture still needs a foreground desktop check. See the
2026-12-28 session log for frame times, warnings and fixture locations.
