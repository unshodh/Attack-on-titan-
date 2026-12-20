# Sky Run • R15 swing trial

In a fresh Roblox Studio Baseplate set the avatar to R15. Create a LocalScript named SkyRun under StarterPlayer > StarterCharacterScripts and paste the contents of [SkyRun.client.lua](SkyRun.client.lua). Press Play on desktop. Use a clear 160 by 550 stud area in the negative Z direction from spawn. The script creates its own local towers and gates. It exits in published experiences.

Aim high on the first tower with the mouse. Hold Q or E to attach, then hold F to lift off. Steer across the gold frame with WASD and tap Left Shift while hooked to boost. Release F to stop shortening the cable. Release the hook key to coast. Hold the other hook before release for a two-cable turn. Land with both hooks released to recover gas. R resets the run.

## Studio checks

1. Time starts on the first valid hook. Aim through a tower or beyond 225 studs and confirm no new cable appears.
2. Cross the gold frame toward the far end. A correct pass turns it cyan. A reverse pass or a miss should leave the next gate unchanged.
3. Try both hooks across the street. Reel, release one, then let go of both at the bottom of the arc. Check speed continuity and watch for jitter.
4. Drain the gas, land, restart and respawn. Check for leftover towers, duplicate UI or stuck force.
5. Finish all five gates. Confirm the timer stays fixed until restart.

Tune RANGE, REEL, BOOST and SPEED near the top of the script. SPEED fades assisted thrust. Gravity and cable forces can still take the player above it.

Run `python3 tests/sky_run_math.py` from the repository root on Linux with liblua5.4.so.0 installed. This checks syntax and isolated math with mock points. Studio physics, camera behavior and input need a separate playtest.

This trial uses local timing and temporary geometry. Keep scores out of shared leaderboards. Production integration needs server validation, real gear attachments, R15 motion tracks, combat and device-specific controls.
