# Cyber Heaven

Roblox anime collection / fighting game (Luau). The folder layout mirrors the
Explorer in Roblox Studio and uses [Rojo](https://rojo.space) naming:

| File suffix        | Roblox class   |
|--------------------|----------------|
| `Name.lua`         | ModuleScript   |
| `Name.server.lua`  | Script         |
| `Name.client.lua`  | LocalScript    |
| `Name/init.*.lua`  | the script *is* the folder (its children sit inside it) |

```
ReplicatedStorage/              ModuleScripts (shared) + ItemClasses/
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

## Not in the repo yet (source was never shared)

- `StarterPlayer/StarterPlayerScripts/GrassController.client.lua` (starts `GrassWind` on the client and hooks `workspace.DescendantAdded` / `DescendantRemoving`). Part-based grass won't sway until it exists.

## Other setup

- Workspace Parts: `SummonPad`, `PassivePad`, optional `CurrencyPad`.
- Rigged R15 models in `ServerStorage/UnitModels`, named exactly like each unit, each with an `Animate` LocalScript in its Humanoid.
- To save in Studio: enable *Game Settings > Security > Enable Studio Access to API Services* and publish the place.
- `ServerScriptService/TempCurrencyPad.server.lua` is temporary; delete before shipping.
- Summon reveal shows each unit's model: `UnitPreviewServer` copies `ServerStorage/UnitModels` into `ReplicatedStorage/UnitPreviews` (scripts stripped). Per-rarity reveal sounds are in `ReplicatedStorage/SummonSoundConfig.lua`.
- NPC quests: edit `ReplicatedStorage/NPCQuestConfig.lua` (NPCs by Workspace model name, quests, objectives, rewards). `QuestServer` adds a "Talk" prompt to each NPC. If you don't use the Rojo project file, create RemoteEvents `QuestTalk`, `QuestAction`, `QuestUpdate` in `ReplicatedStorage/MenuRemotes`.
- Parties: server logic in `ServerStorage/PartyService.lua` + `ServerScriptService/PartyServer.server.lua`. Create RemoteEvents `PartyUpdate` and `PartyRespond` in `ReplicatedStorage/MenuRemotes` (plus the existing `PartyInvite`, `PartyKick`, `PartyLeave`, `PartyReady`, `PlayLevel`). Starting a level fires the BindableEvent `ServerStorage/PartyLevelStart(leader, members, tabName, levelName)`; connect your level teleport to it.
