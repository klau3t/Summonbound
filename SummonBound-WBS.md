# SummonBound: work breakdown structure (WBS)

Updated 2026-12-23 from your notes, FULL-GAME-WBS.md, the Lucidspark board and GitHub.
It has 282 work items in 13 parts.

How to read a line: **2.1.1** Player combat (CB1, L, Step 1)

- **2.1.1** is its place in the breakdown: part 2, group 1, item 1.
- **CB1** is the task's ID in FULL-GAME-TODO.md. Look there for the details and the "Done when" test. If it differs from this file, this file wins.
- **S, M, L** is the size: small, medium, large. **started** means some code already exists.
- **Step** is when to build it, from 0 to 6. See "Build order" at the end.

Pictures sit under the item they show. They live in the "SummonBound UI Mockups" folder, so keep that folder next to this file.
The to-do list for an agent is in SummonBound-TODO.md.

Where a line came from:

- no tag: your notes
- [full]: added from FULL-GAME-WBS.md
- [board]: added from the Lucidspark board
- [+]: missing from all of them, so I added it

## Overview

```
SummonBound
  1. Decisions and goals
      1.1 Goals
      1.2 Decide first
      1.3 Fix now in the code
  2. Combat
      2.1 Controls and movement
      2.2 Abilities
      2.3 Hits and damage
      2.4 Stats and elements
      2.5 Status effects and support
      2.6 Assist units (Z and X)
      2.7 Downed and revive
  3. Character models
      3.1 Shared bases and kits (make once)
      3.2 Rarity rules
      3.3 Launch roster: 52 units
      3.4 Update rosters
      3.5 Shiny and cosmetics
  4. Animations
      4.1 Shared set (make once)
      4.2 Special units
      4.3 Animation system and practice
  5. Effects and sound
      5.1 Visual effects
      5.2 Sound
  6. Enemies and AI
      6.1 Enemy basics
      6.2 Behavior
      6.3 Bosses
      6.4 Waves and drops
  7. Worlds and modes
      7.1 Maps
      7.2 Lobby
      7.3 Match flow
      7.4 Modes
  8. UI
      8.1 UI rules and shared pieces
      8.2 Lobby screens
      8.3 Match screens
      8.4 Unit and growth screens
      8.5 Summon screens
      8.6 Reward and shop screens
      8.7 Player and info screens
      8.8 First minute
  9. Unit growth
      9.1 Levels and balance
      9.2 Feed, evolve and traits
      9.3 Player level
      9.4 Later growth systems
  10. Summon and economy
      10.1 Currency and prices
      10.2 Summoning
      10.3 Selling
      10.4 AFK
      10.5 Crafting and mounts
  11. Social
      11.1 Playing together
      11.2 Guilds
      11.3 Trading
      11.4 Leaderboards
  12. Events
      12.1 Event system
      12.2 Quests
      12.3 Update plan
  13. Tech, safety and launch
      13.1 Speed
      13.2 Saving
      13.3 Safety and testing
      13.4 Running the game
      13.5 Launch
```

## 1. Decisions and goals

### 1.1 Goals

- **1.1.1** Core loop: summon, equip, fight, earn gems and coins, summon again (Step 0)
- **1.1.2** You play as the unit and use its abilities (DEC1, Step 0)
- **1.1.3** Players grind story worlds, raids and endless mode (Step 0)

### 1.2 Decide first

- **1.2.1** Confirm anime characters or original ones, and get permission for each series (DEC2, Step 0) [full]
  - Your notes and board use Dragon Ball, Naruto, Bleach and others. Using them without permission can get the game taken down
- **1.2.2** Casino: yes or no (DEC3, Step 0) [full]
  - The board's own rules note says you can't pretend to gamble or bet anything valuable. No casino work is planned below
- **1.2.3** Art rule sheet: body type, outline, colours, look of each rarity (DEC4, Step 0) [full]
- **1.2.4** What is sold for Robux, and what never is (DEC5, Step 4) [full]
- **1.2.5** When trading opens. Your notes have rules for it, the Full Game WBS says not at launch (DEC6, Step 4) [full]
- **1.2.6** What tickets are for. They are a main currency, but nothing spends them yet (Step 0) [+]
- **1.2.7** The four elements, and what beats what (Step 0) [+]
- **1.2.8** Key map, decided so far: WASD move, Space jump, Q dash, 1-4 basic abilities, 5 ultimate, F block, Z and X assists (Step 0)

  ![SummonBound-Controls](<SummonBound UI Mockups/SummonBound-Controls.png>)

- **1.2.9** Level lobby size: 16 in your notes, 8 for raids on the board, 4 in the code (Step 0) [+]
- **1.2.10** Revive prices. Your notes read as 8 Robux, then 25 after 2 deaths, and 25, 50, 100 for the team (Step 0) [+]

### 1.3 Fix now in the code

- **1.3.1** Set drop chances for every rarity, done in code but not play-tested (FIX1, S, Step 0) [full]
  - Gem summons: Uncommon 59.949%, Rare 30%, Epic 8%, Legendary 1.5%, Mythical 0.5%, Uber 0.05%, ??? 0.001%
  - Coin summons: Common 100%
