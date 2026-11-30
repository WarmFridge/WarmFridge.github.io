--!strict
-- The Lucky Wheel (a free spin every 30 minutes, extra spins from prizes or
-- the shop) and the Like Goal board that gives everyone a spin.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpinWheel = Remotes:WaitForChild("SpinWheel") :: RemoteFunction
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent

local DataService = require(script.Parent:WaitForChild("DataService"))

local WheelService = {}

local spinning: { [Player]: boolean } = {}
local rng = Random.new()

local function notify(player: Player, text: string, kind: string?)
	Notify:FireClient(player, text, kind or "info")
end

local function setReadyAttr(player: Player)
	local data = DataService.get(player)
	if data then
		player:SetAttribute("WheelReadyAt", data.WheelNext)
	end
end

local function pickPrize(): number
	local total = 0
	for _, p in Config.Wheel.Prizes do
		total += p.Weight
	end
	local roll = rng:NextNumber() * total
	for i, p in Config.Wheel.Prizes do
		roll -= p.Weight
		if roll <= 0 then
			return i
		end
	end
	return 1
end

-- Works out exactly what the prize gives this player (an item they already
-- own turns into cash).
local function resolve(player: Player, index: number): (string, () -> ())
	local prize = Config.Wheel.Prizes[index]
	local data = DataService.get(player)
	if prize.Kind == "Spin" then
		return "a free Lucky Spin", function()
			DataService.update(player, function(d)
				d.Spins += prize.Amount
			end)
		end
	elseif (prize.Kind == "Chairs" or prize.Kind == "Balloons") and data and prize.Pool then
		local owned = if prize.Kind == "Chairs" then data.OwnedChairs else data.OwnedBalloons
		local options = {}
		for _, id in prize.Pool do
			if not owned[id] then
				table.insert(options, id)
			end
		end
		if #options > 0 then
			local id = options[rng:NextInteger(1, #options)]
			local item = Cosmetics.get(prize.Kind, id)
			return (if item then item.Name else id), function()
				DataService.update(player, function(d)
					if prize.Kind == "Chairs" then
						d.OwnedChairs[id] = true
					else
						d.OwnedBalloons[id] = true
					end
				end)
			end
		end
	end
	return Format.cash(prize.Amount), function()
		DataService.addCash(player, prize.Amount)
	end
end

local function spin(player: Player, mode: any): { [string]: any }
	local data = DataService.get(player)
	if not data or spinning[player] then
		return { ok = false, reason = "busy" }
	end
	local now = os.time()
	if data.Spins > 0 then
		DataService.update(player, function(d)
			d.Spins -= 1
		end)
	elseif now >= data.WheelNext then
		DataService.update(player, function(d)
			d.WheelNext = now + Config.Wheel.FreeEveryMinutes * 60
		end)
	elseif mode == "Cash" then
		if not DataService.trySpend(player, Config.Wheel.CashSpinPrice) then
			return { ok = false, reason = "Not enough cash for a spin!" }
		end
	else
		return { ok = false, reason = "Your free spin isn't ready yet!" }
	end
	setReadyAttr(player)
	spinning[player] = true
	local index = pickPrize()
	local text, give = resolve(player, index)
	task.delay(Config.Wheel.SpinSeconds, function()
		spinning[player] = nil
		if player.Parent then
			give()
			notify(player, "Lucky Wheel: you won " .. text .. "!", "success")
		end
	end)
	return { ok = true, index = index, text = text }
end

------------------------------------------------------------------------
-- Like goal
------------------------------------------------------------------------
local likes = Config.LikeGoal.ManualLikes

local function fetchLikes()
	if not Config.LikeGoal.UseProxy then
		return
	end
	local ok, result = pcall(function()
		local body = HttpService:GetAsync("https://games.roproxy.com/v1/games/votes?universeIds=" .. game.GameId)
		local decoded = HttpService:JSONDecode(body)
		return decoded.data[1].upVotes
	end)
	if ok and typeof(result) == "number" then
		likes = result
	end
end

local function renderLikeBoard()
	local map = Workspace:FindFirstChild("Map")
	local board = map and map:FindFirstChild("LikeGoal")
	local gui = board and board:FindFirstChild("BoardGui", true)
	if not gui then
		return
	end
	local goal = Config.LikeGoal.Goal
	local function set(name: string, text: string)
		local l = gui:FindFirstChild(name, true) :: TextLabel?
		if l then
			l.Text = text
		end
	end
	set("Goal", "LIKE GOAL: " .. Format.number(goal))
	if likes >= goal then
		set("More", "GOAL REACHED! 🎉")
	else
		set("More", Format.number(goal - likes) .. " MORE LIKES!")
	end
	set("Count", Format.number(likes) .. " / " .. Format.number(goal) .. " LIKES")
	local fill = gui:FindFirstChild("BarFill", true) :: Frame?
	if fill then
		fill.Size = UDim2.fromScale(math.clamp(likes / goal, 0.02, 1), 1)
	end
end

local function grantGoalSpin(player: Player)
	local data = DataService.get(player)
	if data and likes >= Config.LikeGoal.Goal and data.LikeGoalClaimed < Config.LikeGoal.Goal then
		DataService.update(player, function(d)
			d.LikeGoalClaimed = Config.LikeGoal.Goal
			d.Spins += 1
		end)
		notify(player, "Like goal reached! Free Lucky Spin for everyone!", "success")
	end
end

function WheelService.start()
	SpinWheel.OnServerInvoke = spin
	DataService.onLoaded(function(player)
		setReadyAttr(player)
		grantGoalSpin(player)
	end)
	DataService.addSyncFields(function(player, snapshot)
		local data = DataService.get(player)
		if data then
			snapshot.Spins = data.Spins
			snapshot.WheelNext = data.WheelNext
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		spinning[player] = nil
	end)
	task.spawn(function()
		while true do
			fetchLikes()
			renderLikeBoard()
			for _, player in Players:GetPlayers() do
				grantGoalSpin(player)
			end
			task.wait(60)
		end
	end)
end

return WheelService
