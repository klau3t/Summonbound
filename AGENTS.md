# AGENTS.md

Instructions for AI coding agents (Codex, Claude Code and others) working on this repo
and in the Roblox Studio place it syncs to. Read `README.md` for setup and `PRODUCT.md`
for who the game is for and what it must feel like.

## The project

Summonbound: a Roblox anime collection and fighting game in Luau.
Players summon units, build a party and fight through stages. Most time is spent in the
lobby menus: HUD, Summon and reveal, Inventory, Inspect, Traits, Daily Rewards, Quests,
NPC dialogue, Party, Play (stage select) and Teleport.

Working branch: `Main-Game-Scripts` (also the default branch on GitHub).

## Two sources of truth: know which one you are editing

| What | Lives in | Edit it in |
|---|---|---|
| Scripts in ReplicatedStorage, ServerStorage, ServerScriptService, StarterPlayerScripts | this repo | the repo files. Rojo pushes them into Studio |
| RemoteEvents in `ReplicatedStorage/MenuRemotes` | `default.project.json` | the project file |
| UI (`StarterGui > GameMenus`), Workspace, unit models, lighting, game settings | the Studio place only | Studio |

- **Never edit a Rojo-managed script inside Studio.** The next sync overwrites it. Change
  the file in the repo instead.
- **Studio-only changes are not in git.** GUI, Workspace and model edits exist only once
  the place is saved (Ctrl+S / publish). Say so when you hand over work done in Studio.
- `$ignoreUnknownInstances` is on, so Rojo never deletes things it doesn't manage.
- Rojo 7.7.1 via Rokit (`rokit.toml`). `rojo serve` syncs. Rojo does not save the place.

## Repo layout

Rojo naming: `Name.lua` = ModuleScript, `Name.server.lua` = Script, `Name.client.lua` =
LocalScript, `Name/init.client.lua` = the folder is the script.

```
ReplicatedStorage/          shared modules: configs, databases, ItemClasses/, AssetIds
ServerStorage/              server-only modules: PlayerDataStore, DataPusher, ItemServer,
                            PartyService, QuestService, RateLimiter, ...
ServerScriptService/        server Scripts, one per system (*Server.server.lua)
StarterPlayer/StarterPlayerScripts/
  GameMenus/                client UI: init.client.lua, UI, MenuManager, MenuConfig,
                            UnitSlots, RarityFX, Menus/* (one module per menu)
Assets/                     source art, art scripts, UI/GameMenus.rbxmx (the generated GUI)
tools/UIBuilder/            builds GameMenus.rbxmx. Never runs in the game
tools/*.lua                 Studio Command Bar helpers (anime-theme.lua restyles the GUI)
templates/                  Animate.client.lua for unit models
```

Not part of the game, leave alone: `src/` (unused Rojo scaffold, not in the project
file), `node_modules/` and `package.json` (Playwright for local tooling), `Tool Repos/`
(git-ignored third-party references), `sourcemap.json`.

## Rules for code

- **Style**: tabs for indentation, match the surrounding file. Files start with a header
  comment saying what the script is and where it lives. Keep that comment up to date.
- **Types**: the code is not `--!strict` today. Don't convert files you aren't otherwise
  changing.
- **Asset ids live only in `ReplicatedStorage/AssetIds.lua`.** Never paste an id anywhere
  else. `0` means "not set" and code must handle it.
- **UI scripts find pieces by name** (each menu script lists its paths at the top). Never
  rename or move a GUI piece a script uses without updating the script, and the reverse.
  Runtime copies come from `GameMenus > Templates`.
- **Server is the authority.** Every RemoteEvent handler validates its arguments (types,
  ranges, ownership) and calls `RateLimiter.hit(player, action, interval)`. Never trust a
  client for currency, rewards, rolls, damage or inventory changes.
- **New remote**: add it to `MenuRemotes` in `default.project.json`, and to the README
  list if it has to be created by hand.
- **Player data** goes through `ServerStorage/PlayerDataStore` and is pushed to clients
  by `DataPusher`. Never write a DataStore directly from another script.
- Configs (`*Config.lua`, `*Database.lua`) hold the tunable data. Put new numbers there,
  not in logic.
- `ServerScriptService/TempCurrencyPad.server.lua` is a test helper and gets deleted
  before launch. Build nothing on it.

## Rules for the game

- Audience includes kids from 9 up: plain words in all copy, readable text and big tap
  targets on phones. Phone, tablet and PC must all work. Console is not a target.
- Summon and any chance-based system must show honest odds. **The casino mechanic is an
  open decision with a policy risk**: don't design or build it until the owner decides,
  and check Roblox's current rules on chance-based mechanics first.
- Don't recreate another game's characters, art, names or UI.

## Working in Roblox Studio

- Prefer Roblox's built-in systems over hand-rolled ones. If you have the Roblox Studio
  MCP tools, use their skills and best-practices lookups before building a new system:
  much of Roblox is newer than model training data.
- Before editing the place, check Rojo is connected so you don't edit a stale copy.
- Test in Play mode and read the output for errors before calling something done. A red
  error box in a menu names a GUI path the script can't find.
- Don't publish the place, change game settings, or touch monetization or DataStore
  settings unless the owner asks.

## Working alongside the other agent

Codex and Claude both work on this project. To avoid overwriting each other:

- **One branch per agent and task.** Codex uses `codex/<topic>`, Claude uses
  `claude/<topic>`, both cut from `Main-Game-Scripts`. The owner merges. Never push to
  `Main-Game-Scripts` directly, and never force-push someone else's branch.
- **Don't edit files the other agent has in progress.** Before starting, run
  `git fetch` and check the open `codex/*` and `claude/*` branches for the files you plan
  to touch. If they overlap, tell the owner instead of racing.
- **Studio is shared and has no branches.** Only one agent edits the open place at a
  time. Before changing it, say what you'll change. After, list every Studio-only change
  (GUI pieces, Workspace parts, models) in your hand-over, since git won't show them.
- **Hand over in writing**: what changed, which files, what you tested, what's not done.

## Checks

CI (`.github/workflows/ci.yml`) builds the Rojo project and runs Selene on the four game
folders. Lint errors fail it; warnings and StyLua formatting are advisory. Run `rokit install`
once to get the tools. Don't reformat files you aren't otherwise changing. There is no unit
test suite yet. Before handing over:

1. Read your diff (`git diff`) for stray debug prints and leftover code.
2. For UI changes, the mock harness can run menu scripts without Studio (needs `luau`,
   `rojo` and `python3` on PATH): `cd tools/UIBuilder/dev && python3 tool.py test scenarios/<name>.luau`.
3. Play-test the change in Studio when you can, and say whether you did.

## Git

- Commit only when asked. Clear messages in the style of the history: short summary
  line, what changed.
- Never commit `.env` files, keys, cookies, place files (`*.rbxl*`) or `node_modules/`.
