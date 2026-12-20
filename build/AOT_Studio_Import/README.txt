AOT GAME - DROP INTO ROBLOX STUDIO
==================================

EASIEST: open AOT_Playtest.rbxlx (File > Open from File) and press Play.
It already has everything in the right place.

TO ADD THE GAME TO A PLACE YOU ALREADY HAVE OPEN:
In the Explorer panel (View > Explorer), right-click each service below,
choose "Insert from File...", and pick the matching file:

  1. ReplicatedStorage     <-  1_ReplicatedStorage.rbxmx     (adds AOT_Shared)
  2. ServerScriptService   <-  2_ServerScriptService.rbxmx   (adds AOT_Server)
  3. StarterPlayer > StarterPlayerScripts
                           <-  3_StarterPlayerScripts.rbxmx  (adds AOT_Client)

Do NOT drag the files into the 3D view: that puts them in Workspace, where
they don't run. If that happens, drag them in Explorer to the services above.

Then:
  * Home > Game Settings > Avatar: make sure the avatar type is R15.
  * Explorer > Lighting > Properties: set Technology to Future (best shadows
    and lighting; scripts can't set it).
  * Explorer > Workspace > Properties: untick StreamingEnabled (hooks need
    the whole map loaded on every player).
  * Delete the Baseplate if there is one (the game builds its own district).
  * View > Output, then press Play (F5).

The world looks empty until you press Play. That's normal: the district is
built by the game when it starts.
