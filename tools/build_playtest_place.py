#!/usr/bin/env python3
"""Build a ready-to-play Roblox place file from the gameplay scripts in roblox/.

Outputs:
  build/AOT_Playtest.rbxlx   Open it in Roblox Studio (File > Open from File)
      and press Play: every gameplay script is already in the right service,
      the avatar type is R15, and the district builds itself at server start.
  build/AOT_Studio_Import/   Three model files to add the game to any place
      (right-click a service in Explorer > Insert from File), plus a README.
  build/AOT_Studio_Import.zip  The same folder, zipped, plus the place file.

File naming follows the repository convention:
    *.server.lua -> Script, *.client.lua -> LocalScript, *.lua -> ModuleScript
Folder paths under roblox/ map to services (ReplicatedStorage/AOT_Shared, ...).

Run from the repository root:  python3 tools/build_playtest_place.py
"""

from __future__ import annotations

import itertools
import pathlib
import zipfile
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "roblox"
OUTPUT = ROOT / "build" / "AOT_Playtest.rbxlx"
IMPORT_DIR = ROOT / "build" / "AOT_Studio_Import"
IMPORT_ZIP = ROOT / "build" / "AOT_Studio_Import.zip"

# Model files for "Insert from File": (file name, source folder under roblox/,
# root item name, root class). Server and client scripts are wrapped in a
# Folder; they only require siblings (script.Parent) or ReplicatedStorage, so
# the wrapper doesn't change anything. AOT_Shared must keep its exact name.
MODELS = [
    ("1_ReplicatedStorage.rbxmx", "ReplicatedStorage/AOT_Shared", "AOT_Shared"),
    ("2_ServerScriptService.rbxmx", "ServerScriptService", "AOT_Server"),
    ("3_StarterPlayerScripts.rbxmx", "StarterPlayer/StarterPlayerScripts", "AOT_Client"),
]

IMPORT_README = """AOT GAME - DROP INTO ROBLOX STUDIO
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
"""

# Gameplay scripts only. Audit/example scripts expect imported assets and
# would only add warnings to a playtest.
INCLUDE = [
    "ReplicatedStorage/AOT_Shared/AOT_ODMConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_HookHeadLayout.lua",
    "ReplicatedStorage/AOT_Shared/AOT_ODMPhysics.lua",
    "ReplicatedStorage/AOT_Shared/AOT_CombatConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_CombatMath.lua",
    "ReplicatedStorage/AOT_Shared/AOT_TitanConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SupplyStations.lua",
    "ReplicatedStorage/AOT_Shared/AOT_Progression.lua",
    "ReplicatedStorage/AOT_Shared/AOT_VFXConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SoundConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_InputConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_InputMode.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SettingsConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_Settings.lua",
    "ServerScriptService/AOT_ODMMovementServer.server.lua",
    "ServerScriptService/AOT_ODMGearV2Layout.lua",
    "ServerScriptService/AOT_BlockGearLayout.lua",
    "ServerScriptService/AOT_ODMGearMeshLayout.lua",
    "ServerScriptService/AOT_CharacterBuilder.lua",
    "ServerScriptService/AOT_CharacterService.server.lua",
    "ServerScriptService/AOT_CombatServer.server.lua",
    "ServerScriptService/AOT_TrainingDummyService.server.lua",
    "ServerScriptService/AOT_TitanBuilder.lua",
    "ServerScriptService/AOT_TitanController.lua",
    "ServerScriptService/AOT_TitanService.server.lua",
    "ServerScriptService/AOT_DistrictBuilder.lua",
    "ServerScriptService/AOT_DistrictSetup.server.lua",
    "ServerScriptService/AOT_ProgressionService.server.lua",
    "ServerScriptService/AOT_DiagnosticsServer.server.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_ODMClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_HookVisualsClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_CombatClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_ProgressionClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_VFXClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_SoundClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_GamepadClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_MenuClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_DiagnosticsClient.client.lua",
]

# Container classes for path segments that are services or special folders.
CONTAINER_CLASSES = {
    "ReplicatedStorage": "ReplicatedStorage",
    "ServerScriptService": "ServerScriptService",
    "StarterPlayer": "StarterPlayer",
    "StarterPlayerScripts": "StarterPlayerScripts",
}

GAME_AVATAR_TYPE_R15 = "1"  # Enum.GameAvatarType.R15
LIGHTING_TECHNOLOGY_FUTURE = "4"  # Enum.Technology.Future

_referents = (f"RBX{n:08X}" for n in itertools.count(1))


def script_class_and_name(path: pathlib.Path) -> tuple[str, str]:
    name = path.name
    if name.endswith(".server.lua"):
        return "Script", name[: -len(".server.lua")]
    if name.endswith(".client.lua"):
        return "LocalScript", name[: -len(".client.lua")]
    return "ModuleScript", name[: -len(".lua")]


def new_item(parent: ET.Element, class_name: str, name: str) -> tuple[ET.Element, ET.Element]:
    item = ET.SubElement(parent, "Item", {"class": class_name, "referent": next(_referents)})
    properties = ET.SubElement(item, "Properties")
    ET.SubElement(properties, "string", {"name": "Name"}).text = name
    return item, properties


