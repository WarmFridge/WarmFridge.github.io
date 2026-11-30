--!strict
--[[
	Pure match simulation for Puff the Cup. No Roblox APIs, so the same code
	runs on the server and in the Lune tests. The server owns one MatchState
	per table and steps it 30 times a second.

	The cup position p runs from -1 (player A's edge) to +1 (player B's edge).
	A blows the cup toward B (+), B blows it toward A (-). Push the cup past the
	other player's edge to score a cup.

	Inflating is a timing mini-game: a marker sweeps across a bar and each PUFF
	is graded by how close the marker is to the sweet spot. Every puff costs
	breath from your lungs; puff on empty lungs and you pass out.

	Blowing out is aimed: while BLOW is held the balloon empties toward the
	cup, but its neck wobbles, so the player steers the stream. Only air that
	hits the cup pushes it. Letting go of BLOW pinches the balloon shut.
]]

export type Side = string -- "A" or "B"
export type Quality = string -- "Perfect", "Good" or "Weak"

export type PlayerState = {
	fill: number, -- 0..1, the balloon is the power meter
	lungs: number, -- 0..1 breath left
	lastPuff: number, -- round time of the last puff
	blowing: boolean,
	blowStart: number,
	wobbleSeed: number, -- 0..1, picks the wobble pattern for this blow
	aim: number, -- -1..1 steering input
	passedOutUntil: number, -- round time; > t means passed out
	sweepStart: number, -- puff bar: when the marker started its current sweep
	sweepSpeed: number, -- sweeps per second
	spot: number, -- puff bar: sweet-spot centre, 0..1
	perfects: number,
	puffs: number,
}

export type MatchState = {
	p: number,
	v: number,
	t: number, -- seconds into the current round
	A: PlayerState,
	B: PlayerState,
	scoreA: number,
	scoreB: number,
	round: number,
}

export type PuffResult = {
	quality: Quality,
	amount: number,
	passedOut: boolean,
}

local MatchLogic = {}

MatchLogic.Params = {
	-- puff mini-game
	PuffPerfect = 0.16, -- balloon gained by a perfect puff
	PuffGood = 0.09,
	PuffWeak = 0.035,
	PerfectWindow = 0.075, -- marker distance from the sweet spot (bar is 0..1)
	GoodWindow = 0.2,
	MinPuffInterval = 0.16,
	SweepBase = 0.8, -- sweeps per second with an empty balloon
	SweepPerFill = 1.3, -- extra sweeps per second as the balloon fills
	-- lungs
	PuffLungCost = 0.13,
	LungRegen = 0.38, -- per second, once you stop puffing
	LungRegenDelay = 0.6,
	PassOutSeconds = 2.5,
	WakeLungs = 0.5,
	-- blowing out
	OutRate = 0.65, -- balloon emptied per second while blowing
	Push = 1.3, -- total cup velocity a full balloon adds at perfect aim
	AimTolerance = 0.55, -- aim error at which the stream misses the cup
	MinEfficiency = 0.12, -- a little air always reaches the cup
	WobbleBase = 0.22,
	WobbleFill = 0.55, -- fuller balloons whip around more
	-- cup
	Friction = 0.93, -- velocity kept per 1/30 s
	MaxSpeed = 1.35, -- p-units per second, so crossing takes about 1.5 s
	Edge = 0.9, -- the cup tips off past this
	DangerZone = 0.6, -- |p| beyond this is "the tense moment"
	-- overtime: stronger blows and a tilting table so rounds always end
	OvertimeAfter = 12,
	OvertimeRamp = 15,
	OvertimeMax = 3,
	TiltMax = 2.4,
	TiltRamp = 10,
}

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function playerOf(state: MatchState, side: Side): PlayerState
	return if side == "A" then state.A else state.B
end

local function direction(side: Side): number
	return if side == "A" then 1 else -1
end

MatchLogic.playerOf = playerOf
MatchLogic.direction = direction

function MatchLogic.other(side: Side): Side
	return if side == "A" then "B" else "A"
end

------------------------------------------------------------------------
-- Overtime
------------------------------------------------------------------------
function MatchLogic.overtimeScale(t: number): number
	local P = MatchLogic.Params
	if t <= P.OvertimeAfter then
		return 1
	end
	return math.min(P.OvertimeMax, 1 + (t - P.OvertimeAfter) / P.OvertimeRamp)
end

