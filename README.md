# Zephyr

Open `game/project.godot` in Godot 4.8 Standard. The project uses typed GDScript, the Mobile renderer and Jolt Physics at 60 Hz. One 3D unit represents one meter.

## Prototype 01a · Flight

Run the project (F5) to start on the near bank. Run `game/prototypes/01_riverbank/flight/flight.tscn` (F6) to start on the ridge facing the stream.

| Input | Action |
| --- | --- |
| W / A / S / D | Fly forward, left, backward or right relative to the view. |
| Space / Ctrl | Ascend or descend vertically. |
| Shift | Hold to accelerate. |
| Right mouse button + mouse movement | Look around and steer. |
| Alt (Option on Mac) + right mouse button | Look around while holding course. Release all movement keys to take the next heading from the view. |
| X | Hold to brake. Releasing movement keys alone lets you glide to a stop. |

Try the descent with W and Shift, look sideways while holding Alt, then brake near the tree. The valley has open edges.

## Fixed camera check

Run `game/prototypes/01_riverbank/riverbank.tscn` (F6) and press C to switch between the two fixed views while the ball rolls down the slope.

The reference viewport is 1920 × 1080. The resizable window starts at 1280 × 720.
