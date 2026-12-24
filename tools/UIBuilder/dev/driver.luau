--!nocheck
-- Loads the real repo sources into the mock world, runs GameMenus, then the
-- SCENARIO. Prints JSON dumps between markers for render.py.
local M = MOCK
local T = M.types
local Instance = M.Instance
local task = M.task

------------------------------------------------------------------
-- JSON
------------------------------------------------------------------
local function esc(s)
	return (s:gsub('[%c"\\]', function(c)
		if c == '"' then return '\\"' elseif c == "\\" then return "\\\\"
		elseif c == "\n" then return "\\n" elseif c == "\t" then return "\\t"
		else return string.format("\\u%04x", string.byte(c)) end
	end))
end
local function json(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" then return v and "true" or "false" end
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "null" end
		return string.format("%.6g", v)
	end
	if t == "string" then return '"' .. esc(v) .. '"' end
	if t == "table" then
		if #v > 0 or next(v) == nil then
			local parts = {}
			for i = 1, #v do parts[i] = json(v[i]) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, val in pairs(v) do table.insert(parts, json(tostring(k)) .. ":" .. json(val)) end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return '"<' .. t .. '>"'
end

local function ser(v)
	local tt = M.typeof(v)
	if tt == "Color3" then return { "C3", v.R, v.G, v.B } end
	if tt == "UDim2" then return { "U2", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if tt == "UDim" then return { "U", v.Scale, v.Offset } end
	if tt == "Vector2" then return { "V2", v.X, v.Y } end
	if tt == "EnumItem" then return { "E", v.EnumType.Name, v.Name } end
	if tt == "Font" then return { "F", v.Family, v.Weight.Name, v.Style.Name } end
	if tt == "Rect" then return { "R", v.Min.X, v.Min.Y, v.Max.X, v.Max.Y } end
	if tt == "NumberSequence" then
		local k = {}
		for _, kp in ipairs(v.Keypoints) do table.insert(k, { kp.Time, kp.Value }) end
		return { "NS", k }
	end
	if tt == "ColorSequence" then
		local k = {}
		for _, kp in ipairs(v.Keypoints) do table.insert(k, { kp.Time, kp.Value.R, kp.Value.G, kp.Value.B }) end
		return { "CS", k }
	end
	if tt == "number" or tt == "string" or tt == "boolean" then return v end
	return nil
end

local SKIP = { AbsoluteSize = true, AbsolutePosition = true, AbsoluteRotation = true, TextBounds = true, ContentText = true,
	AbsoluteWindowSize = true, AbsoluteCanvasSize = true, AbsoluteContentSize = true, AbsoluteCellSize = true, AbsoluteCellCount = true, ClassName = true }
local function dumpInst(inst)
	local def = rawget(inst, "_class")
	local node = { c = def.name, n = rawget(inst, "_props").Name, p = {}, k = {} }
	local d = def
	local seen = {}
	while d do
		for k, _ in pairs(d.props) do
			if not seen[k] and not SKIP[k] then
				seen[k] = true
				local ok, val = pcall(function() return inst[k] end)
				if ok then
					local s = ser(val)
					if s ~= nil then node.p[k] = s end
				end
			end
		end
		d = d.super
	end
	local attrs = rawget(inst, "_attrs")
	if next(attrs) then
		node.a = {}
		for k, v in pairs(attrs) do node.a[k] = ser(v) end
	end
	for _, c in ipairs(rawget(inst, "_children")) do
		local cd = rawget(c, "_class")
		local cn = cd.name
		if not (cn == "ModuleScript" or cn == "LocalScript" or cn == "Script" or cn:find("Value$")
			or cn == "Sound" or cn == "Folder" and false) then
			table.insert(node.k, dumpInst(c))
		end
	end
	return node
end

local function dumpExplicit(inst)
	local def = rawget(inst, "_class")
	local props = rawget(inst, "_props")
	local node = { c = def.name, n = props.Name, p = {}, k = {} }
	for k, v in pairs(props) do
		if k ~= "Name" and not (k == "Font" and props.FontFace ~= nil) then
			local sv = ser(v)
			if sv ~= nil then node.p[k] = sv end
		end
	end
	local attrs = rawget(inst, "_attrs")
	if next(attrs) then
		node.a = {}
		for k, v in pairs(attrs) do node.a[k] = ser(v) end
	end
	for _, c in ipairs(rawget(inst, "_children")) do
		table.insert(node.k, dumpExplicit(c))
	end
	return node
end

function DUMP_GUI(label, root)
	print("@@DUMP " .. label)
	print(json(dumpExplicit(root)))
	print("@@END")
end

-- Recreates a dumped ScreenGui (Luau table from tool.py) under parent.
function LOAD_GUI(node, parent)
	local inst = Instance.new(node.c)
	for k, v in pairs(node.p or {}) do inst[k] = v end
	inst.Name = node.n
	for k, v in pairs(node.a or {}) do inst:SetAttribute(k, v) end
	for _, child in ipairs(node.k or {}) do LOAD_GUI(child, inst) end
	if parent then inst.Parent = parent end
	return inst
end

function DUMP(label, root)
	print("@@DUMP " .. label)
	print(json(dumpInst(root)))
	print("@@END")
end

------------------------------------------------------------------
-- WORLD
------------------------------------------------------------------
local game = M.game
local Players = M.getService("Players")
local RS = M.getService("ReplicatedStorage")
local ws = M.getService("Workspace")
for _, s in ipairs({ "RunService", "TweenService", "Lighting", "SoundService", "UserInputService", "StarterPlayer", "ServerStorage" }) do
	M.getService(s)
end
local cam = Instance.new("Camera")
cam.Name = "Camera"
cam.Parent = ws
rawget(ws, "_props").CurrentCamera = cam

local player = M.rawNew("Player", true)
player.Name = "fusionlegend342"
local pgui = Instance.new("PlayerGui"); pgui.Name = "PlayerGui"; pgui.Parent = player
local pscripts = Instance.new("PlayerScripts"); pscripts.Name = "PlayerScripts"; pscripts.Parent = player
player.Parent = Players
rawget(Players, "_props").LocalPlayer = player
for k, v in pairs(PLAYER_ATTRS) do player:SetAttribute(k, v) end
M.player = player
M.playerGui = pgui

local function moduleAt(parent, name, path)
	local m = Instance.new("ModuleScript")
	m.Name = name
	rawset(m, "_src", path)
	m.Parent = parent
	return m
end

local folders = {}
local function folderFor(root, rel)
	local node = root
	for part in string.gmatch(rel, "[^/]+") do
		local f = node:FindFirstChild(part)
		if not f then
			f = Instance.new("Folder")
			f.Name = part
			f.Parent = node
		end
		node = f
	end
	return node
end

-- ReplicatedStorage modules
for path, _ in pairs(SOURCES) do
	local rel = path:match("^ReplicatedStorage/(.+)%.lua$")
	if rel and not rel:find("%.server$") and not rel:find("%.client$") then
		local dir, name = rel:match("^(.*)/([^/]+)$")
		local parent = dir and folderFor(RS, dir) or RS
		moduleAt(parent, name or rel, path)
	end
end
local remotes = Instance.new("Folder")
remotes.Name = "MenuRemotes"
remotes.Parent = RS
for _, r in ipairs(REMOTES) do
	local e = Instance.new("RemoteEvent")
	e.Name = r
	e.Parent = remotes
end

-- UI builder sources (tools/UIBuilder) -> ServerStorage.UIBuilder
local SS = M.getService("ServerStorage")
for path, _ in pairs(SOURCES) do
	local rel = path:match("^tools/UIBuilder/(.+)%.lua$")
	if rel then
		local dir, name = rel:match("^(.*)/([^/]+)$")
		local parent = folderFor(SS, "UIBuilder" .. (dir and ("/" .. dir) or ""))
		moduleAt(parent, name or rel, path)
	end
end

-- GameMenus LocalScript tree (Rojo layout: init.client.lua = the script itself)
local GM = "StarterPlayer/StarterPlayerScripts/GameMenus/"
local gameMenus = Instance.new("LocalScript")
gameMenus.Name = "GameMenus"
rawset(gameMenus, "_src", GM .. "init.client.lua")
gameMenus.Parent = pscripts
for path, _ in pairs(SOURCES) do
	if path:sub(1, #GM) == GM and path ~= GM .. "init.client.lua" then
		local rel = path:sub(#GM + 1):gsub("%.lua$", "")
		local dir, name = rel:match("^(.*)/([^/]+)$")
		local parent = dir and folderFor(gameMenus, dir) or gameMenus
		moduleAt(parent, name or rel, path)
	end
end

------------------------------------------------------------------
-- RUNNING SCRIPTS
------------------------------------------------------------------
local cache = {}
local loading = {}
local baseEnv
local function makeEnv(scriptInst)
	local env = setmetatable({ script = scriptInst }, { __index = baseEnv })
	return env
end
local function compile(path, scriptInst)
	local src = SOURCES[path]
	assert(src, "no source for " .. tostring(path))
	local fn, err = loadstring(src, "=" .. path)
	if not fn then error("compile error: " .. tostring(err), 0) end
	setfenv(fn, makeEnv(scriptInst))
	return fn
end
local function req(handle)
	if M.typeof(handle) ~= "Instance" or rawget(handle, "_class").name ~= "ModuleScript" then
		error("Attempted to call require with invalid argument(s). (" .. M.typeof(handle) .. ")", 2)
	end
	if cache[handle] ~= nil then return cache[handle] end
	if loading[handle] then error("Recursive require of " .. M.fullName(handle), 2) end
	loading[handle] = true
	local path = rawget(handle, "_src")
	local fn = compile(path, handle)
	local results = table.pack(fn())
	loading[handle] = nil
	if results.n ~= 1 then error("Module code did not return exactly one value: " .. path, 2) end
	cache[handle] = results[1]
	return results[1]
end
M.require = req

local realOs = os
baseEnv = setmetatable({
	game = game, workspace = ws, Workspace = ws,
	Instance = Instance, typeof = M.typeof, require = req,
	task = M.task,
	wait = function(t) return M.task.wait(t) end,
	delay = M.task.delay, spawn = M.task.spawn,
	tick = function() return M.now end,
	time = function() return M.now end,
	elapsedTime = function() return M.now end,
	warn = function(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
		table.insert(M.warnings, table.concat(parts, " "))
	end,
	print = function(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
		table.insert(M.prints, table.concat(parts, " "))
	end,
	os = {
		clock = function() return M.now end,
		time = function(t) if t then return realOs.time(t) end return 1760000000 + math.floor(M.now) end,
		date = realOs.date, difftime = realOs.difftime,
	},
	DateTime = { now = function() return { UnixTimestamp = 1760000000 + math.floor(M.now), UnixTimestampMillis = (1760000000 + M.now) * 1000 } end },
	shared = {}, _G = {},
}, { __index = function(_, k)
	local v = T[k]
	if v ~= nil then return v end
	return _G[k]
end })

function RUN_SCRIPT(path, scriptInst)
	local fn = compile(path, scriptInst)
	local co = coroutine.create(fn)
	M.resume(co)
	M.runDeferred()
end

-- Runs the Command Bar helper tools/anime-theme.lua on StarterGui.GameMenus.
function THEME()
	local fn = assert(loadstring(SOURCES["tools/anime-theme.lua"], "=anime-theme"))
	setfenv(fn, setmetatable({ task = { wait = function() end } }, { __index = baseEnv }))
	fn()
end

local RunService = M.getService("RunService")
function FRAMES(n, dt)
	dt = dt or 1 / 60
	for _ = 1, n do
		M.now += dt
		M.stepTweens()
		M.fire(RunService.RenderStepped, dt)
		for _, f in ipairs(M.renderBinds) do task.spawn(f, dt) end
		M.fire(RunService.Heartbeat, dt)
		M.fire(RunService.Stepped, M.now, dt)
		M.runTimers()
	end
end

function FIRE_REMOTE(name, ...)
	local r = remotes:FindFirstChild(name)
	assert(r, "no remote " .. name)
	M.fire(r.OnClientEvent, ...)
	M.runDeferred()
end

function MODULE(name)
	local inst = gameMenus:FindFirstChild(name, true) or RS:FindFirstChild(name, true)
	assert(inst, "no module " .. name)
	return req(inst)
end

function FIND(root, path)
	local node = root
	for part in string.gmatch(path, "[^/]+") do
		node = node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end

function CLICK(btn)
	M.fire(btn.MouseEnter)
	M.fire(btn.MouseButton1Down)
	FRAMES(2)
	M.fire(btn.MouseButton1Up)
	M.fire(btn.MouseButton1Click)
	M.fire(btn.Activated)
	M.runDeferred()
end

function HOVER(btn)
	M.fire(btn.MouseEnter)
	M.runDeferred()
end

function REPORT()
	print("@@ERRORS")
	for _, e in ipairs(M.errors) do print(e) print("--") end
	print("@@WARNINGS")
	for _, w in ipairs(M.warnings) do print(w) end
	print("@@PRINTS")
	for _, w in ipairs(M.prints) do print(w) end
	print("@@REMOTES")
	for _, r in ipairs(M.remoteLog) do print(tostring(r[1])) end
	print("@@END")
end

M.gameMenus = gameMenus
M.remotes = remotes
