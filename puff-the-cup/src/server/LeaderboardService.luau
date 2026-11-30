--!strict
-- Fills the standing leaderboards in the lobby (doc 7.1): avatar headshot,
-- rank medal, name and value for the top 10 on each board. Wins and streaks
-- count matches against real players only; bot wins never reach a board. Uses
-- OrderedDataStores; in Studio without API access it ranks the players in
-- the server instead, so the boards still show something while testing.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local LeaderboardService = {}

type BoardDef = { board: string, store: string, weekly: boolean?, stat: (DataService.Data) -> number, format: (number) -> string }

local WEEK_SECONDS = 604800
local MONDAY_OFFSET = 345600 -- 1970-01-05 was a Monday

local function weekNumber(): number
	return math.floor((os.time() - MONDAY_OFFSET) / WEEK_SECONDS)
end

local weekly: { [Player]: number } = {}

local BOARDS: { BoardDef } = {
	{
		board = "TopWins",
		store = "LB_PvpWins",
		stat = function(d)
			return d.PvpWins
		end,
		format = function(n)
			return Format.number(n)
		end,
	},
	{
		board = "WeeklyWins",
		store = "LB_PvpWeeklyWins",
		weekly = true,
		stat = function(_d)
			return 0 -- filled from the weekly counter below
		end,
		format = function(n)
			return Format.number(n)
		end,
	},
	{
		board = "BestStreak",
		store = "LB_PvpBestStreak",
		stat = function(d)
			return d.BestPvpStreak
		end,
		format = function(n)
			return Format.number(n)
		end,
	},
	{
		board = "MostCash",
		store = "LB_Cash",
		stat = function(d)
			return d.Cash
		end,
		format = function(n)
			return Format.cash(n)
		end,
	},
}

local stores: { [string]: OrderedDataStore } = {}
local storesOk = true
local names: { [number]: string } = {}

local function storeFor(def: BoardDef): OrderedDataStore?
	if not storesOk then
		return nil
	end
	local name = if def.weekly then def.store .. "_" .. weekNumber() else def.store
	local existing = stores[name]
	if existing then
		return existing
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	if not ok then
		storesOk = false
		return nil
	end
	stores[name] = store
	return store
end

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.DisplayName
		return player.DisplayName
	end
	local ok, result = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local n = if ok and result then result else "Player"
	names[userId] = n
	return n
end

local function statFor(def: BoardDef, player: Player, data: DataService.Data): number
	if def.weekly then
		return weekly[player] or 0
	end
	return def.stat(data)
end

-- Writes a player's current values to every store.
local function pushPlayer(player: Player)
	local data = DataService.get(player)
	if not data or not storesOk then
		return
	end
	for _, def in BOARDS do
		local store = storeFor(def)
		if store then
			local value = math.floor(statFor(def, player, data))
			local ok = pcall(function()
				store:SetAsync("p_" .. player.UserId, value)
			end)
			if not ok then
				storesOk = false
				return
			end
		end
	end
end

type Entry = { userId: number, value: number }

local function topEntries(def: BoardDef): { Entry }
	local out: { Entry } = {}
	local store = storeFor(def)
	if store then
		local ok, pages = pcall(function()
			return store:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			for _, item in pages:GetCurrentPage() do
				local id = tonumber(string.match(item.key, "%d+"))
				if id then
					table.insert(out, { userId = id, value = item.value })
				end
			end
			return out
		end
		storesOk = false
	end
	-- fallback: rank the players in this server
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data then
			table.insert(out, { userId = player.UserId, value = statFor(def, player, data) })
		end
	end
	table.sort(out, function(a, b)
		return a.value > b.value
	end)
	while #out > 10 do
		table.remove(out)
	end
	return out
end

local function render(def: BoardDef, entries: { Entry })
	local boards = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Leaderboards")
	local board = boards and boards:FindFirstChild(def.board)
	local screen = board and board:FindFirstChild("Screen")
	local gui = screen and screen:FindFirstChild("BoardGui")
	local list = gui and gui:FindFirstChild("List", true)
	if not list then
		return
	end
	for i = 1, 10 do
		local row = list:FindFirstChild(string.format("Row%02d", i))
		if row then
			local entry = entries[i]
			local avatar = row:FindFirstChild("Avatar") :: ImageLabel?
			local nameLabel = row:FindFirstChild("PlayerName") :: TextLabel?
			local valueLabel = row:FindFirstChild("Value") :: TextLabel?
			if entry then
				if avatar then
					avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", entry.userId)
					avatar.ImageTransparency = 0
				end
				if nameLabel then
					nameLabel.Text = nameOf(entry.userId)
				end
				if valueLabel then
					valueLabel.Text = def.format(entry.value)
				end
			else
				if avatar then
					avatar.Image = ""
					avatar.ImageTransparency = 1
				end
				if nameLabel then
					nameLabel.Text = "—"
				end
				if valueLabel then
					valueLabel.Text = ""
				end
			end
		end
	end
end

function LeaderboardService.refresh()
	for _, def in BOARDS do
		local ok, err = pcall(function()
			render(def, topEntries(def))
		end)
		if not ok then
			warn("[LeaderboardService] " .. def.board .. ": " .. tostring(err))
		end
	end
end

function LeaderboardService.recordWin(player: Player)
	weekly[player] = (weekly[player] or 0) + 1
end

function LeaderboardService.start()
	DataService.onLoaded(function(player)
		weekly[player] = 0
		local store = storeFor(BOARDS[2])
		if store then
			local ok, value = pcall(function(): any
				local v = store:GetAsync("p_" .. player.UserId)
				return v
			end)
			if ok and typeof(value) == "number" then
				weekly[player] = value
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pushPlayer(player)
		weekly[player] = nil
	end)
	task.spawn(function()
		task.wait(5)
		while true do
			for _, player in Players:GetPlayers() do
				pushPlayer(player)
			end
			LeaderboardService.refresh()
			task.wait(Config.LeaderboardRefreshSeconds)
		end
	end)
end

return LeaderboardService
