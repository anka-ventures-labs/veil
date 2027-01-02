# Browser build: Ghost in the Twelfth Year of Zhao (V25 Freeflow)

The Web preset uses Godot 4.7.2's single-threaded WebAssembly engine and WebGL 2.
It needs no cross-origin isolation. The default build uses desktop GPU textures.
Use the mobile export below for phones and tablets. The opening city and
practice arenas load first. Allow several GiB of memory and free disk space.
Close other game tabs on devices with limited memory.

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
to select the engine binary. Keep the V25 bundle on loopback. Changing the
browser profile, hostname or port changes the save location.

## Playing on a phone or tablet

Use a recent WebGL 2 browser with ASTC and ETC2 support and a reliable Wi-Fi
connection. Allow several hundred MB for the city, plus on-demand performers.
Campaign equipment and dialogue download on first use. The border and
capital download separately on the first trip. Check the current mobile
manifest for sizes, since the desktop measurements below use different textures. Devices with limited RAM may close the tab. The mobile
build keeps the original texture dimensions, character rigs and anti-aliasing.
On high-density screens it targets roughly 1440 × 810 pixels for the 3D scene,
with a minimum scale of 50%. Text and touch controls stay at panel resolution.

From a Mac on a **trusted private network**, choose one command. The address
on en0 must be the Mac's Wi-Fi address. These servers have no authentication.
Keep the private cast off public networks and stop the server with Ctrl+C.

```sh
VEIL_HOST="$(ipconfig getifaddr en0)" sh tools/play_cast.sh --web --mobile
VEIL_HOST="$(ipconfig getifaddr en0)" sh tools/play_web.sh --mobile
```

The first command uses the [private V32 installation](ATUM_V32.md). The
second uses the bundled cast. Open the printed address on the phone and
rotate to landscape. Without VEIL_HOST both commands serve only on loopback.
To start the existing private build again without re-exporting, run

```sh
cd "$HOME/Veil-mobile-cast-browser"
node serve.mjs page --port 8768 --host "$(ipconfig getifaddr en0)"
```

- Move with the left stick, push past the ring to sprint. Look by swiping the
  open area or hold the look stick to keep turning. A thumb that holds Fire, Aim
  or any other fight button also turns the view when it moves.
- The buttons change with what he does, and each set is short:
  - Walking: Use (large), Jump, Crouch, Strike, Wheel.
  - A fight: Strike (large), Heavy, Guard, Dodge, Grab, Wheel. Tap Guard to
    counter or hold to block. Heavy keeps its own button because the combos mix it
    with light strikes. Cut appears if he has his knife, Use when there is somebody
    to finish or something to take, Crouch while he can still hide.
  - A gun or crossbow: Fire (large), Aim, Reload, Jump, Wheel, Crouch. Tap Aim to
    keep the sights up, tap it again (Lower) to put them down, or hold it. Put away
    shows while nobody is after him.
  - The scope: Fire (large), Breath under the other thumb, Zoom, Lower. Two fingers
    zoom as well. Swipe to aim: the look stick is not there. Adjust opens lean, distance and crouch. Reload shows once a round
    is gone.
  - Riding: Strike or Fire (large), Jump, Aim, Get off, Walk or Trot, Wheel.
- A button that comes and goes always has the same place, so the thumb can learn it.
  The sets are `CALM`, `FIGHT`, `SHOOT`, `SIGHTS`, `FINE` and `RIDE` in `ui/touch.gd`.
  Anything that decides what is shown must also be part of `mode` in `_layout()`.
  Everything else (swap guns, glass, remedies, throwing) is under More.
- Tap a door, a chest or a person close by, or the prompt in the middle, to use
  it. Hold Wheel and drag to choose. More opens inventory shortcuts, map,
  equipment and lessons.
- Settings starts with Touch: move the buttons, their size and transparency, look
  speed, look stick, aim help, tap to use, vibration and automatic sharpness.
  Vibration appears only where the browser offers it. Safari on iPhone does not.
- Tap a cinematic to advance one line. Skip asks twice. Rotating to portrait
  pauses active gameplay. The overlay appears automatically for coarse touch
  pointers. Developers can also pass `-- --touch` to Godot.
- On an iPhone, Share and Add to Home Screen opens the game without Safari's bars.
  That copy keeps its own saves. Android hides its bars after the first tap.

`window.veilScreen()` in the page reports the safe area and the size in points,
from which `ui/touch.gd` derives the size of the buttons and keeps clear of a
notch. Static touch buttons, stick rings and the minimap cache into
`UPDATE_ONCE` `SubViewport`s (`ui/layer_cache.gd`, capped to 2048 px on tablets)
while moving stick knobs share one procedural atlas and HUD shapes/text batch
into triangle arrays and grouped font passes (`ui/canvas_batch.gd`), keeping
phone interface draws to 5–14 per frame (down from 105–202). `tests/ui_draws.gd`
checks the 25-draw ceiling under `gl_compatibility`.

`game/pace.gd` measures real frame times in play, prefers an even 30 FPS over
uneven 20s, learns whether lowering 3D resolution helps on the device (saved in
`user://pace.cfg`), and restores render scale near level 0–1 when lower rungs
bring less than 7 %, cutting only shadows, crowd, LOD and far animation rates.
Every two seconds it publishes a compact status string (`< 160` characters) to
`window.veilPace` with ladder state, 3D triangles/draws, visible people, active
page or cutscene, place/mission and seconds of play. `tools/web/census.js`
provides an ad-hoc WebGL 2 pass counter (`await veilCensus(n)`) and is not
loaded by the normal page. `tests/touch_views.gd` draws every state for a phone
and a tablet.

Append `?fps=1` to the game URL to see the browser frame rate during play.
For a reproducible layout check on a computer with desktop GPU textures, use
`node tools/web/bench.mjs --page "$HOME/Veil-cast-browser/page" --touch --width 844 --height 390 --practice --runs 0 --capture build/phone`.
This emulates touch and screen size. Measure performance on the target device.

### One private address for both GPU formats

After preparing both private exports, link the published directories under
one folder outside the repository. The server checks WebGL 2 texture support
and selects the matching package. Both routes share the same origin for saves
and `/cast/`. Keep the listener private. The root enables the FPS counter
by default. Use `/?fps=0` to hide it.

