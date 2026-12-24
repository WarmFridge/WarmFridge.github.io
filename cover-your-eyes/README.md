# Cover Your Eyes

Short, grounded VR episodes about common fears, for Meta Quest 3. Each one is its own small story. You stay in one spot, you can lean and look anywhere, and there is very little to do except be there. No monsters, no jump scares.

**Episode one: Cold Storage** (claustrophobia, about five minutes). You wake up under a sheet, on something with wheels.

## Install

1. Download `cover-your-eyes.apk` from the newest *Cover Your Eyes* entry on the [releases page](https://github.com/WarmFridge/WarmFridge.github.io/releases).
2. Turn on developer mode for your headset in the Meta Horizon phone app. This is a one-time step.
3. Connect the headset to a computer and drop the APK onto [SideQuest](https://sidequestvr.com/).
4. In the headset: Library, then *Unknown Sources*, then *Cover Your Eyes*.

Hand tracking and controllers both work. Lie down if you can. Headphones help.

**To leave at any time**, hold both hands over your eyes for two seconds, or hold B or Y.

## How it is put together

A Godot 4.7 project. Open the folder in Godot, or let GitHub Actions build it (`.github/workflows/cover-your-eyes.yml`).

| Folder | What is in it |
| --- | --- |
| `core/` | You (head, eyelids, breath), your hands and how they stop against solid things, the people, the sound |
| `episodes/` | One folder per episode. The script of an episode reads top to bottom |
| `art/`, `audio/` | Finished models, textures and sounds |
| `tools/` | Python that makes all of the above from scratch |

To look at an episode without a headset:

    godot --path . --xr-mode off -- --from=tag
    godot --path . --xr-mode off -- --from=tag --shots=/some/folder --at=5,12

Sections of Cold Storage: `ride`, `table`, `tag`, `slide`, `ajar`, `dark`. After adding textures, run `python3 tools/set_imports.py` once Godot has seen them.

## Credits

Models, textures and sound effects are made by the scripts in `tools/`. Voices are synthetic, made with [Piper](https://github.com/OHF-Voice/piper1-gpl). Handwriting: Reenie Beanie and Covered By Your Grace, under the SIL Open Font License (`art/FONTS.md`).
