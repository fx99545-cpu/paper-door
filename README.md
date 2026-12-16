# 纸门：青溪祠堂

**Paper Door: Qingxi Shrine** is a short first-person Chinese folk-horror puzzle game made with Godot 4.8 and GDScript.

Explore three rooms in an old family shrine, find objects connected to the protagonist's mother, and use their clues to complete a multi-stage incense ritual.

## Features

- First-person mouse-look and keyboard movement.
- Contextual F interactions and an upper-left objective prompt.
- Six-slot inventory with item descriptions and selected-item use.
- Journal, save/continue, title and pause menus.
- Story gates, a name-and-knock sequence, and a three-step offering puzzle.
- Generated rain ambience, procedural interaction sounds, and flickering lamplight.
- No downloaded third-party art or audio is bundled.
- Windows single-file export preset example.

## Requirements

- Godot Engine **4.8 stable** (standard build; no .NET or external addons).
- Windows x64 for the included Windows launcher/export target.

## Run from source

1. Open Godot 4.8 Project Manager.
2. Import this folder by selecting `project.godot`.
3. Press F6/F5, or on Windows double-click `启动游戏.bat`.

The launcher path can be changed in `启动游戏.bat` if Godot is installed somewhere else.

## Controls

| Action | Control |
| --- | --- |
| Look | Mouse |
| Move | WASD / arrow keys |
| Walk slowly | Hold Shift |
| Inspect / use the targeted object | F |
| Inventory | Tab |
| Journal | N |
| Close a panel / pause | Esc |

## Save data

The game writes one local save file in Godot's per-user application data folder. It records room, view direction, clues, ritual progress, objective, inventory, held item, and sound setting. The save file is not included in the repository.

## Export a Windows build

1. In Godot, install the export templates that match Godot 4.8.
2. Copy `export_presets.example.cfg` to `export_presets.cfg`.
3. Select **Project → Export → Windows Desktop** and export to `build/PaperDoor.exe`.

The example preset embeds game resources into the executable. Local export presets and compiled builds are ignored by Git so machine-specific paths and generated files do not enter the source history.

## Project structure

```text
paper-door-godot/
├── Main.tscn                 # Entry scene
├── main.gd                   # Menus, room flow, inventory, clues, save state
├── player.gd                 # First-person movement, mouse look, ray interaction
├── project.godot             # Godot settings and input actions
├── DESIGN.md                 # Game and interface design notes
├── ASSET_LICENSES.md         # Asset provenance and attribution
├── CONTRIBUTING.md           # Contribution guidance
└── export_presets.example.cfg
```

## Licenses

The game's source code is under the MIT License. Asset provenance is documented in [ASSET_LICENSES.md](ASSET_LICENSES.md). Do not redistribute user-provided character art unless its owner has authorized public distribution.

## 中文说明

这是一个使用 Godot 4.8 和 GDScript 制作的第一人称中式恐怖解谜短篇。玩家在祠堂前厅、旧厢房和正殿中调查线索，收集铜钥匙、红线与家书；确认姓名、向门神叩门三次，再依长幼完成三步供奉。游戏带有目标提示、手记、存档、环境雨声、程序化交互音效和灯光摇曳。操作为 WASD 移动、鼠标转向、F 调查、Tab 物品栏、N 手记、Esc 暂停。