```sh
root="$HOME/Veil-dual"
mkdir -p "$root"
ln -s "$HOME/Veil-cast-browser/page" "$root/desktop"
ln -s "$HOME/Veil-mobile-cast-browser/page" "$root/mobile"
python3 -B tools/workshop/cast32/build.py --stage "$root"
node tools/web/dual.mjs "$root" --port 8768
```

If this Mac is already connected to Tailscale, run
`tailscale serve --bg --https=8451 http://127.0.0.1:8768` in another terminal
and use the printed HTTPS address on the same tailnet. To stop that route
run `tailscale serve --https=8451 off`.

### Private device measurements

To enable the optional playtest screen, start the dual server with a
dedicated log directory outside the web root and repository. In another
terminal, watch reports from the most recent session.

```sh
node tools/web/dual.mjs "$HOME/Veil-dual" --port 8768 --records "$HOME/Veil-Performance"
node tools/web/report.mjs "$HOME/Veil-Performance" --watch
```

Choose **Start performance test**. A small POST checks upload access before
any game assets transfer. **Live** indicates an acknowledged upload. If
upload fails, the meter shows **Offline** and retries. If the initial check
fails, **Record locally** keeps the measurements on the device. Tapping the
meter stops measurement and downloads a JSON copy (last 1,440 windows).
Open a downloaded file with `node tools/web/report.mjs FILE.json`.
**Play without sharing** opens the unchanged game without the profiler.
No measurements are enabled without the server flag.

The server accepts only the listed numeric counters, a random per-launch
session key, phase and graphics pack. It timestamps each record and limits
storage to 8 MiB per UTC day. It removes logs older than seven calendar days
on startup and hourly while running. The collector has no read endpoint.
Keep it behind the same private access controls as the game.

Interpret five-second windows using the following conventions.

- Only animation callbacks submitting draws contribute to the frame rate.
  Backgrounding the browser resets the interval. A 45 FPS frame has a
  22.2 ms budget. The 60 FPS budget is 16.7 ms. Look at p95, the worst
  interval and the number over 50 ms alongside the average.
- `cpu95` covers wall time inside the rendering callback including driver
  stalls. `before95` ends at the first draw and `submit95` starts there.
  These percentiles need not refer to the same frame. GPU samples cover
  the first draw through the end of the callback on browsers with
  disjoint timer queries. Missing samples mean unknown GPU time.
- Draws and triangles are per-frame means. `auxTriangles` is a heuristic
  for square and 2:1 offscreen targets. It cannot isolate every shadow pass.
  Link counts, slow assets and long tasks can explain individual hitches.
  JS heap measurements exclude some WebAssembly and graphics allocations.
- The play phase includes the title, menus and fighting. Travel covers
  the equipment and region download screen. Boot and load times, decoded
  bytes, cache hits, retries, pack and cast request counts are cumulative.
  A session with just a connection record never reached the game script.

## Sound and combat practice

If the title shows **Click or press a key for sound**, click the city or press
an arrow key. A fresh browser profile may block audio until that gesture.
The hint disappears when the game's audio context starts. If it remains
silent, check the tab's mute setting and Settings → Sound and words.

Choose **Combat practice** at the title. **Endless practice** (on by default)
and **Fighting moves** stand at the top of the page, with all twelve rooms
below them in two columns. Up once from the first room selects the toggle.
Endless practice replenishes
opponents and lets you get back up. Turn it off for a single round.
Try **Finishing moves** and press E at a distance for a flying kick.
Enter resets the round. Escape opens the practice menu, including **Choose
a round** and **Return to title**. Practice leaves campaign saves untouched.

## Delivery

`tools/release.sh web OUT` prepares a disposable project from tracked files.
Stage any new assets first. The copy starts at `Veil/project.godot` with
project-relative paths. It includes the V25 face and body resources, V25
notices, campaign data and both sound banks. On macOS it uses copy-on-write clones where
available. `tools/lighter.py` halves only the two ground and wall arrays,
invalidating just their copied imports. The Web export also omits unreferenced
props. Desktop builds retain BPTC by default. Set VEIL_WEB_COMPACT=1 only
for an experimental smaller desktop build that trades some texture quality
for S3TC compression.
The source textures, native imports and Forward+ settings stay intact. Allow
at least 3 GiB free, more on filesystems without cloning or under swap pressure.
The build removes its work directories on exit.

`node tools/web/pack.mjs OUT PACKED --lean` reads a fresh `index.html` export
and writes to an empty directory. The packer preserves resource data, paths,
flags and checksums. It parses each `.import` file in the PCK to route assets
into separate Godot packs: `index` (permanent MEMFS core: scripts, UI, V25
performers, local clothing and faces, horses, sound banks and region
`ways.json`/`horizon.json`),
`lingzhou` (boot-cached Lingzhou world meshes/textures/nature/props, mounted
for `raise_world()` and evicted from Emscripten MEMFS with `FS.unlink` plus
`ArrayBuffer.transfer(0)` once cached in Godot; re-hydrated from Cache Storage
on travel), `campaign` (weapons, voices, story-only props and regional
close-up faces that can first load after arrival), `regions` (shared regional buildings), `border` and `capital`
(including `art/far/plain.*`). The shell fetches each deferred pack only when
requested and offers a plain message with Retry on connection failure before
changing the campaign or destination. Use `VEIL_WEB_SINGLE=1` to retain
the original layout. To compare all packed files with a fresh export, run
`node tools/web/verify-volumes.mjs OUT/index.pck PACKED`. To check a
running dual server, run `node tools/web/check-live.mjs http://127.0.0.1:8768/mobile/`
and repeat for `desktop/`.

#### Memory on a phone

iOS ends a page at 2,048 MB and the browser says "Can't open this page". The limit
counts **graphics memory too**, because iOS books the graphics process's share to the
page. So add both processes of a simulator before comparing. The phone's own reports
(`JetsamEvent-*.ips`, Settings > Privacy > Analytics Data) name the limit and the size.
These things keep the page small where `veilMobile` is set or `VEIL_WEB_MOBILE=1`:

- `shelf.js` fetches every 1 MiB piece once, keeps it in a database on the phone
  (IndexedDB `veil-shelf`), and mounts each pack as a file that is read from there.
  Godot reads synchronously on the main thread, so the shelf uses a synchronous request
  to the address of the piece's blob, about 2 ms each. Up to 80 MiB of pieces stay
  open. Do not leave them to the browser's HTTP cache: an iPhone dropped most of 300 MB,
  and every dropped piece came through the network in the middle of play.
  `window.veilShelf` counts `fetched` (downloads before the start), `far` (pieces the
  game waited for over the network, should be 0), reads and the slowest. Without a
  database (private window, full disk) the HTTP cache is used. The city's own pack
  waits in memory while the game starts and leaves it piece by piece with its use.
- `lighten.mjs` cuts the largest steps off ETC2 and ASTC textures while packing.
  `verify-volumes.mjs` compares bytes and so only suits the desktop pack.
- `shell.html` reports at most two device pixels to a point.
- `thin.gd` runs on the imported copy before the export. It packs the building
  shapes and drops their second copy for shadows: Stone Ford 305 to 154 MB, with the
  same points and triangles.
- `lighter.py` halves the boulders' loose pictures, which are unpacked at the start:
  53 to 13 MB.

| iPhone 16 Pro simulator, iOS 27, WKWebView | Before | After |
| --- | ---: | ---: |
| Packs held at the start, MiB | 671 | at most 40 |
| Page process, highest before the title, MB | 1,239 | 733 |
| Page process at the title, MB | not reached | 713 |
| Graphics process, MB | 945 before the title | 956 at the title |

The first column was stopped while it still compiled shaders, so its graphics
figure is from an earlier moment and the two do not compare. About 480 MB of what
remained there were meshes, which `thin.gd` came after. An iPhone 16 Pro reached the
title with the build of the last column and lost the page after two minutes of play. The simulator compiles shaders far slower than a phone
and enforces no memory limit: only the phone itself can settle that.

The packer splits each volume at 16 MiB, writes the
decoded sizes into `pieces.js` and compresses with Brotli. `steady.js` rebuilds
the stream in order, with up to six pieces in flight. The mobile export uses
1 MiB pieces (see Memory on a phone). The shell fills a single
buffer and hands it to the Godot 4.7.2 MEMFS bridge with ownership of the
complete index.pck or a complete deferred pack. Godot forwards the initial
ArrayBuffer unchanged. Wrap it in a Uint8Array at the filesystem write.
Passing that view to `preloadFile` instead makes Godot use its entire contents
as a string key. Deferred packs already arrive as views. Evicting a temporary
`/tmp/veil-*.pck` unlinks the file and calls `ArrayBuffer.transfer(0)` so the
backing store releases immediately instead of waiting for GC. Other writes retain
their usual copying behavior. `courier.js`
verifies each decoded length. On immutable versioned URLs it stores decoded
pieces in Cache Storage and falls back to HTTP if storage is
blocked or full. The stream retries an interrupted piece up to five times,
keeping earlier pieces. WASM streams directly.
The packer makes the 4.7.2 JavaScript progress wrapper return its read promise
so failed streams reach the engine's retry logic and eventually the shell's
Retry button. If the template changes, check this patch before repacking.
The shell uses the same `init` and `preloadFile` calls as Godot's `startGame`,
then calls `start`. One bar and one text cover the whole way. The transfer fills its
first 40 %. After that the game builds the city in steps and calls
`window.veilProgress(done, next)` before each. The shell hands the way to `next` to a
CSS transition, which keeps moving while WebAssembly blocks the page, and remembers
each step's pace for the next visit (`veil-pace` in local storage). The whole
percent below the bar is two wheels of digits, moved by keyframes made before each
step, so it counts while the page is busy too. `World.WEIGHTS`
holds the measured times. On first launch the browser can spend tens of seconds
linking the city shaders. A rising `veilSteady.retries` indicates a transfer problem. The Web export skips the
editor's artwork preflight, which otherwise loads and drops large textures
before the city loads them again. The normal Web launch draws a temporary
fitted actor, lights, impact, blood, smoke, blast and night-vision passes in
the market under `#wait`. The title is drawn again before the shell reveals
the canvas. Practice entry still includes rebuilding the stage.

On Web, when the depth card is active it also samples the shockwave offset
and applies the impact grade. Transparent particles draw over that grade.
The standalone canvas pass handles other hits and native rendering. Both
use `ui/fight_light.gdshaderinc`. No MSAA, shadow or render-scale reduction
is required.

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

Run `sh tests/check.sh practice` for all twelve rooms, both toggle states,
the lead mesh, practice save isolation and returning to the title.
Run `node tools/web/test.mjs` for the pack, HTTP negotiation, ETags, a truncated
piece retry, byte-for-byte reassembly, startup order, gesture resume,
stereo gap bridging, terrain sampler order and WebGL hooks. With the bundle running
on port 8766, `node tools/web/check-live.mjs` checks the published HTML, scripts,
WASM and every decoded piece against the export manifest. It also reads the
Godot 4.7.2 pack directory to confirm inclusion of the V25 cast and notices,
practice scripts, missions and gun audio.

The full city in desktop OpenGL previously caused a restart on an 8 GB M2.
On that machine use WebGL for the city and limit native Compatibility tests
to the greybox. On hardware with sufficient headroom:

```sh
shots=$(mktemp -d)
bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/scene_views.gd -- "$shots" world 'found#0'
bash tools/godot.sh --rendering-method forward_plus --fixed-fps 60 --script res://tests/game_views.gd -- "$shots" world street title
```

Check the log for shader and script errors and inspect the stills. For browser
acceptance open the published root in a fresh GPU-enabled profile and check the
title and practice rooms. Start a campaign and skip the convoy with Escape
twice. Look for textured ground, the shaded bank and cast shadows when Lan
finds the soldier. After waking in Stone Ford and dismissing the act card,
click the game to lock the pointer
(the scene transition itself has no browser user gesture). Check mouse look and
WASD, save in the pause menu, allow IndexedDB to sync, reload and choose Continue
in the same profile and origin. Check the WebGL console and `veilRenderer.strange`.
Godot sends warnings to stderr; the shell displays them as warnings, including
the existing Lingzhou navigation mesh overlap diagnostic.

The title, practice list, `found` and `wake` cover none of the renderer's hard
cases. Check these four in the browser as well, once at Low and once at High
quality, and compare each with the same still on Forward+:

| Check | How to reach it | What must be true |
| --- | --- | --- |
| Night | Walk the Lingzhou canal after 20:00, or watch `end_canal_walk` | Faces and the path can be read beside the lanterns, lantern glow has not turned into white discs, and dark areas show no banding |
| Fight | Combat practice, **Palace watch**, then **Finishing moves** | Sixteen guards keep the frame time measured below, the depth blur and light pools do not leave a black or frozen frame, and the prompts stay sharp above the ripple |
| Night vision | Play **The Night Watch** through `first_watch`, then put the goggles on by the gate | The green picture shows the yard and the fence, not a dark frame. Raise the binoculars: the pale reticle and its dark edge are both visible. Take the goggles off beside a lamp and exposure returns to normal |
| Storm | **Replay opening** at the title, through `storm` | Blown sand, the gate tower in the haze and the faces inside the truck all draw, the grade matches Forward+, and the change to the convoy set leaves no missing material |

For stills of the same scenes without a browser, use the Compatibility renderer:

```sh
bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/scene_views.gd -- "$shots" world Low storm first_watch end_canal_walk
bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --audio-driver Dummy --script res://tests/guide_views.gd -- "$shots" world Low fight night
```

These find missing textures and wrong exposure. They do not replace the browser
check: `tools/web/renderer.js` changes the exposure lines of the scene shader
only in the published bundle, and native OpenGL has more texture units.

At Low quality look along a tiled roof and through a lattice window while turning
slowly. Compatibility has no screen-space AA, so `game/settings.gd` keeps
MSAA 2× as the floor there. Crawling edges mean that the floor was lost.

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

See [SESSION_LOG.md](../SESSION_LOG.md) for measurements and caveats.

For repeatable Chrome measurements use Node 22+ (built-in WebSocket) and
Python 3 for temporary profile cleanup:

```sh
node tools/web/bench.mjs --practice --runs 1 --combat-sec 12 --capture "$shots" --json
```

This opens a disposable profile, reloads once, chooses Finishing moves and
presses E repeatedly. Inspect the menu, entry and end captures for a real
combo. The full sample includes first-hit stalls; the separate steady sample
excludes the first three seconds. These are browser animation-frame intervals,
not GPU timings. Without a route the default sample is the title. Both
automated routes require a disposable profile. To sample the first 12 seconds
of the opening after entry, skip the three films, then measure the farmhouse
and its map, run

```sh
node tools/web/bench.mjs --page "$VEIL_BROWSER/page" --campaign --runs 0 --profile --capture "$shots" --json
```

Check the captures for each phase. The route uses the real menu and skip
inputs. It does not wait for a particular line or force a fixed film time.

### Benchmark a checkout on the Mac

From the checkout with the Web template installed, run

```sh
sh tools/play_web.sh --benchmark --runs 0 --combat-sec 20
```

The benchmark builds into `build/web-benchmark`, uses a temporary loopback
port and Chrome profile, and closes both at the end. The regular launcher
and its saves stay separate. Use the same Chrome version, hardware, window
size and game settings on both revisions. Leave Chrome in the foreground.
Check the reported adapter and canvas size. At 1280×720 the frame budgets
are 22.22 ms for 45 FPS and 16.67 ms for 60 FPS. Inspect p95 and the worst
stall alongside the combat mean.

To inspect an existing benchmark build without another export, run

```sh
node tools/web/bench.mjs --page build/web-benchmark/page --practice --runs 0 --profile --json > trace.json
```

`--profile` adds instrumentation to the disposable browser only. Use the
ordinary run for FPS. The diagnostic run groups WebGL commands by viewport
size in `profile.frames` (or `calmProfile.frames` for idle sampling). It
counts instanced triangles, draws and program links. Equal-sized passes
share a bucket. `beforeDrawMs` and `callbackMs` are wall times and can
include driver stalls. `gpuMs` is available only for completed, valid timer
queries on supported devices. The profiler keeps at most 3,600 draw frames.
The boot and scene profiles report V8 heap, backing storage, live WASM
linear memory capacity and cumulative Resource Timing transfer bytes.
These counters can overlap. Keep them separate. `mainThreadMsPerFrame`
uses Chrome's renderer thread CPU clock around the sample. GPU queries
measure elapsed time including queued work and can overlap multiple frames.
Do not add them to CPU time or subtract them from the frame interval.

### Web rendering changes

Web skips the separate opaque depth prepass. Depth testing, shadow maps,
MSAA, resolution and mesh LOD settings stay in effect. Watch for extra
fragment cost on immediate-mode GPUs when profiling other devices.

For cities without distant block replacements, a horizontal visibility
mask projects inset cross sections of the existing solid occluder boxes
and caches the 4-face cube horizon per camera position `(x, y, z)` so pure
rotation runs only frustum plane checks. The camera pass tests city meshes,
rigid prop instances and surrounding country chunks against the frustum and
mask, hiding only static geometry with full bounds outside the view or behind
covered bins. The original batch bounds preserve mesh detail. Shadow casters,
doors, boats and wind-driven props remain independent. Run
`node tools/web/visibility.test.mjs` for deterministic ray checks.

The loading screen exercises the lead, a partner, a swing, light, impact, and
farmhouse variants. The farmhouse pass leaves the time and lantern pool
untouched so the first shadow slots still belong to the market lights.
The title clock runs and practice allows travel on foot, so both stages
keep scheduled characters, horses and chests. Only practice omits the
normal patrols, which its combat roster replaces. The particle pool keeps both shading modes live.
Identical embedded face shaders share code while each face retains its own
texture and uniform values. `people/blend_bake.gd` bakes constant figure and
face blend shapes once into WeakRef-shared 0-blend-shape meshes, merges
identical-material performer surfaces (`27 → 10` surfaces per character), and
on `gl_compatibility` amortizes static pose baking on settled fallen bodies
(1 part/frame) so motionless bodies run zero skinning or blend-shape passes
until carried, switched to a different detail level or recast. Searching
takes separate props without changing the pose. Copy both the original
mesh materials and the instance overrides onto a baked pose. Forward+
keeps live GPU shapes and the original performer meshes to avoid readback
during play. Monitor both boot time
and first-hit stalls after changing the cast.

