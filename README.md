# Zephyr · 和风

Zephyr is a 3D game about being the wind. Skim the grass beside a stream, scatter dandelion seeds and guide a folded paper boat around the bend.

**Current prototype · 0.1.5 · Carrying and anchoring a current** · [Changelog](CHANGELOG.md)

## Getting started

Open [game/project.godot](game/project.godot) in Godot 4.8 Standard and choose **Run Project** (F5). You start above the grass on the near bank.

Start with the mouse still. Press **Q** to gather petals and seeds above the flowers, then **E** to carry them. Fly toward the stream. Watch the outside of the circle as you turn. If the grass hides the petals, raise the current with Alt / Option + wheel up.

Brake with **X** above the water and press **F**. Fly away and look back. The petals keep circling where you left them. Come back within five meters, press **F** again and ease them down over the stream with **R**.

## Controls

### Carrying and anchoring

| Input | Action |
| --- | --- |
| Q | Gather up to 24 nearby seeds, petals and leaves around a piece near the center of the view. |
| Middle click | Lift one piece under the pointer. Press Q afterward to gather more of its kind. With a current active, click a circling piece to let just that one go. |
| E | Wrap the gathered pieces in a current that follows the view. Tap once to keep carrying. With nothing gathered, pick up a single piece ahead. |
| Alt / Option + wheel | Raise or lower the active current without changing wind strength. |
| F | Anchor the current in the world. With your hands free, take back the nearest unobstructed current within five meters. |
| R / Shift + R | Gradually ease off the lift or let go immediately. |

Hold Alt / Option while aiming the pointer to avoid scattering the flowers. Pieces can slip out against obstacles. Anchored currents last within the scene and clear on restart.

### Wind

| Input | Action |
| --- | --- |
| Move the mouse | Send a gust from your position. Move up to blow forward, down to blow backward, or sideways to blow left or right. |
| Hold the left mouse button | Sustain the current gust. Release to let it fade. |
| Hold Alt / Option | Move the pointer without starting a new gust. |
| Mouse wheel | Adjust wind strength. |
| Shift + mouse wheel | Adjust the radius independently of strength. |

Press Backspace (Delete on a Mac keyboard) to restart the scene with the boat, plants and camera back at their starting positions.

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
| [Carrying and anchoring](game/prototypes/01_riverbank/carry/carry.tscn) | Run the current riverbank prototype directly. |
| [Stream and paper boat](game/prototypes/01_riverbank/water/water.tscn) | Start by the boat and compare its natural drift with a gust across the bow. |
| [Seeds, petals and leaves](game/prototypes/01_riverbank/lightweight_objects/lightweight_objects.tscn) | Compare a light stroke with a gust strong enough to scatter seeds, petals and leaves. |
| [Riverbank grass](game/prototypes/01_riverbank/grass/grass.tscn) | Compare a mouse stroke with the wake of low flight in the grass alone. |
| [Ridge flight](game/prototypes/01_riverbank/flight/flight.tscn) | Dive toward the stream and brake beside the tree with wind controls and grass disabled. |
| [Fixed cameras](game/prototypes/01_riverbank/riverbank.tscn) | Press C to switch views as the ball rolls down the slope. |

## Project settings

Zephyr uses typed GDScript, the Mobile renderer and Jolt Physics at 60 Hz. One 3D unit represents one meter. The reference viewport is 1920 × 1080, and the resizable window starts at 1280 × 720.
