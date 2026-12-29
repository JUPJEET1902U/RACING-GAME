# Veloce Riviera

An arcade GT race on the fictional Costa Ligure circuit. Take on five rivals over two laps or run a one-lap time trial against your own ghost. The garage has eight paint finishes. Records, paint and settings stay in the browser's local storage for the current origin.

## Play

Serve the contents of `web/` with a static HTTP server. For example, from the repository root run

```sh
python3 -m http.server 8080 --directory web
```

Open the server's index page in a WebGL 2 browser. All assets and engine files are included. No package installation, build, external network connection or cross-origin isolation headers are needed. Keep all the files in the directory together. Opening the HTML directly via a file URL can block WebAssembly loading.

Use a browser with hardware acceleration enabled. The game switches to lighter meshes, shorter scenery draw distances, simpler shaders and reduced rendering resolution during races when it detects low frame rates. You can also select **Controls → Graphics** to choose High or Fast. Software WebGL can be very slow even in Fast mode.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Accelerate / brake | W / S or ↑ / ↓ | RT / LT |
| Steer | A / D or ← / → | Left stick |
| Drift | Space | X |
| Nitro | Shift or N | A |
| Change chase camera | C | Y |
| Pause or resume | P or Esc | Start |
| Select | Arrows and Enter | D-pad and A |
| Sound / fullscreen | M / F | On-screen buttons |

On touchscreens play in landscape. Auto gas starts enabled for touch and is available in Controls. Steer into bends before the chevrons. Tap the brake to cut entry speed, then hold drift through the turn to build nitro. Following a rival within 5–25 metres also charges it. Save nitro for the exit onto a straight.

## Development

Open `project.godot` in Godot 4.7.2. The GLBs and WAVs are ready for import. The main scene builds the circuit from a closed spline. `world.gd` and `scenery.gd` generate the landscape, structures and trackside meshes. `race.gd` runs the driving model, collisions, rivals and race timing. `game.gd` manages the cameras, input, modes, effects and persistence.

Run the deterministic headless checks from the project root with

```sh
godot --headless --import
godot --headless --script tests/race_test.gd
```

To regenerate the export with matching Godot web templates installed, run `python3 art/export.py`. The script exports the single-threaded Web preset, writes license notices and enables native Web Audio buffer looping for continuous sounds.

The editable hero car is in `art/Veloce.blend`. The optional regeneration commands below overwrite the generated models and audio. They use Blender 4.3.2 and Python with NumPy.

```sh
blender -b -P art/build_car.py
blender -b -P art/build_rival.py
python3 audio/synthesize.py
```

Third-party software and font licenses are included in `web/NOTICES.txt`.
