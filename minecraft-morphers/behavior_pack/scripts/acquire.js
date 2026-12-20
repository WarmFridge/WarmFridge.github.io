import { EntityComponentTypes } from "@minecraft/server";
import { MORPHS, MORPH_BY_TYPE, CUBE, safe, dist, effect, sound, worldSound, seeParticle, bar, health, getEntity, pick } from "./util.js";
import { getState, getDna, setDna } from "./state.js";
import { notify } from "./morph.js";

const ACQUIRE_TICKS = 60;

const TRANCE_LINES = [
  "Its eyes glaze over. It goes perfectly still under your hand.",
  "You press your palm against it and feel a slow, strange tug, like something being copied.",
  "It sways, calm and dreamy, as its pattern flows into the cube and into you.",
];

/** Looks for an acquirable creature in front of the player. */
export function lookTarget(player) {
  const hits = safe(() => player.getEntitiesFromViewDirection({ maxDistance: 5 })) ?? [];
  return hits.map((h) => h.entity).find((e) => !e.typeId.startsWith("morph:") && e.typeId !== "minecraft:item");
}

/** Touch a creature with the cube to copy its DNA. Returns true if this handled the use. */
export function startAcquire(player, target) {
  const s = getState(player);
  if (s.phase !== "human" || !target?.isValid) return false;
  if (s.acquiring) return true;
  if (target.typeId === "minecraft:player") {
    notify(player, "§7The cube goes cold. It won't copy a human. Not this cube, anyway.");
    return true;
  }
  const mid = MORPH_BY_TYPE[target.typeId];
  if (!mid) {
    notify(player, "§7The cube hums, then goes quiet. This creature's DNA won't take.");
    return true;
  }
  if (getDna(player).includes(mid)) {
    notify(player, `§7You already carry the ${MORPHS[mid].name}'s DNA.`);
    return true;
  }
  const h = health(target);
  if (MORPHS[mid].hostile && h && h.currentValue > h.effectiveMax / 2) {
    notify(player, `§cThe ${MORPHS[mid].name} is too wild to hold still. Weaken it below half health first.`, 70);
    return true;
  }
  s.acquiring = { id: target.id, ticks: 0, mid };
  notify(player, `§b${pick(TRANCE_LINES)}`, 60);
  sound(player, "beacon.ambient", 1, 1.8);
  return true;
}

export function tickAcquire(player, s) {
  const a = s.acquiring;
  const target = getEntity(a.id);
  const held = safe(() => player.getComponent(EntityComponentTypes.Inventory))?.container?.getItem(player.selectedSlotIndex);
  if (!target || dist(target.location, player.location) > 5 || held?.typeId !== CUBE) {
    s.acquiring = null;
    notify(player, "§7The connection breaks. Stay close and keep the cube in your hand.");
    return;
  }
  a.ticks++;
  if (a.ticks % 10 === 1) {
    effect(target, "slowness", 30, 255);
    effect(target, "weakness", 30, 255);
  }
  const l = target.location;
  if (a.ticks % 3 === 0) seeParticle(player, "minecraft:enchanting_table_particle", { x: l.x, y: l.y + 0.8, z: l.z });
  if (a.ticks % 20 === 0) sound(player, "beacon.ambient", 0.6, 1.5 + a.ticks / 120);
  safe(() => player.onScreenDisplay.setActionBar(`§bAcquiring ${MORPHS[a.mid].name} DNA ${bar(a.ticks, ACQUIRE_TICKS, 20, "§b", "§8")}`));
  if (a.ticks >= ACQUIRE_TICKS) {
    s.acquiring = null;
    const dna = getDna(player);
    if (!dna.includes(a.mid)) dna.push(a.mid);
    setDna(player, dna);
    worldSound(player, "random.levelup", 0.8, 1.6);
    safe(() =>
      player.onScreenDisplay.setTitle("§bDNA ACQUIRED", { subtitle: `§f${MORPHS[a.mid].name}`, fadeInDuration: 4, stayDuration: 40, fadeOutDuration: 10 })
    );
    player.sendMessage(`§b[Morph Cube] §fYou now carry the §b${MORPHS[a.mid].name}§f inside you. ${dna.length === 1 ? "Use the cube while not looking at a creature to open your morphs." : `${dna.length} of ${Object.keys(MORPHS).length} creatures collected.`}`);
    // The creature wakes up dazed but unharmed.
    effect(target, "nausea", 60, 0);
  }
}
