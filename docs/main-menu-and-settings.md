# Main menu and settings (v1)

Players join on a **title screen**. The camera slowly circles the district behind a blurred backdrop, with **PLAY**, **SETTINGS** and **CONTROLS**. The menu can be opened again at any time during play. Settings are **saved with the player's progress**.

## Using it

| | Keyboard / mouse | Controller | Touch |
| --- | --- | --- | --- |
| Open / close menu | M, or the MENU button (left edge) | D-pad up | MENU button |
| Move between buttons | Mouse | Left stick or D-pad | Tap |
| Select | Click | A | Tap |
| Back | BACK button | B | BACK button |

During play, PLAY becomes **RESUME**. The game keeps running while the menu is open, because it's multiplayer. Your movement, hooks and blades are disabled while the menu is open, and held hooks are released when you open it.

## Settings

| Setting | Choices | Default | What it changes |
| --- | --- | --- | --- |
| Music volume | 0–100% | 100% | `AOT_Music` sound group |
| Effects volume | 0–100% | 100% | `AOT_SFX` sound group |
| Interface volume | 0–100% | 100% | `AOT_UI` sound group |
| Camera shake | 0 / 25 / 50 / 75 / 100% | 100% | All camera shake (kills, footsteps, hooks) |
| Speed lines and zoom | On / Off | On | Speed lines and the field-of-view widening at speed. Turn off if fast flight causes motion sickness. |
| HUD size | 100 / 125 / 150% | 100% (150% on Xbox) | Every AOT HUD, for TVs and small screens |
| Hook aim assist | On / Off | On | Controller aim assist for hooks |
| Rumble | On / Off | On | Controller vibration (D-pad down also toggles it) |
| Button hints | On / Off | On | The controller button list at the bottom right |

Volumes multiply the mix levels in `AOT_SoundConfig`, so 100% is the designed mix. **RESET ALL** puts every setting back to its default.

Mouse and controller camera sensitivity are not here. Roblox doesn't let games change them, so players set them in the Roblox menu (Esc → Settings).

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_SettingsConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_SettingsConfig` | ModuleScript |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_Settings.lua` | `ReplicatedStorage/AOT_Shared/AOT_Settings` | ModuleScript |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_MenuClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_MenuClient` | LocalScript |

Updated to read settings: `AOT_ProgressionService` (saving), `AOT_SoundClient`, `AOT_VFXClient`, `AOT_ODMClient`, `AOT_CombatClient` and `AOT_GamepadClient`.

## How it works

- **The list of settings** lives in `AOT_SettingsConfig.List`. Each setting is a fixed list of `Options`, so the menu steps through choices with `<` and `>`, which is easy on a controller. The server only accepts values from that list.
- **Client:** `AOT_Settings.Get(key)` returns the current value. `Set(key, value)` applies it at once, fires `Settings.Changed`, and sends it to the server 0.4 s after the player stops changing that setting.
- **Saving:** `AOT_ProgressionService` validates each change sent on `AOT_Remotes/Settings_Set`. It allows a burst of 20 changes, then 4 per second. Valid changes are stored in the player's DataStore record under `Settings`, and only settings the player actually changed are stored. Saved values are published as Player attributes `AOT_Setting_<key>`. The client reads them once, when `AOT_ProgressLoaded` turns true, and keeps any choice the player made before that.
  - Old saves without `Settings` load fine.
  - In an unpublished place, settings work for the session but aren't saved, the same as progress.
- **Menu open flag:** while the menu is open the client sets the Player attribute `AOT_MenuOpen`. The ODM and combat clients ignore input while it's set, and the menu disables character movement through the PlayerModule controls.
- **HUD size:** each element of the AOT HUDs gets a `UIScale` named `AOT_HudScale`. Named layout elements also have their pixel offsets from the screen edge scaled, so neighbouring elements don't overlap. The crosshair is left alone.

## Adding a setting

1. Add an entry to `AOT_SettingsConfig.List`, with Key, Label, Section, Options, Default and Format.
2. Where it matters, read `Settings.Get("YourKey")` and listen to `Settings.Changed`.

The menu row and saving come for free.

## Known limits

- The title is plain text: there's no logo image yet.
- The title-screen camera assumes the district is centred at the origin (`ORBIT_CENTER` in `AOT_MenuClient`).
- A player sitting on the title screen still counts toward the squad in missions.
- Controller B is also used by Roblox to leave button selection. If Roblox takes it, the menu puts the selection back and you use the BACK button. Check this in the playtest.
