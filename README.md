# Emberhop

![Emberhop title screen with the fox courier on a grassy floating island](docs/title.png)

Run across three floating islands as a fox courier. Bounce off beetles, ride crystal lifts and jump through the winged portals. There are **87 stars** to find, including some on high routes above the main trail.

The game runs on **x86-64 Linux**. All game code is GNU assembly in Intel syntax, including the entry point, physics, renderer, bitmap text, chiptune synthesizer and test controller. GNU `as` and `ld` build the executable directly. It dynamically links SDL2, libpng16 and glibc.

## Build and play

On Ubuntu 24.04, you can install the build and runtime dependencies with

```sh
sudo apt install binutils make libc6-dev libsdl2-2.0-0 libpng16-16t64
```

From the project directory, run

```sh
make
./emberhop
```

Both PNGs are embedded at build time. The executable works from any directory on a machine with the runtime libraries installed. The game starts in a resizable window and can run without an audio device.

| Action | Keys |
| --- | --- |
| Start, resume or advance | Enter |
| Move | A / D or left / right arrows |
| Jump | Space, W or up arrow |
| Pause or resume | P |
| Restart the current island | R |
| Toggle sound | M |
| Toggle fullscreen | F11 |
| Pause, return to title, then quit | Esc |

Hold jump for height. Release and press again for a second jump in the air. Landing on a beetle or bat gives you a bounce and restores your air jump. Spikes and enemy contact cost one heart. Passing the teal flag restores all three hearts and sets a checkpoint. A fall or losing the last heart sends you back to that checkpoint with your stars intact. Restarting the island resets its stars. Progress lasts for the current session.

## The islands

| Windmill Ridge | Maple Falls | Aurora Peak |
| --- | --- | --- |
| ![Fox running above a beetle](docs/ridge.png) | ![Fox riding a floating lift](docs/maple.png) | ![Fox and bat under the aurora](docs/aurora.png) |
| 27 stars | 30 stars | 30 stars |

## Inside the game

- [main.s](src/main.s) loads the embedded textures and runs the fixed 60 Hz simulation.
- [levels.s](src/levels.s) defines the ledges, hazards, pickups and goals. Horizontal positions and widths use 48-pixel tiles.
- [physics.s](src/physics.s) handles movement, one-way platforms, enemies and scoring.
- [render.s](src/render.s) and [font.s](src/font.s) draw the world and interface.
- [audio.s](src/audio.s) synthesizes music and effects at 48 kHz.
- [Artwork and prompts](assets/README.md) document the two original GPT Image atlases.

## Test and capture

Run `make test` to exercise jumps, damage, stomps, checkpoints and respawns. The [replay controller](src/test.s) drives the same movement and collision code as the interactive game and must reach all three portals. Tests use SDL's dummy video and audio drivers.

To save a 960×540 screenshot as `capture.png`, pass an island number and an optional replay tick. Omit both for the title screen.

```sh
SDL_VIDEODRIVER=dummy ./emberhop --capture 2 295
```
