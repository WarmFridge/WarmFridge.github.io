import { EntityDamageCause } from "@minecraft/server";
import {
  MORPHS, now, clamp, pick, safe, dist, towards, yawTo, flatLook, effect, heal, sound, worldSound,
  seeParticle, creaturesNear, isMonster, isDay, skyExposed, inWater, wallAhead, prettyType,
} from "./util.js";
import { getState, masteryLevel, instinctMult, addMastery, discover, limitTicks } from "./state.js";
import { notify } from "./morph.js";

const SATISFIED = {
  hunt: ["The hunger fades. The animal is satisfied. Part of you enjoyed that, and that scares you a little.", "It's over. You feel warm and strong, and slightly sick about why."],
  flee: ["You got away. Your heart slows down. The animal trusts you a little more.", "Safe. For now. The fear drains out of you."],
  berserk: ["The rage burns out. You stand there breathing hard.", "Red fades from the edges of your vision."],
  charge: ["Your head rings. That felt amazing.", "The urge is gone. Whatever was in front of you is not."],
  frolic: ["That was the most fun you've had in your life. The dolphin agrees.", "You float, grinning, completely happy."],
  dance: ["You can't believe you just did that. You'd do it again.", "The music fades and so does the urge to bob your head."],
  flower: ["Nectar. Oh, nectar. Everything is wonderful.", "The flower gives you exactly what you needed."],
  scurry: ["The panic switches off as suddenly as it started.", "Still. Calm. Safe in a crack somewhere."],
  seek_dark: ["Shadow. Blessed, cool shadow.", "The glare is gone and the panic goes with it."],
};

const TAKEOVER = {
  hunt: "takes over. It wants that",
  flee: "panics and bolts from the",
  berserk: "goes berserk at the",
  charge: "lowers its head and charges",
  frolic: "can't stop playing",
  dance: "hears music and has to dance",
  flower: "smells a flower and flies to it",
  scurry: "scurries in blind panic",
  seek_dark: "flees the light",
};

/** Instinct rises with the animal's triggers. Called twice a second (dt = 0.5s). */
export function tickInstinct(player, s, cache) {
  const mid = s.morph;
  if (!mid || s.surge > 0) return;
  const m = MORPHS[mid];
  const ins = m.instinct;
  const dt = 0.5;
  let gain = 0;
  const near = cache.near;
  const wet = inWater(player);
  const dayOut = isDay() && skyExposed(player);

  switch (ins.type) {
    case "hunt": {
      if (mid === "phantom" && isDay()) break;
      if (mid === "axolotl" && !wet) break;
      const prey = near.find((n) => ins.targets.includes(n.e.typeId) && n.d <= ins.range);
      if (prey) gain += ins.rate * (1.2 - prey.d / ins.range);
      break;
    }
    case "flee": {
      const t = nearestThreat(player, near, ins, 1);
      if (t) gain += ins.rate * (1.2 - t.d / ins.range);
      if (s.nearJukebox) gain += 10;
      break;
    }
    case "berserk":
      if (near.some((n) => n.d <= ins.range && isMonster(n.e))) gain += ins.rate;
      break;
    case "charge":
      gain += ins.rate;
      if (near.some((n) => n.d < 6 && Math.abs(relYaw(player, n.e.location)) < 40)) gain += 4;
      break;
    case "frolic":
      if (wet) gain += ins.rate;
      break;
    case "flower": {
      const f = nearestFlower(player, s);
      if (f && f.d <= ins.range) gain += ins.rate * (1.2 - f.d / ins.range);
      break;
    }
    case "scurry":
      if (dayOut) gain += 6;
      break;
    case "seek_dark":
      if (dayOut) gain += ins.rate;
      break;
  }
  if (m.env.includes("hydrophobia") && wet) gain += 8;

  if (gain > 0) {
    const lvl = masteryLevel(player, mid);
    const late = !s.trapped && s.elapsed / limitTicks() > 0.75 ? 1.5 : 1;
    const trapped = s.trapped ? 1.3 : 1;
    s.instinct = clamp(s.instinct + gain * dt * instinctMult(lvl) * late * trapped, 0, 100);
  } else {
    s.instinct = clamp(s.instinct - 4 * dt, 0, 100);
  }
  if (s.instinct >= 100 && !s.hidden && !s.roosting && now() >= s.playDeadUntil) startSurge(player, s, cache);
}

/** Pain feeds the animal mind. */
export function painSpike(s, amount) {
  if (!s.morph || s.surge > 0) return;
  const t = MORPHS[s.morph].instinct.type;
  const k = t === "berserk" || t === "scurry" ? 7 : t === "flee" ? 4 : 1.5;
  s.instinct = clamp(s.instinct + amount * k, 0, 100);
}

function relYaw(player, loc) {
  return ((yawTo(player.location, loc) - player.getRotation().y + 540) % 360) - 180;
}