- **1.3.2** Make summon slots, menu and odds agree: 8 cards plus a separate ??? strip, done in code but not play-tested (FIX2, S, Step 0) [full]
- **1.3.3** Make the save lock safe with two servers (FIX3, M, Step 0) [full]
- **1.3.4** Region check on paid random rolls (FIX4, S, Step 0) [full]
- **1.3.5** Make the party Start button start a match (FIX5, S, Step 0) [full]
- **1.3.6** Fill in World 1 levels and daily rewards 2-7 (FIX6, S, Step 0) [full]
- **1.3.7** Delete TempCurrencyPad (FIX7, S, Step 2) [full]
- **1.3.8** Match the x50 summon price, done: 3,000 gems and 6,000 coins (S, Step 0) [+]
- **1.3.9** Match the ??? trait slots: 5 on the board, 4 in the code (S, Step 0) [+]

## 2. Combat

### 2.1 Controls and movement

- **2.1.1** Player combat base: M1 combo, dash and 4 ability slots (CB1, L, Step 1)
  - Rare and below: one shared 3-hit M1 combo
  - Epic and above: own M1 combo for each unit
- **2.1.2** Side dash, plus forward and back dash with a different cooldown (S, Step 1)
- **2.1.3** I-frames for the whole dash (S, Step 1)
- **2.1.4** Block with F (M, Step 1)
  - How much damage it stops, and what breaks it [+]
- **2.1.5** Lock on to an enemy (M, Step 1)
  - Switch target, and drop the lock when the target dies [+]
- **2.1.6** Touch controls with auto-aim (CB2, M, Step 1) [full]
- **2.1.7** Input Action System for keys, touch and gamepad (CB3, M, Step 1) [full]
- **2.1.8** Input buffer (CB5, S, Step 1) [full]
- **2.1.9** Test dummy to hit (S, Step 1) [full]

### 2.2 Abilities

- **2.2.1** Rare and below: 4 abilities, on keys 1-4 (M, Step 1)
- **2.2.2** Epic and above: more than 4 abilities, 4 slots to equip them in, on keys 1-4 (M, Step 3)
- **2.2.3** Legendary and above: one ultimate, on key 5 (M, Step 3)
- **2.2.4** I-frames on certain abilities (S, Step 1)
- **2.2.5** Four move types: damage, damage over time, effect, support (M, Step 3) [board]
- **2.2.6** Save the equipped abilities for each unit (S, Step 3) [+]

### 2.3 Hits and damage

- **2.3.1** Server decides every hit (CB6, L, Step 1) [full]
- **2.3.2** Hit shapes: circle, cone, line, full area (CB7, M, Step 1) [full]
  - M1 hitbox: circle in front of the unit
  - Projectile M1 for some units
- **2.3.3** One damage formula, with tests (CB8, M, Step 1) [full]
- **2.3.4** Shields that block one hit per charge (CB12, S, Step 2) [full]

### 2.4 Stats and elements

- **2.4.1** Unit stats: health, damage, move speed, ability range, cooldown, attack speed, crit (M, Step 1)
  - Base stats depend on the character and rarity. Levels and traits change them
- **2.4.2** Crits (CB9, S, Step 3)
- **2.4.3** Four elements: strong, weak, and neutral to its own (CB10, M, Step 3)
- **2.4.4** Limits on stacked cooldown, speed and crit (S, Step 3) [+]

### 2.5 Status effects and support

- **2.5.1** Status effects: burn, bleed, poison, slow, stun, freeze, knockback, invulnerable (CB11, M, Step 3)
  - Each has an icon, a timer and a stacking rule [full]
- **2.5.2** Support moves: heals, crowd control and buffs (CB13, M, Step 3)
- **2.5.3** Bosses resist stun and freeze (S, Step 3) [+]

### 2.6 Assist units (Z and X)

- **2.6.1** Z and X bring in your two other units for one ability each (CB4, M, Step 3)
  - The Full Game WBS had a mid-fight swap instead. Your Z and X idea replaces it
- **2.6.2** Pick each assist ability in the inventory before battle (S, Step 3)
- **2.6.3** Assist cooldown, and whether assists can be hit (S, Step 3) [+]
- **2.6.4** Choose which equipped unit you play (S, Step 3) [+]

### 2.7 Downed and revive

- **2.7.1** Downed state, and revive by a teammate (CB14, M, Step 2)
- **2.7.2** Pay Robux to revive yourself (S, Step 4)
- **2.7.3** Everyone down: the game ends and a countdown to the lobby starts (S, Step 2)
- **2.7.4** At game over: return to the main menu, or pay Robux to revive the team (S, Step 4)
- **2.7.5** Pause the countdown while a purchase window is open (S, Step 4) [+]

## 3. Character models

### 3.1 Shared bases and kits (make once)

- **3.1.1** Base body: one R15 rig for every unit, faceless (MD1, M, Step 1)
- **3.1.2** Big and small body versions (MD2, S, Step 2) [full]
- **3.1.3** Blender start file (MD3, M, Step 1) [full]
- **3.1.4** Hair kit (MD5, M, Step 3) [full]
- **3.1.5** Clothes kit (M, Step 3) [+]
- **3.1.6** Speed budget per unit (MD6, S, Step 1) [full]
- **3.1.7** Check the unit model checker against newer rigs (MD7, S, Step 1) [full]

### 3.2 Rarity rules

