# What we've built: all updates

This is everything added to the Attack on Titan Roblox game so far, oldest first, in plain words. The **Files** section at the bottom lists which files to open.

## Gameplay

### 1. ODM gear movement
- **Hooks:** Q and E fire left and right hooks at the crosshair, up to 220 studs. Hold a key to stay hooked and reel in; let go to detach.
- **Swinging:** the rope swings you around the anchor, like a pendulum.
- **Gas boost:** Space boosts you toward where the camera looks and uses gas.
- **Server checks:** the server checks every hook request (range, cooldown, gas) and owns the gas.

### 2. Blade combat
- **Speed damage:** cuts do more damage the faster you're flying.
- **Nape kills:** cutting a titan's nape kills it; cutting arms and legs slows it down.
- **Blade wear:** blades get dull, and R reloads them from your spare sets.
- **Practice:** training dummies stand in the training yard.

### 3. Titan AI
- **Behaviour:** titans wander, spot players and chase them.
- **Grabs:** a titan raises its arm before it grabs you, so you get a warning. Once you're held, a teammate has a few seconds to cut the arm, or you get eaten.
- **Limb damage:** cut legs make a titan stumble, and cut arms stop it grabbing.
- **Death:** a dead titan topples over and steams away.
- **Types:** Pure titans are slow. Abnormal titans are faster, sometimes pick a random target and charge.

### 4. The map: District 01
- **Layout:** a walled town with streets, houses, a plaza, the Wall and a field outside it. A breach in the Wall lets titans in.
- **Supply wagons:** refill gas and blades.
- **Titan paths:** titans find their way through the streets.

### 5. Missions (added, then removed at your request)
- Extermination, Seal the Breach and Rooftop Rescue were built, then taken out. The game is free-roam.

### 6. Progression
- **Saved stats:** XP and stats save between sessions.
- **Ranks:** seven ranks with stacking perks, such as more gas and stronger blades.

### 7. Visual effects
- **Effects:** gas puffs, dust and sparks where hooks hit, blade arcs, footsteps.
- **Screen effects:** speed lines and camera shake.
- **Speed zoom:** the camera widens its view as you fly faster.

### 8. Sound
- **Sound slots:** every sound has its own slot you can set.
- **Built-in sounds:** only sounds that come with Roblox are used; there are no made-up audio IDs.
- **What plays:** wind that grows with speed, music, and sound cues for kills and events.

### 9. Bug fixes from code reviews
- Several full reviews of the code; everything they found was fixed.

### 10. Xbox controller
- **Controls:** triggers fire the hooks and bumpers boost and slash.
- **Aim assist:** helps you hook onto things on a controller.
- **Rumble:** the controller shakes on hits and grabs.
- **Hints:** button hints show on screen.

### 11. Main menu and settings
- **Title screen:** PLAY, CUSTOMIZE, SETTINGS and CONTROLS.
- **Settings:** your settings are saved. M or D-pad up opens the menu.

### 12. Opening it in Studio
- **Guide:** a step-by-step guide to opening the game in Roblox Studio.
- **Import files:** a ready-made playtest place, and an import folder (three model files plus a zip).

### 13. Bigger map and better graphics
- **Size:** the map is about 3 times bigger: 1,120 × 1,120 studs inside the Wall, plus a field outside.
- **Buildings:** they have windows, doors and tiled roofs.
- **Lighting:** Future lighting, with sharp shadows, warm light and fog.

### 14. Character customization and uniform
- **Uniform:** the Survey Corps uniform, built from parts: jacket, white trousers, boots and a green cloak.
- **CUSTOMIZE page:** with a live preview, it changes jacket, trousers, boots, cloak, skin and hair.
- **Look:** a misty forest atmosphere, and grinning titans with teeth, eyes and messy hair.

### 15. Hooks, HUD and titan variety
- **Hooks always fire:** a hook always flies out visibly. A miss flies to full range and winds back.
- **Nape assist:** aim near a titan's nape and the hook goes for it.
- **HUD:** gas bar and blade bar at the bottom left, rank at the top left.
- **Titan shapes:** titans get random body shapes, four builds per type.

### 16. Hook fixes and Studio check panel
- **Hooks refused while flying:** the server refused hooks while you were moving fast. Fixed.
- **Tapped hooks:** a tapped hook vanished. It now winds back.
- **Cables:** the cable was too thin to see. It's thicker now.
- **Streaming:** streaming hid buildings from the hooks, so it's turned off.
- **Gas:** you could get stuck at 0 gas. Gas now refills slowly on the ground.
- **Gear timing:** the gear was built before your avatar loaded. It now waits.
- **Check panel:** a Studio-only panel at the top right (F8) shows whether every system is working.

### 17. Map dressing and Blender district kit
- **Houses:** more variety, with timber frames, eaves and chimneys.
- **Wall:** extra stone bands on the Wall.
- **Street props:** lamp posts, market stalls and crates; the trees have leafier branch tips.
- **Blender kit:** a Blender building kit, rendered for review.

### 18. Blender ODM gear v2
- **Model:** a detailed gear model made by a Blender script, with renders and an FBX to import.
- **In game:** if you import it into `ServerStorage/AOT_ServerAssets/ODMGearV2`, every character wears it.

### 19. Blender Pure Titan v2
- **Model:** a sculpted titan with a grin, teeth and hair, split into the 15 R15 body parts, with renders and an FBX.
- **Not rigged yet:** it has no skeleton, so the game doesn't use it yet.

### 20. Titan heights
- **Size classes:** each titan spawns at its own height from the series' classes: 4, 7, 10, 13 or 15 metres (about 12–45 studs).
- **Size affects:** how far it can grab, its walking speed and its steam.
- **Rig:** titans are still R15 block rigs. There is no wave mode, at your request.

