# Painted rooms with depth

Turns one flat room painting into a few layers with real depth, so the room
shifts like a real place while the camera moves. The brushwork stays the
painting's own; only what was hidden behind things is filled in.

    pip install opencv-contrib-python-headless numpy
    export GG_WORK=/tmp/level_art
    python tools/level_art/cut.py      # hand-traced shapes, edges refined
    python tools/level_art/layers.py   # layers, hidden parts painted back in
    python tools/level_art/relief.py   # depth, sway, colour grade -> .webp + mesh.json
    godot --headless --path . -s res://tools/level_art/bake.gd -- $GG_WORK/mesh.json

The shapes and depths are written for The Weighed Door. For another room, copy
the scripts and change the traced outlines and the `k_...` depths: 0 is the
plane she walks on, 0.44 the view outside, negative is in front of her.
Anything she stands on or touches must stay at 0.

`spikes.py OUT_DIR` makes the pit spikes (Blender shapes, painted over in the hall's colours); `clean_pit.py` removed a
hard-edged strip of masonry from `front.webp` behind them.

In the room, `PaintedRoom` (`effects/painted_depth.gd`) tells the layers where
the viewer stands. Nothing moves in the editor. To see the flat painting again,
hide `PaintedRoom` and show `HallPainting`.
