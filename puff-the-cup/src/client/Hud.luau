--!strict
-- Lobby HUD (doc 3.1): left and right rails, BUY ITEMS, cash, Quick Play
-- and toasts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = require(script.Parent:WaitForChild("UI"))
local State = require(script.Parent:WaitForChild("State"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TableAction = Remotes:WaitForChild("TableAction") :: RemoteEvent

local player = Players.LocalPlayer

local Hud = {}
Hud.OpenRequested = State.newSignal() -- (panelName, tab?)
Hud.Tiles = {} :: { [string]: TextButton }

local toastHolder: Frame
local quickPlay: TextButton
local cashLabel: TextLabel
local winsLabel: TextLabel
local wheelTimer: TextLabel
local dailyDot: Frame
local root: ScreenGui
local rightRail: Frame
local buyButton: TextButton

function Hud.toast(text: string, kind: string?)
	if not toastHolder then
		return
	end
	local accent = if kind == "error" then UI.Colors.Red elseif kind == "success" then UI.Colors.Green else UI.Colors.Blue
	local pill = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.PanelDark,
		BackgroundTransparency = 0.08,
		Size = UDim2.fromOffset(460, 40),
		Parent = toastHolder,
	})
	UI.corner(pill, 12)
	local s = UI.stroke(pill, 3, UI.Colors.Outline, true)
	local bar = UI.make("Frame", { BackgroundColor3 = accent, Size = UDim2.new(0, 8, 1, -12), Position = UDim2.fromOffset(8, 6), Parent = pill })
	UI.corner(bar, 4)
	local l = UI.label({ Text = text, Size = UDim2.new(1, -36, 0.66, 0), Position = UDim2.new(0, 24, 0.17, 0), TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, Parent = pill })
	local scale = UI.make("UIScale", { Scale = 0.6, Parent = pill })
	UI.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		UI.tween(pill, 0.3, { BackgroundTransparency = 1 })
		UI.tween(l, 0.3, { TextTransparency = 1 })
		UI.tween(bar, 0.3, { BackgroundTransparency = 1 })
		UI.tween(s, 0.3, { Transparency = 1 })
		task.wait(0.32)
		pill:Destroy()
	end)
end

local function rail(parent: Instance, anchorRight: boolean): Frame
	local f = UI.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(80, 420),
		Position = if anchorRight then UDim2.new(1, -14, 0.5, 0) else UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(if anchorRight then 1 else 0, 0.5),
		Parent = parent,
	})
	UI.make("UIListLayout", {
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = f,
	})
	return f
end

