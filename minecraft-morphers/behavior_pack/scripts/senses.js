import { BlockVolume } from "@minecraft/server";
import {
  MORPHS, now, pick, safe, dist, effect, clearEffect, sound, worldSound, seeParticle, isMonster, isDay, isRaining,
  skyExposed, inWater, blockAt, relativeSide, compass, prettyType, addHunger, hurtRaw,
} from "./util.js";
import { discover } from "./state.js";
import { notify } from "./morph.js";
import { nearestThreat } from "./instinct.js";

const FLOWERS = ["minecraft:dandelion", "minecraft:poppy", "minecraft:blue_orchid", "minecraft:allium", "minecraft:azure_bluet", "minecraft:red_tulip", "minecraft:orange_tulip", "minecraft:white_tulip", "minecraft:pink_tulip", "minecraft:oxeye_daisy", "minecraft:cornflower", "minecraft:lily_of_the_valley", "minecraft:sunflower", "minecraft:lilac", "minecraft:rose_bush", "minecraft:peony", "minecraft:pink_petals", "minecraft:torchflower"];
const HOT = /sand|terracotta|sandstone|red_sand|magma/;

function scanBlocks(player, radius, dy, types, max) {
  const l = player.location;
  const from = { x: Math.floor(l.x) - radius, y: Math.floor(l.y) - dy, z: Math.floor(l.z) - radius };
  const to = { x: Math.floor(l.x) + radius, y: Math.floor(l.y) + dy, z: Math.floor(l.z) + radius };
  const out = [];
  safe(() => {
    const vol = player.dimension.getBlocks(new BlockVolume(from, to), { includeTypes: types }, false);
    for (const loc of vol.getBlockLocationIterator()) {
      out.push({ x: loc.x + 0.5, y: loc.y + 0.5, z: loc.z + 0.5 });
      if (out.length >= max) break;
    }
  });
  return out;
}

/** The animal's way of seeing the world. Runs twice a second. */
export function tickSenses(player, s, cache, t) {
  const m = MORPHS[s.morph ?? ""];
  if (!m) return;
  const near = cache.near;

  // Echolocation / howl / thump reveal: outline creatures for a while.
  if (t < s.revealUntil) {
    for (const n of near) {
      if (n.d > s.revealRange) continue;
      if (s.revealMonstersOnly && !isMonster(n.e)) continue;
      const l = n.e.location;
      seeParticle(player, "minecraft:endrod", { x: l.x, y: l.y + 1.2, z: l.z });
      seeParticle(player, isMonster(n.e) ? "minecraft:basic_flame_particle" : "minecraft:villager_happy", { x: l.x, y: l.y + 0.4, z: l.z });
    }
  }

  // A scent trail toward a tracked creature.
  if (s.trail && t < s.trail.until) {
    const target = cache.byId(s.trail.id);
    if (target) {
      const a = player.location, b = target.location;
      const d = dist(a, b);
      const steps = Math.min(16, Math.floor(d / 1.5));
      for (let i = 1; i <= steps; i++) {
        const k = i / (d / 1.5);
        seeParticle(player, "minecraft:villager_happy", { x: a.x + (b.x - a.x) * k, y: a.y + 0.3 + (b.y - a.y) * k, z: a.z + (b.z - a.z) * k });
      }
    }
  } else s.trail = null;

  for (const sense of m.senses) {
    if (sense === "scent" && t % 20 === 0) {
      const prey = m.instinct.targets;
      for (const n of near.slice(0, 14)) {
        if (n.d > 24) continue;
        const l = n.e.location;
        const id = prey.includes(n.e.typeId) ? "minecraft:villager_happy" : isMonster(n.e) ? "minecraft:basic_flame_particle" : "minecraft:note_particle";
        seeParticle(player, id, { x: l.x, y: l.y + 0.3, z: l.z });
      }
    }
    if (sense === "tremor") {
      for (const n of near.slice(0, 14)) {
        if (n.d > 14) continue;
        const v = safe(() => n.e.getVelocity());
        if (v && Math.hypot(v.x, v.z) > 0.04) seeParticle(player, "minecraft:sculk_charge_pop_particle", n.e.location);
      }
    }
    if (sense === "danger" && t >= s.nextDanger) {
      const threat = nearestThreat(player, near, { ...m.instinct, range: 16 });
      if (threat && threat.d < 16) {
        const side = relativeSide(player, threat.e.location);
        const close = threat.d < 6;
        notify(player, `${close ? "§c§l!!" : "§6!"} §f${cap(prettyType(threat.e.typeId))} ${side}, ${Math.round(threat.d)} blocks`, 30);
        if (close) sound(player, "note.hat", 0.6, 1.8);
        s.nextDanger = t + (close ? 30 : 70);
      }
    }
    if (sense === "flowers" && t % 40 === 0) {
      s.flowerSpots = scanBlocks(player, 8, 3, FLOWERS, 24);
      for (const f of s.flowerSpots.slice(0, 12)) seeParticle(player, "minecraft:villager_happy", { ...f, y: f.y + 0.6 });
    }
  }
  if (m.env.includes("jukebox") && t % 40 === 0) s.nearJukebox = scanBlocks(player, 6, 3, ["minecraft:jukebox"], 1).length > 0;

  // Ambient thoughts: the animal mind talking, sometimes pointing at real things.
  if (t >= s.nextThought) {
    s.nextThought = t + 900 + Math.floor(Math.random() * 900);
    const prey = near.find((n) => m.instinct.targets.includes(n.e.typeId) && n.d > 6);
    if (prey && Math.random() < 0.6) {
      const verb = m.senses.includes("scent") ? "smell" : m.senses.includes("tremor") ? "feel" : "sense";
      player.sendMessage(`§7§oYou ${verb} a ${prettyType(prey.e.typeId)} to the ${compass(player.location, prey.e.location)}, maybe ${Math.round(prey.d)} blocks away.`);
    } else player.sendMessage(`§7§o${pick(m.thoughts)}`);
  }
}

