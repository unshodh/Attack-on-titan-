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
