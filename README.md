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

The game errors on startup until these exist. Add them at these paths:

- `ReplicatedStorage/SummonRotation.lua`
- `ReplicatedStorage/GrassWind.lua`
- `ServerStorage/ItemServer.lua`
- `StarterPlayer/StarterPlayerScripts/GameMenus/Menus/TeleportMenu.lua`
- `StarterPlayer/StarterPlayerScripts/GrassController.client.lua`

`ReplicatedStorage/XPCurve.lua` was reconstructed from a snippet; compare it with your real copy.

## Other setup

- Workspace Parts: `SummonPad`, `PassivePad`, optional `CurrencyPad`.
- Rigged R15 models in `ServerStorage/UnitModels`, named exactly like each unit, each with an `Animate` LocalScript in its Humanoid.
- To save in Studio: enable *Game Settings > Security > Enable Studio Access to API Services* and publish the place.
- `ServerScriptService/TempCurrencyPad.server.lua` is temporary; delete before shipping.
