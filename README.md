# Zephyr · 和风

Zephyr is a 3D game about being the wind. Skim the grass beside a stream, scatter dandelion seeds and guide a folded paper boat around the bend.

**Current prototype · 0.1.7 · Shaping a gust** · [Changelog](CHANGELOG.md)

## Getting started

Open [game/project.godot](game/project.godot) in Godot 4.8 Standard and choose **Run Project** (F5). You start above the grass on the near bank.

Start with the mouse still. Listen for the stream and watch the boat drift past the grass. A crosswind will pass through the trees even if you stay where you are.

Try to bend the grass without turning the boat. Press **Backspace** to start again, then sweep upward a little farther and faster until the bow turns. Hold the left mouse button during the sweep and stop moving the mouse. Let go halfway through the turn. How far does the boat coast?

Try a quick out-and-back stroke over the grass. Now hold **Alt / Option** on the way back and compare the two grass waves. For a listening pass, put on headphones and turn your head with the right mouse button. Press **M** to repeat the experiment in silence.

To carry a current, turn back toward the flowers or start at [the flower patch](game/prototypes/01_riverbank/carry/carry.tscn). Press **Q** to gather petals and seeds, then **E** to carry them. Fly toward the stream. If the grass hides the petals, raise the current with Alt / Option + wheel up.

Brake with **X** above the water and press **F**. Fly away and look back. The petals keep circling where you left them. Come back within five meters, press **F** again and ease them down over the stream with **R**.

## Controls

### Sight and sound

| Input | Action |
| --- | --- |
| M | Toggle the integrated scene's sound. The setting survives a scene restart. |
| Backspace / Mac Delete | Reset the starting view, boat, plants, light and wind together. |

The integrated scene uses synthesized wind, flowing water, rustling vegetation and paper contact sounds. The listener follows the camera. Earlier wind scenes share the stroke controls and run without the soundscape.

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
| Move the mouse | Sweep up to blow forward, down to blow backward or sideways to blow left or right. Turns and reversals send wind in successive directions. |
| Hold the left mouse button | Sustain a live stroke. Release to stop feeding it. Wind already in motion keeps traveling and fades. A click alone cannot restart a released or expired gust. |
| Hold Alt / Option | Stop feeding the gust and move the pointer freely. Release and start a fresh stroke. |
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
| [Integrated riverbank](game/prototypes/01_riverbank/integrated/integrated.tscn) | Compare short and long strokes from the bank, with and without sound. |
| [Carrying and anchoring](game/prototypes/01_riverbank/carry/carry.tscn) | Start by the flowers and leave a current spinning above the water. |
| [Stream and paper boat](game/prototypes/01_riverbank/water/water.tscn) | Start by the boat and compare its natural drift with a gust across the bow. |
| [Seeds, petals and leaves](game/prototypes/01_riverbank/lightweight_objects/lightweight_objects.tscn) | Compare a light stroke with a gust strong enough to scatter seeds, petals and leaves. |
| [Riverbank grass](game/prototypes/01_riverbank/grass/grass.tscn) | Compare a mouse stroke with the wake of low flight in the grass alone. |
| [Ridge flight](game/prototypes/01_riverbank/flight/flight.tscn) | Dive toward the stream and brake beside the tree with wind controls and grass disabled. |
| [Fixed cameras](game/prototypes/01_riverbank/riverbank.tscn) | Press C to switch views as the ball rolls down the slope. |

## Project settings

Zephyr uses typed GDScript, the Mobile renderer and Jolt Physics at 60 Hz. One 3D unit represents one meter. The reference viewport is 1920 × 1080, and the resizable window starts at 1280 × 720.
