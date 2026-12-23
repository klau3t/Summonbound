# THE GAME: work breakdown structure (WBS)

Made 2026-12-21 from FULL-GAME-TODO.md. It has all 154 tasks from that list, plus 14 lines
for work the list describes but never gave an ID (such as World 2 and the game modes).

How to read a line: **2.1.1** Player combat (CB1, L, Step 1)

- **2.1.1** is its place in the breakdown: part 2, group 1, item 1.
- **CB1** is the task's ID in FULL-GAME-TODO.md. Look there for the details and the "Done when" test.
- **S, M, L** is the size: small, medium, large. **started** means some code already exists.
- **Step** is when to build it, from 0 to 6. See "Build order" at the end.

Tick tasks off in FULL-GAME-TODO.md, not here, so there is only one list to keep up to date.

## Overview

```
THE GAME
  1. Decisions and safe base
      1.1 Decide first
      1.2 Fix now in the code
  2. Combat
      2.1 Controls and feel
      2.2 Hits and damage
  3. Character models
      3.1 Shared bases and kits (make once)
      3.2 Launch roster
      3.3 Extras after launch
  4. Animations
      4.1 Shared set (make once)
      4.2 Animations for special units
      4.3 Animation system and practice
  5. Effects and sound
      5.1 Visual effects
      5.2 Sound
  6. Enemies and AI
      6.1 Enemy basics
      6.2 Smart behavior
      6.3 Bosses and later enemies
  7. Worlds and modes
      7.1 Maps
      7.2 Match flow
      7.3 Modes
  8. UI
      8.1 UI rules and shared pieces
      8.2 Lobby screens
      8.3 Match screens
      8.4 Unit and growth screens
      8.5 Summon screens
      8.6 Reward and shop screens
      8.7 Player and info screens
      8.8 First 10 minutes
  9. Unit growth
      9.1 Levels and balance
      9.2 Later growth systems
  10. Summon and economy
      10.1 Currency and prices
      10.2 Fair summoning
      10.3 Selling
  11. Social
      11.1 Playing together
      11.2 Later social features
  12. Events
      12.1 Event system
      12.2 Update plan
  13. Tech, safety and launch
      13.1 Speed
      13.2 Safety and testing
      13.3 Running the game
      13.4 Store page and launch
```

## 1. Decisions and safe base

### 1.1 Decide first

- **1.1.1** Playable unit, placed units, or both (DEC1, your decision, Step 0)
- **1.1.2** Original characters: 12 names, looks and powers (DEC2, your decision, Step 0)
- **1.1.3** Casino: yes or no (nothing is planned until you decide) (DEC3, your decision, Step 0)
- **1.1.4** Art rule sheet (DEC4, your decision, Step 0)
- **1.1.5** What is sold for Robux, and what never is (DEC5, your decision, Step 4)
- **1.1.6** No trading at launch: agree it (DEC6, your decision, Step 4)

### 1.2 Fix now in the code

- **1.2.1** Set drop chances for Mythical, Uber and ??? (FIX1, S, Step 0)
- **1.2.2** Make summon slots, menu and odds agree (FIX2, S, Step 0)
- **1.2.3** Make the save lock safe with two servers (FIX3, M, Step 0)
- **1.2.4** Region check on paid random rolls (FIX4, S, Step 0)
- **1.2.5** Make the party Start button start a match (FIX5, S, Step 0)
- **1.2.6** Fill in World 1 levels and daily days 2-7 (FIX6, S, Step 0)
- **1.2.7** Delete TempCurrencyPad (FIX7, S, Step 2)

## 2. Combat

### 2.1 Controls and feel

- **2.1.1** Player combat: 3-hit combo, dash, 4 moves (CB1, L, Step 1)
- **2.1.2** Touch controls with auto-aim (CB2, M, Step 1)
- **2.1.3** Input Action System for keys, touch and gamepad (CB3, M, Step 1)
- **2.1.4** Swap to your second unit mid-fight (CB4, M, Step 1)
- **2.1.5** Input buffer (CB5, S, Step 1)
- **2.1.6** Test dummy to hit (new line, Step 1)

### 2.2 Hits and damage

