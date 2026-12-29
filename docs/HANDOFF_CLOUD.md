# Veil of the Mandate (V25 Freeflow → V32) — Cloud Session Handoff

**Date:** 2026-12-29 (11:00 AEDT / 00:00 UTC)  
**Single Canonical Repo:** `anka-ventures-labs/veil` — branch **`main`** (everything reconciled & pushed; no more public/private split, `/Users/NM/Projects/Veil-private` retired, obsolete PR #3 closed).  
**Engine:** Godot `4.7.2-stable` Standard (`tools/godot.sh` holds `.godot/run.lock`; run tests via `sh tests/check.sh ...`).

---

## 1. What Is Reconciled & Live on `main`

1. **Consolidated V25 Freeflow 17 + Act V WIP (`dda275f` → `8574b41`):**
   - Full 5-act campaign (95 missions, 26 story-gated relationships, voiced Chalk Two opening/closing radio performances + lip-sync in `game/story/performances.json`, 12-room Combat Practice with Endless toggle, zero-quality-loss CPU/watch/NPC/HUD optimizations, Wanderlust-style WebGL 2 delivery stack + Chrome audio unlock + gap-bridging worklet).
   - **Round-3 Playthrough Overhaul (`5d4ef96` → `8574b41`, `VERDICT: SHIP`, 16 suites / 3,200+ assertions, 0 failures):**
     - **Combat feel:** Exact-match neutral `Hip Throw` (`R → Left-click` only, no hijacking mid-string combos or target redirects), restored `catch_knee` push-down & counter variety, widened flying/tornado kick approach range, selective flashy Riposte launches, all 11 pre-existing `game_fight`/`game_flow` failures resolved.
     - **Story, time-travel & Act V:** Iraq → ancient China language mystery across Act I (`ford_date`, `crossing_one`, Tian), Act II (`vega.after`), and Act IV (`pike.wave`); organic Ghost legend (`Nobody → The Ridge Demon → The Ghost → The Ghost of Cloud Mountain`, internal IDs preserved); 5 guard future-tech disbelief callout buckets (`witchcraft`, `iron_fire`, `flash`, `dark_demon`, `cqc_shock`); premature spoilers removed (`end_act_2`, Act III title card, Act IV Cao office, Act III Lan); 3-red-stitch timeline unified; early optional Hong/Hu trainers; 14/14 romance partners covered in `epilogue.json` (`went.home` + `stayed`); 8 Act V `radio.reached` goodbyes; Blind Qi `end_ear_qi` camera fixed.
     - **Visuals & HUD:** Fixed Eli's finale close-up expression (`last_call.gd`), warm farmhouse supper room (`ford_table.gd`), warm actor-only night cutscene lighting (`cinema.gd`), neutral Tian beard/Yan hair (`people/hair.gdshader`), `end_weather_stay` valley overlook, Act III/IV hinge movement, unclipped key strip (`? All controls` always visible), 9-row Title menu, stacked top-centre HUD arbitration, 2-column no-scroll Practice menu with `Endless practice` & `Fighting moves` at top, `▲/▼` height cues on markers/beacons, masked real Cao among doubles, pale dark-edged night/NVG binocular reticle, MSAA 2× floor on Compatibility.

2. **Browser & CPU Performance Pass (`perf/browser-5x`: `ae5b720` → `27a7cb0` → `5441472`, merged to `main`):**
   - **Web delivery:** 6-way parallel pipelined streaming (`tools/web/steady.js`), versioned Cache Storage of decoded pieces (`tools/web/courier.js`), early `index.wasm` preload + Brotli quality 6 (`tools/web/pack.mjs`, `tools/web/shell.html`), reusable Chrome CDP benchmark harness (`tools/web/bench.mjs`).
   - **CPU & WebGL 2 review-and-fix (`27a7cb0`, Console Astra):** Pooled raycast & integer spatial hash (`game/main.gd`), zero-alloc typed simulation/watch/crowd/combat/skeleton/world loops, cached HUD text measurements & dirty-flag UI/minimap/page redraws, Web combat grade merged into the depth pass (`ui/fight_light.gdshaderinc`, `people/v25/focus.gdshader`), and market/FX shader pre-warming before title.
   - **Verified on `27a7cb0`:** All 8 gameplay suites (including `fight` 186/0, `flow` 374/0), `lint.sh`, all 3 city `game_budget.gd` checks, Forward+ pixel parity (`<0.07/255` RGB MAD), and `node tools/web/test.mjs` passed.
   - **Measured Chrome 159 (M2, 1280×720) checkpoint:** Cold boot dropped **`71.90 s → 42.04 s`** (warm `34.03 s`), practice entry `6.64 s`, combat **`10.72 FPS`** with `2.07 s` max stall during 12 s of Finishing moves. **Note:** The 5× browser FPS target is **NOT yet achieved** — see Priority #1 below!

3. **Atum-World V32 Lead Character Wired into Eli (`t3/v32-eli-character-integration`: `1ce9606`, merged to `main`):**
   - Full integration doc & rollout blueprint in [docs/ATUM_V32.md](ATUM_V32.md).
   - Wired V32 skin (`dermis25/lead.skin`), calibrated iris, strand hair (`hairdata/lead2.res` + `lead_silks26_1.res`), and retargeted V32 run (`kinetics27/performances/lead-run.dyn`) from `anka-ventures-labs/atum-world-assets` (`studio/restore-v32` @ `a15490a`), adding only **+1.92 MiB** while preserving Veil's fitted skeleton, all 67 melee contact poses, outfits, riding, and `wake`/`last_call` facial/lip-sync rigs.
   - Verified before merge: **1,188 checks passed, 0 failed** (`fight` 186, `flow` 374, `practice` 17, `traveller` 88, `eli`/`body` 41, `first_light` 443, `riding` 39) + Forward+, Compatibility, and focused Chromium WebGL 2.

---

## 2. Standing Owner Rules (Carry Forward!)

1. **ONE canonical repo only (`anka-ventures-labs/veil`, `main`).** No public/private repo splitting; strip any stale over-cautious split/license warnings.
2. **Strict Visual Model Boundary:** ALL visual work (UI/UX, shaders, lighting, cameras, meshes, animations, cutscene blocking, mission spatial staging, WebGL 2 rendering, V32 character visuals) → **Claude Opus, Claude Fable, or Codex Astra ONLY — NEVER Neon.** Neon handles non-visual engineering, copywriting, story/mystery dialogue, JSON data, and coordination ONLY.
3. **Never discard working Freeflow 17 / Act V / V32 craft** without a clear, verified defect.
4. **Honest measurements only:** Report exact FPS, boot times, stall times, and any remaining caveats transparently.

---

## 3. Exact Next Priorities for the Cloud Session

### Priority 1 — Finish the True 5× Browser Performance Target (10.7 FPS → 45–60 FPS, Cold Boot <15 s)
Astra's `27a7cb0` checkpoint verified zero regressions and improved cold boot (`71.9 s → 42.0 s`), **but browser combat is still 10.72 FPS with a 2.07 s stall** (and Astra had to stop before finishing the campaign/NVG/save-reload Chrome pass). To hit a real **4×–5×** browser leap without losing quality:
1. **Profile the 93 ms/frame budget in Chrome WebGL 2** (use `tools/web/bench.mjs` + Chrome DevTools GPU/CPU trace on a live `1280×720` combat frame):
   - Measure **JS/WASM CPU ms** vs **WebGL GPU/draw-call/shadow/MSAA-resolve ms**.
   - Check `game/settings.gd` on WebGL 2 Compatibility: directional shadow atlas (`3072`/`4096`), positional shadow atlas (`2048`), MSAA 2× + `focus.gdshader` `hint_screen_texture`/`hint_depth_texture` resolve cost, Retina `devicePixelRatio` backing resolution, and `world/city.gd` / `nature` draw calls (remember `use_occlusion_culling.web=false`!).
   - Fix the remaining `2.07 s` combat compile stall (identify which exact material/particle/V25/V32 shader compiles lazily on first hit in Practice and pre-warm it during `#wait`).
   - Revisit PCK size (`tools/lighter.py` / supplemental district PCKs / WebP or BasisU/ETC2 texture compression on Web) to push cold boot from `42 s` down toward `10–15 s` and warm boot under `5 s` without softening close-up faces or weapons.
2. **Rebuild & full-verify WebGL 2 after merging V32 Eli:**
   - The live bundle `v-7e6021786fe9` in `/Users/NM/Veil-browser/` was built from `27a7cb0` (just before V32 Eli merged). On the next build, run `sh tools/web/build.sh` from combined `main` so WebGL 2 ships **both** the perf gains AND V32 Eli, and verify full campaign, NVG, audio RMS, and save/reload in Chrome!

### Priority 2 — Roll Out the Remaining 99 Atum-World V32 Characters (`docs/ATUM_V32.md`)
Follow the tested blueprint in [docs/ATUM_V32.md](ATUM_V32.md):
1. Build and test the **female fitted-wardrobe & skeleton mapping** first (current fitted path asserts `_me.sex == "m"`), starting with priority female principals (**Lan, Su Yin, Wu Qing, Vega, Sai Feng**).
2. Roll out in **5-character batches** from `anka-ventures-labs/atum-world-assets` (`studio/restore-v32`), sharing animation masters and base materials, keeping ordinary crowds on Stock LODs.
3. Implement **on-demand supplemental district/character PCKs** (`ProjectSettings.load_resource_pack(path, false)`, ≤10 MiB/character, ≤20 MiB/district, ≤5 MiB base Web PCK growth) so 100 photoreal characters never bloat initial Web boot!

### Priority 3 — Re-Verify Combined `main` Full Suite on Cloud Runner
Because this wrap-up happened right before closing the MacBook, run the full combined verification pass on `main` at the start of the cloud session:
```sh
bash tools/workshop/lint.sh
node tools/web/test.mjs
sh tests/check.sh fight flow practice eli body first_light traveller palace guide acts act3 act4 campaign
```
*(Mac-local note for when reopening the MacBook: `/Users/NM/Veil-V25` is at `8574b41` and `/Users/NM/Veil-browser/` is at `27a7cb0` (`v-7e6021786fe9`); sync `/Users/NM/Veil-V25` and rebuild `/Users/NM/Veil-browser/` once the cloud perf + V32 pass is complete.)*
