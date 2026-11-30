-- Lune test: the real MatchLogic, simulated.
--   lune run tests/match_sim.luau
local MatchLogic = require("../src/shared/MatchLogic")

local TICK = 1 / 30
local CUPS_TO_WIN = 2
local ROUND_LIMIT = 60

local seed = 42
local function rng()
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end

local failures = 0
local function check(cond, msg)
	if not cond then
		failures += 1
		print("FAIL: " .. msg)
	end
end

-- A simulated human: decent timing, imperfect steering, rests when breathless.
local function humanTick(state, side, mem, skill)
	mem.clock += TICK
	local ps = MatchLogic.playerOf(state, side)
	if ps.blowing then
		mem.noise = mem.noise or 0
		if rng() < TICK * 1.5 then
			mem.noise = (rng() * 2 - 1) * (0.45 - 0.35 * skill)
		end
		MatchLogic.setAim(state, side, -MatchLogic.wobbleAt(ps, state.t) * (0.4 + 0.5 * skill) + mem.noise)
		return
	end
	if mem.clock < mem.next or MatchLogic.isPassedOut(ps, state.t) then
		return
	end
	if ps.fill >= mem.target then
		MatchLogic.setBlowing(state, side, true, rng)
		mem.target = 0.5 + rng() * 0.45
		mem.next = mem.clock + 0.4
		return
	end
	if ps.lungs < 0.15 then
		mem.next = mem.clock + 0.5
		return
	end
	-- the human taps when the marker looks close to the sweet spot
	local marker = MatchLogic.markerAt(ps, state.t)
	local err = (rng() * 2 - 1) * (0.25 - 0.18 * skill)
	if math.abs(marker - ps.spot) <= 0.05 + math.abs(err) then
		MatchLogic.puff(state, side, MatchLogic.gradeMarker(math.clamp(marker + err, 0, 1), ps.spot), rng)
		mem.next = mem.clock + 0.2
	end
end

-- who: { kind = "bot", diff = "Hard" } | { kind = "human", skill = 0..1 } | { kind = "passive" }
local function playMatch(whoA, whoB)
	local state = MatchLogic.new(rng)
	local ctl = {}
	for side, who in { A = whoA, B = whoB } do
		if who.kind == "bot" then
			ctl[side] = MatchLogic.newBot(who.diff, rng)
		elseif who.kind == "human" then
			ctl[side] = { clock = 0, next = 0, target = 0.7 }
		end
	end
	local total, timeouts, passOuts = 0, 0, 0
	while true do
		local scorer
		for _ = 1, ROUND_LIMIT / TICK do
			for side, who in { A = whoA, B = whoB } do
				if who.kind == "bot" then
					MatchLogic.botTick(state, side, ctl[side], TICK)
				elseif who.kind == "human" then
					humanTick(state, side, ctl[side], who.skill)
				end
				local ps = MatchLogic.playerOf(state, side)
				if ps.passedOutUntil == state.t + MatchLogic.Params.PassOutSeconds then
					passOuts += 1
				end
			end
			scorer = MatchLogic.step(state, TICK)
			if scorer then
				break
			end
		end
		total += state.t
		if not scorer then
			timeouts += 1
			scorer = MatchLogic.timeoutWinner(state, rng())
		end
		local winner = MatchLogic.addCup(state, scorer, CUPS_TO_WIN)
		if winner then
			return winner, total, timeouts, passOuts
		end
		MatchLogic.resetRound(state, rng)
		for side, who in { A = whoA, B = whoB } do
			if who.kind == "human" then
				ctl[side].clock, ctl[side].next = 0, 0
			end
		end
	end
end

local diffs = { "Easy", "Normal", "Hard", "Extreme" }
local N = 300
print(string.format("%-8s vs %-8s  %6s  %8s  %8s", "A", "B", "A wins", "avg sec", "timeouts"))
local winRate = {}
for _, a in diffs do
	for _, b in diffs do
		local winsA, secs, touts = 0, 0, 0
		for _ = 1, N do
			local w, t, to = playMatch({ kind = "bot", diff = a }, { kind = "bot", diff = b })
			if w == "A" then
				winsA += 1
			end
			secs += t
			touts += to
		end
		winRate[a .. ">" .. b] = winsA / N
		print(string.format("%-8s vs %-8s  %5.0f%%  %8.1f  %8d", a, b, 100 * winsA / N, secs / N, touts))
		check(secs / N < 90, a .. " vs " .. b .. " matches run too long")
		check(touts < N * 0.05, a .. " vs " .. b .. " has too many round timeouts")
	end
end
for i = 1, #diffs - 1 do
	local lo, hi = diffs[i], diffs[i + 1]
	check(winRate[hi .. ">" .. lo] > 0.55, hi .. " should usually beat " .. lo .. string.format(" (%.0f%%)", 100 * winRate[hi .. ">" .. lo]))
end
for _, d in diffs do
	local r = winRate[d .. ">" .. d]
	check(r > 0.35 and r < 0.65, d .. " mirror match is lopsided " .. r)
end