### 21. New ODM moves (from studying AOT Venture and others)
- **Steer while hooked:** W swings you up, S down, A and D circle sideways. No key pulls you straight in.
- **Gas dash:** Left Shift (B on a controller) bursts forward; hold S to dash backward. It uses a little gas and has a short cooldown.
- **Reel In launch:** F (left stick click) while hooked snaps you toward the hook. It's free, with a 2-second cooldown, and strongest at the bottom of a swing.

### 22. ODM gear v3 (what players wear now)
- **Rebuilt to match v2:** the in-game gear now copies the Blender v2 design, using plain parts.
- **Pieces:**
  - belt and harness;
  - the box with a fan on the lower back, and two gas tanks;
  - anchor launchers in front of the hips (the cables come from here);
  - blade boxes beside the thighs, leg straps, and handles with blades.
- **Nothing to import:** it works without importing anything.
- **Preview:** a Studio preview model shows it on a standing character.

### 23. Gear and hooks redone to match other games
- **Anime layout:**
  - the blade boxes hang from the hips and run backward;
  - the gas tanks ride on top of them, with hoses to the central unit;
  - the anchor launchers sit at the hips beside the wire reels.
- **Harpoon hooks:** a steel harpoon with a four-blade arrowhead flies point-first and sinks into what it hits.
- **Wire:** thin, it whips while flying and snaps straight when it bites. Letting go winds the hook back, and each shot puffs gas.
- **Smooth hooks:** every player's screen now draws all hooks itself, so they move smoothly instead of stepping. Your own hook leaves the instant you press the key.

### 24. Gas comes out of exhaust nozzles
- **Exhaust:** the central unit now has a manifold with two nozzles underneath, pointing back and down.
- **Gas:** boosting and reeling blast gas out of those nozzles, in the direction they point, instead of a puff from the middle of the back. It works with both the block gear and the mesh gear.

### 25. New back unit
- **Hub:** the box on the lower back is now a round hub with a domed lid.
- **Reels:** a big open reel drum on each side, with a cage of rings and bars, bolts, a fin on top and a J-hook hanging underneath.
- **Exhaust:** the gas comes out of two square arms under the hub.

### 26. Smooth mesh gear (v4)
- **Blender mesh gear:** the ODM gear is now modelled as smooth meshes in Blender (`blender/odm/odm_gear_v4.py`) and imported into Studio once. The game puts each piece on the player. See `docs/odm-gear-v4-mesh.md`.

### 27. Gear matched to in-game footage
- **Covers set aside:** store images are mostly cover art, so the gear was matched to frames from actual gameplay instead.
- **Back unit:** one wide silver housing across the belt, with grooves across it, a wire reel capped at each end and the two gas exhausts underneath.
- **Blade boxes:** bigger and lower. They now hug the outside of each thigh down towards the knee, with a gas tank behind each box, clamps round both and a strap up to the belt.

### 28. Blade boxes turned the right way
- **Studied more:** a Venture video that shows the gear by itself on a table, and AOT: Revolution's menu and flying shots.
- **What we got wrong:** the boxes are not upright. They lie lengthways along each hip, front to back, and stick out behind. Back-view frames only show their square ends, which made them look upright.
- **Back unit:** now a round drum lying across the lower back, with bands round it, as Venture's gameplay shows.
- **Blade boxes now:** long boxes along the hips with the blade grips at the front and the blade tips at the back. The gas tank rides along the outside of each box in two clamps, with a hose from its back valve to the reel.

### 29. Gear matched to AOT Venture
- **One game:** you picked AOT Venture, so the gear now follows Venture's gameplay only (flying shots, its "Learn the Basics" video and its gear showcase).
- **Blade boxes:** upright again, tall and chunky, down the outside of each thigh, with near-black frames, blade grips sticking out of the top and a gas tank down the back edge. Venture's flying shots show the boxes lying along the body, so they stand upright. The lengthways boxes in entry 28 were AoT Revolution's style.
- **Back unit:** the round drum across the lower back, now in gunmetal with dark bands.
- **Colours:** matte gunmetal and near-black instead of shiny silver.

## Research (in `docs/reference-research.md`)
- **Round 1:** ODM gear in the anime, Roblox AoT games, titan looks.
- **Round 2:** movement feel, titan types, combat ideas.
- **Round 3:** how other games build gear, uniforms, titans, buildings, trees, graphics, map size and titan spawns.
- **Round 4:** ODM gear in AOT Venture and other Roblox AoT games, with a ranked list of improvements.
- **Round 5:** what the gear really looks like in game, from screenshots and gameplay frames.
- **Round 7:** AOT Venture only: upright chunky gunmetal boxes, drum back unit.
- **Round 6:** the blade boxes studied again from a Venture gear showcase and AOT: Revolution shots: they lie lengthways along the hips.

## Files

| File | What it's for |
| --- | --- |
| `build/AOT_Playtest.rbxlx` | **The whole game in one place file.** Open it in Studio and press Play. |
| `build/AOT_Studio_Import.zip` | The same scripts as three model files, to drop into your own place. |
| `assets/odm/export/AOT_ODMGear_v4.fbx` | **The smooth mesh gear.** Import it into Studio once (see `docs/odm-gear-v4-mesh.md`). |
| `build/AOT_ODMGear_Preview.rbxmx` | The new ODM gear on a standing character, to look at in Studio. |
| `docs/PLAYTEST.md` | What to test, with a checklist. |
| `docs/HOW_TO_OPEN_IN_STUDIO.md` | Step-by-step opening guide. |