def build() -> str:
    root = ET.Element(
        "roblox",
        {
            "xmlns:xmime": "http://www.w3.org/2005/05/xmlmime",
            "xmlns:xsi": "http://www.w3.org/2001/XMLSchema-instance",
            "xsi:noNamespaceSchemaLocation": "http://www.roblox.com/roblox.xsd",
            "version": "4",
        },
    )
    containers: dict[str, tuple[ET.Element, ET.Element]] = {}

    def container(path_parts: tuple[str, ...]) -> ET.Element:
        key = "/".join(path_parts)
        if key not in containers:
            parent = root if len(path_parts) == 1 else container(path_parts[:-1])
            name = path_parts[-1]
            containers[key] = new_item(parent, CONTAINER_CLASSES.get(name, "Folder"), name)
            if name == "StarterPlayer":
                ET.SubElement(containers[key][1], "token", {"name": "GameSettingsAvatar"}).text = GAME_AVATAR_TYPE_R15
        return containers[key][0]

    # Services exist in a fixed order so the file diffs cleanly.
    for service in ("ReplicatedStorage", "ServerScriptService", "StarterPlayer"):
        container((service,))

    # Workspace: streaming off. With streaming on, a part the server hooked
    # may not exist on the client yet, so the client can't pull toward it.
    _, workspace = new_item(root, "Workspace", "Workspace")
    ET.SubElement(workspace, "bool", {"name": "StreamingEnabled"}).text = "false"

    # Lighting: Future technology (real-time shadows and lights). Scripts can't
    # set Technology, so it lives in the place file; the district builder sets
    # the rest of the lighting at server start.
    _, lighting = new_item(root, "Lighting", "Lighting")
    ET.SubElement(lighting, "token", {"name": "Technology"}).text = LIGHTING_TECHNOLOGY_FUTURE
    ET.SubElement(lighting, "bool", {"name": "GlobalShadows"}).text = "true"

    for relative in INCLUDE:
        path = SOURCE / relative
        if not path.is_file():
            raise SystemExit(f"Missing script: roblox/{relative}")
        class_name, name = script_class_and_name(path)
        parent = container(tuple(pathlib.PurePosixPath(relative).parts[:-1]))
        _, properties = new_item(parent, class_name, name)
        source = ET.SubElement(properties, "ProtectedString", {"name": "Source"})
        source.text = path.read_text(encoding="utf-8")

    ET.indent(root, space="\t")
    return ET.tostring(root, encoding="unicode", xml_declaration=False)


def build_model(source_folder: str, root_name: str) -> tuple[str, int]:
    """One .rbxmx with a single Folder holding the INCLUDE scripts of a folder."""
    root = ET.Element(
        "roblox",
        {
            "xmlns:xmime": "http://www.w3.org/2005/05/xmlmime",
            "xmlns:xsi": "http://www.w3.org/2001/XMLSchema-instance",
            "xsi:noNamespaceSchemaLocation": "http://www.roblox.com/roblox.xsd",
            "version": "4",
        },
    )
    folder, _ = new_item(root, "Folder", root_name)
    count = 0
    for relative in INCLUDE:
        parts = pathlib.PurePosixPath(relative)
        if str(parts.parent) != source_folder:
            continue
        path = SOURCE / relative
        class_name, name = script_class_and_name(path)
        _, properties = new_item(folder, class_name, name)
        ET.SubElement(properties, "ProtectedString", {"name": "Source"}).text = path.read_text(encoding="utf-8")
        count += 1
    ET.indent(root, space="\t")
    return ET.tostring(root, encoding="unicode", xml_declaration=False), count


def main() -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(build() + "\n", encoding="utf-8")
    ET.parse(OUTPUT)  # fail loudly if the result is not well-formed XML
    print(f"Wrote {OUTPUT.relative_to(ROOT)} with {len(INCLUDE)} scripts.")

    IMPORT_DIR.mkdir(parents=True, exist_ok=True)
    total = 0
    written = []
    for file_name, source_folder, root_name in MODELS:
        text, count = build_model(source_folder, root_name)
        target = IMPORT_DIR / file_name
        target.write_text(text + "\n", encoding="utf-8")
        ET.parse(target)
        total += count
        written.append(target)
        print(f"Wrote {target.relative_to(ROOT)} with {count} scripts.")
    if total != len(INCLUDE):
        raise SystemExit(f"Model files hold {total} scripts, expected {len(INCLUDE)}.")
    readme = IMPORT_DIR / "README.txt"
    readme.write_text(IMPORT_README, encoding="utf-8")

    with zipfile.ZipFile(IMPORT_ZIP, "w", zipfile.ZIP_DEFLATED) as archive:
        for path in [*written, readme, OUTPUT]:
            info = zipfile.ZipInfo(f"AOT_Studio_Import/{path.name}", date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, path.read_bytes())
    print(f"Wrote {IMPORT_ZIP.relative_to(ROOT)}.")


if __name__ == "__main__":
    main()
