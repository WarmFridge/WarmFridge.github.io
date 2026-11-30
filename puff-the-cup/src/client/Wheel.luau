--!strict
--[[
	The Lucky Wheel. It turns slowly in the lobby all the time. Opening it
	swings the camera to the wheel and lays the buttons over it; a spin asks
	the server for the prize and the wheel slows down onto that segment.
	Segment i sits (i - 1) * 45 degrees clockwise from the top, in the same
	order as Config.Wheel.Prizes.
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
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpinWheel = Remotes:WaitForChild("SpinWheel") :: RemoteFunction
local ShopAction = Remotes:WaitForChild("ShopAction") :: RemoteEvent

local player = Players.LocalPlayer

local Wheel = {}

local angle = 0 -- degrees, clockwise as seen from the front
local spinning = false
local isOpen = false
local overlay: Frame
local freeButton: TextButton
local freeLabel: TextLabel
local spinsLabel: TextLabel
local resultLabel: TextLabel
local odds: UI.Panel

local function wheelModel(): Model?
	local map = Workspace:FindFirstChild("Map")
	return if map then map:FindFirstChild("LuckyWheel") :: Model? else nil
end

local function rotorParts(): (Model?, BasePart?)
	local w = wheelModel()
	local rotor = w and w:FindFirstChild("Rotor") :: Model?
	local hub = w and w:FindFirstChild("Axle") :: BasePart?
	return rotor, hub
end

local baseCF: CFrame? = nil
local offsets: { [BasePart]: CFrame } = {}
local function setAngle(deg: number)
	local rotor, axle = rotorParts()
	if not rotor or not axle then
		baseCF = nil
		table.clear(offsets)
		return
	end
	if not baseCF then
		baseCF = axle.CFrame
	end
	local base = baseCF :: CFrame
	local turn = base * CFrame.Angles(0, 0, -math.rad(deg))
	for _, part in rotor:GetDescendants() do
		if part:IsA("BasePart") then
			-- remember each part's place on the wheel the first time we see it
			local off = offsets[part]
			if not off then
				off = base:ToObjectSpace(part.CFrame)
				offsets[part] = off
			end
			part.CFrame = turn * off
		end
	end
end

local function freeText(): (string, boolean)
	local spins = State.Data.Spins or 0
	if spins > 0 then
		return "SPIN! (" .. spins .. ")", true
	end
	local ready = player:GetAttribute("WheelReadyAt")
	local left = if typeof(ready) == "number" then ready - State.now() else 0
	if left <= 0 then
		return "FREE SPIN!", true
	end
	return "FREE SPIN IN " .. Format.clock(left), false
end

local function doSpin(mode: string)
	if spinning then
		return
	end
	local ok, result = pcall(function()
		return SpinWheel:InvokeServer(mode)
	end)
	if not ok or typeof(result) ~= "table" or not result.ok then
		State.Notify:Fire(if ok and typeof(result) == "table" and result.reason then result.reason else "Try again in a moment", "error")
		return
	end
	spinning = true
	resultLabel.Visible = false
	local index = result.index :: number
	local target = (index - 1) * 45
	local start = angle
	local current = start % 360
	local delta = (-target - current) % 360
	local total = 360 * 5 + delta
	local duration = Config.Wheel.SpinSeconds
	local t0 = os.clock()
	while true do
		local t = math.min((os.clock() - t0) / duration, 1)
		local eased = 1 - (1 - t) ^ 3
		angle = start + total * eased
		setAngle(angle)
		if t >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	spinning = false
	resultLabel.Text = "YOU WON " .. string.upper(result.text) .. "!"
	resultLabel.Visible = true
	local scale = resultLabel:FindFirstChildOfClass("UIScale") or UI.make("UIScale", { Parent = resultLabel })
	scale.Scale = 0.3
	UI.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.5, function()
		resultLabel.Visible = false
	end)
end

function Wheel.open()
	local w = wheelModel()
	local camPoint = w and w:FindFirstChild("CameraPoint") :: BasePart?
	if not camPoint then
		State.Notify:Fire("The Lucky Wheel is loading...", "info")
		return
	end
	UI.closeAll()
	isOpen = true
	overlay.Visible = true
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	UI.tween(camera, 0.6, { CFrame = camPoint.CFrame, FieldOfView = 50 }, Enum.EasingStyle.Quad)
end

function Wheel.close()
	isOpen = false
	overlay.Visible = false
	odds:Close()
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
end

function Wheel.init(gui: ScreenGui)
	overlay = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 30, Parent = gui })
	UI.label({ Text = "LUCKY WHEEL", TextColor3 = UI.Colors.Yellow, Size = UDim2.fromOffset(460, 54), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), Stroke = 4, Parent = overlay })
	UI.button({ Text = "ODDS", Color = UI.Colors.Cyan, Size = UDim2.fromOffset(120, 46), Position = UDim2.new(0.5, -360, 0, 110), Parent = overlay, OnClick = function()
		odds:Open()
	end })
	local close = UI.button({ Text = "X", Color = UI.Colors.Pink, Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0.5, 300, 0, 104), Parent = overlay, OnClick = function()
		Wheel.close()
	end })
	close.ZIndex = 31

	local row = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(720, 70), Position = UDim2.new(0.5, 0, 1, -40), AnchorPoint = Vector2.new(0.5, 1), Parent = overlay })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = row })
	UI.button({ Text = "R$ 99 · 5 SPINS", Color = UI.Colors.Blue, Size = UDim2.fromOffset(220, 66), LayoutOrder = 1, Parent = row, OnClick = function()
		ShopAction:FireServer("BuyProduct", "Spins5")
	end })
	freeButton, freeLabel = UI.button({ Text = "FREE SPIN!", Color = Color3.fromRGB(236, 240, 248), Size = UDim2.fromOffset(240, 66), LayoutOrder = 2, Parent = row, OnClick = function()
		task.spawn(doSpin, "Free")
	end })
	UI.button({ Text = Format.cash(Config.Wheel.CashSpinPrice) .. " · 1 SPIN", Color = UI.Colors.Green, Size = UDim2.fromOffset(220, 66), LayoutOrder = 3, Parent = row, OnClick = function()
		task.spawn(doSpin, "Cash")
	end })
	spinsLabel = UI.label({ Text = "", Size = UDim2.fromOffset(500, 26), Position = UDim2.new(0.5, 0, 1, -116), AnchorPoint = Vector2.new(0.5, 0), Stroke = 2.5, Parent = overlay })
	resultLabel = UI.label({ Text = "", TextColor3 = UI.Colors.Yellow, Size = UDim2.fromOffset(760, 70), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Rotation = -4, Stroke = 5, ZIndex = 35, Parent = overlay })

	-- odds panel
	odds = UI.panel(gui, { Title = "Odds", Icon = "🎲", Color = UI.Colors.Cyan, Size = Vector2.new(420, 470) })
	local total = 0
	for _, p in Config.Wheel.Prizes do
		total += p.Weight
	end
	for i, p in Config.Wheel.Prizes do
		local rowF = UI.make("Frame", { BackgroundColor3 = Color3.fromHex(p.Color), Size = UDim2.new(1, 0, 0, 42), Position = UDim2.fromOffset(0, (i - 1) * 48), Parent = odds.Body })
		UI.corner(rowF, 8)
		UI.gradient(rowF, Color3.fromHex(p.Color), 0.25)
		UI.stroke(rowF, 2.5, UI.Colors.Outline, true)
		UI.label({ Text = p.Icon .. "  " .. p.Label, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.7, 0, 0, 26), Position = UDim2.fromOffset(12, 8), Stroke = 2, Parent = rowF })
		UI.label({ Text = string.format("%d%%", math.floor(p.Weight / total * 100 + 0.5)), TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.25, 0, 0, 26), Position = UDim2.new(0.73, 0, 0, 8), Stroke = 2, Parent = rowF })
	end

	-- the wheel's own prompt opens the view
	task.spawn(function()
		local w = wheelModel() or (Workspace:WaitForChild("Map"):WaitForChild("LuckyWheel", 30) :: Model?)
		local prompt = w and w:FindFirstChild("SpinPrompt", true) :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function()
				Wheel.open()
			end)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		if not spinning then
			angle += dt * (if isOpen then 6 else 22)
			setAngle(angle)
		end
		local text, ready = freeText()
		freeLabel.Text = text
		freeLabel.TextColor3 = if ready then UI.Colors.White else UI.Colors.Muted
		freeButton.BackgroundColor3 = if ready then UI.Colors.Yellow else Color3.fromRGB(236, 240, 248)
		spinsLabel.Text = string.format("Spins: %d   ·   Free spin every %d minutes", State.Data.Spins or 0, Config.Wheel.FreeEveryMinutes)
		-- the sign above the wheel in the world
		local w = wheelModel()
		local sign = w and w:FindFirstChild("SignTimer", true) :: TextLabel?
		if sign then
			sign.Text = if ready then "FREE SPIN READY!" else text
		end
		if isOpen and State.tableId() then
			Wheel.close()
		end
	end)
end

return Wheel
