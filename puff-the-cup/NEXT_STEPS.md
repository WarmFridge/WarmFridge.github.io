# Puff the Cup: next steps

Handoff note for whoever picks this up next (a person or a Claude session on the PC
with Roblox Studio). Last updated with commit `b8135d3` on branch `ccr-6531d147-paheag`.

## Where things are

| Path | What it is |
| --- | --- |
| `PuffTheCup.rbxl` | The built place. Open in Studio with File → Open from File. |
| `src/shared` | Config, match rules (`MatchLogic`), cosmetics list, chair/balloon/gift models, StudSkin |
| `src/server` | Data, Gate (VIP/Pro), Table (matches + bots), Shop, Reward, Leaderboard, Wheel services |
| `src/client` | UI kit, HUD, panels, match HUD, controls + camera, table visuals, poses, world, wheel |
| `builder/build_map.luau` | Lune script that builds the whole place (map + embedded scripts) and runs the flicker check |
| `builder/audit_models.luau` | Flicker check for every chair, balloon and gift model |
| `tests/match_sim.luau` | Simulation of the match rules (bots, simulated players, pass-out, aim) |
| `tests/stats_test.luau` | Win/streak rules: bot wins never reach the leaderboards |
| `textures/square_stud.png` | Square-stud texture, not uploaded yet |

The game design spec is the user's Claude Doc "Puff the Cup: Full Build Prompt (Map First)".