- **3.2.1** Rare and below: simple design, no special animations or aura (Step 1)
- **3.2.2** Epic and above: detailed design, special animations and aura, better with each rarity (Step 3)
- **3.2.3** Rarity looks: Legendary glowing letters, Mythical red aura, Uber rainbow, ??? glitch and shake (M, Step 3, started) [board]

### 3.3 Launch roster: 52 units

- **3.3.1** Unit 1, for the fun-fight test (M, Step 1) [full]
- **3.3.2** Units 2-8, for the full loop (L, Step 3) [full]
- **3.3.3** The rest of the launch roster (PR4, L, Step 4)
  - 15 common/fodder, 12 uncommon, 10 rare, 8 epic, 5 legendary, 2 mythical
  - The Full Game WBS suggests 24 units. Your 52 is used here
- **3.3.4** Pick the final names from the board (S, Step 0) [board]
  - The board names 20 uncommon, 15 rare, 11 epic, 6 legendary and 3 mythical, so some must be cut or moved
  - No common units are named yet
- **3.3.5** Finish the move lists on the board (M, Step 3) [board]
  - Every uncommon unit on the board needs a 4th move. The slots are there but blank
  - Nanami, Freiza, Goku (SS1/2) and uncommon Sasuke are still blank

### 3.4 Update rosters

- **3.4.1** Update 2, Naruto: 47 units, built before launch (L, Step 4)
  - 15 common/fodder, 8 uncommon, 6 rare, 7 epic, 5 legendary, 3 mythical, 2 uber, 1 ???
- **3.4.2** Update 3, Bleach: 44 units, built before launch (L, Step 4)
  - 15 common, 6 uncommon, 5 rare, 8 epic, 4 legendary, 3 mythical, 2 uber, 1 ???

Each unit breaks down into:

- a. Design: name, element, role, abilities, shape test, drawing, colours
- b. Model: block out, hair, clothes, weapon, paint shading, weights
- c. Put in game: import, run the two checker tools, card picture
- d. Test: lobby, fight, inventory, summon reveal, phone

### 3.5 Shiny and cosmetics

- **3.5.1** Shiny units, with a special aura at any rarity (MD8, M, Step 5)
- **3.5.2** Skins (MD9, M, Step 5) [full]
- **3.5.3** Unit cosmetics (M, Step 4, started)
- **3.5.4** Equipped units follow you in the lobby (MD10, S, Step 5) [full]

## 4. Animations

### 4.1 Shared set (make once)

- **4.1.1** Idle, run, walk, jump, fall, land and dash (AN1, M, Step 1)
- **4.1.2** Block and reviving (S, Step 2)
- **4.1.3** Getting hit: light hit, heavy hit, knockdown, get up, stun (AN2, M, Step 1)
- **4.1.4** Ragdoll on knockback and on death (M, Step 1)
- **4.1.5** One shared animation and particle for each status effect (M, Step 3)
- **4.1.6** 3-hit combos: fists, sword, magic (AN3, M, Step 1) [full]
- **4.1.7** Enemies: walk, attack, dash, ragdoll, jump, shoot (AN4, M, Step 2)

### 4.2 Special units

- **4.2.1** Epic and above: own idle, M1 combo, ability animations and win pose (AN5, L, Step 3)
- **4.2.2** Legendary and above: intro when loading into a level (M, Step 4)
- **4.2.3** Legendary and above: special death animation (M, Step 4)

Each move breaks down into:

- a. Plan: film yourself or find a reference
- b. Pose: guard, wind-up, hit, end
- c. Polish: offset the body, add drag to hair, cape and sword
- d. Put in game: Hit event, Action priority, upload, id in AssetIds.lua
- e. Check at game camera distance

### 4.3 Animation system and practice

- **4.3.1** Module that plays moves and handles the Hit event (AN6, M, Step 1) [full]
- **4.3.2** Try Animation Graphs and pick one approach (AN7, S, Step 1) [full]
- **4.3.3** Remake the practice punch on the R15 base (AN8, S, Step 1) [full]

## 5. Effects and sound

### 5.1 Visual effects

- **5.1.1** Effect kit: slash, impact, ring, beam, explosion and more (VX1, M, Step 2) [full]
- **5.1.2** Rare and below: few or no ability effects (S, Step 3)
- **5.1.3** Epic and above: more effects, better with each rarity (L, Step 3)
- **5.1.4** Hit feedback: hitstop, shake, flash, knockback, particles, sound (VX2, M, Step 1)
- **5.1.5** Camera shake, with an off switch (VX3, S, Step 1)
- **5.1.6** Damage numbers and healing numbers (VX4, S, Step 1)
- **5.1.7** Element colours used everywhere (VX5, M, Step 3) [full]
- **5.1.8** Performance mode for phones, tablets and weak computers (VX6, M, Step 4)
- **5.1.9** Short intro on the biggest move for Mythical and up (VX7, M, Step 4) [full]

### 5.2 Sound

- **5.2.1** Fight sounds (AU1, M, Step 2)
  - Fewer for Rare and below, more for Epic and above
  - M1 and dash sounds change by character
- **5.2.2** Music for each world, raid and event, plus boss, win and lose (AU2, M, Step 2)
- **5.2.3** Volume sliders: master, sound effects, UI, music (AU3, S, Step 4)
- **5.2.4** Lobby music and click sounds (S, Step 3, started) [board]

## 6. Enemies and AI

### 6.1 Enemy basics

