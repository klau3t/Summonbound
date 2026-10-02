--[[
	SunriseLighting  -  Script  (ServerScriptService)

	Pre-sunrise look: still dark and blue, but bright enough to see,
	with a warm orange glow low on the horizon.

	Safe to run every time: it reuses existing effects by name instead
	of stacking duplicates.

	QUICK TUNING
	  Darker  -> lower CLOCK_TIME (5.3) and AMBIENT / OUTDOOR_AMBIENT
	  Lighter -> raise CLOCK_TIME (5.85) or brighten the ambient colors
	  (The sun rises at 6.0, so stay just under it.)

	Lighting.Technology (Future / ShadowMap) can't be set from a script.
	Set it in Studio: Lighting > Technology.  Future looks best here.
]]

local Lighting = game:GetService("Lighting")

------------------------------------------------------------------
-- CONFIG
------------------------------------------------------------------
local CLOCK_TIME      = 5.6
local AMBIENT         = Color3.fromRGB(48, 52, 82)    -- indoor / shaded fill
local OUTDOOR_AMBIENT = Color3.fromRGB(75, 82, 122)   -- sky fill on outdoor surfaces
local COLOR_SHIFT_TOP = Color3.fromRGB(255, 160, 100) -- warm sun-side tint
local COLOR_SHIFT_BOT = Color3.fromRGB(45, 45, 100)   -- cool shadow-side tint

------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------
local function getOrCreate(className, name)
	local existing = Lighting:FindFirstChild(name)
	if existing and existing:IsA(className) then
		return existing
	end
	if existing then existing:Destroy() end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst
end

------------------------------------------------------------------
-- CORE LIGHTING
------------------------------------------------------------------
Lighting.ClockTime = CLOCK_TIME
Lighting.GeographicLatitude = 30

Lighting.Brightness = 1.6
Lighting.Ambient = AMBIENT
Lighting.OutdoorAmbient = OUTDOOR_AMBIENT
Lighting.ColorShift_Top = COLOR_SHIFT_TOP
Lighting.ColorShift_Bottom = COLOR_SHIFT_BOT

Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.5
Lighting.ExposureCompensation = 0.25

Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.45

------------------------------------------------------------------
-- ATMOSPHERE  (horizon glow + haze; replaces old-style fog)
------------------------------------------------------------------
local atmosphere = getOrCreate("Atmosphere", "SunriseAtmosphere")
atmosphere.Density = 0.34
atmosphere.Offset = 0.25
atmosphere.Color = Color3.fromRGB(190, 165, 200)   -- soft lavender sky haze
atmosphere.Decay = Color3.fromRGB(255, 125, 85)    -- orange near the horizon
atmosphere.Glare = 0.6
atmosphere.Haze = 1.7

------------------------------------------------------------------
-- SKY  (stars still faintly visible, sun sitting just below the horizon)
------------------------------------------------------------------
local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
sky.Name = "Sky"
sky.Parent = Lighting
sky.CelestialBodiesShown = true
sky.StarCount = 1800
sky.SunAngularSize = 14
sky.MoonAngularSize = 8

------------------------------------------------------------------
-- POST-PROCESSING
------------------------------------------------------------------
local cc = getOrCreate("ColorCorrectionEffect", "SunriseColorCorrection")
cc.Brightness = 0.02
cc.Contrast = 0.12
cc.Saturation = 0.12
cc.TintColor = Color3.fromRGB(255, 236, 246)       -- faint warm-pink tint

local bloom = getOrCreate("BloomEffect", "SunriseBloom")
bloom.Intensity = 0.55
bloom.Size = 28
bloom.Threshold = 1.0

local rays = getOrCreate("SunRaysEffect", "SunriseRays")
rays.Intensity = 0.1
rays.Spread = 0.6
