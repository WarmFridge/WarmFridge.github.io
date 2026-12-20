#!/usr/bin/env python3
"""Builds the Morphers add-on.

Generates the behavior pack and resource pack from src/catalog.json, then
zips both into dist/Morphers.mcaddon.

    python3 build.py                       # regenerate packs and the .mcaddon
    python3 build.py --vanilla PATH        # also refresh the animal body models
                                           # from a checkout of Mojang/bedrock-samples

The animal bodies reuse the game's own models and textures, so the client
entity files are copied from Mojang's official samples (only needed once;
the results are committed under resource_pack/entity/).
"""
import argparse
import json
import re
import shutil
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
BP = ROOT / "behavior_pack"
RP = ROOT / "resource_pack"
DIST = ROOT / "dist"

VERSION = [1, 0, 0]
MIN_ENGINE = [1, 21, 80]
BP_UUID = "cefeadd6-27c0-4421-b6f0-59b0c5a353e9"
BP_MODULE_DATA = "693d0860-e78a-48dc-bf21-f9706d5f2815"
BP_MODULE_SCRIPT = "90496295-6848-4899-9795-b325a6c4c0ac"
RP_UUID = "42dd1e29-605c-4f3c-9e96-8919d61923aa"
RP_MODULE = "5d1c2f43-8a7e-4b8e-9c63-2f0c7c1e9a11"

ITEM_FORMAT = "1.21.60"
ENTITY_FORMAT = "1.21.0"


def write_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def load_loose_json(path: Path):
    """Mojang's sample files carry // comments."""
    text = path.read_text(encoding="utf-8")
    text = re.sub(r"^\s*//[^\n]*", "", text, flags=re.M)
    return json.loads(text)


# --------------------------------------------------------------------------- manifests

def manifests() -> None:
    write_json(BP / "manifest.json", {
        "format_version": 2,
        "header": {
            "name": "Morphers BP",
            "description": "Acquire DNA, become animals, fight their instincts.",
            "uuid": BP_UUID,
            "version": VERSION,
            "min_engine_version": MIN_ENGINE,
        },
        "modules": [
            {"type": "data", "uuid": BP_MODULE_DATA, "version": VERSION},
            {"type": "script", "language": "javascript", "uuid": BP_MODULE_SCRIPT,
             "entry": "scripts/main.js", "version": VERSION},
        ],
        "dependencies": [
            {"uuid": RP_UUID, "version": VERSION},
            {"module_name": "@minecraft/server", "version": "2.0.0"},
            {"module_name": "@minecraft/server-ui", "version": "2.0.0"},
        ],
    })
    write_json(RP / "manifest.json", {
        "format_version": 2,
        "header": {
            "name": "Morphers RP",
            "description": "Models and icons for Morphers.",
            "uuid": RP_UUID,
            "version": VERSION,
            "min_engine_version": MIN_ENGINE,
        },
        "modules": [{"type": "resources", "uuid": RP_MODULE, "version": VERSION}],
        "dependencies": [{"uuid": BP_UUID, "version": VERSION}],
    })


# --------------------------------------------------------------------------- behavior pack

def body_entity(mid: str, m: dict) -> dict:
    w, h = m["box"]
    return {
        "format_version": ENTITY_FORMAT,
        "minecraft:entity": {
            "description": {
                "identifier": f"morph:body_{mid}",
                "is_spawnable": False,
                "is_summonable": True,
                "is_experimental": False,
            },
            "components": {
                "minecraft:type_family": {"family": m["family"]},
                "minecraft:collision_box": {"width": w, "height": h},
                "minecraft:health": {"value": 1000, "max": 1000},
                "minecraft:physics": {"has_gravity": False, "has_collision": False},
                "minecraft:pushable": {"is_pushable": False, "is_pushable_by_piston": False},
                "minecraft:knockback_resistance": {"value": 1.0},
                "minecraft:fire_immune": True,
                "minecraft:damage_sensor": {"triggers": [
                    # Hits from mobs and players land on the body and the script
                    # passes them on to the morphed player.
                    {"cause": "entity_attack", "deals_damage": "yes"},
                    {"cause": "projectile", "deals_damage": "yes"},
                    {"cause": "all", "deals_damage": "no"},
                ]},
                "minecraft:breathable": {"breathes_air": True, "breathes_water": True, "suffocate_time": 0, "total_supply": 15},
                "minecraft:conditional_bandwidth_optimization": {
                    "default_values": {"max_optimized_distance": 0.0, "max_dropped_ticks": 0, "use_motion_prediction_hints": True}
                },
            },
        },
    }


