# Zephyr · 和风

Zephyr is a 3D game about being the wind. Dive from a ridge, skim the grass beside a stream, then hover and watch a gust travel farther than you did.

**Current prototype · 0.1.2 · Wind and grass** · [Changelog](CHANGELOG.md)

## Getting started

Open [game/project.godot](game/project.godot) in Godot 4.8 Standard and choose **Run Project** (F5). You start above the grass on the near bank.

Sweep the mouse upward without clicking. Watch where the grass stops bending. Hold Alt (Option on Mac) as you move the mouse back, then try a faster stroke along the same path. Fly low over the same patch to see how your wake differs from a gust.

## Controls

### Wind

| Input | Action |
| --- | --- |
| Move the mouse | Send a gust from your position. Move up to blow forward, down to blow backward, or sideways to blow left or right. |
| Hold the left mouse button | Sustain the current gust. Release to let it fade. |
| Hold Alt / Option | Move the pointer without starting a new gust. |
| Mouse wheel | Adjust wind strength. |
| Shift + mouse wheel | Adjust the radius independently of strength. |

### Flight and camera

| Input | Action |
| --- | --- |
| W / A / S / D | Fly forward, left, backward or right. Release to glide to a stop. |
| Space / Ctrl | Ascend or descend. |
| Hold Shift | Accelerate. |
| Hold X | Brake to a hover. |
| Drag with the right mouse button | Look around and steer without creating a gust. |
| Alt / Option + right drag | Look around while holding your course. Release all movement keys, then start moving again to follow the new view. |

## Other starting points

Open a scene in Godot and choose **Run Current Scene** (F6). The valley has open edges.

| Scene | What to try |
| --- | --- |
| [Riverbank grass](game/prototypes/01_riverbank/grass/grass.tscn) | Start in the same patch of grass as the main project. |
| [Ridge flight](game/prototypes/01_riverbank/flight/flight.tscn) | Dive toward the stream and brake beside the tree with wind controls and grass disabled. |
| [Fixed cameras](game/prototypes/01_riverbank/riverbank.tscn) | Press C to switch views as the ball rolls down the slope. |

## Project settings

Zephyr uses typed GDScript, the Mobile renderer and Jolt Physics at 60 Hz. One 3D unit represents one meter. The reference viewport is 1920 × 1080, and the resizable window starts at 1280 × 720.
