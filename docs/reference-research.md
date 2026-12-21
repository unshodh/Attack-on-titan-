# Reference research: ODM gear and titans

Notes from researching the anime and popular Roblox Attack on Titan games, and what we changed because of it. Most sources are fan wikis and game guides, not official material, so treat the details as a guide, not canon.

Rule for this project: we study how things look and work, then build **our own** versions. We don't copy another game's models, images, sounds or code.

## ODM gear in the anime

**Parts:**
- a harness across the chest, back and thighs
- a central unit at the lower back, with a gas-driven turbine that winds the wires
- an anchor launcher with a wire reel on each hip
- two gas cylinders, one mounted on each blade scabbard
- blade boxes (scabbards) on the hips, holding spare blade sets
- two handles that are also the controllers

**How it's used:**
- The handles control everything. One trigger fires an anchor, another releases gas, and a lever reels the wire in.
- Gas fires and retracts the anchors and drives the reel. More gas pressure reels faster.
- The gear doesn't fly. It pulls you between anchor points, and gas bursts add speed and correct your path. You fire, reel in, release, and swing on.
- Blades are brittle and meant to snap off and be replaced from the boxes.

**What we do:**
- Our gear has the harness, hip launchers, gas tanks, long hip blade boxes and handles.
- Holding a hook reels you in and uses gas. Boost is a gas burst toward where the camera looks.
- Blades wear out, and you reload spare sets from the boxes.

## Roblox AoT games (for example *Attack on Titan Revolution*)

**Controls:** Q and E fire the left and right hooks, a key boosts with gas, and the mouse slashes.

**HUD:**
- gas and blade levels in bars at the bottom of the screen
- the blade bar counts how many slashes are left
- players refill both at stations, and guides say to head back at about 20–30%

**Nape:** the nape is the only kill spot. Some games have a "nape assist" that helps hooks catch the nape.

**Common combo:** hook, reel in, release for speed, then cut the nape.

**What we changed:**
- **Hooks always shoot out**, even when nothing is in range. You see the hook and cable fly from your hip, catch the first thing in its path, or fly to full range and wind back. Before, nothing happened unless the aim was valid, which made it look like the hooks didn't work.
- Hooks catch the first thing on the line from your hips. Before, a ledge or parapet in the way made the hook refuse to fire, which was very likely the "hooks don't shoot" problem on the Wall top.
- **Nape assist:** aim within 5° of a nape in range and the hook goes for it.
- **HUD** moved to the bottom-left:
  - a segmented blade bar, with one segment per hit and spare sets counted
  - a gas bar with a percentage and drawn icons
  - the rank panel moved to the top-left

## Titans

From the anime and the reference screenshot:
- Pure titans are naked, deformed humans, from about 3 to 15 metres tall.
- Their builds vary a lot: big heads, short or long limbs, skinny or bloated.
- Many have a wide, creepy grin.
- The nape is the only weak point. Everything else regenerates, with steam.

**What we do:**
- Placeholder titans get random builds: width, depth, oversized heads and limb proportions.
- They also get random skin tones, messy hair or baldness, and a big toothy grin.
- A white diamond marks the nape up close.
- Nape steam shows while it regenerates.

## Round 2: deeper look at movement, titan types and combat

### Movement feel
Players and guides keep coming back to **momentum**:
- Release the hook near the **bottom of the swing**, so the arc throws you forward. This is the "slingshot".
- **Tap** the reel instead of holding it, to build speed and save gas.
- A **spin or orbit attack**: hook a titan, circle around the anchor, and cut as you pass the nape.
- Hits land best "while carrying momentum": faster cuts do more damage.

Roblox developers usually build ODM in one of two ways. Either they use rope constraints and body movers, or, like us, they write their own rope maths on the client with a server script and a remote event. A common beginner bug is forgetting the "exit": what happens when you arrive or let go mid-pull.

### Titan types in Roblox AoT games
| Type | What it does | In our game? |
| --- | --- | --- |
| Pure / standard | slowest, the beginner target | yes |
| Abnormal / deviant | faster, unpredictable, charges | yes (Abnormal, with charge) |
| Crawler | moves on hands and feet, less health, more speed, lunges at nearby players; awkward nape angle | **not yet** |
| Ducker | ducks to protect its nape, then becomes a crawler if left alive | **not yet** |

### Combat
- **Cut limbs first.** Cutting the arms stops grabs, and cutting the legs drops the titan so the nape is easy.
- The nape hitbox is generous, just above the shoulders, so approach from behind.
- "Broken hitboxes" are usually swing timing, so the swing needs to feel instant.

**Already in our game:**
- damage scales with speed (30 standing, up to 120 at full speed)
- leg hits cripple a titan and arm hits stop its grabs
- nape assist

