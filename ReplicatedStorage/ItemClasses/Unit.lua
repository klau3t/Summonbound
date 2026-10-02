--[[
	Unit  -  ModuleScript  (ReplicatedStorage/ItemClasses/Unit)

	Every unit is UNIQUE. Abilities and passives are declared on the
	unit's own data and copied onto the instance at creation.

	Evolution:
		Units optionally carry an `Evolution` table describing what they
		evolve into and what the evolution costs. The server validates
		and consumes the required materials before upgrading.

		The Evolution table shape:
			{
				ToTemplate = "Target Unit Name",  -- required
				Level      = 60,                 -- required level of this unit
				Coins      = 5000,               -- optional coin cost
				Gems       = 100,                -- optional gem cost
				Units      = {                   -- optional unit materials
					{ Name = "Ember Rookie", Count = 3 },
				},
				Items      = {                   -- optional item materials
					{ Name = "XP Crystal", Count = 5 },
				},
			}

	Rolled passives (Legendary and above):
		RolledPassives is a dense array, one entry per filled slot:
			{ Stat = "Power", Name = "Brutality", Rarity = "Epic", Value = 12.5 }
		Rolled at the Passive altar (see PassiveServer / PassiveConfig).
		Their bonuses are totaled by PassiveStats. The Power bonus is
		already included in getPower() and getStatsAtLevel().

	PERSISTED FIELDS (schema version 5):
	  Id, Name, Rarity, Description, Icon,
	  Element, BasePower, PowerPerLevel, MaxLevel,
	  Level, XP, Amount, EquippedSlot,
	  Abilities, Passives, RolledPassives, CosmeticSlots, EquippedCosmetics,
	  EvolutionStage, Evolution, Locked, Tradeable, OwnerUserId, Favorite
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemBase     = require(script.Parent.ItemBase)
local XPCurve      = require(ReplicatedStorage:WaitForChild("XPCurve"))
local PassiveStats = require(ReplicatedStorage:WaitForChild("PassiveStats"))

local Unit = setmetatable({}, { __index = ItemBase })
Unit.__index = Unit

Unit.className = "Unit"
Unit.tabName = "Units"
Unit.defaultAction = "Equip"
Unit.toggleEquip = false

------------------------------------------------------------------
-- SELL PRICING
------------------------------------------------------------------
Unit.SELL_BASE = {
	Common    = 50,
	Uncommon  = 150,
	Rare      = 400,
	Epic      = 1200,
	Legendary = 4000,
	Mythical  = 12000,
	Mythic    = 12000,
	Uber      = 25000,
	Unknown   = 25000,
}
Unit.SELL_LEVEL_VALUE = 25
Unit.SELL_FALLBACK = 25

------------------------------------------------------------------
-- DEFAULTS
------------------------------------------------------------------
Unit.DEFAULT_ELEMENT = "Neutral"

Unit.DEFAULT_COSMETIC_SLOTS = {
	"Hat", "Face", "Back", "Trail", "Aura",
}

Unit.FEED_BASE = 50
Unit.FEED_PER_LEVEL = 25
Unit.FEED_RARITY_BONUS = {
	Common = 0, Uncommon = 25, Rare = 75, Epic = 200,
	Legendary = 500, Mythical = 1500, Mythic = 1500, Uber = 5000,
	Unknown = 5000,
}

local DEFAULT_BASE_POWER = 100
local DEFAULT_POWER_PER_LEVEL = 15

------------------------------------------------------------------
-- ELEMENT MATCHUP
------------------------------------------------------------------
Unit.Chart = {
	Fire = { Nature = 2.0, Ice = 2.0, Water = 0.5, Earth = 0.5 },
	Water = { Fire = 2.0, Earth = 2.0, Nature = 0.5, Lightning = 0.5 },
	Nature = { Water = 2.0, Earth = 2.0, Fire = 0.5, Ice = 0.5 },
	Lightning = { Water = 2.0, Wind = 2.0, Earth = 0.5, Ice = 0.5 },
	Earth = { Lightning = 2.0, Fire = 2.0, Water = 0.5, Nature = 0.5 },
	Ice = { Nature = 2.0, Lightning = 2.0, Fire = 0.5, Water = 0.5 },
	Light = { Dark = 2.0, Void = 2.0, Blood = 0.5, Cosmic = 0.5 },
	Dark = { Light = 2.0, Arcane = 2.0, Blood = 0.5, Void = 0.5 },
	Arcane = { Dark = 2.0, Blood = 2.0, Light = 0.5, Cosmic = 0.5 },
	Cosmic = { Arcane = 2.0, Void = 2.0, Light = 0.5, Dark = 0.5 },
	Void = { Light = 2.0, Dark = 2.0, Cosmic = 0.5, Blood = 0.5 },
	Blood = { Light = 2.0, Nature = 2.0, Arcane = 0.5, Cosmic = 0.5 },
	Wind = { Earth = 2.0, Lightning = 0.5 },
	Crystal = { Earth = 2.0, Fire = 2.0, Ice = 0.5, Arcane = 0.5 },
}

function Unit.multiplier(attackerElement, defenderElement)
	if not attackerElement or not defenderElement then return 1.0 end
	if attackerElement == defenderElement then return 1.0 end
	local row = Unit.Chart[attackerElement]
	if not row then return 1.0 end
	return row[defenderElement] or 1.0
end

------------------------------------------------------------------
-- CONSTRUCTION
------------------------------------------------------------------
function Unit.new(data)
	local self = ItemBase.new(data)
	setmetatable(self, Unit)
	return self
end

function Unit:onConstruct(data)
	self.Level = data.Level or 0
	self.XP = data.XP or 0
	self.MaxLevel = data.MaxLevel or 100

	self.BasePower = data.BasePower or DEFAULT_BASE_POWER
	self.PowerPerLevel = data.PowerPerLevel or DEFAULT_POWER_PER_LEVEL

	self.Element = data.Element or Unit.DEFAULT_ELEMENT

	self.EquippedSlot = data.EquippedSlot or nil
	self.CosmeticSlots = data.CosmeticSlots or Unit.DEFAULT_COSMETIC_SLOTS
	self.EquippedCosmetics = data.EquippedCosmetics or {}

	self.Abilities = data.Abilities or {}
	self.Passives  = data.Passives  or {}
	self.RolledPassives = data.RolledPassives or {}

	self.EvolutionStage = data.EvolutionStage or 0
	self.Evolution = data.Evolution   -- may be nil (not evolvable)

	self.Locked = data.Locked == true
	self.Tradeable = data.Tradeable ~= false
	self.OwnerUserId = data.OwnerUserId
	self.Favorite = data.Favorite == true
end

------------------------------------------------------------------
-- FAVORITE
------------------------------------------------------------------
function Unit:getFavorite() return self.Favorite == true end
function Unit:setFavorite(value)
	self.Favorite = value == true
	return self.Favorite
end
function Unit:isFavorite() return self.Favorite == true end

------------------------------------------------------------------
-- POWER / STATS
------------------------------------------------------------------
-- Percent bonus to Power from rolled passives (e.g. 12.5)
function Unit:getPassivePowerBonus()
	return PassiveStats.getTotals(self).Power or 0
end

local function applyPowerBonus(basePower, bonusPercent)
	return math.floor(basePower * (1 + bonusPercent / 100) + 0.5)
end

function Unit:getPower()
	local base = self.BasePower + self.Level * self.PowerPerLevel
	return applyPowerBonus(base, self:getPassivePowerBonus())
end

function Unit:getStatsAtLevel(level)
	level = math.clamp(math.floor(level or 0), 0, self.MaxLevel)
	local base = self.BasePower + level * self.PowerPerLevel
	return {
		Level = level,
		Power = applyPowerBonus(base, self:getPassivePowerBonus()),
		BasePower = self.BasePower,
		PowerPerLevel = self.PowerPerLevel,
		Element = self.Element,
	}
end

function Unit:getTotalXpForLevel(level)
	local total = 0
	for l = 0, level - 1 do
		total += XPCurve.xpForLevel(l)
	end
	return total
end

function Unit:getLevel() return self.Level end
function Unit:getBasePower() return self.BasePower end
function Unit:getPowerPerLevel() return self.PowerPerLevel end
function Unit:getElement() return self.Element end

function Unit:getXP() return self.XP or 0 end
function Unit:getXPToNext() return XPCurve.xpForLevel(self.Level or 0) end

function Unit:levelUp(amount)
	amount = amount or 1
	self.Level = math.clamp(self.Level + amount, 0, self.MaxLevel)
end

------------------------------------------------------------------
-- SELL
------------------------------------------------------------------
function Unit:getSellPrice()
	local base = Unit.SELL_BASE[self.Rarity] or Unit.SELL_FALLBACK
	return base + (self.Level or 0) * Unit.SELL_LEVEL_VALUE
end

function Unit:canBeSold() return not self:isFavorite() end
function Unit:canBeFed()  return not self:isFavorite() end

------------------------------------------------------------------
-- EVOLUTION
------------------------------------------------------------------
-- Is this unit evolvable at all?
function Unit:hasEvolution()
	return type(self.Evolution) == "table"
		and type(self.Evolution.ToTemplate) == "string"
		and self.Evolution.ToTemplate ~= ""
end

-- Returns a normalized cost table:
--   {
--     ToTemplate = string,
--     Level      = number,
--     Coins      = number,
--     Gems       = number,
--     Units      = { { Name = string, Count = number }, ... },
--     Items      = { { Name = string, Count = number }, ... },
--   }
-- or nil if the unit isn't evolvable.
function Unit:getEvolutionCost()
	if not self:hasEvolution() then return nil end
	local evo = self.Evolution

	local cost = {
		ToTemplate = evo.ToTemplate,
		Level      = math.max(0, math.floor(evo.Level or 0)),
		Coins      = math.max(0, math.floor(evo.Coins or 0)),
		Gems       = math.max(0, math.floor(evo.Gems or 0)),
		Units      = {},
		Items      = {},
	}

	if type(evo.Units) == "table" then
		for _, entry in ipairs(evo.Units) do
			if type(entry) == "table"
				and type(entry.Name) == "string"
				and entry.Name ~= ""
			then
				table.insert(cost.Units, {
					Name = entry.Name,
					Count = math.max(1, math.floor(entry.Count or 1)),
				})
			end
		end
	end

	if type(evo.Items) == "table" then
		for _, entry in ipairs(evo.Items) do
			if type(entry) == "table"
				and type(entry.Name) == "string"
				and entry.Name ~= ""
			then
				table.insert(cost.Items, {
					Name = entry.Name,
					Count = math.max(1, math.floor(entry.Count or 1)),
				})
			end
		end
	end

	return cost
end

-- Client-friendly check: is the *level* requirement satisfied?
-- (Server will additionally check coins and materials.)
function Unit:meetsLevelRequirement()
	local cost = self:getEvolutionCost()
	if not cost then return false end
	return (self.Level or 0) >= cost.Level
end

-- Overwrite this unit's identity with a target template.
-- Level, XP and RolledPassives are preserved (extra rolled passives
-- beyond the new form's slot count are simply ignored by PassiveStats).
-- Abilities/passives/cosmetic slots are replaced wholesale by whatever
-- the template provides.
function Unit:applyEvolutionResult(targetTemplate)
	self.EvolutionStage = (self.EvolutionStage or 0) + 1

	self.Name          = targetTemplate.Name          or self.Name
	self.Rarity        = targetTemplate.Rarity        or self.Rarity
	self.Description   = targetTemplate.Description   or self.Description
	self.Icon          = targetTemplate.Icon          or self.Icon
	self.Element       = targetTemplate.Element       or self.Element
	self.BasePower     = targetTemplate.BasePower     or self.BasePower
	self.PowerPerLevel = targetTemplate.PowerPerLevel or self.PowerPerLevel
	self.MaxLevel      = targetTemplate.MaxLevel      or self.MaxLevel

	if targetTemplate.Abilities     then self.Abilities     = targetTemplate.Abilities     end
	if targetTemplate.Passives      then self.Passives      = targetTemplate.Passives      end
	if targetTemplate.CosmeticSlots then self.CosmeticSlots = targetTemplate.CosmeticSlots end

	-- The new form's own evolution config (so chains work).
	self.Evolution = targetTemplate.Evolution
end

------------------------------------------------------------------
-- ELEMENT DAMAGE
------------------------------------------------------------------
function Unit:getDamageAgainst(other)
	local theirEl = "Neutral"
	if other and type(other.getElement) == "function" then
		theirEl = other:getElement()
	elseif type(other) == "string" then
		theirEl = other
	end
	return Unit.multiplier(self:getElement(), theirEl)
end

------------------------------------------------------------------
-- ABILITIES
------------------------------------------------------------------
function Unit:getAbilities() return self.Abilities end
function Unit:getAbilityById(id)
	for _, def in ipairs(self.Abilities) do
		if def.Id == id then return def end
	end
	return nil
end
function Unit:getAbilityForKeybind(keyName)
	for _, def in ipairs(self.Abilities) do
		if def.Keybind == keyName then return def end
	end
	return nil
end
function Unit:addAbility(def)
	if type(def) ~= "table" or not def.Id then return false end
	for _, existing in ipairs(self.Abilities) do
		if existing.Id == def.Id then return false end
	end
	table.insert(self.Abilities, def)
	return true
end
function Unit:removeAbility(id)
	for i = #self.Abilities, 1, -1 do
		if self.Abilities[i].Id == id then
			table.remove(self.Abilities, i)
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- PASSIVES (template / combat-hook passives)
------------------------------------------------------------------
function Unit:getPassives() return self.Passives end
function Unit:getPassivesByHook(hookName)
	local out = {}
	for _, def in ipairs(self.Passives) do
		if def.Hook == hookName then
			table.insert(out, def)
		end
	end
	return out
end
function Unit:addPassive(def)
	if type(def) ~= "table" or not def.Id then return false end
	for _, existing in ipairs(self.Passives) do
		if existing.Id == def.Id then return false end
	end
	table.insert(self.Passives, def)
	return true
end
function Unit:removePassive(id)
	for i = #self.Passives, 1, -1 do
		if self.Passives[i].Id == id then
			table.remove(self.Passives, i)
			return true
		end
	end
	return false
end
function Unit:getPassiveCount() return #self.Passives end

------------------------------------------------------------------
-- ROLLED PASSIVES (stat bonuses rolled at the altar)
------------------------------------------------------------------
function Unit:getRolledPassives() return self.RolledPassives end
function Unit:getPassiveSlotCount() return PassiveStats.getSlotCount(self) end
function Unit:getPassiveTotals() return PassiveStats.getTotals(self) end

------------------------------------------------------------------
-- COSMETICS
------------------------------------------------------------------
function Unit:getCosmeticInSlot(slotName)
	return self.EquippedCosmetics[slotName]
end
function Unit:setCosmeticInSlot(slotName, cosmeticId)
	local allowed = false
	for _, s in ipairs(self.CosmeticSlots) do
		if s == slotName then allowed = true; break end
	end
	if not allowed then return false end
	self.EquippedCosmetics[slotName] = cosmeticId
	return true
end
function Unit:clearCosmeticInSlot(slotName)
	self.EquippedCosmetics[slotName] = nil
end
function Unit:getCosmeticSlots()
	return self.CosmeticSlots
end

------------------------------------------------------------------
-- FEED VALUE
------------------------------------------------------------------
function Unit:getXpValue()
	local bonus = Unit.FEED_RARITY_BONUS[self.Rarity] or 0
	return Unit.FEED_BASE + self.Level * Unit.FEED_PER_LEVEL + bonus
end

Unit.feedValue = Unit.getXpValue

------------------------------------------------------------------
-- RENDERING
------------------------------------------------------------------
function Unit:renderStats(ctx, setStat)
	local C = ctx.theme.Colors
	setStat("Level", self.Level .. " / " .. self.MaxLevel, C.Hot)
	setStat("Power", ctx.commas(self:getPower()), C.Gold)
	setStat("Element", tostring(self.Element), C.Cyan)

	-- Traits = built-in combat traits + rolled trait slots that hold something
	local count = self:getPassiveCount()
	for i = 1, PassiveStats.getSlotCount(self) do
		if PassiveStats.resolve(self.RolledPassives and self.RolledPassives[i]) then
			count += 1
		end
	end
	local label = count > 0
		and (count .. " trait" .. (count == 1 and "" or "s"))
		or "none"
	setStat("Traits", label, C.SubText)

	if self.EquippedSlot then
		setStat("Status", "Slot " .. self.EquippedSlot, C.Green)
	else
		setStat("Status", "In Reserve", C.SubText)
	end
end

return Unit
