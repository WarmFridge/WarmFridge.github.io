--!strict
-- Updates a player's win/loss stats after a match. Pure (no Roblox APIs) so
-- the rules can be tested outside Roblox.
--   * Hard and Extreme bot wins add to Wins (and Pro progress); Easy and
--     Normal bot wins don't.
--   * Only matches against real players touch the PvP stats, which are what
--     the leaderboards show. Bot wins never reach a leaderboard.

export type Record = {
	Wins: number,
	Losses: number,
	Matches: number,
	Cups: number,
	Streak: number,
	BestStreak: number,
	PvpWins: number,
	PvpStreak: number,
	BestPvpStreak: number,
}

local Stats = {}

function Stats.recordResult(d: Record, won: boolean, countsAsWin: boolean, cups: number, vsBot: boolean)
	d.Matches += 1
	d.Cups += cups
	if won then
		if countsAsWin then
			d.Wins += 1
		end
		d.Streak += 1
		d.BestStreak = math.max(d.BestStreak, d.Streak)
	else
		d.Losses += 1
		d.Streak = 0
	end
	if not vsBot then
		if won then
			d.PvpWins += 1
			d.PvpStreak += 1
			d.BestPvpStreak = math.max(d.BestPvpStreak, d.PvpStreak)
		else
			d.PvpStreak = 0
		end
	end
end

return Stats
