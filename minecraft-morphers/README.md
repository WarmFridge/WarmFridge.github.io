# Morphers: an animal-morphing add-on for Minecraft Bedrock

A Minecraft Bedrock add-on (works on Pocket Edition, Windows, Xbox, Switch and PlayStation) inspired by the Animorphs books. Touch an animal to copy its DNA, then become it. You don't just get its looks. You get its body, its senses, its strengths and weaknesses, and its instincts, which will try to take over.

All names, text and mechanics are original. Animal bodies use Minecraft's own models.

## Install on your phone

1. Download **[Morphers.mcaddon](dist/Morphers.mcaddon)** on the phone or tablet that has Minecraft.
2. Open the downloaded file. Minecraft starts and imports both packs (you'll see "Import started" then "Successfully imported").
   * If tapping it does nothing, use your Files app, long-press the file and choose **Open with > Minecraft**.
3. Create a world (or edit an existing one). Under **Behavior Packs**, activate **Morphers BP**. The resource pack is added automatically.
4. Play. New players get a free Morph Cube on their first join. It can also be crafted.

Needs Minecraft Bedrock 1.21.80 or newer. No experimental toggles are required.

**Crafting the Morph Cube** (crafting table):

```
Lapis   Gold    Lapis
Gold    Diamond Gold
Lapis   Gold    Lapis
```

## How to play

| Do this | What happens |
|---|---|
| Hold the cube, look at an animal up close and **use** it (long-press on touch) | The animal falls into a trance. Stay close for 3 seconds to copy its DNA. |
| **Use** the cube while looking at nothing | Opens the Morph Cube menu: your morphs, a field guide, a how-to and settings. |
| Tap a creature in the menu, then **MORPH** | You change over about 3 seconds, with a description of every gross step. |

Things to know:

* **Your gear stays behind.** Armor and your hotbar fall in a pile where you morph. Demorph within 10 blocks of it to get dressed automatically, or walk back and tap the pile. The pile can't be destroyed and keeps your stuff safe even if you die.
* **No hands.** As an animal you can't open doors, use chests, place or break blocks (the silverfish can chew through stone).
* **Your hotbar becomes abilities.** Each animal has its own. Slot 8 is **Focus** (calms the animal) and slot 9 is **Demorph**.
* **The time limit.** By default you have 10 minutes. Stay longer and you are trapped as that animal for good. Only death turns you back. You'll get warnings, a heartbeat and a countdown. You can change the limit or the rule in Settings.
* **Morphing heals.** Your body is rebuilt from DNA. Wounds and poison don't follow you into or out of a morph. Changing costs hunger, and you take extra damage while half-changed.

### Moving as an animal

* **Land animals:** hold **Sneak**, then let go to pounce (wolf, cat, spider) or leap (rabbit, goat).
* **Flyers (parrot, bat, bee, phantom):** jump, then tap **Jump** in the air to flap. You glide where you look. Hold **Sneak** to dive. Flapping uses stamina. The bee hovers by holding Jump.
* **Spider:** face a wall and hold **Jump** (or walk forward) to climb. Hold Sneak to cling.
* **Dolphin and axolotl:** fast in water, slow and drying out on land.

The camera switches to third person so you can see your animal body. You can turn that off in Settings.

### Instincts

Every animal has a meter that rises with its urges: the wolf's hunt, the rabbit's fear, the bear's rage, the bee's hunger for flowers, the parrot's need to dance near a jukebox, the bat's panic in daylight. When it fills, the animal takes control for a few seconds and drags you along.

* **Hold Sneak** to fight it. Win and the animal backs down.
* **Let it finish** (catch the prey, escape the predator, reach the flower) and you're rewarded with healing.
* **Focus** pushes it down hard but leaves you dizzy.

Instincts get stronger near the end of your time limit and weaker as you master the animal.

### Mastery and discoveries

Every morph has 5 mastery levels. You earn mastery by spending time in the morph, using abilities, handling instincts and finding **discoveries** (3 hidden ones per animal, like howling under a full moon or getting scared of water as a cat). Higher mastery means weaker instincts, faster changes and new abilities.

## The animals

| Animal | Moves | Abilities | Instinct | Weak to |
|---|---|---|---|---|
| Wolf | fast, pounce, night vision | Howl, Track Scent | The Hunt | wet fur, prey |
| Cat | no fall damage, big jump | Purr, Stalk | Curiosity | water, fragile |
| Rabbit | very fast, huge leaps | Freeze, Thump | Fear | double damage, hunted by wolves and foxes |
| Goat | giant vertical leap | Ram, Scream | Stubbornness | random charges and screams |
| Polar bear | tanky, strong swimmer | Roar, Maul | Rage | heat, hunger, slow |
| Spider | climbs walls, tremor sense | Silk Trap, Venom | Ambush | golems attack you |
| Silverfish | tiny, tough, fast | Burrow, Harden Shell | Swarm Panic | daylight, weak bite |
| Parrot | flight, danger sense | Mimic, Updraft | Flock Fear (and dancing) | fragile, cats |
| Bat | agile flight | Echolocate, Roost | Light Panic | blinded by daylight, fragile |
| Bee | hover, flower sense | Sting, Pollinate | Nectar Call | rain grounds you, stinging hurts you |
| Phantom | fastest glider | Swoop, Night Terror | Night Hunger | burns in sunlight, golems |
| Dolphin | blazing swimmer | Echolocate, Breach, Dolphin's Gift | Playfulness | dries out on land fast |
| Axolotl | breathes water, heals in it | Play Dead, Ambush | Hunter's Smile | dries out slowly on land |

Hostile creatures (polar bear, spider, silverfish, phantom) must be weakened below half health before you can copy them.

Mobs react to what you look like: skeletons run from a wolf, creepers and phantoms run from a cat, wolves and foxes hunt a rabbit, and iron golems attack a spider, silverfish or phantom.

## Commands for creative and testing

* `/scriptevent morph:all` gives you every DNA.
* `/scriptevent morph:reset` forgets your DNA, mastery and discoveries.

## Known limits

Bedrock add-ons can't change the player's hitbox without replacing the player file (which breaks other add-ons), so you keep a player-sized hitbox even as a bee. Your animal body is a separate model that follows you. While morphed you're invisible to most monsters, which treat you as an animal rather than a human.

## Building from source

The packs are generated from `src/catalog.json` (all the animal stats, abilities and text) by `build.py`:

```
python3 build.py
```

This rewrites the behavior and resource packs and creates `dist/Morphers.mcaddon`. The animal body models are copied from [Mojang's official samples](https://github.com/Mojang/bedrock-samples); to refresh them run `python3 build.py --vanilla path/to/bedrock-samples`.

Scripts live in `behavior_pack/scripts/`:

| File | What it does |
|---|---|
| `main.js` | event wiring, the tick loop, the HUD |
| `morph.js` | morphing and demorphing, the animal body, gear pile, hotbar, time limit |
| `instinct.js` | instinct meter, takeovers, rewards |
| `senses.js` | scent, echolocation, danger sense, tremor sense, environment effects |
| `abilities.js` | every hotbar ability, flight, climbing, pounces |
| `acquire.js` | copying DNA |
| `ui.js` | the Morph Cube menus |
| `state.js` | saved data, mastery, discoveries, world settings |