On Compatibility the shared street materials carry the camera fade flag.
Loose props share overrides with the flag cleared, including when the
same mesh also stands in the street. This avoids exhausting the renderer's
instance uniform buffer. Lanterns use cube shadows on GLES because it
rejects dual paraboloids. Only shadow-casting rigid prop batches get a
shadow-only sibling, and quality small-caster limits apply to that sibling
while its camera subset only draws colour. Hide the sibling to disable it.
Disabling its shadows alone turns it into a second colour draw. Terrain
outside the view still casts within its ordinary shadow range.

### Bundled cast study, 1 January 2027

Godot 4.7.2 release Web export, Chrome 159 on a shared 8 GB M2 mini,
loopback from an external disk. The baseline was `58294fc`. Both used the
default settings and desktop BPTC assets. The 844 × 390 run emulated touch
on the Mac. It says nothing about a physical phone's GPU or thermal limits.

| Measurement | Before | After |
| --- | ---: | ---: |
| First fresh profile, seconds to title | 104.74 | 31.37 |
| Warm reload, seconds to title | 23.79 | 22.69 |
| Initial resource transfer, bytes | 596,540,765 | 596,518,953 |
| Chrome backing storage at first title, MiB | 1,488.75 | 736.79 |
| WASM capacity at title / after practice, MiB | 322.69 / 387.25 | 322.69 / 387.25 |
| V8 heap / backing storage after practice, MiB | 26.55 / 723.17 | 27.83 / 723.17 |
| Finishing moves entry after reload, ms | 2,270 | 744 |
| Finishing moves after reload, FPS / p95 ms / worst ms | 41.63 / 30.3 / 770.9 | 42.25 / 39.6 / 201.8 |
| Fresh practice profile, seconds to title | 39.74 | 38.30 |
| Fresh practice profile, FPS / p95 ms / worst ms | 45.33 / 30.9 / 208.8 | 46.41 / 30.9 / 178.6 |
| Fresh practice profile, main CPU / GPU query ms | 9.56 / 55.46 | 10.01 / 55.37 |
| 844 × 390 practice, FPS / p95 ms / worst ms | 52.37 / 30.0 / 150 | 53.92 / 22.0 / 140 |
| 844 × 390 practice, main CPU / GPU query ms | 8.66 / 41.87 | 7.79 / 41.55 |
| Film, FPS / p95 ms / worst ms | 50.08 / 29.8 / 98.9 | 49.88 / 30.0 / 100.7 |
| Film, main CPU / GPU query ms | 7.31 / 51.02 | 6.99 / 51.09 |
| Farmhouse, FPS / p95 ms / worst ms | 88.32 / 19.9 / 328.2 | 77.12 / 20.7 / 690.1 |
| Farmhouse, main CPU / GPU query ms | 6.79 / 21.79 | 6.57 / 22.92 |
| Farmhouse map, FPS / p95 ms / worst ms | 95.46 / 12.1 / 21.7 | 100 / 11.1 / 12.0 |
| Night market, FPS / p95 ms / worst ms | 38.02 / 31.7 / 740 | 44.46 / 30.1 / 90 |
| Night market, main CPU / GPU query ms | 11.73 / 55.08 | 10.14 / 50.69 |
| Night market, draws / frame | 1,201 | 1,375 |
| Night market map, FPS / p95 ms / worst ms | 99.50 / 11.4 / 28.7 | 99.75 / 11.8 / 20.7 |
| Native nape mesh creation, median ms | 17.16 | 12.25 |
| Native headless market, CPU ms / footprint MiB | 3.67 / 1,386 | 3.33 / 1,386 |
| Native headless map, CPU ms / footprint MiB | 1.07 / 1,390 | 1.09 / 1,390 |
| Native headless practice, CPU ms / footprint MiB | 2.35 / 1,420 | 1.87 / 1,419 |

Use `--practice --runs 1 --combat-sec 12` for the initial pair. The very
first machine run spent 95.18 s preparing the engine. A new Chrome profile
does not reset the Metal driver cache, so the first pair is not evidence
for a repeatable 3× startup gain. Both reloads hit all 46 cached pieces.
The desktop reload sample had high swap pressure and more intervals over
100 ms after the change (4 → 8). The pack copy is transient. After startup
both builds still hold the entire pack. The initial download barely changed.

The remaining web runs used `--runs 0 --profile --json` and either
`--practice` or `--campaign`. Touch also used `--touch --width 844 --height 390`
and a local draw counter. A local WebGL probe counted about 294 MiB of live
compressed texture uploads at the end of touch practice in both builds.
This excludes uncompressed surfaces, render targets and driver allocations.
The night test loaded the same disposable save in the market at (38, 0, 1),
yaw π/2, 21:00, then sampled 10 seconds. The farm and map used the new
campaign. These are single runs on a shared machine. The driver, OS caches,
fights and film cuts vary. Treat small differences cautiously.

The corrected lantern path costs real work. A farmhouse frame gained 201
cube shadow draws that GLES previously rejected. Both worst farmhouse
frames linked seven programs. The practice hitches also include work
before the first draw, with no program link on some long frames. These
results do not establish 45–60 FPS across the game or a sub-15 s cold boot.

The native simulation used the real city, seed 821, Medium, fixed 60 Hz,
60 settling frames and 240 measured frames per view. CPU is process user
plus system time per frame across threads from macOS proc_pid_rusage,
with end-of-sample physical footprint. Native memory was effectively flat.
The hair measurement covered seven uncached builds per practice partner.
The Mac's Metal compiler drove load above 200 before the first capture.
The rendered native test was stopped, so only headless CPU and memory
are reported for native.

### Review of the study, 1 January 2027

A second pass on the same machine repeated what one run could not settle.
Each heavy job ran alone under a lock; the load of other projects is given
because it moved the numbers. Raw reports, pictures and the disposable
tools are under `/Volumes/My Book/veil-web-work/review`; the method and the
full tables are in `graphics-cost.md` there.

**Finishing moves after reload**, four alternating pairs, `--practice --runs 1
--combat-sec 12`, load 4.3 to 7.8:

| | Before, median (range) | After, median (range) |
| --- | ---: | ---: |
| FPS | 42.74 (33.31 to 43.47) | 45.90 (43.21 to 47.09) |
| p95 ms | 38.9 (31.4 to 51.9) | 30.65 (30.0 to 31.4) |
| Worst ms | 315.1 (189.2 to 528.3) | 154.85 (140.5 to 330.0) |
| Entry ms | 848.5 (540 to 2,198) | 620 (568 to 798) |

