--!strict
-- Server entry point (doc 8.1): starts every service in order.

local Workspace = game:GetService("Workspace")

local Server = script.Parent
local DataService = require(Server:WaitForChild("DataService"))
local GateService = require(Server:WaitForChild("GateService"))
local TableService = require(Server:WaitForChild("TableService"))
local ShopService = require(Server:WaitForChild("ShopService"))
local RewardService = require(Server:WaitForChild("RewardService"))
local LeaderboardService = require(Server:WaitForChild("LeaderboardService"))
local WheelService = require(Server:WaitForChild("WheelService"))

DataService.start()
GateService.start()
RewardService.start()
ShopService.start()
TableService.start()
LeaderboardService.start()
WheelService.start()

-- leaderboards only count wins against real players, never bots
TableService.onMatchEnd(function(player, won, _countsAsWin, vsBot)
	if won and not vsBot then
		LeaderboardService.recordWin(player)
	end
end)

-- Square studs, if the texture id is set in Config
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local StudSkin = require(Shared:WaitForChild("StudSkin"))
if Config.SquareStudTexture ~= "" then
	local map = Workspace:FindFirstChild("Map")
	if map then
		StudSkin(map, Config.SquareStudTexture)
	end
end

-- Cosmetic: Roblox's soft volumetric clouds (they live on Terrain).
local terrain = Workspace:FindFirstChildOfClass("Terrain")
if terrain and not terrain:FindFirstChildOfClass("Clouds") then
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.5
	clouds.Density = 0.5
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = terrain
end
