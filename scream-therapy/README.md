# Scream Therapy

Short, grounded VR episodes about common fears, for Meta Quest 3. Each one is its own small story. In most of them you stay in one spot, you can lean and look anywhere, and there is very little to do except be there. No monsters, nothing supernatural.

You start in a room full of windows, one for each fear. Look at one, squeeze the trigger, and lift it open. Something of what is behind it comes in.

- **Dead to the World** (claustrophobia, about five minutes, lying down). You wake up under a sheet, on something with wheels.
- **Out of Your Depth** (thalassophobia, about six minutes, sitting down). A rowing boat on a clear day.
- **The Bigger They Are...** (heights, about six minutes, standing up). A quick job for the radio people: one red bulb needs changing.
- **No Vacancy** (entomophobia, about four minutes, standing up and walking). The last room in a cheap motel. You need about two metres by two of clear floor.
- **Birds of a Feather...** (ornithophobia, about eight minutes, standing up). A farmer needs somebody to be a scarecrow for an afternoon.

## Install

1. Download `scream-therapy.apk` from the newest *Scream Therapy* entry on the [releases page](https://github.com/WarmFridge/WarmFridge.github.io/releases).
2. Turn on developer mode for your headset in the Meta Horizon phone app. This is a one-time step.
3. Connect the headset to a computer and drop the APK onto [SideQuest](https://sidequestvr.com/).
4. In the headset: Library, then *Unknown Sources*, then *Scream Therapy*.

You need the controllers to start an episode: squeeze both triggers. After that hand tracking and controllers both work. Pinch or close your hand to pick something up; with controllers, use the trigger or grip. Headphones help.

**To leave at any time**, hold both hands over your eyes for two seconds, or hold B or Y.

## How it is put together

A Godot 4.7 project. Open the folder in Godot, or let GitHub Actions build it (`.github/workflows/scream-therapy.yml`).

| Folder | What is in it |
| --- | --- |
| `core/` | You (head, eyelids, breath), your hands and how they stop against solid things, the people, the sound |
| `menu/` | The room with the windows |
| `episodes/` | One folder per episode. The script of an episode reads top to bottom |
| `art/`, `audio/` | Finished models, textures and sounds |
| `tools/` | Python that makes all of the above. `tools/real.py` fetches the recordings and cuts them |

To look at the menu or an episode without a headset:

    godot --path . --xr-mode off -- --again --open=1 --shots=/some/folder --at=1,3 --look=-20:-32
    godot --path . --xr-mode off -- --episode=0 --from=tag
    godot --path . --xr-mode off -- --episode=1 --from=wave --shots=/some/folder --at=5,12

The folders under `episodes/` keep their working names. Sections of `cold_storage` (episode 0): `ride`, `table`, `tag`, `slide`, `ajar`, `dark`. Of `slack_water` (episode 1): `line`, `deep`, `wave`, `under`, `drag`, `dark`, `eye`. Of `warning_light` (episode 2): `ride`, `top`, `down`, `snap`, `falls`. Of `no_vacancy` (episode 3): `wall`, `burst`, `bath`, `tap`, `pour`. Of `birds_of_a_feather` (episode 4): `job`, `alone`, `strike`, `hut`, `in`, `her`, `calm`, `eye`, `round`, `left`. After adding textures, run `python3 tools/set_imports.py` once Godot has seen them.

Checks that need no screen (add `--headless`): `--again --rub` keeps running your hands and head into the walls of the menu and says how far in they ever got, `--episode=2 --play --cover=170` covers your eyes at that second and says whether it ended in the menu, and `--episode=2 --play --spikes=3` prints every frame that took longer than 3 ms.

## Credits

Models and textures are made by the scripts in `tools/`. Nearly every sound is cut from real public domain recordings by the `tools/build_*_real.py` scripts. Run those last: the older `build_*_audio.py` scripts make synthetic versions under the same names, and still make the few that stay synthetic (electric hums, a heartbeat, ringing ears, a whale's clicks). Everyone who made one is listed in [CREDITS-SOUNDS.md](CREDITS-SOUNDS.md). Voices are synthetic. Everyone in *Birds of a Feather...* is made with [Kokoro](https://github.com/hexgrad/kokoro) (Apache 2.0) and acted with [Chatterbox](https://github.com/resemble-ai/chatterbox) (MIT), by `tools/speak.py`. The others are made with [Piper](https://github.com/OHF-Voice/piper1-gpl). Lettering: Old Standard, Reenie Beanie and Covered By Your Grace under the SIL Open Font License, and Special Elite under the Apache License 2.0 (`art/FONTS.md`).
