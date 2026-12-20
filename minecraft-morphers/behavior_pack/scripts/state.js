import { world } from "@minecraft/server";
import { MORPHS, safe, sound } from "./util.js";

/** Per-player runtime state. Anything that must survive a reload is also saved with save*(). */
const states = new Map();

export function freshState() {
  return {
    /** "human" | "morphing" | "morphed" | "demorphing" */
    phase: "human",
    morph: /** @type {string|null} */ (null),
    target: /** @type {string|null} */ (null),
    phaseTick: 0,
    elapsed: 0,
    trapped: /** @type {string|null} */ (null),
    body: /** @type {import("@minecraft/server").Entity|undefined} */ (undefined),
    bodyId: /** @type {string|null} */ (null),

    instinct: 0,
    surge: 0,
    surgeMax: 0,
    surgeKind: /** @type {string|null} */ (null),
    surgeTarget: /** @type {any} */ (null),
    surgeDir: { x: 0, z: 0 },
    resistTicks: 0,

    stamina: 100,
    jumpHeld: false,
    sneakHeld: false,
    sneakStart: 0,
    flapQueued: false,
    grounded: false,

    pounceUntil: 0,
    pounceMult: 1,
    leapStart: /** @type {any} */ (null),
    ramUntil: 0,
    swoopUntil: 0,
    hitSet: new Set(),

    cooldowns: /** @type {Record<string, number>} */ ({}),
    hidden: false,
    hidePos: /** @type {any} */ (null),
    roosting: false,
    stingArmed: false,
    venomHits: 0,
    ambushArmed: false,
    stalkUntil: 0,
    hardenUntil: 0,
    playDeadUntil: 0,
    revealUntil: 0,
    revealRange: 0,
    revealMonstersOnly: false,
    trail: /** @type {any} */ (null),

    dry: 0,
    wasInWater: false,
    wetFur: 0,
    airStartY: /** @type {number|null} */ (null),
    climbStartY: /** @type {number|null} */ (null),
    nearJukebox: false,
    flowerSpots: /** @type {import("@minecraft/server").Vector3[]} */ ([]),
    lastAttacker: /** @type {string|null} */ (null),

    notice: { text: "", until: 0 },
    acquiring: /** @type {any} */ (null),
    lastDemorph: -99999,
    warned: /** @type {Record<string, boolean>} */ ({}),
    nextThought: 0,
    nextDanger: 0,
    handsMsg: 0,
  };
}

/** @param {import("@minecraft/server").Player} player */
export function getState(player) {
  let s = states.get(player.id);
  if (!s) {
    s = freshState();
    states.set(player.id, s);
  }
  return s;
}

export function allStates() {
  return states;
}

export function dropState(id) {
  states.delete(id);
}

// ---------------------------------------------------------------- persistence helpers

function readJson(holder, key, fallback) {
  const raw = safe(() => holder.getDynamicProperty(key));
  if (typeof raw !== "string" || !raw) return fallback;
  return safe(() => JSON.parse(raw)) ?? fallback;
}

function writeJson(holder, key, value) {
  safe(() => holder.setDynamicProperty(key, value === undefined ? undefined : JSON.stringify(value)));
}

export const getDna = (p) => /** @type {string[]} */ (readJson(p, "mo:dna", []));
export const setDna = (p, v) => writeJson(p, "mo:dna", v);
export const getMastery = (p) => /** @type {Record<string, number>} */ (readJson(p, "mo:mastery", {}));
export const getDiscoveries = (p) => /** @type {Record<string, string[]>} */ (readJson(p, "mo:disc", {}));
export const getStats = (p) => /** @type {Record<string, number>} */ (readJson(p, "mo:stats", {}));
export const getActive = (p) => readJson(p, "mo:active", null);
export const getPrefs = (p) => /** @type {{camera:boolean}} */ ({ camera: true, ...readJson(p, "mo:prefs", {}) });
export const setPrefs = (p, v) => writeJson(p, "mo:prefs", v);

