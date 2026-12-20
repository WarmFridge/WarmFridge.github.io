import { world, EntityDamageCause, EntityComponentTypes, MoonPhase } from "@minecraft/server";
import {
  MORPHS, ABILITIES, now, clamp, pick, safe, dist, flatLook, towards, effect, clearEffect, heal, sound, worldSound,
  seeParticle, worldParticle, creaturesNear, isMonster, isDay, skyExposed, inWater, wallAhead, blockAt, isSolid,
  prettyType, compass, health, hurtRaw, later,
} from "./util.js";
import { getState, addMastery, discover, bumpStat } from "./state.js";
import { notify, beginDemorph, spawnBody, removeBody, unlockedAbilities } from "./morph.js";

// ------------------------------------------------------------------ hotbar abilities

/** @param {import("@minecraft/server").Player} p @param {string} aid */
export function useAbility(p, aid) {
  const s = getState(p);
  if (s.phase !== "morphed" || !s.morph) return;
  const mid = s.morph;
  const a = ABILITIES[aid];
  if (!a) return;
  if (aid !== "focus" && aid !== "demorph" && !unlockedAbilities(p, mid).includes(aid)) return;
  const t = now();
  if ((s.cooldowns[aid] ?? 0) > t) {
    notify(p, `§7${a.name} is not ready (${Math.ceil((s.cooldowns[aid] - t) / 20)}s).`, 30);
    return;
  }
  if (s.surge > 0 && aid !== "focus" && aid !== "demorph") {
    notify(p, "§cThe animal is in control. You can't do that right now. Hold Sneak or use Focus.", 40);
    return;
  }
  if (s.hidden && aid !== "hide") unhide(p, s);
  const ok = HANDLERS[aid]?.(p, s, mid) !== false;
  if (!ok) return;
  s.cooldowns[aid] = t + a.cooldown * 20;
  safe(() => p.startItemCooldown(`morph_ab_${aid}`, a.cooldown * 20));
  if (aid !== "demorph") addMastery(p, mid, 3);
}

/** @param {any} p @param {number} range @param {(e: any) => boolean} [filter] */
function others(p, range, filter = (e) => true) {
  return creaturesNear(p, range).filter((n) => filter(n.e));
}

function pushAway(p, e, strength, up) {
  const v = towards(p.location, e.location);
  safe(() => e.applyKnockback({ x: v.x * strength, z: v.z * strength }, up));
}

function ring(p, radius, id) {
  const l = p.location;
  for (let i = 0; i < 24; i++) {
    const a = (i / 24) * Math.PI * 2;
    seeParticle(p, id, { x: l.x + Math.cos(a) * radius, y: l.y + 0.6, z: l.z + Math.sin(a) * radius });
  }
}

const MIMICS = [
  ["random.fuse", "a creeper about to explode"],
  ["mob.zombie.say", "a zombie"],
  ["mob.skeleton.say", "a skeleton"],
  ["mob.spider.say", "a spider"],
  ["mob.cat.meow", "a cat"],
  ["mob.wolf.bark", "a wolf"],
  ["mob.ghast.moan", "a ghast"],
  ["mob.witch.ambient", "a witch"],
  ["mob.villager.idle", "a villager"],
  ["mob.endermen.idle", "an enderman"],
  ["mob.cow.say", "a cow"],
  ["random.levelup", "someone leveling up"],
];

const SOFT = /stone|deepslate|cobble|dirt|grass_block|gravel|sand|tuff|andesite|diorite|granite|netherrack|clay|mud|calcite|podzol|mycelium|infested|end_stone|blackstone|basalt/;
const HARD = /bedrock|obsidian|reinforced|barrier|portal|_ore|chest|spawner|command|structure|glowstone|redstone|lodestone|chiseled|pressure_plate|button|stairs|slab|wall/;
const CROPS = /wheat|carrots|potatoes|beetroot|melon_stem|pumpkin_stem|sweet_berry|torchflower_crop|pitcher_crop|cocoa|nether_wart/;

