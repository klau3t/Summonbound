# THE GAME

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
    GameMenus/                  LocalScript (init.client.lua) + Theme, MenuManager,
                                MenuConfig, UnitSlots, RarityFX, Menus/*
    CharacterCameraFix, TreeBranchSway, UISounds   (LocalScripts)
templates/Animate.client.lua    copy into Humanoid of every unit model
tools/                          Studio Command Bar helpers (not project scripts)
default.project.json            Rojo project (also creates ReplicatedStorage/MenuRemotes
                                with every RemoteEvent, and ServerStorage/UnitModels)
```

Run `rojo serve` and connect from Studio, or `rojo build -o CyberHeaven.rbxlx`.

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

## Not in the repo yet (source was never shared)

- `StarterPlayer/StarterPlayerScripts/GrassController.client.lua` (starts `GrassWind` on the client and hooks `workspace.DescendantAdded` / `DescendantRemoving`). Part-based grass won't sway until it exists.

## Other setup

- Workspace Parts: `SummonPad`, `PassivePad`, optional `CurrencyPad`.
- Rigged R15 models in `ServerStorage/UnitModels`, named exactly like each unit, each with an `Animate` LocalScript in its Humanoid.
- To save in Studio: enable *Game Settings > Security > Enable Studio Access to API Services* and publish the place.
- `ServerScriptService/TempCurrencyPad.server.lua` is temporary; delete before shipping.
- Summon reveal shows each unit's model: `UnitPreviewServer` copies `ServerStorage/UnitModels` into `ReplicatedStorage/UnitPreviews` (scripts stripped). Per-rarity reveal sounds: the ids are in `AssetIds.Sounds.Summon`, how each rarity is played (volume, pitch, layers) is in `ReplicatedStorage/SummonSoundConfig.lua`.
- NPC quests: edit `ReplicatedStorage/NPCQuestConfig.lua` (NPCs by Workspace model name, quests, objectives, rewards). `QuestServer` adds a "Talk" prompt to each NPC. If you don't use the Rojo project file, create RemoteEvents `QuestTalk`, `QuestAction`, `QuestUpdate` in `ReplicatedStorage/MenuRemotes`.
- Parties: server logic in `ServerStorage/PartyService.lua` + `ServerScriptService/PartyServer.server.lua`. Create RemoteEvents `PartyUpdate` and `PartyRespond` in `ReplicatedStorage/MenuRemotes` (plus the existing `PartyInvite`, `PartyKick`, `PartyLeave`, `PartyReady`, `PlayLevel`). Starting a level fires the BindableEvent `ServerStorage/PartyLevelStart(leader, members, tabName, levelName)`; connect your level teleport to it.
