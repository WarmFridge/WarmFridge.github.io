# Scream Therapy

Short, grounded VR episodes about common fears, for Meta Quest 3. Each one is its own small story. In most of them you stay in one spot, you can lean and look anywhere, and there is very little to do except be there. No ghosts and no magic. Two of them end on something bigger than it ought to be.

After the studio's picture you start in a room full of windows, one for each fear. They stay latched until you have picked up the pen, read the form and signed it. After that, look at a window, squeeze the trigger, and lift it open. Something of what is behind it comes in.

- **Dead to the World** (claustrophobia, about five minutes, lying down). You wake up under a sheet, on something with wheels.
- **Out of Your Depth** (thalassophobia, about seven minutes, sitting down). A rowing boat on a clear day.
- **The Bigger They Are...** (heights, about seven minutes, standing up). A quick job for the radio people: two red bulbs need changing.
- **No Vacancy** (entomophobia, about four minutes, standing up and walking). The last room in a cheap motel. You need about two metres by two of clear floor.
- **Birds of a Feather...** (ornithophobia, about nine minutes, standing up). A farmer needs somebody to be a scarecrow for an afternoon.
- **The Eye of the Needle** (trypanophobia, about nine minutes, sitting down). The last appointment of the day. Just the one injection. Needles and blood, close up.
- **Hole in One** (trypophobia, about six minutes, sitting down). The room next door. Something is the matter with the back of your hand. Holes, skin and blood, under a magnifier.
- **Snuffed Out** (nyctophobia, about six minutes, sitting up in bed). The power is out. Light a candle, dear, and stay in bed.
- **It Never Rains...** (astraphobia, about seven minutes, sitting down). Cartoons on a sunny afternoon. Then the power goes.
- **Don't Let It Rattle You** (ophidiophobia, about eight minutes, sitting on the floor or on a bed, legs out). A tent, a sleeping bag, and a friend outside by the fire.

## Install

1. Download `scream-therapy.apk` from the newest *Scream Therapy* entry on the [releases page](https://github.com/WarmFridge/WarmFridge.github.io/releases).
2. Turn on developer mode for your headset in the Meta Horizon phone app. This is a one-time step.
3. Connect the headset to a computer and drop the APK onto [SideQuest](https://sidequestvr.com/).
4. In the headset: Library, then *Unknown Sources*, then *Scream Therapy*.

You need the controllers to start an episode: squeeze both triggers. Use the trigger or grip to pick something up, and keep holding it. Headphones help.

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

The folders under `episodes/` keep their working names. Sections of `dont_let_it_rattle_you` (episode 9): `wake`, `zip`, `out`, `den` (and `neck`, `hang`, `white` to start at one snake in it), `leave`, `root`, `coil`, `gulp`. Of `it_never_rains` (episode 8): `power`, `cellar`, `hail`, `flood`, `still`, `twister`, `eye`, `end`. Of `meet_your_match` (episode 7): `call`, `down`, `door`, `hook`, `under`, `again`, `dark`, `face`. Of `hole_in_one` (episode 6): `glass`, `line`, `bell`, `alone`, `thread`, `light`, `cover`, `call`, `end`. Of `cold_storage` (episode 0): `ride`, `table`, `tag`, `slide`, `ajar`, `dark`. Of `slack_water` (episode 1): `line`, `deep`, `wave`, `climb`, `under`, `drag`, `dark`, `eye`, `gut`. Of `warning_light` (episode 2): `bottom`, `ride`, `top`, `bars`, `climb`, `tip`, `snap`, `falls`. Of `no_vacancy` (episode 3): `ear`, `wall`, `burst`, `bath`, `tap`, `pour`, `drain`, `climb`, `leap`. Of `birds_of_a_feather` (episode 4): `job`, `alone`, `strike`, `hut`, `in`, `her`, `calm`, `eye`, `round`, `left`. Of `eye_of_the_needle` (episode 5): `lights`, `draw`, `snap`, `burst`, `lens`, `rest`, `clip`, `needle`, `which`, `better`. After adding textures, run `python3 tools/set_imports.py` once Godot has seen them, and `python3 tools/build_needs.py /path/to/godot` so that the new files are fetched ahead.

Checks that need no screen (add `--headless`): `--again --rub` keeps running your hands and head into the walls of the menu and says how far in they ever got, `--episode=2 --play --cover=170` covers your eyes at that second and says whether it ended in the menu, and `--episode=2 --play --spikes=3` prints every frame that took longer than 3 ms.

## Selling it

Two windows are open from the start (Claustrophobia and Acrophobia). The others are boarded up. Try one and a sign with two tickets comes down: one for the pack that window is in, one for everything. Tear one off and the boards fall. What is in which pack, and at what price, stands at the top of `core/shop.gd`.

Right now this runs as a trial: **nothing is charged**, and the sign says so. A torn ticket is remembered on the headset until the app is uninstalled. To sell it on the Meta Horizon Store:

1. Make a developer account and an app at developers.meta.com/horizon. Put its App ID into the project setting `shop/meta_app_id` in `project.godot`. With an App ID there, the trial is over.
2. Add the [Godot Meta Toolkit](https://github.com/godot-sdk-integrations/godot-meta-toolkit) add-on (it holds Meta's Platform SDK) and tick the internet permission in `export_presets.cfg`.
3. In the dashboard, add five durable add-ons with exactly these SKUs: `scream_pack_deep_water_storms`, `scream_pack_bugs_snakes`, `scream_pack_needles_holes`, `scream_pack_birds_dark`, `scream_everything`. The prices on the tickets then come from the store, in the player's own currency.
4. Fill in the Data Use Checkup for user ID and in-app purchases, and upload the build to a release channel. Purchases only work in a build that was installed from a channel, with test users.
5. Sign every build with the same key: put it into the repository secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD`. Then new versions also install over old ones.

The road through the real store has not been tried yet, because it needs an App ID. When testing, `--owned=` nails everything shut that is not free, `--owned=all` opens everything, and `--owned=scream_pack_bugs_snakes` opens one pack.

## Credits

Models and textures are made by the scripts in `tools/`. Nearly every sound is cut from real public domain recordings by the `tools/build_*_real.py` scripts. Run those last: the older `build_*_audio.py` scripts make synthetic versions under the same names, and still make the few that stay synthetic (electric hums, a heartbeat, ringing ears, a whale's clicks). Everyone who made one is listed in [CREDITS-SOUNDS.md](CREDITS-SOUNDS.md). Voices are synthetic. Everyone in *Birds of a Feather...* is made with [Kokoro](https://github.com/hexgrad/kokoro) (Apache 2.0) and acted with [Chatterbox](https://github.com/resemble-ai/chatterbox) (MIT), by `tools/speak.py`. The others are made with [Piper](https://github.com/OHF-Voice/piper1-gpl). Lettering: Old Standard, Reenie Beanie and Covered By Your Grace under the SIL Open Font License, and Special Elite under the Apache License 2.0 (`art/FONTS.md`).
