--!strict
-- Game-wide settings. Every number here is a starting point to tune in playtests.
-- Pure data (colours are hex strings) so the Lune map builder can read it too.

local Config = {}

-- Match rules (doc 2.3 - 2.6)
Config.CupsToWin = 2
Config.CountdownSeconds = 3
Config.RoundIntroSeconds = 1.5
Config.RoundOverSeconds = 2.5
Config.ResultsSeconds = 5
Config.RematchWindowSeconds = 12
Config.RoundTimeLimit = 60 -- fallback only: overtime normally ends rounds well before this

-- Table tiers. Pro and VIP tables pay far more than the normal ring.
Config.Tiers = {
	Normal = { Prize = 300, Label = "", Color = "#7CFF6B" },
	Pro = { Prize = 1000, Label = "PRO", Color = "#66E0FF" },
	VIP = { Prize = 2500, Label = "VIP", Color = "#FFD23F" },
}
Config.ProWinsRequired = 50

-- Bots are only offered while you sit alone. Harder bots pay more.
-- CountsAsWin: whether beating this bot adds to your Wins (and Pro progress).
-- Bot wins never count toward the leaderboards, whatever the difficulty.
Config.BotDifficulties = {
	{ Id = "Easy", Label = "EASY", PrizeMultiplier = 0.25, CountsAsWin = false, Color = "#50C85A" },
	{ Id = "Normal", Label = "NORMAL", PrizeMultiplier = 0.5, CountsAsWin = false, Color = "#3C96FF" },
	{ Id = "Hard", Label = "HARD", PrizeMultiplier = 1, CountsAsWin = true, Color = "#FF9628" },
	{ Id = "Extreme", Label = "EXTREME", PrizeMultiplier = 2, CountsAsWin = true, Color = "#EB3C3C" },
}
Config.FindingBotSeconds = 1.2
Config.BotNames = {
	"PuffBot", "Bubbles", "Gusty", "Windy", "Balloona", "Huff", "Breezy", "Popper", "Squeaky", "Cuppy", "Nimbus", "Zephyr",
}

-- Monetisation. Leave an id at 0 until you create the pass / product on the
-- Creator Dashboard; the game then shows "Coming soon" instead of a prompt.
Config.GamePasses = {
	VIP = 0,
	DoubleCash = 0,
}
Config.Products = {
	StarterPack = 0,
	CashSmall = 0,
	CashMedium = 0,
	CashBig = 0,
	Spins5 = 0,
}
Config.CashPacks = {
	{ Id = "CashSmall", Name = "Small Pack", Cash = 5000, Robux = 49 },
	{ Id = "CashMedium", Name = "Medium Pack", Cash = 15000, Robux = 129, BestValue = true },
	{ Id = "CashBig", Name = "Big Pack", Cash = 50000, Robux = 349 },
}
Config.StarterPack = { Cash = 25000, Chair = "CloudPuff", Balloon = "Galaxy", Robux = 24 }
Config.VipCashMultiplier = 1.5
Config.DoubleCashMultiplier = 2

-- Testing in Studio: pretend everyone owns VIP / has 50 wins so the gated
-- tables can be tried. Has no effect in a live server.
Config.StudioGrantsVip = true
Config.StudioGrantsPro = true

-- Retention (doc 6.5)
Config.DailyRewards = { 250, 500, 1000, 1500, 2500, 5000, 10000 }
Config.DailyCooldownHours = 20
Config.DailyStreakBreakHours = 48
Config.GiftFirstMinutes = 5
Config.GiftRepeatMinutes = 15
Config.GiftRewards = {
	{ Cash = 250, Weight = 40 },
	{ Cash = 500, Weight = 30 },
	{ Cash = 1000, Weight = 18 },
	{ Cash = 2500, Weight = 9 },
	{ Cash = 5000, Weight = 3 },
}
Config.LeaveRewardCash = 100

-- Lucky Wheel: a free spin every 30 minutes, more from prizes or the shop
Config.Wheel = {
	FreeEveryMinutes = 30,
	SpinSeconds = 4.6,
	CashSpinPrice = 2500,
	Prizes = {
		{ Label = "+$250", Kind = "Cash", Amount = 250, Weight = 28, Color = "#43C94B", Icon = "💵" },
		{ Label = "+$500", Kind = "Cash", Amount = 500, Weight = 20, Color = "#9B5DE5", Icon = "💵" },
		{ Label = "COMMON CHAIR", Kind = "Chairs", Pool = { "PicnicBench", "Beanbag", "GummySeat" }, Amount = 1500, Weight = 12, Color = "#FF9A1F", Icon = "🪑" },
		{ Label = "+$1,000", Kind = "Cash", Amount = 1000, Weight = 15, Color = "#2F8BFF", Icon = "💰" },
		{ Label = "RARE BALLOON", Kind = "Balloons", Pool = { "Smiley", "Galaxy" }, Amount = 3000, Weight = 8, Color = "#E53935", Icon = "🎈" },
		{ Label = "+$2,500", Kind = "Cash", Amount = 2500, Weight = 10, Color = "#14B8C8", Icon = "💰" },
		{ Label = "+$7,500", Kind = "Cash", Amount = 7500, Weight = 5, Color = "#FF5CA8", Icon = "🤑" },
		{ Label = "LUCKY SPIN", Kind = "Spin", Amount = 1, Weight = 2, Color = "#FFD23F", Icon = "🍀" },
	},
}

-- Like goal board: when the game's likes reach the goal, everyone gets a free spin.
-- Roblox servers can't read like counts directly; set ManualLikes yourself, or
-- turn on UseProxy (needs HTTP requests enabled and uses roproxy.com).
Config.LikeGoal = { Goal = 1000, ManualLikes = 0, UseProxy = false }

-- Square studs: upload textures/square_stud.png to Roblox and paste its id here,
-- e.g. "rbxassetid://1234567890". Empty keeps Roblox's classic round studs.
Config.SquareStudTexture = ""

-- Saving
Config.StartingCash = 250
Config.DataStoreName = "PuffTheCup_Players_v1"
Config.AutoSaveSeconds = 120

-- Leaderboard wall
Config.LeaderboardRefreshSeconds = 60

return Config
