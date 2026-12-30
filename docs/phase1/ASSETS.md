# Veloce Riviera · Phase 1 environment assets

This manifest covers the circuit overhaul relative to `d8c42c3`. Paths beginning with `res://` are relative to the Godot project root. The checked-in models and textures are ready for Godot import. The browser reads them from the local game pack. Source links and download tools are for artists rebuilding the assets.

## Licensed source materials

All five Poly Haven materials below are released under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) per the [Poly Haven asset license](https://polyhaven.com/license). This permits modification and redistribution in the game. Credits are included for provenance. Each title links to the asset page. The file lists identify the 1K JPEG sources and their checksums.

| Source | Creator | Godot imports | Size per map and use |
| --- | --- | --- | --- |
| [Marble Cliff 02](https://polyhaven.com/a/marble_cliff_02) · [files](https://api.polyhaven.com/files/marble_cliff_02) | Amal Kumar | `res://coast/marble_cliff_02.jpg`, `res://coast/marble_cliff_02_nr.jpg` | 1024 × 1024 · cliff strata and rock outcrops |
| [Gravel Ground 01](https://polyhaven.com/a/gravel_ground_01) · [files](https://api.polyhaven.com/files/gravel_ground_01) | Rob Tuytel | `res://coast/gravel_ground_01.jpg`, `res://coast/gravel_ground_01_nr.jpg` | 512 × 512 · exposed ground and verges |
| [Sparse Grass](https://polyhaven.com/a/sparse_grass) · [files](https://api.polyhaven.com/files/sparse_grass) | Amal Kumar | `res://coast/sparse_grass.jpg`, `res://coast/sparse_grass_nr.jpg` | 512 × 512 · ground cover |
| [Rock Wall 06](https://polyhaven.com/a/rock_wall_06) · [files](https://api.polyhaven.com/files/rock_wall_06) | Dimitrios Savva (photography), Dario Barresi (processing) | `res://coast/rock_wall_06.jpg`, `res://coast/rock_wall_06_nr.jpg` | 512 × 512 · terrace masonry and gallery |
| [Asphalt Track](https://polyhaven.com/a/asphalt_track) · [files](https://api.polyhaven.com/files/asphalt_track) | Dimitrios Savva | `res://asphalt_grain.png` | 512 × 512 · asphalt aggregate at a two-metre repeat |

[Terrain packing](../../art/surface_pack.py) resamples the diffuse, ambient occlusion, OpenGL normal and roughness maps with a Lanczos filter. The color image blends 60% occluded diffuse with 40% original diffuse. Each `_nr.jpg` stores normal X and Y in red and green, and roughness in blue. The terrain shader varies projection, coverage, tint and wet-looking rock near the waterline. The gallery reuses the wall color map.

[Asphalt packing](../../art/pack_asphalt.py) downsamples the OpenGL normal, diffuse and roughness maps. RG stores the tangent normal X and Y, B stores scaled monochrome diffuse, and A stores roughness. See [Circuit surface sources](../../art/ASPHALT.md) for direct input links. Both quality tiers use this map. High adds the original wear mask below.

**Signage.** The existing `res://fonts/display.ttf` is Barlow Condensed Black Italic by [The Barlow Project Authors](https://github.com/jpt/barlow), used unchanged on gantries, marshal posts and braking boards. Its [SIL Open Font License 1.1](../../fonts/barlowcondensed-OFL.txt) is also included in [the web notices](../../web/NOTICES.txt).

## Original artwork and geometry

The Veloce Riviera project created the following assets. The source column identifies the editable files or generators in this repository. No additional third-party license applies to the original work. The CC0 dedication above covers the listed Poly Haven inputs and does not grant a license to the game.

| Asset | Source | Runtime resource and preparation |
| --- | --- | --- |
| Limestone outcrops | [Headlands.blend](../../art/Headlands.blend) · [headlands.py](../../art/headlands.py) | `res://coast/headlands.glb` contains three faulted rock shapes at three detail levels each. Blender recalculates normals, projects UVs, triangulates and smooths by angle. Godot instances the meshes at different scales and uses the shared coast material. |
| Terraced houses, shops and bell towers | [Ligure.blend](../../art/Ligure.blend) · [build_riviera.py](../../art/build_riviera.py) | `res://riviera/Ligure.glb` contains four building styles at three detail levels and one upper-terrace tower at two levels. Near meshes include recessed trim, shutters, awnings, flower boxes and projecting balconies. `res://architecture.gd` places the pieces with a fixed seed. |
| Wall, roof and trim atlas | [build_riviera.py](../../art/build_riviera.py) | `res://riviera/masonry.png` is a 512 × 512 procedural atlas of plaster, terracotta, stone and painted trim. RG stores normal X and Y, B roughness and A diffuse variation. `res://riviera/plaster.gdshader` uses the second UV set to select a tile. `res://riviera/distant.gdshader` uses vertex colors. |
| Vegetation | [botany.py](../../art/botany.py) · [foliage.gd](../../foliage.gd) | `res://foliage.png` contains six 512 × 512 cells in a 1536 × 1024 RGBA atlas. Curved, instanced plant meshes use palm fronds, pine needles, olive leaves, grass, flowers and bark. `res://foliage.gdshader` applies wind and alpha cutouts. |
| Weathering and color variation | [surface_pack.py](../../art/surface_pack.py) | `res://coast/weather.jpg` contains three scales of seamless seeded noise at 512 × 512. Terrain, structures, sky, mountains and water share this texture. |
| Road wear | [pack_asphalt.py](../../art/pack_asphalt.py) | `res://asphalt_wear.png` stores seeded variation, sealant patches and streaks in a 512 × 2048 RGB tile. `res://road_surface.gd` binds the road maps for `res://asphalt.gdshader` and `res://sprint.gdshader`. |

### Geometry assembled in Godot

These assets are generated from source at scene setup. They have no separate model downloads. The shared [mesh builder](../../mesh_batch.gd) batches geometry against the [existing course](../../course.gd).

| Source | Geometry and materials |
| --- | --- |
| [coast/terrain.gd](../../coast/terrain.gd) | Coastal slopes, cliffs, shoulders, terraces and retaining walls. Uses `res://coast/terrain.gdshader` and the reduced `res://coast/terrain_fast.gdshader`. |
| [circuit.gd](../../circuit.gd) | Road mesh, grid, markings, kerbs, drainage, barriers, rails, signs, catch fencing, lights, utility poles, gantries and marshal posts. Uses the road maps, `res://trackside.gdshader`, `res://catch.gdshader` and the existing `res://simple.gdshader`. |
| [crossings.gd](../../crossings.gd) | Stone gallery and cable-supported viaduct. Uses `res://crossings.gdshader` and the existing simple shader. |
| [world.gd](../../world.gd) | Mountain ridges, sea, sky, lighthouse promontory and yacht placements. Reuses the project's [scenery.gd](../../scenery.gd) boat and tower meshes. Uses `res://alps.gdshader`, `res://sea.gdshader` and `res://sky.gdshader`. |

## Rebuild and validate

Both exported glTF 2.0 files passed checks for buffer lengths, finite vertex attributes, unit normals and in-range triangle indices. The nine headland meshes contain 2,736 triangles and the fourteen town meshes contain 19,158 triangles across all detail levels. These counts describe the source libraries. Runtime counts depend on the camera and instance visibility.

The production tools for these assets were Blender 4.3.2 with its bundled glTF exporter and NumPy, Godot 4.7.2, and Python 3 with NumPy, Pillow and SciPy. Forge MCP was unavailable. The models and generated atlases use local tools. No paid generation service is required.

1. **Preserve hand edits first.** The Blender scripts rebuild the scenes from scratch and overwrite both editable files and GLBs. Run these commands from the project root to regenerate the model kits, architecture atlas and foliage atlas.

   ```sh
   blender -b --python-exit-code 1 -P art/headlands.py
   blender -b --python-exit-code 1 -P art/build_riviera.py
   python3 art/botany.py
   ```

2. **Regenerate the surface maps only when needed.** The four terrain materials require `curl` and network access for this step. The script fetches the current Poly Haven file lists and checks the downloaded files against the listed checksums. For asphalt, place the three linked JPEGs from [ASPHALT.md](../../art/ASPHALT.md) in one directory, retaining their filenames. Raw downloads are not stored in the repository. Changes upstream or to image encoders may change output bytes.

   ```sh
   python3 art/surface_pack.py
   python3 art/pack_asphalt.py /path/to/asphalt-jpegs
   ```

3. **Check model imports.** Use `godot --headless --import` and inspect the two GLBs as imported scenes. The headland kit has nine meshes named `Slab{variant}_{lod}`. The town kit has fourteen meshes named `Casa{style}_{lod}`. Preserve the mesh names, local pivots, normals, tangents and UV sets. Town meshes also require the `Pigment` color attribute. The object layout in the Blender files is for inspection. Runtime transforms come from Godot.

4. **Bake the inland terrain continuation** with `godot --headless --script art/bake_hills.gd`. This triangulates the hinterland, validates its 684 shared boundary edges against the track-following slopes, and writes `coast/foothills.res`. The high detail shader blends the baked terrain into the cliff loft.

5. **Rebuild the static game** with `python3 art/export.py` and the matching Godot web templates. This refreshes `web/` and its license notices. The editable art and documentation directories contain `.gdignore` files to keep source material and review images out of the game pack. Regeneration is optional for playing the checked-in export.