/** @type {Record<string, (p: import("@minecraft/server").Player, s: any, mid: string) => (boolean|void)>} */
const HANDLERS = {
  demorph(p, s) {
    if (s.trapped && s.trapped === s.morph) {
      notify(p, "§cYou reach for your human shape and find nothing. You're trapped.");
      return false;
    }
    beginDemorph(p);
  },

  focus(p, s) {
    s.instinct = Math.max(0, s.instinct - 40);
    if (s.surge > 0) s.surge = Math.max(0, s.surge - 50);
    effect(p, "nausea", 80, 0);
    notify(p, `§bYou think of your name. ${pick(["Your home.", "Your friends.", "Your own two hands.", "Your bedroom ceiling.", "The sound of your own voice."])} The animal backs off.`, 70);
    sound(p, "beacon.ambient", 1, 1.6);
  },

  howl(p, s) {
    worldSound(p, "mob.wolf.whine", 3, 0.5);
    worldSound(p, "mob.wolf.growl", 2, 0.7);
    for (const n of others(p, 10, isMonster)) {
      effect(n.e, "weakness", 120, 0, true);
      pushAway(p, n.e, 0.6, 0.25);
    }
    for (const n of others(p, 16, (e) => e.typeId === "minecraft:wolf")) {
      const tame = safe(() => n.e.getComponent(EntityComponentTypes.Tameable));
      if (tame && /** @type {any} */ (tame).isTamed) {
        effect(n.e, "strength", 300, 0, true);
        effect(n.e, "speed", 300, 0, true);
      }
    }
    s.revealUntil = now() + 60;
    s.revealRange = 32;
    s.revealMonstersOnly = false;
    if (!isDay() && safe(() => world.getMoonPhase()) === MoonPhase.FullMoon) discover(p, "wolf", "moon_song");
    notify(p, "§fYour howl rolls across the land. Everything with a scent lights up.");
  },

  track(p, s) {
    const target = creaturesNear(p, 64).find((n) => n.d > 6);
    if (!target) {
      notify(p, "§7No fresh scents nearby.");
      return false;
    }
    s.trail = { id: target.e.id, until: now() + 240 };
    p.sendMessage(`§7§oYou catch the scent of a ${prettyType(target.e.typeId)}, ${Math.round(target.d)} blocks ${compass(p.location, target.e.location)}. Follow the trail.`);
  },

  purr(p) {
    worldSound(p, "mob.cat.purr", 1.5, 1);
    effect(p, "regeneration", 100, 0);
    for (const n of others(p, 6)) {
      const tame = safe(() => n.e.getComponent(EntityComponentTypes.Tameable));
      if (n.e.typeId === "minecraft:player" || (tame && /** @type {any} */ (tame).isTamed)) effect(n.e, "regeneration", 100, 0, true);
    }
    worldParticle(p.dimension, "minecraft:heart_particle", { ...p.location, y: p.location.y + 0.8 });
  },

  stalk(p, s) {
    s.stalkUntil = now() + 160;
    s.pounceMult = 2;
    worldSound(p, "mob.cat.hiss", 0.3, 1.4);
    notify(p, "§7You sink low. Quiet. Your next pounce will be brutal.");
  },

  hide(p, s) {
    if (s.hidden) {
      unhide(p, s);
      return false;
    }
    if (!p.isOnGround) {
      notify(p, "§7You need solid ground under you to freeze.");
      return false;
    }
    s.hidden = true;
    s.hidePos = { ...p.location };
    removeBody(s);
    notify(p, "§aYou freeze. Not a twitch. Predators can't find you until you move.", 60);
    if (others(p, 8, isMonster).length) discover(p, "rabbit", "statue");
  },

  thump(p, s) {
    worldSound(p, "mob.rabbit.hop", 2, 0.5);
    worldSound(p, "dig.grass", 2, 0.5);
    const mons = others(p, 24, isMonster);
    s.revealUntil = now() + 100;
    s.revealRange = 24;
    s.revealMonstersOnly = true;
    for (const n of others(p, 10, (e) => e.typeId === "minecraft:player")) effect(n.e, "speed", 100, 1, true);
    if (!mons.length) notify(p, "§aThump thump. Nothing dangerous within 24 blocks.");
    else
      p.sendMessage(
        "§6[Thump] §f" + mons.slice(0, 6).map((n) => `${prettyType(n.e.typeId)} (${Math.round(n.d)} ${compass(p.location, n.e.location)})`).join(", ")
      );
  },

  ram(p, s) {
    worldSound(p, "mob.goat.prepare_ram", 1, 1);
    effect(p, "slowness", 10, 2);
    later(10, () => {
      const f = flatLook(p);
      safe(() => p.applyKnockback({ x: f.x * 1.8, z: f.z * 1.8 }, 0.2));
      s.ramUntil = now() + 16;
      s.hitSet = new Set();
    });
  },

  scream(p, s, mid) {
    worldSound(p, "mob.goat.ambient.screamer", 4, 1);
    worldSound(p, "mob.goat.hurt.screamer", 3, 0.9);
    for (const n of others(p, 6)) pushAway(p, n.e, 0.9, 0.3);
    for (const n of others(p, 8, (e) => e.typeId === "minecraft:player")) effect(n.e, "nausea", 80, 0, true);
    discover(p, mid, "aaaah");
  },

  roar(p) {
    worldSound(p, "mob.polarbear.warning", 3, 0.8);
    worldParticle(p.dimension, "minecraft:knockback_roar_particle", { ...p.location, y: p.location.y + 1 });
    for (const n of others(p, 8)) {
      pushAway(p, n.e, 1.1, 0.4);
      effect(n.e, "slowness", 80, 1, true);
      effect(n.e, "weakness", 80, 0, true);
    }
  },

  maul(p) {
    if (!p.isOnGround) {
      notify(p, "§7You need to be on the ground to slam it.");
      return false;
    }
    worldSound(p, "random.anvil_land", 0.6, 0.5);
    worldSound(p, "mob.polarbear.warning", 2, 0.6);
    worldParticle(p.dimension, "minecraft:explosion_particle", p.location);
    for (const n of others(p, 3)) {
      safe(() => n.e.applyDamage(6, { cause: EntityDamageCause.entityAttack, damagingEntity: p }));
      pushAway(p, n.e, 0.5, 0.7);
    }
  },

  web(p, s, mid) {
    const hitEntity = safe(() => p.getEntitiesFromViewDirection({ maxDistance: 12 }))?.find((h) => !h.entity.typeId.startsWith("morph:"));
    let loc;
    if (hitEntity) {
      loc = hitEntity.entity.location;
      discover(p, mid, "webmaster");
    } else {
      const hit = safe(() => p.getBlockFromViewDirection({ maxDistance: 12 }));
      if (!hit) {
        notify(p, "§7Nothing to anchor a web to.");
        return false;
      }
      const b = hit.block;
      const off = { Up: [0, 1, 0], Down: [0, -1, 0], North: [0, 0, -1], South: [0, 0, 1], East: [1, 0, 0], West: [-1, 0, 0] }[hit.face] ?? [0, 1, 0];
      loc = { x: b.location.x + off[0], y: b.location.y + off[1], z: b.location.z + off[2] };
    }
    const block = blockAt(p.dimension, loc);
    if (!block || !block.isAir) {
      notify(p, "§7No room for a web there.");
      return false;
    }
    safe(() => block.setType("minecraft:web"));
    worldSound(p, "mob.spider.say", 1, 1.5);
    const dim = p.dimension;
    const at = { ...block.location };
    later(200, () => {
      const b2 = dim.getBlock(at);
      if (b2 && b2.typeId === "minecraft:web") b2.setType("minecraft:air");
    });
  },

  venom(p, s) {
    s.venomHits = 3;
    worldSound(p, "mob.spider.say", 1, 0.7);
    notify(p, "§2Venom wells up in your fangs. Next 3 bites will poison.");
  },

  burrow(p, s, mid) {
    const f = flatLook(p);
    const l = p.location;
    let dug = 0;
    for (let i = 1; i <= 5; i++) {
      let blocked = false;
      for (const dy of [0, 1]) {
        const b = blockAt(p.dimension, { x: l.x + f.x * i, y: l.y + dy + 0.1, z: l.z + f.z * i });
        if (!b || b.isAir || b.isLiquid) continue;
        if (HARD.test(b.typeId) || !SOFT.test(b.typeId)) {
          blocked = true;
          continue;
        }
        safe(() => b.setType("minecraft:air"));
        worldParticle(p.dimension, "minecraft:basic_smoke_particle", b.center());
        dug++;
      }
      if (blocked) break;
    }
    if (!dug) {
      notify(p, "§7Nothing soft enough to chew through.");
      return false;
    }
    worldSound(p, "mob.silverfish.step", 1, 0.8);
    worldSound(p, "dig.stone", 1, 1.2);
    if (bumpStat(p, "tunneled", dug) >= 25) discover(p, mid, "tunneler");
  },

  harden(p, s) {
    s.hardenUntil = now() + 100;
    effect(p, "resistance", 100, 3);
    worldSound(p, "random.anvil_land", 0.4, 1.8);
    notify(p, "§7You curl up into a hard little ball.");
  },

  mimic(p, s, mid) {
    const [snd, what] = pick(MIMICS);
    worldSound(p, snd, 1.5, 1);
    notify(p, `§aYou do your best impression of ${what}.`, 40);
    if (bumpStat(p, "mimic") >= 10) discover(p, mid, "copycat");
  },

  updraft(p, s) {
    if (s.stamina < 30) {
      notify(p, "§7Too tired. Land and rest your wings.");
      return false;
    }
    s.stamina -= 30;
    safe(() => p.applyKnockback({ x: 0, z: 0 }, 1.5));
    worldSound(p, "mob.parrot.fly", 2, 0.8);
    worldParticle(p.dimension, "minecraft:wind_explosion_emitter", p.location);
  },

  echo(p, s, mid) {
    const water = inWater(p);
    const range = mid === "dolphin" ? (water ? 40 : 12) : 28;
    worldSound(p, mid === "dolphin" ? "mob.dolphin.play" : "mob.bat.idle", 1, 1.8);
    for (const [r, delay] of [[4, 0], [9, 3], [15, 6]]) later(delay, () => ring(p, r, "minecraft:endrod"));
    s.revealUntil = now() + 90;
    s.revealRange = range;
    s.revealMonstersOnly = false;
    if (mid === "bat") {
      effect(p, "night_vision", 220, 0);
      if (p.location.y < 30 && !skyExposed(p)) discover(p, mid, "sonar");
    }
    if (mid === "dolphin" && water) discover(p, mid, "sonar_sweep");
    const count = creaturesNear(p, range).length;
    notify(p, `§bClick. The echoes come back: ${count} creature${count === 1 ? "" : "s"} within ${range} blocks.`);
  },

  roost(p, s, mid) {
    const above = blockAt(p.dimension, { ...p.location, y: p.location.y + 2.2 });
    const above2 = blockAt(p.dimension, { ...p.location, y: p.location.y + 3.2 });
    if (!isSolid(above) && !isSolid(above2)) {
      notify(p, "§7You need a ceiling right above you to hang from.");
      return false;
    }
    s.roosting = true;
    notify(p, "§aYou hook your feet into the rock and hang upside down. Jump or Sneak to let go.", 60);
    discover(p, mid, "upside_down");
  },

  sting(p, s) {
    s.stingArmed = true;
    worldSound(p, "mob.bee.aggressive", 1, 1);
    notify(p, "§6Your stinger is out. This is going to hurt you too.", 60);
  },

  pollinate(p, s, mid) {
    const l = p.location;
    let grown = 0;
    for (let x = -3; x <= 3; x++)
      for (let z = -3; z <= 3; z++)
        for (let y = -3; y <= 1; y++) {
          const b = blockAt(p.dimension, { x: l.x + x, y: l.y + y, z: l.z + z });
          if (!b || !CROPS.test(b.typeId)) continue;
          const perm = b.permutation;
          for (const key of ["growth", "age"]) {
            const v = safe(() => perm.getState(/** @type {any} */ (key)));
            if (typeof v !== "number") continue;
            for (const step of [2, 1]) {
              if (safe(() => (b.setPermutation(perm.withState(/** @type {any} */ (key), v + step)), true))) {
                grown++;
                worldParticle(p.dimension, "minecraft:crop_growth_emitter", b.center());
                break;
              }
            }
            break;
          }
        }
    worldSound(p, "mob.bee.pollinate", 1, 1);
    if (!grown) {
      notify(p, "§7No crops close enough to pollinate.");
      return false;
    }
    notify(p, `§aPollen drifts down. ${grown} plant${grown === 1 ? "" : "s"} grow.`);
    if (bumpStat(p, "pollinated", grown) >= 15) discover(p, mid, "busy_bee");
  },

  swoop(p, s) {
    const d = p.getViewDirection();
    const f = flatLook(p);
    safe(() => p.applyKnockback({ x: f.x * 2.1, z: f.z * 2.1 }, clamp(d.y * 2, -1.6, 0.4)));
    s.swoopUntil = now() + 24;
    s.hitSet = new Set();
    worldSound(p, "mob.phantom.swoop", 2, 1);
  },

  terror(p) {
    if (isDay() && p.dimension.id === "minecraft:overworld") {
      notify(p, "§7The sun is up. No one fears the dark in daylight.");
      return false;
    }
    worldSound(p, "mob.phantom.idle", 3, 0.5);
    for (const n of others(p, 12)) {
      effect(n.e, "blindness", 80, 0, true);
      effect(n.e, "slowness", 80, 1, true);
    }
  },

  breach(p, s, mid) {
    const below = blockAt(p.dimension, { ...p.location, y: p.location.y - 0.6 });
    if (!inWater(p) && !(below && below.typeId.includes("water"))) {
      notify(p, "§7You need water to launch from.");
      return false;
    }
    const f = flatLook(p);
    safe(() => p.applyKnockback({ x: f.x * 0.9, z: f.z * 0.9 }, 1.35));
    worldSound(p, "mob.dolphin.jump", 1.5, 1);
    worldParticle(p.dimension, "minecraft:water_splash_particle_manual", p.location);
    discover(p, mid, "breach");
  },

  gift(p) {
    worldSound(p, "mob.dolphin.play", 1.5, 1.2);
    let n = 0;
    for (const pl of p.dimension.getPlayers({ location: p.location, maxDistance: 10 })) {
      if (inWater(pl)) {
        effect(pl, "dolphins_grace", 400, 0, true);
        n++;
      }
    }
    notify(p, n ? `§bYou share the sea with ${n} swimmer${n === 1 ? "" : "s"}.` : "§7Nobody in the water to share it with.");
  },

  play_dead(p, s, mid) {
    s.playDeadUntil = now() + 100;
    effect(p, "regeneration", 100, 2);
    effect(p, "slowness", 100, 255);
    effect(p, "resistance", 100, 1);
    worldSound(p, "mob.axolotl.idle", 1, 0.6);
    notify(p, "§dYou go limp and float belly-up. Very convincing.", 60);
    if (others(p, 10, isMonster).length) discover(p, mid, "possum");
  },

  ambush(p, s) {
    s.ambushArmed = true;
    worldSound(p, "mob.axolotl.attack", 1, 0.8);
    notify(p, "§bYou go still and wait. Next bite is an ambush.");
  },
};