function MatchLogic.tiltStrength(t: number): number
	local P = MatchLogic.Params
	if t <= P.OvertimeAfter then
		return 0
	end
	return P.TiltMax * math.min(1, (t - P.OvertimeAfter) / P.TiltRamp)
end

function MatchLogic.isOvertime(t: number): boolean
	return t > MatchLogic.Params.OvertimeAfter
end

------------------------------------------------------------------------
-- Puff bar and wobble: deterministic functions of time, so the client can
-- draw exactly what the server grades.
------------------------------------------------------------------------
local function pingPong(x: number): number
	local m = x % 2
	return if m <= 1 then m else 2 - m
end

-- Marker position (0..1) on a player's puff bar at round time t.
function MatchLogic.markerAt(ps: PlayerState, t: number): number
	return pingPong(math.max(0, t - ps.sweepStart) * ps.sweepSpeed)
end

function MatchLogic.gradeMarker(marker: number, spot: number): Quality
	local P = MatchLogic.Params
	local d = math.abs(marker - spot)
	if d <= P.PerfectWindow then
		return "Perfect"
	elseif d <= P.GoodWindow then
		return "Good"
	end
	return "Weak"
end

-- Where the balloon neck is pointing (-1..1, 0 = straight at the cup) while
-- blowing, before the player's steering is added.
function MatchLogic.wobbleAt(ps: PlayerState, t: number): number
	local P = MatchLogic.Params
	local amp = P.WobbleBase + P.WobbleFill * ps.fill
	local s = ps.wobbleSeed
	local dt = t - ps.blowStart
	return amp * (0.65 * math.sin(2.3 * dt + s * 6.2832) + 0.35 * math.sin(4.1 * dt + s * 12.566 + 1.3))
end

-- How much of the stream reaches the cup (MinEfficiency..1).
function MatchLogic.efficiency(aimError: number): number
	local P = MatchLogic.Params
	local e = math.abs(aimError) / P.AimTolerance
	if e >= 1 then
		return P.MinEfficiency
	end
	return math.max(P.MinEfficiency, 1 - e * e)
end

function MatchLogic.aimError(ps: PlayerState, t: number): number
	return math.clamp(MatchLogic.wobbleAt(ps, t) + ps.aim, -1.5, 1.5)
end

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------
function MatchLogic.newPlayer(rng: (() -> number)?): PlayerState
	local spot = if rng then 0.25 + rng() * 0.5 else 0.5
	return {
		fill = 0,
		lungs = 1,
		lastPuff = -10,
		blowing = false,
		blowStart = 0,
		wobbleSeed = 0,
		aim = 0,
		passedOutUntil = -1,
		sweepStart = 0,
		sweepSpeed = MatchLogic.Params.SweepBase,
		spot = spot,
		perfects = 0,
		puffs = 0,
	}
end

function MatchLogic.new(rng: (() -> number)?): MatchState
	return {
		p = 0,
		v = 0,
		t = 0,
		A = MatchLogic.newPlayer(rng),
		B = MatchLogic.newPlayer(rng),
		scoreA = 0,
		scoreB = 0,
		round = 1,
	}
end

function MatchLogic.resetRound(state: MatchState, rng: (() -> number)?)
	state.p = 0
	state.v = 0
	state.t = 0
	state.A = MatchLogic.newPlayer(rng)
	state.B = MatchLogic.newPlayer(rng)
end

function MatchLogic.isPassedOut(ps: PlayerState, t: number): boolean
	return t < ps.passedOutUntil
end

------------------------------------------------------------------------
-- Inputs
------------------------------------------------------------------------
-- A puff into the balloon. `quality` comes from gradeMarker for players and
-- from the bot brain for bots. Returns nil if the puff was not allowed.
function MatchLogic.puff(state: MatchState, side: Side, quality: Quality, rng: () -> number): PuffResult?
	local P = MatchLogic.Params
	local ps = playerOf(state, side)
	local t = state.t
	if MatchLogic.isPassedOut(ps, t) or ps.blowing or t - ps.lastPuff < P.MinPuffInterval then
		return nil
	end
	local amount = if quality == "Perfect" then P.PuffPerfect elseif quality == "Good" then P.PuffGood else P.PuffWeak
	local passedOut = false
	if ps.lungs >= P.PuffLungCost then
		ps.lungs -= P.PuffLungCost
	else
		-- out of breath: a feeble puff, then you pass out
		amount *= 0.4
		ps.lungs = 0
		ps.passedOutUntil = t + P.PassOutSeconds
		passedOut = true
	end
	ps.fill = math.min(1, ps.fill + amount)
	ps.lastPuff = t
	ps.puffs += 1
	if quality == "Perfect" then
		ps.perfects += 1
	end
	-- next sweep: the sweet spot moves and the marker speeds up
	ps.sweepStart = t
	ps.sweepSpeed = P.SweepBase + P.SweepPerFill * ps.fill
	ps.spot = 0.2 + rng() * 0.6
	return { quality = quality, amount = amount, passedOut = passedOut }
