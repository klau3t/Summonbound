--[[
	AssetIds  -  ModuleScript  (ReplicatedStorage > AssetIds)

	THE ONE PLACE for every Roblox asset id in the game: images, icons, sounds,
	music and animations. No other file holds an id. Anything that needs one
	reads it from here:

	    local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds"))
	    AssetIds.Currencies.Coins      --> "rbxassetid://123456789"   ("" if not set yet)

	HOW TO FILL IT IN
	  * Just type the number:      Coins = 123456789,
	    (the full "rbxassetid://123456789" text, or the number as a string, also work)
	  * 0 or "" means "not set yet". Nothing breaks: the game falls back to no icon,
	    the default sound, the live model picture, and so on.
	  * Images need the IMAGE id: Studio > View > Asset Manager > right-click the
	    image > Copy ID. (A Decal id taken from a website link may not show in a GUI.)
	  * Sounds and music must be audio your experience is allowed to use.
	  * A typo that isn't an id (e.g. "rbxassestod://5") is ignored and reported in
	    the Output window as  [AssetIds] ... is not a valid asset id.

	WHAT EACH SECTION FEEDS
	  Sounds.UI            menu click / select / open / close      (UISounds)
	  Sounds.Summon        summon reveal + trait roll sounds       (SummonSoundConfig)
	  Music.Lobby          lobby playlist                          (MusicConfig, LobbyMusic)
	  Currencies           HUD, quest + daily reward icons         (MenuConfig.Currencies)
	  UI                   manga UI art: screentone, bursts, ink frames (GameMenus/Theme)
	  RarityFrames         HUD unit-slot frames                    (MenuConfig.RarityFrames)
	  Units / Items / Cosmetics
	                       icons, keyed by the exact Name used in UnitDatabase /
	                       ItemDatabase / CosmeticDatabase. Saved units follow it too.
	  CosmeticPreviews     optional bigger inventory picture per cosmetic (same names)
	  NPCPortraits         dialogue-box picture, keyed by NPC id in NPCQuestConfig
	  DailyRewards         optional picture per daily-reward day (1-7)   (DailyConfig)
	  Animations           default R15 animations                  (templates/Animate)

	ADDING SOMETHING NEW (a unit, item, cosmetic, NPC...): add ONE line to its
	section with the same Name / id as in its config file. The config files fill in
	their Icon / Portrait from here, so you never paste an id anywhere else.

	ART WE MADE (upload it, then paste its id below):
	  Currencies.Coins    Assets/GoldCoin/gold_coin_cartoon.png   (or gold_coin.png)
	  Currencies.Gems     Assets/Gem/gem.png
	  Currencies.Tickets  Assets/Ticket/ticket.png
	  UI.*                Assets/UI/Manga/*.png  (manga UI kit, see the UI section)
]]

local AssetIds = {}

------------------------------------------------------------------
-- SOUNDS
-- The defaults are Roblox's built-in client sounds, so the game has sound
-- out of the box. Replace any of them with your own id.
-- Use "" for silence.
------------------------------------------------------------------
AssetIds.Sounds = {
	UI = {
		Click  = "rbxasset://sounds/button.wav",   -- any button press
		Select = "rbxasset://sounds/switch.wav",   -- picking a unit / item / cosmetic
		Open   = "rbxasset://sounds/switch.wav",   -- a menu opens
		Close  = "rbxasset://sounds/switch.wav",   -- a menu closes
	},

	Summon = {
		Tick    = "rbxasset://sounds/button.wav",   -- quiet tick as the reel passes the marker
		Default = "rbxasset://sounds/switch.wav",   -- used by any rarity below left at 0
		-- One landing sound per rarity (summon reveal and the trait roll).
		-- 0 = use Default above (SummonSoundConfig still varies its pitch and layers per rarity).
		Reveal = {
			Common    = 0,
			Uncommon  = 0,
			Rare      = 0,
			Epic      = 0,
			Legendary = 0,
			Mythical  = 0,
			Mythic    = 0,
			Uber      = 0,
			Unknown   = 0,
		},
	},
}

------------------------------------------------------------------
-- MUSIC
-- Lobby playlist. Each song:  { Name = "shown in Output", Id = 123456789, Volume = 1 }
-- (Volume is optional, 0..1 for that track only.) Empty = no music.
-- Shuffle, fade and master volume live in MusicConfig.
------------------------------------------------------------------
AssetIds.Music = {
	Lobby = {
		-- { Name = "Chill Lobby 1", Id = 0, Volume = 1 },
		-- { Name = "Chill Lobby 2", Id = 0 },
	},
}

------------------------------------------------------------------
-- CURRENCY ICONS  (HUD bottom-left, quest rewards, daily rewards)
------------------------------------------------------------------
AssetIds.Currencies = {
	Coins   = 0,   -- Assets/GoldCoin/gold_coin_cartoon.png
	Gems    = 0,   -- Assets/Gem/gem.png
	Tickets = 0,   -- Assets/Ticket/ticket.png
}

------------------------------------------------------------------
-- MANGA UI ART  (Assets/UI/Manga/*.png)
-- The UI already looks right without these (ink outlines and shadows are drawn
-- in code); each one you upload adds its texture / decoration automatically.
------------------------------------------------------------------
AssetIds.UI = {
	Halftone     = 0,   -- halftone.png       dot screentone inside panels, cards and slots
	HalftoneFade = 0,   -- halftone_fade.png  dots fading out of each menu's corner
	SpeedLines   = 0,   -- speedlines.png     radial speed lines (summon reveal, art)
	Sunburst     = 0,   -- sunburst.png       spinning rays behind character art
	Burst        = 0,   -- burst.png          action burst behind menu titles
	Pow          = 0,   -- pow.png            impact star on alerts and highlights
	InkFrame     = 0,   -- inkframe.png       hand-inked border on menus and HUD panels
	CardFrame    = 0,   -- cardframe.png      card outline with a rarity-coloured corner tag
	Paper        = 0,   -- paper.png          paper grain on menu backgrounds
}

------------------------------------------------------------------
-- RARITY FRAMES  (HUD unit slots)
-- Until a rarity has an id, its slot uses the gradient outline from MenuConfig.
-- Tip: use a frame image with a transparent middle so the unit name stays readable.
------------------------------------------------------------------
AssetIds.RarityFrames = {
	Common    = 0,
	Uncommon  = 0,
	Rare      = 0,
	Epic      = 0,
	Legendary = 0,
	Mythical  = 0,
	Mythic    = 0,
	Uber      = 0,
	Unknown   = 0,
}

------------------------------------------------------------------
-- UNIT / ITEM / COSMETIC ICONS
-- Keyed by the exact Name in UnitDatabase / ItemDatabase / CosmeticDatabase.
------------------------------------------------------------------
AssetIds.Units = {
	["Flame Ronin"]  = 0,
	["Flame Ninja"]  = 0,
	["noob"]         = 0,
	["epic dude"]    = 0,
	["Uber dude"]    = 0,
	["???"]          = 0,
	["Flame Shogun"] = 0,
	["Ember Rookie"] = 0,
}

AssetIds.Items = {
	["XP Crystal"] = 0,
	["XP Shard"]   = 0,
	["XP Core"]    = 0,
}

AssetIds.Cosmetics = {
	["Neon Visor"]     = 0,
	["Crimson Halo"]   = 0,
	["Glitch Mask"]    = 0,
	["Void Cape"]      = 0,
	["Ember Trail"]    = 0,
	["Frost Trail"]    = 0,
	["Storm Aura"]     = 0,
	["Obsidian Blade"] = 0,
}

-- Optional bigger picture shown in the inventory when a cosmetic is selected.
-- 0 = the cosmetic's icon is shown instead.
AssetIds.CosmeticPreviews = {
	["Neon Visor"]     = 0,
	["Crimson Halo"]   = 0,
	["Glitch Mask"]    = 0,
	["Void Cape"]      = 0,
	["Ember Trail"]    = 0,
	["Frost Trail"]    = 0,
	["Storm Aura"]     = 0,
	["Obsidian Blade"] = 0,
}

------------------------------------------------------------------
-- NPC PORTRAITS  (quest dialogue box)
-- Keyed by the NPC id in NPCQuestConfig.NPCs. 0 = the box shows a live picture
-- of the NPC's model instead.
------------------------------------------------------------------
AssetIds.NPCPortraits = {
	Pig = 0,
}

------------------------------------------------------------------
-- DAILY REWARD PICTURES  (optional, one per day 1-7)
-- 0 = the card uses the reward's own icon (currency / item / unit / cosmetic).
------------------------------------------------------------------
AssetIds.DailyRewards = {
	[1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0, [6] = 0, [7] = 0,
}

------------------------------------------------------------------
-- ANIMATIONS  (default R15 set used by templates/Animate)
-- Each entry is a list; more than one id = the animation picks among them.
------------------------------------------------------------------
AssetIds.Animations = {
	Idle     = { 507766666, 507766951, 507766388 },
	Walk     = { 507777826 },
	Run      = { 507767714 },
	Jump     = { 507765000 },
	Fall     = { 507767968 },
	Climb    = { 507765644 },
	Swim     = { 507784897 },
	SwimIdle = { 507785072 },
}

------------------------------------------------------------------
-- NORMALISING  (you don't need to touch anything below)
-- Turns every value above into "rbxassetid://<number>", or "" when unset,
-- so the rest of the game never has to worry about the format.
------------------------------------------------------------------
local function id(value, label)
	if type(value) == "number" then
		if value >= 1 and value == math.floor(value) then
			return "rbxassetid://" .. string.format("%.0f", value)
		end
		return ""
	end
	if value == nil then
		return ""
	end
	if type(value) ~= "string" then
		warn(string.format("[AssetIds] %s should be a number, got a %s. Ignoring it.", label or "?", type(value)))
		return ""
	end

	local s = (value:gsub("^%s+", ""):gsub("%s+$", ""))
	if s == "" then
		return ""
	end
	local digits = s:match("^rbxassetid://(%d+)$") or s:match("^(%d+)$")
	if digits then
		digits = digits:gsub("^0+", "")
		return digits == "" and "" or ("rbxassetid://" .. digits)
	end
	if s:find("^rbxasset://") then
		return s   -- a built-in Roblox client file, e.g. rbxasset://sounds/button.wav
	end

	warn(string.format("[AssetIds] %s = %q is not a valid asset id. Ignoring it.", label or "?", s))
	return ""
end

local function normalize(node, path)
	for key, value in pairs(node) do
		local here = path .. "." .. tostring(key)
		if type(value) == "table" then
			if value.Id ~= nil or value.Name ~= nil then
				value.Id = id(value.Id, here .. ".Id")   -- a music entry { Name, Id, Volume }
			else
				normalize(value, here)
			end
		else
			node[key] = id(value, here)
		end
	end
end

normalize(AssetIds, "AssetIds")

-- Public helper: normalise any id you build at runtime.
AssetIds.id = id

return AssetIds