export function unhide(p, s) {
  if (!s.hidden) return;
  s.hidden = false;
  s.hidePos = null;
  spawnBody(p, s);
  notify(p, "§7You move. The spell is broken.");
}

// ------------------------------------------------------------------ movement every tick

/** Flight, climbing, pounces, dashes and roosting. */
export function tickMovement(p, s, t) {
  const m = MORPHS[s.morph ?? ""];
  if (!m) return;
  if (s.hidden && s.hidePos && dist(s.hidePos, p.location) > 0.4) unhide(p, s);

  if (m.move === "flyer") flight(p, s, m, t);
  if (m.move === "climber") climb(p, s, t);
  if (s.roosting) roost(p, s);

  if (t < s.pounceUntil) {
    if (m.pounce?.damage) {
      const hit = creaturesNear(p, 2.2)[0];
      if (hit) {
        s.pounceUntil = 0;
        const dmg = m.pounce.damage * s.pounceMult;
        safe(() => hit.e.applyDamage(dmg, { cause: EntityDamageCause.entityAttack, damagingEntity: p }));
        worldParticle(p.dimension, "minecraft:critical_hit_emitter", hit.e.location);
        worldSound(p, m.sounds.attack, 1, 1.1);
        s.pounceMult = 1;
      }
    }
    if (p.isOnGround && t > s.pounceUntil - 16) {
      if (s.leapStart && s.morph === "rabbit" && Math.hypot(p.location.x - s.leapStart.x, p.location.z - s.leapStart.z) > 7) discover(p, "rabbit", "leap_of_faith");
      s.pounceUntil = 0;
    }
  }

  if (t < s.ramUntil || t < s.swoopUntil) {
    const f = flatLook(p);
    for (const n of creaturesNear(p, 2)) {
      if (s.hitSet.has(n.e.id)) continue;
      s.hitSet.add(n.e.id);
      if (t < s.ramUntil) {
        safe(() => n.e.applyKnockback({ x: f.x * 2.4, z: f.z * 2.4 }, 0.6));
        safe(() => n.e.applyDamage(5, { cause: EntityDamageCause.entityAttack, damagingEntity: p }));
        worldSound(p, "mob.goat.ram_impact", 1.2, 1);
        discover(p, "goat", "headstrong");
      } else {
        safe(() => n.e.applyDamage(7, { cause: EntityDamageCause.entityAttack, damagingEntity: p }));
        safe(() => n.e.applyKnockback({ x: f.x, z: f.z }, 0.4));
        worldSound(p, "mob.phantom.bite", 1.2, 1);
        discover(p, "phantom", "night_terror");
        s.swoopUntil = 0;
      }
    }
  }
}