end

-- Start or stop letting air out toward the cup.
function MatchLogic.setBlowing(state: MatchState, side: Side, down: boolean, rng: () -> number)
	local ps = playerOf(state, side)
	if down then
		if ps.blowing or ps.fill <= 0 or MatchLogic.isPassedOut(ps, state.t) then
			return
		end
		ps.blowing = true
		ps.blowStart = state.t
		ps.wobbleSeed = rng()
	else
		ps.blowing = false
	end
end

function MatchLogic.setAim(state: MatchState, side: Side, aim: number)
	playerOf(state, side).aim = math.clamp(aim, -1, 1)
end

------------------------------------------------------------------------
-- Simulation
------------------------------------------------------------------------
-- Advances the round by dt seconds. Returns the side that scored, if any.
function MatchLogic.step(state: MatchState, dt: number): Side?
	local P = MatchLogic.Params
	state.t += dt
	local t = state.t
	for _, side: Side in { "A", "B" } :: { Side } do
		local ps = playerOf(state, side)
		if ps.passedOutUntil > 0 and t >= ps.passedOutUntil and ps.lungs < P.WakeLungs then
			ps.lungs = P.WakeLungs -- woke up
		end
		if not MatchLogic.isPassedOut(ps, t) and t - ps.lastPuff >= P.LungRegenDelay then
			ps.lungs = math.min(1, ps.lungs + P.LungRegen * dt)
		end
		if ps.blowing then
			if MatchLogic.isPassedOut(ps, t) or ps.fill <= 0 then
				ps.blowing = false
			else
				local d = math.min(ps.fill, P.OutRate * dt)
				local eff = MatchLogic.efficiency(MatchLogic.aimError(ps, t))
				state.v += direction(side) * d * P.Push * eff * MatchLogic.overtimeScale(t)
				ps.fill -= d
				if ps.fill <= 1e-4 then
					ps.fill = 0
					ps.blowing = false
				end
			end
		end
	end
	state.v += MatchLogic.tiltStrength(t) * state.p * dt
	state.v *= P.Friction ^ (dt * 30)
	state.v = math.clamp(state.v, -P.MaxSpeed, P.MaxSpeed)
	state.p += state.v * dt
	if state.p >= P.Edge then
		state.p = P.Edge
		return "A" -- pushed off B's end
	elseif state.p <= -P.Edge then
		state.p = -P.Edge
		return "B" -- pushed off A's end
	end
	return nil
end

-- When a round hits the time limit, the player whose half holds the cup loses.
function MatchLogic.timeoutWinner(state: MatchState, coinFlip: number): Side
	if state.p > 0 then
		return "A"
	elseif state.p < 0 then
		return "B"
	end
	return if coinFlip < 0.5 then "A" else "B"
end

-- Records a scored cup. Returns the match winner once someone has enough.
function MatchLogic.addCup(state: MatchState, side: Side, cupsToWin: number): Side?
	if side == "A" then
		state.scoreA += 1
	else
		state.scoreB += 1
	end
	if state.scoreA >= cupsToWin then
		return "A"
	elseif state.scoreB >= cupsToWin then
		return "B"
	end
	state.round += 1
	return nil
end

------------------------------------------------------------------------
-- Bots: same rules and inputs as players. They see only what a player sees.
------------------------------------------------------------------------
type Range = { number }
export type BotProfile = {
	perfect: number, -- chance a puff is perfect
	good: number, -- chance it is good (otherwise weak)
	cadence: Range, -- seconds between puffs
	target: Range, -- how full it gets the balloon before blowing
	rest: number, -- stops puffing below this much breath
	greedy: number, -- chance to ignore its breath and keep puffing
	aimNoise: number, -- steering error
	aimLag: number, -- 0..1, how slowly it corrects
	danger: number, -- blows early once the cup is this close to its own edge
	reaction: Range,
}

