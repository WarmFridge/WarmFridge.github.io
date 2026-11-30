--!strict
-- Lobby windows (doc 3.4 - 3.7, 6.2 - 6.4): Store, Inventory, VIP,
-- Starter Pack, 2x Cash, Daily Rewards, "Wait! Don't leave!" and the
-- Mystery Gift intro.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = require(script.Parent:WaitForChild("UI"))
local State = require(script.Parent:WaitForChild("State"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Format = require(Shared:WaitForChild("Format"))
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
local ShopAction = Remotes:WaitForChild("ShopAction") :: RemoteEvent
local RewardAction = Remotes:WaitForChild("RewardAction") :: RemoteEvent


local Panels = {}
local panels: { [string]: UI.Panel } = {}
local refreshers: { () -> () } = {}

local function rarityColor(rarity: string): Color3
	return Color3.fromHex((Cosmetics.RarityColors :: any)[rarity] or "#B0B7C0")
end

local function previewModel(category: string, id: string): Model
	if category == "Chairs" then
		return Models.Chair.build(id, CFrame.new(), nil)
	end
	return Models.Balloon.build(id, nil, CFrame.new())
end

local function owns(category: string, item: Cosmetics.Item): boolean
	if item.Currency == "Free" then
		return true
	end
	if item.Currency == "VIP" then
		return State.Data.IsVIP == true
	end
	local list = if category == "Chairs" then State.Data.OwnedChairs else State.Data.OwnedBalloons
	return list ~= nil and list[item.Id] == true
end

local function equipped(category: string, item: Cosmetics.Item): boolean
	return (if category == "Chairs" then State.Data.Chair else State.Data.Balloon) == item.Id
end

-- One item card: rarity-coloured tile, 3D preview, name and a price button.
local function itemCard(parent: Instance, category: string, item: Cosmetics.Item, mode: string, order: number)
	local color = rarityColor(item.Rarity)
	local card = UI.make("Frame", {
		Name = item.Id,
		BackgroundColor3 = color,
		LayoutOrder = order,
		Parent = parent,
	})
	UI.corner(card, 12)
	UI.gradient(card, UI.darken(color, 0.15), 0.3)
	UI.stroke(card, 3, UI.Colors.Outline, true)
	UI.label({ Text = item.Name, Size = UDim2.new(1, -10, 0, 18), Position = UDim2.fromOffset(5, 5), Stroke = 2, Parent = card })
	UI.label({ Text = item.Rarity, TextColor3 = UI.lighten(color, 0.45), Size = UDim2.new(1, -10, 0, 13), Position = UDim2.fromOffset(5, 23), Stroke = 1.5, Parent = card })
	local holder = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, -86), Position = UDim2.fromOffset(6, 38), Parent = card })
	UI.viewport(holder, previewModel(category, item.Id))

	local text, btnColor
	local isOwned = owns(category, item)
	if mode == "inventory" or isOwned then
		if equipped(category, item) then
			text, btnColor = "EQUIPPED", UI.Colors.Card
		else
			text, btnColor = "EQUIP", UI.Colors.Blue
		end
	elseif item.Currency == "Cash" then
		text, btnColor = Cosmetics.priceText(item), UI.Colors.Green
	elseif item.Currency == "Robux" then
		text, btnColor = Cosmetics.priceText(item), UI.Colors.Purple
	elseif item.Currency == "VIP" then
		text, btnColor = "👑 VIP", UI.Colors.Gold
	else
		text, btnColor = "FREE", UI.Colors.Green
	end
	UI.button({
		Text = text,
		Color = btnColor,
		Size = UDim2.new(1, -14, 0, 36),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		Parent = card,
		OnClick = function()
			if isOwned or mode == "inventory" then
				ShopAction:FireServer("Equip", category, item.Id)
			else
				ShopAction:FireServer("Buy", category, item.Id)
			end
		end,
	})
end

