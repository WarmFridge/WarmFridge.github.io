--!strict
--[[
	Everything on screen while sitting at a table (doc 3.2 - 3.4):
	the waiting bar with "Play bots", bot difficulty, the countdown, the match
	HUD (player cards, round, puff bar, lung meter, aim meter, PUFF/BLOW
	buttons) and the results screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UI = require(script.Parent:WaitForChild("UI"))
local State = require(script.Parent:WaitForChild("State"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local MatchLogic = require(Shared:WaitForChild("MatchLogic"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TableAction = Remotes:WaitForChild("TableAction") :: RemoteEvent

local player = Players.LocalPlayer

export type Controls = {
	puff: () -> (),
	setBlow: (boolean) -> (),
	dragAim: (number) -> (), -- -1..1 from the BLOW button drag
	getAim: () -> number,
}

local MatchHud = {}

local gui: ScreenGui
local bars: Frame
local waitingBar: Frame
local botPicker: Frame
local findingBar: Frame
local countdownBar: Frame
local countdownLabel: TextLabel
local bigCountdown: TextLabel
local hud: Frame
local cards: { [string]: { name: TextLabel, avatar: ImageLabel, pips: { Frame } } } = {}
local roundChip: TextLabel
local prizeChip: TextLabel
local overtimeLabel: TextLabel
local puffBar: Frame
local marker: Frame
local spotGood: Frame
local spotPerfect: Frame
local lungFill: Frame
local lungFrame: Frame
local aimBar: Frame
local aimArrow: Frame
local qualityLabel: TextLabel
local banner: TextLabel
local passedOut: Frame
local passedOutTimer: TextLabel
local results: Frame
local resultsTitle: TextLabel
local resultsScore: TextLabel
local resultsCash: TextLabel
local resultsInfo: TextLabel
local resultsTimer: (number) -> ()
local rematchLabel: TextLabel
local buttons: Frame
local controls: Controls

local mode = "none" -- none | waiting | picker | finding | countdown | match | results
local resultsTotal = 1

local function tableModel(): Model?
	return State.tableModel()
end

local function bottomBar(text: string, sub: string?): (Frame, TextLabel)
	local f = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.PanelDark,
		BackgroundTransparency = 0.05,
		Size = UDim2.fromOffset(660, 84),
		Position = UDim2.new(0.5, 0, 1, -20),
		AnchorPoint = Vector2.new(0.5, 1),
		Visible = false,
		Parent = bars,
	})
	UI.corner(f, 14)
	UI.stroke(f, 4, UI.Colors.Outline, true)
	local top = UI.make("Frame", { BackgroundColor3 = UI.Colors.Blue, Size = UDim2.new(1, -16, 0, 6), Position = UDim2.fromOffset(8, 6), Parent = f })
	UI.corner(top, 3)
	local l = UI.label({ Text = text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.6, 0, 0, 32), Position = UDim2.fromOffset(18, 18), Stroke = 2.5, Parent = f })
	if sub then
		UI.label({ Text = sub, TextColor3 = UI.Colors.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(18, 52), Stroke = 2, Parent = f })
	end
	return f, l
end

local function leaveButton(parent: Instance, size: UDim2?, position: UDim2?)
	UI.button({
		Text = "LEAVE",
		Color = UI.Colors.Red,
		Size = size or UDim2.fromOffset(120, 52),
		Position = position or UDim2.new(1, -14, 0.5, 4),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = parent,
		OnClick = function()
			TableAction:FireServer("Leave")
		end,
	})
end

local function playerCard(side: string, anchorRight: boolean)
	local f = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.Teal,
		Size = UDim2.fromOffset(250, 66),
		Position = if anchorRight then UDim2.new(0.5, 86, 0, 12) else UDim2.new(0.5, -86, 0, 12),
		AnchorPoint = Vector2.new(if anchorRight then 0 else 1, 0),
		Parent = hud,
	})
	UI.corner(f, 14)
	UI.gradient(f, UI.Colors.Teal, 0.25)
	UI.stroke(f, 3, UI.Colors.Outline, true)
	local avatarFrame = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.PanelDark,
		Size = UDim2.fromOffset(54, 54),
		Position = if anchorRight then UDim2.new(1, -60, 0, 6) else UDim2.fromOffset(6, 6),
		Parent = f,
	})
	UI.corner(avatarFrame, 27)
	UI.stroke(avatarFrame, 2.5, UI.Colors.Outline, true)
	local avatar = UI.make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = avatarFrame })
	UI.corner(avatar, 27)
	local name = UI.label({
		Text = "",
		TextXAlignment = if anchorRight then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -78, 0, 24),
		Position = if anchorRight then UDim2.fromOffset(12, 8) else UDim2.fromOffset(66, 8),
		Stroke = 2,
		Parent = f,
	})
	local pipRow = UI.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -78, 0, 22),
		Position = if anchorRight then UDim2.fromOffset(12, 36) else UDim2.fromOffset(66, 36),
		Parent = f,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		HorizontalAlignment = if anchorRight then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left,
		Parent = pipRow,
	})
	local pips = {}
	for i = 1, Config.CupsToWin do
		local pip = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(22, 22), LayoutOrder = i, Parent = pipRow })
		UI.corner(pip, 6)
		UI.stroke(pip, 2, UI.Colors.Outline, true)
		UI.label({ Name = "Cup", Text = "🥤", Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), TextTransparency = 0.75, Stroke = 0, Parent = pip })
		table.insert(pips, pip)
	end
	cards[side] = { name = name, avatar = avatar, pips = pips }
