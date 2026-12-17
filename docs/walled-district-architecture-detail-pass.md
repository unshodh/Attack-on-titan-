# Walled District Architecture Detail Pass

## Run order
1. `walled_district_blockout.py`
2. `walled_district_architecture_detail_pass.py`

## Added guide details
- Repeating battlements and walkway support blocks.
- Building door, window, frame, cornice, and roof-ridge guides.
- North/south gatehouse piers, lintels, and iron rivets.
- Basic street-lamp props.

## Alignment warning
The script uses approximate coordinates for a centered rectangular district. It does not inspect or conform to the existing blockout dimensions. Move/scale the guide collection to match the actual wall, gate, road, and building locations before export.

## Still not implemented
- Interior rooms, stairs, collision optimization, or navigation.
- Destructible buildings or wall-breach gameplay.
- StreamingEnabled partitioning or multiplayer performance testing.
- Final materials, UVs, LODs, or Roblox Studio models.

## Production path
Convert repeated facade and battlement details into reusable modules. Keep collision meshes simple, separate decorative geometry from collision, and author damage states as discrete modular variants for later server-authoritative destruction.
