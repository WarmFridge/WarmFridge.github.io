import { world, system, ItemStack, ItemLockMode, EquipmentSlot, EntityComponentTypes } from "@minecraft/server";
import {
  MORPHS, ABILITIES, PAW, ABILITY_PREFIX, BODY_PREFIX, PILE,
  now, pick, safe, effect, clearEffect, sound, worldSound, worldParticle, health, getEntity, dist,
  hunger, addHunger, isCreative, inWater, isDay, skyExposed,
} from "./util.js";
import { getState, saveActive, masteryLevel, getPrefs, discover, hooks, limitTicks, worldSettings } from "./state.js";

const ARMOR_SLOTS = [EquipmentSlot.Head, EquipmentSlot.Chest, EquipmentSlot.Legs, EquipmentSlot.Feet, EquipmentSlot.Offhand];
const MORPH_EFFECTS = ["speed", "slowness", "jump_boost", "night_vision", "strength", "weakness", "health_boost", "resistance", "haste", "dolphins_grace", "water_breathing", "slow_falling", "invisibility", "regeneration", "blindness", "levitation"];
const BAD_EFFECTS = ["poison", "wither", "slowness", "weakness", "nausea", "blindness", "darkness", "hunger", "mining_fatigue", "levitation", "bad_omen", "infested", "oozing", "weaving", "wind_charged"];

export const TRANSFORM_TICKS = 60;

export function notify(player, text, ticks = 50) {
  const s = getState(player);
  s.notice = { text, until: now() + ticks };
  safe(() => player.onScreenDisplay.setActionBar(text));
}

// ------------------------------------------------------------------ starting a morph

export function canMorph(player, mid) {
  const s = getState(player);
  if (s.phase !== "human" && !(s.trapped && s.phase === "morphed")) return "You are already changing.";
  if (now() - s.lastDemorph < 100) return "Your body is still settling. Give it a few seconds.";
  if (s.trapped === mid) return `You are already a ${MORPHS[mid].name}. You always will be.`;
  if (!isCreative(player) && hunger(player) < 6) return "You are too hungry to morph. Changing your whole body takes energy.";
  return null;
}

/** Morphs the player into `mid`. A trapped player can still morph other animals. */
export function beginMorph(player, mid) {
  const why = canMorph(player, mid);
  if (why) {
    notify(player, `§c${why}`);
    return;
  }
  const s = getState(player);
  const fromTrapped = !!s.trapped && s.phase === "morphed";
  if (fromTrapped) clearMorphedBody(player, s);
  addHunger(player, -4);
  s.phase = "morphing";
  s.target = mid;
  s.phaseTick = 0;
  if (!fromTrapped) stashGear(player);
  fillHotbar(player, null);
  effect(player, "slowness", TRANSFORM_TICKS + 10, 3);
  effect(player, "nausea", TRANSFORM_TICKS + 40, 0);
  sound(player, "mob.zombie.remedy", 0.6, 1.6);
}

function transformTicks(player, mid) {
  return Math.max(35, TRANSFORM_TICKS - (masteryLevel(player, mid) - 1) * 6);
}

/** Runs every tick while the player's body is changing. */
export function tickTransition(player, s) {
  s.phaseTick++;
  const morphing = s.phase === "morphing";
  const mid = morphing ? s.target : s.morph;
  if (!mid) return;
  const m = MORPHS[mid];
  const total = morphing ? transformTicks(player, mid) : 40;
  const t = s.phaseTick;
  const loc = { ...player.location, y: player.location.y + 1 };

  if (t % 4 === 0) worldParticle(player.dimension, morphing ? "minecraft:portal_reverse_particle" : "minecraft:basic_portal_particle", loc);
  if (morphing) {
    const stage = Math.floor((t / total) * 3);
    const beat = Math.floor(((t - 1) / total) * 3);
    if (t === 1 || stage !== beat) {
      const line = stage === 0 ? pick(m.lines.s2) : stage === 1 ? pick(m.lines.s3) : pick(m.lines.s4);
      safe(() => player.onScreenDisplay.setTitle(" ", { subtitle: `§7${line}`, fadeInDuration: 0, stayDuration: 30, fadeOutDuration: 6 }));
      worldSound(player, pick(["random.break", "mob.zombie.woodbreak", "mob.slime.squish"]), 0.7, 0.6 + Math.random() * 0.5);
      safe(() => player.runCommand("camerashake add @s 0.25 0.6 rotational"));
    }
  } else if (t === 1) {
    safe(() => player.onScreenDisplay.setTitle(" ", { subtitle: `§7${pick(DEMORPH_LINES)}`, fadeInDuration: 0, stayDuration: 40, fadeOutDuration: 8 }));
    worldSound(player, "mob.zombie.unfect", 0.5, 1.4);
  }
  if (t >= total) (morphing ? completeMorph : completeDemorph)(player, s);
}