- **6.1.1** Enemy base: health, speed, path, attack, dash (EN1, M, Step 2)
- **6.1.2** First enemy types for World 1, including tank and healer (EN3, M, Step 2)
- **6.1.3** Special types: flying, invisible, elite (EN9, M, Step 4)
- **6.1.4** More types: speedster, flame, ice, killer, toxic, necromancer, banner (L, Step 4)
- **6.1.5** Random type on spawn. The chance rises with difficulty and world (M, Step 4)
- **6.1.6** Types can stack (M, Step 4)
  - Limit on stacks, and pairs that can't mix [+]
- **6.1.7** Clear look and icon for each type (S, Step 4) [+]

### 6.2 Behaviour

- **6.2.1** Position, kite and take space instead of chasing (EN4, L, Step 3)
- **6.2.2** Dash out of attacks and projectiles, by chance (M, Step 3)
- **6.2.3** Target players who are reviving, or who heal a lot (M, Step 3)
- **6.2.4** Defend healers, necromancers, banners and tanks (M, Step 3)
- **6.2.5** Difficulty raises stats and the chance of each behaviour (EN8, S, Step 4)
- **6.2.6** Fair warnings before strong hits (EN5, M, Step 2) [full]
- **6.2.7** Only 2-3 enemies attack at a time (EN6, S, Step 2) [full]
- **6.2.8** Unstuck check for enemies that can't reach a player (S, Step 2) [+]

### 6.3 Bosses

- **6.3.1** World 1 boss: 3 attacks, 2 phases (EN7, L, Step 2)
- **6.3.2** Raid bosses (L, Step 5)

### 6.4 Waves and drops

- **6.4.1** Wave config (EN2, M, Step 2) [full]
- **6.4.2** Split waves into parts, such as 60 enemies as 15, 20, 25 (S, Step 2)
- **6.4.3** World items dropped by enemies (M, Step 3)
- **6.4.4** Event items dropped while an event is on (S, Step 5)
- **6.4.5** Glowing ground drops. Colour and animation show the rarity (S, Step 3)
- **6.4.6** Each player gets their own drops (S, Step 3) [+]
- **6.4.7** Wave size and enemy health scale with player count (S, Step 3) [+]

## 7. Worlds and modes

### 7.1 Maps

- **7.1.1** Map rules and a fun grey-box map (WD1, M, Step 2) [full]
- **7.1.2** World 1: planet Namek, with Namek enemies (WD2, L, Step 2)
  - Own sky, props, lighting, art and sounds, like every map
- **7.1.3** World 2, with the Naruto update (L, Step 4) [full]
- **7.1.4** World 3, with the Bleach update (L, Step 4) [full]
- **7.1.5** Reusable prop kit (WD3, M, Step 4) [full]
- **7.1.6** Separate places for the lobby, worlds, raids and events (WD5, M, Step 2, started)
  - Teleport the whole lobby together, and retry if it fails [+]

### 7.2 Lobby

- **7.2.1** Lobby layout and stations: summon, evolve, traits, play (WD4, M, Step 3)
- **7.2.2** Quest NPCs that walk around (S, Step 3, started) [board]
- **7.2.3** Faster movement on roads and paths (S, Step 3) [board]
- **7.2.4** Day and night depending on where you are (S, Step 5) [board]
- **7.2.5** Parkour section (M, Step 5) [board]
- **7.2.6** Hyperbolic time chamber training area (M, Step 5) [board]

### 7.3 Match flow

- **7.3.1** Full flow: ready, intro, waves, boss, rewards, result (WD6, M, Step 2)
- **7.3.2** Vote to skip waves (WD7, S, Step 3)
- **7.3.3** Auto-skip, on or off (S, Step 3)
- **7.3.4** After a win or loss: retry, next level, return to lobby (WD8, S, Step 2)
- **7.3.5** Rejoin after a disconnect (WD9, M, Step 4)
- **7.3.6** Buy or craft 1.5x speed and more waves at once (M, Step 5) [board]
- **7.3.7** Star rating: earn up to 3 stars per level, and more stars give extra rewards (M, Step 4)
  - Stars depend on how fast you finish the level: the faster you finish, the more stars
  - Each star's reward is one-time: you get it once per level, not again on replays
  - Stars show on the results screen (8.3.8)

### 7.4 Modes

- **7.4.1** Story: 8 levels per world (L, Step 4)
- **7.4.2** Difficulties: normal, extreme, nightmare (M, Step 4)
- **7.4.3** Endless mode (M, Step 4)
- **7.4.4** Raids: own maps, rewards and enemies, harder than story (L, Step 5)
  - 8 players, and 1.25x rewards for most damage [board]
  - Entry costs coins [board]
- **7.4.5** Daily and weekly raids with basic rewards (M, Step 5)
- **7.4.6** Raid shop (M, Step 5)
- **7.4.7** Event maps and rewards (M, Step 5)
- **7.4.8** Trading raid (M, Step 6)
- **7.4.9** Boss you can only beat once for its reward (S, Step 5) [board]
- **7.4.10** Twist system for levels, with a daily challenge (WD10, M, Step 5) [full]
- **7.4.11** Tower: floors that get harder (L, Step 6) [full]
- **7.4.12** Weekly race with a leaderboard (M, Step 6) [full]

## 8. UI

### 8.1 UI rules and shared pieces