/** Sneak pressed then released on the ground: leap. */
export function releasePounce(p, s) {
  const m = MORPHS[s.morph ?? ""];
  if (!m?.pounce || s.surge > 0 || s.hidden || !p.isOnGround || now() < s.playDeadUntil) return;
  const held = now() - s.sneakStart;
  if (held < 8) return;
  const power = m.pounce.power * (0.55 + 0.45 * Math.min(1, (held - 8) / 20));
  const f = flatLook(p);
  safe(() => p.applyKnockback({ x: f.x * power, z: f.z * power }, m.pounce.up));
  s.pounceUntil = now() + 22;
  s.leapStart = { ...p.location };
  worldSound(p, m.sounds.attack, 0.6, 1.3);
}

function flight(p, s, m, t) {
  const f = m.fly;
  const wet = inWater(p);
  if (s.grounded) {
    s.flapQueued = false;
    return;
  }
  if (p.isOnGround || wet) {
    s.stamina = Math.min(f.stamina, s.stamina + 1.5);
    s.flapQueued = false;
    return;
  }
  const d = p.getViewDirection();
  const fl = flatLook(p);
  const v = p.getVelocity();
  if (s.flapQueued) {
    s.flapQueued = false;
    if (s.stamina >= f.cost && s.surge === 0) {
      s.stamina -= f.cost;
      safe(() => p.applyKnockback({ x: fl.x * f.flap, z: fl.z * f.flap }, f.up));
      worldSound(p, s.morph === "phantom" ? "mob.phantom.flap" : s.morph === "bat" ? "mob.bat.takeoff" : "mob.parrot.fly", 0.5, 1.1);
      if (s.morph === "parrot" && p.location.y > 200) discover(p, "parrot", "sky_high");
      return;
    }
    if (s.stamina < f.cost) notify(p, "§7Your wings burn. Glide for a bit.", 30);
  }
  if (f.hover && s.jumpHeld && s.stamina > 1) {
    s.stamina -= 0.6;
    if (t % 3 === 0) safe(() => p.applyKnockback({ x: fl.x * f.glide * 0.7, z: fl.z * f.glide * 0.7 }, 0.2));
    return;
  }
  if (s.sneakHeld && s.surge === 0) {
    clearEffect(p, "slow_falling");
    if (t % 4 === 0) safe(() => p.applyKnockback({ x: fl.x * f.glide * 1.3, z: fl.z * f.glide * 1.3 }, Math.min(-0.7, v.y)));
    return;
  }
  if (t % 10 === 0) effect(p, "slow_falling", 30, 0);
  if (t % 4 === 0 && s.surge === 0) {
    const sink = clamp(d.y * f.glide * 1.5, -0.9, -0.05);
    safe(() => p.applyKnockback({ x: fl.x * f.glide, z: fl.z * f.glide }, v.y > 0 ? v.y : sink));
  }
  s.stamina = Math.min(f.stamina, s.stamina + 0.25);
}

