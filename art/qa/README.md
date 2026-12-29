# Static clearance test

Run from the repository root with the same Godot 4 executable used for the game.
The first command is only needed after cloning or changing imported assets.

```sh
godot --headless --import
godot --rendering-method gl_compatibility --audio-driver Dummy --script art/qa/clearance.gd
```

Use a desktop display or a virtual display such as Xvfb for the second command.
Godot's headless renderer can return identity transforms for MultiMesh instances.
A software GL driver works. No browser, Python packages or web export are required.

The script builds a temporary collision scene from all static visual meshes,
including multiple levels of detail. Overlapping 1.24 m boxes follow the banked
course at 1 m intervals, spanning 8 m either side of centre and 0.16–5 m above
the road. A vertical ray at each unique foliage origin checks for terrain
contact with an 8 cm tolerance. Failures identify the source script, child
index and affected instance. The exit status is zero on success.

This measures the static mesh data. It excludes animated shader displacement,
alpha cutouts and moving race objects. The collision shapes exist only in this
test. The art directory is excluded from the web build.