- **8.1.1** One menu at a time (UI9, S, Step 3)
- **8.1.2** Open, close and press animations (UI5, S, Step 3, started)
- **8.1.3** One-page style sheet (UI1, M, Step 2) [full]
  - GitHub has two unmerged UI ideas to choose from: the design book and the medieval menu [+]
- **8.1.4** Shared pieces: button, tab, card, popup and more (UI2, M, Step 2) [full]
- **8.1.5** Tap target and text sizes (UI3, S, Step 2) [full]
- **8.1.6** Phone layout (UI4, S, Step 2) [full]
- **8.1.7** Loading, empty and error states (UI6, S, Step 3) [full]
- **8.1.8** Red badges only for free rewards (UI7, S, Step 3) [full]
- **8.1.9** Never use colour alone (UI8, S, Step 3) [full]
- **8.1.10** Confirm before selling, feeding, evolving or spending Robux (S, Step 3) [+]

### 8.2 Lobby screens

- **8.2.1** Start menu: play button and update news (SC30, S, Step 4)

  ![Start Menu](<SummonBound UI Mockups/19 Start Menu.png>)

- **8.2.2** HUD (SC1, M, Step 3, started)
  - Left: play, quest, inventory, warp
  - Bottom left: tickets, coins, gems
  - Unit display: three rectangles with their own animations
  - Top right: active quest alerts
  - Top left: settings, profile, guilds, index and help buttons
  - Above every player's head, in the lobby and in fights: title (if they have one), name and level

  ![Main](<SummonBound UI Mockups/1 Main.png>)

- **8.2.3** Play menu: worlds, raids, events, level, difficulty, previews (SC2, M, Step 3, started)

  ![Play](<SummonBound UI Mockups/6 Play.png>)

- **8.2.4** Party menu: search, friend filter, kick, members' units and level (SC3, S, Step 3, started)

  ![Lobby](<SummonBound UI Mockups/7 Lobby.png>)

- **8.2.5** Warp menu (SC4, S, Step 3, started)

  ![Warp](<SummonBound UI Mockups/5 Warp.png>)

### 8.3 Match screens

- **8.3.1** Fight HUD: abilities, ultimate, Z and X (no dash or block buttons) (SC5, M, Step 2) [full]

  ![Fight Screen](<SummonBound UI Mockups/20 Fight Screen.png>)

- **8.3.2** Boss bar (SC6, S, Step 2) [full]
- **8.3.3** Wave banner (SC7, S, Step 2) [full]
- **8.3.4** Story line box (SC8, S, Step 2) [full]
- **8.3.5** Health bars above every player's head, yours too (no health bars on the screen edges), and a marker on downed players (SC9, S, Step 3) [full]
- **8.3.6** Downed and game-over screens (S, Step 2) [+]
  - Game over: dark screen with a "beaten by" card, wave reached, fallen team, revive countdown, try again and back to lobby
  - The "beaten by" card shows whichever enemy beat you, not only bosses
  - Fallen Legendary and above units play their own special animation here (see 4.2.3)
  - Fallen units below Legendary share one normal animation

  ![Game Over](<SummonBound UI Mockups/23 Game Over.png>)

- **8.3.7** Rewards screen (SC10, M, Step 2) [full]
- **8.3.8** Result screen (SC11, M, Step 2) [full]
  - Top three players' characters on one side, scoreboard of every player on the other, rewards below

  ![Results](<SummonBound UI Mockups/22 Results.png>)

- **8.3.9** Fight settings menu, opened with a gear icon (the fight keeps going) (SC12, S, Step 2) [full]

  ![Fight Settings](<SummonBound UI Mockups/21 Fight Settings.png>)

### 8.4 Unit and growth screens

- **8.4.1** Inventory: units, items, cosmetics (SC13, M, Step 3, started)
  - Side panel on the right with stats and description
  - Unit buttons: feed, sell, inspect, equip

  ![Inventory](<SummonBound UI Mockups/2 Inventory.png>)

- **8.4.2** Inspect menu: abilities, traits, stats at any level (SC14, S, Step 3, started)

  ![Inspect](<SummonBound UI Mockups/3 Inspect.png>)

  ![Inspect Ability Details](<SummonBound UI Mockups/4 Inspect Ability Details.png>)

- **8.4.3** Upgrade panel with before and after numbers (SC15, M, Step 3) [full]
  - Select units and items from your inventory, then press Feed once to feed them all
  - Favorite units cannot be picked

  ![Upgrade](<SummonBound UI Mockups/11 Upgrade.png>)

- **8.4.4** Evolve menu, at the evolve place (SC16, S, Step 4, started)
  - First choose a unit from your inventory; only units that can evolve show
  - Then: your unit on one side, a shadow of what it becomes on the other, requirements and the Evolve button in the middle

  ![Evolve Choose Unit](<SummonBound UI Mockups/25 Evolve Choose Unit.png>)

  ![Evolve](<SummonBound UI Mockups/10 Evolve.png>)

- **8.4.5** Trait menu, at the trait place (SC17, M, Step 4, started)

  ![Traits](<SummonBound UI Mockups/9 Traits.png>)

- **8.4.6** Index: all units, with locked ones shadowed (SC18, M, Step 5)

  ![Index](<SummonBound UI Mockups/13 Index.png>)

### 8.5 Summon screens

