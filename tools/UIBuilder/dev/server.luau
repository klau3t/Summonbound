------------------------------------------------------------------
-- FAKE SERVERS  (server scripts and ServerStorage modules without Studio)
--
--   local s = SERVER("job-a", { policy = fn })   one game server; all servers share DATASTORES
--   s.module("PlayerDataStore")                  require a ServerStorage / ReplicatedStorage module
--   s.run("SummonServer")                        run a ServerScriptService script
--   local p = s.join(userId) / s.leave(p)
--   s.fire("SummonUnit", player, ...)            a client fires a remote
--   s.sent("SummonResult")                       what the server sent: { { args... }, ... }
--   PASS_TIME(seconds), CHECK(ok, "what should be true")
------------------------------------------------------------------
function CHECK(ok, what)
	if not ok then table.insert(M.errors, "CHECK FAILED: " .. what) end
end

function PASS_TIME(seconds)
	FRAMES(math.ceil(seconds / 0.1), 0.1)
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end

-- DATASTORES.latency = seconds each call takes, DATASTORES.fail(store, method) = true to throw
DATASTORES = { latency = 0, data = {} }
local function fakeStore(name)
	local rows = DATASTORES.data[name] or {}
	DATASTORES.data[name] = rows
	local versions = {}
	local function call(method)
		if DATASTORES.latency > 0 then M.task.wait(DATASTORES.latency) end
		if DATASTORES.fail and DATASTORES.fail(name, method) then error("502: fake DataStore error", 0) end
	end
	local store = {}
	function store:GetAsync(key) call("GetAsync") return copy(rows[key]) end
	function store:SetAsync(key, value) call("SetAsync") rows[key] = copy(value) versions[key] = {} end
	function store:RemoveAsync(key) call("RemoveAsync") rows[key] = nil versions[key] = {} end
	function store:UpdateAsync(key, transform)
		while true do
			local seen = versions[key]
			local new = transform(copy(rows[key]))
			call("UpdateAsync")
			if versions[key] == seen then -- otherwise someone wrote meanwhile: ask again, like Roblox
				if new ~= nil then rows[key] = copy(new) versions[key] = {} end
				return copy(rows[key])
			end
		end
	end
	return store
end
local stores = {}

function SERVER(jobId, opts)
	opts = opts or {}
	local s = { players = {}, closing = {} }
	local world = Instance.new("Folder")
	local roots = {}
	for _, name in ipairs({ "ReplicatedStorage", "ServerStorage", "ServerScriptService" }) do
		roots[name] = folderFor(world, name)
	end
	for path in pairs(SOURCES) do
		local root, rel = path:match("^([^/]+)/(.+)%.lua$")
		if roots[root] and not rel:find("%.server$") and not rel:find("%.client$") then
			local dir, name = rel:match("^(.*)/([^/]+)$")
			moduleAt(dir and folderFor(roots[root], dir) or roots[root], name or rel, path)
		end
	end
	folderFor(roots.ServerStorage, "UnitModels")
	local menuRemotes = folderFor(roots.ReplicatedStorage, "MenuRemotes")
	for _, r in ipairs(REMOTES) do
		local e = Instance.new("RemoteEvent")
		e.Name = r
		e.Parent = menuRemotes
	end

	local playersService = {
		PlayerAdded = M.newSignal("PlayerAdded"), PlayerRemoving = M.newSignal("PlayerRemoving"),
		GetPlayers = function() return table.clone(s.players) end,
		GetPlayerByUserId = function(_, id)
			for _, p in ipairs(s.players) do if p.UserId == id then return p end end
			return nil
		end,
	}
	local services = {
		Players = playersService,
		ReplicatedStorage = roots.ReplicatedStorage,
		ServerStorage = roots.ServerStorage,
		ServerScriptService = roots.ServerScriptService,
		Workspace = folderFor(world, "Workspace"),
		RunService = { IsStudio = function() return false end, IsServer = function() return true end, IsClient = function() return false end,
			Heartbeat = M.newSignal("Heartbeat") },
		DataStoreService = { GetDataStore = function(_, name)
			stores[name] = stores[name] or fakeStore(name)
			return stores[name]
		end },
		PolicyService = { GetPolicyInfoForPlayerAsync = function(_, player) return opts.policy(player) end },
	}
	local fakeGame = {
		JobId = jobId, PlaceId = 1,
		GetService = function(_, name) return services[name] or M.getService(name) end,
		BindToClose = function(_, fn) table.insert(s.closing, fn) end,
	}

	local modules, load = {}, nil
	local env = setmetatable({ game = fakeGame, workspace = services.Workspace }, { __index = baseEnv })
	local function serverRequire(handle)
		if modules[handle] == nil then modules[handle] = load(rawget(handle, "_src"), handle)() end
		return modules[handle]
	end
	env.require = serverRequire
	load = function(path, scriptInst)
		local fn, err = loadstring(assert(SOURCES[path], "no source for " .. path), "=" .. path)
		if not fn then error("compile error: " .. tostring(err), 0) end
		return setfenv(fn, setmetatable({ script = scriptInst }, { __index = env }))
	end

	s.workspace, s.serverStorage = services.Workspace, roots.ServerStorage
	function s.module(name)
		return serverRequire(roots.ServerStorage:FindFirstChild(name, true) or roots.ReplicatedStorage:FindFirstChild(name, true))
	end
	function s.run(name)
		M.task.spawn(load("ServerScriptService/" .. name .. ".server.lua", roots.ServerScriptService))
		M.runDeferred()
	end
	function s.join(userId)
		local p = M.rawNew("Player", true)
		p.Name, p.DisplayName = "player" .. userId, "player" .. userId
		rawget(p, "_props").UserId = userId
		p.Parent = world
		table.insert(s.players, p)
		M.fire(playersService.PlayerAdded, p)
		M.runDeferred()
		return p
	end
	function s.leave(p)
		table.remove(s.players, table.find(s.players, p))
		M.fire(playersService.PlayerRemoving, p)
		p.Parent = nil
		M.runDeferred()
	end
	function s.fire(remote, player, ...)
		M.fire(menuRemotes[remote].OnServerEvent, player, ...)
		M.runDeferred()
	end
	function s.sent(remote)
		local out = {}
		for _, e in ipairs(M.clientLog) do
			if e[1] == remote then table.insert(out, { table.unpack(e, 3, table.maxn(e)) }) end
		end
		return out
	end
	return s
end