**Rebuild and check** (needs [Lune](https://github.com/lune-org/lune) 0.10.x):

```
lune run builder/build_map.luau PuffTheCup.rbxl    # must print "Flicker check: 0 ..."
lune run builder/audit_models.luau                 # must print "0 of 32 models"
lune run tests/match_sim.luau                      # must end with "ALL CHECKS PASSED"
lune run tests/stats_test.luau                     # win/streak rules (bot wins stay off leaderboards)
```

Scripts are `--!strict` and were type-checked clean with luau-lsp. Script names follow
Rojo style: `.server.luau` becomes a Script, `.client.luau` a LocalScript, and the rest are ModuleScripts.
If you fix something inside Studio, copy the change back into `src/` so the next rebuild keeps it.

## Rules from the user (keep these)

- Bots appear only when someone sits alone and nobody joins (PLAY BOTS button). Only Hard and Extreme bot wins count as wins (and toward Pro).
- Bot wins never count toward the leaderboards. The boards use PvP-only stats (`PvpWins`, `BestPvpStreak`, weekly PvP wins).
- VIP tables pay the most ($2,500). Pro tables need 50+ wins and pay a bit less ($1,000). Normal tables pay $300.
- Chevrons pointing to a table are a client-side effect shown when you join, not part of the map.
- Puffing is a timing mini-game, not instant. The lung meter makes you pass out for 2.5 s if you blow too long. Blowing is an air stream you aim at the cup.
- Classic stud look, aiming for square studs. Soft lighting, no welcome sign, no flickering (z-fighting) surfaces.
- Standing leaderboards with avatars and ranks, not just text on a wall. Lucky Wheel and Like Goal board are animated.
- UI should look like the reference video (Guess The Price style), not generic "AI" UI.
- Tables are 12 x 6 studs.

## 1. Play-test in Studio (top priority)

Nothing has run inside Roblox yet. Start Play (F5), watch Output, and work through:

- [ ] No errors in Output on start (server and client).
- [ ] Walk to a ring table, press E on "Play", and you sit in the chair. The camera moves to the match view and jumping is locked.
- [ ] PLAY BOTS opens the picker. Choose Hard. The bot avatar sits at the other seat and the countdown starts.
- [ ] Puff (Space or left click) grades Perfect/Good/Miss against the moving marker, and the balloon grows.
- [ ] Blow (hold Q or right click) sends a stream. A/D or mouse steers it. The cup slides and the lung meter drains.
- [ ] Puffing too much passes you out for 2.5 s (dizzy stars, balloon gone).
- [ ] A cup falls off an edge, the round ends, and first to 2 cups wins. The results panel shows cash. Cash and Wins update in leaderstats.
- [ ] REMATCH starts a new match. LEAVE frees the seat and removes the bot.
- [ ] Two players (Studio Test → 2 players): the second player sits and the match starts with no bot. The PLAY BOTS button is gone.
- [ ] Gates: set `Config.StudioGrantsVip`/`StudioGrantsPro` to false to test that VIP and Pro tables refuse entry.
- [ ] Store, Inventory, Daily, VIP, Starter Pack, 2x Cash panels open and close. Buying and equipping a chair changes the seat.
- [ ] Lucky Wheel: free spin, the wheel lands on the prize the server picked, the prize is granted, and the timer counts down.
- [ ] Leaderboards fill with avatars and names (with API access on; otherwise they rank players in the server). A win against a bot must not change them; a win against a player must.
- [ ] Mystery Gift follows the player and opens. The Daily altar works. The "don't leave" popup shows once when opening the Roblox menu.
- [ ] Quick Play seats you at the nearest free table.
- [ ] Data saves and loads after rejoining (Game Settings → Security → Enable Studio Access to API Services).

Places most likely to need fixes (could not be checked outside Roblox):
- Seats are Disabled with `Seat:Sit` called from the server. Check the sit holds and standing up leaves the table.
- Bot avatars come from `Players:CreateHumanoidModelFromDescription`.
- Poses edit R15 Motor6D `C0` and briefly grow `Head.Size` on puffs. Check this on MeshPart heads. R6 avatars are left alone.
- Client balloons use `Model:ScaleTo`. The wheel turns its rotor on the client.
- UI is scaled to fit 1280x720 with a UIScale. Check phone and tablet sizes in Studio's device emulator.

## 2. Tune after playing

Numbers live in `src/shared/MatchLogic.luau` (timing window, marker speed, lung drain, pass-out, aim wobble,
push strength, overtime) and the bot profiles there. `tests/match_sim.luau` shows win rates. Currently a
"skilled" simulated player beats Hard about 93% of the time and Extreme about 60%. A weak player beats Normal about 75%.

## 3. Needs the user (ids and uploads)

- Upload `textures/square_stud.png` as a Decal or Image and put the asset id in `Config.SquareStudTexture`, then rebuild.
  Or, in Studio's command bar: `require(game.ServerStorage.Tools.ApplySquareStuds)("rbxassetid://ID")`.
- Create the game passes (VIP, DoubleCash) and developer products (StarterPack, CashSmall, CashMedium,
  CashBig, Spins5, plus any Robux skins) and paste the ids into `Config.GamePasses` / `Config.Products` /
  `Cosmetics`. Ids of 0 currently show "Coming soon".
- Like Goal: set `Config.LikeGoal.ManualLikes` or wire up a likes proxy.

## 4. Not built yet (from the design doc)

- **Trolls (Phase 7.3):** Whoopee Cushion, Confetti Pop, Clown Horn, Sticker Slap, Balloon Rain. Add a Trolls rail button,
  a "Share a Troll" button on the results screen for winners, a cooldown, and a Settings toggle to hide other players' trolls.
  Keep them harmless: no jump-scares or flashing, and never touch the match HUD, cup or balloon.
- **Progression (7.2):** levels from matches played, titles from wins (Rookie, Puffer, Lung Master, Cup Crusher,
  Champion) shown under the name, and a stats page.
- **Leaderboard UI list (3.8)** with the local player highlighted, and weekly top-3 rewards and name tags.
- **Settings and Support buttons**, and a Like and Join Group reward button (3.1).
- **Cup skins and win effects** as cosmetics. The Effects stage exists in the map, but there are no effect items yet.
  Inventory should get Cups, Effects and Trolls tabs.
- **Social (7.4):** spectator emotes, friends at tables with a Join button, and report/block on player cards.

## 5. Housekeeping

- Update `README.md` and `previews/` (they still describe the earlier map version).
- Keep the flicker checks at 0 after any map or model change.
- Don't commit `sourcemap.json` (it's ignored). Commit to `ccr-6531d147-paheag`.
