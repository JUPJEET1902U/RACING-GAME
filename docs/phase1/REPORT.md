# Veloce Riviera Phase 1

## Review images

The paired captures use the same chase camera, 1,152 × 648 render size, High tier, opponent positions, speed and course distance. The baseline is the committed `main` build. The new captures were generated from `development/realism-overhaul`.

| Circuit location | Before | Phase 1 |
| --- | --- | --- |
| Start and harbor, m −42 | ![Before at the harbor](screenshots/harbor-start-before.jpg) | ![Phase 1 at the harbor](screenshots/harbor-start-after.jpg) |
| Pine cliff, m 561 | ![Before on the cliff](screenshots/pine-cliff-before.jpg) | ![Phase 1 on the cliff](screenshots/pine-cliff-after.jpg) |
| Bridge inlet, m 1330 | ![Before at the bridge](screenshots/bridge-inlet-before.jpg) | ![Phase 1 at the bridge](screenshots/bridge-inlet-after.jpg) |
| Mountain turn, m 2140 | ![Before in the mountains](screenshots/mountain-turn-before.jpg) | ![Phase 1 in the mountains](screenshots/mountain-turn-after.jpg) |

Additional frames show the closer chase camera and an elevated circuit view in [the captures folder](screenshots/). The browser screenshot records an active race using its automatically selected Fast tier.

## What changed

The original course frame and race systems remain in place. New art follows the existing 2,733 m road and adds a triangulated inland landscape, limestone strata, an inlet under the viaduct, a masonry gallery, a cable supported bridge, terraced Riviera architecture, instanced Mediterranean trees and undergrowth, detailed road surfacing, kerbs, railings, roadside signs, utility lines, track lighting and a layered sea and mountain horizon. The principal modeled kits have editable Blender sources. The source assets and their licenses are recorded in [ASSETS.md](ASSETS.md).

The track corridor test found no intersecting static geometry across its 1,085,065 inspected triangles. All 1,182 foliage roots meet the ground within 0.0161 m. The terrain bake also checks every one of the 684 shared edges against the road-following terrain loft.

## Checks

- `godot --headless --script tests/race_test.gd` passed. Coast lap time was 83.60 s, the nitro lap was 80.48 s and the time trial was 43.14 s. All ranked first in the deterministic regression.
- `godot --rendering-method gl_compatibility --audio-driver Dummy --script art/qa/clearance.gd` passed with 5,354 mesh instances, 1,085,065 triangles, 1,182 unique foliage roots and zero failures.
- The Godot web export served from a local Python static HTTP server loaded in Chromium and entered an active race. All required files loaded from localhost. The browser reported zero external requests, failed requests or JavaScript errors.
- WebGL testing used Chromium SwiftShader, which is software rendering. The browser automatically selected the game's Fast tier. The capture in `screenshots/browser-race-fast.jpg` shows gameplay with the race timer advancing.

The static files are in `../../web/`. `index.html`, `index.js`, `index.pck`, `index.wasm` and both Godot audio worklets are included. The folder was tested from a plain static server with no runtime network dependencies. Total files in `web/` are about 47.9 MB.

## Performance comparison

The repeatable capture runs use Godot 4.7.2, Compatibility renderer, Mesa llvmpipe software OpenGL, a 1,152 × 648 viewport, 14 identical course positions and both quality tiers. The game renders six 60 Hz spaced poses at each position. The medians below omit the first two frames at each position. The CSV files in this folder contain every sample.

| Tier | Median frame time, before → after | p95, before → after | Visible draw calls, median / max after | Visible triangles, median / max after | Reported CPU / GPU time after |
| --- | ---: | ---: | ---: | ---: | ---: |
| High | 294.7 → 132.3 ms | 505.3 → 238.6 ms | 341 / 377 | 154,318 / 169,493 | 122.9 / 123.2 ms |
| Fast | 83.8 → 58.5 ms | 208.5 → 83.9 ms | 74 / 89 | 50,970 / 54,766 | 48.9 / 52.9 ms |

These are measurements on software rendering, not representative device frame rates. Godot's reported video memory rose from 28.1 to 61.7 MiB in High and from 31.1 to 64.7 MiB in Fast. No physical GPU or mobile browser was available, so the 60 FPS target and hardware GPU times remain unverified. The draw call and triangle budgets were met in this capture, but mobile memory and performance need a real device pass.

## Files and commits

The core implementation is in `world.gd`, `coast/`, `circuit.gd`, `foliage.gd`, `architecture.gd`, `crossings.gd` and their shaders. Editable Blender art and build tools live in `art/`. The new terrain and clearance tools are under `art/qa/` and `art/bake_hills.gd`. Reproducible license, build and test notes are in this directory.

The branch preserves incremental commits from baseline measurement through materials, vegetation, crossings, architecture, integrated track and terrain, license documentation, clearance verification, landscaping and export evidence. The commit list is available with `git log --oneline main..development/realism-overhaul`.

## Remaining limits and Phase 2 notes

No geometry or race regression was found in the checks above. Hardware performance, mobile memory use, and LOD appearance on real devices still need measurement. The software browser selected Fast automatically, so its image does not represent High tier hardware rendering. Continue from the branch tip for Phase 2. The current work changes environment art and rendering only. Vehicle, race and audio systems remain the project baseline for that later phase.
