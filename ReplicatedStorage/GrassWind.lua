-- ReplicatedStorage/GrassWind
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local GrassConfig = require(script.Parent:WaitForChild("GrassConfig"))

local GrassWind = {}

local active = {}          -- [BasePart] = { restCFrame, seed }
local heartbeatConn
local lastDirChange = 0
local windDir = Vector3.new(1, 0, 0)

local function randomUnitVector()
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function pickNewWindDir()
	windDir = randomUnitVector()
end

-- Returns true if a part should be swayed.
local function shouldSway(part)
	if not part:IsA("BasePart") then return false end

	local cfg = GrassConfig.Filter
	if cfg.Tag ~= "" and not CollectionService:HasTag(part, cfg.Tag) then
		return false
	end
	if cfg.NameContains ~= "" and not part.Name:find(cfg.NameContains, 1, true) then
		return false
	end
	return true
end

function GrassWind.add(part)
	if not shouldSway(part) then return end
	if active[part] then return end

	active[part] = {
		restCFrame = part.CFrame,
		seed = math.random() * 1000,
	}
end

function GrassWind.remove(part)
	active[part] = nil
end

function GrassWind.scan()
	active = {}
	local attr = GrassConfig.Wind.AttributeName

	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and obj:GetAttribute(attr) == true then
			GrassWind.add(obj)
		end
	end

	-- Also honor CollectionService tag if configured.
	if GrassConfig.Filter.Tag ~= "" then
		for _, obj in ipairs(CollectionService:GetTagged(GrassConfig.Filter.Tag)) do
			GrassWind.add(obj)
		end
	end
end

local function step(dt)
	if not GrassConfig.Wind.Enabled then return end
	local cfg = GrassConfig.Wind
	local now = os.clock()

	if now - lastDirChange >= cfg.DirectionChangeInterval then
		lastDirChange = now
		pickNewWindDir()
	end

	for part, data in pairs(active) do
		if not part.Parent then
			active[part] = nil
			continue
		end

		local t = now * cfg.Speed
		local turb = math.noise(t * 0.5, data.seed, 0) * cfg.Turbulence

		local offset = windDir * (cfg.Distance * (1 + turb))
		-- Add a gentle bob so it doesn't look mechanical.
		offset = offset + Vector3.new(0, math.sin(t + data.seed) * 0.05, 0)

		part.CFrame = data.restCFrame + offset
	end
end

function GrassWind.start()
	if heartbeatConn then return end
	GrassWind.scan()
	lastDirChange = os.clock()
	pickNewWindDir()
	heartbeatConn = RunService.Heartbeat:Connect(step)
end

function GrassWind.stop()
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	-- Restore rest positions.
	for part, data in pairs(active) do
		if part.Parent then
			part.CFrame = data.restCFrame
		end
	end
	active = {}
end

return GrassWind