local function grid(parent: Instance, cell: Vector2): ScrollingFrame
	local sf = UI.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -100, 1, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = UI.Colors.Muted,
		Parent = parent,
	})
	UI.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = sf,
	})
	UI.make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), Parent = sf })
	return sf
end

local function clearGrid(sf: ScrollingFrame)
	for _, c in sf:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
end

-- Side tabs like the footage: a column of square buttons on the right.
local function sideTabs(parent: Instance, tabs: { { string } }, onPick: (string) -> ()): { [string]: TextButton }
	local col = UI.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 84, 1, 0),
		Position = UDim2.new(1, -84, 0, 0),
		Parent = parent,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
	local buttons = {}
	for i, t in tabs do
		local b = UI.button({ Text = t[2], Color = UI.Colors.Card, Size = UDim2.fromOffset(84, 64), LayoutOrder = i, Parent = col, OnClick = function()
			onPick(t[1])
		end })
		buttons[t[1]] = b
	end
	return buttons
end

local function highlightTabs(buttons: { [string]: TextButton }, active: string)
	for name, b in buttons do
		local c = if name == active then UI.Colors.Blue else UI.Colors.Card
		b.BackgroundColor3 = c
		local g = b:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new(UI.lighten(c, 0.22), UI.darken(c, 0.15))
		end
	end
end

------------------------------------------------------------------------
-- Store
------------------------------------------------------------------------
local function buildStore(gui: ScreenGui)
	local p = UI.panel(gui, { Title = "Store", Icon = "🛒", Color = UI.Colors.Red, Size = Vector2.new(820, 500) })
	panels.Store = p
	local items = grid(p.Body, Vector2.new(130, 172))
	local current = "Chairs"
	local buttons: { [string]: TextButton }

	local function fill()
		clearGrid(items)
		highlightTabs(buttons, current)
		if current == "Cash" then
			for i, pack in Config.CashPacks do
				local card = UI.make("Frame", { BackgroundColor3 = UI.Colors.Green, LayoutOrder = i, Parent = items })
				UI.corner(card, 12)
				UI.gradient(card, UI.Colors.Green, 0.3)
				UI.stroke(card, 3, UI.Colors.Outline, true)
				UI.label({ Text = pack.Name, Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(5, 6), Stroke = 2, Parent = card })
				UI.label({ Text = "💵", Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 30), Stroke = 0, Parent = card })
				UI.label({ Text = Format.cash(pack.Cash), TextColor3 = UI.Colors.Cash, Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 92), Stroke = 2.5, Parent = card })
				if pack.BestValue then
					UI.badge(card, "BEST!", UI.Colors.Yellow)
				end
				local id = pack.Id
				UI.button({ Text = "R$ " .. pack.Robux, Color = UI.Colors.Purple, Size = UDim2.new(1, -14, 0, 36), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1), Parent = card, OnClick = function()
					ShopAction:FireServer("BuyProduct", id)
				end })
			end
			return
		end
		local order = 0
		for _, item in Cosmetics.list(current) do
			if item.Currency ~= "Free" or item.InShop then
				order += 1
				itemCard(items, current, item, "store", order)
			end
		end
	end
	buttons = sideTabs(p.Body, { { "Chairs", "🪑" }, { "Balloons", "🎈" }, { "Cash", "💵" } }, function(tab)
		current = tab
		fill()
	end)
	table.insert(refreshers, function()
		if p:IsOpen() then
			fill()
		end
	end)
	return function(tab: string?)
		current = tab or current
		fill()
		p:Open()
	end
end