const DEMORPH_LINES = [
  "You picture your own face, your own hands, and pull yourself back toward them.",
  "Fur, scales, feathers, whatever you were, it all sinks back into skin.",
  "Your bones grind and stretch back into the right shapes. You can breathe like a human again.",
  "The animal mind lets go, a little reluctantly.",
];

function completeMorph(player, s) {
  const mid = s.target;
  if (!mid) return;
  const m = MORPHS[mid];
  s.phase = "morphed";
  s.morph = mid;
  s.target = null;
  s.elapsed = 0;
  s.instinct = 0;
  s.surge = 0;
  s.stamina = m.fly?.stamina ?? 100;
  s.warned = {};
  s.dry = 0;
  s.hidden = false;
  s.nextThought = now() + 600 + Math.floor(Math.random() * 600);
  spawnBody(player, s);
  applyMorphEffects(player, s, true);
  fillHotbar(player, mid);
  if (getPrefs(player).camera) safe(() => player.camera.setCamera("minecraft:third_person"));
  // A morph is built from clean DNA: wounds don't come with you.
  clearBadEffects(player);
  system.runTimeout(() => safe(() => health(player)?.resetToMaxValue()), 2);
  worldSound(player, m.sounds.morph, 1, 1);
  safe(() => player.onScreenDisplay.setTitle(`§b${m.name}`, { subtitle: "§7You are the animal now. Remember that you are not.", fadeInDuration: 2, stayDuration: 40, fadeOutDuration: 10 }));
  const lim = worldSettings();
  if (!s.trapped && lim.mode !== "off") {
    player.sendMessage(`§b[Morph] §fYou have §e${lim.limit} minutes§f before this body becomes permanent${lim.mode === "forgiving" ? " (forgiving mode: you'll be forced out instead)" : ""}.`);
  }
  saveActive(player, s);
}

// ------------------------------------------------------------------ demorphing

export function beginDemorph(player, reason = "") {
  const s = getState(player);
  if (s.phase !== "morphed") return;
  if (s.trapped && s.morph === s.trapped) {
    notify(player, "§cYou reach for your human shape... and there's nothing there. You're trapped.");
    return;
  }
  if (s.trapped) {
    // A trapped player's "human" form is the animal they're stuck as.
    clearMorphedBody(player, s);
    s.phase = "morphing";
    s.target = s.trapped;
    s.phaseTick = 0;
    return;
  }
  endSurgeQuietly(s);
  s.phase = "demorphing";
  s.phaseTick = 0;
  effect(player, "slowness", 50, 3);
  if (reason) player.sendMessage(reason);
}

function completeDemorph(player, s) {
  const mid = s.morph;
  clearMorphedBody(player, s);
  s.phase = "human";
  s.morph = null;
  s.lastDemorph = now();
  safe(() => player.camera.clear());
  clearMorphItems(player);
  returnGear(player, false);
  clearBadEffects(player);
  system.runTimeout(() => safe(() => health(player)?.resetToMaxValue()), 2);
  addHunger(player, -2);
  safe(() => player.onScreenDisplay.setTitle("§fHuman", { subtitle: "§7Your own body. Every wound the animal took is gone.", fadeInDuration: 2, stayDuration: 30, fadeOutDuration: 10 }));
  sound(player, "beacon.deactivate", 0.6, 1.5);
  saveActive(player, s);
  if (mid) worldSound(player, "random.pop", 0.5, 0.6);
}

/** Removes everything a morph put on the player, without returning to human. */
export function clearMorphedBody(player, s) {
  removeBody(s);
  for (const e of MORPH_EFFECTS) clearEffect(player, e);
  endSurgeQuietly(s);
  s.hidden = false;
  s.roosting = false;
  s.stingArmed = false;
  s.ambushArmed = false;
  s.venomHits = 0;
  s.trail = null;
}