The single run in the table above (p95 30.3 → 39.6 ms) was noise. The change
does not make combat hitch more.

**Farmhouse**, four alternating pairs, `--campaign --runs 0`, no profiler,
load 4.0 to 7.4. This sample is the first ten seconds after the film:

| | Before, median (range) | After, median (range) |
| --- | ---: | ---: |
| FPS | 90.9 (90.2 to 92.7) | 69.3 (56.3 to 86.1) |
| p95 ms | 19.9 (19.2 to 20.0) | 21.1 (20.0 to 21.9) |
| Worst ms | 235.3 (188.3 to 319.9) | 201.2 (180.0 to 261.9) |

The worst frame did not get longer (the 690 ms was one run). The frame rate
does not settle the question: the screen is 100 Hz and a farmhouse frame
costs about 9 ms without vsync, so each frame shows as 10 or 20 ms and the
share of each follows the machine's load. A fifth pair gave the opposite
order (before 72.7 then 68.4, after 81.6 then 91.8 FPS in the first ten and
next twenty seconds, load 7.9 and 18.3). In the steady room the new build
ran at 99 FPS with vsync, and switching only the lamp shadow pass off and on
twelve times each gave 10.07 against 10.09 ms a frame. Without vsync that
pass (201 to 380 draws, 1.5 to 3.0 M triangles into 128 × 128 maps) cost
0.15 ms median (−0.03 to 0.96, n=4). The same three large meshes are in all
twelve cube faces because they surround the lamps; no draw was found that
could go without changing the picture, and none is worth removing on this
chip.

**Correction.** The profile line "1280x720: 257 draws, 387 triangles" is not
the interface. GLES blends shapes and skins with transform feedback before
the first viewport of a frame is set, so the profiler files those passes
under the window size. In the practice ring 190 to 276 of those draws are
blend-shape and skinning passes; the interface is 37.

**Where a frame goes** (after build, vsync off, one kind of draw switched
off at a time, each sample between two untouched ones; "saves" is an upper
bound for removing the pass):

| Scene, untouched frame | Blend shapes and skinning | Main pass | Sun shadow | Lamp shadows | Glow, tone map, copies, interface |
| --- | ---: | ---: | ---: | ---: | ---: |
| Finishing moves, 18.3 ms (12.0 to 27.8) | 5.1 ms, of which 4.3 is blend shapes | 8.6 | 0.9 | none | not measured |
| Two fighters standing, 15.3 ms (15.1 to 16.1) | 4.7 to 4.9 | 7.5 to 7.8 | 1.1 to 1.7 | none | 0.3 to 0.5 each |
| Farmhouse, 9.15 ms (8.3 to 17.3) | 2.0 | 3.1 | 0.8 | 0.15 | 0.0 to 0.3 each |

The page's own thread used 7.1 to 7.7 ms of a combat frame. A quarter of the
pixels took 2.9 ms off the standing frame; MSAA 2× cost nothing measurable.
The night market sample is weak (the disposable save ends in an arrest):
28 to 37 ms a frame with 12 to 18 ms on the page's thread, main pass about
15 ms. The largest change that keeps the picture is to bake the figure and
face shapes that never change into the near meshes (at most 4.3 ms of a
combat frame); it is not in this branch.

**Pictures.** 697 pictures of the untouched new build, one every 0.35 s
through 85 s of Finishing moves, 88 s up and down the market street at dusk
and one walk indoors, were searched for white, black or flat frames: none.
In the contact sheets hair, hats and headcloths stay on every head, also on
people struck, falling and lying. The white screen and the floating hair seen
in a Chrome window during this review were the probe switching the main pass
or the skinning off, not the game.

### Characters the fonts lack

A desktop borrows a character missing from the three fonts in `fonts/` from
the system. A browser has nothing to borrow from and draws an empty box.
Neither "−" (U+2212) nor any arrow is in them. Shown text uses "–" (U+2013)
for minus, the key hints say "then", and the arrow in a ledger cell is drawn
with ink (`ui/artifact.gd`, `_arrowed`). The seal characters were always
drawn by strokes (`ui/ink.gd`, `GLYPHS`) and show in a browser as on a desktop.
`sh tests/check.sh glyphs` reads every string in the scripts, scenes and tables
and fails on a character that one of the fonts lacks.

The page rebuilt with this change, beside the build before it in one lock
hold (load 6.0): Finishing moves after reload 45.16 FPS, p95 30.8 ms, worst
209.2 ms against 44.92, 30.7 and 180.1. Its campaign route: film 50.08 FPS,
farmhouse 82.91 FPS with p95 20.1 ms, map 100 FPS, no error in the log, and
the map shows "–" on the zoom button and in its help line.

### Streamlining pass (`perf/neon-cuts`), 1 January 2027

Three-way alternating comparison (Latin-square interleaved, `n = 3` per build
per route, 27 runs total, zero `"timeout waiting for fence"`), Chrome 159 on
the same shared 8 GB M2 Mac mini, 1280 × 720, default desktop BPTC settings,
**vsync off** (`--disable-gpu-vsync --disable-frame-rate-limit`) so frames near
the 100 Hz display boundary are not quantized to 10/20/30 ms. Machine load and
swap across runs: Practice load 4.10–6.95, swap 3,684–4,849 MiB; Campaign load
4.66–8.43, swap 3,675–5,113 MiB; Night market (`dusk.save`, calm 18:52, 10 s
sample) load 3.95–10.26, swap 3,645–5,104 MiB. These are desktop Mac numbers;
they do not measure a physical phone's GPU, RAM or thermal limits.