- **2.2.1** Server decides every hit (CB6, L, Step 1)
- **2.2.2** Hit shapes: circle, cone, line, full area (CB7, M, Step 1)
- **2.2.3** One damage formula, with tests (CB8, M, Step 1)
- **2.2.4** Crits (CB9, S, Step 3)
- **2.2.5** Elements: 4 with weak and strong (CB10, M, Step 3)
- **2.2.6** Status effects: Burn, Slow, Stun, Freeze, Knockback (CB11, M, Step 3)
- **2.2.7** Shields that block one hit per charge (CB12, S, Step 2)
- **2.2.8** Support moves: heal, damage boost, speed boost (CB13, M, Step 3)
- **2.2.9** Downed, revive and retry (CB14, S, Step 2)

## 3. Character models

### 3.1 Shared bases and kits (make once)

- **3.1.1** Base body: one blocky R15 rig (MD1, M, Step 1)
- **3.1.2** Big and small body versions (MD2, S, Step 2)
- **3.1.3** Blender start file (MD3, M, Step 1)
- **3.1.4** Face kit (MD4, M, Step 3)
- **3.1.5** Hair kit (MD5, M, Step 3)
- **3.1.6** Speed budget per unit (MD6, S, Step 1)
- **3.1.7** Check the unit model checker against newer rigs (MD7, S, Step 1)

### 3.2 Launch roster

- **3.2.1** 24 units: 6 Common, 5 Uncommon, 5 Rare, 4 Epic, 3 Legendary, 1 Mythical (PR4, M, Step 4)
  - **3.2.1.1** Unit 1, for the fun-fight test (new line, Step 1)
  - **3.2.1.2** Units 2-8, for the full loop (new line, Step 3)
  - **3.2.1.3** Units 9-24, for launch (new line, Step 4)

Each unit breaks down into:

- a. Design: idea, shape test, drawing, colors
- b. Model: block out, hair, clothes, face, weapon, paint shading, weights
- c. Put in game: import, run the two checker tools, card picture
- d. Test: lobby, fight, inventory, summon reveal, phone

### 3.3 Extras after launch

- **3.3.1** Shiny versions (MD8, M, Step 5)
- **3.3.2** Skins (MD9, M, Step 5)
- **3.3.3** Equipped units follow you in the lobby (MD10, S, Step 5)

## 4. Animations

### 4.1 Shared set (make once)

- **4.1.1** Idle, walk, run, jump, fall, land, dash (AN1, M, Step 1)
- **4.1.2** Light hit, heavy hit, knockdown, get up, stun, death (AN2, M, Step 1)
- **4.1.3** 3-hit combos: fists, sword, magic (AN3, M, Step 1)
- **4.1.4** Enemy walk, attack and death per body size (AN4, S, Step 2)

### 4.2 Animations for special units

- **4.2.1** Unique idle, 4 moves, win pose, summon intro (AN5, L, Step 3)

Each move breaks down into:

- a. Plan: film yourself or find a reference
- b. Pose: guard, wind-up, hit, end
- c. Polish: offset the body, add drag to hair, cape and sword
- d. Put in game: Hit event, Action priority, upload, id in AssetIds.lua
- e. Check at game camera distance

### 4.3 Animation system and practice

- **4.3.1** Module that plays moves and handles the Hit event (AN6, M, Step 1)
- **4.3.2** Try Animation Graphs and pick one approach (AN7, S, Step 1)
- **4.3.3** Remake the practice punch on the R15 base (AN8, S, Step 1)

## 5. Effects and sound

### 5.1 Visual effects

- **5.1.1** Effect kit: slash, impact, ring, beam, explosion and more (VX1, M, Step 2)
- **5.1.2** Big-hit order: flash, freeze, burst, ring, sparks, smoke (VX2, M, Step 1)
- **5.1.3** Camera shake and zoom punch, with an off switch (VX3, S, Step 1)
- **5.1.4** Damage numbers (VX4, S, Step 1)
- **5.1.5** Element colors used everywhere (VX5, M, Step 3)
- **5.1.6** Reuse effects and lower quality on weak phones (VX6, M, Step 4)
- **5.1.7** Short intro for Mythical and up (VX7, M, Step 4)

### 5.2 Sound

- **5.2.1** Fight sounds (AU1, M, Step 2)
- **5.2.2** Music for fight, boss, win and lose (AU2, S, Step 2)
- **5.2.3** Volume sliders (AU3, S, Step 4)

