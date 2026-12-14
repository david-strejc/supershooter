# SuperShooter — Dead Letter

An original Godot 4.7.2 side-scrolling action game. Kite carries one paper letter across a postal network that has erased eight towns. Cross three districts of ten sectors each, open the mechanical gates and deliver the sealed letter to Pip.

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
| Throw / cycle grenade | F / C | Y / D-pad right |
| Shift depth where indicated | V | D-pad left |
| Open field kit | G | Right stick click |
| Change kit row / equip | W S / A D or 1–4 | D-pad |
| Select perk | 1–3 | A, X, Y |
| Archive and page turn | I then A D | Back then shoulders |
| Pause | Esc | Start |
| Feedback and score sharing | Ctrl + B | |
| Return to title while paused | Q | Y |
| Sound / fullscreen | M / F11 | |

Each gun has its own recovery clock. Switch on a hit to build a five-link chain. Read the archive for counters, power cells and the six lost letters. Letters stay unlocked while the game is open. Checkpoints apply to retries within a run.

A dash that passes through an enemy shot restores your dash, air jump and fuel. Use the extra jump to change direction over gaps.

### Breaking a keeper's guard

The segmented ring stops damage until you evade the attack. Watch the line under the warning. When it fills, a sweep hits the floor, a strike hits the marked column, or a ring detonates. Clear a sweep by jumping or climbing. Leave the red area before a strike or blast. For an eye, move into the clear strip around the keeper.

The blue pulse starts moving when the line fills. Dash through it as it reaches you. Every successful counter stuns the keeper, restores your dash and permanently breaks one layer. Later districts combine these attacks in different orders.

## Routes and builds

Each run generates a seed for optional paths, patrols, supplies and scenery. Checkpoint retries reuse it. Every portal saves the next sector as the current start. Exit to the title for a fresh run. The opening path takes a high fork or a collapsing bridge before a lift and a freight crossing. Later paths test double jumps, steam timing, depth relays and crowd control. Watch for red sight lines, match the marked relay lane and switch weapons between three hits to open the final seals.

Jetstream boots turn a held second jump into powered flight. Flash speeds dash recovery. Piston turns down in mid-air into a slam. Locust grants a third jump. Mix these with Courier for swap damage, Bastion for armor, Bramble for retaliation or Vampire for health on every fourth kill.

| Grenade | Follow-up | Result |
|---|---|---|
| Rime | Buckshot | Freeze and shatter |
| Arc | Volt | Longer chain and extra damage |
| Cinder | Zipline | Burning targets take extra damage |
| Gravity | Comet | Cluster enemies, then detonate |

## Camera

The camera keeps a fixed angle and zoom. Brief reversals, normal jumps and combat leave the frame steady. Sustained movement, climbing, falling and flight move the frame smoothly. Boss arenas hold a wide view so you can see incoming attacks while dodging.

## Art and sound

The gameplay camera tracks 3D terrain. Sculta solids carry side-projected ImageMaker artwork, with ink contours, textured edges and lighting. The hero uses animated limb joints. ImageMaker depth maps back-project twelve panoramas onto terrain meshes. Screen-space rays trace visible reflections on metal plates. The HUD, smoke, sparks and distant sky retain illustrated layers. Red Mesa branches into the High Line and the falling span, climbs a mine cage and crosses the quarry on a moving train.

The editable solid sources are beside their exports in `models/`. Rebuild one or more with Node and Sculta 0.4.6 on PATH. The script starts Sculta MCP over stdio.

```sh
node scripts/sculpt.mjs courier scarf
```

High Line is an original 64-bar stereo drum and bass composition at 174 BPM. The score job renders `music/high-line.mjs` to Ogg Vorbis with FFmpeg when the composition changes. The game uses `music/high-line.ogg`. Sound effects are synthesized in Godot.

## Verification

GitLab CI imports the assets, drives live inputs, advances the campaign at 120 Hz, captures game frames, records an audiovisual sample, exports the embedded Linux build and launches it in a virtual display. Godot is required for editing and CI, with Mesa, Xvfb and FFmpeg for automated video capture. The Linux export template is in the private project package registry.

Set the GitLab pipeline variable `RECORD_RUN` to `upper` or `lower` for desktop and phone recordings through the first gate. Set it to `campaign` for a continuous two-minute H.264 recording with stereo AAC. The campaign recording uses the same inputs as the automated playthrough, advancing four physics ticks per video frame.