function climb(p, s, t) {
  const wall = wallAhead(p);
  if (!wall) {
    if (p.isOnGround) s.climbStartY = null;
    return;
  }
  const forward = safe(() => p.inputInfo.getMovementVector().y) ?? 0;
  if (s.jumpHeld || forward > 0.4) {
    if (s.climbStartY === null) s.climbStartY = p.location.y;
    safe(() => p.applyKnockback({ x: 0, z: 0 }, 0.22));
    if (t % 6 === 0) worldSound(p, "mob.spider.step", 0.3, 1.2);
    if (p.location.y - s.climbStartY >= 10) discover(p, "spider", "wall_crawler");
  } else if (s.sneakHeld && !p.isOnGround) {
    safe(() => p.applyKnockback({ x: 0, z: 0 }, 0.0));
  }
}

function roost(p, s) {
  const above = blockAt(p.dimension, { ...p.location, y: p.location.y + 2.2 });
  const above2 = blockAt(p.dimension, { ...p.location, y: p.location.y + 3.2 });
  if (!isSolid(above) && !isSolid(above2)) {
    s.roosting = false;
    return;
  }
  effect(p, "levitation", 10, 0);
  effect(p, "slowness", 10, 6);
  effect(p, "regeneration", 30, 1);
  s.instinct = Math.max(0, s.instinct - 0.4);
  s.stamina = Math.min(MORPHS[s.morph].fly?.stamina ?? 100, s.stamina + 2);
}

