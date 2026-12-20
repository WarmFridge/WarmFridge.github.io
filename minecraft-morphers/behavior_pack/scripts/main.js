// Morphers: acquire DNA, become animals, and fight to stay yourself.
import { world, system, ItemStack, InputButton, ButtonState, EntityComponentTypes, WeatherType } from "@minecraft/server";
import {
  MORPHS, CUBE, ABILITY_PREFIX, BODY_PREFIX, PILE, now, safe, bar, fmtTime, health, heal, hurtRaw, getEntity,
  creaturesNear, setRaining, sound, isCreative,
} from "./util.js";
import {
  getState, dropState, allStates, getActive, getDna, setDna, saveActive, worldSettings, addMastery, discover, freshState, getPrefs,
} from "./state.js";
import {
  tickTransition, followBody, applyMorphEffects, fillHotbar, clearMorphItems, isMorphItem, tickClock, limitState,
  spawnBody, removeBody, returnGear, notify, clearMorphedBody,
} from "./morph.js";
import { tickInstinct, tickSurge, painSpike, endSurge } from "./instinct.js";
import { tickSenses, tickEnvironment, fixSight } from "./senses.js";
import { useAbility, tickMovement, releasePounce, onMorphHit, unhide, stopRoost } from "./abilities.js";
import { startAcquire, tickAcquire, lookTarget } from "./acquire.js";
import { mainMenu } from "./ui.js";

const busy = (s) => s.phase !== "human";

// ------------------------------------------------------------------ main loop

system.runInterval(() => {
  const t = now();
  for (const p of world.getAllPlayers()) {
    if (!p.isValid) continue;
    const s = getState(p);
    try {
      if (s.acquiring) tickAcquire(p, s);
      if (s.phase === "morphing" || s.phase === "demorphing") tickTransition(p, s);
      if (s.phase !== "morphed") continue;
      followBody(p, s);
      tickMovement(p, s, t);
      if (s.surge > 0 && t % 5 === 0) tickSurge(p, s);
      if (t % 10 === 0) slowTick(p, s, t);
    } catch (e) {
      if (t % 200 === 0) console.warn(`[morphers] ${e}`);
    }
  }
}, 1);

function slowTick(p, s, t) {
  const near = creaturesNear(p, 40);
  const cache = { near, byId: (id) => near.find((n) => n.e.id === id)?.e };
  const m = MORPHS[s.morph];
  tickClock(p, s);
  tickInstinct(p, s, cache);
  tickSenses(p, s, cache, t);
  tickEnvironment(p, s, cache, t);
  if (t % 40 === 0) {
    applyMorphEffects(p, s);
    fixSight(p, m);
  }
  if (t % 100 === 0 && !s.trapped) addMastery(p, s.morph, 1);
  if (t % 200 === 0) saveActive(p, s);
  if (s.morph === "silverfish") {
    const h = health(p);
    if (h && h.currentValue <= 4) discover(p, "silverfish", "unkillable");
  }
  if (s.morph === "wolf" && near.some((n) => n.e.typeId === "minecraft:skeleton" && n.d < 8)) discover(p, "wolf", "bone_rattler");
  if (s.morph === "cat" && near.some((n) => n.e.typeId === "minecraft:creeper" && n.d < 6)) discover(p, "cat", "creeper_repellent");
  hud(p, s, m, t);
}

function hud(p, s, m, t) {
  if (t < s.notice.until) return;
  let text;
  if (s.surge > 0) {
    text = `§4§l${m.instinct.name.toUpperCase()} §r§c${bar(s.surge, s.surgeMax, 14, "§c", "§8")}  §7${s.sneakHeld ? "§bFighting it!" : "Hold Sneak to fight it"}`;
  } else {
    let time;
    if (s.trapped) time = "§4TRAPPED";
    else if (worldSettings().mode === "off") time = "§7no limit";
    else {
      const { left, frac } = limitState(s);
      time = (frac < 0.5 ? "§a" : frac < 0.75 ? "§e" : "§c") + fmtTime(left);
    }
    text = `§b§l${m.name}§r  ${time}  §6Instinct ${bar(s.instinct, 100, 10, s.instinct > 75 ? "§c" : "§6", "§8")}`;
    if (m.move === "flyer") text += `  §fWings ${s.grounded ? "§9soaked" : bar(s.stamina, m.fly.stamina, 8, "§b", "§8")}`;
    if (m.env.includes("dries_out_fast") || m.env.includes("dries_out_slow")) {
      const lim = m.env.includes("dries_out_fast") ? 20 : 90;
      if (s.dry > 0) text += `  §eDry ${bar(lim - s.dry, lim, 6, "§9", "§c")}`;
    }
    if (s.hidden) text += "  §a[Frozen]";
    if (s.roosting) text += "  §a[Roosting]";
  }
  safe(() => p.onScreenDisplay.setActionBar(text));
}