export function nearestThreat(player, near, ins, scale = 1) {
  return near.find(
    (n) => n.d <= ins.range * scale && (ins.targets.includes(n.e.typeId) || isMonster(n.e)) && !(n.e.typeId === "minecraft:player" && player.id === n.e.id)
  );
}

export function nearestFlower(player, s) {
  let best;
  for (const f of s.flowerSpots) {
    const d = dist(f, player.location);
    if (!best || d < best.d) best = { loc: f, d };
  }
  return best;
}

function startSurge(player, s, cache) {
  const m = MORPHS[s.morph];
  const ins = m.instinct;
  let kind = ins.type;
  let target = null;
  const near = cache.near;

  if (kind === "flee" && s.nearJukebox) kind = "dance";
  if (kind === "hunt") {
    const prey = near.find((n) => ins.targets.includes(n.e.typeId) && n.d <= ins.range * 1.4);
    if (!prey) return void (s.instinct = 85);
    target = prey.e.id;
  } else if (kind === "flee") {
    const t = nearestThreat(player, near, ins, 1.4);
    if (!t) return void (s.instinct = 75);
    target = t.e.id;
  } else if (kind === "berserk") {
    const attacker = s.lastAttacker && near.find((n) => n.e.id === s.lastAttacker && n.d < 16);
    const mon = attacker ?? near.find((n) => n.d < 12 && isMonster(n.e));
    if (!mon) return void (s.instinct = 75);
    target = mon.e.id;
  } else if (kind === "frolic") {
    if (!inWater(player)) return void (s.instinct = 95);
  } else if (kind === "flower") {
    const f = nearestFlower(player, s);
    if (!f) return void (s.instinct = 75);
    target = f.loc;
  }
  const lvl = masteryLevel(player, s.morph);
  s.surge = s.surgeMax = 100 - (lvl - 1) * 10;
  s.surgeKind = kind;
  s.surgeTarget = target;
  s.resistTicks = 0;
  const f = flatLook(player);
  s.surgeDir = { x: f.x, z: f.z };
  s.roosting = false;
  const what = typeof target === "string" ? prettyType(safe(() => cache.byId(target)?.typeId) ?? "") : "";
  const desc = kind === "hunt" || kind === "flee" || kind === "berserk" ? `${TAKEOVER[kind]} ${what}` : TAKEOVER[kind];
  safe(() =>
    player.onScreenDisplay.setTitle(`§4§l${ins.name.toUpperCase()}`, {
      subtitle: `§cThe ${m.name.toLowerCase()} ${desc}! §7Hold Sneak to fight it.`,
      fadeInDuration: 2,
      stayDuration: 40,
      fadeOutDuration: 10,
    })
  );
  sound(player, "mob.warden.heartbeat", 1.5, 1.3);
  worldSound(player, m.sounds.attack, 1, 1);
  safe(() => player.runCommand("camerashake add @s 0.5 1.2 rotational"));
}