------------------------------------------------------------------------
-- Inventory
------------------------------------------------------------------------
local function buildInventory(gui: ScreenGui)
	local p = UI.panel(gui, { Title = "My Stuff", Icon = "🎒", Color = UI.Colors.Purple, Size = Vector2.new(820, 500) })
	panels.Inventory = p
	local items = grid(p.Body, Vector2.new(130, 172))
	items.Size = UDim2.new(1, -100, 1, -30)
	local footer = UI.label({ Text = "", TextColor3 = UI.Colors.Muted, Size = UDim2.new(1, -100, 0, 22), Position = UDim2.new(0, 0, 1, -22), Stroke = 2, Parent = p.Body })
	local current = "Chairs"
	local buttons: { [string]: TextButton }
	local function fill()
		clearGrid(items)
		highlightTabs(buttons, current)
		local owned, total, order = 0, 0, 0
		for _, item in Cosmetics.list(current) do
			total += 1
			if owns(current, item) then
				owned += 1
				order += 1
				itemCard(items, current, item, "inventory", order)
			end
		end
		footer.Text = string.format("%d / %d owned  ·  buy more at the %s Shop!", owned, total, if current == "Chairs" then "Chair" else "Balloon")
	end
	buttons = sideTabs(p.Body, { { "Chairs", "🪑" }, { "Balloons", "🎈" } }, function(tab)
		current = tab
		fill()
	end)
	table.insert(refreshers, function()
		if p:IsOpen() then
			fill()
		end
	end)
	return function()
		fill()
		p:Open()
	end
end

------------------------------------------------------------------------
-- Offers: VIP, Starter Pack, 2x Cash
------------------------------------------------------------------------
local function offerPanel(gui: ScreenGui, opts: { Title: string, Icon: string, Color: Color3, Big: string, Lines: { { string } }, Worth: string?, Price: string, OnBuy: () -> () })
	local p = UI.panel(gui, { Title = opts.Title, Icon = opts.Icon, Color = opts.Color, Size = Vector2.new(560, 330) })
	local art = UI.make("Frame", { BackgroundColor3 = UI.Colors.Card, Size = UDim2.fromOffset(190, 190), Parent = p.Body })
	UI.corner(art, 14)
	UI.gradient(art, UI.darken(opts.Color, 0.35), 0.35)
	UI.stroke(art, 3, UI.Colors.Outline, true)
	UI.label({ Text = opts.Big, Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 0, Parent = art })
	if opts.Worth then
		UI.label({ Text = opts.Worth, TextColor3 = UI.Colors.Yellow, Rotation = -6, Size = UDim2.fromOffset(200, 28), Position = UDim2.fromOffset(-5, 168), Stroke = 3, Parent = p.Body })
	end
	UI.label({ Text = if opts.Worth then "What's Inside" else "Benefits", TextColor3 = opts.Color, Size = UDim2.fromOffset(300, 30), Position = UDim2.fromOffset(210, 0), Stroke = 2.5, Parent = p.Body })
	for i, line in opts.Lines do
		local row = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelDark, Size = UDim2.fromOffset(310, 38), Position = UDim2.fromOffset(212, 34 + (i - 1) * 44), Parent = p.Body })
		UI.corner(row, 8)
		UI.stroke(row, 2, UI.Colors.Outline, true)
		UI.label({ Text = line[1], Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(6, 4), Stroke = 0, Parent = row })
		UI.label({ Text = line[2], TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -50, 0, 22), Position = UDim2.fromOffset(42, 8), Stroke = 2, Parent = row })
	end
	UI.button({ Text = "BUY  " .. opts.Price, Color = UI.Colors.Green, Size = UDim2.fromOffset(190, 50), Position = UDim2.new(0, 0, 1, -4), AnchorPoint = Vector2.new(0, 1), Parent = p.Body, OnClick = opts.OnBuy })
	return p
end