MatchLogic.BotProfiles = {
	Easy = { perfect = 0.12, good = 0.45, cadence = { 0.45, 0.8 }, target = { 0.35, 0.7 }, rest = 0.15, greedy = 0.25, aimNoise = 0.5, aimLag = 0.85, danger = 9, reaction = { 0.6, 1.1 } },
	Normal = { perfect = 0.3, good = 0.5, cadence = { 0.32, 0.6 }, target = { 0.5, 0.85 }, rest = 0.2, greedy = 0.08, aimNoise = 0.32, aimLag = 0.7, danger = 0.45, reaction = { 0.35, 0.65 } },
	Hard = { perfect = 0.42, good = 0.43, cadence = { 0.26, 0.48 }, target = { 0.6, 0.95 }, rest = 0.25, greedy = 0.03, aimNoise = 0.22, aimLag = 0.55, danger = 0.55, reaction = { 0.22, 0.42 } },
	Extreme = { perfect = 0.55, good = 0.35, cadence = { 0.24, 0.38 }, target = { 0.7, 1 }, rest = 0.28, greedy = 0, aimNoise = 0.14, aimLag = 0.42, danger = 0.6, reaction = { 0.15, 0.3 } },
} :: { [string]: BotProfile }

export type BotBrain = {
	difficulty: string,
	clock: number,
	nextAct: number,
	target: number,
	aimNoise: number,
	rng: () -> number,
}

function MatchLogic.newBot(difficulty: string, rng: () -> number): BotBrain
	assert(MatchLogic.BotProfiles[difficulty], "unknown bot difficulty " .. tostring(difficulty))
	return { difficulty = difficulty, clock = 0, nextAct = 0.5 + rng() * 0.6, target = 0.6, aimNoise = 0, rng = rng }
end

-- Runs one tick of bot input for `side`.
function MatchLogic.botTick(state: MatchState, side: Side, brain: BotBrain, dt: number)
	brain.clock += dt
	local ps = playerOf(state, side)
	local prof = MatchLogic.BotProfiles[brain.difficulty]
	local rng = brain.rng
	local t = state.t

	-- steering while blowing: counter the wobble, with lag and noise
	if ps.blowing then
		if rng() < dt * 2 then
			brain.aimNoise = (rng() * 2 - 1) * prof.aimNoise
		end
		local want = -MatchLogic.wobbleAt(ps, t) + brain.aimNoise
		MatchLogic.setAim(state, side, lerp(ps.aim, want, 1 - prof.aimLag ^ (dt * 30)))
	end

	if brain.clock < brain.nextAct or MatchLogic.isPassedOut(ps, t) then
		return
	end
	local dir = direction(side)
	local q = state.p * dir -- +1 = opponent's edge (good), -1 = my edge (bad)
	local qv = state.v * dir
	local function wait(range: Range)
		brain.nextAct = brain.clock + lerp(range[1], range[2], rng())
	end

	if ps.blowing then
		-- keep blowing until empty; pinch early if the cup is safely far away
		if q > 0.75 and ps.fill > 0.4 and prof.danger < 1 then
			MatchLogic.setBlowing(state, side, false, rng)
			wait(prof.reaction)
		end
		return
	end

	local inDanger = q <= -prof.danger or (q < -0.25 and qv < -0.45 and prof.danger < 1)
	if (inDanger and ps.fill >= 0.15) or ps.fill >= brain.target then
		MatchLogic.setBlowing(state, side, true, rng)
		brain.aimNoise = (rng() * 2 - 1) * prof.aimNoise
		brain.target = lerp(prof.target[1], prof.target[2], rng())
		if q > 0.55 then
			brain.target = math.min(brain.target, 0.4 + rng() * 0.25)
		end
		wait(prof.reaction)
		return
	end

	-- inflate: puff unless out of breath (greedy bots sometimes push their luck)
	if ps.lungs < prof.rest and rng() > prof.greedy then
		wait({ 0.3, 0.6 })
		return
	end
	local roll = rng()
	local quality: Quality = if roll < prof.perfect then "Perfect" elseif roll < prof.perfect + prof.good then "Good" else "Weak"
	MatchLogic.puff(state, side, quality, rng)
	wait(prof.cadence)
end

return MatchLogic
