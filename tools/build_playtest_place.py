#!/usr/bin/env python3
"""Build a ready-to-play Roblox place file from the gameplay scripts in roblox/.

Output: build/AOT_Playtest.rbxlx. Open it in Roblox Studio (File > Open from
File) and press Play: every gameplay script is already in the right service,
the avatar type is R15, and the district builds itself at server start.

File naming follows the repository convention:
    *.server.lua -> Script, *.client.lua -> LocalScript, *.lua -> ModuleScript
Folder paths under roblox/ map to services (ReplicatedStorage/AOT_Shared, ...).

Run from the repository root:  python3 tools/build_playtest_place.py
"""

from __future__ import annotations

import itertools
import pathlib
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "roblox"
OUTPUT = ROOT / "build" / "AOT_Playtest.rbxlx"

# Gameplay scripts only. Audit/example scripts expect imported assets and
# would only add warnings to a playtest.
INCLUDE = [
    "ReplicatedStorage/AOT_Shared/AOT_ODMConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_ODMPhysics.lua",
    "ReplicatedStorage/AOT_Shared/AOT_CombatConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_CombatMath.lua",
    "ReplicatedStorage/AOT_Shared/AOT_TitanConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SupplyStations.lua",
    "ReplicatedStorage/AOT_Shared/AOT_MissionConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_Progression.lua",
    "ReplicatedStorage/AOT_Shared/AOT_VFXConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SoundConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_InputConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_InputMode.lua",
    "ReplicatedStorage/AOT_Shared/AOT_SettingsConfig.lua",
    "ReplicatedStorage/AOT_Shared/AOT_Settings.lua",
    "ServerScriptService/AOT_ODMMovementServer.server.lua",
    "ServerScriptService/AOT_CombatServer.server.lua",
    "ServerScriptService/AOT_TrainingDummyService.server.lua",
    "ServerScriptService/AOT_TitanBuilder.lua",
    "ServerScriptService/AOT_TitanController.lua",
    "ServerScriptService/AOT_TitanService.server.lua",
    "ServerScriptService/AOT_DistrictBuilder.lua",
    "ServerScriptService/AOT_DistrictSetup.server.lua",
    "ServerScriptService/AOT_Missions.lua",
    "ServerScriptService/AOT_MissionService.server.lua",
    "ServerScriptService/AOT_ProgressionService.server.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_ODMClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_CombatClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_MissionClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_ProgressionClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_VFXClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_SoundClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_GamepadClient.client.lua",
    "StarterPlayer/StarterPlayerScripts/AOT_MenuClient.client.lua",
]

# Container classes for path segments that are services or special folders.
CONTAINER_CLASSES = {
    "ReplicatedStorage": "ReplicatedStorage",
    "ServerScriptService": "ServerScriptService",
    "StarterPlayer": "StarterPlayer",
    "StarterPlayerScripts": "StarterPlayerScripts",
}

GAME_AVATAR_TYPE_R15 = "1"  # Enum.GameAvatarType.R15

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


def main() -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(build() + "\n", encoding="utf-8")
    ET.parse(OUTPUT)  # fail loudly if the result is not well-formed XML
    print(f"Wrote {OUTPUT.relative_to(ROOT)} with {len(INCLUDE)} scripts.")


if __name__ == "__main__":
    main()
