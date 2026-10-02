--[[
	LobbyMusic  -  LocalScript  (StarterPlayer > StarterPlayerScripts)

	Plays the playlist in ReplicatedStorage/MusicConfig on a loop, crossfading
	between tracks. Shuffle or in-order, repeats forever. Songs that fail to
	load are skipped; if every song fails the script stops trying.

	Adjust the player's music with the "Music" SoundGroup in SoundService
	(created here), e.g. for a settings slider later.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("MusicConfig"))

if not Config.Enabled then return end

local songs = {}
for _, s in ipairs(Config.Songs) do
	if type(s) == "table" and type(s.Id) == "string" and s.Id ~= "" and s.Id ~= "rbxassetid://0" then
		table.insert(songs, s)
	end
end
if #songs == 0 then
	print("[LobbyMusic] No songs in MusicConfig.Songs, so no music will play.")
	return
end

------------------------------------------------------------------
-- SOUND GROUP
------------------------------------------------------------------
local group = SoundService:FindFirstChild("Music")
if not (group and group:IsA("SoundGroup")) then
	group = Instance.new("SoundGroup")
	group.Name = "Music"
	group.Parent = SoundService
end
group.Volume = Config.Volume

------------------------------------------------------------------
-- ORDER
------------------------------------------------------------------
local bag = {}
local lastIndex = nil

local function refillBag()
	bag = {}
	for i = 1, #songs do bag[i] = i end
	if Config.Shuffle then
		for i = #bag, 2, -1 do
			local j = math.random(i)
			bag[i], bag[j] = bag[j], bag[i]
		end
		-- don't repeat the previous song back to back
		if #bag > 1 and bag[1] == lastIndex then
			bag[1], bag[#bag] = bag[#bag], bag[1]
		end
	end
end

local function nextIndex()
	if #bag == 0 then refillBag() end
	lastIndex = table.remove(bag, 1)
	return lastIndex
end

------------------------------------------------------------------
-- PLAYBACK
------------------------------------------------------------------
local FADE = math.max(0, Config.FadeTime)

local function fadeTo(sound, volume, time)
	if not sound.Parent then return end
	TweenService:Create(sound, TweenInfo.new(time, Enum.EasingStyle.Sine), { Volume = volume }):Play()
end

-- Returns true when loaded, false on timeout / failure.
local function waitForLoad(sound)
	local deadline = os.clock() + Config.LoadTimeout
	while not sound.IsLoaded and os.clock() < deadline do
		task.wait(0.1)
	end
	return sound.IsLoaded and sound.TimeLength > 0
end

local current = nil
local failures = 0

task.wait(Config.StartDelay)

while true do
	local song = songs[nextIndex()]
	local target = math.clamp(song.Volume or 1, 0, 1)

	local sound = Instance.new("Sound")
	sound.Name = "LobbySong"
	sound.SoundId = song.Id
	sound.Volume = 0
	sound.Looped = false
	sound.SoundGroup = group
	sound.Parent = group

	if not waitForLoad(sound) then
		warn("[LobbyMusic] Could not load: " .. tostring(song.Name or song.Id) .. " (skipping)")
		sound:Destroy()
		failures += 1
		if failures >= #songs then
			warn("[LobbyMusic] Every song failed to load. Check the ids in MusicConfig. Stopping.")
			return
		end
		task.wait(0.5)
		continue
	end
	failures = 0

	-- bring it in, send the previous one out
	local previous = current
	current = sound
	sound:Play()
	fadeTo(sound, target, FADE)
	if previous then
		fadeTo(previous, 0, FADE)
		task.delay(FADE + 0.1, function() previous:Destroy() end)
	end
	print("[LobbyMusic] Now playing: " .. tostring(song.Name or song.Id))

	-- wait until it's time to crossfade into the next one
	local leadOut = math.min(FADE, sound.TimeLength / 2)
	while sound.Parent and sound.IsPlaying do
		if sound.TimePosition >= sound.TimeLength - leadOut then break end
		task.wait(0.25)
	end
	-- if the sound stopped early (e.g. destroyed), just move on
end
