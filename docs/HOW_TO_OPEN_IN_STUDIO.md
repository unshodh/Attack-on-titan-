# How to open the game in Roblox Studio

## Where the game is

The game is **not in any experience yet**. It isn't on Roblox. It's a file on your computer called **`AOT_Playtest.rbxlx`**, so you won't find it in Studio's list of experiences or recent places.

## Quickest: the import folder

Download **`AOT_Studio_Import.zip`** (log in to GitHub first) and unzip it:
https://github.com/unshodh/Attack-on-titan-/raw/claude/kind-cannon-wrgtjf/build/AOT_Studio_Import.zip

Inside are the place file plus three drop-in files, and a `README.txt`:

- **Easiest:** open `AOT_Playtest.rbxlx` with File → Open from File.
- **Or add the game to a place you already have open.** In Explorer, right-click each service, choose **Insert from File…**, and pick:

| Right-click | Insert this file | It adds |
| --- | --- | --- |
| ReplicatedStorage | `1_ReplicatedStorage.rbxmx` | AOT_Shared (13 modules) |
| ServerScriptService | `2_ServerScriptService.rbxmx` | AOT_Server (12 scripts) |
| StarterPlayer → StarterPlayerScripts | `3_StarterPlayerScripts.rbxmx` | AOT_Client (8 scripts) |

Don't drag the files into the 3D view: that puts them in Workspace, where they don't run. After inserting them, set the avatar type to **R15** (Home → Game Settings → Avatar), set **Lighting → Technology** to **Future**, untick **Workspace → StreamingEnabled** (hooks need the whole map loaded), and delete the Baseplate. Then go to step 3 below.

## 1. Get the file

Pick one:

- **Download it.** Log in to GitHub, then open this link. The file goes to your **Downloads** folder.
  https://github.com/unshodh/Attack-on-titan-/raw/claude/kind-cannon-wrgtjf/build/AOT_Playtest.rbxlx
- **From the project folder.** If you copied the whole project, the file is in the **`build`** folder inside it.

## 2. Open it in Studio

1. Open Roblox Studio.
2. Click **File → Open from File…**. On the start screen this may be a button called **Open from File**.
3. Find **`AOT_Playtest.rbxlx`** in Downloads or in the `build` folder, and click **Open**.
4. Check that the tab at the top of Studio says **AOT_Playtest**.

## 3. Don't worry: the world starts empty

Before you press Play, **the world looks empty**: just sky, with no ground. This is on purpose. The district (Wall, houses, streets, supply wagons) is built by code when the game starts.

## 4. Check the scripts are there

In the **Explorer** panel (View → Explorer), you should see:

| Where | What | How many |
| --- | --- | --- |
| ReplicatedStorage → **AOT_Shared** | Modules like AOT_ODMConfig, AOT_Settings | 13 |
| **ServerScriptService** (or its AOT_Server folder) | Scripts like AOT_DistrictSetup, AOT_TitanService | 12 |
| StarterPlayer → **StarterPlayerScripts** (or its AOT_Client folder) | Scripts like AOT_ODMClient, AOT_MenuClient | 8 |

If they're missing, you opened a different place. Go back to step 2.

## 5. Play

1. Click **View → Output**, so you can see errors.
2. Press **Play** (or **F5**).
3. You should see:
   - a **title screen** with the camera slowly circling the district;
   - after clicking **PLAY**, you standing on top of the Wall, with the district below.
4. Follow the checklist in [PLAYTEST.md](PLAYTEST.md).

## 6. What to send back to Claude

- Any **red text** from Output, copied exactly, including the script name and line number. If there's a lot, the first few lines matter most.
- What you saw: did the title screen appear? Did the district appear after Play?
- Anything that felt wrong, in a few words. For example: "titans float" or "swinging is too slow".

## Later: making it a real Roblox experience

After the playtest, use **File → Publish to Roblox** to turn it into an experience. Publishing also turns on saving for ranks, XP and settings. In the unpublished file they only last for one session.
