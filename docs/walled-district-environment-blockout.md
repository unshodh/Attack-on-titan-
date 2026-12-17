# Walled District Environment Blockout

## Run
Run `blender/maps/walled_district_blockout.py` in Blender.

## Generated layout
- Rectangular fortified district perimeter.
- Four corner towers and north/south gate structures.
- Cross-shaped main roads and central plaza.
- Four neighborhood quadrants with repeated modular building shells and roof blocks.
- Wall-walk strips.

## Status
**Static environment blockout.** No interiors, detailed windows/doors, collision optimization, destructible building logic, navigation, streaming, or gameplay are included.

## Roblox production requirements
- Break large meshes into modular assets sized for Roblox.
- Use anchored geometry for static structures and sensible collision fidelity.
- Enable StreamingEnabled and test district streaming from street level and rooftops.
- Keep destruction as a later server-authoritative system with bounded debris and replication.
- Optimize repeated buildings with reusable models/meshes and LOD strategy.
- Test wall traversal, gate clearance, player scale, and multiplayer performance.

All measurements are Blender blockout units and must be calibrated to the chosen Roblox stud scale.
