-- Checks the win/streak rules: bot wins never reach the leaderboard stats.
--   lune run tests/stats_test.luau
local Stats = require("../src/shared/Stats")

local function fresh()
	return { Wins = 0, Losses = 0, Matches = 0, Cups = 0, Streak = 0, BestStreak = 0, PvpWins = 0, PvpStreak = 0, BestPvpStreak = 0 }
end
local failures = 0
local function check(label, ok)
	print((if ok then "ok    " else "FAIL  ") .. label)
	if not ok then
		failures += 1
	end
end

local d = fresh()
Stats.recordResult(d, true, true, 2, true) -- beat a Hard bot
check("Hard bot win adds to Wins", d.Wins == 1)
check("Hard bot win stays off the leaderboards", d.PvpWins == 0 and d.BestPvpStreak == 0)

Stats.recordResult(d, true, false, 2, true) -- beat an Easy bot
check("Easy bot win doesn't add to Wins", d.Wins == 1)
check("bot wins still build the everyday streak", d.Streak == 2)

Stats.recordResult(d, true, true, 2, false) -- beat a player
Stats.recordResult(d, true, true, 2, false)
check("player wins reach the leaderboards", d.PvpWins == 2 and d.PvpStreak == 2 and d.BestPvpStreak == 2)
check("player wins add to Wins", d.Wins == 3)

Stats.recordResult(d, false, true, 1, true) -- lose to a bot
check("losing to a bot leaves the PvP streak alone", d.PvpStreak == 2)
check("losing to a bot resets the everyday streak", d.Streak == 0)

Stats.recordResult(d, true, true, 2, true) -- beat a bot
check("bot win doesn't extend the PvP streak", d.PvpStreak == 2 and d.BestPvpStreak == 2)

Stats.recordResult(d, false, true, 0, false) -- lose to a player
check("losing to a player resets the PvP streak, best is kept", d.PvpStreak == 0 and d.BestPvpStreak == 2)
check("matches and cups add up", d.Matches == 7 and d.Cups == 11 and d.Losses == 2)

if failures > 0 then
	error(failures .. " check(s) failed")
end
print("ALL STATS CHECKS PASSED")
