# Character look, ODM gear and customization (v1)

Every player spawns in a cadet-style uniform with a full set of part-built ODM gear and harness. From the menu's **CUSTOMIZE** page they can change their outfit, skin tone, regiment cloak and hair. Choices are saved with their other settings.

Everything is built from Roblox parts at runtime. No meshes, decals or asset IDs are used, so nothing has to be uploaded.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ServerScriptService/AOT_CharacterBuilder.lua` | `ServerScriptService/AOT_CharacterBuilder` | ModuleScript |
| `roblox/ServerScriptService/AOT_CharacterService.server.lua` | `ServerScriptService/AOT_CharacterService` | Script |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_SettingsConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_SettingsConfig` | ModuleScript (updated: Character settings) |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_MenuClient.client.lua` | `StarterPlayerScripts/AOT_MenuClient` | LocalScript (updated: CUSTOMIZE page) |

These replace the earlier `AOT_ODMGear` script. **Delete `ServerScriptService/AOT_ODMGear`** if you installed it, or every character gets two sets of gear.

## The gear (folder `AOT_ODMGear` in the character)

- **Belt** around the hips, with the **motor unit** at the back.
- **Two gas tanks** angled across the lower back.
- **Launchers** on each hip. The cables fire from here (attachments `AOT_LeftCableOrigin` and `AOT_RightCableOrigin` on `LowerTorso`).
- **Blade boxes:** long cases on each hip with 4 blade slots, end caps, a gas canister underneath and a strap.
- **Harness:** brown leather X straps across the back, chest straps and band, and straps around the upper and lower legs.
- **Grips and blades** in each hand. The blades hide while you have no blade durability or are reloading.

**Blender gear:** import `AOT_ODMGear_v2.fbx` into `ServerStorage/AOT_ServerAssets/ODMGearV2`, and every character gets the smooth Blender gear instead of the block gear. See [ODM gear v2 in Blender](odm-gear-v2-blender.md). (The older `ServerStorage/AOT_ServerAssets/ODM` folder belongs to the accessory-based equipment system and turns the block gear off.)

## Customize options

| Option | Choices | Default |
| --- | --- | --- |
| Outfit | Uniform, Avatar | Uniform |
| Skin tone | My avatar, or 1–8 | My avatar |
| Regiment | Survey, Garrison, Police, Cadet | Survey |
| Cloak | On, Off | Off |
| Hair and hats | Avatar, None | Avatar |

- **Uniform:**
  - tan jacket arms with jacket panels and a collar
  - white shirt
  - white trousers
  - dark brown boots

  The avatar's own clothes and layered clothing are stored in the character, not deleted, and come back when you switch to **Avatar**.
- **Avatar:** your normal Roblox avatar, still with the gear and harness.
- **Skin tone:** colours the head and hands. In Avatar mode it also colours the parts that were bare skin on your avatar.
- **Regiment:** colours the cloak: Survey Corps green, Garrison red, Military Police dark green-grey. Cadets have no cloak.
- **Cloak:** a cloak and hood hanging down the back, in the regiment colour.
- **Hair and hats:** **None** hides avatar hair and hats, for a clean look. Layered clothing is not affected.

Faces and hairstyles come from your avatar. The game can't add new ones without uploaded assets.

## How it works

1. When a player spawns, `AOT_CharacterService` checks the rig is R15, then builds the gear.
2. It waits up to 6 s for the avatar to finish loading, then applies the look.
3. The look comes from the player's saved settings (`Outfit`, `SkinTone`, `Regiment`, `Cloak` and `Hair`). The server reads them from the Player attributes `AOT_Setting_<key>`.
4. When the player changes an option in CUSTOMIZE, the attribute changes and the look is reapplied straight away, without respawning.
5. Accessories that load late are handled too.

The CUSTOMIZE page puts the camera in front of your character, which stands on the left of the screen, with the options on the right. RESET there only resets the character options.

## Test in Studio

1. Play. On the title screen, choose **CUSTOMIZE**.
2. Check that the camera shows your character from the front.
3. Step through each option and watch it change on the character.
4. Leave and rejoin, and check your choices are kept. This needs the [progression DataStore](progression-system.md) enabled: Game Settings → Security → Enable Studio Access to API Services.
5. In game, check that:
   - cables fire from the hip launchers
   - the blades disappear while reloading