def gear_pile_entity() -> dict:
    return {
        "format_version": ENTITY_FORMAT,
        "minecraft:entity": {
            "description": {"identifier": "morph:gear_pile", "is_spawnable": False, "is_summonable": True},
            "components": {
                "minecraft:type_family": {"family": ["morph_gear", "inanimate"]},
                "minecraft:collision_box": {"width": 0.8, "height": 0.4},
                "minecraft:health": {"value": 100, "max": 100},
                "minecraft:physics": {"has_gravity": True, "has_collision": True},
                "minecraft:pushable": {"is_pushable": False, "is_pushable_by_piston": False},
                "minecraft:knockback_resistance": {"value": 1.0},
                "minecraft:fire_immune": True,
                "minecraft:persistent": {},
                "minecraft:damage_sensor": {"triggers": [{"cause": "all", "deals_damage": "no"}]},
                "minecraft:breathable": {"breathes_air": True, "breathes_water": True, "suffocate_time": 0, "total_supply": 15},
                "minecraft:nameable": {"always_show": True, "allow_name_tag_renaming": False},
                "minecraft:inventory": {"inventory_size": 18, "container_type": "inventory", "private": False},
                "minecraft:interact": {"interactions": [{
                    "on_interact": {"event": "morph:noop", "target": "self"},
                    "interact_text": "action.interact.morph_reclaim",
                }]},
            },
            "events": {"morph:noop": {}},
        },
    }


def item(identifier: str, name: str, icon: str, *, cooldown=None, glint=False) -> dict:
    comps = {
        "minecraft:icon": icon,
        "minecraft:display_name": {"value": name},
        "minecraft:max_stack_size": 1,
        "minecraft:hand_equipped": False,
    }
    if cooldown:
        comps["minecraft:cooldown"] = {"category": identifier.replace(":", "_"), "duration": float(cooldown)}
    if glint:
        comps["minecraft:glint"] = True
    category = "equipment" if identifier == "morph:morph_cube" else "none"
    return {
        "format_version": ITEM_FORMAT,
        "minecraft:item": {
            "description": {"identifier": identifier, "menu_category": {"category": category}},
            "components": comps,
        },
    }


def behavior_pack(cat: dict) -> None:
    for d in ("entities", "items", "recipes"):
        shutil.rmtree(BP / d, ignore_errors=True)
    for mid, m in cat["morphs"].items():
        write_json(BP / "entities" / f"body_{mid}.json", body_entity(mid, m))
    write_json(BP / "entities" / "gear_pile.json", gear_pile_entity())

    write_json(BP / "items" / "morph_cube.json",
               item("morph:morph_cube", "§bMorph Cube", "morph_cube", glint=True))
    write_json(BP / "items" / "paw.json", item("morph:paw", "§8(paw)", "morph_blank"))
    for aid, a in cat["abilities"].items():
        write_json(BP / "items" / f"ab_{aid}.json",
                   item(f"morph:ab_{aid}", f"§e{a['name']}", f"morph_ab_{aid}", cooldown=a["cooldown"]))

    write_json(BP / "recipes" / "morph_cube.json", {
        "format_version": "1.20.10",
        "minecraft:recipe_shaped": {
            "description": {"identifier": "morph:morph_cube"},
            "tags": ["crafting_table"],
            "pattern": ["LGL", "GDG", "LGL"],
            "key": {
                "L": {"item": "minecraft:lapis_lazuli"},
                "G": {"item": "minecraft:gold_ingot"},
                "D": {"item": "minecraft:diamond"},
            },
            "unlock": [{"item": "minecraft:lapis_lazuli"}],
            "result": {"item": "morph:morph_cube"},
        },
    })

    js = ("// Generated by build.py from src/catalog.json. Edit the JSON, not this file.\n"
          "export const CATALOG = " + json.dumps(cat, indent=1, ensure_ascii=False) + ";\n")
    (BP / "scripts" / "catalog.js").write_text(js, encoding="utf-8")


# --------------------------------------------------------------------------- resource pack

SIMPLE_RC = "controller.render.morph_simple"


