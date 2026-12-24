# Summonbound

Roblox anime collection / fighting game (Luau). The folder layout mirrors the
Explorer in Roblox Studio and uses [Rojo](https://rojo.space) naming:

| File suffix        | Roblox class   |
|--------------------|----------------|
| `Name.lua`         | ModuleScript   |
| `Name.server.lua`  | Script         |
| `Name.client.lua`  | LocalScript    |
| `Name/init.*.lua`  | the script *is* the folder (its children sit inside it) |

```
ReplicatedStorage/              ModuleScripts (shared) + ItemClasses/. AssetIds = every asset id
                                (see "Asset ids" below)
ServerStorage/                  server-only modules (PlayerDataStore, DataPusher, ...)
ServerScriptService/            server Scripts
StarterPlayer/StarterPlayerScripts/
    GameMenus/                  LocalScript (init.client.lua) + UI, MenuManager,
                                MenuConfig, UnitSlots, RarityFX, Menus/*
    CharacterCameraFix, TreeBranchSway, UISounds   (LocalScripts)
Assets/UI/GameMenus.rbxmx       the whole UI as a ScreenGui: import it once into StarterGui
tools/UIBuilder/                regenerates GameMenus.rbxmx (never runs in the game)
templates/Animate.client.lua    copy into Humanoid of every unit model
tools/*.lua                     Studio Command Bar helpers (not project scripts)
default.project.json            Rojo project (also creates ReplicatedStorage/MenuRemotes
                                with every RemoteEvent, and ServerStorage/UnitModels)
```

## Syncing with Studio (Rojo + VS Code)

Rojo copies the files in this repo into Studio live: edit a file (or `git pull`) and the
script changes in Studio within a second.

**One-time setup**
1. Install [Git](https://git-scm.com), [VS Code](https://code.visualstudio.com) and Rojo 7.x
   (download `rojo.exe` from github.com/rojo-rbx/rojo/releases and put it on your PATH, or use Rokit:
   `rokit add rojo-rbx/rojo`). In Studio install the **Rojo** plugin (Toolbox / Creator Store).
2. In VS Code: *Ctrl+Shift+P > Git: Clone* > `https://github.com/klau3t/Summonbound` > open the folder.
   Switch to the branch **`Main-Game-Scripts`**. Optional extensions: *Luau Language Server*, *Rojo*.

**Every session**
1. VS Code terminal (Ctrl+`) in the repo folder: `rojo serve`
2. Studio: open the place > *Plugins > Rojo > Connect* > read the list of changes > Accept.
3. Edit in VS Code, or `git pull` to receive new work. Studio updates by itself.
   Rojo does not save the place: press Ctrl+S in Studio and publish as usual.

**First connect** (the place already has hand-pasted scripts): save a backup copy first. Rojo
matches scripts by name and class and overwrites their source; afterwards delete any leftover
duplicate (for example a script whose class doesn't match the repo's).

**What Rojo manages**: ReplicatedStorage, ServerStorage, ServerScriptService and
StarterPlayerScripts (plus the RemoteEvents in `ReplicatedStorage/MenuRemotes`). Everything else
(Workspace, models in `ServerStorage/UnitModels`, GUIs, settings) stays in Studio and is never
deleted (`$ignoreUnknownInstances` is on for every managed folder in `default.project.json`).
Edit scripts in VS Code, not in Studio, or the next sync may overwrite your change.

**Getting Claude's changes**: Claude pushes to a `claude/...` branch. Merge its pull request into
`Main-Game-Scripts` on GitHub, then `git pull` (VS Code: *Sync Changes*).

`rojo build -o Summonbound.rbxlx` makes a fresh place file from the repo (only the synced services).

## Asset ids (images, sounds, music, animations)

`ReplicatedStorage/AssetIds.lua` is the ONE place that holds every asset id. No other file
contains one: the databases, menus, sound / music configs, NPC config, daily rewards and the
Animate template all read from it. Create it in Studio as a **ModuleScript named `AssetIds` in
ReplicatedStorage** (do this before the files that use it, or they will report it missing).

- Type plain numbers (`Coins = 123456789`); `0` means "not set yet" and the game falls back
  gracefully (no icon, default sound, live NPC model picture, ...).
- Sections: `Sounds.UI`, `Sounds.Summon`, `Music.Lobby`, `Currencies`, `RarityFrames`,
  `Units` / `Items` / `Cosmetics` / `CosmeticPreviews` (keyed by the exact Name in the
  matching database), `NPCPortraits` (keyed by NPC id), `DailyRewards` (day 1-7), `Animations`.
- New unit / item / cosmetic / NPC: add one line with the same Name / id to its section. The
  database and config files fill in their `Icon` / `Portrait` from there, so never paste an id
  in them. Saved units refresh their icon from it too (`ServerStorage/ItemSchemas`).
- Upload the art in `Assets/` (coin, gem, ticket), then paste each id into `Currencies`.

## UI (the GameMenus ScreenGui)

Every menu, button, card and colour is a real ScreenGui you can edit in Studio:
**StarterGui > GameMenus**. The scripts in `GameMenus/Menus/*` only find the pieces by
name, fill in data and make them work; they don't draw anything except short effects
(sparkles, rings, the summon reel's flashes).

**Import it (once)**
1. In Studio, delete any old `StarterGui > GameMenus` (if you have one).
2. Right-click **StarterGui > Insert from File...** and pick `Assets/UI/GameMenus.rbxmx`.
3. Keep the name **GameMenus**. Press Play: the HUD and every menu should work.

Rojo does not manage StarterGui, so your edits in Studio stay; re-importing the file
would replace them.

**Stud texture**: after importing the rbxmx, paste `tools/anime-theme.lua` into the Command
Bar once. It lays the Lego stud texture (`AssetIds.Theme` / `Assets/UI/Studs`) over every
piece that has a `Studs` attribute. Colours, fonts and layout come with the file itself.

**Phones**: pieces carry `Phone_<Property>` attributes (`Phone_Size`, `Phone_Position`...).
`UI.fitScreen` uses those values on screens lower than 500 px and the normal ones on
everything else, so edit both when you move something.

**Editing it in Studio**
- Move, resize, recolour, change fonts or text freely: the scripts don't reset the look.
- Keep the **names** of the pieces the scripts use (each menu script lists them at the
  top, e.g. `InventoryMenu/Content/Grid`). A missing piece shows a red error box in-game
  naming the exact path.
- `GameMenus > Templates` (hidden) holds the things the game copies at runtime: item
  cards, tabs, list rows, quest rows, party rows, summon buttons, trait slots, ...
  Edit a template and every copy changes.
- Buttons: `Fill` is the normal look, `Selected` / `Look_<Name>` are the other states the
  game switches to, `Hover` is the white flash, `Label` is the text. `TextOn` /
  `TextOff` attributes hold the text colour per state.

**Regenerating the file** (only if you want a fresh copy of the generated design):
`cd tools/UIBuilder/dev && python3 tool.py gen` (needs `luau` and `rojo` on PATH). The
design lives in `tools/UIBuilder/Style.lua` and `tools/UIBuilder/Layout/*.lua`;
`python3 tool.py test scenarios/<name>.luau` runs the game scripts against it in a mock
and `python3 tool.py render out/<dump>.json out/x.png` draws a preview.
Scenarios named `s_*` test server scripts on fake servers (see `tools/UIBuilder/dev/server.luau`).

## Not in the repo yet (source was never shared)

- `StarterPlayer/StarterPlayerScripts/GrassController.client.lua` (starts `GrassWind` on the client and hooks `workspace.DescendantAdded` / `DescendantRemoving`). Part-based grass won't sway until it exists.

## Other setup

- Workspace Parts: `SummonPad`, `PassivePad`, optional `CurrencyPad`.
- Rigged R15 models in `ServerStorage/UnitModels`, named exactly like each unit, each with an `Animate` LocalScript in its Humanoid.
- To save in Studio: enable *Game Settings > Security > Enable Studio Access to API Services* and publish the place.
- `ServerScriptService/TempCurrencyPad.server.lua` is temporary; delete before shipping.
- Summon reveal shows each unit's model: `UnitPreviewServer` copies `ServerStorage/UnitModels` into `ReplicatedStorage/UnitPreviews` (scripts stripped). Per-rarity reveal sounds: the ids are in `AssetIds.Sounds.Summon`, how each rarity is played (volume, pitch, layers) is in `ReplicatedStorage/SummonSoundConfig.lua`.
- NPC quests: edit `ReplicatedStorage/NPCQuestConfig.lua` (NPCs by Workspace model name, quests, objectives, rewards). `QuestServer` adds a "Talk" prompt to each NPC. If you don't use the Rojo project file, create RemoteEvents `QuestTalk`, `QuestAction`, `QuestUpdate` in `ReplicatedStorage/MenuRemotes`.
- Parties: server logic in `ServerStorage/PartyService.lua` + `ServerScriptService/PartyServer.server.lua`. Create RemoteEvents `PartyUpdate` and `PartyRespond` in `ReplicatedStorage/MenuRemotes` (plus the existing `PartyInvite`, `PartyKick`, `PartyLeave`, `PartyReady`, `PlayLevel`). Starting a level fires the BindableEvent `ServerStorage/PartyLevelStart(leader, members, tabName, levelId)` (levels are in `ReplicatedStorage/StageConfig.lua`); connect your level teleport to it.
