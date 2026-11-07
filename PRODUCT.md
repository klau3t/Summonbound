# Product

<!-- impeccable:product-schema 1 -->

## Platform

roblox

Roblox experience written in Luau. Not web, iOS or Android: the UI is a Roblox ScreenGui. Must work well on phone, tablet (touch) and PC (mouse and keyboard). Console is not a target.

## Users

Two overlapping groups, both confirmed:

- Kids and teens (about 9 to 15) who drop in for short sessions: summon, upgrade units, run a few levels with friends.
- Teens and young adults (about 13 to 20) who grind in long sessions for rare units, traits and completion.

## Product Purpose

"THE GAME" (working place name CyberHeaven) is a Roblox anime collection and fighting game. Players summon and collect anime units, build a party, and fight through levels alone or with friends.

## Positioning

Three things set it apart from other Roblox anime collection and fighting games:

1. A casino mechanic.
2. Better fighting mechanics than the genre usually has.
3. Smarter AI opponents.

## Operating Context

- Players spend most of their time in a lobby, using these menus: main HUD, summon and summon reveal, inventory, passives and traits, daily rewards, quests and NPC quest dialogue, party, play (level select) and teleport.
- Players form parties with friends and the party leader starts a level.
- Players talk to NPCs to get quests, using a "Talk" prompt.

## Capabilities and Constraints

- The UI is one ScreenGui, `StarterGui > GameMenus`, imported from `Assets/UI/GameMenus.rbxmx` and edited in Studio. Menu scripts in `StarterPlayer/StarterPlayerScripts/GameMenus/Menus/*` find pieces by name. Renaming a piece breaks the script that uses it.
- `GameMenus > Templates` holds the runtime copies: cards, tabs, rows and buttons.
- All asset ids live in `ReplicatedStorage/AssetIds.lua` and nowhere else.
- Scripts sync with Rojo. StarterGui is not managed by Rojo, so GUI edits live in the Studio place.
- Units have rarities, and each rarity has its own frame, effects and reveal sound.
- **Open decision, with a policy risk:** how the casino mechanic works. Part of the audience is under 13, so check what Roblox's current rules allow for chance-based and casino-style mechanics, especially anything bought with Robux, before designing it.

## Brand Commitments

- Current UI direction is "Sketch A — Neon Shonen", restyled by `tools/anime-theme.lua`. It uses see-through dark panels, a bright header colour for each menu, vivid buttons with a Lego stud texture, near-square corners and the Fredoka One font. This records what exists today, not a locked choice.

## Evidence on Hand

- Currency art in `Assets/` (coin, gem, ticket), plus `Assets/UI/Manga`, `Assets/UI/MenuIcons` and `Assets/UI/Studs`.
- No player numbers, testimonials or reviews yet. Don't invent any.

## Product Principles

1. Every core action (summon, upgrade, party up, play) must be easy to find and use on a phone.
2. Players get rewarded through the fights and their collection. Rarity has to feel special, and rewards must never mislead players.
3. Short sessions and long grinding sessions are both normal. Quick players shouldn't have to dig, and grinders still need depth.
4. The casino and summon systems must be fair and open about the odds, for a young audience.

## Accessibility & Inclusion

- Tap targets and text must be readable on phone screens.
- Copy must be easy to read for players aged 9 and up.