export function saveActive(p, s) {
  if (s.phase === "morphed" && s.morph) {
    writeJson(p, "mo:active", { morph: s.morph, elapsed: s.elapsed, trapped: s.trapped });
  } else {
    safe(() => p.setDynamicProperty("mo:active", undefined));
  }
}

export function bumpStat(p, key, n = 1) {
  const st = getStats(p);
  st[key] = (st[key] ?? 0) + n;
  writeJson(p, "mo:stats", st);
  return st[key];
}

// ---------------------------------------------------------------- world settings

export const LIMIT_CHOICES = [3, 5, 10, 15, 30];
export const MODES = ["lore", "forgiving", "off"];

export function worldSettings() {
  return {
    limit: /** @type {number} */ (readJson(world, "mo:limit", 10)),
    mode: /** @type {string} */ (readJson(world, "mo:mode", "lore")),
    starter: /** @type {boolean} */ (readJson(world, "mo:starter", true)),
  };
}

export function setWorldSettings(v) {
  writeJson(world, "mo:limit", v.limit);
  writeJson(world, "mo:mode", v.mode);
  writeJson(world, "mo:starter", v.starter);
}

export function limitTicks() {
  return worldSettings().limit * 60 * 20;
}

// ---------------------------------------------------------------- mastery

/** Filled in by morph.js so a level-up can refresh the ability hotbar. */
export const hooks = { levelUp: (p, mid, lvl) => {} };

export const LEVELS = [0, 120, 350, 750, 1400];

export function levelFor(xp) {
  let lvl = 1;
  for (let i = 0; i < LEVELS.length; i++) if (xp >= LEVELS[i]) lvl = i + 1;
  return lvl;
}

export function masteryLevel(p, mid) {
  return levelFor(getMastery(p)[mid] ?? 0);
}

/** Instincts rise more slowly as you master a morph. */
export function instinctMult(lvl) {
  return [1, 0.85, 0.72, 0.6, 0.5][lvl - 1] ?? 0.5;
}

/** Adds mastery XP; returns the new level if it went up. */
export function addMastery(p, mid, amount) {
  const m = getMastery(p);
  const before = levelFor(m[mid] ?? 0);
  m[mid] = (m[mid] ?? 0) + amount;
  writeJson(p, "mo:mastery", m);
  const after = levelFor(m[mid]);
  if (after > before) {
    safe(() =>
      p.onScreenDisplay.setTitle(`§6${MORPHS[mid].name} Mastery ${after}`, {
        subtitle: "§eYou understand this body a little better.",
        fadeInDuration: 5,
        stayDuration: 50,
        fadeOutDuration: 15,
      })
    );
    sound(p, "random.levelup", 1, 1.2);
    const unlocked = MORPHS[mid].abilities.filter(([, lvl]) => lvl === after).map(([id]) => id);
    if (unlocked.length) p.sendMessage(`§6[Mastery] §fNew ${MORPHS[mid].name} ability unlocked: §e${unlocked.join(", ")}`);
    safe(() => hooks.levelUp(p, mid, after));
    if (after === 5) p.sendMessage(`§6[Mastery] §fYou have mastered the ${MORPHS[mid].name}. Its instincts barely touch you now.`);
    return after;
  }
  return undefined;
}

// ---------------------------------------------------------------- discoveries

export function discover(p, mid, key) {
  const all = getDiscoveries(p);
  const list = all[mid] ?? [];
  if (list.includes(key)) return false;
  const info = MORPHS[mid]?.discoveries?.[key];
  if (!info) return false;
  list.push(key);
  all[mid] = list;
  writeJson(p, "mo:disc", all);
  p.sendMessage(`§d[Discovery] §f${MORPHS[mid].name}: §d${info[0]} §7(+40 mastery)`);
  sound(p, "random.toast", 1, 1.4);
  addMastery(p, mid, 40);
  return true;
}