------------------------------------------------------------------------
-- Daily rewards
------------------------------------------------------------------------
local function buildDaily(gui: ScreenGui)
	local p = UI.panel(gui, { Title = "Daily Rewards", Icon = "📅", Color = UI.Colors.Green, Size = Vector2.new(820, 300) })
	panels.Daily = p
	local row = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Parent = p.Body })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = row })
	local cards = {}
	for day, cash in Config.DailyRewards do
		local big = day == #Config.DailyRewards
		local color = if big then UI.Colors.Purple else UI.Colors.Card
		local card = UI.make("Frame", { BackgroundColor3 = color, Size = UDim2.fromOffset(if big then 122 else 98, 210), LayoutOrder = day, Parent = row })
		UI.corner(card, 12)
		UI.gradient(card, color, 0.3)
		UI.stroke(card, 3, UI.Colors.Outline, true)
		UI.label({ Text = "Day " .. day, Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 6), Stroke = 2, Parent = card })
		UI.label({ Text = if big then "💰" else "💵", Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 36), Stroke = 0, Parent = card })
		UI.label({ Text = "+" .. Format.cash(cash), TextColor3 = UI.Colors.Cash, Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 104), Stroke = 2.5, Parent = card })
		local b, l = UI.button({ Text = "Locked", Color = UI.Colors.Red, Size = UDim2.new(1, -12, 0, 40), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1), Parent = card, OnClick = function()
			RewardAction:FireServer("ClaimDaily")
		end })
		cards[day] = { button = b, label = l }
	end
	local function refresh()
		local today = State.Data.DailyDayNow or 1
		local ready = State.Data.DailyReady == true
		local wait = State.Data.DailyWait or 0
		for day, c in cards do
			local text, color
			if day < today then
				text, color = "Claimed", UI.Colors.Card
			elseif day == today then
				if ready then
					text, color = "Claim!", UI.Colors.Green
				else
					text, color = Format.clock(wait), UI.Colors.Card
				end
			else
				text, color = "Locked", UI.Colors.Red
			end
			c.label.Text = text
			c.button.BackgroundColor3 = color
			local g = c.button:FindFirstChildOfClass("UIGradient")
			if g then
				g.Color = ColorSequence.new(UI.lighten(color, 0.22), UI.darken(color, 0.15))
			end
		end
	end
	table.insert(refreshers, refresh)
	return function()
		refresh()
		p:Open()
	end
end

------------------------------------------------------------------------
-- small popups
------------------------------------------------------------------------
local function buildDontLeave(gui: ScreenGui)
	local p = UI.panel(gui, { Title = "WAIT! DON'T LEAVE!", Color = UI.Colors.Red, Size = Vector2.new(420, 330) })
	panels.DontLeave = p
	local spin = UI.label({ Text = "🎁", Size = UDim2.fromOffset(130, 130), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0), Stroke = 0, Parent = p.Body })
	UI.label({ Text = "Claim your FREE reward!", TextColor3 = UI.Colors.Yellow, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 140), Stroke = 2.5, Parent = p.Body })
	UI.button({ Text = "CLAIM!", Color = UI.Colors.Green, Size = UDim2.fromOffset(200, 54), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = Vector2.new(0.5, 1), Parent = p.Body, OnClick = function()
		RewardAction:FireServer("ClaimLeave")
		p:Close()
	end })
	RunService.RenderStepped:Connect(function()
		if p:IsOpen() then
			spin.Rotation = math.sin(os.clock() * 3) * 10
		end
	end)
end

local function buildGiftIntro(gui: ScreenGui)
	local p = UI.panel(gui, { Title = "MYSTERY GIFT!", Icon = "🎁", Color = UI.Colors.Purple, Size = Vector2.new(440, 330) })
	panels.GiftIntro = p
	UI.label({ Text = "You could get...", Size = UDim2.new(1, 0, 0, 28), Stroke = 2.5, Parent = p.Body })
	for i = 0, 1 do
		local box = UI.make("Frame", { BackgroundColor3 = UI.Colors.Card, Size = UDim2.fromOffset(84, 84), Position = UDim2.new(0.5, (i - 0.5) * 120, 0, 40), AnchorPoint = Vector2.new(0.5, 0), Parent = p.Body })
		UI.corner(box, 12)
		UI.stroke(box, 3, UI.Colors.Outline, true)
		UI.label({ Text = "?", TextColor3 = UI.Colors.Yellow, Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 3, Parent = box })
	end
	UI.label({ Text = "+", Size = UDim2.fromOffset(30, 30), Position = UDim2.new(0.5, 0, 0, 67), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2.5, Parent = p.Body })
	UI.label({ Text = "Stay " .. Config.GiftFirstMinutes .. " MINUTES to unlock your", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 140), Stroke = 2, Parent = p.Body })
	UI.label({ Text = "MYSTERY GIFT!", TextColor3 = UI.Colors.Yellow, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 166), Stroke = 2.5, Parent = p.Body })
	UI.button({ Text = "LET'S GO!", Color = UI.Colors.Green, Size = UDim2.fromOffset(200, 50), Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 1), Parent = p.Body, OnClick = function()
		p:Close()
	end })