local function priceTag(tile: Instance, text: string, color: Color3)
	local tag = UI.make("Frame", {
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(58, 20),
		Position = UDim2.new(0.5, 0, 1, 2),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 4,
		Parent = tile,
	})
	UI.corner(tag, 6)
	UI.stroke(tag, 2, UI.Colors.Outline, true)
	UI.label({ Text = text, Size = UDim2.new(1, -6, 0.8, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Stroke = 1.5, Parent = tag })
end

function Hud.init(gui: ScreenGui)
	root = gui
	-- left rail
	local left = rail(gui, false)
	local leftDefs: { { any } } = {
		{ "VIP", "👑", UI.Colors.Gold },
		{ "Store", "🛒", UI.Colors.Red },
		{ "Inventory", "🎒", UI.Colors.Purple },
		{ "Daily", "📅", UI.Colors.Green },
	}
	for i, def in leftDefs do
		local name = def[1]
		local tile = UI.tile(left, def[2], name, def[3], function()
			Hud.OpenRequested:Fire(name)
		end)
		tile.LayoutOrder = i
		Hud.Tiles[name] = tile
	end
	UI.badge(Hud.Tiles.Store, "NEW!")
	dailyDot = UI.dot(Hud.Tiles.Daily)
	dailyDot.Visible = false

	-- right rail: offers and the Lucky Wheel
	local right = rail(gui, true)
	rightRail = right
	local starter = UI.tile(right, "🎁", "Starter", UI.Colors.Orange, function()
		Hud.OpenRequested:Fire("StarterPack")
	end)
	starter.LayoutOrder = 1
	priceTag(starter, "R$ 24", UI.Colors.Green)
	local double = UI.tile(right, "💰", "2x Cash", UI.Colors.Green, function()
		Hud.OpenRequested:Fire("DoubleCash")
	end)
	double.LayoutOrder = 2
	UI.badge(double, "OP", UI.Colors.Green)
	local wheel = UI.tile(right, "🎡", "Spin!", UI.Colors.Pink, function()
		Hud.OpenRequested:Fire("Wheel")
	end)
	wheel.LayoutOrder = 3
	wheelTimer = UI.label({ Text = "", TextColor3 = UI.Colors.Yellow, Size = UDim2.fromOffset(80, 20), Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2, Parent = wheel })
	Hud.Tiles.Wheel = wheel

	-- BUY ITEMS
	buyButton = UI.button({
		Text = "BUY ITEMS",
		Icon = "🛍️",
		Color = UI.Colors.Blue,
		Size = UDim2.fromOffset(230, 54),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		Parent = gui,
		OnClick = function()
			Hud.OpenRequested:Fire("Store")
		end,
	})

	-- cash
	local cashBox = UI.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(260, 74),
		Position = UDim2.new(0, 14, 1, -14),
		AnchorPoint = Vector2.new(0, 1),
		Parent = gui,
	})
	cashLabel = UI.label({
		Text = "$0",
		TextColor3 = UI.Colors.Cash,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(190, 46),
		Stroke = 3,
		Parent = cashBox,
	})
	UI.button({
		Text = "+",
		Color = UI.Colors.Green,
		Size = UDim2.fromOffset(40, 40),
		Position = UDim2.fromOffset(196, 3),
		Parent = cashBox,
		OnClick = function()
			Hud.OpenRequested:Fire("Store", "Cash")
		end,
	})
	winsLabel = UI.label({
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UI.Colors.White,
		Size = UDim2.fromOffset(240, 24),
		Position = UDim2.fromOffset(2, 48),
		Stroke = 2,
		Parent = cashBox,
	})

	-- Quick Play
	quickPlay = UI.button({
		Text = "QUICK PLAY",
		Icon = "▶",
		Color = UI.Colors.Yellow,
		Size = UDim2.fromOffset(280, 72),
		Position = UDim2.new(0.5, 0, 1, -18),
		AnchorPoint = Vector2.new(0.5, 1),
		Parent = gui,
		OnClick = function()
			TableAction:FireServer("QuickPlay")
		end,
	})
	local pulse = UI.make("UIScale", { Parent = quickPlay })

	-- toasts
	toastHolder = UI.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(460, 200),
		Position = UDim2.new(0.5, 0, 0, 78),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 50,
		Parent = gui,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = toastHolder })

	State.DataChanged:Connect(function(data)
		cashLabel.Text = Format.cash(data.Cash or 0)
		local streak = data.Streak or 0
		winsLabel.Text = "🏆 " .. Format.number(data.Wins or 0) .. " Wins" .. (if streak > 1 then "   🔥 " .. streak else "")
		dailyDot.Visible = data.DailyReady == true
	end)
	State.Notify:Connect(function(text, kind)
		Hud.toast(text, kind)
	end)

	RunService.RenderStepped:Connect(function()
		local seated = State.tableId() ~= nil
		local inMatch = State.inMatch()
		quickPlay.Visible = not seated
		rightRail.Visible = not inMatch
		buyButton.Visible = not inMatch
		pulse.Scale = 1 + 0.035 * math.sin(os.clock() * 4)
		local ready = player:GetAttribute("WheelReadyAt")
		local spins = State.Data.Spins or 0
		if typeof(ready) == "number" then
			local left = ready - State.now()
			wheelTimer.Text = if left <= 0 or spins > 0 then "READY!" else Format.clock(left)
		end
	end)
end

function Hud.setVisible(visible: boolean)
	if root then
		root.Enabled = visible
	end
end

return Hud