| Measurement, median (range), n = 3 | `main` (`58294fc`) | `0ab3fa4` | `perf/neon-cuts` (`d665851`) |
| --- | ---: | ---: | ---: |
| Finishing moves combat, FPS | 43.75 (42.23–44.34) | 44.78 (44.57–45.61) | **65.64 (65.35–65.76)** |
| Finishing moves combat, p50 / worst ms | 21.30 / 305.4 | 21.00 / 174.3 | **14.30 / 84.0** |
| Finishing moves combat, frames ≥ 100 ms | 3 (3–9) | 2 (2–3) | **0 (0–0)** |
| Steady combat (after 3 s), FPS | 42.43 (42.25–42.75) | 42.98 (42.69–43.75) | **62.84 (62.40–63.02)** |
| Steady combat, p50 / worst ms | 22.00 / 166.4 | 22.00 / 130.5 | **15.00 / 70.1** |
| Practice entry after reload, ms | 876 (592–1,182) | 583 (507–756) | 770 (753–984) |
| Opening film, FPS | 50.08 (49.87–50.49) | 49.88 (49.87–49.95) | **71.46 (70.96–71.65)** |
| Opening film, p50 / p95 ms | 19.80 / 32.30 | 19.90 / 31.60 | **14.20 / 15.80** |
| Farmhouse, FPS | 92.97 (64.70–102.98)\* | 83.63 (50.11–86.99) | **100.29 (64.48–102.54)** |
| Farmhouse, p50 / p95 ms | 9.80 / 16.30 | 10.60 / 18.60 | **8.80 / 16.50** |
| Map, FPS (p50 ms) | 117.17 (8.20) | 124.10 (7.90) | **461.40 (2.10)** |
| Night market (`dusk.save`), FPS | 38.70 (33.91–40.25)\* | 38.65 (36.98–41.27) | **42.85 (40.41–47.03)** |
| Night market, p50 / p95 ms | 23.20 / 38.80 | 24.00 / 33.40 | **21.30 / 30.70** |
| Warm reload to title, s (practice) | 24.17 (23.58–27.45) | 24.26 (21.95–26.80) | **18.46 (18.00–18.57)** |
| Cold boot to title, s (practice / campaign / market) | 36.29 / 33.32 / 34.82 | 27.75 / 30.39 / 29.82 | **29.89 / 28.09 / 28.54** |
| Browser / WebGL console errors | 3,266–9,472 | 0 | **0** |

\*`main` (`58294fc`) threw thousands of `GL_INVALID_OPERATION` errors per run
because WebGL 2 rejected dual-paraboloid omni shadows; `0ab3fa4` and
`perf/neon-cuts` render full cube-map lamp shadows with zero errors.

Single-run `--profile` diagnostics on `perf/neon-cuts` (`d665851`, `errors = 0`,
`strange = 0`, `glError = 0`):

- **Download & MEMFS:** Initial HTTP transfer **491.28 MB** (down from 596.54 MB
  on `main` and 596.52 MB on `0ab3fa4`, **−105.2 MB / −17.6%**); permanent
  `index.pck` held in MEMFS **219.8 MiB** decoded (down from 722.0 MiB, **−69.6%**);
  Chrome backing storage at title / after practice **236.87 / 238.65 MiB** (down
  from 1,488.75 / 723.17 MiB on `main` and 736.79 / 723.17 MiB on `0ab3fa4`,
  **−67.0%** after practice); WASM linear memory after practice **322.44 MiB**
  (down from 387.25 MiB, **−64.8 MiB**); after Lingzhou → Border → Capital → Lingzhou
  travel, V8/browser JS heap **459 MiB** vs **892 MiB** on `0ab3fa4` (**−48.5%**).
- **Draws & CPU:** Combat draws **739.5/frame** (vs 969 on `0ab3fa4`), `1280×720`
  XFB+UI bucket **128.7** (vs 257, **−50%**), main-thread CPU **7.25 ms/frame**
  (vs 10.01 ms, **−27.6%**). Opening film main-thread CPU **5.49 ms** (vs 6.99 ms).
  Farmhouse main-thread CPU **5.08 ms** (vs 6.57 ms). Night market draws
  **1,225.8/frame** (vs 1,375–1,391), `1280×720` XFB+UI **156.5** (vs 339, **−53.8%**).
- **Lifecycle & resilience (`verify_lifecycle.mjs`):** Verified Title → Campaign
  over throttled network, Save → page reload → Continue, Campaign → Practice
  (Fighting) → Title → Continue, Lingzhou ↔ Border ↔ Capital travel (zero errors,
  all packs verified byte-for-byte across 2,318 resources), and cut connection
  (HTTP 503) during deferred `campaign` pack download: plain message (`"Could not
  load Campaign equipment. Check your connection."`) + Retry appeared in 7.84 s,
  and clicking Retry after restoring the connection completed cleanly with zero
  post-retry errors.

### Review build on perf/ship, 1 January 2027

Local bundled-cast release `v-1ff82dc061c9`, Godot 4.7.2 on a shared 8 GB
M2 Mac mini. Three alternating before/after pairs per route, Chrome 159
using ANGLE Metal at 1280 × 720, Medium, GPU vsync and frame limit off.
The table gives medians of the three runs. Each run used a fresh profile.
The first combat pair also reloaded before entering practice. Combat lasted
14 seconds, the night street used the same dusk save and 10-second sample,
and the opening sample lasted 12 seconds. The second opening pair waited
an extra 1.55 seconds for a truck capture after the fade.

| Scene | 0ab3fa4 FPS | Review FPS | 0ab3fa4 p95 ms | Review p95 ms |
| --- | ---: | ---: | ---: | ---: |
| Finishing moves | 45.21 | 62.55 | 33.4 | 33.3 |
| After the first three seconds | 42.91 | 58.91 | 33.3 | 33.5 |
| Night market | 33.12 | 38.79 | 49.2 | 33.8 |
| Opening | 50.16 | 71.12 | 31.2 | 16.4 |
| Farmhouse | 77.78 | 90.49 | 21.6 | 18.5 |
| Map | 105.30 | 351.38 | 10.5 | 3.7 |

All 18 browser runs reported zero GL and script errors and no fence timeouts.
Swap sometimes crossed 5 GiB during a run. Subsequent jobs waited for
recovery. Combat gained in all three pairs (60.36–64.05 FPS). The market
varied from 31.62–41.62 before and 36.09–40.16 after. Its longest stall
rose from 211.8 to 487 ms. This sample does not establish hitch-free play.

One separate profile recorded 560.11 MB of initial HTTP transfer and
280.89 / 281.87 MiB of backing storage at title / after practice, compared
with 736.79 / 723.17 MiB on the earlier `0ab3fa4` profile. The cost of
keeping the local cast and equipment available is about 43 MiB above
the previous optimization's practice measurement. The core PCK occupies
262.17 MiB decoded. All 2,318 exported resources matched after splitting.
Save, cache deletion, reload, Continue, practice and return passed. A 503
during campaign download showed Retry in 7.73 seconds and recovered.
With Cache Storage blocked, visits to the border, capital and border again
all returned to Lingzhou without errors. The 844 × 390 touch check used
Chrome emulation.

