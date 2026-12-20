import { world, system, GameMode, EntityComponentTypes } from "@minecraft/server";
import { CATALOG } from "./catalog.js";

export const MORPHS = CATALOG.morphs;
export const ABILITIES = CATALOG.abilities;

/** vanilla type id -> morph id */
export const MORPH_BY_TYPE = Object.fromEntries(Object.entries(MORPHS).map(([id, m]) => [m.type, id]));

export const CUBE = "morph:morph_cube";
export const PAW = "morph:paw";
export const ABILITY_PREFIX = "morph:ab_";
export const BODY_PREFIX = "morph:body_";
export const PILE = "morph:gear_pile";

export const now = () => system.currentTick;
export const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
export const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];

/** @param {import("@minecraft/server").Vector3} a @param {import("@minecraft/server").Vector3} b */
export function dist(a, b) {
  return Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);
}

/** Horizontal unit vector of where the entity is looking. */
export function flatLook(entity) {
  const d = entity.getViewDirection();
  const l = Math.hypot(d.x, d.z) || 1;
  return { x: d.x / l, z: d.z / l, y: d.y };
}

/** Unit vector from a to b on the horizontal plane, plus the full distance. */
export function towards(a, b) {
  const dx = b.x - a.x, dz = b.z - a.z, dy = b.y - a.y;
  const l = Math.hypot(dx, dz) || 1;
  return { x: dx / l, z: dz / l, y: dy, d: Math.hypot(dx, dy, dz) };
}

/** Yaw (degrees, Minecraft convention) that faces from a towards b. */
export function yawTo(a, b) {
  return (Math.atan2(-(b.x - a.x), b.z - a.z) * 180) / Math.PI;
}

const COMPASS = ["south", "south-west", "west", "north-west", "north", "north-east", "east", "south-east"];
export function compass(a, b) {
  const yaw = (yawTo(a, b) + 360 + 22.5) % 360;
  return COMPASS[Math.floor(yaw / 45)];
}

/** Where b is relative to where the player faces: ahead, right, behind, left. */
export function relativeSide(player, b) {
  const rel = ((yawTo(player.location, b) - player.getRotation().y + 540) % 360) - 180;
  if (Math.abs(rel) < 45) return "ahead";
  if (Math.abs(rel) > 135) return "behind you";
  return rel > 0 ? "to your left" : "to your right";
}

export function prettyType(typeId) {
  const map = { "minecraft:villager_v2": "villager", "minecraft:tropicalfish": "tropical fish", "minecraft:zombie_villager_v2": "zombie villager", "minecraft:evocation_illager": "evoker", "minecraft:polar_bear": "polar bear" };
  if (map[typeId]) return map[typeId];
  return typeId.replace(/^[a-z_]+:/, "").replace(/_/g, " ");
}

export function bar(value, max, len = 10, on = "§a", off = "§8") {
  const n = clamp(Math.round((value / max) * len), 0, len);
  return on + "|".repeat(n) + off + "|".repeat(len - n);
}

export function fmtTime(ticks) {
  const s = Math.max(0, Math.ceil(ticks / 20));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
}

export function safe(fn) {
  try {
    return fn();
  } catch (e) {
    return undefined;
  }
}

export function getEntity(id) {
  if (!id) return undefined;
  const e = safe(() => world.getEntity(id));
  return e && e.isValid ? e : undefined;
}

export function effect(entity, name, ticks, amp = 0, particles = false) {
  safe(() => entity.addEffect(name, Math.floor(ticks), { amplifier: amp, showParticles: particles }));
}

export function clearEffect(entity, name) {
  safe(() => entity.removeEffect(name));
}

export function sound(player, id, volume = 1, pitch = 1) {
  safe(() => player.playSound(id, { volume, pitch }));
}

/** A sound everyone nearby hears. */
export function worldSound(entity, id, volume = 1, pitch = 1) {
  safe(() => entity.dimension.playSound(id, entity.location, { volume, pitch }));
}

/** A particle only this player sees. */
export function seeParticle(player, id, loc) {
  safe(() => player.spawnParticle(id, loc));
}

export function worldParticle(dimension, id, loc) {
  safe(() => dimension.spawnParticle(id, loc));
}

export function health(entity) {
  return /** @type {import("@minecraft/server").EntityHealthComponent | undefined} */ (
    safe(() => entity.getComponent(EntityComponentTypes.Health))
  );
}