- **8.5.1** Summon menu: several coin and gem banners, odds, timer (SC19, M, Step 3, started)
  - Mythical and Uber on two tall cards on the left, the other six on smaller cards on the right (2 Uncommon, 2 Rare, 1 Epic, 1 Legendary)
  - The chance is on each unit (no separate chance list)
  - x1, x10 and x50 price buttons underneath; no auto-sell switch on this screen

  ![Summon](<SummonBound UI Mockups/8 Summon.png>)

- **8.5.2** CSGO-style selection, then a reveal (SC20, S, Step 3, started)
- **8.5.3** Auto-sell by rarity (SC21, S, Step 4) [full]

### 8.6 Reward and shop screens

- **8.6.1** Quest menu (SC23, S, Step 4, started)
  - Daily rewards get their own screen: six small boxes and a big box for day 7 (SC22, S, Step 4, started)

  ![Quests](<SummonBound UI Mockups/12 Quests.png>)

  ![Daily Rewards](<SummonBound UI Mockups/24 Daily Rewards.png>)

- **8.6.2** Shop (SC24, M, Step 4) [full]

  ![Shop](<SummonBound UI Mockups/14 Shop.png>)

- **8.6.3** Season pass (SC25, M, Step 5) [full]

  ![Season Pass](<SummonBound UI Mockups/15 Season Pass.png>)

- **8.6.4** Codes box, in settings (SC26, S, Step 4)

### 8.7 Player and info screens

- **8.7.1** Settings (SC27, M, Step 4)

  ![Settings](<SummonBound UI Mockups/16 Settings.png>)

- **8.7.2** Profile (SC28, M, Step 5)
  - Add friend button sends a Roblox friend request

  ![Profile](<SummonBound UI Mockups/17 Profile.png>)

- **8.7.3** Physical leaderboards (SC29, S, Step 5)
- **8.7.4** Help: wiki of mechanics, items, units and places (SC31, M, Step 4)

  ![Help](<SummonBound UI Mockups/18 Help.png>)

- **8.7.5** Later screens: events, guild, trade, emote wheel (SC32, L, Step 5)

### 8.8 First minute

- **8.8.1** Guide to the summon area, first 10-roll, mission to play level 1 (UI10, L, Step 3)
  - First roll has up to 3x extra luck
  - Mission reward: two 3x luck potions
- **8.8.2** Glowing arrows that teach the basics (UI11, S, Step 3)
- **8.8.3** Skip button for the whole tutorial (S, Step 3)
- **8.8.4** New player offer: 50% off summons and 1 hour of 2x luck (S, Step 4) [board]

## 9. Unit growth

### 9.1 Levels and balance

- **9.1.1** Stat formula: (base x level growth) x traits (PR1, M, Step 3)
- **9.1.2** Higher rarity has higher base stats (S, Step 3)
- **9.1.3** New characters are stronger (S, Step 4)
  - Limit how much stronger, so older units stay useful [+]
- **9.1.4** Unit XP and level cap (M, Step 3, started)
- **9.1.5** How match XP is shared between your unit and the assists (S, Step 3) [+]
- **9.1.6** A role for each unit (PR2, M, Step 3) [full]
- **9.1.7** Uncommon and Rare units stay useful (PR3, M, Step 4) [full]
- **9.1.8** Rule: never weaken paid units for nothing (PR5, S, Step 4) [full]

### 9.2 Feed, evolve and traits

- **9.2.1** Feed units for XP (M, Step 3, started)
- **9.2.2** Evolve units (M, Step 4, started)
- **9.2.3** Traits: roll, and lock with coins (M, Step 4, started)
  - Slots: Legendary 1, Mythical 2, Uber 3, ??? 5 [board]

### 9.3 Player level

- **9.3.1** Player XP and level, needed for trading and the highest level board (M, Step 3) [+]
- **9.3.2** What each level unlocks (S, Step 3) [+]

### 9.4 Later growth systems

- **9.4.1** Gear: 2 slots (L, Step 6) [full]
- **9.4.2** Stat grades (M, Step 6) [full]
- **9.4.3** Mutations (M, Step 6) [board]
- **9.4.4** Gadgets (M, Step 6) [board]
- **9.4.5** Training missions and adventures for spare units (M, Step 6) [board]

## 10. Summon and economy

### 10.1 Currency and prices

- **10.1.1** Three main currencies: tickets, coins, gems (EC6, S, Step 3, started)
- **10.1.2** Raid and event currencies (S, Step 5)
- **10.1.3** Money sheet: what everything pays and costs (EC1, M, Step 3) [full]
- **10.1.4** More storage, bought with gems (EC7, S, Step 4, started)

### 10.2 Summoning

- **10.2.1** Coin and gem banners (M, Step 3, started)
- **10.2.2** Summon prices (S, Step 3, started) [board]
  - Gems: 75 for 1, 700 for 10, 3,000 for 50
  - Coins: 150 for 1, 1,250 for 10, 6,000 for 50
- **10.2.3** Luck potions (S, Step 3)
- **10.2.4** Pity counter (EC2, S, Step 3) [full]
- **10.2.5** Pity carries over between banners (EC3, S, Step 3) [full]
- **10.2.6** Follow Roblox's paid random item rules (EC4, M, Step 4) [full]

### 10.3 Selling