## 6. Enemies and AI

### 6.1 Enemy basics

- **6.1.1** Enemy base: health, speed, path, attack, drops (EN1, M, Step 2)
- **6.1.2** Wave config (EN2, M, Step 2)
- **6.1.3** 6 enemy types for World 1 (EN3, M, Step 2)

### 6.2 Smart behavior

- **6.2.1** Surround, back off, protect the healer, dodge (EN4, L, Step 3)
- **6.2.2** Fair warnings before strong hits (EN5, M, Step 2)
- **6.2.3** Only 2-3 enemies attack at a time (EN6, S, Step 2)
- **6.2.4** Difficulty adds behavior, not only health (EN8, S, Step 4)

### 6.3 Bosses and later enemies

- **6.3.1** World 1 boss: 3 attacks, 2 phases (EN7, L, Step 2)
- **6.3.2** Flying, invisible and elite enemies (EN9, M, Step 4)

## 7. Worlds and modes

### 7.1 Maps

- **7.1.1** Map rules and a fun grey-box map (WD1, M, Step 2)
- **7.1.2** World 1: grey-box, art, light, sky, sound (WD2, L, Step 2)
- **7.1.3** Reusable prop kit (WD3, M, Step 4)
- **7.1.4** World 2 (new line, Step 4)
- **7.1.5** World 3 (new line, Step 4)
- **7.1.6** Lobby layout and stations (WD4, M, Step 3)
- **7.1.7** Separate places for lobby and fights (WD5, S, Step 2)

### 7.2 Match flow

- **7.2.1** Full flow: ready, intro, waves, boss, rewards, result (WD6, M, Step 2)
- **7.2.2** Vote to skip the wait between waves (WD7, S, Step 3)
- **7.2.3** Result buttons: Next, Replay, Lobby (WD8, S, Step 2)
- **7.2.4** Rejoin after a disconnect (WD9, M, Step 4)

### 7.3 Modes

- **7.3.1** Story: 5 levels per world, Normal and Hard (new line, Step 4)
- **7.3.2** Endless on each finished world (new line, Step 5)
- **7.3.3** Twist system for levels (WD10, M, Step 5)
- **7.3.4** Daily challenge: a normal level with a twist (new line, Step 5)
- **7.3.5** Raid: hard boss with its own shop (new line, Step 5)
- **7.3.6** Tower: floors that get harder (new line, Step 6)
- **7.3.7** Weekly race with a leaderboard (new line, Step 6)

## 8. UI

### 8.1 UI rules and shared pieces

- **8.1.1** One-page style sheet (UI1, M, Step 2)
- **8.1.2** Shared pieces: button, tab, card, popup and more (UI2, M, Step 2)
- **8.1.3** Tap target and text sizes (UI3, S, Step 2)
- **8.1.4** Phone layout (UI4, S, Step 2)
- **8.1.5** Open, close and press motion (UI5, S, Step 3)
- **8.1.6** Loading, empty and error states (UI6, S, Step 3)
- **8.1.7** Red badges only for free rewards (UI7, S, Step 3)
- **8.1.8** Never use color alone (UI8, S, Step 3)
- **8.1.9** One popup at a time (UI9, S, Step 3)

Each screen breaks down into:

- a. Design: phone-size sketch, one obvious main button
- b. Build: shared pieces, named parts, all states
- c. Finish: motion, sound, server checks
- d. Test: small phone, tablet, 1080p, then export or save

### 8.2 Lobby screens

- **8.2.1** HUD (SC1, S, Step 3, started)
- **8.2.2** Play (SC2, M, Step 3, started)
- **8.2.3** Party (SC3, S, Step 3, started)
- **8.2.4** Teleport (SC4, S, Step 3, started)

### 8.3 Match screens

- **8.3.1** Fight HUD (SC5, M, Step 2)
- **8.3.2** Boss bar (SC6, S, Step 2)
- **8.3.3** Wave banner (SC7, S, Step 2)
- **8.3.4** Story line box (SC8, S, Step 2)
- **8.3.5** Teammates (SC9, S, Step 3)
- **8.3.6** Rewards, one at a time (SC10, M, Step 2)
- **8.3.7** Result (SC11, M, Step 2)
- **8.3.8** Pause menu (SC12, S, Step 2)

