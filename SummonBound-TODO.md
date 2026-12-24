# SummonBound: overnight to-do list for an agent

Made 2026-12-23 from SummonBound-WBS.md. Numbers like 8.5.1 are WBS items. If this list and the WBS disagree, the WBS wins.

**To start the agent:** open it in the repo folder and paste this:

> Read AGENTS.md, then `SummonBound-TODO.md`. Do the tasks in "Tonight" in order, one commit per task, following the rules in that file. Skip and log anything blocked. Do not stop to ask me questions; I am asleep. Finish by writing the morning report.

## Before you go to bed (owner)

- [x] **Starting code is ready.** The new drop rates, the 8-unit Summon menu, the button icon removal and the lint and CI setup are on `Main-Game-Scripts` on GitHub (2026-12-23).
- [ ] **Save the Studio place** (Ctrl+S), and a backup copy.
- [ ] **Keep the PC awake** and plugged in.
- [ ] **Close Studio, or disconnect Rojo,** so half-finished work can't sync into the place.

## Rules for the agent

1. Read `AGENTS.md` and `PRODUCT.md` first. They always apply.
2. **Work in your own git worktree,** on a new branch `claude/overnight`, cut from `origin/Main-Game-Scripts`. Run `git fetch` first.
3. **Never touch the uncommitted files** in the main `SummonBound Files` folder. No stash, reset, checkout or clean there.
4. The owner approves commits and pushes to `claude/overnight` only. One commit per task. Never push to `Main-Game-Scripts`, never force-push, never merge.
5. **Do not open, edit or publish the Studio place.** No game settings, no purchases, no uploads, no new accounts, no new asset ids.
6. Player saves: never rename a DataStore or a key, and never change saved data in a way old saves can't load.
7. Server is the authority. Every new remote checks its arguments and uses `RateLimiter`.
8. **Don't make the owner's decisions.** If a number is missing, use the starter number given here and mark it `-- STARTER NUMBER` in the config. If a real decision is missing, skip the task and log it.
9. Blocked, or failed after three real tries: undo that task's changes, log why, go to the next one.
10. "Done" means its **Done when** line was checked. If it can only be checked in Studio, write "needs a Studio test". Never call it tested.

## Test tools

These were run on this PC on 2026-12-23. All 15 menu tests passed with no errors, and Selene gave 0 errors.

The tools live in the main folder's `Tool Repos`, which git ignores, so use these full paths from your worktree. In Git Bash:

```bash
export PYTHONUTF8=1   # without this the tests crash on Windows
export LUAU="<full path to the main folder>/Tool Repos/luau/luau.exe"
export UI_FONTS="<full path to the main folder>/Tool Repos/ui-fonts"

# lint, from the repo root: must stay at 0 errors
selene ReplicatedStorage ServerScriptService ServerStorage StarterPlayer

# after changing tools/UIBuilder/Layout: rebuild the UI file, then test a menu
cd tools/UIBuilder/dev
python tool.py gen
python tool.py test scenarios/m_Summon.luau

# preview picture: the render command writes out/x.html, then stops because Playwright is missing. Use Chrome:
python tool.py render out/m_Summon.json out/x.png
"/c/Program Files/Google/Chrome/Application/chrome.exe" --headless=new --window-size=1920,1080 --allow-file-access-from-files --user-data-dir="$TEMP/chr-ui" --screenshot="$(cygpath -m "$PWD")/out/x.png" "file:///$(cygpath -m "$PWD")/out/x.html"
```

- Previews show the old neon colors and stand-in fonts. That is expected: `tools/anime-theme.lua` adds the studs look later, inside Studio. **Match the layout, not the colors.**
- Running a test also rewrites `Assets/UI/GameMenus.rbxmx`. Commit that file only when you changed `tools/UIBuilder`; otherwise put it back with `git checkout -- Assets/UI/GameMenus.rbxmx` in your own worktree.
- If you add a UI piece, also give it the right studs color in `tools/anime-theme.lua`.

---

# Tonight

Do these in order. They come first because they are clearly described and can be checked without Studio or a person.
The WBS says to finish one step before the next. Part B jumps ahead to screens on purpose, because fight feel needs a person testing it.

Pictures are in `SummonBound UI Mockups/`.

## Part A: fix the code (Step 0)

- [ ] **1. Safe save lock** (1.3.3). `ServerStorage/PlayerDataStore.lua`, `acquireLock` and `releaseLock`.
  - Problem: it reads the lock, then writes it as two steps, so two servers can both get it. It also says yes when the write fails, and release deletes the lock even if another server owns it now.
  - Do: take, renew and release the lock with `UpdateAsync`, and only release your own. Renew it while the player is in the game, since it goes stale after 60 seconds.
  - Done when: a small test with a fake store and two fake servers shows only one can hold the lock, a stale lock can be taken over, and the old owner can't delete the new owner's lock.
