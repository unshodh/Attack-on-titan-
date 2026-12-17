# Attack on Titan — Roblox Studio Build Notes

> Saved from the project owner's notes (v0.4). The code blocks below are the
> notes as written. The `.lua` files in this folder are the versions that were
> actually run and tested in Studio. They include small fixes (titan
> HipHeight 0, separate test positions, cape behind the wearer, blade §7b
> shared gas). Use the `.lua` files when building.

**Version:** 0.4 (Models → Titan AI → Blade System → ODM Swing Physics)
**Last updated:** 2026-12-17
**Environment:** Roblox Studio only (Command Bar scripts + manual script paste where noted)

---

## Build Order (what's done)

| # | Asset / System          | Status | File section |
|---|-------------------------|--------|--------------|
| 1 | Wall arc generator      | ✅ Done | §1 |
| 2 | Titan rig generator     | ✅ Done | §2 |
| 3 | ODM gear model          | ✅ Done | §3 |
| 4 | Survey Corps cloak      | ✅ Done | §4 |
| 5 | Titan AI + nape kill    | ✅ Done | §5 |
| 6 | Blade system + HUD      | ✅ Done | §6 |
| 7 | ODM swing physics       | ✅ Done | §7 |

**Next up:** §8 Wall placement + Survey Corps spawn (pending)

---

## How to run the scripts