export function heal(entity, amount) {
  const h = health(entity);
  if (h) safe(() => h.setCurrentValue(Math.min(h.effectiveMax, h.currentValue + amount)));
}

/** Directly removes health (ignores armor and hurt cooldowns). Kills if it runs out. */
export function hurtRaw(entity, amount) {
  const h = health(entity);
  if (!h) return;
  const next = h.currentValue - amount;
  if (next <= 0) safe(() => entity.kill());
  else safe(() => h.setCurrentValue(next));
}

export function isCreative(player) {
  const mode = safe(() => player.getGameMode());
  return mode === GameMode.Creative || mode === GameMode.Spectator;
}

function hungerComp(player) {
  return /** @type {import("@minecraft/server").EntityAttributeComponent | undefined} */ (
    safe(() => player.getComponent("minecraft:player.hunger"))
  );
}

export function hunger(player) {
  return hungerComp(player)?.currentValue ?? 20;
}

export function addHunger(player, delta) {
  if (isCreative(player)) return;
  const h = hungerComp(player);
  if (h) safe(() => h.setCurrentValue(clamp(h.currentValue + delta, 0, 20)));
}

export function isDay() {
  const t = world.getTimeOfDay();
  return t < 12542 || t > 23460;
}

const weather = { raining: false };
export function setRaining(v) {
  weather.raining = v;
}
export function isRaining() {
  return weather.raining;
}

/** True when nothing but sky is above the entity. */
export function skyExposed(entity) {
  if (entity.dimension.id !== "minecraft:overworld") return false;
  const loc = entity.location;
  const top = safe(() => entity.dimension.getTopmostBlock({ x: loc.x, z: loc.z }));
  if (!top) return true;
  return loc.y >= top.location.y + 0.9;
}

const PASSABLE = /air|grass|fern|flower|tulip|poppy|dandelion|orchid|allium|bluet|daisy|lily|rose|bush|sapling|vine|torch|button|rail|carpet|snow_layer|sign|pressure_plate|kelp|seagrass|roots|sugar_cane|wheat|carrots|potatoes|beetroot|mushroom|redstone_wire|lever|tripwire|web|petals|sprouts|fungus|coral_fan|candle|banner|frame|leaf_litter|cactus_flower|firefly/;

export function isSolid(block) {
  if (!block || block.isAir || block.isLiquid) return false;
  return !PASSABLE.test(block.typeId);
}

export function blockAt(dimension, loc) {
  return safe(() => dimension.getBlock({ x: Math.floor(loc.x), y: Math.floor(loc.y), z: Math.floor(loc.z) }));
}

/** A solid block right in front of the player at foot or head height. */
export function wallAhead(player) {
  const f = flatLook(player);
  const l = player.location;
  const front = { x: l.x + f.x * 0.75, y: l.y + 0.2, z: l.z + f.z * 0.75 };
  return isSolid(blockAt(player.dimension, front)) || isSolid(blockAt(player.dimension, { ...front, y: l.y + 1.2 }));
}

export function inWater(player) {
  if (player.isInWater) return true;
  const b = blockAt(player.dimension, player.location);
  return !!b && b.typeId.includes("water");
}

const IGNORE = new Set(["minecraft:item", "minecraft:xp_orb", "minecraft:arrow", "minecraft:armor_stand", "minecraft:painting", "minecraft:leash_knot", "minecraft:fishing_hook", "minecraft:snowball", "minecraft:egg", "minecraft:ender_pearl", "minecraft:tnt", "minecraft:falling_block", "minecraft:area_effect_cloud", "minecraft:lightning_bolt", "minecraft:boat", "minecraft:chest_boat", "minecraft:minecart"]);

/** Living creatures near a player, nearest first, excluding the player and morph helpers. */
export function creaturesNear(player, range) {
  const list = safe(() => player.dimension.getEntities({ location: player.location, maxDistance: range })) ?? [];
  return list
    .filter((e) => e.id !== player.id && !IGNORE.has(e.typeId) && !e.typeId.startsWith("morph:") && !!health(e))
    .map((e) => ({ e, d: dist(e.location, player.location) }))
    .sort((a, b) => a.d - b.d);
}

export function isMonster(entity) {
  return !!safe(() => entity.matches({ families: ["monster"] }));
}

/** Plays out a callback a few ticks later, ignoring errors from entities that vanished. */
export function later(ticks, fn) {
  system.runTimeout(() => safe(fn), ticks);
}