- [ ] **2. Region check on paid random rolls** (1.3.4). `SummonServer`, `PassiveServer`, and the Summon and Traits menus.
  - Do: read Roblox's current paid random item rules first. Use `PolicyService` on the server. If the player is restricted, or the check fails, don't roll and don't charge, and show a plain message.
  - Done when: a test covers allowed, restricted and failed check, and currency never changes in the last two.
- [ ] **3. Five trait slots for ???** (1.3.9). `ReplicatedStorage/PassiveConfig.lua`, `Unknown = 5`.
  - Done when: a saved ??? unit with 4 slots loads, gets a fifth empty slot and keeps its old traits.
- [ ] **4. Daily rewards, days 2 to 7** (1.3.6). `ReplicatedStorage/DailyConfig.lua`.
  - Starter numbers: day 2 `25 Gems`, day 3 `2x XP Crystal`, day 4 `500 Coins`, day 5 `2 Tickets`, day 6 `75 Gems`, day 7 `300 Gems`.
  - Done when: `m_Daily` passes and no card says "Not set".
- [ ] **5. World 1 levels** (1.3.6). New `ReplicatedStorage/StageConfig.lua`, used by `MenuConfig.Play` and by the server.
  - Do: World 1 with 8 levels. Each has an id, name, waves, boss yes or no, rewards and the level that unlocks it. Starter numbers: 10 waves each, a boss only on level 8, rewards 500 coins, 25 gems, 1 ticket and 250 unit XP.
  - `PartyServer` must refuse a level that isn't in the config. Leave Raids and Events empty.
  - Done when: `m_Play` shows 8 levels, and a made-up level name is refused.

## Part B: make the menus match the pictures

For each one: change `tools/UIBuilder/Layout/<Menu>.lua` and its script in `GameMenus/Menus/`, run `gen`, run its test, and compare a preview with the picture. Keep piece names the scripts use, or change both together. Buttons are text only: no icons except coin, gem and ticket. Fix the test scenario when the layout changes.

Done when, for all of them: the test passes with no errors or warnings, the preview has the same layout as the picture, nothing overlaps at 1920x1080 or at phone size (844x390), tap targets are at least 44 px and text at least 14 px on the phone size.

- [ ] **6. Summon** (8.5.1). Picture `8 Summon.png`. Layout `Summon.lua`, script `SummonMenu.lua`, test `m_Summon`.
  - Mythical and Uber tall on the left, the other six in two rows of three on the right, chance on every unit, three price buttons underneath. No chance list, no auto-sell switch.
  - ??? is not in the picture, but it can still be rolled at 0.001%. Players must see honest odds, so keep a small ??? line until the owner moves ??? to its own summon.
- [ ] **7. Play** (8.2.3). Picture `6 Play.png`. Layout `Play.lua`, test `m_Play`. Eight big level buttons, two rows of four. Needs task 5.
- [ ] **8. Upgrade** (8.4.3, 9.2.1). Picture `11 Upgrade.png`. It replaces `FeedPicker` in `InventoryMenu.lua`, test `inv`.
  - Tap units and items to select them, All / Units / Items tabs, count and total XP, Clear, and one Feed button for everything. Favorites can't be picked. The server's `FeedUnit` already takes a list of up to 500.
  - Show the new level and power before feeding, using `XPCurve`. Leave out health and damage until task 19 adds them. Ask "are you sure" before feeding (8.1.10).
  - Also done when: the level shown before matches the level the server gives.
- [ ] **9. Inventory** (8.4.1). Picture `2 Inventory.png`. Layout `Inventory.lua`, test `inv`.
- [ ] **10. Inspect** (8.4.2). Pictures `3 Inspect.png`, `4 Inspect Ability Details.png`. Layout `Inspect.lua`, script `InspectOverlay.lua`, test `m_Inspect`. Only show trait slots that are unlocked. Don't name the evolved unit, because the Evolve screen keeps it a secret.
- [ ] **11. Evolve** (8.4.4). Pictures `25 Evolve Choose Unit.png`, `10 Evolve.png`. New menu that replaces `EvolveDialog`, using the existing `EvolveUnit` remote.
  - Choose a unit (only ones that can evolve), then your unit on the left, a black shadow on the right, requirements and the Evolve button in the middle.
- [ ] **12. Traits** (8.4.5). Picture `9 Traits.png`. Layout `Passives.lua`, script `PassiveMenu.lua`, test `m_Passives`.
- [ ] **13. Daily Rewards** (8.6.1). Picture `24 Daily Rewards.png`. Layout `Daily.lua`, test `m_Daily`. Six small boxes and a big day 7.
- [ ] **14. Quests** (8.6.1). Picture `12 Quests.png`. Layout `Quest.lua`, test `m_Quest`.
- [ ] **15. Lobby** (8.2.4). Picture `7 Lobby.png`. Layout `Party.lua`, test `m_Party`. One "Invite a player" box, always under the last player. Keep the party size at 4: the real number is decision 1.2.9.
- [ ] **16. Warp and main screen** (8.2.5, 8.2.2). Pictures `5 Warp.png`, `1 Main.png`. Layouts `Teleport.lua`, `HUD.lua`, tests `m_Teleport`, `hud`, `hud_rarity`. Buttons for menus that don't exist yet stay hidden.
- [ ] **17. Name above heads** (8.2.2). Title if they have one, name and level above every player, made by the server. There is no player level or title in the save yet, so show the name and hide what's missing.
  - Done when: it reads from player attributes and works with none set.