/** Runs every 5 ticks during a surge: the animal is driving. */
export function tickSurge(player, s) {
  const m = MORPHS[s.morph ?? ""];
  if (!m) return;
  const t = now();
  const loc = player.location;
  const flyer = m.move === "flyer";
  const ground = player.isOnGround;
  const target = typeof s.surgeTarget === "string" ? safe(() => (s.surgeTarget ? player.dimension.getEntities({ location: loc, maxDistance: 40 }).find((e) => e.id === s.surgeTarget) : undefined)) : undefined;

  switch (s.surgeKind) {
    case "hunt":
    case "berserk": {
      if (!target) return endSurge(player, s, false);
      const v = towards(loc, target.location);
      face(player, target.location);
      if (s.surgeKind === "berserk") effect(player, "strength", 20, 1);
      if (v.d > 1.8) {
        const up = flyer ? clamp(v.y / Math.max(v.d, 1), -0.6, 0.5) : ground && (v.y > 0.6 || wallAhead(player)) ? 0.42 : player.getVelocity().y;
        safe(() => player.applyKnockback({ x: v.x * 0.5, z: v.z * 0.5 }, up));
      } else if (t % 10 === 0) {
        safe(() => target.applyDamage(s.surgeKind === "berserk" ? 5 : 3, { cause: EntityDamageCause.entityAttack, damagingEntity: player }));
        worldSound(player, m.sounds.attack, 1, 1);
      }
      break;
    }
    case "flee": {
      if (!target) return endSurge(player, s, true);
      const v = towards(target.location, loc);
      if (v.d > 18) return endSurge(player, s, true);
      face(player, { x: loc.x + v.x, y: loc.y, z: loc.z + v.z });
      const up = flyer ? 0.35 : ground ? 0.38 : player.getVelocity().y;
      safe(() => player.applyKnockback({ x: v.x * 0.6, z: v.z * 0.6 }, up));
      break;
    }
    case "charge": {
      const d = s.surgeDir;
      face(player, { x: loc.x + d.x, y: loc.y, z: loc.z + d.z });
      if (wallAhead(player) && t % 10 === 0 && s.surge < s.surgeMax - 10) {
        notify(player, "§eYou headbutt the wall. Ow. Worth it.");
        safe(() => player.applyDamage(1));
        worldSound(player, "mob.goat.ram_impact", 1, 0.8);
        return endSurge(player, s, true);
      }
      safe(() => player.applyKnockback({ x: d.x * 0.65, z: d.z * 0.65 }, ground ? 0.1 : player.getVelocity().y));
      for (const n of creaturesNear(player, 1.8)) {
        safe(() => n.e.applyKnockback({ x: d.x * 1.8, z: d.z * 1.8 }, 0.5));
        safe(() => n.e.applyDamage(3, { cause: EntityDamageCause.entityAttack, damagingEntity: player }));
        worldSound(player, "mob.goat.ram_impact", 1, 1);
      }
      break;
    }
    case "frolic": {
      if (t % 20 === 0 && (inWater(player) || player.getVelocity().y < 0)) {
        const f = flatLook(player);
        if (inWater(player)) {
          safe(() => player.applyKnockback({ x: f.x * 0.6, z: f.z * 0.6 }, 1.0));
          worldSound(player, "mob.dolphin.jump", 1, 1);
          seeParticle(player, "minecraft:water_splash_particle", loc);
        }
      }
      break;
    }
    case "dance": {
      const r = player.getRotation();
      safe(() => player.setRotation({ x: r.x, y: r.y + 45 }));
      if (ground && t % 10 === 0) safe(() => player.applyKnockback({ x: 0, z: 0 }, 0.3));
      seeParticle(player, "minecraft:note_particle", { x: loc.x, y: loc.y + 1.5, z: loc.z });
      if (s.surge <= 10) discover(player, "parrot", "dance_party");
      break;
    }
    case "flower": {
      const f = s.surgeTarget;
      if (!f || typeof f !== "object") return endSurge(player, s, false);
      const v = towards(loc, f);
      if (v.d < 1.6) {
        effect(player, "regeneration", 120, 1);
        seeParticle(player, "minecraft:villager_happy", f);
        sound(player, "mob.bee.pollinate", 1, 1);
        return endSurge(player, s, true);
      }
      face(player, f);
      safe(() => player.applyKnockback({ x: v.x * 0.45, z: v.z * 0.45 }, clamp(v.y / Math.max(v.d, 1) + 0.1, -0.4, 0.4)));
      break;
    }
    case "scurry":
      if (t % 10 === 0) {
        const a = Math.random() * Math.PI * 2;
        const d = { x: Math.cos(a), z: Math.sin(a) };
        face(player, { x: loc.x + d.x, y: loc.y, z: loc.z + d.z });
        safe(() => player.applyKnockback({ x: d.x * 0.7, z: d.z * 0.7 }, ground ? 0.2 : player.getVelocity().y));
        worldSound(player, "mob.silverfish.step", 1, 1.4);
      }
      break;
    case "seek_dark": {
      if (!(isDay() && skyExposed(player))) return endSurge(player, s, true);
      const a = Math.random() * Math.PI * 2;
      safe(() => player.applyKnockback({ x: Math.cos(a) * 0.5, z: Math.sin(a) * 0.5 }, 0.25 + Math.random() * 0.3));
      break;
    }
  }

  // The player fights back by holding Sneak.
  s.surge -= 5;
  if (s.sneakHeld) {
    s.surge -= 5;
    s.resistTicks += 5;
  }
  if (s.surge <= 0) {
    const fought = s.resistTicks >= s.surgeMax * 0.4;
    if (s.surgeKind === "frolic" || s.surgeKind === "dance") return endSurge(player, s, true);
    endSurge(player, s, false, fought);
  }
}

function face(player, loc) {
  const r = player.getRotation();
  safe(() => player.setRotation({ x: r.x, y: yawTo(player.location, loc) }));
}

/** Ends a surge. Satisfying the animal rewards you; fighting it off makes you stronger. */
export function endSurge(player, s, satisfied, fought = false) {
  const mid = s.morph;
  const kind = s.surgeKind ?? "hunt";
  s.surge = 0;
  s.surgeKind = null;
  s.surgeTarget = null;
  if (!mid) return;
  if (satisfied) {
    s.instinct = 0;
    heal(player, 6);
    if (kind === "frolic") effect(player, "dolphins_grace", 400, 0);
    addMastery(player, mid, 15);
    notify(player, `§a${pick(SATISFIED[kind] ?? SATISFIED.hunt)}`, 80);
    sound(player, "random.orb", 0.6, 1.2);
  } else if (fought) {
    s.instinct = 30;
    addMastery(player, mid, 12);
    notify(player, "§bYou force the animal back down. You're still in charge here.", 80);
    sound(player, "beacon.power", 0.6, 1.5);
  } else {
    s.instinct = 45;
    notify(player, "§7The urge fades. For now.", 60);
  }
}