end

------------------------------------------------------------------------
function Panels.init(gui: ScreenGui)
	local openStore = buildStore(gui)
	local openInventory = buildInventory(gui)
	local openDaily = buildDaily(gui)
	buildDontLeave(gui)
	buildGiftIntro(gui)

	panels.VIP = offerPanel(gui, {
		Title = "VIP",
		Icon = "👑",
		Color = UI.Colors.Gold,
		Big = "👑",
		Lines = {
			{ "💰", "1.5x cash every match" },
			{ "🏆", "VIP tables: win " .. Format.cash(Config.Tiers.VIP.Prize) },
			{ "🪑", "VIP Gold Chair" },
			{ "✨", "Gold [VIP] chat tag" },
		},
		Price = "",
		OnBuy = function()
			ShopAction:FireServer("BuyPass", "VIP")
		end,
	})
	panels.StarterPack = offerPanel(gui, {
		Title = "Starter Pack",
		Icon = "🎁",
		Color = UI.Colors.Orange,
		Big = "🎁",
		Worth = "WORTH " .. Format.cash(Config.StarterPack.Cash + 20000) .. "!",
		Lines = {
			{ "💵", Format.cash(Config.StarterPack.Cash) .. " Cash" },
			{ "🪑", "Cloud Puff (Rare chair)" },
			{ "🎈", "Galaxy (Rare balloon)" },
		},
		Price = "R$ " .. Config.StarterPack.Robux,
		OnBuy = function()
			ShopAction:FireServer("BuyProduct", "StarterPack")
		end,
	})
	panels.DoubleCash = offerPanel(gui, {
		Title = "2x Cash",
		Icon = "💰",
		Color = UI.Colors.Green,
		Big = "💰",
		Lines = {
			{ "✖️", "Double cash from every match" },
			{ "👑", "With VIP: 3x cash!" },
			{ "♾️", "Yours forever" },
		},
		Price = "",
		OnBuy = function()
			ShopAction:FireServer("BuyPass", "DoubleCash")
		end,
	})

	-- the leave reward pops when the player opens the Roblox menu (once)
	GuiService.MenuOpened:Connect(function()
		if not State.Data.LeaveClaimed and not panels.DontLeave:IsOpen() then
			task.delay(0.1, function()
				panels.DontLeave:Open()
			end)
		end
	end)

	State.DataChanged:Connect(function()
		for _, r in refreshers do
			r()
		end
	end)

	-- first data: show the daily reward, then the gift intro
	local shownIntro = false
	State.DataChanged:Connect(function(data)
		if shownIntro then
			return
		end
		shownIntro = true
		task.delay(1.5, function()
			if data.DailyReady then
				openDaily()
				panels.Daily.OnClose[1] = function()
					panels.Daily.OnClose[1] = nil
					task.delay(0.4, function()
						panels.GiftIntro:Open()
					end)
				end
			else
				panels.GiftIntro:Open()
			end
		end)
	end)

	Panels.open = function(name: string, tab: string?)
		if name == "Store" then
			openStore(tab)
		elseif name == "Inventory" then
			openInventory()
		elseif name == "Daily" then
			openDaily()
		elseif panels[name] then
			panels[name]:Open()
		end
	end
end

Panels.open = function(_name: string, _tab: string?) end

return Panels