On this Mac the default Metal driver saturated the compiler services
on the baseline before the first capture. Both native builds instead ran
Forward+ through Vulkan on the M2. Fixed-step images against `58294fc`
matched in the title, daytime and night market, farmhouse, conversation and
combat. Small raster differences remained at marker edges and on the map.
On a warm repeat of 120 frames per scene, process CPU ms/frame went from
8.74 to 8.65 in town, 8.49 to 7.01 at night, 6.08 to 5.58 in combat and
2.42 to 1.67 on the map. Long frames occurred on both revisions, including
a 254 ms daytime frame on the review build. Both logged the same particle
shader leak on shutdown. The cold baseline also logged MoltenVK pipeline
cache write errors. Repeat on the owner's Metal driver before drawing
conclusions about its frame pacing.

For a phone page, publish with `--lean --shared`: pieces of the packs are then named by
their content and kept in `p/`, so an update downloads only the pieces it changed. Remove
old files from `p/` only when no `pieces.js` of a version still online names them.

### Phone 3D geometry cut (`perf/phone-triangles`), 2 January 2027

On tile-based phone GPUs, frame time scales with draw calls and vertex count rather
than pixel count: dropping the 3D render target to 480 × 221 left scenes slow while
drawing 1.2–2.1 M triangles per frame. All changes below are gated on `Mobile.on()`
(or `tools/web/thin.gd` during mobile exports); desktop builds are unchanged.

Measured in `gl_compatibility` at 874 × 402 (`--touch`, Low quality, 3D main + sun
shadow passes, UI hidden) before (`38dc44e`) and after (`perf/phone-triangles`):

| Scene | Before L0 (draws / tris) | After L0 (draws / tris) | Main + Shadow L0 | Before L6 | After L6 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Practice duel (2 fighters) | 275 / 1,659k | **134 / 729k** | 128 d + 6 d shadow | 215 / 1,370k | **105 / 710k** |
| Farmhouse room (10:00) | 236 / 1,232k | **100 / 336k** | 92 d / 315k + 8 d / 21k | 234 / 988k | **90 / 311k** |
| Opening film (`storm#0`) | 292 / 2,150k | **179 / 540k** | 164 d / 507k + 15 d / 32k | — | — |
| Market street (16:36, 37 ppl) | 459 / 1,484k | **236 / 804k** | 215 d / 760k + 21 d / 44k | 348 / 1,275k | **189 / 703k** |

What changed on phones:

- **People (`people/phone_mesh.gd`, `blend_bake.gd`, `person.gd`, `lips.gd`, `squad.gd`, `headwear.gd`, `tailor.gd`):**
  Compacted over-tessellated sub-parts (irises, ears, teeth, tongue) and added
  calibrated LODs (`edge_length` 0.015 / 0.042 for the 402-line phone target) to
  fitted faces and bodies while keeping `Head0` and `Body0` hands/arms 100% original
  at LOD 0 for close-up cutscenes; thinned `lead_groom.res` into 1 merged LOD mesh
  keeping 100% of main strands at close-up LOD 0 (47.7k tris), 2/3 at fight distance
  LOD 1 (31.8k tris) and 1/3 far (15.9k tris) over an opaque 3.5k-tri scalp cap
  pushed clear of simplified head chords so bright skin never shows through; scaled
  character `lod_bias` independently (`Person.phone_lod_bias`, never applied to
  close-ups or fight-distance hair); preserved LODs through `BlendBake`, `Lips`,
  `Tailor` and `Headwear`; dropped shadows on hair, props and inside-cab squad
  meshes and enforced `shadow_d2` / `shadows_enabled` on `_level > 0`.
- **Hills, trees and terrain (`nature/hills.gd`, `nature/trees.gd`, `world/planting.gd`, `world/country.gd`):**
  Simplified `hills.res` to ~25.7k tris across 360° merged into two 180° halves
  (fixing the origin-wrapping AABB LOD-0 trap); skipped `near` tree meshes, shared
  variant 1 + matching photo atlas, tuned phone mid-tree range (36–48 m, `mid_lod`
  0.30 → 0.18) and 64 m / 96 m culling cells, and merged ground plants per cell by
  material; greedily merged outer 4×4 / 3×3 and border 2×2 terrain chunks
  (215 → ~35 chunks).
- **City, dressing, chests and adaptive ladder (`world/city.gd`, `world/kit.gd`, `world/dressing.gd`, `world/world.gd`, `game/chests.gd`, `game/main.gd`):**
  Kept viewport `mesh_lod_threshold` at building-calibrated `5.5` (Low) across all
  adaptive rungs, stripped coarse importer LODs from tiny window-paper surfaces
  (`PhoneMesh.fix_paper_lods`), clamped building (`>= 0.28`) and prop (`>= 0.26`,
  lantern posts `>= 0.85`) `lod_bias` floors so near walls, lattice, shop signs,
  shelves, pots, barrels and lantern posts stay intact at every rung L0–L6;
  replaced per-building shadow duplicates with merged per-cell inset solid
  shadow meshes (outward face normals, 7 cm inward offset), kept foreground blocks (`plain_from` 55 m,
  L6 floor 48 m) and near props (`>= 30 m`) intact, disabled chest shadows, and
  tightened crowd `d0`/`d1`.
- **Opening film (`game/sets/storm.gd`, `game/sets/convoy.gd`):** Kept full desert
  thorn bush placement (140 bushes in exact baseline RNG spots with lighter 3-sided
  23-branch geometry) while thinning stones/pebbles, convoy tyres, cab details and
  particle counts; added a 1-draw `SHADOWS_ONLY` hull + 4-wheel cylinder shadow
  proxy to each trailing convoy truck so all three trucks cast grounded tyre shadows;
  disabled shadows on poles, markers and cab interior.
- **Export pre-bake & budget test (`tools/web/thin.gd`, `tests/game_budget.gd`):**
  Pre-bakes phone performer, groom, hills, mid-tree and fixed-paper building meshes
  at export time; `tests/game_budget.gd` checks phone mesh budgets unconditionally
  and live scene triangle/draw budgets plus near building/prop LOD integrity at L0
  and L6 under `--touch`.