// ------------------------------------------------------------------ input

world.afterEvents.playerButtonInput.subscribe(({ player, button, newButtonState }) => {
  const s = getState(player);
  const pressed = newButtonState === ButtonState.Pressed;
  if (button === InputButton.Jump) {
    s.jumpHeld = pressed;
    if (pressed && s.phase === "morphed") {
      s.flapQueued = true;
      stopRoost(player, s);
    }
  } else if (button === InputButton.Sneak) {
    s.sneakHeld = pressed;
    if (s.phase !== "morphed") return;
    if (pressed) {
      s.sneakStart = now();
      stopRoost(player, s);
    } else releasePounce(player, s);
  }
});

// ------------------------------------------------------------------ items

world.beforeEvents.itemUse.subscribe((ev) => {
  const s = getState(ev.source);
  const id = ev.itemStack.typeId;
  if (busy(s) && !id.startsWith(ABILITY_PREFIX)) {
    ev.cancel = true;
    handsMessage(ev.source, s);
  } else if (!busy(s) && isMorphItem(id)) {
    ev.cancel = true;
    system.run(() => clearMorphItems(ev.source));
  }
});

world.afterEvents.itemUse.subscribe(({ source: p, itemStack }) => {
  const s = getState(p);
  if (itemStack.typeId === CUBE) {
    if (s.phase !== "human") return;
    const target = lookTarget(p);
    if (target && startAcquire(p, target)) return;
    mainMenu(p).catch(() => {});
  } else if (itemStack.typeId.startsWith(ABILITY_PREFIX)) {
    useAbility(p, itemStack.typeId.slice(ABILITY_PREFIX.length));
  }
});

function handsMessage(p, s) {
  if (now() - s.handsMsg < 60) return;
  s.handsMsg = now();
  system.run(() => notify(p, "§7You have no hands. Paws, wings and fins don't work on that.", 40));
}

world.beforeEvents.playerInteractWithBlock.subscribe((ev) => {
  const s = getState(ev.player);
  if (busy(s)) {
    ev.cancel = true;
    if (ev.isFirstEvent) handsMessage(ev.player, s);
  }
});

world.beforeEvents.playerBreakBlock.subscribe((ev) => {
  const s = getState(ev.player);
  if (busy(s)) {
    ev.cancel = true;
    handsMessage(ev.player, s);
  }
});

world.beforeEvents.playerInteractWithEntity.subscribe((ev) => {
  const p = ev.player;
  const s = getState(p);
  if (busy(s)) {
    ev.cancel = true;
    handsMessage(p, s);
    return;
  }
  const target = ev.target;
  if (target.typeId === PILE) {
    ev.cancel = true;
    system.run(() => reclaim(p, target));
    return;
  }
  if (ev.itemStack?.typeId === CUBE) {
    ev.cancel = true;
    system.run(() => startAcquire(p, target));
  }
});

function reclaim(p, pile) {
  if (!pile.isValid) return;
  const owner = safe(() => pile.getDynamicProperty("owner"));
  if (owner && owner !== p.id) {
    notify(p, `§7These belong to ${safe(() => pile.getDynamicProperty("ownerName")) ?? "someone else"}.`);
    return;
  }
  returnGear(p, true, pile);
}

// ------------------------------------------------------------------ damage

