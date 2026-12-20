import { ActionFormData, ModalFormData } from "@minecraft/server-ui";
import { MORPHS, ABILITIES, safe, bar } from "./util.js";
import {
  getState, getDna, getMastery, getDiscoveries, levelFor, LEVELS, worldSettings, setWorldSettings,
  LIMIT_CHOICES, MODES, getPrefs, setPrefs,
} from "./state.js";
import { beginMorph } from "./morph.js";

const MODE_LABEL = { lore: "Trapped forever (like the books)", forgiving: "Forced back to human, with pain", off: "No time limit" };

/** @param {import("@minecraft/server").Player} p */
export async function mainMenu(p) {
  const dna = getDna(p);
  const mastery = getMastery(p);
  const disc = getDiscoveries(p);
  const set = worldSettings();
  const total = Object.keys(MORPHS).length;
  const form = new ActionFormData().title("§lMorph Cube");
  let body = `§7DNA collected: §f${dna.length}/${total}\n§7Time limit: §f${set.mode === "off" ? "none" : set.limit + " minutes"}§7  (${MODE_LABEL[set.mode]})\n\n`;
  body += dna.length
    ? "§fChoose a creature to see what its body can do, then morph.\n"
    : "§fYou don't carry any DNA yet.\n\n§7Hold the cube, look at an animal up close and use the cube (long-press on touch screens). Keep still for 3 seconds while it falls into a trance.\n";
  form.body(body);
  const order = dna.filter((id) => MORPHS[id]);
  for (const id of order) {
    const lvl = levelFor(mastery[id] ?? 0);
    const found = (disc[id] ?? []).length;
    form.button(`${MORPHS[id].name}\n§8Mastery ${lvl}  |  Discoveries ${found}/3`, MORPHS[id].icon);
  }
  form.button("§1Field Guide", "textures/items/book_writable");
  form.button("§1How It Works", "textures/items/book_normal");
  form.button("§1Settings", "textures/items/clock_item");
  const res = await form.show(p);
  if (res.canceled || res.selection === undefined) return;
  const i = res.selection;
  if (i < order.length) return morphDetail(p, order[i]);
  if (i === order.length) return fieldGuide(p);
  if (i === order.length + 1) return howItWorks(p);
  return settings(p);
}

async function morphDetail(p, id) {
  const m = MORPHS[id];
  const xp = getMastery(p)[id] ?? 0;
  const lvl = levelFor(xp);
  const next = LEVELS[lvl] ?? null;
  const disc = getDiscoveries(p)[id] ?? [];
  let t = `§o§7${m.desc}§r\n\n`;
  t += `§6Mastery ${lvl}§7  ${next ? bar(xp - LEVELS[lvl - 1], next - LEVELS[lvl - 1], 20, "§6", "§8") + `§7  ${xp}/${next} xp` : "§6(mastered)"}\n\n`;
  t += "§aStrengths\n" + m.strengths.map((x) => `§f+ ${x}`).join("\n") + "\n\n";
  t += "§cWeaknesses\n" + m.weaknesses.map((x) => `§f- ${x}`).join("\n") + "\n\n";
  t += "§eAbilities\n";
  for (const [aid, need] of m.abilities) {
    const a = ABILITIES[aid];
    t += lvl >= need ? `§e${a.name}§7: ${a.desc}\n` : `§8${a.name} (unlocks at mastery ${need})\n`;
  }
  t += `\n§dInstinct: ${m.instinct.name}\n§7${m.instinct.desc}\n\n`;
  t += "§dDiscoveries\n";
  for (const [key, [title, hint]] of Object.entries(m.discoveries)) {
    t += disc.includes(key) ? `§d* ${title}§7: ${hint}\n` : `§8* ??? (${hint})\n`;
  }
  const form = new ActionFormData().title(`§l${m.name}`).body(t).button("§2§lMORPH", m.icon).button("Back");
  const res = await form.show(p);
  if (res.canceled) return;
  if (res.selection === 0) beginMorph(p, id);
  else return mainMenu(p);
}

async function fieldGuide(p) {
  const dna = getDna(p);
  let t = "§7Every creature the cube can copy. Find them, touch them, become them.\n\n";
  for (const [id, m] of Object.entries(MORPHS)) {
    t += dna.includes(id) ? `§a[x] §f${m.name}\n` : `§8[ ] ???  §7${m.hint}\n`;
  }
  t += "\n§7Hostile creatures must be weakened below half health before they'll hold still.";
  const res = await new ActionFormData().title("§lField Guide").body(t).button("Back").show(p);
  if (!res.canceled) return mainMenu(p);
}

async function howItWorks(p) {
  const t = [
    "§bAcquiring DNA§f",
    "Hold the Morph Cube, look at a creature up close and use the cube. Stay near it with the cube in hand for 3 seconds while it falls into a trance.",
    "",
    "§bMorphing§f",
    "Pick a creature in this menu. Changing takes a few seconds, costs some hunger, and you take extra damage while it happens. Your armor and hotbar fall in a pile where you morphed. Tap the pile later to get dressed, or demorph within 10 blocks of it.",
    "",
    "§bControlling the animal§f",
    "Your hotbar becomes the animal's abilities. Slot 8 is Focus and slot 9 is Demorph. Land animals pounce or leap when you hold Sneak and let go. Flyers flap with Jump, glide where you look, and dive with Sneak. Spiders climb walls by facing them and holding Jump.",
    "",
    "§bInstinct§f",
    "Every animal has urges. The orange meter rises with them. When it fills, the animal takes over for a few seconds. Hold Sneak to fight it. Let it finish what it wants and you'll be rewarded. Mastered morphs are much easier to control.",
    "",
    "§bThe time limit§f",
    "Stay in a morph past the limit and, by default, you're stuck in it forever. Only death gets you out. Change this in Settings.",
    "",
    "§bHealing§f",
    "Morphing rebuilds you from DNA. Wounds and poison don't follow you in or out of a morph.",
    "",
    "§bMastery and discoveries§f",
    "The more you use a morph, the better you understand it: weaker instincts, faster changes and new abilities. Each animal also hides 3 discoveries.",
  ].join("\n");
  const res = await new ActionFormData().title("§lHow It Works").body(t).button("Back").show(p);
  if (!res.canceled) return mainMenu(p);
}

async function settings(p) {
  const set = worldSettings();
  const prefs = getPrefs(p);
  const limitIdx = Math.max(0, LIMIT_CHOICES.indexOf(set.limit));
  const form = new ModalFormData()
    .title("§lSettings")
    .toggle("Third-person camera while morphed (you)", { defaultValue: prefs.camera })
    .dropdown("Morph time limit (world)", LIMIT_CHOICES.map((n) => `${n} minutes`), { defaultValueIndex: limitIdx })
    .dropdown("When time runs out (world)", MODES.map((k) => MODE_LABEL[k]), { defaultValueIndex: Math.max(0, MODES.indexOf(set.mode)) })
    .toggle("Give new players a free Morph Cube (world)", { defaultValue: set.starter });
  const res = await form.show(p);
  if (res.canceled || !res.formValues) return;
  const [cam, lim, mode, starter] = res.formValues;
  setPrefs(p, { camera: !!cam });
  setWorldSettings({ limit: LIMIT_CHOICES[Number(lim)] ?? 10, mode: MODES[Number(mode)] ?? "lore", starter: !!starter });
  p.sendMessage("§7Settings saved.");
  const s = getState(p);
  if (s.phase === "morphed") safe(() => (cam ? p.camera.setCamera("minecraft:third_person") : p.camera.clear()));
}