### 8.4 Unit and growth screens

- **8.4.1** Inventory (SC13, M, Step 3, started)
- **8.4.2** Inspect (SC14, S, Step 4, started)
- **8.4.3** Upgrade panel, before and after (SC15, M, Step 3)
- **8.4.4** Evolve (SC16, S, Step 4, started)
- **8.4.5** Traits (SC17, M, Step 4, started)
- **8.4.6** Index (SC18, M, Step 5)

### 8.5 Summon screens

- **8.5.1** Summon (SC19, M, Step 3, started)
- **8.5.2** Reveal (SC20, S, Step 3, started)
- **8.5.3** Auto-sell (SC21, S, Step 4)

### 8.6 Reward and shop screens

- **8.6.1** Daily rewards (SC22, S, Step 4, started)
- **8.6.2** Quests (SC23, S, Step 4, started)
- **8.6.3** Shop (SC24, M, Step 4)
- **8.6.4** Season pass (SC25, M, Step 5)
- **8.6.5** Codes box (SC26, S, Step 4)

### 8.7 Player and info screens

- **8.7.1** Settings (SC27, M, Step 4)
- **8.7.2** Profile (SC28, M, Step 5)
- **8.7.3** Leaderboards (SC29, S, Step 5)
- **8.7.4** Update news (SC30, S, Step 4)
- **8.7.5** Help pages (SC31, M, Step 4)
- **8.7.6** Later screens: events, guild, trade, emotes, gear, looks (SC32, L, Step 5)

### 8.8 First 10 minutes

- **8.8.1** New player path, from spawn to second summon (UI10, L, Step 3)
- **8.8.2** One arrow or glow at a time (UI11, S, Step 3)

## 9. Unit growth

### 9.1 Levels and balance

- **9.1.1** Level curve and stat growth sheet (PR1, M, Step 3)
- **9.1.2** A role for each unit (PR2, M, Step 3)
- **9.1.3** Uncommon and Rare units stay useful (PR3, M, Step 4)
- **9.1.4** Rule: never weaken paid units for nothing (PR5, S, Step 4)

### 9.2 Later growth systems

- **9.2.1** Gear: 2 slots (new line, Step 6)
- **9.2.2** Stat grades (new line, Step 6)

## 10. Summon and economy

### 10.1 Currency and prices

- **10.1.1** Money sheet (EC1, M, Step 3)
- **10.1.2** Only 3 currencies: coins, gems, tickets (EC6, S, Step 3)
- **10.1.3** More storage (EC7, S, Step 4)

### 10.2 Fair summoning

- **10.2.1** Pity counter (EC2, S, Step 3)
- **10.2.2** Pity carries over between banners (EC3, S, Step 3)
- **10.2.3** Follow Roblox's paid random item rules (EC4, M, Step 4)

### 10.3 Selling

- **10.3.1** Purchases that survive crashes (EC5, M, Step 4)
- **10.3.2** Kid-safe selling (EC8, S, Step 4)

## 11. Social

### 11.1 Playing together

- **11.1.1** Parties of 4, and 8 for raids (SO1, M, Step 3, started)
- **11.1.2** Quick match (SO2, M, Step 4)
- **11.1.3** Invite rewards and friends bonus (SO3, S, Step 5)
- **11.1.4** Emotes and win poses (SO4, S, Step 4)

### 11.2 Later social features

- **11.2.1** Guilds (SO5, L, Step 5)
- **11.2.2** Trading (SO6, L, Step 6)

## 12. Events

### 12.1 Event system

- **12.1.1** Events made from config (LV1, M, Step 5)
- **12.1.2** Weekend bonus (LV2, S, Step 5)
- **12.1.3** Server-wide boss each season (LV3, M, Step 5)
- **12.1.4** Daily bounties (LV4, S, Step 5)
- **12.1.5** Season dress-up (LV5, M, Step 5)
- **12.1.6** One minigame at most (LV7, S, Step 5)

### 12.2 Update plan

- **12.2.1** Plan 3 updates and finish the first (LV6, S, Step 4)

## 13. Tech, safety and launch

### 13.1 Speed

- **13.1.1** Pick a cheap test phone and check everything on it (TE1, M, Step 2)
- **13.1.2** World streaming and light distant models (TE2, S, Step 3)
- **13.1.3** Speed budget per scene (TE3, S, Step 2)