function endSurgeQuietly(s) {
  s.surge = 0;
  s.surgeKind = null;
  s.surgeTarget = null;
}

export function clearBadEffects(player) {
  for (const e of BAD_EFFECTS) clearEffect(player, e);
  safe(() => player.extinguishFire());
}

// ------------------------------------------------------------------ the animal body

export function spawnBody(player, s) {
  if (!s.morph) return;
  removeBody(s);
  const body = safe(() => player.dimension.spawnEntity(BODY_PREFIX + s.morph, player.location));
  if (!body) return;
  safe(() => body.setDynamicProperty("owner", player.id));
  s.body = body;
  s.bodyId = body.id;
}

export function removeBody(s) {
  const b = s.body?.isValid ? s.body : getEntity(s.bodyId);
  if (b) safe(() => b.remove());
  s.body = undefined;
  s.bodyId = null;
}

/** Keeps the visible animal glued to the (invisible) player. */
export function followBody(player, s) {
  if (s.hidden) return;
  let body = s.body;
  if (!body || !body.isValid) {
    spawnBody(player, s);
    body = s.body;
    if (!body) return;
  }
  safe(() =>
    body.teleport(player.location, {
      dimension: player.dimension,
      rotation: { x: 0, y: player.getRotation().y },
    })
  );
}

// ------------------------------------------------------------------ effects

/** Re-applies the morph's passive effects. Runs every couple of seconds. */
export function applyMorphEffects(player, s, first = false) {
  const mid = s.morph;
  if (!mid) return;
  const m = MORPHS[mid];
  const t = now();
  const fx = { ...m.effects };
  const wet = inWater(player);
  const dayOut = isDay() && skyExposed(player);

  if (t < s.stalkUntil) fx.speed = (fx.speed ?? -1) + 1;
  if (m.env.includes("mountain") && player.location.y > 110) fx.speed = Math.max(fx.speed ?? 0, 1);
  if (m.env.includes("underground")) {
    if (!skyExposed(player)) fx.speed = (fx.speed ?? 0) + 1;
    else if (dayOut) fx.slowness = 0;
  }
  if ((m.move === "swimmer" || m.move === "amphibian") && !wet) {
    delete fx.speed;
    fx.slowness = m.move === "swimmer" ? 1 : 0;
  }
  if (m.move === "swimmer" && wet) fx.speed = 1;
  if (m.env.includes("strong_swimmer") && wet) fx.dolphins_grace = 0;
  if (m.env.includes("water_regen") && wet) fx.regeneration = 0;
  if (m.env.includes("daylight_blind")) {
    if (dayOut) fx.blindness = 0;
    else fx.night_vision = 0;
  }
  if (t < s.hardenUntil) fx.resistance = 3;

  // Most effects are short and refreshed every 2 seconds, so they lapse quickly
  // when their condition ends. Night vision flickers below 10s, so it gets longer.
  for (const [name, amp] of Object.entries(fx)) {
    if (name === "health_boost") {
      if (first) effect(player, name, 20000000, amp);
      continue;
    }
    effect(player, name, name === "night_vision" ? 400 : 60, amp);
  }
  if (!("night_vision" in fx)) clearEffect(player, "night_vision");
  effect(player, "invisibility", 400, 0);
}

// ------------------------------------------------------------------ hotbar

function inv(player) {
  return /** @type {import("@minecraft/server").EntityInventoryComponent | undefined} */ (
    safe(() => player.getComponent(EntityComponentTypes.Inventory))
  )?.container;
}

function equip(entity) {
  return /** @type {import("@minecraft/server").EntityEquippableComponent | undefined} */ (
    safe(() => entity.getComponent(EntityComponentTypes.Equippable))
  );
}

export function isMorphItem(typeId) {
  return typeId === PAW || typeId.startsWith(ABILITY_PREFIX);
}

function makeItem(typeId, lore) {
  const it = new ItemStack(typeId, 1);
  safe(() => {
    it.lockMode = ItemLockMode.slot;
    it.keepOnDeath = true;
  });
  if (lore) safe(() => it.setLore(lore));
  return it;
}

function wrap(text, width = 34) {
  const out = [];
  let line = "";
  for (const word of text.split(" ")) {
    if ((line + " " + word).trim().length > width) {
      out.push("§7" + line.trim());
      line = word;
    } else line += " " + word;
  }
  if (line.trim()) out.push("§7" + line.trim());
  return out;
}