world.afterEvents.entityHurt.subscribe(({ hurtEntity, damage, damageSource }) => {
  const type = hurtEntity.typeId;

  // Hits on the animal body are passed on to the player inside it.
  if (type.startsWith(BODY_PREFIX)) {
    safe(() => health(hurtEntity)?.resetToMaxValue());
    const ownerId = safe(() => hurtEntity.getDynamicProperty("owner"));
    const owner = world.getAllPlayers().find((pl) => pl.id === ownerId);
    const attacker = damageSource.damagingEntity;
    if (!owner || !attacker || attacker.id === owner.id) return;
    safe(() => owner.applyDamage(damage, { cause: damageSource.cause, damagingEntity: attacker }));
    const mid = getState(owner).morph;
    if (mid === "rabbit" && (attacker.typeId === "minecraft:wolf" || attacker.typeId === "minecraft:fox")) discover(owner, "rabbit", "hunted");
    if (mid === "spider" && attacker.typeId === "minecraft:iron_golem") discover(owner, "spider", "golem_grudge");
    return;
  }
  if (type !== "minecraft:player") return;
  const p = /** @type {import("@minecraft/server").Player} */ (hurtEntity);
  const s = getState(p);
  if (s.acquiring) s.acquiring = null;
  if (s.phase === "morphing" || s.phase === "demorphing") {
    // Half-changed bodies are fragile.
    hurtRaw(p, damage * 0.5);
    return;
  }
  if (s.phase !== "morphed" || !s.morph) return;
  const m = MORPHS[s.morph];
  const cause = damageSource.cause;
  const t = now();
  if (cause === "fall") {
    if (m.noFall) return heal(p, damage);
    if (m.fallMult !== undefined) return heal(p, damage * (1 - m.fallMult));
  }
  let mult = m.dmgTaken;
  if (t < s.hardenUntil) mult *= 0.2;
  if (t < s.playDeadUntil) mult *= 0.5;
  if (mult > 1) hurtRaw(p, damage * (mult - 1));
  else if (mult < 1) heal(p, damage * (1 - mult));
  if (damageSource.damagingEntity) s.lastAttacker = damageSource.damagingEntity.id;
  painSpike(s, damage);
  if (s.hidden) unhide(p, s);
  stopRoost(p, s);
  safe(() => p.dimension.playSound(m.sounds.hurt, p.location));
});

world.afterEvents.entityHitEntity.subscribe(({ damagingEntity, hitEntity }) => {
  if (damagingEntity.typeId !== "minecraft:player") return;
  const p = /** @type {import("@minecraft/server").Player} */ (damagingEntity);
  const s = getState(p);
  if (s.phase !== "morphed") return;
  const body = s.body;
  if (body && hitEntity.id === body.id) return;
  onMorphHit(p, s, hitEntity);
});

world.afterEvents.entityDie.subscribe(({ deadEntity, damageSource }) => {
  if (deadEntity.typeId === "minecraft:player") {
    const p = /** @type {import("@minecraft/server").Player} */ (deadEntity);
    const s = getState(p);
    if (s.phase !== "human") {
      const wasTrapped = !!s.trapped;
      clearMorphedBody(p, s);
      Object.assign(s, freshState(), { lastDemorph: now() });
      saveActive(p, s);
      safe(() => p.setDynamicProperty("mo:respawnNote", wasTrapped ? "trapped" : "morph"));
    }
    return;
  }
  const killer = damageSource.damagingEntity;
  if (killer?.typeId !== "minecraft:player") return;
  const p = /** @type {import("@minecraft/server").Player} */ (killer);
  const s = getState(p);
  if (s.phase !== "morphed" || !s.morph) return;
  const m = MORPHS[s.morph];
  addMastery(p, s.morph, 5);
  const isPrey = m.instinct.targets.includes(deadEntity.typeId);
  if (s.surge > 0 && (s.surgeKind === "hunt" || s.surgeKind === "berserk")) {
    if (s.surgeKind === "berserk") discover(p, s.morph, "berserker");
    endSurge(p, s, true);
  }
  if (s.morph === "wolf" && isPrey) discover(p, "wolf", "first_hunt");
  if (s.morph === "axolotl" && isPrey) {
    discover(p, "axolotl", "deep_hunter");
    // Like real axolotls, a kill gives nearby players a little regeneration.
    for (const pl of p.dimension.getPlayers({ location: p.location, maxDistance: 20 })) safe(() => pl.addEffect("regeneration", 100, { amplifier: 0 }));
  }
});

// ------------------------------------------------------------------ joining, respawning, reloading

