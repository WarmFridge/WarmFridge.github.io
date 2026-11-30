--!strict
-- Daily rewards, the Mystery Gift that follows you around, and the
-- "Wait! Don't leave!" reward (doc 3.5, 3.7, 6.5).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RewardAction = Remotes:WaitForChild("RewardAction") :: RemoteEvent
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent

local DataService = require(script.Parent:WaitForChild("DataService"))

local RewardService = {}

local leaveClaimed: { [Player]: boolean } = {}
local HOUR = 3600

local function notify(player: Player, text: string, kind: string?)
	Notify:FireClient(player, text, kind or "info")
end

-- Returns whether the daily reward can be claimed now, the day it would be,
-- and seconds until it can be claimed.
function RewardService.dailyStatus(data: DataService.Data): (boolean, number, number)
	local now = os.time()
	local since = now - data.DailyLast
	local day = data.DailyDay
	if data.DailyLast > 0 and since > Config.DailyStreakBreakHours * HOUR then
		day = 1 -- missed a day: back to day 1 of the strip (not to nothing)
	end
	if data.DailyLast == 0 or since >= Config.DailyCooldownHours * HOUR then
		return true, day, 0
	end
	return false, day, Config.DailyCooldownHours * HOUR - since
end

local function claimDaily(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local ready, day = RewardService.dailyStatus(data)
	if not ready then
		notify(player, "Come back later for your next reward!", "error")
		return
	end
	local cash = Config.DailyRewards[day] or Config.DailyRewards[1]
	DataService.update(player, function(d)
		d.Cash += cash
		d.DailyLast = os.time()
		d.DailyDay = if day >= #Config.DailyRewards then 1 else day + 1
	end)
	notify(player, string.format("Day %d claimed: %s!", day, Format.cash(cash)), "success")
end

local function rollGift(): number
	local total = 0
	for _, r in Config.GiftRewards do
		total += r.Weight
	end
	local roll = math.random() * total
	for _, r in Config.GiftRewards do
		roll -= r.Weight
		if roll <= 0 then
			return r.Cash
		end
	end
	return Config.GiftRewards[1].Cash
end

local function claimGift(player: Player)
	local readyAt = player:GetAttribute("GiftReadyAt")
	if typeof(readyAt) ~= "number" or os.time() < readyAt then
		notify(player, "Your Mystery Gift isn't ready yet!", "error")
		return
	end
	local cash = rollGift()
	DataService.addCash(player, cash)
	player:SetAttribute("GiftReadyAt", os.time() + Config.GiftRepeatMinutes * 60)
	notify(player, "Mystery Gift: " .. Format.cash(cash) .. "!", "success")
end

local function claimLeave(player: Player)
	if leaveClaimed[player] then
		return
	end
	leaveClaimed[player] = true
	DataService.addCash(player, Config.LeaveRewardCash)
	notify(player, "Free reward: " .. Format.cash(Config.LeaveRewardCash) .. "!", "success")
end

function RewardService.start()
	DataService.addSyncFields(function(player, snapshot)
		local data = DataService.get(player)
		if data then
			local ready, day, wait = RewardService.dailyStatus(data)
			snapshot.DailyReady = ready
			snapshot.DailyDayNow = day
			snapshot.DailyWait = wait
		end
		snapshot.GiftReadyAt = player:GetAttribute("GiftReadyAt")
		snapshot.LeaveClaimed = leaveClaimed[player] == true
	end)
	Players.PlayerAdded:Connect(function(player)
		player:SetAttribute("GiftReadyAt", os.time() + Config.GiftFirstMinutes * 60)
	end)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("GiftReadyAt", os.time() + Config.GiftFirstMinutes * 60)
	end
	Players.PlayerRemoving:Connect(function(player)
		leaveClaimed[player] = nil
	end)
	RewardAction.OnServerEvent:Connect(function(player, action)
		if action == "ClaimDaily" then
			claimDaily(player)
		elseif action == "ClaimGift" then
			claimGift(player)
		elseif action == "ClaimLeave" then
			claimLeave(player)
		end
	end)
end

return RewardService
