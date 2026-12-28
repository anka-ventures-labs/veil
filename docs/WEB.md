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

## Verification

Run `node tools/web/test.mjs` for the pack, HTTP negotiation, ETags, a truncated
piece retry, byte-for-byte reassembly and WebGL hooks. With the bundle running
on port 8766, `node tools/web/check-live.mjs` checks the published HTML, scripts,
WASM and every decoded piece against the export manifest. On a machine with a GPU:

```sh
bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/game_views.gd -- /tmp/veil-gl world street hunt title
```

Check the log for shader and script errors and inspect the stills. For browser
acceptance open the published root, check the title, enter a campaign, and
verify pointer capture, movement and a save/reload in the same profile. Check
the countryside when Lan finds the soldier after the convoy. In the first
WebGL 2 campaign check this terrain appeared almost uniformly pale. Browser
visual parity remains open. HTTP and native compatibility checks alone cannot
establish browser performance.