export function stopRoost(p, s) {
  if (!s.roosting) return;
  s.roosting = false;
  clearEffect(p, "levitation");
  clearEffect(p, "slowness");
}

// ------------------------------------------------------------------ melee

/** Extra effects when a morphed player hits something. */
export function onMorphHit(p, s, target) {
  const m = MORPHS[s.morph ?? ""];
  if (!m) return;
  if (s.hidden) unhide(p, s);
  worldSound(p, m.sounds.attack, 0.8, 1);
  if (m.onHit?.knockback) {
    const f = flatLook(p);
    safe(() => target.applyKnockback({ x: f.x * m.onHit.knockback, z: f.z * m.onHit.knockback }, 0.35));
  }
  if (s.venomHits > 0) {
    s.venomHits--;
    effect(target, "poison", 100, 1, true);
  }
  if (s.stingArmed) {
    s.stingArmed = false;
    effect(target, "poison", 200, 2, true);
    const h = health(p);
    if (h) hurtRaw(p, Math.max(0, h.currentValue / 2));
    effect(p, "wither", 60, 0);
    notify(p, "§cThe stinger tears free. Pain floods through you. You'll survive. Probably.", 70);
    discover(p, "bee", "last_resort");
  }
  if (s.ambushArmed) {
    s.ambushArmed = false;
    const water = inWater(p);
    const bonus = water ? 6 : 3;
    hurtRaw(target, bonus);
    effect(target, "slowness", 80, water ? 2 : 1, true);
    worldParticle(p.dimension, "minecraft:critical_hit_emitter", target.location);
  }
}