def client_bodies(cat: dict, vanilla: Path) -> None:
    out = RP / "entity"
    for mid, m in cat["morphs"].items():
        src = load_loose_json(vanilla / "resource_pack" / "entity" / f"{m['vanilla']}.entity.json")
        desc = src["minecraft:client_entity"]["description"]
        desc["identifier"] = f"morph:body_{mid}"
        desc.pop("spawn_egg", None)
        if mid == "bee":
            # The vanilla bee reads entity properties our body doesn't have.
            desc["render_controllers"] = [SIMPLE_RC]
            desc["animations"] = {"flying": "animation.bee.flying", "bob": "animation.bee.fly.bobbing"}
            desc["scripts"] = {"animate": ["flying", "bob"]}
        write_json(out / f"body_{mid}.entity.json", src)


def resource_pack(cat: dict) -> None:
    for d in ("attachables",):
        shutil.rmtree(RP / d, ignore_errors=True)

    write_json(RP / "render_controllers" / "morph.render_controllers.json", {
        "format_version": "1.8.0",
        "render_controllers": {
            SIMPLE_RC: {
                "geometry": "Geometry.default",
                "materials": [{"*": "Material.default"}],
                "textures": ["Texture.default"],
            }
        },
    })

    # An empty model: ability items show an icon in the hotbar but nothing in
    # the animal's "hand".
    write_json(RP / "models" / "entity" / "morph_empty.geo.json", {
        "format_version": "1.12.0",
        "minecraft:geometry": [{
            "description": {"identifier": "geometry.morph_empty", "texture_width": 16, "texture_height": 16},
            "bones": [{"name": "root", "pivot": [0, 0, 0]}],
        }],
    })
    hidden_items = ["morph:paw"] + [f"morph:ab_{a}" for a in cat["abilities"]]
    for ident in hidden_items:
        write_json(RP / "attachables" / f"{ident.split(':')[1]}.json", {
            "format_version": "1.10.0",
            "minecraft:attachable": {"description": {
                "identifier": ident,
                "materials": {"default": "entity_alphatest"},
                "textures": {"default": "textures/items/morph_blank"},
                "geometry": {"default": "geometry.morph_empty"},
                "render_controllers": [SIMPLE_RC],
            }},
        })

    # The pile of gear you leave behind when you morph.
    write_json(RP / "models" / "entity" / "morph_gear_pile.geo.json", {
        "format_version": "1.12.0",
        "minecraft:geometry": [{
            "description": {"identifier": "geometry.morph_gear_pile", "texture_width": 32, "texture_height": 32,
                            "visible_bounds_width": 2, "visible_bounds_height": 1, "visible_bounds_offset": [0, 0.5, 0]},
            "bones": [{"name": "pile", "pivot": [0, 0, 0], "cubes": [
                {"origin": [-6, 0, -5], "size": [12, 2, 10], "uv": [0, 0]},
                {"origin": [-4, 2, -4], "size": [7, 2, 6], "uv": [0, 12], "rotation": [0, 15, 0], "pivot": [0, 2, 0]},
                {"origin": [-1, 4, -2], "size": [5, 2, 4], "uv": [0, 20], "rotation": [0, -20, 0], "pivot": [1, 4, 0]},
            ]}],
        }],
    })
    write_json(RP / "entity" / "gear_pile.entity.json", {
        "format_version": "1.10.0",
        "minecraft:client_entity": {"description": {
            "identifier": "morph:gear_pile",
            "materials": {"default": "entity_alphatest"},
            "textures": {"default": "textures/entity/morph_gear_pile"},
            "geometry": {"default": "geometry.morph_gear_pile"},
            "render_controllers": [SIMPLE_RC],
        }},
    })

    tex = {
        "morph_cube": {"textures": "textures/items/morph_cube"},
        "morph_blank": {"textures": "textures/items/morph_blank"},
    }
    for aid, a in cat["abilities"].items():
        tex[f"morph_ab_{aid}"] = {"textures": a["icon"]}
    write_json(RP / "textures" / "item_texture.json",
               {"resource_pack_name": "morphers", "texture_name": "atlas.items", "texture_data": tex})

    lang = [
        "pack.name=Morphers",
        "pack.description=Acquire DNA, become animals, fight their instincts.",
        "entity.morph:gear_pile.name=Gear Pile",
        "action.interact.morph_reclaim=Reclaim gear",
    ]
    for mid, m in cat["morphs"].items():
        lang.append(f"entity.morph:body_{mid}.name={m['name']}")
    (RP / "texts").mkdir(parents=True, exist_ok=True)
    (RP / "texts" / "en_US.lang").write_text("\n".join(lang) + "\n", encoding="utf-8")
    write_json(RP / "texts" / "languages.json", ["en_US"])
    (BP / "texts").mkdir(parents=True, exist_ok=True)
    (BP / "texts" / "en_US.lang").write_text("pack.name=Morphers\npack.description=Acquire DNA, become animals, fight their instincts.\n", encoding="utf-8")
    write_json(BP / "texts" / "languages.json", ["en_US"])