### 13.2 Safety and testing

- **13.2.1** Security pass on every RemoteEvent (TE4, M, Step 4)
- **13.2.2** Tests for damage, rolls, pity, XP and saves (TE5, M, Step 3)
- **13.2.3** Practice room (TE9, S, Step 4)

### 13.3 Running the game

- **13.3.1** Tracking (TE6, M, Step 4)
- **13.3.2** Change numbers live (TE7, S, Step 4)
- **13.3.3** Staff tools (TE8, S, Step 4)

### 13.4 Store page and launch

- **13.4.1** Icon, thumbnails and video (TE10, S, Step 4)
- **13.4.2** Age-rating form (TE11, S, Step 4)

## Build order

Don't start a step until the one before passes its test in FULL-GAME-TODO.md, section 16.
That section only names some tasks. The rest were placed where they fit best, so move any you disagree with.

- **Step 0, Safe base** (10 items): 1.1.1, 1.1.2, 1.1.3, 1.1.4, 1.2.1, 1.2.2, 1.2.3, 1.2.4, 1.2.5, 1.2.6
- **Step 1, Fun fight** (23 items): 2.1.1, 2.1.2, 2.1.3, 2.1.4, 2.1.5, 2.1.6, 2.2.1, 2.2.2, 2.2.3, 3.1.1, 3.1.3, 3.1.6, 3.1.7, 3.2.1.1, 4.1.1, 4.1.2, 4.1.3, 4.3.1, 4.3.2, 4.3.3, 5.1.2, 5.1.3, 5.1.4
- **Step 2, One level** (32 items): 1.2.7, 2.2.7, 2.2.9, 3.1.2, 4.1.4, 5.1.1, 5.2.1, 5.2.2, 6.1.1, 6.1.2, 6.1.3, 6.2.2, 6.2.3, 6.3.1, 7.1.1, 7.1.2, 7.1.7, 7.2.1, 7.2.3, 8.1.1, 8.1.2, 8.1.3, 8.1.4, 8.3.1, 8.3.2, 8.3.3, 8.3.4, 8.3.6, 8.3.7, 8.3.8, 13.1.1, 13.1.3
- **Step 3, The loop** (37 items): 2.2.4, 2.2.5, 2.2.6, 2.2.8, 3.1.4, 3.1.5, 3.2.1.2, 4.2.1, 5.1.5, 6.2.1, 7.1.6, 7.2.2, 8.1.5, 8.1.6, 8.1.7, 8.1.8, 8.1.9, 8.2.1, 8.2.2, 8.2.3, 8.2.4, 8.3.5, 8.4.1, 8.4.3, 8.5.1, 8.5.2, 8.8.1, 8.8.2, 9.1.1, 9.1.2, 10.1.1, 10.1.2, 10.2.1, 10.2.2, 11.1.1, 13.1.2, 13.2.2
- **Step 4, Small launch** (41 items): 1.1.5, 1.1.6, 3.2.1, 3.2.1.3, 5.1.6, 5.1.7, 5.2.3, 6.2.4, 6.3.2, 7.1.3, 7.1.4, 7.1.5, 7.2.4, 7.3.1, 8.4.2, 8.4.4, 8.4.5, 8.5.3, 8.6.1, 8.6.2, 8.6.3, 8.6.5, 8.7.1, 8.7.4, 8.7.5, 9.1.3, 9.1.4, 10.1.3, 10.2.3, 10.3.1, 10.3.2, 11.1.2, 11.1.4, 12.2.1, 13.2.1, 13.2.3, 13.3.1, 13.3.2, 13.3.3, 13.4.1, 13.4.2
- **Step 5, Grow** (20 items): 3.3.1, 3.3.2, 3.3.3, 7.3.2, 7.3.3, 7.3.4, 7.3.5, 8.4.6, 8.6.4, 8.7.2, 8.7.3, 8.7.6, 11.1.3, 11.2.1, 12.1.1, 12.1.2, 12.1.3, 12.1.4, 12.1.5, 12.1.6
- **Step 6, Late** (5 items): 7.3.6, 7.3.7, 9.2.1, 9.2.2, 11.2.2

## Left out on purpose

- **Casino:** only the decision is here (1.1.3).
- **Curses:** skipped, too much for new players.
