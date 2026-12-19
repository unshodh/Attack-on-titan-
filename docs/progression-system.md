# Progression System (v1)

Saved stats, XP, seven ranks, and perks that unlock as you rank up.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_Progression.lua` | `ReplicatedStorage/AOT_Shared/AOT_Progression` | ModuleScript |
| `roblox/ServerScriptService/AOT_ProgressionService.server.lua` | `ServerScriptService/AOT_ProgressionService` | Script |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_ProgressionClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_ProgressionClient` | LocalScript |

This step also updated these earlier files. Re-copy them, or just use the rebuilt `build/AOT_Playtest.rbxlx`:
- `AOT_ODMConfig`, `AOT_ODMMovementServer`, `AOT_ODMClient`: gas capacity perk; the gas bar uses your own maximum.
- `AOT_CombatConfig`, `AOT_CombatServer`, `AOT_CombatClient`: blade, spare, reload and damage perks. The combat server no longer manages leaderstats.
- `AOT_MissionService`, `AOT_Missions`: mission results and rescues award XP. The mission service no longer manages leaderstats.

## XP

| Action | XP |
| --- | --- |
| Kill a Pure titan | 40 |
| Kill an Abnormal titan | 75 |
| Training dummy | 0 |
| Rescue a stranded soldier (the player who reaches them) | 30 |
| Mission won (everyone in the server) | 150 |
| Mission failed (everyone, for taking part) | 30 |

A solo player winning Extermination earns about 350 XP per 6-minute mission. That's about 29 missions, or 3 hours, to reach Captain.

## Ranks and perks

Perks stack: each rank keeps everything below it.

| # | Rank | XP | New perk |
| --- | --- | --- | --- |
| 1 | Trainee | 0 | none |
| 2 | Cadet | 300 | +10% gas capacity |
| 3 | Soldier | 900 | +1 spare blade set |
| 4 | Veteran | 2,000 | +2 hits per blade pair |
| 5 | Squad Leader | 3,800 | +10% gas, 20% faster reload |
| 6 | Section Commander | 6,500 | +1 spare blade set |
| 7 | Captain | 10,000 | +10% slash damage |

At Captain: 121% gas, 6 spare sets instead of 4, 10 hits per pair instead of 8, 0.88 s reloads, and ×1.1 damage.

Perks are read when your character spawns, so **a promotion takes effect at your next deployment**. Every mission start respawns everyone, so this happens naturally. The promotion banner says so.

Ranks, XP values and perks are all in `AOT_Progression`.

## Saved data

- **DataStore** `AOT_PlayerData_v1`, key `player_<UserId>`. It saves XP, Kills, AbnormalKills, MissionsPlayed, MissionsWon and SoldiersRescued.
- **When it saves:** on leave, every 2 minutes if something changed, and when the server shuts down. Saves use `UpdateAsync`.
- **Load failures:** loading retries 3 times. If it still fails, the player plays that session **without saving**, so progress we couldn't read is never overwritten with zeros.
- **Unpublished places,** like the playtest file, never use DataStores. Progress works for the session and the HUD says "Progress is not being saved in this server".
- **To test saving in Studio:** publish the place, then enable *Game Settings → Security → Enable Studio Access to API Services*.

## Leaderboard

The progression service owns `leaderstats`, which shows **Rank**, **Kills** (saved total) and **Missions** (saved wins).

## HUD

- **Bottom-left:** rank name, "1240 / 2000 XP to Veteran" and a progress bar.
- **"+40 XP"** floats up whenever you earn XP.
- **On promotion:** "PROMOTED: SOLDIER" with the new perk.
- When saved data loads at join, no fake "+XP" or promotion popups appear.

## How the systems connect

- Combat fires `ServerStorage/AOT_ServerEvents/TitanKilled(killer, titan)`. Progression gives kill XP.
- Missions fire `AOT_ServerEvents/ProgressEvent(player, kind)`, where kind is `MissionSuccess`, `MissionFailed` or `SoldierRescued`. Progression gives XP and stats.
- Progression sets Player attributes such as `AOT_PerkGasMultiplier` and `AOT_PerkExtraSpareBlades`. The ODM and combat servers read them when a character spawns. These values are set only by the server, so players can't fake them.

## Test in Studio

1. Open the rebuilt `build/AOT_Playtest.rbxlx` and press Play.
2. The bottom-left shows Trainee, 0 / 300 XP, and the "not being saved" note.
3. Kill a titan: "+40 XP", and Kills goes up on the leaderboard. Kill a training dummy: no XP.
4. Win or fail a mission: +150 or +30 for everyone. In Rooftop Rescue, the rescuer gets +30 per soldier.
5. Reach 300 XP: "PROMOTED: CADET". At the next mission start, your gas bar holds 110.
6. To test faster, temporarily lower the rank XP values in `AOT_Progression`.
7. Saving: in a published place with API access on, earn XP, leave, rejoin. Your rank and stats are still there.

## Known limitations (v1)

- No session locking: if the same player joins two servers at once, the last one to save wins.
- No unlockable cosmetics or gear choices yet. Perks are automatic.
- No global leaderboard (OrderedDataStore) yet.
- **Untested:** none of this has been run in Studio yet.
