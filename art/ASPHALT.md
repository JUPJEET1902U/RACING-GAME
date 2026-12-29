# Circuit surface sources

| Input | Creator and license | File used in Godot | Preparation |
| --- | --- | --- | --- |
| [Asphalt Track](https://polyhaven.com/a/asphalt_track) [diffuse](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_track/asphalt_track_diff_1k.jpg), [OpenGL normal](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_track/asphalt_track_nor_gl_1k.jpg) and [roughness](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_track/asphalt_track_rough_1k.jpg) | Dimitrios Savva, Poly Haven. [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), verified on the individual asset and [library license](https://polyhaven.com/license) pages | res://asphalt_grain.png | Downsampled to 512². Packed tangent normal XY, scaled monochrome reflectance and roughness in RGBA. Original two-metre scale retained. |
| Original resurfacing mask | Veloce Riviera project, created for this circuit | res://asphalt_wear.png | Seeded 512 × 2048 RGB tile containing variation, patches and repairs, and streaks. |

The loader in `road_surface.gd` uses the packed aggregate on both tiers and adds the repair mask on High. Both imports enable mipmaps and preserve the packed data channels. Neither shader fetches external resources.

To regenerate the input textures, put the three JPG files above in the same directory and run `python3 art/pack_asphalt.py /path/to/maps` with NumPy, Pillow and SciPy installed. The shader's wetness control defaults to zero.