- **10.3.1** Purchases that survive crashes (EC5, M, Step 4) [full]
- **10.3.2** Kid-safe selling (EC8, S, Step 4) [full]
- **10.3.3** Donations, for the top donator board (S, Step 5)

### 10.4 AFK

- **10.4.1** Premium player AFK perk (M, Step 5)
- **10.4.2** AFK area: 5 gems and 15 coins every 5 minutes, moves you in after 15 minutes (M, Step 5) [board]
  - Daily cap, so it doesn't replace playing [+]

### 10.5 Crafting and mounts

- **10.5.1** Crafting: speed boost, extra waves, entry to AFK and some raids (L, Step 6) [board]
- **10.5.2** Rainbow dragon mount (M, Step 6) [board]

## 11. Social

### 11.1 Playing together

- **11.1.1** Level lobbies for up to 16 players (SO1, M, Step 3, started)
- **11.1.2** Quick match (SO2, M, Step 4) [full]
- **11.1.3** Bonuses for having friends in your game (SO3, S, Step 5)
- **11.1.4** Emotes (SO4, S, Step 4)
- **11.1.5** Quick messages, such as "Help me!" and "Ready", for players without chat (S, Step 4) [+]

### 11.2 Guilds

- **11.2.1** Create and join guilds (SO5, L, Step 5)
  - Filter names, ranks, weekly shared goal [full]

### 11.3 Trading

- **11.3.1** Trade between players (SO6, L, Step 6)
  - Both confirm twice, with a history, and safe in a crash [full]
- **11.3.2** Unlock: level 25, and finish the trading raid (S, Step 6)
- **11.3.3** Fair trade rule: must meet 50% of the value (M, Step 6)
  - Needs a value for every unit and item [+]

### 11.4 Leaderboards

- **11.4.1** Most endless waves, highest level, top donators (M, Step 5)
- **11.4.2** Rewards for endless rank, with score checks (M, Step 5) [board]

## 12. Events

### 12.1 Event system

- **12.1.1** Events made from config, with own maps, items and rewards (LV1, M, Step 5)
  - Idea for later: a raid or event summon banner with the units on a spotlight stage (mockup 26)

  ![Raid or Event Banner (for later)](<SummonBound UI Mockups/26 Raid or Event Banner (for later).png>)

- **12.1.2** Weekend bonus (LV2, S, Step 5) [full]
- **12.1.3** Server-wide boss each season (LV3, M, Step 5) [full]
- **12.1.4** Limited-time raids run by the team ("admin abuse") (M, Step 5) [board]
- **12.1.5** Season dress-up (LV5, M, Step 5) [full]
- **12.1.6** One minigame at most, such as anime flappy bird (LV7, S, Step 5) [full]

### 12.2 Quests

- **12.2.1** Daily quests (LV4, M, Step 4, started)
- **12.2.2** NPC quests (M, Step 3, started) [board]
- **12.2.3** Event quests (S, Step 5) [+]

### 12.3 Update plan

- **12.3.1** Updates 2 and 3 finished before launch (LV6, L, Step 4)
- **12.3.2** Plan for putting updates live: warn, save, restart servers (S, Step 4) [+]

## 13. Tech, safety and launch

### 13.1 Speed

- **13.1.1** Pick a cheap test phone and check everything on it (TE1, M, Step 2) [full]
- **13.1.2** World streaming and light distant models (TE2, S, Step 3) [full]
- **13.1.3** Speed budget per scene (TE3, S, Step 2) [full]

### 13.2 Saving

- **13.2.1** Player data saved, with retries (M, Step 3, started) [+]
- **13.2.2** Safe handover between lobby and match servers (M, Step 2) [+]
- **13.2.3** Save new things: player level, tutorial step, story progress, settings (M, Step 3) [+]
- **13.2.4** Way to restore or delete a player's data (S, Step 4) [+]

### 13.3 Safety and testing

- **13.3.1** Security pass on every RemoteEvent (TE4, M, Step 4) [full]
- **13.3.2** Tests for damage, rolls, pity, XP and saves (TE5, M, Step 3) [full]
- **13.3.3** Practice room (TE9, S, Step 4) [full]
- **13.3.4** Playtest with 5 new people (S, Step 3) [+]

### 13.4 Running the game

- **13.4.1** Tracking (TE6, M, Step 4) [full]
- **13.4.2** Change numbers live (TE7, S, Step 4) [full]
- **13.4.3** Staff tools (TE8, S, Step 4) [full]
- **13.4.4** Regular backups of the Studio place, since maps and UI aren't on GitHub (S, Step 0) [+]

### 13.5 Launch

- **13.5.1** Icon, thumbnails and video (TE10, S, Step 4) [full]
- **13.5.2** Age-rating form, and Roblox's steps for reaching under-16 players (TE11, S, Step 4) [full]
- **13.5.3** Media account with clips of development and mechanics (M, Step 3) [board]
- **13.5.4** Discord (S, Step 4) [board]
- **13.5.5** Launch day plan: who watches for bugs, how to roll back (S, Step 4) [+]

## Build order

Finish one step before starting the next.

