# First Playtest Guide

Everything built so far, in one place file, with one checklist.

## 1. Open the game (2 minutes)

1. Download `build/AOT_Playtest.rbxlx` from this branch (`claude/kind-cannon-wrgtjf`) on GitHub. Open the file, then click **Download raw file**.
2. In Roblox Studio: **File → Open from File…** and choose `AOT_Playtest.rbxlx`.
3. Open **View → Output** so you can see errors.
4. Press **Play** (F5).

The place already has all 37 gameplay scripts in the right services, the avatar type is set to R15, and lighting is set to Future. The district builds itself when the game starts. There is no Baseplate, on purpose.

If the scripts change later, rebuild the file with `python3 tools/build_playtest_place.py`, or ask Claude to.

## 2. Controls

| Action | Keyboard / mouse | Xbox controller |
| --- | --- | --- |
| Left / right hook (hold) | Q / E | LT / RT |
| Gas boost (in the air) | Space | LB (or A) |
| Steer while hooked | W up, S down, A / D sideways | Left stick |
| Gas dash (hold S: backward) | Left Shift | B |
| Reel In launch (while hooked) | F | Left stick click |
| Slash | Left click | RB (or X) |
| Reload blades | R | Y |
| Rumble on / off | | D-pad down |
| Menu / settings | M | D-pad up |

A controller plugged into your PC works in Studio too. See [Xbox controller support](xbox-controller-support.md).

Stand at a **SUPPLY** wagon to refill gas and blades.

## 3. What to check

Mark each one ✅ or ❌ and add a few words.

**Start-up**
- [ ] No red errors in Output right after pressing Play. (Copy any you see.)
- [ ] A title screen appears with the camera slowly circling the district. PLAY drops you into the game.
- [ ] You spawn on top of the Wall and the district is below you.

**Menu and settings**
- [ ] M (or the MENU button on the left) opens the menu; PLAY now says RESUME; you can't move or fire hooks while it's open.
- [ ] Each setting changes right away: volumes, camera shake, speed lines, HUD size (all HUD text grows, nothing overlaps at 150%).
- [ ] Controls page lists the right keys.
- [ ] With a controller: D-pad up opens it, the stick moves between buttons, A selects, B goes back.
- [ ] Settings stay changed after you respawn. (Saving between visits only works once the game is published.)

**On-screen check panel (Studio only)**
- A black panel at the top-right lists checks in green (OK) or red (NO), the last hook key you pressed, and any script errors. If something doesn't work, screenshot this panel and send it. Press F8 to hide it. It never shows in a published game.

**Gear and map**
- [ ] Your character wears the uniform (tan jacket arms, white shirt and trousers, brown boots) and has gear: harness straps, belt, gas tanks on the back, a launcher on each hip, long blade boxes on the hips, and a blade in each hand.
- [ ] Pressing Q or E always shoots a hook (a small dark hook on a cable) out from your hip, also while flying. Aimed at nothing in range, or tapped, it flies out and winds back.
- [ ] Gas and blade bars sit at the bottom-left: blade segments drop with each hit, and gas shows a percentage.
- [ ] CUSTOMIZE on the title screen shows your character, and each option (outfit, skin tone, regiment, cloak, hair) changes it straight away.
- [ ] The district is misty and blue-grey, with giant trees in the field outside the Wall.
- [ ] Titans have skin, hair and a big toothy grin, and a white diamond marks the nape when you're close.
- [ ] Cables shoot from the hip launchers. Blades vanish when dull or reloading and come back after.
- [ ] The map is much bigger (about 3x) and the buildings have windows, doors and tiled roofs. Shadows look sharp and the light is warm.

**ODM movement**
- [ ] Holding Q/E at a building fires a cable and pulls you in.
- [ ] Swinging between rooftops feels good. Too fast, too slow, too floaty?
- [ ] Space boosts you in the air and the gas bar drains. A supply wagon refills it.
- [ ] While hooked in the air: W swings you up, S down, A/D circle sideways; no key pulls you straight in.
- [ ] Left Shift in the air gives a quick burst forward (S + Shift: backward) and takes a small bite of gas. Spamming it does nothing until the cooldown ends.
- [ ] F while hooked snaps you toward the hook without using gas; the gas label shows REEL IN READY / the countdown.

**Combat** (training yard, south-west corner)
- [ ] Cutting a dummy's red nape shows damage, and about 4 cuts kill it.
- [ ] A fast swing-in cut kills in one hit.
- [ ] After 8 hits you see "BLADES DULL"; R reloads.

**Titans**
- [ ] Titans stand on the ground: not floating, not sunk, not fallen over.
- [ ] They walk with an animation and turn corners along streets.
- [ ] One chases you; its arm rises; you get grabbed and see "GRABBED!".
- [ ] Cutting a titan's nape makes it topple and steam away.

**Progression**
- [ ] Bottom-left shows your rank (Trainee) and an XP bar. Titan kills show "+XP".
- [ ] It says "Progress is not being saved". That's expected in an unpublished test file.
- [ ] Reaching 300 XP shows "PROMOTED: CADET", and your gas bar holds more after your next spawn.

**Visual effects**
- [ ] Gas puffs from your back when boosting or reeling, and white streaks at the screen edges at high speed.
- [ ] Dust and sparks where hooks hit; a white blade arc on every swing.
- [ ] Blood and steam on cuts; a white flash and a camera shake on nape kills.
- [ ] Titan footsteps kick up dust and shake the camera when you're close.
- [ ] Red pulsing screen edges while grabbed; orange edges when gas is nearly empty.

**Sound** (placeholders: judge timing and mix, not the sounds themselves)
- [ ] Swings make a sword swish; nape hits and kills a heavier stab; reloading an unsheath.
- [ ] Wind rushes louder and higher the faster you fly; boosting hisses.
- [ ] Hooks thunk when they hit; titan footsteps thud when nearby.
- [ ] A ping on rank-up.
- [ ] Output has no "Failed to load sound" warnings (if it does, copy them).

**Xbox controller** (plug one into your PC)
- [ ] Button hints appear at the bottom right as soon as you touch the controller, and vanish when you use the mouse.
- [ ] LT/RT fire hooks at the screen centre; when you're just off an edge, the crosshair snaps onto it (aim assist).
- [ ] You can hold LB to boost and press RB to cut while still steering the camera with the right stick.
- [ ] The controller rumbles on hook hits, cuts and nape kills, buzzes while boosting, shakes near walking titans, and pulses hard while grabbed.
- [ ] D-pad down turns rumble off and on.

**Performance**
- [ ] Frame rate stays smooth with titans around. Press **Shift+F5** to see FPS.

## 4. Send back to Claude

- Any **red text from Output**, copied exactly, including the script name and line number.
- Your ❌ items with a short description, for example "titans float 10 studs above ground" or "hook doesn't fire at the Wall".
- Screenshots of anything that looks wrong.
- How it **feels**: movement speed, titan difficulty, mission length.

With that, Claude can fix the problems and tune the numbers.
