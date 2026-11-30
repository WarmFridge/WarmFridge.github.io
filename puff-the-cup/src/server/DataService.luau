--!strict
-- Loads and saves player data (doc 8.2). Every currency change goes through
-- here on the server; the client only ever receives snapshots.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

export type Data = {
	Cash: number,
	Wins: number,
	Losses: number,
	Matches: number,
	Cups: number,
	Streak: number,
	BestStreak: number,
	-- player-vs-player only: these feed the leaderboards (bot wins never do)
	PvpWins: number,
	PvpStreak: number,
	BestPvpStreak: number,
	OwnedChairs: { [string]: boolean },
	OwnedBalloons: { [string]: boolean },
	Chair: string,
	Balloon: string,
	DailyDay: number,
	DailyLast: number,
	StarterPack: boolean,
	Spins: number,
	WheelNext: number,
	LikeGoalClaimed: number,
	Version: number,
}

local function defaultData(): Data
	return {
		Cash = 0,
		Wins = 0,
		Losses = 0,
		Matches = 0,
		Cups = 0,
		Streak = 0,
		BestStreak = 0,
		PvpWins = 0,
		PvpStreak = 0,
		BestPvpStreak = 0,
		OwnedChairs = { ComfyChair = true, WoodenStool = true },
		OwnedBalloons = { ClassicBlue = true },
		Chair = "ComfyChair",
		Balloon = "ClassicBlue",
		DailyDay = 1,
		DailyLast = 0,
		StarterPack = false,
		Spins = 0,
		WheelNext = 0,
		LikeGoalClaimed = 0,
		Version = 1,
	}
end

local DataService = {}

local profiles: { [Player]: Data } = {}
local loadedCallbacks: { (Player, Data) -> () } = {}
local changedCallbacks: { (Player, Data) -> () } = {}
local extraSync: { (Player, { [string]: any }) -> () } = {}
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end)
local savingDisabled = not storeOk
local warned = false

local function warnOnce(msg: string)
	if not warned then
		warned = true
		warn("[DataService] " .. msg .. (if RunService:IsStudio() then " (turn on Studio access to API services to save in Studio)" else ""))
	end
end

local function reconcile(data: any): Data
	local fresh = defaultData()
	if type(data) ~= "table" then
		return fresh
	end
	for k, v in fresh :: any do
		if data[k] == nil then
			data[k] = v
		end
	end
	for id in fresh.OwnedChairs do
		data.OwnedChairs[id] = true
	end
	for id in fresh.OwnedBalloons do
		data.OwnedBalloons[id] = true
	end
	return data :: Data
end

local function key(player: Player): string
	return "p_" .. player.UserId
end

local function load(player: Player): Data
	if savingDisabled then
		return defaultData()
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return (store :: DataStore):GetAsync(key(player))
		end)
		if ok then
			return reconcile(result)
		end
		if attempt == 3 then
			savingDisabled = true
			warnOnce("Could not load data: " .. tostring(result))
		end
		task.wait(attempt)
	end
	return defaultData()
end

local function save(player: Player)
	local data = profiles[player]
	if not data or savingDisabled then
		return
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key(player), function()
				return data
			end)
		end)
		if ok then
			return
		end
		if attempt == 3 then
			warnOnce("Could not save data: " .. tostring(err))
		end
		task.wait(attempt)
	end
end

local function setLeaderstats(player: Player, data: Data)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local cash = stats:FindFirstChild("Cash") :: IntValue?
		local wins = stats:FindFirstChild("Wins") :: IntValue?
		if cash then
			cash.Value = data.Cash
		end
		if wins then
			wins.Value = data.Wins
		end
	end
	player:SetAttribute("Wins", data.Wins)
	player:SetAttribute("Cash", data.Cash)
end

function DataService.get(player: Player): Data?
	return profiles[player]
end

function DataService.onLoaded(callback: (Player, Data) -> ())
	table.insert(loadedCallbacks, callback)
	for player, data in profiles do
		task.spawn(callback, player, data)
	end
end

function DataService.onChanged(callback: (Player, Data) -> ())
	table.insert(changedCallbacks, callback)
end

-- Other services add their own fields to every snapshot sent to the client.
function DataService.addSyncFields(callback: (Player, { [string]: any }) -> ())
	table.insert(extraSync, callback)
end

function DataService.sync(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	local snapshot: { [string]: any } = {
		Cash = data.Cash,
		Wins = data.Wins,
		Streak = data.Streak,
		BestStreak = data.BestStreak,
		Matches = data.Matches,
		OwnedChairs = data.OwnedChairs,
		OwnedBalloons = data.OwnedBalloons,
		Chair = data.Chair,
		Balloon = data.Balloon,
		DailyDay = data.DailyDay,
		DailyLast = data.DailyLast,
		StarterPack = data.StarterPack,
		ServerTime = os.time(),
	}
	for _, cb in extraSync do
		cb(player, snapshot)
	end
	(Remotes:WaitForChild("DataSync") :: RemoteEvent):FireClient(player, snapshot)
end

local function changed(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	setLeaderstats(player, data)
	for _, cb in changedCallbacks do
		task.spawn(cb, player, data)
	end
	DataService.sync(player)
end

function DataService.update(player: Player, fn: (Data) -> ())
	local data = profiles[player]
	if not data then
		return
	end
	fn(data)
	changed(player)
end

function DataService.addCash(player: Player, amount: number)
	DataService.update(player, function(d)
		d.Cash = math.max(0, math.floor(d.Cash + amount))
	end)
end

function DataService.trySpend(player: Player, amount: number): boolean
	local data = profiles[player]
	if not data or data.Cash < amount then
		return false
	end
	DataService.update(player, function(d)
		d.Cash -= amount
	end)
	return true
end

-- Records the end of a match for a real player (rules in Shared.Stats).
function DataService.recordMatch(player: Player, won: boolean, countsAsWin: boolean, cups: number, vsBot: boolean)
	DataService.update(player, function(d)
		Stats.recordResult(d, won, countsAsWin, cups, vsBot)
	end)
end

function DataService.start()
	local function onAdded(player: Player)
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local cash = Instance.new("IntValue")
		cash.Name = "Cash"
		cash.Parent = stats
		local wins = Instance.new("IntValue")
		wins.Name = "Wins"
		wins.Parent = stats
		stats.Parent = player

		local data = load(player)
		if not player.Parent then
			return
		end
		if data.Matches == 0 then
			data.Cash = math.max(data.Cash, Config.StartingCash)
		end
		profiles[player] = data
		setLeaderstats(player, data)
		for _, cb in loadedCallbacks do
			task.spawn(cb, player, data)
		end
		DataService.sync(player)
	end

	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
	end)
	game:BindToClose(function()
		for player in profiles do
			task.spawn(save, player)
		end
		task.wait(if RunService:IsStudio() then 1 else 3)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.AutoSaveSeconds)
			for player in profiles do
				task.spawn(save, player)
			end
		end
	end)
end

return DataService