# --------------------------------------------------------------------------- textures

def draw_cube(size: int) -> Image.Image:
    """A glowing blue cube, drawn in a simple isometric style."""
    s = size / 16
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def P(pts):
        return [(x * s, y * s) for x, y in pts]

    top = P([(8, 1), (15, 4.5), (8, 8), (1, 4.5)])
    left = P([(1, 4.5), (8, 8), (8, 15), (1, 11.5)])
    right = P([(8, 8), (15, 4.5), (15, 11.5), (8, 15)])
    d.polygon(top, fill=(120, 200, 255, 255))
    d.polygon(left, fill=(30, 90, 200, 255))
    d.polygon(right, fill=(15, 55, 150, 255))
    edge = (190, 240, 255, 255)
    w = max(1, int(s * 0.6))
    for poly in (top, left, right):
        d.line(poly + [poly[0]], fill=edge, width=w)
    # glowing core lines on the faces
    d.line(P([(4.5, 7), (4.5, 12)]), fill=(140, 230, 255, 255), width=w)
    d.line(P([(11.5, 7), (11.5, 12)]), fill=(90, 190, 255, 255), width=w)
    d.line(P([(5, 4.5), (11, 4.5)]), fill=(230, 250, 255, 255), width=w)
    return img


def textures() -> None:
    items = RP / "textures" / "items"
    items.mkdir(parents=True, exist_ok=True)
    draw_cube(16).save(items / "morph_cube.png")
    Image.new("RGBA", (16, 16), (0, 0, 0, 0)).save(items / "morph_blank.png")

    # Gear pile: folded cloth in a few colors.
    pile = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(pile)
    d.rectangle([0, 0, 31, 11], fill=(70, 90, 140, 255))
    for x in range(0, 32, 4):
        d.line([(x, 0), (x, 11)], fill=(60, 78, 125, 255))
    d.rectangle([0, 12, 31, 19], fill=(160, 60, 50, 255))
    d.line([(0, 15), (31, 15)], fill=(190, 90, 70, 255))
    d.rectangle([0, 20, 31, 27], fill=(200, 190, 160, 255))
    d.line([(0, 23), (31, 23)], fill=(175, 165, 135, 255))
    (RP / "textures" / "entity").mkdir(parents=True, exist_ok=True)
    pile.save(RP / "textures" / "entity" / "morph_gear_pile.png")

    icon = Image.new("RGBA", (128, 128), (10, 20, 45, 255))
    for r in range(60, 0, -3):
        glow = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([64 - r, 64 - r, 64 + r, 64 + r], fill=(40, 120, 220, 12))
        icon.alpha_composite(glow)
    cube = draw_cube(96)
    icon.alpha_composite(cube, (16, 16))
    icon.save(RP / "pack_icon.png")
    icon.save(BP / "pack_icon.png")


# --------------------------------------------------------------------------- packaging

def package() -> Path:
    DIST.mkdir(exist_ok=True)
    out = DIST / "Morphers.mcaddon"
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for pack, name in ((BP, "Morphers_BP"), (RP, "Morphers_RP")):
            for f in sorted(pack.rglob("*")):
                if f.is_file():
                    z.write(f, f"{name}/{f.relative_to(pack).as_posix()}")
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--vanilla", type=Path, help="path to a Mojang/bedrock-samples checkout")
    args = ap.parse_args()
    cat = json.loads((ROOT / "src" / "catalog.json").read_text(encoding="utf-8"))
    manifests()
    behavior_pack(cat)
    if args.vanilla:
        client_bodies(cat, args.vanilla)
    resource_pack(cat)
    textures()
    missing = [m for m in cat["morphs"] if not (RP / "entity" / f"body_{m}.entity.json").exists()]
    if missing:
        raise SystemExit(f"missing body models for {missing}; run with --vanilla once")
    print("built", package())


if __name__ == "__main__":
    main()
