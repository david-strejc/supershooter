# SuperShooter — Dead Letter

An original Godot 4.7.2 side-scrolling action game. Kite and Rook carry one paper letter across a postal network that has erased eight towns. Cross three districts of ten sectors each, open the mechanical gates and deliver the sealed letter to Pip.

## Play

Download the Windows, macOS or Linux build from [cartridgecode.com](https://cartridgecode.com/dead-letter). Windows and Linux are single x86-64 executables with the game data embedded. macOS is a zipped universal app (Apple silicon and Intel), ad-hoc signed but not notarized: unzip it, then Control-click the app and choose Open (on macOS 15 and later, allow it under System Settings > Privacy & Security). On Linux:

```sh
chmod +x DeadLetter.x86_64
./DeadLetter.x86_64 --screen 1
```

CI builds all three from every `main` pipeline: the **game** job artifacts hold `build/DeadLetter.x86_64`, `build/DeadLetter.exe` and `build/DeadLetter-macOS.zip`.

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
| Dash, cancel into jump | Shift | B |
| Swap Rook and Kite | Tab | Left stick click |
| Weapon stats and combinations | H | D-pad down |
| Advance weapon set | X | Shoulder buttons inside Arsenal |
| Cycle gun element | T | D-pad left/right inside Arsenal |
| Show render rate | F3 | |
| Bullet time | Hold right mouse button | Left trigger |
| Attack straight ahead | Hold J or Z | Hold X or right trigger |
| Aim and attack | Hold left click and point | Aim with right stick while attacking |
| Cycle or select guns | Q E, wheel or 1–5 | Shoulder buttons |
| Recover nearby gun or open a cache | R | D-pad up |
| Sign contract in field kit | Q or E | Shoulder buttons |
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
| Language, in the title and pause menus | L or click | X |

Each gun has its own recovery clock. Switch on a hit to build a five-link chain. Read the archive for counters, power cells and the six lost letters. Letters stay unlocked while the game is open. Checkpoints apply to retries within a run.

A dash that passes through an enemy shot restores your dash, air jump and fuel, clears gun cooldowns and adds 75% damage to your next volley within 1.25 seconds. Save it for a piercing shot or spend it immediately on all six Buckshot pellets.

### Arsenal and bullet time

**H** opens eight sets of five weapons. Browse with A/D or shoulder buttons. Pick a row with W/S or the D-pad and confirm with Enter or controller A. Number keys equip directly. **X** advances a set during play while keeping the same column. Each gun tracks its own upgrades, trait and recovery. The stats screen shows direct damage per hit, simultaneous hits, seconds per volley, range, theoretical direct DPS and signature effects. It excludes conditional multipliers, secondary targets and burn ticks.

Hold the **right mouse button** or the left trigger for up to 2.5 seconds of bullet time. You can still aim and fire with the left mouse button or dash with Shift. Enemies, hostile shots, traps and moving decks run at 28% speed while your movement and attacks stay responsive. Release to recharge over 12 seconds. Kills and perfect dashes also restore time. In the Outlaw set, Dual Berettas fire twice per volley and deal double damage in bullet time.

| Set | Distinctive play |
|---|---|
| Dispatch | Rapid pulse, scatter, marking, direct explosion and chain lightning |
| Outlaw | Twin sidearms, point-blank bonus, long-range bonus, seeker and magnetic links |
| Glacier | Freeze patrols for 1.2s. Follow with fire for double damage |
| Foundry | Burn for 2.1s, dealing 11 base damage every 0.35s |
| Orbit | Bouncing shots, a three-ray bow, homing swarm and gravity chains |
| Tempest | Stagger targets, mark them for conduction and spread strikes up to seven links |
| Rift | Knockback, low-health execution, gravity and time recovery |
| Relic | Refill bullet time, break frozen targets, launch homing fire and finish weakened foes |

Katana kills release **both** a heart and a shield. Collect nearby to restore one health cell and bank one shield pip, up to three. Shield absorbs incoming damage before HP. Full resources leave matching drops available. Shield resets on sector entry or retry.

### Elemental sockets

Each of the 40 guns remembers its own socket for the session, independent of recovered traits and damage rank. Tap **T** in play, or highlight a gun with W/S in H and cycle T or D-pad left/right. Native restores the original element. A mod replaces the elemental payload while preserving the firing pattern, reach, piercing, ricochets and blast radius. Missiles retain their launch payload even after a swap.

| Socket | Effect |
|---|---|
| Fire | Ignite for 2.1 s. Thaw a frozen target for double damage. |
| Water | Soak for 3 s. Follow with shock or ice for double damage. |
| Ice | Freeze a patrol for 1.2 s, doubled against wet targets. |
| Shock | Stun a patrol for 0.32 s and prime conduction. |
| Venom | Stack up to four doses. Each dose deals 5 base damage per tick. |
| Gravity | Pull patrols in and set up Implosion. |

Keepers resist crowd control. Their guard still requires a counter.

### Tag combat

Rook can select any of forty ranged weapons. **Tab** switches to Kite, who carries a katana. Both share health, velocity, jumps, equipment and grenade charge. Hold attack for a three-cut sequence. Cut three clears nearby shots and refunds a dash if it parries one. Switching preserves attack cooldowns.

Hit the same target with the other courier within 1.65 seconds for **Crosscut**. It multiplies that hit by 1.6 and returns 0.65 seconds of grenade recovery. A gold ring shows the closing window. Bulwarks charge, then commit to one direction. Use Kite against them. Kestrels lock a three-shot fan. Use Rook against them. Each takes 2.25 times normal damage from its weakness and 35% from the other style.

**H** lists damage, attack cycle, reach, direct DPS and follow-ups for all forty ranged weapons and the katana. Press **R** near a winged chest on an upper walkway to add 10% base damage to the active weapon, restore one health cell and recharge the grenade. A weapon at +40% grants a barrier instead. Caches stay opened through retries. Choose the weapon before opening. Gold rims mark solid routes, cyan rims mark drop-through platforms.

### Field salvage and priority contracts

The first kill and every fourth kill in a sector drop a modified gun from a patrol. Stand within two metres on its lane and press R. The recovered gun takes over its matching slot and stays equipped across retries. Every set can break seals without loot.

* **Relay** adds 55% damage to the first volley after changing from a different gun that landed a hit during the chain.
* **Dynamo** cuts 1.25 seconds off grenade recovery on each gun kill.
* **Hunter** deals 40% extra damage against targets marked by Needle or primed by a grenade.

Open G during play for two offers based on the route seed. Signing doubles kill points and costs two maximum health cells for the run. Replace the stamp once each sector without paying again. Tailwind damages enemies along a dash. Fire Mail ignites targets at chain three, setting up Zipline. Second Wind recovers a cell on a kill within two seconds of taking damage. Live Wire launches a grenade after a perfect dash.

Watch the lit floor and warning for 0.82 seconds before each machine activates. Dash under a press, jump a travelling saw or clear both expanding pulse fronts. Later sectors shorten the rest between cycles. When a rear lane exists, it bypasses front-lane machinery.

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

See [design analysis](DESIGN.md) for combat timing, build choices and difficulty tradeoffs.

## Physics and camera

Godot's built-in Jolt Physics runs the 3D world at 120 Hz. Explosion fragments and detached enemy parts are rigid bodies that tumble and bounce on deck colliders, including moving spans, the lift and the train. They follow bullet time and pause with play. The courier keeps the existing platform controller for jumps, dashes and lane changes.

The render cap and physics rate are both 120 Hz. VSync defaults to off. F3 measures gameplay in one-second windows and logs the frame count and elapsed microseconds. P95 shows the frame interval that 95% of rendered frames meet or beat. At 120 FPS each frame has 8.33 ms. Display refresh limits visible frames. CI checks the Linux export at its shipped cap in real time using software rendering. The campaign and video checks use fixed simulation steps. GPU performance needs a hardware run.

The camera keeps a fixed angle and zoom. Brief reversals, normal jumps and combat leave the frame steady. Sustained movement, climbing, falling and flight move the frame smoothly. Boss arenas hold a wide view so you can see incoming attacks while dodging.

## Art and sound

ImageMaker illustrations follow the couriers from dispatch to delivery. The field kit, archive, pause, retry and district transfer scenes each use dedicated artwork. Pale panels, green selections and amber status labels keep interactive information legible against the painted backgrounds.

The gameplay camera tracks 3D terrain. All 30 sectors layer animated landmark meshes over the skyline, with sector-specific architecture and district lighting. Modular windows, masonry, domes, bridges and towers share texture batches. Repeated deck supports use instanced meshes. Sculta solids carry side-projected ImageMaker artwork, with ink contours, textured edges and lighting. Kite uses animated limb joints. Behind the decks, a seeded valley mesh connects two ridgelines. Freight cabins move along sloping cables past rotating turbines, stepped sorting halls and solid cliffs. ImageMaker depth maps back-project twelve panoramas onto terrain meshes. Metal plates trace reflections through the screen depth buffer and shadow rays against up to eight simplified body volumes in world space. The lighting pass also uses the strongest nearby blast. These shader effects run on the compatibility renderer. Reflections only show geometry visible to the camera. The HUD, smoke, sparks and distant sky retain illustrated layers. Red Mesa branches into the High Line and the falling span, climbs a mine cage and crosses the quarry on a moving train.

The editable solid sources are beside their exports in `models/`. Rebuild one or more with Node and Sculta 0.4.6 on PATH. The script starts Sculta MCP over stdio.

```sh
node scripts/sculpt.mjs courier scarf
```

High Line is an original 64-bar stereo drum and bass composition at 174 BPM. The score job renders `music/high-line.mjs` to Ogg Vorbis with FFmpeg when the composition changes. The game uses `music/high-line.ogg`. Godot synthesizes combat effects at 44.1 kHz with short noise attacks, filtered tails, bass sweeps and small playback pitch variations.

## Verification

GitLab CI imports the assets, drives live inputs, advances the campaign at 120 Hz, captures game frames, records an audiovisual sample, exports the embedded Linux and Windows builds and the macOS app and launches the Linux build in a virtual display. Godot is required for editing and CI, with Mesa, Xvfb and FFmpeg for automated video capture. The Linux, Windows and macOS export templates are in the private project package registry.

Set the GitLab pipeline variable `RECORD_RUN` to `upper` or `lower` for desktop and phone recordings through the first gate. Set it to `campaign` for a continuous two-minute H.264 recording with stereo AAC. The campaign recording uses the same inputs as the automated playthrough, advancing four physics ticks per video frame.

## Languages

The game speaks English, Czech, Slovak, German, French, Spanish and Polish. It starts in the system language, or in English when there is no translation. The button in the title and pause menus, **L** or controller X picks the next one, and the choice is kept in `user://settings.cfg`.

English text in `scripts/` is the source and also the key. `lang/<code>.po` holds the translations. `words()`, `center()` and `paragraph()` in `scripts/overlay.gd`, Godot controls and 3D labels translate at the moment of display, so pass them the English text. Only text assembled from parts needs `tr()`: `tr("SWAP  ×%d") % chain`. Drawn text shrinks to the card under it. Give `words()` a width when something else shares the line.

- **New text:** write it in English in the script and add the same `msgid` with its `msgstr` to every file in `lang/`. Keep placeholders such as `%d` and the runs of spaces between a key and its label.
- **New language:** copy a file in `lang/`, set its `Language:` header and translate it. Add its path to `locale/translations` in `project.godot` and its own name to `NAMES` in `scripts/language.gd`.

`tests/languages.gd` fails when a text lacks a translation, a placeholder differs, a glyph is missing from the font or a translation is no longer used. The `game` job keeps a screenshot of each screen in each language as `build/lang-*.jpg`.

## Dispatch board and feedback

The public board, bug list and downloads live on [cartridgecode.com](https://cartridgecode.com) (repository `web-platform/cartridgecode.com`). The game posts there unless `DISPATCH_SERVER` names another origin.

Use **Ctrl+B** or **Feedback & scores** in the game menus. Play pauses until you close the form. Choose a bug or feature, type up to 1,500 characters, record up to 30 seconds, or combine both. The server transcribes a recording with Soniox and keeps only the text. Audio is never stored. Scores are opt-in, self-reported personal bests per courier name. Names are not authenticated.

`web/serve.sh` (PHP 8.2+, PDO SQLite, mbstring) is the local dispatch server the CI contract test runs the game against on http://127.0.0.1:17840. It keeps its data in `web/data` or `DISPATCH_DATA`.

## Releases and updates

Every exported game checks the signed release manifest on launch. Windows and macOS builds cannot replace themselves, so a newer build shows a notice in the title and pause menus, and U opens the download page. The Linux game updates itself. It verifies an RSA signature over the version and SHA-256 digest, checks the downloaded bytes, then replaces the executable for the next launch. The install directory must be writable. A failed download leaves the existing game in place. To roll back, first withdraw the bad release manifest, then restore the executable from its adjacent `.previous` copy.

After a successful GitLab game job run `web/publish.sh PIPELINE_IID build/DeadLetter.x86_64 build/DeadLetter.exe build/DeadLetter-macOS.zip` with the matching exports, then copy the new files and `release.json` into the release directory of cartridgecode.com (`deploy/publish-release.sh` in that repository does both). Use the project-local pipeline number stamped into project.godot by CI. The signing key lives outside the repository in `~/.config/dead-letter/release.pem` or `DISPATCH_KEY`. Never distribute it. The game embeds only the corresponding public key. Older builds without the updater need a one-time manual installation.
