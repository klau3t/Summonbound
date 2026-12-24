-- Two servers and one save: only one may hold the lock (ServerStorage/PlayerDataStore).
local LOCKS, SAVES = "PlayerDataLocks_v1", "PlayerData_v1"
local function lock(id) return DATASTORES.data[LOCKS]["session_" .. id] end
local function save(id) return DATASTORES.data[SAVES]["player_" .. id] end

local a, b = SERVER("job-a"), SERVER("job-b")
local A, B = a.module("PlayerDataStore"), b.module("PlayerDataStore")
local function load(store, p) MOCK.task.spawn(store.load, p) end

-- both servers ask at the same moment, with slow DataStores
DATASTORES.latency = 0.3
local pa, pb = a.join(1), b.join(1)
load(A, pa)
load(B, pb)
PASS_TIME(3)
CHECK((pa:GetAttribute("DataStatus") == "saved") ~= (pb:GetAttribute("DataStatus") == "saved"), "exactly one server gets the lock")
CHECK(lock(1).job == "job-a", "the first server holds it")
PASS_TIME(20)
CHECK(pb:GetAttribute("DataStatus") == "temporary", "the other server plays on temporary data")

-- renewed while the player is in the game: never goes stale
PASS_TIME(200)
CHECK(MOCK.now + 1760000000 - lock(1).time < 60, "the lock is renewed during a long session")
CHECK(#MOCK.warnings == 1 and MOCK.warnings[1]:find("TEMPORARY"), "only the temporary data warning so far")

-- the server without the lock can't delete it
MOCK.task.spawn(B.release, pb)
PASS_TIME(3)
CHECK(lock(1).job == "job-a" and lock(1).time > 0, "leaving the other server keeps the owner's lock")

-- leaving frees it at once, and the save is written
A.get(pa).Currencies.Gems = 111
MOCK.task.spawn(A.release, pa)
PASS_TIME(3)
CHECK(save(1).Currencies.Gems == 111, "leaving saves")
local pb2 = b.join(1)
load(B, pb2)
PASS_TIME(2)
CHECK(pb2:GetAttribute("DataStatus") == "saved" and B.get(pb2).Currencies.Gems == 111, "the next server gets the lock and the save")
MOCK.task.spawn(B.release, pb2)
PASS_TIME(3)

-- a crashed server's stale lock can be taken over
DATASTORES.data[LOCKS].session_2 = { time = 1760000000 + math.floor(MOCK.now) - 61, job = "job-crashed" }
local p2 = b.join(2)
load(B, p2)
PASS_TIME(3)
CHECK(p2:GetAttribute("DataStatus") == "saved" and lock(2).job == "job-b", "a stale lock is taken over")

-- the old owner comes back: it must not save or delete the new owner's lock
DATASTORES.data[LOCKS].session_2 = { time = 1760000000 + math.floor(MOCK.now), job = "job-a" }
DATASTORES.data[SAVES].player_2 = { SchemaVersion = 5, Currencies = { Gems = 5 }, Inventory = {} }
B.get(p2).Currencies.Gems = 999
PASS_TIME(25)
CHECK(p2:GetAttribute("DataStatus") == "temporary", "the old owner notices it lost the lock")
MOCK.task.spawn(B.save, p2)
MOCK.task.spawn(B.release, p2)
PASS_TIME(5)
CHECK(save(2).Currencies.Gems == 5, "the old owner no longer writes the save")
CHECK(lock(2).job == "job-a" and lock(2).time > 0, "the old owner can't delete the new lock")

-- no lock when the lock can't be written
DATASTORES.fail = function(store) return store == LOCKS end
local p3 = a.join(3)
load(A, p3)
PASS_TIME(60)
CHECK(p3:GetAttribute("DataStatus") == "temporary", "a failed lock write is not a lock")

-- a short DataStore outage doesn't stop a session that still owns its lock
DATASTORES.fail = nil
local p4 = a.join(4)
load(A, p4)
PASS_TIME(2)
DATASTORES.fail = function(store) return store == LOCKS end
PASS_TIME(30)
DATASTORES.fail = nil
PASS_TIME(25)
A.get(p4).Currencies.Gems = 44
MOCK.task.spawn(A.release, p4)

-- rejoining the same server waits for the last save
local p4b = a.join(4)
load(A, p4b)
PASS_TIME(5)
CHECK(A.get(p4b).Currencies.Gems == 44, "a quick rejoin sees the last save")
CHECK(p4b:GetAttribute("DataStatus") == "saved" and lock(4).job == "job-a", "and holds the lock")

MOCK.warnings = {} -- the warnings above are expected
REPORT()