**Ideas we don't have yet, best first:**
1. **Crawler titan:** a new type that runs on all fours and lunges.
2. **Slingshot release:** letting go at the bottom of a swing keeps all your speed, plus a small burst.
3. **Orbit spin attack:** hold boost while hooked to a titan to circle it, with a spin slash.
4. **Crippled titans kneel:** when both legs are cut, the titan drops to its knees so the nape is low.
5. **Ducker titan:** shields its nape and crawls later.

### More sources
- [Components of ODM Gear (Roblox DevForum)](https://devforum.roblox.com/t/components-of-odm-gear/2295043)
- [Swinging like Spider-Man or AOT (Roblox DevForum)](https://devforum.roblox.com/t/how-would-i-make-a-swinging-mechanic-just-like-in-spiderman-or-aot/842276)
- [Spider-Man web swing (Roblox DevForum)](https://devforum.roblox.com/t/spider-man-web-swing/2070379)
- [Making 3DMG problems (Roblox DevForum)](https://devforum.roblox.com/t/making-3dmg-problems/325157)
- [AoT Revolution titans (Bloxodes wiki)](https://bloxodes.com/wiki/attack-on-titan-revolution/titans)
- [How to kill titans in AoT Revolution (Prima Games)](https://primagames.com/gaming/how-to-kill-titans-in-attack-on-titan-revolution)
- [AoT Revolution killing guide (ItemLevel)](https://itemlevel.net/aot-revolution-best-killing-guide/)
- [AoT Revolution starter guide (The Nerd Stash)](https://thenerdstash.com/roblox-attack-on-titan-revolution-starter-guide)
- [AoT Grand Rising: Blender titan animations and ODM testing (All Things How)](https://allthings.how/aot-grand-rising-on-roblox-beast-titan-animations-and-odm-gear-testing/)

## Round 3: how other games build gear, uniforms, titans, maps and spawns

### ODM gear
- Other Roblox AoT games model the gear in Blender as separate meshes (grips, gas tanks, blade boxes, the motor on the hip, belts). The meshes are welded to the R15 body.
- **Ours:** the same approach. ODM gear v2 is 32 Blender pieces welded per body part (`ODMGearV2` in ServerStorage). The block gear is only a fallback.

### Uniforms (Survey Corps look)
- The look: a white shirt, a short light-brown jacket with the wings emblem, white trousers, knee-high brown boots, a dark brown waist skirt, and a green hooded cloak with the emblem on the back.
- The leather harness straps cross the chest, wrap the thighs and hold up the gear. No source gives an exact strap layout, so ours is drawn from the series art.
- **Ours:** the customize page sets jacket, trousers, boots, cloak and hair colours on the server. Next step: model our own jacket, cloak and strap meshes in Blender as layered clothing, with our own emblem design.

### Titans
- Big Roblox AoT teams hire sculptors and build titans in Blender on an R15-style skeleton, with moving jaws and fingers. They also animate in Blender.
- **Ours:** titans are scaled R15 rigs with random body shapes (four builds per type). A Blender Pure titan is being made to import into `ServerStorage/AOT_ServerAssets/Titans`.

### Buildings, trees and graphics
- **Forests:** developers use fewer, larger trees, each with one trunk mesh and one leaf mesh. Identical meshes render together in one batch. Far trees lose shadows (CastShadow off) or use simpler meshes.
- **Streaming:** StreamingEnabled is the main tool for big maps. It loads whole models, so each tree or house should be its own model, not one giant group.
- **Materials:** realistic games use MeshParts with SurfaceAppearance (PBR colour, normal and roughness maps).
- **Lighting:**
  - Lighting.Technology was replaced by **LightingStyle** (Realistic or Soft) and **PrioritizeLightingQuality**. Old places with Technology=Future become Realistic with quality first.
  - Neither property can be set from a script, so set them in Studio.
  - Common tips: low Ambient and OutdoorAmbient, with EnvironmentDiffuseScale and EnvironmentSpecularScale at 1.
- **Ours:** the district is about 11,900 parts with streaming off, so hooks always find their target. With Blender buildings and trees we can turn streaming back on, if every house and tree is its own model.

### Map size
- AoT Revolution has several maps: Shiganshina (a large medieval city with a river and a supply base), the Giant Forest and Utgard Castle. The Tribute Game uses a forest, a Trost-like city and the top of the Wall.
- **Ours:** one district, 1,120 × 1,120 studs inside the Wall, plus a 480-stud field outside. It is bigger than most single Roblox maps. The missing piece is a **separate giant-tree forest map** (trees several hundred studs tall).

### How titans spawn
- In AoT Revolution:
  - the number of titans **scales with the number of players** in the mission;
  - normal missions spawn titans all the time or in groups;
  - raids come in **waves** with more Abnormals as waves go up, and on Hard tougher titans arrive after wave 20;
  - some modes have endless spawns.
- **Ours:** seven fixed spawn markers, each with MaxAlive and RespawnSeconds. A Workspace attribute, `AOT_TitanCountMultiplier`, already scales every MaxAlive, but nothing sets it from the player count yet, and there are no waves.

### What to build next from this round
1. **Player-scaled spawns:** set `AOT_TitanCountMultiplier` to about 1 + 0.35 × (players − 1).
2. **Wave mode:** a wave counter, a short break between waves, and more Abnormals each wave.
3. **Giant forest map:** Blender trees with one trunk mesh and one leaf mesh each, each tree its own model, with streaming on.
4. **Blender uniform:** layered-clothing jacket, cloak and harness with our own emblem.
5. **Lighting doc update:** use LightingStyle=Realistic in Studio instead of Technology=Future.

### Round 3 sources
- [Survey Corps uniform and gear (Otapedia)](https://otakumode.com/otapedia/anime/attack_on_titan/uniform_gear)
- [Survey Corps jackets (Anime News Network)](https://animenewsnetwork.com/interest/2013-03-22/dress-like-a-survey-corps-member-with-new-attack-on-titan-jackets)
- [Unified Lighting is fully live (Roblox DevForum)](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)
- [Technology enum (Roblox docs)](https://create.roblox.com/docs/reference/engine/enums/Technology.md)
- [Global lighting (Roblox docs)](https://create.roblox.com/docs/environment/lighting)
- [SurfaceAppearance (Roblox docs)](https://create.roblox.com/docs/art/modeling/surface-appearance)
- [Enhance outdoor environments (Roblox docs)](https://create.roblox.com/docs/tutorials/use-case-tutorials/lighting/enhance-outdoor-environments)
- [Reduce lag caused by lots of trees (Roblox DevForum)](https://devforum.roblox.com/t/reduce-lag-caused-by-lots-of-trees/2320745?page=2)
- [Optimizing a forest (Roblox DevForum)](https://devforum.roblox.com/t/optimizing-a-forest/3230787)
- [Optimizing tree meshes with a sprite LOD (Roblox DevForum)](https://devforum.roblox.com/t/optimizing-tree-meshes-with-a-sprite-lod/3167454)
- [Massive map with lots of parts (Roblox DevForum)](https://devforum.roblox.com/t/how-do-i-reduce-lag-despite-having-a-massive-map-and-an-even-larger-amount-of-parts/1076389)
- [AoT Revolution Pure Titans (fan wiki)](https://official-attack-on-titans-revolution.fandom.com/wiki/Pure_Titans)
- [AoT Revolution updates (fan wiki)](https://official-attack-on-titans-revolution.fandom.com/wiki/Updates)
- [AoT Revolution Loading Docks (fan wiki)](https://official-attack-on-titans-revolution.fandom.com/wiki/Loading_Docks)
- [Attack on Titan Revolution (Grokipedia)](https://grokipedia.com/page/Attack_on_Titan_Revolution)
- [AoT Retake hiring a sculptor (Roblox DevForum)](https://devforum.roblox.com/t/closed-attack-on-titan-retake-is-now-hiring-a-sculptormodeler-200usd/1200584)
- [Rigging (Roblox docs)](https://create.roblox.com/docs/art/modeling/rigging)
- [Tribute Game City map (fan wiki)](https://attack-on-titan-tributegame.fandom.com/wiki/City)
- [Tribute Game (Otapedia)](https://otakumode.com/otapedia/anime/attack_on_titan/tribute_game)

## Round 4: ODM gear in Roblox games (AOT Venture and others)

**How reliable this is:** page fetching was blocked in this session, so everything here comes from search-engine summaries of the pages. For AOT Venture (also called *Venture: AOT* / *Venture AOT*), the only detailed sources are three unofficial fan wikis (ventureaot.wiki, venture-aot.wiki, aotventure.wiki). They sometimes disagree with each other and say the game is in early development, so binds and numbers may change. None of the sources give exact numbers for hook range, speeds or gas capacity. No source described the gear model, cable look, smoke or sounds in any detail, so the "Visuals" rows are mostly unknown.

### AOT Venture
- **Who makes it:** Destructoid points to the developer's X/YouTube accounts (@apeworm7). Codes give Kroner (currency) and skill points; joining the Roblox group gives a 5% money and XP boost. Players can also become the Attack Titan and land back on their ODM gear after the shift ends.
- **Default PC controls (fan wikis, may vary):**
  - Q / E: left / right hook
  - **Reel is a separate input:** hold Space or middle mouse. One wiki says reeling is "faster when you already have speed".
  - Left Shift: airborne boost (one wiki says it works even with no gas left while airborne). Another wiki lists Space as the hooked boost, so the boost/reel keys are disputed.
  - G: check gas. R: put new blades in after a pair snaps. Y: equip the gear (at the gear NPC). Left click: slash.
  - Keys can be rebound: Tab menu → Settings → Keybinds.
- **Boost direction while hooked:** W goes **up**, S goes **down**, A/D steer sideways, and **no movement key = forward pull** toward the hook. The wikis say beginners hold W expecting "forward" and fly up past the target.
- **Four ODM movement skills** (from the in-game tutorial, per venture-aot.wiki):
  1. **Burst:** a forward gas launch that uses a lot of gas.
  2. **Back Burst:** S + Burst, launches backward; needs room behind you.
  3. **Levi Spin:** airborne double tap, pushes you forward with the blades spinning.
  4. **Reel In:** a launch along your attached hooks. Uses **no gas**, has a **2-second cooldown**, and gives more speed if you start it while moving away from the anchors.
- **Hook tension:** hooking again and again can **temporarily disable your hooks**, with no visible timer. The fix the wikis give is to stop re-hooking constantly and let momentum carry you.
- **Feel:** the wikis call it designed to be "the hardest AOT ODM on Roblox". The repeated advice: let go of movement keys and let the cable and physics carry you; momentum matters more than holding forward. Tightening the rope gives sharper turns near a surface; letting it out gives wider swings. A clean release into the next hook keeps speed; stopping to re-aim wastes gas and time.
- **Gas:** limited and the main thing beginners waste ("dump their entire gas tank holding WASD"). A later test gave players more gas. Boost is meant for short bursts: crossing open ground, fixing a bad angle, escaping, closing in to attack. Low gas or broken blades = time to leave the fight.
- **Gear tiers:** Generation One and Generation Two ODM gear; Gen Two "makes titan fights easier". No stats were given.
- **Combat:** blind the titan (eyes), cripple it (legs), then cut the nape in one clean pass from behind or the side. A missed neck wastes blades and gas. A leg-crippled titan can still grab near its arms.
- **Mobile:** on-screen buttons for camera, hooks, rope/reel, gas, blades and attack. Players can **resize, move and change the transparency** of the buttons (TOPBAR → LAYOUT); mobile hook behaviour is a separate option in SETTINGS. Wikis advise bigger hook/gas buttons and aiming at large, high anchor points on touch.
- **Camera:** uses normal Roblox shift lock, according to one wiki page.
- **HUD:** shows a gas meter (no description of its look). One screenshot caption mentions a visible gas trail.
- **What players complain about (per the wikis):** spawning frozen on first join (press Y again), hooks "not working" (tension, or wrong binds), running out of gas, and the game being briefly taken down for Roblox review in June 2026. No independent reviews were found.

### Other games
- **Attack on Titan Revolution:** Q/E hooks aimed at the cursor; hold Space while hooked to boost; R reloads blades; B is "hook break"; C is slide (Nerd Stash). One unofficial wiki says double-tap Space is a boost dash and that "fire a hook, then double-tap Space" is the fastest way to travel, and that reloading in the air keeps momentum. Controller: LB/RB hooks, double-tap A to dash (unofficial). Gas drains when firing hooks and boosting; refill gas and blades at the map centre. ODM gear has 8 upgradeable stats over 15 grades (E- to A+), including ODM Control and ODM Range; guides say upgrade ODM Speed first. After a kill the hook detaches on its own (PC Invasion).
- **Retake** (DevForum control post, last updated Nov 2023): while hooked, **A / D orbit left / right** around the anchor and **W / S orbit up / down**; Shift boosts while hooked. Gas lasts about **5 minutes normally, about 2.5 minutes while boosting**.
- **AoT: Freedom Awaits:** Q/E hooks, **Shift fires both hooks at once**, Space spends gas for speed, 1 equips gear, R draws blades (Gamepur).
- **AoT: Last Breath** (its Roblox page description): E/Q hooks, **Space + E/Q = gas boost**, double Space = double jump. Gamepur calls its ODM controls the best it had seen, and says it has gear upgrades and mounts.
- **Untitled Attack on Titan:** 17 ODM gear options with different stats; tier lists rank them by stat boosts.
- **AOT: Freedom War:** only a codes page was found; it mentions special weapons bought with GP. Nothing on ODM.
- **AOT: Grand Rising** (unreleased): test footage shows live **speed, gas and grapple-distance readouts** on screen.
- **DevForum builders:** people building ODM say rope and spring constraints "can get a little buggy", which is why many write their own physics (as we do).

### Comparison
| Feature | AOT Venture | Other games | Ours |
| --- | --- | --- | --- |
| Hook keys | Q / E | Q / E almost everywhere; LB/RB or LT/RT on controller | Q / E, LT / RT, touch L / R |
| Reel | Separate input (hold Space / middle mouse) | Usually automatic while hooked | Automatic while the hook key is held |
| Boost | Left Shift in the air (Space in some guides) | Space while hooked (AoTR), Shift (Retake), Space + hook (Last Breath) | Space, along the camera |
| Boost steering while hooked | W up, S down, A/D sideways, no key = forward pull | Retake: A/D orbit sideways, W/S orbit up/down | **None**: boost always follows the camera |
| Dash / burst | Burst, Back Burst (S + Burst) | AoTR double-tap Space dash | **None** |
| Free launch | Reel In: no gas, 2 s cooldown, stronger when moving away | not found | **None** |
| Spin move | Levi Spin (air double tap) | not found | **None** |
| Both hooks at once | not stated | Freedom Awaits: Shift | **None** (press Q and E together) |
| Hook break | not stated | AoTR: B; auto-detach after a kill | Let go of the key |
| Spam protection | Hook tension: overuse disables hooks for a while | not found | 0.2 s cooldown per side |
| Gas | Limited; low gas = leave; buffed after testing | Retake ~5 min, ~2.5 min boosting; AoTR refill at map centre | 100 gas; 4/s per hook, +18/s boosting; slow ground refill; supply wagons |
| Gas check | G key + HUD meter | gas bar (AoTR blue bar) | bottom-left bar with %, low-gas colour and vignette |
| Gear upgrades | Gen One → Gen Two | AoTR 8 stats × 15 grades; Untitled AoT 17 gears | rank perks (gas, blades) |
| Nape / kill | blind → cripple legs → one nape cut | cut limbs first (Round 2) | nape assist 5°, speed-scaled damage, leg/arm crippling |
| Blades | R after a pair snaps | R reload; refill stations | R reload, durability bar, spare sets |
| Mobile | Resizable, movable, see-through buttons | not found | Fixed L / R / GAS buttons |
| Rebinding | In-game keybind menu | AoTR has a keybind menu | Only in `AOT_InputConfig` (code) |
| Camera / FX | Shift lock; gas trail seen | Grand Rising: speed/gas/range readouts | FOV 70→92 with speed, speed lines, shake, gas puffs, wind sound |
| Gear look, cable, sounds | **No source found** | No source found | Blender gear v2 on R15, Beam cables, hook head |

### What to build next (ranked)
1. **Directional input while hooked.** While a hook is attached, use W/A/S/D to steer: A/D orbit around the anchor, W/S move up/down, no key = straight pull. Both Venture and Retake do some version of this, and it is how players do orbit attacks (Round 2 idea 3). Add it to `AOT_ODMPhysics` as a sideways force at right angles to the rope.
2. **A short gas dash (Burst) plus Back Burst.** A one-off speed burst in the move direction (backward with S), with a gas cost and a short cooldown. Double-tap boost or a separate key. This also covers the "slingshot" idea from Round 2.
3. **Free "Reel In" launch.** A no-gas pull along attached hooks with a ~2 s cooldown, stronger when you are swinging away from the anchor. It rewards momentum instead of holding boost, which is the core of Venture's feel.
4. **Separate reel from hold.** Option where holding a hook only keeps the rope (pure swing) and a reel key (middle mouse / Space) shortens it. Keep our current "hold = reel" as the default for beginners, put the other in settings.
5. **Rebind menu and movable mobile buttons.** Show `AOT_InputConfig` binds in the settings menu so players can change them, and let mobile players resize, move and fade the L / R / GAS buttons.
6. **"Both hooks" key and a hook-break key.** One key (e.g. Shift or a gamepad button) fires both hooks at the crosshair; one key drops both. Auto-release hooks on a titan when it dies.
7. **Hook spam limit.** A soft "tension" limit: too many hooks in a few seconds briefly weakens or blocks hooking, **with a visible indicator** (Venture players are confused because there is no timer).
8. **Spin attack.** An air move with spinning blades for a nape pass (Levi Spin style), using our existing combat damage.
9. **Gas balance pass.** Our tank empties in ~25 s of one-hook reeling; Retake lasts minutes. Venture raised gas after testing. Playtest and probably lower drain or raise `MaxGas`.
10. **Small HUD extras.** Optional speed and hook-distance readout (Grand Rising), and a beginner tip that W while boosting means up, if we copy that layout.

### Round 4 sources
- [Venture AOT Wiki home (ventureaot.wiki)](https://ventureaot.wiki/)
- [Venture AOT ODM Controls Guide (ventureaot.wiki)](https://ventureaot.wiki/guides/odm-controls/)
- [Venture AOT Getting Started (ventureaot.wiki)](https://ventureaot.wiki/guides/getting-started/)
- [Venture AOT Guides Hub (ventureaot.wiki)](https://ventureaot.wiki/guides/)
- [Venture AOT Titan Rush Guide (ventureaot.wiki)](https://ventureaot.wiki/guides/titan-rush/)
- [Venture AOT Colossal Titan (ventureaot.wiki)](https://ventureaot.wiki/guides/colossal-titan/)
- [Venture AOT Wiki home (venture-aot.wiki)](https://venture-aot.wiki/)
- [Venture AOT ODM Gear: Movement, Gas, and Skill Use (venture-aot.wiki)](https://venture-aot.wiki/odm)
- [Four ODM Movement Tools Explained (venture-aot.wiki)](https://venture-aot.wiki/odm/skills)
- [Venture AOT ODM Controls: Hooks and Boost Directions (venture-aot.wiki)](https://venture-aot.wiki/odm/odm-controls)
- [Venture AOT Gas Burst: Forward and Backward Movement (venture-aot.wiki)](https://venture-aot.wiki/odm/gas-burst)
- [Venture AOT Gas Management (venture-aot.wiki)](https://venture-aot.wiki/odm/gas-management)
- [Venture AOT ODM Gear: Hooks, Momentum, and Routes (venture-aot.wiki)](https://venture-aot.wiki/odm/odm-gear)
- [Venture AOT Hooks Not Working: Tension or Input? (venture-aot.wiki)](https://venture-aot.wiki/odm/hooks-not-working)
- [Venture AOT Tutorial: Practice Hooks, Boost, and Returns (venture-aot.wiki)](https://venture-aot.wiki/guides/tutorial)
- [Venture AOT: How to Play (venture-aot.wiki)](https://venture-aot.wiki/guides/how-to-play)
- [Venture AOT Settings: Keybinds, Mobile Layout, and Appearance (venture-aot.wiki)](https://venture-aot.wiki/settings)
- [Venture AOT Best ODM Gear: Generation One or Two (venture-aot.wiki)](https://venture-aot.wiki/tier-list/best-odm-gear)
- [Venture AOT Tier Lists (venture-aot.wiki)](https://venture-aot.wiki/tier-list)
- [AOT: Venture Wiki home (aotventure.wiki)](https://www.aotventure.wiki/)
- [AOT Venture ODM Physics Controls (aotventure.wiki)](https://www.aotventure.wiki/controls/AOT-Venture-odm-physics-controls)
- [AOT Venture Controls (aotventure.wiki)](https://www.aotventure.wiki/controls/AOT-Venture-controls)
- [AOT Venture Keybinds (aotventure.wiki)](https://www.aotventure.wiki/controls/AOT-Venture-keybinds)
- [AOT Venture Shift Lock (aotventure.wiki)](https://www.aotventure.wiki/controls/AOT-Venture-shift-lock)
- [AOT Venture ODM Movement Guide (aotventure.wiki)](https://www.aotventure.wiki/guide/AOT-Venture-odm-movement-guide)
- [AOT Venture How to Use ODM Gear (aotventure.wiki)](https://www.aotventure.wiki/guide/AOT-Venture-how-to-use-odm)
- [AOT Venture How to Play (aotventure.wiki)](https://www.aotventure.wiki/guide/AOT-Venture-how-to-play)
- [AOT Venture Mobile Gameplay (aotventure.wiki)](https://www.aotventure.wiki/mobile/AOT-Venture-mobile-gameplay)
- [AOT Venture Mobile ODM Tips (aotventure.wiki)](https://www.aotventure.wiki/mobile/AOT-Venture-mobile-ODM-tips)
- [AOT Venture Mobile Update (aotventure.wiki)](https://www.aotventure.wiki/mobile/AOT-Venture-mobile-update)
- [AOT Venture Attack Titan combat guide (aotventure.wiki)](https://www.aotventure.wiki/titans/AOT-Venture-attack-titan)
- [Venture AOT codes (Destructoid)](https://www.destructoid.com/venture-aot-codes/)
- [Retake: Controls & Bulletin Board (Roblox DevForum)](https://devforum.roblox.com/t/retake-controls-bulletin-board/1737375)
- [Attack on Titan Revolution controls (Gamezebo)](https://www.gamezebo.com/walkthroughs/attack-on-titan-revolution-controls/)
- [Roblox Attack on Titan Revolution starter guide (The Nerd Stash)](https://thenerdstash.com/roblox-attack-on-titan-revolution-starter-guide)
- [AoT Revolution beginners guide (unofficial wiki)](https://attack-on-titan-revolution-wiki.pages.dev/beginners-guide)
- [AoT Revolution ODM gear (unofficial wiki)](https://attack-on-titan-revolution-wiki.pages.dev/odm-gear)
- [Attack on Titan Revolution ODM Gear Guide (Roonby)](https://roonby.com/2024/07/18/attack-on-titan-revolution-odm-gear-guide/)
- [AoT Revolution fastest way to upgrade ODM gear (ItemLevel)](https://itemlevel.net/aot-revolution-fastest-way-to-upgrade-odm-gear)
- [Attack on Titan Revolution controls guide (TryHard Guides)](https://tryhardguides.com/attack-on-titan-revolution-controls-guide-pc-xbox-playstation/)
- [Best Roblox Attack on Titan games (Gamepur)](https://www.gamepur.com/guides/best-roblox-attack-on-titan-games)
- [AoT: Last Breath (Roblox game page)](https://www.roblox.com/games/3224790922)
- [Best ODM gear tier list in Untitled Attack on Titan (ItemLevel)](https://itemlevel.net/best-odm-gear-tier-list-in-untitled-attack-on-titan-roblox/)
- [Attack on Titan: Freedom War codes and tips (SuperCheats)](https://www.supercheats.com/attack-on-titan-freedom-war-codes-tips)
- [AOT: Grand Rising, ODM gear testing (All Things How)](https://allthings.how/aot-grand-rising-on-roblox-beast-titan-animations-and-odm-gear-testing/)
- [Attack on titan ODM gear movement feedback (Roblox DevForum)](https://devforum.roblox.com/t/attack-on-titan-odm-gear-movement-feedback/3362176)
- [ODM Gear Movement Help (Roblox DevForum)](https://devforum.roblox.com/t/odm-gear-movement-help/929684)

## Round 5: what the gear really looks like in game

Round 4 was mostly from text. This round looked at pictures: the store screenshots of Venture : AOT, Attack on Titan Revolution, AOT: Vengeance and Untitled Attack on Titan, and YouTube thumbnails and mid-video frames from gameplay videos. Most store images are drawn covers, not the game, so the findings below come from the real in-game frames.

**Two ways games hang the blade boxes**
1. **Upright down the thigh** (Venture, Revolution and other current games). Each box hangs from the belt down the outer back of the thigh to about the knee, in light grey metal. The stored blades' tips show at the bottom. Seen from behind, the back unit is a horizontal silver drum across the small of the back, with the wires coming off it.
2. **Long and level at the hip** (Untitled AoT, Vengeance, Freedom Awaits, and closest to the anime). A long box at each hip runs from the front of the leg to well behind it. A gas cylinder lies along its whole top, and dark metal clamps wrap round both, with slot windows in the clamps.

**Other details all of them share**
- The gear is **big and chunky** next to the blocky body, so it reads from far away.
- The **back unit is small** next to the boxes: a drum or a round housing at belt height.
- **Grips** are C-shaped trigger handles. **Blades** are long with diagonal break-off lines.
- The **gas** blasts from the back unit in a white cloud.

**What we changed (v4 mesh gear)**
- The blade boxes now hang upright down the thighs (style 1, as in Venture). The gas tanks stand along the backs of the boxes, held by clamps that wrap round both, with hoses up to the back unit.
- The blades have break-off lines.
- The back unit keeps the round hub with a wire reel on each side, so from behind it reads as a drum across the lower back.

Pictures came from Roblox's own game pages (store screenshots) and YouTube video thumbnails. Nothing was copied into the game: these were only looked at to judge shapes and placement.

Sources for this round:
- [Venture : AOT](https://www.roblox.com/games/95647653793720), [AOT: Vengeance](https://www.roblox.com/games/15502637472) (store screenshots)
- [How to Master ODM Gear in Attack on Titan: Revolution](https://www.youtube.com/watch?v=cY2K4Ao1WAA), [The MOST REALISTIC AOT Game on Roblox](https://www.youtube.com/watch?v=7Kk3WjvfKEs), [Roblox new incoming Aot Game AOT:Venture Guide](https://www.youtube.com/watch?v=H89WBv5eAe8), [Complete ODM Gear Tutorial](https://www.youtube.com/watch?v=c5UxgtJsq8w)
- [EVERY ODM GEARS SHOWCASE IN UNTITLED ATTACK ON TITAN](https://www.youtube.com/watch?v=gYRgTH2mun4), [Attack on Titan: Freedom Awaits Beginners Guide](https://www.youtube.com/watch?v=d1NPPxcQLqY), [ODM Gear Sold Separately (Venture)](https://www.youtube.com/watch?v=whWLHL52kOE)

## Round 6: the blade boxes, looked at again

Round 5 read the blade boxes as upright from back-view frames. This round looked for views from the side and of the gear on its own:
- **AOT Venture gear showcase** (the "First Generation" and "Third Generation" gear laid out on a table): the whole set is long and low. A boxy back unit with grooves sits in the middle, with a long rectangular silver blade box on each side, lying flat, with mechanisms on their ends.
- **AOT: Revolution menu** (a player from the back and side): a long dark box on the hip, running front to back and sticking out behind the body, with bands round it.
- **AOT: Revolution flying shot** (from the front): you only see the square front ends of the boxes beside the thighs, with a small cylinder on top. That is the same front-to-back box seen end-on.
- **AOT: Revolution mobile gameplay** (Complete ODM Gear Tutorial, a player seen from behind): the dark boxes sit at each hip seen end-on, with a cylinder on top.
- **Venture back view** (Venture guide video): a horizontal drum across the lower back, and the box ends at each hip.
- A thumbnail first used here ("ODM Gear Advance") turned out to be a Build A Boat For Treasure build, not an AoT game. It was removed and is not used.

**Conclusion:** the boxes lie lengthways along each hip, front to back, like the anime scabbards. Back and front views only show their ends, so they looked upright in Round 5.

**What we changed:** the v4 blade boxes now lie lengthways along the hips (from just in front of the hip to well behind it) with the blade grips at the front and the tips at the back. The gas tank rides along the outside of each box in two clamps, and a hose runs from its back valve to the reel. The back unit stays the wide grooved housing.

Sources for this round (thumbnails and auto-frames only, looked at, nothing copied):
- [AOT: Venture Re-Showcasing all gear with maxed out upgrades](https://www.youtube.com/watch?v=Lolksr6cLDI)
- [Attack on Titan: Revolution Advanced Customization Gamepass Showcase](https://www.youtube.com/watch?v=907OrTOwFjI)
- [AOT: Revolution Blades Guide](https://www.youtube.com/watch?v=0BRvdC9V7dA)
- [Complete ODM Gear Tutorial (AOT: Revolution)](https://www.youtube.com/watch?v=c5UxgtJsq8w), [Roblox new incoming Aot Game AOT:Venture Guide](https://www.youtube.com/watch?v=H89WBv5eAe8)

## Round 7: AOT Venture only

The user picked AOT Venture as the one game to match. Frames from Venture videos only:
- **Flying shots** ("Learn the Basics", gameplay compilations): the blade boxes lie along the body while flying, so when standing they hang **upright down the outside of the thighs**. They are tall and chunky, **matte grey to near-black**, with black frames round them.
- **Back view** (Venture guide): a **round drum across the lower back**, with the box ends at each hip.
- **Gear showcase** (gear on a table): higher-tier gear is lighter silver-blue; the standard gear is darker.

Round 6's lengthways boxes match AoT: Revolution, not Venture. The v4 gear now follows Venture: upright gunmetal boxes with black frames and grips out of the top, tanks down their back edges, and the drum back unit.

Sources (thumbnails and auto-frames only, looked at, nothing copied):
- [How To Play AOT : Venture](https://www.youtube.com/watch?v=TnRaFOiebUU), [TITANS! U Must DIE!](https://www.youtube.com/watch?v=xbuqmW0IBbM), [Unlocking Your Skills](https://www.youtube.com/watch?v=WCbY1S15-Wc)
- [AOT: Venture Re-Showcasing all gear](https://www.youtube.com/watch?v=Lolksr6cLDI), [Roblox new incoming Aot Game AOT:Venture Guide](https://www.youtube.com/watch?v=H89WBv5eAe8)

## Sources

- [Attack on Titan Revolution ODM gear guide (Gamezebo)](https://www.gamezebo.com/walkthroughs/attack-on-titan-revolution-odm-gear/)
- [Attack on Titan Revolution controls (Gamezebo)](https://www.gamezebo.com/walkthroughs/attack-on-titan-revolution-controls/)
- [Attack on Titan Revolution beginner's guide (Sportskeeda)](https://www.sportskeeda.com/roblox-news/attack-on-titan-revolution-guide)
- [Attack on Titan Revolution community ODM tips](https://attackontitanrevolutionroblox.wiki/community/reddit/)
- [Omni-directional mobility gear (Anime), Attack on Titan Wiki](https://attackontitan.fandom.com/wiki/Omni-directional_mobility_gear_(Anime))
- [How does ODM gear work? (Sportskeeda)](https://www.sportskeeda.com/anime/odm-gear-attack-titan-explained)
- [What is ODM gear? (Attack on Titan Codex)](https://attackontitancodex.com/en/encyclopedia/what-is-the-odm-gear)
- [The strange proportions of the Titans (Sportskeeda)](https://www.sportskeeda.com/anime/the-strange-proportions-titans-attack-titan-proof-isayama-s-genius)
- [Attack on Titan: Titans (TV Tropes)](https://tvtropes.org/pmwiki/pmwiki.php/Characters/AttackOnTitanTitans)