export function unlockedAbilities(player, mid) {
  const lvl = masteryLevel(player, mid);
  return MORPHS[mid].abilities.filter(([, need]) => lvl >= need).map(([id]) => id);
}

/** Fills the hotbar with the morph's abilities (or paws while changing). */
export function fillHotbar(player, mid) {
  const c = inv(player);
  if (!c) return;
  const slots = new Array(9).fill(PAW);
  if (mid) {
    unlockedAbilities(player, mid).forEach((id, i) => (slots[i] = ABILITY_PREFIX + id));
    const s = getState(player);
    if (!(s.trapped && s.trapped === mid)) slots[8] = ABILITY_PREFIX + "demorph";
    slots[7] = ABILITY_PREFIX + "focus";
  }
  for (let i = 0; i < 9; i++) {
    const cur = c.getItem(i);
    if (cur && !isMorphItem(cur.typeId)) {
      // Something sneaked into the hotbar: push it into the backpack slots.
      const left = safe(() => c.addItem(cur));
      if (left) safe(() => player.dimension.spawnItem(left, player.location));
    }
    const id = slots[i];
    const ab = id.startsWith(ABILITY_PREFIX) ? ABILITIES[id.slice(ABILITY_PREFIX.length)] : null;
    c.setItem(i, makeItem(id, ab ? [...wrap(ab.desc), `§8Cooldown ${ab.cooldown}s`] : undefined));
  }
  safe(() => (player.selectedSlotIndex = 0));
}

export function clearMorphItems(player) {
  const c = inv(player);
  if (!c) return;
  for (let i = 0; i < c.size; i++) {
    const it = c.getItem(i);
    if (it && isMorphItem(it.typeId)) c.setItem(i, undefined);
  }
  const eq = equip(player);
  const off = eq && safe(() => eq.getEquipment(EquipmentSlot.Offhand));
  if (off && isMorphItem(off.typeId)) safe(() => eq.setEquipment(EquipmentSlot.Offhand, undefined));
}

hooks.levelUp = (p, mid) => {
  const s = getState(p);
  if (s.phase === "morphed" && s.morph === mid) fillHotbar(p, mid);
};

// ------------------------------------------------------------------ gear left behind

/** Like in the books, your stuff doesn't morph with you. It stays in a pile where you changed. */
function stashGear(player) {
  const c = inv(player);
  const eq = equip(player);
  if (!c) return;
  const items = [];
  for (let i = 0; i < 9; i++) {
    const it = c.getItem(i);
    if (it && !isMorphItem(it.typeId)) items.push([i, it]);
  }
  const armor = [];
  if (eq) {
    ARMOR_SLOTS.forEach((slot, k) => {
      const it = safe(() => eq.getEquipment(slot));
      if (it && !isMorphItem(it.typeId)) armor.push([9 + k, slot, it]);
    });
  }
  if (!items.length && !armor.length) return;

  const pile = safe(() => player.dimension.spawnEntity(PILE, player.location));
  const pc = pile && /** @type {any} */ (safe(() => pile.getComponent(EntityComponentTypes.Inventory)))?.container;
  if (!pile || !pc) {
    safe(() => pile?.remove());
    return;
  }
  safe(() => {
    pile.setDynamicProperty("owner", player.id);
    pile.setDynamicProperty("ownerName", player.name);
    pile.nameTag = `§e${player.name}'s gear`;
  });
  for (const [i, it] of items) {
    pc.setItem(i, it);
    c.setItem(i, undefined);
  }
  for (const [slotIndex, slot, it] of armor) {
    pc.setItem(slotIndex, it);
    safe(() => eq?.setEquipment(slot, undefined));
  }
  safe(() => player.setDynamicProperty("mo:pile", pile.id));
  const l = pile.location;
  player.sendMessage(`§7Your gear falls in a pile at §f${Math.floor(l.x)}, ${Math.floor(l.y)}, ${Math.floor(l.z)}§7. Animals don't wear armor.`);
}