end

local function roundButton(text: string, sub: string, color: Color3, position: UDim2, size: number): TextButton
	local b = UI.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(size, size),
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Parent = buttons,
	})
	UI.corner(b, size // 2)
	UI.gradient(b, color, 0.3)
	UI.stroke(b, 4, UI.Colors.Outline, true)
	UI.label({ Text = text, Size = UDim2.new(0.8, 0, 0.3, 0), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 3, Parent = b })
	UI.label({ Text = sub, TextColor3 = UI.Colors.White, Size = UDim2.new(0.7, 0, 0.14, 0), Position = UDim2.fromScale(0.5, 0.72), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 2, Parent = b })
	return b
end

local function build()
	bars = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })

	-- waiting for an opponent
	waitingBar = bottomBar("Waiting for an opponent (1/2)", "No one around? Play with a bot!")
	UI.button({
		Text = "PLAY BOTS",
		Icon = "🤖",
		Color = UI.Colors.Green,
		Size = UDim2.fromOffset(170, 52),
		Position = UDim2.new(1, -144, 0.5, 4),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = waitingBar,
		OnClick = function()
			mode = "picker"
		end,
	})
	leaveButton(waitingBar)

	-- bot difficulty
	botPicker = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.PanelDark,
		Size = UDim2.fromOffset(700, 176),
		Position = UDim2.new(0.5, 0, 1, -20),
		AnchorPoint = Vector2.new(0.5, 1),
		Visible = false,
		Parent = bars,
	})
	UI.corner(botPicker, 14)
	UI.stroke(botPicker, 4, UI.Colors.Outline, true)
	UI.label({ Text = "🤖  BOT DIFFICULTY", TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(360, 30), Position = UDim2.fromOffset(18, 12), Stroke = 2.5, Parent = botPicker })
	UI.button({ Text = "BACK", Color = UI.Colors.Card, Size = UDim2.fromOffset(100, 38), Position = UDim2.new(1, -14, 0, 10), AnchorPoint = Vector2.new(1, 0), Parent = botPicker, OnClick = function()
		mode = "waiting"
	end })
	for i, d in Config.BotDifficulties do
		local b = UI.button({
			Text = d.Label,
			Color = Color3.fromHex(d.Color),
			Size = UDim2.fromOffset(156, 70),
			Position = UDim2.fromOffset(18 + (i - 1) * 168, 54),
			Parent = botPicker,
			OnClick = function()
				TableAction:FireServer("PlayBot", d.Id)
			end,
		})
		local inner = b:FindFirstChildOfClass("TextLabel")
		if inner then
			inner.Size = UDim2.new(1, -16, 0.42, 0)
			inner.Position = UDim2.fromScale(0.5, 0.34)
		end
		UI.label({ Text = "x" .. d.PrizeMultiplier .. " PRIZE", TextColor3 = UI.Colors.White, Size = UDim2.new(1, -16, 0.26, 0), Position = UDim2.fromScale(0.5, 0.74), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 2, Parent = b })
	end
	UI.label({ Text = "Harder bots play for a bigger prize! Wins only count on Hard and Extreme.", TextColor3 = UI.Colors.Yellow, Size = UDim2.new(1, -36, 0, 22), Position = UDim2.fromOffset(18, 138), Stroke = 2, Parent = botPicker })

	findingBar = bottomBar("Finding a bot...", "Get ready!")
	leaveButton(findingBar)

	countdownBar, countdownLabel = bottomBar("Match starting in 3...", "Get ready!")
	leaveButton(countdownBar)
	bigCountdown = UI.label({ Text = "", Size = UDim2.fromOffset(300, 130), Position = UDim2.new(0.5, 0, 0.3, 0), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Stroke = 5, Parent = gui })
	UI.label({ Name = "Caption", Text = "MATCH STARTING IN", Size = UDim2.fromOffset(300, 30), Position = UDim2.new(0.5, 0, 0, -26), AnchorPoint = Vector2.new(0.5, 0), Stroke = 3, Parent = bigCountdown })

	-- match HUD
	hud = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })
	playerCard("You", false)
	playerCard("Them", true)
	local chip = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(150, 66), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0), Parent = hud })
	UI.corner(chip, 14)
	UI.stroke(chip, 3, UI.Colors.Outline, true)
	roundChip = UI.label({ Text = "ROUND 1", Size = UDim2.new(1, -14, 0, 30), Position = UDim2.fromOffset(7, 6), Stroke = 2.5, Parent = chip })
	prizeChip = UI.label({ Text = "", TextColor3 = UI.Colors.Cash, Size = UDim2.new(1, -14, 0, 22), Position = UDim2.fromOffset(7, 38), Stroke = 2, Parent = chip })
	overtimeLabel = UI.label({ Text = "⚠ OVERTIME! The table is tilting!", TextColor3 = UI.Colors.Orange, Size = UDim2.fromOffset(520, 30), Position = UDim2.new(0.5, 0, 0, 86), AnchorPoint = Vector2.new(0.5, 0), Visible = false, Stroke = 3, Parent = hud })
	UI.button({ Text = "LEAVE", Color = UI.Colors.Red, Size = UDim2.fromOffset(96, 38), Position = UDim2.new(1, -110, 0, 14), Parent = hud, OnClick = function()
		TableAction:FireServer("Leave")
	end })

	-- puff bar
	puffBar = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(440, 40), Position = UDim2.new(0.5, 0, 1, -112), AnchorPoint = Vector2.new(0.5, 1), Parent = hud })
	UI.corner(puffBar, 10)
	UI.stroke(puffBar, 4, UI.Colors.Outline, true)
	UI.label({ Text = "PUFF IN THE GREEN!", TextColor3 = UI.Colors.White, Size = UDim2.fromOffset(300, 22), Position = UDim2.new(0.5, 0, 0, -28), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2.5, Parent = puffBar })
	spotGood = UI.make("Frame", { BackgroundColor3 = UI.Colors.Yellow, Size = UDim2.new(MatchLogic.Params.GoodWindow * 2, 0, 1, -10), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Parent = puffBar })
	UI.corner(spotGood, 6)
	spotPerfect = UI.make("Frame", { BackgroundColor3 = UI.Colors.Green, Size = UDim2.new(MatchLogic.Params.PerfectWindow * 2, 0, 1, -4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Parent = puffBar })
	UI.corner(spotPerfect, 6)
	UI.stroke(spotPerfect, 2, UI.Colors.Outline, true)
	marker = UI.make("Frame", { BackgroundColor3 = UI.Colors.White, Size = UDim2.new(0, 8, 1, 10), Position = UDim2.fromScale(0, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Parent = puffBar })
	UI.corner(marker, 4)
	UI.stroke(marker, 2.5, UI.Colors.Outline, true)
	qualityLabel = UI.label({ Text = "", Size = UDim2.fromOffset(260, 44), Position = UDim2.new(0.5, 0, 0, -78), AnchorPoint = Vector2.new(0.5, 0), Visible = false, Rotation = -4, Stroke = 4, Parent = puffBar })

	-- lung meter
	lungFrame = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(46, 170), Position = UDim2.new(0.5, -262, 1, -112), AnchorPoint = Vector2.new(0.5, 1), Parent = hud })
	UI.corner(lungFrame, 12)
	UI.stroke(lungFrame, 4, UI.Colors.Outline, true)
	lungFill = UI.make("Frame", { BackgroundColor3 = UI.Colors.Cyan, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0.5, 0, 1, -5), AnchorPoint = Vector2.new(0.5, 1), Parent = lungFrame })
	UI.corner(lungFill, 9)
	UI.gradient(lungFill, UI.Colors.Cyan, 0.3)
	UI.label({ Text = "🫁", Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0.5, 0, 0, -44), AnchorPoint = Vector2.new(0.5, 0), Stroke = 0, Parent = lungFrame })
	UI.label({ Text = "LUNGS", Size = UDim2.fromOffset(60, 18), Position = UDim2.new(0.5, 0, 1, 4), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2, Parent = lungFrame })

	-- aim meter (shown while blowing)
	aimBar = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(440, 40), Position = UDim2.new(0.5, 0, 1, -112), AnchorPoint = Vector2.new(0.5, 1), Visible = false, Parent = hud })
	UI.corner(aimBar, 10)
	UI.stroke(aimBar, 4, UI.Colors.Outline, true)
	UI.label({ Text = "STEER THE AIR AT THE CUP!", Size = UDim2.fromOffset(320, 22), Position = UDim2.new(0.5, 0, 0, -28), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2.5, Parent = aimBar })
	local hitZone = UI.make("Frame", { BackgroundColor3 = UI.Colors.Green, BackgroundTransparency = 0.25, Size = UDim2.new(MatchLogic.Params.AimTolerance * 0.5, 0, 1, -8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Parent = aimBar })
	UI.corner(hitZone, 6)
	UI.label({ Text = "🥤", Size = UDim2.fromOffset(32, 32), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 0, Parent = aimBar })
	aimArrow = UI.make("Frame", { BackgroundColor3 = UI.Colors.White, Size = UDim2.new(0, 10, 1, 14), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Parent = aimBar })
	UI.corner(aimArrow, 5)
	UI.stroke(aimArrow, 2.5, UI.Colors.Outline, true)

	-- PUFF and BLOW
	buttons = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 200), Position = UDim2.new(1, -20, 1, -20), AnchorPoint = Vector2.new(1, 1), Parent = hud })
	local puff = roundButton("PUFF", "SPACE / CLICK", UI.Colors.Yellow, UDim2.fromOffset(222, 110), 142)
	local blow = roundButton("BLOW", "HOLD Q · DRAG ◀ ▶", UI.Colors.Blue, UDim2.fromOffset(78, 128), 118)
	puff.MouseButton1Down:Connect(function()
		controls.puff()
	end)
	local dragStart: number? = nil
	blow.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragStart = input.Position.X
			controls.setBlow(true)
		end
	end)
	blow.InputChanged:Connect(function(input)
		if dragStart and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			controls.dragAim(math.clamp((input.Position.X - dragStart) / 90, -1, 1))
		end
	end)
	blow.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragStart = nil
			controls.setBlow(false)
		end
	end)

	-- overlays
	local edges = UI.make("UIStroke", { Thickness = 26, Color = UI.Colors.Red, Transparency = 1, Parent = UI.make("Frame", { Name = "DangerEdge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = hud }) })
	edges.Name = "DangerStroke"

	banner = UI.label({ Text = "", Size = UDim2.fromOffset(700, 70), Position = UDim2.new(0.5, 0, 0.36, 0), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Stroke = 5, ZIndex = 30, Parent = gui })

	passedOut = UI.make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 40, Parent = gui })
	UI.label({ Text = "💫 PASSED OUT! 💫", TextColor3 = UI.Colors.Yellow, Size = UDim2.fromOffset(620, 80), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41, Stroke = 5, Parent = passedOut })
	passedOutTimer = UI.label({ Text = "", Size = UDim2.fromOffset(400, 40), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41, Stroke = 3, Parent = passedOut })
	UI.label({ Text = "You ran out of breath! Rest between puffs.", Size = UDim2.fromOffset(600, 28), Position = UDim2.fromScale(0.5, 0.59), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41, Stroke = 2.5, Parent = passedOut })

	-- results
	results = UI.make("Frame", { BackgroundColor3 = UI.Colors.Panel, Size = UDim2.fromOffset(500, 330), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 45, Parent = gui })
	UI.corner(results, 18)
	UI.stroke(results, 4, UI.Colors.Outline, true)
	resultsTitle = UI.label({ Text = "YOU WIN!", Size = UDim2.new(1, -30, 0, 66), Position = UDim2.fromOffset(15, 10), ZIndex = 46, Stroke = 5, Parent = results })
	resultsScore = UI.label({ Text = "2 - 1", Size = UDim2.new(1, -30, 0, 36), Position = UDim2.fromOffset(15, 78), ZIndex = 46, Stroke = 3, Parent = results })
	resultsCash = UI.label({ Text = "", TextColor3 = UI.Colors.Cash, Size = UDim2.new(1, -30, 0, 42), Position = UDim2.fromOffset(15, 118), ZIndex = 46, Stroke = 3.5, Parent = results })
	resultsInfo = UI.label({ Text = "", TextColor3 = UI.Colors.Yellow, Size = UDim2.new(1, -30, 0, 24), Position = UDim2.fromOffset(15, 164), ZIndex = 46, Stroke = 2, Parent = results })
	local _, setTimer = UI.progress(results, UI.Colors.Blue, UDim2.new(1, -40, 0, 12), UDim2.fromOffset(20, 200))
	resultsTimer = setTimer
	local _rematch, label = UI.button({ Text = "REMATCH", Color = UI.Colors.Green, Size = UDim2.fromOffset(210, 60), Position = UDim2.new(0.5, -110, 1, -22), AnchorPoint = Vector2.new(0.5, 1), Parent = results, OnClick = function()
		TableAction:FireServer("Rematch")
		rematchLabel.Text = "WAITING..."
	end })
	rematchLabel = label
	UI.button({ Text = "LEAVE", Color = UI.Colors.Red, Size = UDim2.fromOffset(170, 60), Position = UDim2.new(0.5, 110, 1, -22), AnchorPoint = Vector2.new(0.5, 1), Parent = results, OnClick = function()
		TableAction:FireServer("Leave")
	end })
end

local function showBanner(text: string, color: Color3?, seconds: number?)
	banner.Text = text
	banner.TextColor3 = color or UI.Colors.White
	banner.Visible = true
	local scale = banner:FindFirstChildOfClass("UIScale") or UI.make("UIScale", { Parent = banner })
	scale.Scale = 0.4
	UI.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	local token = os.clock()
	banner:SetAttribute("Token", token)
	task.delay(seconds or 1.6, function()
		if banner:GetAttribute("Token") == token then
			banner.Visible = false
		end
	end)
end

local function showQuality(quality: string)
	local color = if quality == "Perfect" then UI.Colors.Green elseif quality == "Good" then UI.Colors.Yellow else UI.Colors.Muted
	qualityLabel.Text = if quality == "Perfect" then "PERFECT!" elseif quality == "Good" then "GOOD" else "WEAK"
	qualityLabel.TextColor3 = color
	qualityLabel.Visible = true
	local scale = qualityLabel:FindFirstChildOfClass("UIScale") or UI.make("UIScale", { Parent = qualityLabel })
	scale.Scale = 0.5
	UI.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	local token = os.clock()
	qualityLabel:SetAttribute("Token", token)
	task.delay(0.7, function()
		if qualityLabel:GetAttribute("Token") == token then
			qualityLabel.Visible = false
		end
	end)
end

local function setCard(card, name: string, userId: number, isBot: boolean, cups: number)
	card.name.Text = name
	if userId > 0 then
		card.avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
	else
		card.avatar.Image = ""
	end
	for i, pip in card.pips do
		local cup = pip:FindFirstChild("Cup") :: TextLabel?
		local won = i <= cups
		pip.BackgroundColor3 = if won then UI.Colors.Gold else UI.Colors.PanelDark
		if cup then
			cup.TextTransparency = if won then 0 else 0.75
		end
	end
	if isBot and userId == 0 then
		card.avatar.Image = ""
	end
end

local function update()
	local m = tableModel()
	local side = State.side()
	local state = if m then m:GetAttribute("State") else nil

	-- which bar to show
	if not m or not side then
		mode = "none"
	elseif state == "Waiting" then
		if mode ~= "picker" then
			mode = "waiting"
		end
	elseif state == "FindingBot" then
		mode = "finding"
	elseif state == "Countdown" then
		mode = "countdown"
	elseif state == "RoundIntro" or state == "Playing" or state == "RoundOver" then
		mode = "match"
	elseif state == "Results" then
		mode = "results"
	end
	waitingBar.Visible = mode == "waiting"
	botPicker.Visible = mode == "picker"
	findingBar.Visible = mode == "finding"
	countdownBar.Visible = mode == "countdown"
	bigCountdown.Visible = mode == "countdown"
	hud.Visible = mode == "match" or mode == "countdown" or mode == "results"
	results.Visible = mode == "results"
	if not m or not side then
		passedOut.Visible = false
		return
	end

	local other = if side == "A" then "B" else "A"
	local serverNow = Workspace:GetServerTimeNow()
	local endsAt = m:GetAttribute("StateEndsAt") :: number? or 0
	if mode == "countdown" then
		local left = math.max(1, math.ceil(endsAt - serverNow))
		countdownLabel.Text = "Match starting in " .. left .. "..."
		bigCountdown.Text = tostring(left)
	end

	if hud.Visible then
		local scoreMe = (m:GetAttribute("Score" .. side) :: number?) or 0
		local scoreThem = (m:GetAttribute("Score" .. other) :: number?) or 0
		setCard(cards.You, player.DisplayName, player.UserId, false, scoreMe)
		setCard(cards.Them, (m:GetAttribute("Name" .. other) :: string?) or "", (m:GetAttribute("User" .. other) :: number?) or 0, m:GetAttribute("Bot" .. other) == true, scoreThem)
		roundChip.Text = if state == "Countdown" then "GET READY" else "ROUND " .. tostring(m:GetAttribute("Round") or 1)
		prizeChip.Text = "PRIZE " .. Format.cash((m:GetAttribute("ShownPrize") :: number?) or 0)
		overtimeLabel.Visible = m:GetAttribute("Overtime") == true and state == "Playing"

		local fill = (m:GetAttribute("Fill" .. side) :: number?) or 0
		local lungs = (m:GetAttribute("Lungs" .. side) :: number?) or 1
		local blowing = m:GetAttribute("Blow" .. side) == true
		local out = m:GetAttribute("Out" .. side) == true
		lungFill.Size = UDim2.new(1, -10, math.clamp(lungs, 0.02, 1), -10)
		lungFill.BackgroundColor3 = if lungs < 0.25 then UI.Colors.Red elseif lungs < 0.5 then UI.Colors.Orange else UI.Colors.Cyan
		lungFrame.Rotation = if lungs < 0.2 and state == "Playing" then math.sin(os.clock() * 30) * 3 else 0

		-- puff bar: the same marker the server grades
		local roundStart = (m:GetAttribute("RoundStart") :: number?) or serverNow
		local t = if state == "Playing" then serverNow - roundStart else 0
		local ps = MatchLogic.newPlayer()
		ps.sweepStart = (m:GetAttribute("SweepStart" .. side) :: number?) or 0
		ps.sweepSpeed = (m:GetAttribute("SweepSpeed" .. side) :: number?) or 1
		ps.spot = (m:GetAttribute("Spot" .. side) :: number?) or 0.5
		ps.fill = fill
		local markerPos = MatchLogic.markerAt(ps, t)
		marker.Position = UDim2.fromScale(markerPos, 0.5)
		spotGood.Position = UDim2.fromScale(ps.spot, 0.5)
		spotPerfect.Position = UDim2.fromScale(ps.spot, 0.5)
		puffBar.Visible = not blowing
		aimBar.Visible = blowing
		if blowing then
			ps.wobbleSeed = (m:GetAttribute("WobbleSeed" .. side) :: number?) or 0
			ps.blowStart = (m:GetAttribute("BlowStart" .. side) :: number?) or 0
			local err = math.clamp(MatchLogic.wobbleAt(ps, t) + controls.getAim(), -1, 1)
			aimArrow.Position = UDim2.fromScale(0.5 + err * 0.5, 0.5)
			local onTarget = math.abs(err) < MatchLogic.Params.AimTolerance * 0.5
			aimArrow.BackgroundColor3 = if onTarget then UI.Colors.Green else UI.Colors.White
		end

		-- passed out
		passedOut.Visible = out and state == "Playing"
		if out then
			passedOutTimer.Text = "Waking up..."
		end

		-- danger: the cup is close to my edge
		local p = (m:GetAttribute("CupP") :: number?) or 0
		local mine = if side == "A" then -p else p
		local danger = if state == "Playing" then math.clamp((mine - 0.55) / 0.35, 0, 1) else 0
		local edge = hud:FindFirstChild("DangerEdge")
		local stroke = edge and edge:FindFirstChild("DangerStroke") :: UIStroke?
		if stroke then
			stroke.Transparency = 1 - danger * (0.45 + 0.25 * math.sin(os.clock() * 12))
		end
	end

	if mode == "results" then
		local left = math.max(0, endsAt - serverNow)
		resultsTimer(left / math.max(1, resultsTotal))
	end
end

function MatchHud.init(screen: ScreenGui, ctl: Controls)
	gui = screen
	controls = ctl
	build()
	RunService.RenderStepped:Connect(update)

	State.MatchEvent:Connect(function(name: string, payload: any)
		if name == "Puff" then
			showQuality(payload.quality)
		elseif name == "Round" then
			showBanner("ROUND " .. tostring(payload.round), UI.Colors.White, 1.2)
		elseif name == "Score" then
			if payload.youScored then
				showBanner("YOU SCORED! 🎉", UI.Colors.Green, 2)
			else
				showBanner("THEY SCORED!", UI.Colors.Red, 2)
			end
		elseif name == "OpponentPassedOut" then
			showBanner("THEY PASSED OUT! 💫", UI.Colors.Yellow, 1.6)
		elseif name == "MatchEnd" then
			resultsTitle.Text = if payload.won then "YOU WIN!" else "YOU LOSE"
			resultsTitle.TextColor3 = if payload.won then UI.Colors.Green else UI.Colors.Red
			local side = State.side()
			local mine = if side == "B" then payload.scoreB else payload.scoreA
			local theirs = if side == "B" then payload.scoreA else payload.scoreB
			resultsScore.Text = string.format("%d - %d", mine, theirs) .. (if payload.reason == "forfeit" then "  (they left)" else "")
			resultsCash.Text = if payload.cash > 0 then "+" .. Format.cash(payload.cash) else "No prize this time"
			local info = {}
			if payload.won and payload.streak > 1 then
				table.insert(info, "🔥 " .. payload.streak .. " Win Streak")
			end
			if payload.won and not payload.countsAsWin then
				table.insert(info, "Easy and Normal bots don't count as wins")
			elseif payload.wins < Config.ProWinsRequired then
				table.insert(info, string.format("Pro tables: %d / %d wins", payload.wins, Config.ProWinsRequired))
			end
			if payload.won and payload.vsBot then
				table.insert(info, "Bot wins don't go on the leaderboards")
			end
			resultsInfo.Text = table.concat(info, "   ·   ")
			rematchLabel.Text = if payload.vsBot then "PLAY AGAIN" else "REMATCH"
			resultsTotal = payload.rematchSeconds or Config.RematchWindowSeconds
			showBanner(if payload.won then "VICTORY!" else "DEFEAT", if payload.won then UI.Colors.Gold else UI.Colors.Red, 1.4)
		elseif name == "RematchRequested" then
			State.Notify:Fire("Your opponent wants a rematch!", "info")
		elseif name == "OpponentLeft" then
			rematchLabel.Text = "THEY LEFT"
		elseif name == "Waiting" then
			mode = "waiting"
		end
	end)
end

return MatchHud
