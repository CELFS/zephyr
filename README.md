# Zephyr

Open `game/project.godot` in Godot 4.8 Standard. The project uses typed GDScript, the Mobile renderer and Jolt Physics at 60 Hz. One 3D unit represents one meter.

## Prototype 01b · Wind and grass

Run the project (F5) or open `game/prototypes/01_riverbank/grass/grass.tscn` (F6). Hover above the near bank and sweep the mouse upward to send a gust toward the water. Compare a gentle stroke with a quick one, then fly low over the grass.

| Input | Action |
| --- | --- |
| Move the mouse | Send wind from your position. Up blows forward, down blows back, and left or right blows sideways. |
| Left mouse button | Hold to sustain the current wind. Release to let it fade. |
| Right mouse button | Turn the camera without drawing a gust. |
| Alt (Option on Mac) | Reposition the pointer without starting a new gust. |
| Wheel | Adjust wind strength. |
| Shift + wheel | Adjust the radius independently. |

## Prototype 01a · Flight

Run `game/prototypes/01_riverbank/flight/flight.tscn` (F6) to start on the ridge facing the stream without the grass or wind controls. Both prototypes share the following flight controls.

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
