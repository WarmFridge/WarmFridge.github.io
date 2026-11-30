--!strict
-- Who may use the VIP and Pro tables, and the game passes behind them.
-- Sets player attributes IsVIP, IsPro and HasDoubleCash so the client can
-- open the gates locally; the server re-checks before anyone sits down.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local GateService = {}

local passCache: { [Player]: { [string]: boolean } } = {}

local function ownsPass(player: Player, passName: string): boolean
	local cache = passCache[player]
	if not cache then
		cache = {}
		passCache[player] = cache
	end
	local cached = cache[passName]
	if cached ~= nil then
		return cached
	end
	local id = (Config.GamePasses :: any)[passName] :: number
	local owned = false
	if id and id ~= 0 then
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		owned = ok and result == true
	end
	cache[passName] = owned
	return owned
end

function GateService.isVip(player: Player): boolean
	if ownsPass(player, "VIP") then
		return true
	end
	return RunService:IsStudio() and Config.StudioGrantsVip
end

function GateService.hasDoubleCash(player: Player): boolean
	return ownsPass(player, "DoubleCash")
end

function GateService.isPro(player: Player): boolean
	local data = DataService.get(player)
	if data and data.Wins >= Config.ProWinsRequired then
		return true
	end
	return RunService:IsStudio() and Config.StudioGrantsPro
end

-- Returns whether the player may sit at a table of this tier, and why not.
function GateService.canUseTier(player: Player, tier: string): (boolean, string?)
	if tier == "VIP" then
		if GateService.isVip(player) then
			return true, nil
		end
		return false, "VIP tables need the VIP pass!"
	elseif tier == "Pro" then
		if GateService.isPro(player) then
			return true, nil
		end
		local data = DataService.get(player)
		local wins = if data then data.Wins else 0
		return false, string.format("Pro tables unlock at %d wins (you have %s)", Config.ProWinsRequired, Format.number(wins))
	end
	return true, nil
end

-- Cash multiplier from passes (VIP 1.5x, 2x Cash; together 3x as in the doc).
function GateService.cashMultiplier(player: Player): number
	local m = 1
	if GateService.isVip(player) then
		m *= Config.VipCashMultiplier
	end
	if GateService.hasDoubleCash(player) then
		m *= Config.DoubleCashMultiplier
	end
	return m
end

local function refresh(player: Player)
	player:SetAttribute("IsVIP", GateService.isVip(player))
	player:SetAttribute("IsPro", GateService.isPro(player))
	player:SetAttribute("HasDoubleCash", GateService.hasDoubleCash(player))
end

function GateService.promptPass(player: Player, passName: string): boolean
	local id = (Config.GamePasses :: any)[passName] :: number
	if not id or id == 0 then
		return false
	end
	MarketplaceService:PromptGamePassPurchase(player, id)
	return true
end

function GateService.start()
	DataService.onLoaded(function(player)
		refresh(player)
	end)
	DataService.onChanged(function(player)
		player:SetAttribute("IsPro", GateService.isPro(player))
	end)
	DataService.addSyncFields(function(player, snapshot)
		snapshot.IsVIP = GateService.isVip(player)
		snapshot.IsPro = GateService.isPro(player)
		snapshot.HasDoubleCash = GateService.hasDoubleCash(player)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for name, id in Config.GamePasses :: any do
			if id == passId then
				local cache = passCache[player]
				if cache then
					cache[name] = true
				end
			end
		end
		refresh(player)
		DataService.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		passCache[player] = nil
	end)
end

return GateService
