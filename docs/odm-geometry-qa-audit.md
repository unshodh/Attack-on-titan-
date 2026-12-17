# ODM Geometry QA Audit

Run `blender/odm/odm_gear_geometry_qa.py` after generating the ODM detail prototype.

The script checks required collections and representative component objects, empty meshes, material assignments, polygon presence, and unapplied object scales. It writes a report to Blender's Text Editor as `AOT_ODM_Geometry_QA.txt`.

A clean report is only a structural check. It does not certify:
- anime-reference accuracy,
- fit to a genuine standard R15 avatar,
- movement clearance or deformation,
- successful Roblox Studio import,
- grappling or combat functionality.

Record the report alongside the actual Blender renders and Studio test evidence. Fix all errors and review warnings before export.