world.afterEvents.playerSpawn.subscribe(({ player, initialSpawn }) => {
  if (initialSpawn) return restore(player, true);
  const note = safe(() => player.getDynamicProperty("mo:respawnNote"));
  clearMorphItems(player);
  safe(() => player.camera.clear());
  if (note) {
    safe(() => player.setDynamicProperty("mo:respawnNote", undefined));
    player.sendMessage(
      note === "trapped"
        ? "§b[Morph] §fDeath let go of the animal. You wake up human. Your gear pile is where you left it."
        : "§b[Morph] §fYou died in morph. Your gear pile is still where you morphed."
    );
  }
});

world.beforeEvents.playerLeave.subscribe(({ player }) => {
  const id = player.id;
  const s = getState(player);
  saveActive(player, s);
  const bodyId = s.bodyId;
  system.run(() => {
    const b = getEntity(bodyId);
    if (b) safe(() => b.remove());
    dropState(id);
  });
});

/** Picks a morph back up after a world reload or rejoin. */
function restore(p, initial) {
  const s = getState(p);
  const active = getActive(p);
  if (active && MORPHS[active.morph]) {
    s.phase = "morphed";
    s.morph = active.morph;
    s.elapsed = active.elapsed ?? 0;
    s.trapped = active.trapped ?? null;
    s.stamina = MORPHS[active.morph].fly?.stamina ?? 100;
    s.nextThought = now() + 600;
    spawnBody(p, s);
    applyMorphEffects(p, s, true);
    fillHotbar(p, active.morph);
    if (getPrefs(p).camera) safe(() => p.camera.setCamera("minecraft:third_person"));
    p.sendMessage(`§b[Morph] §fYou are still a ${MORPHS[active.morph].name}.`);
  } else {
    clearMorphItems(p);
  }
  if (initial && !safe(() => p.getDynamicProperty("mo:starter")) && worldSettings().starter) {
    safe(() => p.setDynamicProperty("mo:starter", true));
    const c = safe(() => p.getComponent(EntityComponentTypes.Inventory))?.container;
    const left = c && safe(() => c.addItem(new ItemStack(CUBE, 1)));
    if (left) safe(() => p.dimension.spawnItem(left, p.location));
    system.runTimeout(() => {
      p.sendMessage("§b[Morph Cube] §fA small blue cube hums in your pack. It feels warm, and somehow alive.");
      p.sendMessage("§7Look at an animal up close and use the cube to copy its DNA. Use it while looking at nothing to open your morphs.");
      sound(p, "beacon.power", 0.8, 1.6);
    }, 60);
  }
}

// Players already online when the script (re)starts.
system.run(() => {
  for (const p of world.getAllPlayers()) restore(p, false);
});

// Clean up bodies whose player is gone.
system.runInterval(() => {
  const live = new Set([...allStates().values()].map((s) => s.bodyId).filter(Boolean));
  for (const dimId of ["minecraft:overworld", "minecraft:nether", "minecraft:the_end"]) {
    const dim = safe(() => world.getDimension(dimId));
    const bodies = (dim && safe(() => dim.getEntities({ families: ["morph_body"] }))) ?? [];
    for (const b of bodies) if (!live.has(b.id)) safe(() => b.remove());
  }
}, 100);

// ------------------------------------------------------------------ weather and debug

world.afterEvents.weatherChange.subscribe(({ newWeather }) => setRaining(newWeather !== WeatherType.Clear));

// /scriptevent morph:all  gives every DNA (handy in creative)
// /scriptevent morph:reset  forgets all DNA and mastery
system.afterEvents.scriptEventReceive.subscribe(({ id, sourceEntity }) => {
  if (!sourceEntity || sourceEntity.typeId !== "minecraft:player") return;
  const p = /** @type {import("@minecraft/server").Player} */ (sourceEntity);
  if (id === "morph:all") {
    setDna(p, Object.keys(MORPHS));
    p.sendMessage("§b[Morph] §fAll DNA granted.");
  } else if (id === "morph:reset") {
    for (const k of ["mo:dna", "mo:mastery", "mo:disc", "mo:stats"]) safe(() => p.setDynamicProperty(k, undefined));
    p.sendMessage("§b[Morph] §fDNA, mastery and discoveries forgotten.");
  }
});