-- Simulated humans against each bot
print("")
for _, skill in { 0.3, 0.7 } do
	for _, d in diffs do
		local wins, secs = 0, 0
		for _ = 1, 150 do
			local w, t = playMatch({ kind = "human", skill = skill }, { kind = "bot", diff = d })
			if w == "A" then
				wins += 1
			end
			secs += t
		end
		print(string.format("human skill %.1f vs %-8s  wins %3.0f%%  avg %.1f s", skill, d, wins / 1.5, secs / 150))
		if d == "Easy" and skill >= 0.7 then
			check(wins / 150 > 0.6, "a skilled human should usually beat Easy")
		end
		if d == "Extreme" and skill <= 0.3 then
			check(wins / 150 < 0.4, "a weak human should usually lose to Extreme")
		end
	end
end

-- A player who never presses loses to even the easiest bot
local passiveLosses = 0
for _ = 1, 40 do
	if playMatch({ kind = "passive" }, { kind = "bot", diff = "Easy" }) == "B" then
		passiveLosses += 1
	end
end
check(passiveLosses == 40, "a passive player should always lose to Easy (" .. passiveLosses .. "/40)")

-- Puff grading follows the marker
do
	local s = MatchLogic.new(rng)
	local ps = s.A
	ps.spot = 0.5
	ps.sweepStart = 0
	ps.sweepSpeed = 1
	check(math.abs(MatchLogic.markerAt(ps, 0.5) - 0.5) < 1e-9, "marker should be mid-bar half a sweep in")
	check(math.abs(MatchLogic.markerAt(ps, 1.5) - 0.5) < 1e-9, "marker should ping-pong back")
	check(MatchLogic.gradeMarker(0.52, 0.5) == "Perfect", "near the spot is perfect")
	check(MatchLogic.gradeMarker(0.65, 0.5) == "Good", "a bit off is good")
	check(MatchLogic.gradeMarker(0.9, 0.5) == "Weak", "far off is weak")
end

-- Spamming puffs empties your lungs and you pass out; then you wake up
do
	local s = MatchLogic.new(rng)
	local passed = false
	local puffs = 0
	for _ = 1, 30 / TICK do
		local r = MatchLogic.puff(s, "A", "Good", rng)
		if r then
			puffs += 1
			if r.passedOut then
				passed = true
				break
			end
		end
		MatchLogic.step(s, TICK)
	end
	check(passed, "spamming puffs should make you pass out")
	print(string.format("passed out after %d back-to-back puffs", puffs))
	check(puffs >= 6 and puffs <= 10, "should take roughly 8 puffs to run out of breath")
	check(MatchLogic.puff(s, "A", "Perfect", rng) == nil, "cannot puff while passed out")
	MatchLogic.setBlowing(s, "A", true, rng)
	check(not s.A.blowing, "cannot blow while passed out")
	for _ = 1, 2.6 / TICK do
		MatchLogic.step(s, TICK)
	end
	check(not MatchLogic.isPassedOut(s.A, s.t), "should wake after 2.5 s")
	check(s.A.lungs >= MatchLogic.Params.WakeLungs - 1e-6, "should wake with some breath")
end

-- Lungs refill when you pause
do
	local s = MatchLogic.new(rng)
	for _ = 1, 4 do
		MatchLogic.puff(s, "A", "Good", rng)
		for _ = 1, 6 do
			MatchLogic.step(s, TICK)
		end
	end
	local low = s.A.lungs
	for _ = 1, 3 / TICK do
		MatchLogic.step(s, TICK)
	end
	check(s.A.lungs > low + 0.3, "lungs should refill while resting")
end

-- Aim matters: a full balloon with perfect steering pushes far more than a missed stream
local function blowFull(steer)
	local s = MatchLogic.new(rng)
	s.A.fill = 1
	MatchLogic.setBlowing(s, "A", true, rng)
	for _ = 1, 3 / TICK do
		if steer == "perfect" then
			MatchLogic.setAim(s, "A", -MatchLogic.wobbleAt(s.A, s.t))
		else
			MatchLogic.setAim(s, "A", 1)
		end
		MatchLogic.step(s, TICK)
	end
	return s.p
end
do
	local good, bad = blowFull("perfect"), blowFull("miss")
	print(string.format("full balloon: perfect aim moves the cup %.2f, a missed stream %.2f", good, bad))
	check(good > 0.3 and good < 0.75, "a perfectly aimed full balloon should move the cup a fair way but not win alone")
	check(bad < good * 0.35, "missing the cup should waste most of the push")
end

-- Letting go of BLOW pinches the balloon and keeps the rest of the air
do
	local s = MatchLogic.new(rng)
	s.A.fill = 1
	MatchLogic.setBlowing(s, "A", true, rng)
	for _ = 1, 0.5 / TICK do
		MatchLogic.step(s, TICK)
	end
	MatchLogic.setBlowing(s, "A", false, rng)
	local kept = s.A.fill
	for _ = 1, 1 / TICK do
		MatchLogic.step(s, TICK)
	end
	check(kept > 0.5 and math.abs(s.A.fill - kept) < 1e-9, "a pinched balloon should keep its air")
end

if failures == 0 then
	print("ALL CHECKS PASSED")
else
	print(failures .. " CHECK(S) FAILED")
end
