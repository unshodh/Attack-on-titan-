# Sky Run • R15 swing trial

In a fresh Roblox Studio Baseplate set the avatar to R15. Create a LocalScript named SkyRun under StarterPlayer > StarterCharacterScripts and paste the contents of [SkyRun.client.lua](SkyRun.client.lua). Press Play on desktop. Use a clear 210 by 550 stud area in the negative Z direction from spawn. The script creates its own local towers and gates. It exits in published experiences.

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

## R15 motion and camera

This LocalScript applies procedural poses over the default character animation. It needs no animation uploads. Turn into a swing to bank, reel to draw the arms in, then boost to lean forward. Release above the ground to coast for up to 0.55 seconds. A fast landing during that window should bend the knees. These poses are visible locally only.

Speed adds up to 5 degrees of field of view and a powered boost can add 3 more. Press V to toggle the lens effect. The camera stays level during turns. R resets the pose and lens while keeping the toggle setting.

In Studio, swap Q and E during one arc and look for smooth shoulder transitions. Turn both ways and check the torso leans inward. Verify idle and walking poses recover after landing. Toggle V while boosting and check the original field of view returns. Reset and respawn while airborne and check for lingering joint offsets.

The math test also covers turn direction, near-zero speed, lens limits and smoothing at 30, 60 and 144 simulated frames per second. It does not render the rig.

## Air maneuvers

Start the timer with a hook. Release both cables while airborne to use these moves.

| Input | Move | Gas | Cooldown |
| --- | --- | --- | --- |
| Hold T | Run along a tower for up to 1.1 seconds. Release while running to kick away and upward. | 14 per second | 0.45 s |
| X with WASD | Dodge in the movement direction. With no steering, dodge forward. | 18 | 0.65 s |
| C | Front flip with a short upward impulse. | 12 | 0.95 s |

For a wall run, swing into the outside lane beyond the right towers. Travel parallel to the long gold-striped wall within 4.5 studs at 22 studs/s or faster. Hold T until WALL RUN appears, then release T and catch a tower. Test both directions. A head-on approach should not trigger the run.

Try a sideways dodge after dropping a hook, then flip high above the ground. Check that reattaching cancels the rotation and that R restores gas, cooldowns and the pose. The HUD shows the active move. Grounded attempts and attempts while hooked should spend no maneuver gas.

The Lua harness checks maneuver math and simulates input, fuel, cooldowns and interruptions with mock objects. It cannot validate Studio collisions, visual alignment, or impulse feel.

## Moving target drill

After gate 3, aim for the gold bar at 35 studs above the ground, halfway to gate 4. It moves left and right. Approach from the spawn side. Click just before reaching the bar or press Z airborne to spin for 10 gas. Each attack spends one of six uses, including misses. B replaces the pair in 0.85 seconds. R resets the drill.

The bar flashes cyan on a hit. Check that staying close scores only once per attack, approaching from the far side shows WRONG SIDE, and a late or distant cut shows OUT OF REACH. Try the sixth cut and check that replacement restores the blades.

This local drill uses a swept reach estimate from the character root relative to the moving bar during 15–82% of each swing. Reach is 7 studs for a cut and 9 for a spin. The practice blades and target are visual guides. Actual blade contact, obstacles, enemy attacks and multiplayer damage validation are outside this drill. The tests simulate moving targets at 15, 30, 60 and 144 FPS.

## Visual checks

Press H to show or hide the control guide. The timer sits above the flight path. Gas, remaining blade uses and hit feedback sit at the lower left. Below 20% gas the bar turns amber. Look for the bright gold gate and the thinner roof markers. The building trim is decorative and ignores hook rays.

Use the approved block-style R15 avatar. Check the left cyan and right gold cables against the waist during a bank, flip and spin. They are visual beams. Both physical constraints remain centered. Release each hook separately and check for stray beams. Inspect blade alignment at the wrists and check the knees at full tuck. The avatar itself is supplied by Studio.

Resize the test window with help open. Verify the controls remain readable and separate from the gas meter. Automated checks cover panel bounds at seven sizes. They do not verify text rendering, 3D occlusion or performance on a device. The buildings, blades and dummy remain practice geometry.