- **Step 0, Safe base** (21 items): 1.1.1, 1.1.2, 1.1.3, 1.2.1, 1.2.2, 1.2.3, 1.2.6, 1.2.7, 1.2.8, 1.2.9, 1.2.10, 1.3.1, 1.3.2, 1.3.3, 1.3.4, 1.3.5, 1.3.6, 1.3.8, 1.3.9, 3.3.4, 13.4.4
- **Step 1, Fun fight** (31 items): 2.1.1, 2.1.2, 2.1.3, 2.1.4, 2.1.5, 2.1.6, 2.1.7, 2.1.8, 2.1.9, 2.2.1, 2.2.4, 2.3.1, 2.3.2, 2.3.3, 2.4.1, 3.1.1, 3.1.3, 3.1.6, 3.1.7, 3.2.1, 3.3.1, 4.1.1, 4.1.3, 4.1.4, 4.1.6, 4.3.1, 4.3.2, 4.3.3, 5.1.4, 5.1.5, 5.1.6
- **Step 2, One level** (38 items): 1.3.7, 2.3.4, 2.7.1, 2.7.3, 3.1.2, 4.1.2, 4.1.7, 5.1.1, 5.2.1, 5.2.2, 6.1.1, 6.1.2, 6.2.6, 6.2.7, 6.2.8, 6.3.1, 6.4.1, 6.4.2, 7.1.1, 7.1.2, 7.1.6, 7.3.1, 7.3.4, 8.1.3, 8.1.4, 8.1.5, 8.1.6, 8.3.1, 8.3.2, 8.3.3, 8.3.4, 8.3.6, 8.3.7, 8.3.8, 8.3.9, 13.1.1, 13.1.3, 13.2.2
- **Step 3, The loop** (81 items): 2.2.2, 2.2.3, 2.2.5, 2.2.6, 2.4.2, 2.4.3, 2.4.4, 2.5.1, 2.5.2, 2.5.3, 2.6.1, 2.6.2, 2.6.3, 2.6.4, 3.1.4, 3.1.5, 3.2.2, 3.2.3, 3.3.2, 3.3.5, 4.1.5, 4.2.1, 5.1.2, 5.1.3, 5.1.7, 5.2.4, 6.2.1, 6.2.2, 6.2.3, 6.2.4, 6.4.3, 6.4.5, 6.4.6, 6.4.7, 7.2.1, 7.2.2, 7.2.3, 7.3.2, 7.3.3, 8.1.1, 8.1.2, 8.1.7, 8.1.8, 8.1.9, 8.1.10, 8.2.2, 8.2.3, 8.2.4, 8.2.5, 8.3.5, 8.4.1, 8.4.2, 8.4.3, 8.5.1, 8.5.2, 8.8.1, 8.8.2, 8.8.3, 9.1.1, 9.1.2, 9.1.4, 9.1.5, 9.1.6, 9.2.1, 9.3.1, 9.3.2, 10.1.1, 10.1.3, 10.2.1, 10.2.2, 10.2.3, 10.2.4, 10.2.5, 11.1.1, 12.2.2, 13.1.2, 13.2.1, 13.2.3, 13.3.2, 13.3.4, 13.5.3
- **Step 4, Small launch** (63 items): 1.2.4, 1.2.5, 2.7.2, 2.7.4, 2.7.5, 3.3.3, 3.4.1, 3.4.2, 3.5.3, 4.2.2, 4.2.3, 5.1.8, 5.1.9, 5.2.3, 6.1.3, 6.1.4, 6.1.5, 6.1.6, 6.1.7, 6.2.5, 7.1.3, 7.1.4, 7.1.5, 7.3.5, 7.3.7, 7.4.1, 7.4.2, 7.4.3, 8.2.1, 8.4.4, 8.4.5, 8.5.3, 8.6.1, 8.6.2, 8.6.4, 8.7.1, 8.7.4, 8.8.4, 9.1.3, 9.1.7, 9.1.8, 9.2.2, 9.2.3, 10.1.4, 10.2.6, 10.3.1, 10.3.2, 11.1.2, 11.1.4, 11.1.5, 12.2.1, 12.3.1, 12.3.2, 13.2.4, 13.3.1, 13.3.3, 13.4.1, 13.4.2, 13.4.3, 13.5.1, 13.5.2, 13.5.4, 13.5.5
- **Step 5, Grow** (35 items): 3.5.1, 3.5.2, 3.5.4, 6.3.2, 6.4.4, 7.2.4, 7.2.5, 7.2.6, 7.3.6, 7.4.4, 7.4.5, 7.4.6, 7.4.7, 7.4.9, 7.4.10, 8.4.6, 8.6.3, 8.7.2, 8.7.3, 8.7.5, 10.1.2, 10.3.3, 10.4.1, 10.4.2, 11.1.3, 11.2.1, 11.4.1, 11.4.2, 12.1.1, 12.1.2, 12.1.3, 12.1.4, 12.1.5, 12.1.6, 12.2.3
- **Step 6, Late** (13 items): 7.4.8, 7.4.11, 7.4.12, 9.4.1, 9.4.2, 9.4.3, 9.4.4, 9.4.5, 10.5.1, 10.5.2, 11.3.1, 11.3.2, 11.3.3

## Left out on purpose

- **Casino, wheels, chips, paid keys and pit-fight betting** (board): only the decision is here (1.2.2).
- **Face kit** (MD4 in the Full Game WBS): your units are faceless.
- **Curses:** the Full Game WBS skips them too.
- **24 units, 5 levels per world, and Normal and Hard** (Full Game WBS): your own numbers are used instead.
