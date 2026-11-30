--!strict
--[[
	Runs every match table: seating, the waiting room, bots, the match and
	the results. The server owns all game state (doc 2.9). Clients only send
	PUFF (with a timestamp), BLOW down/up and their aim, and draw what the
	table attributes say.

	Table states: Idle -> Waiting (one player) -> [FindingBot] -> Countdown
	-> RoundIntro -> Playing -> RoundOver -> ... -> Results -> Idle/Waiting.
	A bot is only offered while a player sits alone (doc 2.8).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MatchLogic = require(Shared:WaitForChild("MatchLogic"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Format = require(Shared:WaitForChild("Format"))
local StudSkin = require(Shared:WaitForChild("StudSkin"))
local Models = require(Shared:WaitForChild("Models"))({
	Instance = Instance,
	CFrame = CFrame,
	Vector3 = Vector3,
	Color3 = Color3,
	Enum = Enum,
	UDim2 = UDim2,
	Font = Font,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	ColorSequence = ColorSequence,
})

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MatchEvent = Remotes:WaitForChild("MatchEvent") :: RemoteEvent
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent
local MatchInput = Remotes:WaitForChild("MatchInput") :: RemoteEvent
local TableAction = Remotes:WaitForChild("TableAction") :: RemoteEvent

local DataService = require(script.Parent:WaitForChild("DataService"))
local GateService = require(script.Parent:WaitForChild("GateService"))

type Side = MatchLogic.Side
type BotOccupant = {
	kind: "bot",
	name: string,
	model: Model?,
	humanoid: Humanoid?,
	brain: MatchLogic.BotBrain,
	difficulty: string,
	balloon: string,
}
type PlayerOccupant = { kind: "player", player: Player }
type Occupant = PlayerOccupant | BotOccupant

type TableRec = {
	model: Model,
	id: string,
	tier: string,
	prize: number,
	seatA: Seat,
	seatB: Seat,
	promptA: ProximityPrompt?,
	promptB: ProximityPrompt?,
	occA: Occupant?,
	occB: Occupant?,
	state: string,
	stateEnds: number,
	match: MatchLogic.MatchState?,
	acc: number,
	publishAcc: number,
	roundStartServer: number,
	difficulty: string?,
	rematchA: boolean,
	rematchB: boolean,
	winner: Side?,
	rng: Random,
	rngFn: () -> number,
	generation: number,
}

local TICK = 1 / 30
local PUBLISH_INTERVAL = 1 / 20
local SIDES: { Side } = { "A", "B" }

local TableService = {}

local tables: { [string]: TableRec } = {}
local seated: { [Player]: { rec: TableRec, side: Side } } = {}
local matchEndCallbacks: { (Player, boolean, boolean, boolean) -> () } = {}
local inputBudget: { [Player]: number } = {}
local botFolder: Folder

local difficultyById: { [string]: any } = {}
for _, d in Config.BotDifficulties do
	difficultyById[d.Id] = d
end

------------------------------------------------------------------------
-- small helpers
------------------------------------------------------------------------
local function occOf(rec: TableRec, side: Side): Occupant?
	return if side == "A" then rec.occA else rec.occB
end

local function setOcc(rec: TableRec, side: Side, occ: Occupant?)
	if side == "A" then
		rec.occA = occ
	else
		rec.occB = occ
	end
end

local function seatOf(rec: TableRec, side: Side): Seat
	return if side == "A" then rec.seatA else rec.seatB
end

local function promptOf(rec: TableRec, side: Side): ProximityPrompt?
	return if side == "A" then rec.promptA else rec.promptB
end

local function setAttr(inst: Instance, name: string, value: any)
	if inst:GetAttribute(name) ~= value then
		inst:SetAttribute(name, value)
	end
end

local function round2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

local function notify(player: Player, text: string, kind: string?)
	Notify:FireClient(player, text, kind or "info")
end

local function playerOf(occ: Occupant?): Player?
	if occ and occ.kind == "player" then
		return occ.player
	end
	return nil
end

local function send(rec: TableRec, side: Side, event: string, payload: { [string]: any }?)
	local p = playerOf(occOf(rec, side))
	if p then
		MatchEvent:FireClient(p, event, payload or {})
	end
end

local function humans(rec: TableRec): number
	return (if playerOf(rec.occA) then 1 else 0) + (if playerOf(rec.occB) then 1 else 0)
end

local function effectivePrize(rec: TableRec): number
	local prize = rec.prize
	local d = rec.difficulty and difficultyById[rec.difficulty]
	if d then
		prize = math.floor(prize * d.PrizeMultiplier)
	end
	return prize
end

------------------------------------------------------------------------
-- attributes the clients read
------------------------------------------------------------------------
local function publishSeats(rec: TableRec)
	for _, side in SIDES do
		local occ = occOf(rec, side)
		local name, user, isBot, skin = "", 0, false, Cosmetics.DefaultBalloon
		if occ then
			if occ.kind == "player" then
				name = occ.player.DisplayName
				user = occ.player.UserId
				local d = DataService.get(occ.player)
				if d then
					skin = d.Balloon
				end
			else
				name = "(Bot) " .. occ.name
				isBot = true
				skin = occ.balloon
			end
		end
		setAttr(rec.model, "Name" .. side, name)
		setAttr(rec.model, "User" .. side, user)
		setAttr(rec.model, "Bot" .. side, isBot)
		setAttr(rec.model, "Skin" .. side, skin)
	end
	setAttr(rec.model, "Count", (if rec.occA then 1 else 0) + (if rec.occB then 1 else 0))
	setAttr(rec.model, "Difficulty", rec.difficulty or "")
	setAttr(rec.model, "ShownPrize", effectivePrize(rec))
end

local function publishMatch(rec: TableRec)
	local m = rec.match
	if not m then
		return
	end
	local model = rec.model
	setAttr(model, "CupP", round2(m.p))
	setAttr(model, "Round", m.round)
	setAttr(model, "ScoreA", m.scoreA)
	setAttr(model, "ScoreB", m.scoreB)
	setAttr(model, "Overtime", MatchLogic.isOvertime(m.t))
	setAttr(model, "Tilt", round2(MatchLogic.tiltStrength(m.t) / MatchLogic.Params.TiltMax))
	setAttr(model, "RoundStart", rec.roundStartServer)
	for _, side in SIDES do
		local ps = MatchLogic.playerOf(m, side)
		setAttr(model, "Fill" .. side, round2(ps.fill))
		setAttr(model, "Lungs" .. side, round2(ps.lungs))
		setAttr(model, "Blow" .. side, ps.blowing)
		setAttr(model, "Out" .. side, MatchLogic.isPassedOut(ps, m.t))
		setAttr(model, "AimErr" .. side, if ps.blowing then round2(MatchLogic.aimError(ps, m.t)) else 0)
		setAttr(model, "Spot" .. side, round2(ps.spot))
		setAttr(model, "SweepStart" .. side, ps.sweepStart)
		setAttr(model, "SweepSpeed" .. side, ps.sweepSpeed)
		setAttr(model, "WobbleSeed" .. side, ps.wobbleSeed)
		setAttr(model, "BlowStart" .. side, ps.blowStart)
		setAttr(model, "Puffs" .. side, ps.puffs)
	end
end

local function setState(rec: TableRec, state: string, duration: number?)
	rec.state = state
	rec.stateEnds = if duration then os.clock() + duration else math.huge
	setAttr(rec.model, "State", state)
	setAttr(rec.model, "StateEndsAt", if duration then Workspace:GetServerTimeNow() + duration else 0)
	local open = state == "Idle" or state == "Waiting"
	for _, side in SIDES do
		local prompt = promptOf(rec, side)
		if prompt then
			prompt.Enabled = open and occOf(rec, side) == nil
		end
	end
end

------------------------------------------------------------------------
-- seats and chair skins
------------------------------------------------------------------------
local function setSeatSkin(seat: Seat, chairId: string)
	local old = seat:FindFirstChild("Skin")
	if old then
		old:Destroy()
	end
	local floor = seat.CFrame * CFrame.new(0, seat.Size.Y / 2 - Models.Chair.SeatHeight, 0)
	local skin = Models.Chair.build(if Models.Chair.has(chairId) then chairId else Cosmetics.DefaultChair, floor, nil)
	skin.Name = "Skin"
	StudSkin(skin, Config.SquareStudTexture)
	skin.Parent = seat
end

local function unseatHumanoid(seat: Seat)
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
end

local function stepAwayFrom(seat: Seat, character: Model?)
	if character and character.Parent then
		task.defer(function()
			local hum = character:FindFirstChildOfClass("Humanoid")
			if hum and hum.SeatPart == nil then
				character:PivotTo(seat.CFrame * CFrame.new(0, 2.5, 3.5))
			end
		end)
	end
end

------------------------------------------------------------------------
-- bots
------------------------------------------------------------------------
local SKIN_TONES = {
	Color3.fromRGB(255, 204, 153),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(124, 92, 70),
	Color3.fromRGB(245, 205, 48),
}
local SHIRTS = {
	Color3.fromRGB(13, 105, 172),
	Color3.fromRGB(196, 40, 28),
	Color3.fromRGB(39, 70, 45),
	Color3.fromRGB(27, 42, 53),
	Color3.fromRGB(107, 50, 124),
}
local BOT_BALLOONS = { "ClassicBlue", "PartyRed", "PolkaDot", "StripeCandy", "Smiley", "Galaxy" }

local function removeBot(occ: Occupant?)
	if occ and occ.kind == "bot" and occ.model then
		occ.model:Destroy()
		occ.model = nil
	end
end

local function spawnBotModel(rec: TableRec, side: Side, occ: BotOccupant)
	local seat = seatOf(rec, side)
	local ok, model = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		local skin = SKIN_TONES[rec.rng:NextInteger(1, #SKIN_TONES)]
		local shirt = SHIRTS[rec.rng:NextInteger(1, #SHIRTS)]
		desc.HeadColor = skin
		desc.LeftArmColor = skin
		desc.RightArmColor = skin
		desc.TorsoColor = shirt
		desc.LeftLegColor = Color3.fromRGB(40, 40, 48)
		desc.RightLegColor = Color3.fromRGB(40, 40, 48)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[TableService] Could not create a bot avatar: " .. tostring(model))
		return
	end
	model.Name = "(Bot) " .. occ.name
	model:SetAttribute("IsBot", true)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = "(Bot) " .. occ.name
		hum.NameDisplayDistance = 60
	end
	model:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
	model.Parent = botFolder
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	occ.model = model
	occ.humanoid = hum
	if hum then
		seat:Sit(hum)
	end
end

------------------------------------------------------------------------
-- match flow
------------------------------------------------------------------------
local function startMatch(rec: TableRec)
	rec.generation += 1
	rec.match = MatchLogic.new(rec.rngFn)
	rec.winner = nil
	rec.rematchA, rec.rematchB = false, false
	setAttr(rec.model, "Fall", 0)
	setAttr(rec.model, "Winner", "")
	setAttr(rec.model, "WinStreak", 0)
	publishSeats(rec)
	publishMatch(rec)
	setState(rec, "Countdown", Config.CountdownSeconds)
	for _, side in SIDES do
		local opp = occOf(rec, MatchLogic.other(side))
		send(rec, side, "Countdown", {
			seconds = Config.CountdownSeconds,
			prize = effectivePrize(rec),
			tier = rec.tier,
			vsBot = opp ~= nil and opp.kind == "bot",
			difficulty = rec.difficulty,
		})
	end
end

local function beginRoundIntro(rec: TableRec)
	local m = rec.match
	if not m then
		return
	end
	setAttr(rec.model, "Fall", 0)
	publishMatch(rec)
	setState(rec, "RoundIntro", Config.RoundIntroSeconds)
	for _, side in SIDES do
		send(rec, side, "Round", { round = m.round })
	end
end

local function finishMatch(rec: TableRec, winnerSide: Side, reason: string)
	local m = rec.match
	local loserSide = MatchLogic.other(winnerSide)
	local winOcc, loseOcc = occOf(rec, winnerSide), occOf(rec, loserSide)
	local vsBot = (winOcc ~= nil and winOcc.kind == "bot") or (loseOcc ~= nil and loseOcc.kind == "bot")
	local diff = rec.difficulty and difficultyById[rec.difficulty]
	local countsAsWin = true
	if vsBot and diff then
		countsAsWin = diff.CountsAsWin
	end
	local prize = effectivePrize(rec)
	local streakShown = 0
	for _, side in SIDES do
		local player = playerOf(occOf(rec, side))
		if player then
			local won = side == winnerSide
			local cash = if won then math.floor(prize * GateService.cashMultiplier(player)) else 0
			if cash > 0 then
				DataService.addCash(player, cash)
			end
			local cups = if m then (if side == "A" then m.scoreA else m.scoreB) else 0
			DataService.recordMatch(player, won, countsAsWin, cups, vsBot)
			local data = DataService.get(player)
			if won and data then
				streakShown = data.Streak
			end
			for _, cb in matchEndCallbacks do
				task.spawn(cb, player, won, countsAsWin, vsBot)
			end
			MatchEvent:FireClient(player, "MatchEnd", {
				won = won,
				cash = cash,
				reason = reason,
				scoreA = if m then m.scoreA else 0,
				scoreB = if m then m.scoreB else 0,
				vsBot = vsBot,
				countsAsWin = countsAsWin,
				streak = if data then data.Streak else 0,
				wins = if data then data.Wins else 0,
				rematchSeconds = Config.RematchWindowSeconds,
			})
		end
	end
	setAttr(rec.model, "Winner", winnerSide)
	setAttr(rec.model, "WinStreak", streakShown)
	rec.rematchA, rec.rematchB = false, false
	setState(rec, "Results", Config.RematchWindowSeconds)
end

local function onScore(rec: TableRec, scorer: Side)
	local m = rec.match
	if not m then
		return
	end
	publishMatch(rec)
	setAttr(rec.model, "Fall", if scorer == "A" then 1 else -1)
	rec.winner = MatchLogic.addCup(m, scorer, Config.CupsToWin)
	setAttr(rec.model, "ScoreA", m.scoreA)
	setAttr(rec.model, "ScoreB", m.scoreB)
	setState(rec, "RoundOver", Config.RoundOverSeconds)
	for _, side in SIDES do
		send(rec, side, "Score", { scorer = scorer, youScored = scorer == side, scoreA = m.scoreA, scoreB = m.scoreB })
	end
end

local function toWaitingOrIdle(rec: TableRec)
	rec.match = nil
	rec.difficulty = nil
	for _, side in SIDES do
		local occ = occOf(rec, side)
		if occ and occ.kind == "bot" then
			removeBot(occ)
			setOcc(rec, side, nil)
		end
	end
	setAttr(rec.model, "Winner", "")
	setAttr(rec.model, "Fall", 0)
	setAttr(rec.model, "CupP", 0)
	publishSeats(rec)
	local count = humans(rec)
	if count == 0 then
		setState(rec, "Idle")
	elseif count == 1 then
		setState(rec, "Waiting")
		for _, side in SIDES do
			send(rec, side, "Waiting", { tier = rec.tier, prize = rec.prize })
		end
	else
		startMatch(rec)
	end
end

------------------------------------------------------------------------
-- joining and leaving
------------------------------------------------------------------------
function TableService.leave(player: Player, reason: string)
	local entry = seated[player]
	if not entry then
		return
	end
	seated[player] = nil
	local rec, side = entry.rec, entry.side
	local seat = seatOf(rec, side)
	setOcc(rec, side, nil)
	player:SetAttribute("TableId", nil)
	player:SetAttribute("Side", nil)
	unseatHumanoid(seat)
	stepAwayFrom(seat, player.Character)
	setSeatSkin(seat, Cosmetics.DefaultChair)
	if player.Parent then
		MatchEvent:FireClient(player, "Left", { reason = reason })
	end

	local otherSide = MatchLogic.other(side)
	local other = occOf(rec, otherSide)
	local state = rec.state
	if state == "Countdown" or state == "RoundIntro" or state == "Playing" or state == "RoundOver" then
		if other and other.kind == "player" and rec.match then
			finishMatch(rec, otherSide, "forfeit")
			publishSeats(rec)
			return
		end
	end
	if state == "Results" and other and other.kind == "player" then
		send(rec, otherSide, "OpponentLeft", {})
	end
	toWaitingOrIdle(rec)
end

function TableService.tryJoin(player: Player, rec: TableRec, side: Side)
	if seated[player] then
		notify(player, "You're already at a table!", "error")
		return
	end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not hum or hum.Health <= 0 then
		return
	end
	if occOf(rec, side) ~= nil or not (rec.state == "Idle" or rec.state == "Waiting") then
		notify(player, "That seat is taken!", "error")
		return
	end
	local allowed, why = GateService.canUseTier(player, rec.tier)
	if not allowed then
		notify(player, why or "You can't sit here yet", "error")
		if rec.tier == "VIP" then
			GateService.promptPass(player, "VIP")
		end
		return
	end
	setOcc(rec, side, { kind = "player", player = player })
	seated[player] = { rec = rec, side = side }
	player:SetAttribute("TableId", rec.id)
	player:SetAttribute("Side", side)
	local data = DataService.get(player)
	local seat = seatOf(rec, side)
	setSeatSkin(seat, if data then data.Chair else Cosmetics.DefaultChair)
	seat:Sit(hum)
	publishSeats(rec)

	-- make sure the sit actually happened
	task.delay(1.5, function()
		local entry = seated[player]
		if entry and entry.rec == rec and seat.Occupant ~= hum then
			TableService.leave(player, "notSeated")
		end
	end)

	local other = occOf(rec, MatchLogic.other(side))
	if other and other.kind == "player" then
		startMatch(rec)
	else
		setState(rec, "Waiting")
		MatchEvent:FireClient(player, "Waiting", { tier = rec.tier, prize = rec.prize })
	end
end

local function playBot(player: Player, difficulty: any)
	local entry = seated[player]
	if not entry or typeof(difficulty) ~= "string" or not difficultyById[difficulty] then
		return
	end
	local rec, side = entry.rec, entry.side
	local otherSide = MatchLogic.other(side)
	-- bots are only for someone sitting alone
	if rec.state ~= "Waiting" or occOf(rec, otherSide) ~= nil then
		return
	end
	rec.difficulty = difficulty
	local name = Config.BotNames[rec.rng:NextInteger(1, #Config.BotNames)]
	local occ: BotOccupant = {
		kind = "bot",
		name = name,
		model = nil,
		humanoid = nil,
		brain = MatchLogic.newBot(difficulty, rec.rngFn),
		difficulty = difficulty,
		balloon = BOT_BALLOONS[rec.rng:NextInteger(1, #BOT_BALLOONS)],
	}
	setOcc(rec, otherSide, occ)
	setState(rec, "FindingBot")
	publishSeats(rec)
	MatchEvent:FireClient(player, "FindingBot", { difficulty = difficulty })
	local generation = rec.generation
	task.spawn(function()
		spawnBotModel(rec, otherSide, occ)
		task.wait(Config.FindingBotSeconds)
		-- the player may have left while we were finding a bot
		if rec.generation == generation and (rec.state :: string) == "FindingBot" and occOf(rec, otherSide) == occ and seated[player] then
			startMatch(rec)
		elseif occOf(rec, otherSide) ~= occ then
			removeBot(occ)
		end
	end)
end

local function rematch(player: Player)
	local entry = seated[player]
	if not entry or entry.rec.state ~= "Results" then
		return
	end
	local rec, side = entry.rec, entry.side
	if side == "A" then
		rec.rematchA = true
	else
		rec.rematchB = true
	end
	local otherSide = MatchLogic.other(side)
	local other = occOf(rec, otherSide)
	if other and other.kind == "bot" then
		startMatch(rec)
	elseif rec.rematchA and rec.rematchB then
		startMatch(rec)
	else
		send(rec, otherSide, "RematchRequested", {})
	end
end

local function quickPlay(player: Player)
	if seated[player] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local best: TableRec? = nil
	local bestSide: Side = "A"
	local bestScore = math.huge
	for _, rec in tables do
		if (rec.state == "Waiting" or rec.state == "Idle") and GateService.canUseTier(player, rec.tier) then
			local free: Side? = if rec.occA == nil then "A" elseif rec.occB == nil then "B" else nil
			if free then
				local score = (rec.model:GetPivot().Position - root.Position).Magnitude
				if rec.state == "Waiting" then
					score -= 100000 -- always prefer someone who is already waiting
				elseif rec.tier ~= "Normal" then
					score += 1000 -- an empty VIP or Pro table only if nothing else
				end
				if score < bestScore then
					best, bestSide, bestScore = rec, free, score
				end
			end
		end
	end
	if not best then
		notify(player, "Every table is busy right now!", "error")
		return
	end
	local target = best
	MatchEvent:FireClient(player, "QuickPlayFade", {})
	task.delay(0.35, function()
		if seated[player] or occOf(target, bestSide) ~= nil or not player.Character then
			return
		end
		local anchor = target.model:FindFirstChild("QuickPlayAnchor") :: BasePart?
		if anchor then
			player.Character:PivotTo(anchor.CFrame)
		end
		task.wait(0.15)
		TableService.tryJoin(player, target, bestSide)
	end)
end

------------------------------------------------------------------------
-- per-frame update
------------------------------------------------------------------------
local function updateTable(rec: TableRec, dt: number)
	local now = os.clock()
	local state = rec.state
	if state == "Countdown" then
		if now >= rec.stateEnds then
			beginRoundIntro(rec)
		end
	elseif state == "RoundIntro" then
		if now >= rec.stateEnds then
			rec.acc = 0
			rec.roundStartServer = Workspace:GetServerTimeNow()
			setState(rec, "Playing")
			publishMatch(rec)
		end
	elseif state == "Playing" then
		local m = rec.match
		if not m then
			return
		end
		rec.acc += math.min(dt, 0.25)
		while rec.acc >= TICK do
			rec.acc -= TICK
			for _, side in SIDES do
				local occ = occOf(rec, side)
				if occ and occ.kind == "bot" then
					MatchLogic.botTick(m, side, occ.brain, TICK)
				end
			end
			local scorer = MatchLogic.step(m, TICK)
			if not scorer and m.t >= Config.RoundTimeLimit then
				scorer = MatchLogic.timeoutWinner(m, rec.rngFn())
			end
			if scorer then
				onScore(rec, scorer)
				return
			end
		end
		rec.publishAcc += dt
		if rec.publishAcc >= PUBLISH_INTERVAL then
			rec.publishAcc = 0
			publishMatch(rec)
		end
	elseif state == "RoundOver" then
		if now >= rec.stateEnds then
			local m = rec.match
			if rec.winner then
				finishMatch(rec, rec.winner, "cups")
			elseif m then
				MatchLogic.resetRound(m, rec.rngFn)
				beginRoundIntro(rec)
			end
		end
	elseif state == "Results" then
		if now >= rec.stateEnds then
			-- nobody asked for a rematch in time: free the table
			for _, side in SIDES do
				local p = playerOf(occOf(rec, side))
				if p then
					TableService.leave(p, "results")
				end
			end
			toWaitingOrIdle(rec)
		end
	end
end

------------------------------------------------------------------------
-- inputs
------------------------------------------------------------------------
local function onInput(player: Player, action: any, value: any)
	local entry = seated[player]
	if not entry then
		return
	end
	-- simple rate limit: about 45 inputs per second
	local budget = (inputBudget[player] or 0) + 1
	inputBudget[player] = budget
	if budget > 45 then
		return
	end
	local rec, side = entry.rec, entry.side
	local m = rec.match
	if rec.state ~= "Playing" or not m then
		return
	end
	if action == "Puff" then
		if typeof(value) ~= "number" or value ~= value then
			return
		end
		local lag = math.clamp(Workspace:GetServerTimeNow() - value, 0, 0.35)
		local ps = MatchLogic.playerOf(m, side)
		local t = math.max(ps.sweepStart, m.t - lag)
		local quality = MatchLogic.gradeMarker(MatchLogic.markerAt(ps, t), ps.spot)
		local result = MatchLogic.puff(m, side, quality, rec.rngFn)
		if result then
			MatchEvent:FireClient(player, "Puff", { quality = result.quality, passedOut = result.passedOut })
			local opp = playerOf(occOf(rec, MatchLogic.other(side)))
			if result.passedOut and opp then
				MatchEvent:FireClient(opp, "OpponentPassedOut", {})
			end
			publishMatch(rec)
		end
	elseif action == "Blow" then
		if typeof(value) ~= "boolean" then
			return
		end
		MatchLogic.setBlowing(m, side, value, rec.rngFn)
		publishMatch(rec)
	elseif action == "Aim" then
		if typeof(value) ~= "number" or value ~= value then
			return
		end
		MatchLogic.setAim(m, side, value)
	end
end

local function onAction(player: Player, action: any, arg: any)
	if action == "Leave" then
		TableService.leave(player, "button")
	elseif action == "PlayBot" then
		playBot(player, arg)
	elseif action == "Rematch" then
		rematch(player)
	elseif action == "QuickPlay" then
		quickPlay(player)
	end
end

------------------------------------------------------------------------
-- setup
------------------------------------------------------------------------
local function register(model: Model)
	local seatA = model:FindFirstChild("Seat_A") :: Seat?
	local seatB = model:FindFirstChild("Seat_B") :: Seat?
	if not seatA or not seatB then
		warn("[TableService] " .. model:GetFullName() .. " is missing a seat")
		return
	end
	local tier = (model:GetAttribute("Tier") :: string?) or "Normal"
	local tierInfo = (Config.Tiers :: any)[tier] or Config.Tiers.Normal
	local seed = (model:GetAttribute("TableId") :: number?) or 1
	local rng = Random.new(os.time() + seed * 7919)
	local rec: TableRec = {
		model = model,
		id = model.Name,
		tier = tier,
		prize = tierInfo.Prize,
		seatA = seatA,
		seatB = seatB,
		promptA = seatA:FindFirstChildOfClass("ProximityPrompt"),
		promptB = seatB:FindFirstChildOfClass("ProximityPrompt"),
		occA = nil,
		occB = nil,
		state = "Idle",
		stateEnds = math.huge,
		match = nil,
		acc = 0,
		publishAcc = 0,
		roundStartServer = 0,
		difficulty = nil,
		rematchA = false,
		rematchB = false,
		winner = nil,
		rng = rng,
		rngFn = function()
			return rng:NextNumber()
		end,
		generation = 0,
	}
	tables[rec.id] = rec
	model:SetAttribute("Prize", rec.prize)
	setState(rec, "Idle")
	publishSeats(rec)

	for _, side in SIDES do
		local seat = seatOf(rec, side)
		seat.Disabled = true -- no touch-sitting: use the prompt or Quick Play
		local prompt = promptOf(rec, side)
		if prompt then
			prompt.Triggered:Connect(function(player)
				TableService.tryJoin(player, rec, side)
			end)
		end
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occ = occOf(rec, side)
			local hum = seat.Occupant
			if hum == nil then
				if occ and occ.kind == "player" then
					TableService.leave(occ.player, "stood")
				elseif occ and occ.kind == "bot" and occ.humanoid and occ.humanoid.Parent then
					local botHum = occ.humanoid
					task.delay(0.2, function()
						if occOf(rec, side) == occ and seat.Occupant == nil then
							seat:Sit(botHum)
						end
					end)
				end
				return
			end
			-- someone sat down: only the registered occupant may stay
			local ok = false
			if occ then
				if occ.kind == "player" then
					ok = occ.player.Character ~= nil and hum.Parent == occ.player.Character
				else
					ok = occ.humanoid == hum
				end
			end
			if not ok then
				unseatHumanoid(seat)
			end
		end)
	end
end

-- callback(player, won, countsAsWin, vsBot)
function TableService.onMatchEnd(callback: (Player, boolean, boolean, boolean) -> ())
	table.insert(matchEndCallbacks, callback)
end

-- Re-skin a player's chair and balloon after they equip something mid-session.
function TableService.refreshPlayer(player: Player)
	local entry = seated[player]
	if not entry then
		return
	end
	local data = DataService.get(player)
	if data then
		setSeatSkin(seatOf(entry.rec, entry.side), data.Chair)
	end
	publishSeats(entry.rec)
end

function TableService.isSeated(player: Player): boolean
	return seated[player] ~= nil
end

function TableService.start()
	local map = Workspace:WaitForChild("Map")
	local bots = map:FindFirstChild("Bots")
	if not bots then
		bots = Instance.new("Folder")
		bots.Name = "Bots"
		bots.Parent = map
	end
	botFolder = bots :: Folder

	for _, model in CollectionService:GetTagged("PuffTable") do
		if model:IsA("Model") then
			register(model)
		end
	end

	MatchInput.OnServerEvent:Connect(onInput)
	TableAction.OnServerEvent:Connect(onAction)

	local function watchCharacter(player: Player, character: Model)
		local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(function()
				TableService.leave(player, "died")
			end)
		end
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, character)
		end)
		if player.Character then
			task.spawn(watchCharacter, player, player.Character)
		end
		player.CharacterRemoving:Connect(function()
			TableService.leave(player, "respawn")
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		TableService.leave(player, "quit")
		inputBudget[player] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, rec in tables do
			xpcall(updateTable, function(err)
				warn("[TableService] " .. rec.id .. ": " .. tostring(err))
			end, rec, dt)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			table.clear(inputBudget)
		end
	end)
	print(string.format("[TableService] %d tables ready (%s each on the ring)", #CollectionService:GetTagged("PuffTable"), Format.cash(Config.Tiers.Normal.Prize)))
end

return TableService