1. Open Roblox Studio → **View → Command Bar**
2. Paste one block at a time
3. Press **Enter**
4. If a script shows up empty afterward: right-click it, open the script, paste the code from between `[==[` and `]==]` manually (Studio's security block)

Save each generated model: right-click model → **Save to File** → becomes an `.rbxm` asset for your library.

**Order matters:** §6 must run before §7b (the blade edits reference attributes that §7 initializes). §7a sets up the `Gas` attribute if it doesn't exist yet.

---

## §1 — Wall Arc Generator

Builds a curved wall of concrete segments. Run with `endDeg = 90` for a quarter arc test, `endDeg = 360` + `segments = 48` for a full district ring.

Script: [`1_WallArcGenerator.lua`](1_WallArcGenerator.lua)

**Scale reference:** 120 studs ≈ 24 m. Wall Maria canon height is 50 m → use `height = 250`.

---

## §2 — Titan Rig Generator

Humanoid + Motor6D rig, fully scalable. Has `HumanoidRootPart`, `Head`, `Left Arm`, `Right Arm`, `Left Leg`, `Right Leg`.

Script: [`2_TitanRigGenerator.lua`](2_TitanRigGenerator.lua)

**Scale reference:** `scale = 1` ≈ 6 m tall. `scale = 2` ≈ 12–15 m. `scale = 0.5` ≈ 3 m class.

---

## §3 — ODM Gear Model

Back-mounted unit + spools + gas canisters + sheathed blades. Anchored handle for easy attach.

Script: [`3_ODMGearModel.lua`](3_ODMGearModel.lua)

**Attach to character later:** unanchor handle → `handle.CFrame = torso.CFrame * CFrame.new(0, 0, -1)` → `WeldConstraint` handle to torso.

---

## §4 — Survey Corps Cloak

Two-plate cape: shoulder mantle + back plate, green fabric material.

Script: [`4_SurveyCorpsCloak.lua`](4_SurveyCorpsCloak.lua)

**Emblem:** search Creator Store for "Survey Corps" or "Wings of Freedom" decal → drop on `Cape` part.

---

## §5 — Titan AI + Nape Kill System

Installs on every Titan in Workspace. Chases nearest player, attacks within range, nape = one-shot kill when touched by a Blade, body parts = chip damage.

Script: [`5_TitanAINapeKill.lua`](5_TitanAINapeKill.lua)

**Tuning constants** (top of the inner script):
- `CHASE_RANGE = 500`
- `ATTACK_RANGE = 14`
- `ATTACK_COOLDOWN = 1.5`
- `ATTACK_DAMAGE = 25`
- `BODY_DAMAGE = 25`
- `BODY_HIT_CD = 0.3`

**Nape hitbox auto-scales** with Titan size — no change needed for 3m / 15m / abnormal variants.

---

## §6 — Blade System + HUD

Tool in StarterPack, durability + gas meter, click-to-swing with Motor6D tween, R to resupply, HUD bottom-left.

Script: [`6_ODMBladeSystemHUD.lua`](6_ODMBladeSystemHUD.lua) (§7b already applied)

**Tuning constants** (top of `BladeServer`):
- `MAX_GAS = 100`
- `MAX_DURABILITY = 10`
- `GAS_PER_SWING = 2`
- `SWING_COOLDOWN = 0.4`
- `TOUCH_COOLDOWN = 0.25`
- `REPAIR_TIME = 3`

**Attributes exposed on player (read by HUD):**
- `Gas`, `MaxGas`
- `BladeDurability`, `MaxBladeDurability`
- `BladeBroken`

---

## §7 — ODM Swing Physics

Grapple launch on **right-click**, hold to reel in, release to let go. `RopeConstraint` + launch impulse + `PlatformStand` to keep the humanoid out of the physics. Drain is tied into the same `Gas` attribute as the blade.

**Input key:** `MouseButton2` (right-click) — deliberately avoids left-click so the blade's `Tool.Activated` still fires on left mouse.

### §7a — Command Bar block (installs ODM system)

Script: [`7_ODMSwingPhysics.lua`](7_ODMSwingPhysics.lua)

### §7b — Manual edit to `BladeServer` (CRITICAL)

Already applied in `6_ODMBladeSystemHUD.lua` and in the Studio place.

`BladeServer` used to hold its own local `gas` variable. If ODM drains the `Gas` attribute, the blade doesn't see it and overwrites it on the next swing. The four changes:

1. Delete `local gas = MAX_GAS`.
2. In `swing()`, read and write `Gas` on the player:
   ```lua
   if broken then return end
   local plrG = getPlayer()
   if not plrG then return end
   local now = os.clock()
   if now - lastSwing < SWING_COOLDOWN then return end
   local gas = plrG:GetAttribute("Gas") or 0
   if gas < GAS_PER_SWING then return end
   lastSwing = now
   plrG:SetAttribute("Gas", math.max(0, gas - GAS_PER_SWING))
   sync()
   ```
3. In `sync()`, delete the `Gas` and `MaxGas` lines.
4. In `resupplyRE.OnServerEvent`, change `gas = MAX_GAS` to `plr:SetAttribute("Gas", MAX_GAS)`.

After this, `Gas` on the player is the **single source of truth** — blade and ODM both read/write the same attribute, HUD already reads it, nothing else changes.

### ODM tuning constants

`ODMSystem` (server, top of script):
- `MAX_RANGE = 300` — hook reach in studs
- `LAUNCH_SPEED = 150` — initial impulse. **Snappy:** 150–200. **Floaty:** 80–100.
- `REEL_SPEED = 60` — studs/sec rope shortens. **Snappy:** 80–120. **Floaty:** 25–40.
- `GAS_PER_SECOND = 5` — drain while attached. At 100 max gas → ~20 s of flight.
- `MIN_ROPE_LENGTH = 8` — how close you can reel in

`ODMClient` (client):
- `HOOK_KEY = Enum.UserInputType.MouseButton2` — right-click. Change to `MouseButton1` if you want left-click, but that will conflict with the blade swing.

---

## Testing checklist (per build)

**Blade system (§6):**
- [ ] F5 → ODMBlade auto-equips, HUD appears bottom-left
- [ ] Click → blade arcs, gas drops 2 per swing
- [ ] Blade touches Titan body → durability −1, Titan HP −25
- [ ] Blade touches red nape → Titan dies instantly
- [ ] Durability reaches 0 → blade fades, label reads BLADE BROKEN, repairs in 3 s
- [ ] Press R → gas + durability refill
- [ ] Blade touches another player → nothing happens (no friendly fire)

**Titan AI (§5):**
- [ ] Titan walks toward player
- [ ] Player takes 25 damage per hit within 14 studs
- [ ] Titan freezes on death (ragdoll comes later)

**ODM swings (§7):**
- [ ] Right-click at a wall → rope appears, player launches toward hit point
- [ ] Hold right-click → rope shortens, player pulls in
- [ ] Release right-click → rope disappears, momentum carries
- [ ] GAS bar drains at ~5/sec while attached
- [ ] Gas hits 0 while attached → auto-release, right-click does nothing until resupply
- [ ] Right-click at empty sky → nothing happens (raycast miss)
- [ ] Blade swing (left-click) still works while not grappling

**Full loop:**
- [ ] Grapple to wall → release at Titan → swing blade → hit nape → kill
- [ ] Verify gas is one shared number across blade + ODM (HUD stays accurate)

---

## Known limitations (current build)

**Blade (§6):**
- **Nape kill costs 1 durability.** To make it free, add `if hit.Name == "Nape" then return end` at the top of `blade.Touched` in `BladeServer`.
- **Blade doesn't visually snap when broken** — fades to 85% transparency instead.

**Titan AI (§5):**
- **Death state = freeze in place.** Proper ragdoll + fall-over animation pending.
- **Titans have no animation.** They slide via `Humanoid:MoveTo()`. Animation pass comes later.

**ODM (§7):**
- **Single hook only.** No left/right hook pair yet — both ODM blades hang off the character; only one grapple at a time.
- **`PlatformStand = true` while swinging** means no fall animation and no auto-rotate. Character can look stiff mid-swing. Animation pass fixes this.
- **No thruster particle / gas cloud VFX.** Drain works, visual doesn't.
- **No "physics state" transition** — if you release mid-swing you keep `WalkSpeed` and can walk immediately. Once ragdoll/animation pass goes in, this gets a smoother handoff.
- **Rope doesn't collide** — it can pass through geometry visually (normal for `RopeConstraint`, fine for ODM).
- **No reel-to-nothing prevention** — `MIN_ROPE_LENGTH = 8` clamps it, but if you anchor inside a wall you'll be stuck reeling against it until release.

**Global:**
- **`Script.Source` from Command Bar can fail silently.** If a script is empty after running, paste the `[==[ ... ]==]` block manually.
- **Script run order matters.** §6 before §7b. §7a creates the `Gas` attribute if missing.

---

## §8 — Wall placement + Survey Corps spawn (PENDING)

**Spec so far:**
- Place walls in a real district layout (use §1 generator with `endDeg = 360`)
- Survey Corps spawn point inside Wall Maria
- Auto-attach ODM gear + cloak to player on join
- Resupply stations at wall bases (press R near them → refill gas + durability)

---

## §9 — Titan variants (PENDING)

**Spec so far:**
- 3m class (scale 0.5)
- 15m class (scale 2)
- Abnormal — erratic movement pattern (no chase, random dashes)
- Armored — nape blocked until broken (extra hitbox / armor layer)

---

## §10 — Animation + ragdoll pass (PENDING)

**Spec so far:**
- Titan walk/attack keyframe animations
- Player ODM pose (leaning into swing)
- Blade swing curve refinement
- Ragdoll on Titan death via `Ragdoll` physics

---

## Asset library (save these as `.rbxm`)

Right-click each model → **Save to File**:
- `WallArc` (or single `WallSegment` template)
- `Titan_15m` (or rig template with no AI)
- `ODMGear`
- `SurveyCorpsCloak`
- `ODMBlade` tool (from StarterPack)

---

## Roadmap after §7

1. **§8 Wall placement + spawn** ← next
2. **§9 Titan variants** — 3m / 15m / abnormal / armored
3. **§10 Animation + ragdoll pass**
4. **Thunder spears** — optional secondary weapon
5. **Multiplayer balance** — shared gas resupply points, team spawns
6. **District interior** — buildings, streets, Garrison HQ

---

## File dependency map (what's where)

| Script / Object | Location | Created by |
|---|---|---|
| `WallArc` folder | Workspace | §1 Command Bar |
| `Titan_15m` model | Workspace | §2 Command Bar |
| `TitanAI` script | inside each Titan | §5 Command Bar |
| `Nape` part | inside each Titan `Head` | §5 Command Bar |
| `ODMGear` model | Workspace | §3 Command Bar |
| `SurveyCorpsCloak` model | Workspace | §4 Command Bar |
| `ODMBlade` tool | StarterPack | §6 Command Bar |
| `BladeServer` script | inside `ODMBlade` | §6 Command Bar |
| `BladeClient` script | inside `ODMBlade` | §6 Command Bar |
| `BladeHUD` script | StarterPlayerScripts | §6 Command Bar |
| `BladeResupply` RemoteEvent | ReplicatedStorage | §6 Command Bar |
| `ODMFire` RemoteEvent | ReplicatedStorage | §7a Command Bar |
| `ODMReel` RemoteEvent | ReplicatedStorage | §7a Command Bar |
| `ODMRelease` RemoteEvent | ReplicatedStorage | §7a Command Bar |
| `ODMSystem` script | ServerScriptService | §7a Command Bar |
| `ODMClient` script | StarterPlayerScripts | §7a Command Bar |
| `GasInit` script | ServerScriptService | §7a Command Bar |

---

*End of notes — v0.4*