function cap(text) {
  return text.charAt(0).toUpperCase() + text.slice(1);
}

/** Strengths and weaknesses that come from the world around you. Runs twice a second. */
export function tickEnvironment(player, s, cache, t) {
  const mid = s.morph;
  const m = MORPHS[mid ?? ""];
  if (!m || !mid) return;
  const wet = inWater(player);
  const exposed = skyExposed(player);
  const dayOut = isDay() && exposed;
  const loc = player.location;

  // Cats and others who never take fall damage get a soft landing.
  const v = player.getVelocity();
  if (!player.isOnGround && s.airStartY === null) s.airStartY = loc.y;
  if (player.isOnGround || wet) {
    if (s.airStartY !== null && mid === "cat" && s.airStartY - loc.y > 12) discover(player, "cat", "nine_lives");
    s.airStartY = null;
  }
  if (m.noFall && v.y < -0.7 && m.move !== "flyer") effect(player, "slow_falling", 10, 0);

  for (const env of m.env) {
    switch (env) {
      case "wet_fur":
        if (s.wasInWater && !wet) s.wetFur = 8;
        if (s.wetFur > 0) {
          s.wetFur--;
          effect(player, "slowness", 20, 0);
          if (s.wetFur === 0) {
            worldSound(player, "mob.wolf.shake", 1, 1);
            seeParticle(player, "minecraft:water_splash_particle", { ...loc, y: loc.y + 0.5 });
            notify(player, "§7You shake yourself dry. Water goes everywhere.");
          }
        }
        break;
      case "hydrophobia":
        if (wet) {
          effect(player, "slowness", 20, 1);
          if (t % 40 === 0) notify(player, "§cWater! Get out, get out, get out!");
          discover(player, "cat", "hydrophobia");
        }
        break;
      case "mountain":
        if (loc.y > 150) discover(player, "goat", "summit");
        break;
      case "heat": {
        const below = blockAt(player.dimension, { ...loc, y: loc.y - 0.5 });
        const hot = player.dimension.id === "minecraft:nether" || (!!below && HOT.test(below.typeId));
        if (hot) {
          effect(player, "slowness", 30, 0);
          if (t % 200 === 0) addHunger(player, -1);
          if (t % 100 === 0) notify(player, "§6It's way too hot. Your thick fur is cooking you.");
          discover(player, "polar_bear", "heatstroke");
        }
        break;
      }
      case "strong_swimmer":
        if (wet) discover(player, "polar_bear", "ice_swimmer");
        break;
      case "hungry":
        if (t % 300 === 0) addHunger(player, -1);
        break;
      case "underground":
        if (loc.y <= 0) discover(player, "silverfish", "deep_dark");
        break;
      case "daylight_blind":
        if (dayOut) {
          if (t % 80 === 0) notify(player, "§eThe light! Your eyes can't take it.");
          discover(player, "bat", "too_bright");
        }
        break;
      case "rain_grounded": {
        const soaked = isRaining() && exposed;
        if (soaked && !s.grounded) {
          notify(player, "§9Rain! Your wings are soaked. You can't fly.", 80);
          discover(player, "bee", "grounded");
        }
        s.grounded = soaked;
        break;
      }
      case "sunburn":
        if (dayOut && !wet && !isRaining()) {
          safe(() => player.setOnFire(3, true));
          if (t % 60 === 0) notify(player, "§6The sun! You're burning!");
          discover(player, "phantom", "sunburnt");
        }
        if (!isDay() && loc.y > 120 && !player.isOnGround) discover(player, "phantom", "insomniac");
        break;
      case "dries_out_fast":
      case "dries_out_slow": {
        const limit = env === "dries_out_fast" ? 20 : 90;
        if (wet || (isRaining() && exposed)) s.dry = 0;
        else s.dry += 0.5;
        if (s.dry > limit) {
          if (t % 40 === 0) {
            hurtRaw(player, 1);
            notify(player, "§cYou're drying out! Find water!");
          }
          discover(player, mid, mid === "dolphin" ? "beached" : "amphibian");
        } else if (s.dry > limit * 0.6 && t % 100 === 0) notify(player, "§eYour skin is getting dry and tight.");
        break;
      }
    }
  }
  if (mid === "goat" && Math.random() < 0.004) {
    worldSound(player, "mob.goat.ambient.screamer", 1.2, 1);
    notify(player, "§7You scream. You didn't mean to.");
  }
  if (Math.random() < 0.02) worldSound(player, m.sounds.ambient, 0.6, 1);
  s.wasInWater = wet;
}

/** Cleans up a bat's sight when it leaves daylight. */
export function fixSight(player, m) {
  if (m.env.includes("daylight_blind") && !(isDay() && skyExposed(player))) clearEffect(player, "blindness");
}
