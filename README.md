# SuperShooter — Dead Letter

An original Godot 4.7.2 side-scrolling action game. Kite carries one paper letter across a postal network that has erased eight towns. Reach the three orange relays, defeat their guardians and deliver the sealed letter to Pip.

## Play

On Linux x86-64, download the **game** job artifacts from the [latest successful build](https://gitlab.apertia.cz/dstrejc/supershooter/-/jobs/artifacts/main/download?job=game). Extract the archive and run the standalone game.

```sh
chmod +x build/DeadLetter.x86_64
build/DeadLetter.x86_64 --screen 1
```

For source development, import `project.godot` in Godot 4.7.2. The first import generates the texture and glTF caches.

```sh
godot --headless --import
godot --screen 1 --path .
```

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Start / retry | Space or Enter | A |
| Move | A D or arrows | Left stick |
| Jump, jump again in air | Space or W | A |
| Drop through upper walkways | Down + jump | Stick down + A |
| Dash, cancel into jump | Shift or right click | B |
| Fire with automatic aim | Hold J | X or right trigger |
| Manual aim and fire | Hold left click | |
| Cycle or select guns | Q E, wheel or 1–5 | Shoulder buttons |
| Select perk | 1–3 | A, X, Y |
| Archive and page turn | I then A D | Back then shoulders |
| Pause | Esc | Start |
| Return to title while paused | Q | Y |
| Sound / fullscreen | M / F11 | |

Each gun has its own recovery clock. Switch on a hit to build a five-link chain. Read the archive for counters, power cells and the six lost letters. Letters stay unlocked while the game is open. Checkpoints apply to retries within a run.

## Art and sound

The gameplay camera tracks 3D terrain. Sculta solids carry side-projected ImageMaker artwork, with ink contours, textured edges and lighting. The hero uses animated limb joints. Extended horizons, the HUD and painted effects are separate layers. Red Mesa branches into the High Line and the falling span, climbs a mine cage and crosses the quarry on a moving train.

The editable solid sources are beside their exports in `models/`. Rebuild one or more with Node and Sculta 0.4.6 on PATH. The script starts Sculta MCP over stdio.

```sh
node scripts/sculpt.mjs courier scarf
```

High Line is an original 64-bar stereo drum and bass composition at 174 BPM. The score job renders `music/high-line.mjs` to Ogg Vorbis with FFmpeg when the composition changes. The game uses `music/high-line.ogg`. Sound effects are synthesized in Godot.

## Verification

GitLab CI imports the assets, drives live inputs, advances the campaign at 120 Hz, captures game frames, records an audiovisual sample, exports the embedded Linux build and launches it in a virtual display. Godot is required for editing and CI, with Mesa, Xvfb and FFmpeg for automated video capture. The Linux export template is in the private project package registry.

For uninterrupted footage, the Red Mesa recording job plays the upper route with keyboard events. It uses the same camera as the game, including the sweep around the rising cage.