/** Gives the pile's contents back. `fromPile` is set when the player tapped the pile directly. */
export function returnGear(player, fromPile, pileEntity) {
  const id = safe(() => player.getDynamicProperty("mo:pile"));
  const pile = pileEntity ?? (typeof id === "string" ? getEntity(id) : undefined);
  if (!pile) {
    if (typeof id === "string" && !fromPile) player.sendMessage("§7Your gear is still in the pile where you morphed. Go back and tap it to get dressed.");
    return;
  }
  if (!fromPile && (pile.dimension.id !== player.dimension.id || dist(pile.location, player.location) > 10)) {
    const l = pile.location;
    player.sendMessage(`§7You're naked and far from your gear. It's at §f${Math.floor(l.x)}, ${Math.floor(l.y)}, ${Math.floor(l.z)}§7. Tap the pile to get it back.`);
    return;
  }
  const pc = /** @type {any} */ (safe(() => pile.getComponent(EntityComponentTypes.Inventory)))?.container;
  const c = inv(player);
  const eq = equip(player);
  if (!pc || !c) return;
  for (let i = 0; i < pc.size; i++) {
    const it = pc.getItem(i);
    if (!it) continue;
    pc.setItem(i, undefined);
    let placed = false;
    if (i < 9 && !c.getItem(i)) {
      c.setItem(i, it);
      placed = true;
    } else if (i >= 9 && i < 9 + ARMOR_SLOTS.length && eq) {
      const slot = ARMOR_SLOTS[i - 9];
      if (!safe(() => eq.getEquipment(slot))) placed = !!safe(() => (eq.setEquipment(slot, it), true));
    }
    if (!placed) {
      const left = safe(() => c.addItem(it));
      if (left) safe(() => player.dimension.spawnItem(left, player.location));
    }
  }
  safe(() => pile.remove());
  if (safe(() => player.getDynamicProperty("mo:pile")) === pile.id) safe(() => player.setDynamicProperty("mo:pile", undefined));
  sound(player, "random.chestclosed", 0.6, 1.3);
  notify(player, "§aYou get dressed again.");
}

// ------------------------------------------------------------------ time limit

export function limitState(s) {
  const lim = limitTicks();
  return { lim, left: lim - s.elapsed, frac: s.elapsed / lim };
}

/** Called twice a second while morphed. Handles warnings and the end of the clock. */
export function tickClock(player, s) {
  const settings = worldSettings();
  if (s.trapped || settings.mode === "off") return;
  s.elapsed += 10;
  const { left, frac } = limitState(s);
  const warn = (key, text, snd = "note.bell") => {
    if (s.warned[key]) return;
    s.warned[key] = true;
    player.sendMessage(text);
    sound(player, snd, 1, 0.6);
  };
  if (frac >= 0.5) warn("half", "§e[Morph] §fHalf your time is gone.");
  if (frac >= 0.75) warn("q3", "§6[Morph] §fThe animal mind is getting stronger. A quarter of your time is left.");
  if (left <= 60 * 20) warn("min", "§c[Morph] §fOne minute left. Demorph. Now.", "mob.warden.heartbeat");
  if (left <= 30 * 20 && left % 100 < 10) {
    sound(player, "mob.warden.heartbeat", 1.2, 1);
    effect(player, "darkness", 40, 0);
    safe(() => player.onScreenDisplay.setTitle("§4" + Math.ceil(left / 20), { subtitle: "§cDemorph!", fadeInDuration: 0, stayDuration: 15, fadeOutDuration: 5 }));
  }
  if (left <= 0) timeUp(player, s, settings.mode);
}

function timeUp(player, s, mode) {
  const mid = s.morph;
  if (!mid) return;
  if (mode === "forgiving") {
    beginDemorph(player, "§c[Morph] §fYour body yanks itself back to human. It hurts.");
    system.runTimeout(() => safe(() => player.applyDamage(6)), 45);
    return;
  }
  s.trapped = mid;
  fillHotbar(player, mid);
  saveActive(player, s);
  sound(player, "mob.elderguardian.curse", 1, 0.8);
  safe(() => player.onScreenDisplay.setTitle("§4TRAPPED", { subtitle: `§cYou stayed too long. You are a ${MORPHS[mid].name} now. Forever.`, fadeInDuration: 10, stayDuration: 100, fadeOutDuration: 20 }));
  player.sendMessage(`§4[Morph] §fYou stayed too long. The ${MORPHS[mid].name} is all you are now.`);
  player.sendMessage("§7There is no demorphing now. Only death can give you back your human body.");
  world.sendMessage(`§7${player.name} has become a ${MORPHS[mid].name}. For good.`);
}
