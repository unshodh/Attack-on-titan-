# ODM Gear Delivery Report

Claude: complete this report only after inspecting the actual Blender scene, exported files, renders, and Roblox Studio test results. Replace every bracketed prompt. Do not mark an item complete without evidence.

## Build identity

- Build/version: [version or commit]
- Blender version: [version]
- Source scene: [repository-relative path to .blend]
- Build commit: [commit SHA]
- Roblox Studio place/test file: [repository-relative path, if committed]

## Actual deliverables

| Deliverable | Repository path | Verified |
|---|---|---|
| Editable Blender source | [path] | [yes/no] |
| Front render | [path] | [yes/no] |
| Back render | [path] | [yes/no] |
| Left render | [path] | [yes/no] |
| Right render | [path] | [yes/no] |
| Three-quarter render | [path] | [yes/no] |
| R15 full-body fit render | [path] | [yes/no] |
| Close-up detail renders | [paths] | [yes/no] |
| Roblox-ready exports | [paths] | [yes/no] |
| Updated asset manifest | [path] | [yes/no] |

## Anime reference comparison

List each reference image path/source and the view or component it supports.

| Reference | Compared component/view | Match assessment | Remaining difference |
|---|---|---|---|
| [reference] | [view/component] | [assessment] | [difference] |

Describe silhouette accuracy before discussing small details:

[Write assessment]

## R15 fit and movement test

- Reference avatar: [genuine standard R15 source]
- Belt / LowerTorso fit: [pass/fail + evidence]
- Hip mechanisms / joint clearance: [pass/fail + evidence]
- Back equipment / UpperTorso clearance: [pass/fail + evidence]
- Hand grips / hand alignment: [pass/fail + evidence]
- Idle: [pass/fail]
- Walk: [pass/fail]
- Run: [pass/fail]
- Jump: [pass/fail]
- Crouch: [pass/fail]
- Torso and limb range of motion: [pass/fail]
- Clipping or collisions found: [details or none observed]

## Roblox Studio and multiplayer validation

- Import settings and scale: [details]
- Accessory/attachment structure: [result]
- Collision, mass, and anchoring: [result]
- Equip/unequip: [result]
- Two-client test: [result]
- Issues found and fixes: [details]

## Known limitations

[Be explicit about anything incomplete, approximate, untested, or blocked.]

## Final status

Choose exactly one:

- **Prototype** — geometry exists, but one or more production gates remain.
- **Ready for user review** — source, renders, exports, and test evidence are committed; user acceptance is pending.
- **Accepted** — user has reviewed and approved the evidence.

Do not choose Accepted on the user's behalf. Do not describe the asset as anime-accurate or R15-ready unless the relevant comparisons and tests are documented above.