## Part C: fight core (Step 1, code only)

Only the parts that are plain logic and can be tested without Studio. Put numbers in a config. Don't wire them into the live game tonight.

- [ ] **18. Damage formula** (2.3.3). One module: move power x unit damage x element x crit x bonuses. Bonuses of the same kind add, different kinds multiply. The four elements aren't picked yet (1.2.7), so take the element multiplier as an input.
  - Done when: tests cover each part, zero, and very big numbers.
- [ ] **19. Unit stats** (2.4.1, 9.1.1). One module that gives health, damage, move speed, attack speed and crit from rarity, level and traits. Starter numbers in config, higher rarity means higher base.
  - Done when: tests show stats go up with level and rarity, and old saved units work.
- [ ] **20. Hit shapes** (2.3.2). Circle, cone, line and full area as plain math: given positions, who is hit.
  - Done when: tests cover inside, outside and right on the edge for each shape.
- [ ] **21. Ability slots and cooldowns** (2.2.1, 2.2.3, 1.2.8). Server-side state: slots 1 to 4, ultimate on 5, dash on Q, block on F, assists on Z and X. Refuses a move that is on cooldown or not owned.
  - Done when: tests cover ready, on cooldown, wrong slot, and two units with separate cooldowns.
- [ ] **22. Input buffer** (2.1.8). A press in the last 0.15 seconds of a move still counts.
  - Done when: tests cover just inside and just outside the 0.15 seconds.
- [ ] **23. Star rating** (7.3.7). Given the clear time and the level's star times, give 0 to 3 stars, and only the stars not earned before pay out. Add empty star times to `StageConfig`; the owner sets the real times and rewards.
  - Done when: tests show a replay never pays the same star twice, and a better time pays only the new stars.

## If everything above is done

- [ ] **24. Tests for what exists** (13.3.2): summon odds over 1,000,000 rolls against the set chances, feeding XP, trait rolls, and loading old saves.
- [ ] **25. Security check of every RemoteEvent** (13.3.1): fix clear holes, and list anything bigger in the report.

Then stop. Don't start other WBS items.

---

# Do not do tonight

**Needs a decision from the owner**

- Anime characters or original ones (1.2.1). Until then, no new character names, models or art.
- Casino (1.2.2). Don't design or build it.
- What is sold for Robux (1.2.4) and revive prices (1.2.10).
- What tickets are for (1.2.6), the four elements (1.2.7) and lobby size (1.2.9).
- How ??? gets its own summon.
- How phone players dash and block, since the fight screen has no buttons for them.
- Star times for each level, and what each star gives (7.3.7).

**Needs a person, Studio or art**

- Models, animations, effects, sound and maps (parts 3, 4, 5 and 7.1).
- Starting a real match (1.3.5) and teleports (7.1.6): they need a match place and its Place ID.
- Anything about how a fight feels (rest of Step 1).
- Fight, Results, Game Over and Fight Settings screens (8.3): build them with the first real match. Pictures `20`, `21`, `22` and `23` are ready.

**Later steps:** Start menu, Settings, Help, Shop, Index, Season Pass, Profile, raids, events, guilds and trading. The build order is at the end of the WBS.

---

# Morning report (agent fills this in)

Write it to `SummonBound-Overnight-Report.md`. Plain words, short:

1. **Done:** task number, what changed, how it was checked, commit.
2. **Needs a Studio test:** exactly what to click and what should happen.
3. **Skipped or blocked:** why.
4. **Starter numbers used:** where they are, so the owner can change them.
5. **Questions for the owner.**
6. **Preview pictures:** save one per finished menu in a new folder, `SummonBound Overnight Previews`, on the desktop.

Tick the boxes in this file as you go.

# In the morning (owner)

1. Read the report and look at the previews.
2. In Studio, save a backup copy of the place first, before connecting Rojo. Bringing in the new UI file replaces `StarterGui > GameMenus`, so changes made to it by hand in Studio are lost.
3. Import `Assets/UI/GameMenus.rbxmx` from the `SummonBound Files` folder, then run `tools/anime-theme.lua` in the Command Bar for the studs look. The README has the steps.
4. Connect Rojo. The finished scripts are already in the `SummonBound Files` folder, so they go into Studio when you accept the sync.
5. Press Play and try each menu, then save the place. If it's good, merge `claude/overnight` into `Main-Game-Scripts` on GitHub.
