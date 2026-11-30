--!strict
--[[
	UI kit. Chunky, bright, outlined - the house style of Roblox party games:
	thick dark outlines, top-lit gradients, white text with a black stroke,
	coloured header bars and a red X to close. Layouts are designed at
	1280x720 and scaled to the screen by one UIScale.
]]

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local UI = {}

UI.Font = Font.fromEnum(Enum.Font.FredokaOne)
UI.Colors = {
	Panel = Color3.fromRGB(32, 36, 52),
	PanelDark = Color3.fromRGB(22, 25, 37),
	Card = Color3.fromRGB(46, 52, 72),
	Outline = Color3.fromRGB(10, 11, 17),
	White = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(176, 186, 210),
	Green = Color3.fromRGB(70, 205, 84),
	Blue = Color3.fromRGB(44, 140, 255),
	Cyan = Color3.fromRGB(40, 200, 235),
	Red = Color3.fromRGB(234, 62, 62),
	Pink = Color3.fromRGB(255, 92, 170),
	Purple = Color3.fromRGB(148, 82, 232),
	Yellow = Color3.fromRGB(255, 208, 46),
	Orange = Color3.fromRGB(255, 148, 36),
	Gold = Color3.fromRGB(255, 196, 52),
	Teal = Color3.fromRGB(24, 74, 86),
	Cash = Color3.fromRGB(120, 255, 110),
}

local function lighten(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), amount)
end
local function darken(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), amount)
end
UI.lighten = lighten
UI.darken = darken

function UI.hex(h: string): Color3
	return Color3.fromHex(h)
end

-- Instance.new with properties and children in one go.
function UI.make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(parent: Instance, radius: number?): UICorner
	return UI.make("UICorner", { CornerRadius = UDim.new(0, radius or 12), Parent = parent })
end

function UI.stroke(parent: Instance, thickness: number?, color: Color3?, border: boolean?): UIStroke
	return UI.make("UIStroke", {
		Thickness = thickness or 3,
		Color = color or UI.Colors.Outline,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

-- Vertical gradient: lighter at the top, darker at the bottom.
function UI.gradient(parent: Instance, base: Color3, strength: number?): UIGradient
	local s = strength or 0.22
	return UI.make("UIGradient", {
		Color = ColorSequence.new(lighten(base, s), darken(base, s * 0.7)),
		Rotation = 90,
		Parent = parent,
	})
end

-- Text with the classic black outline.
function UI.label(props: { [string]: any }): TextLabel
	local strokeThickness = props.Stroke
	props.Stroke = nil
	local base = {
		BackgroundTransparency = 1,
		FontFace = UI.Font,
		TextScaled = true,
		TextColor3 = UI.Colors.White,
	}
	for k, v in props do
		base[k] = v
	end
	local l = UI.make("TextLabel", base)
	if strokeThickness ~= 0 then
		UI.stroke(l, strokeThickness or 2, UI.Colors.Outline)
	end
	return l
end

function UI.tween(obj: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function addPressFeedback(button: GuiButton)
	local scale = UI.make("UIScale", { Parent = button })
	button.MouseEnter:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1.05 })
	end)
	button.MouseLeave:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1 })
	end)
	button.MouseButton1Down:Connect(function()
		UI.tween(scale, 0.06, { Scale = 0.93 })
	end)
	button.MouseButton1Up:Connect(function()
		UI.tween(scale, 0.12, { Scale = 1.05 }, Enum.EasingStyle.Back)
	end)
end

export type ButtonOpts = {
	Text: string,
	Color: Color3?,
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Parent: Instance?,
	TextSize: number?,
	Icon: string?,
	OnClick: (() -> ())?,
	LayoutOrder: number?,
}

-- A chunky button. Returns the button and its text label.
function UI.button(opts: ButtonOpts): (TextButton, TextLabel)
	local color = opts.Color or UI.Colors.Green
	local b = UI.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = color,
		Size = opts.Size or UDim2.fromOffset(160, 52),
		Position = opts.Position or UDim2.new(),
		AnchorPoint = opts.AnchorPoint or Vector2.zero,
		LayoutOrder = opts.LayoutOrder or 0,
	})
	UI.corner(b, 12)
	UI.gradient(b, color)
	UI.stroke(b, 3, UI.Colors.Outline, true)
	-- a soft highlight on the top half gives the bevel
	local shine = UI.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.82,
		Size = UDim2.new(1, -10, 0.4, 0),
		Position = UDim2.fromOffset(5, 4),
		BorderSizePixel = 0,
		Parent = b,
	})
	UI.corner(shine, 8)
	local text = opts.Text
	if opts.Icon then
		text = opts.Icon .. " " .. text
	end
	local l = UI.label({
		Text = text,
		Size = UDim2.new(1, -16, 0.72, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Stroke = 2.5,
		Parent = b,
	})
	addPressFeedback(b)
	if opts.OnClick then
		local onClick = opts.OnClick
		b.Activated:Connect(function()
			onClick()
		end)
	end
	if opts.Parent then
		b.Parent = opts.Parent
	end
	return b, l
end

-- A tilted badge like "NEW!" or "OP"
function UI.badge(parent: Instance, text: string, color: Color3?, position: UDim2?): TextLabel
	local l = UI.label({
		Text = text,
		TextColor3 = color or UI.Colors.Yellow,
		Size = UDim2.fromOffset(52, 22),
		Position = position or UDim2.new(0, -10, 0, -10),
		Rotation = -14,
		ZIndex = 5,
		Stroke = 2.5,
		Parent = parent,
	})
	return l
end

-- A red notification dot
function UI.dot(parent: Instance): Frame
	local d = UI.make("Frame", {
		Name = "Dot",
		BackgroundColor3 = UI.Colors.Red,
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.new(1, -8, 0, -6),
		ZIndex = 6,
		Parent = parent,
	})
	UI.corner(d, 9)
	UI.stroke(d, 2.5, UI.Colors.Outline, true)
	UI.label({ Text = "!", Size = UDim2.fromScale(1, 1), ZIndex = 7, Stroke = 0, Parent = d })
	return d
end

export type Panel = {
	Frame: Frame,
	Body: Frame,
	Header: Frame,
	Title: TextLabel,
	Open: (self: Panel) -> (),
	Close: (self: Panel) -> (),
	IsOpen: (self: Panel) -> boolean,
	OnClose: { () -> () },
}

local openPanels: { Panel } = {}

-- A modal window with a coloured header, an icon, a title and a red X.
function UI.panel(parent: Instance, opts: { Title: string, Icon: string?, Color: Color3?, Size: Vector2? }): Panel
	local size = opts.Size or Vector2.new(560, 380)
	local color = opts.Color or UI.Colors.Red
	local frame = UI.make("Frame", {
		Name = opts.Title,
		BackgroundColor3 = UI.Colors.Panel,
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		ZIndex = 20,
		Parent = parent,
	})
	UI.corner(frame, 16)
	UI.stroke(frame, 4, UI.Colors.Outline, true)
	local scale = UI.make("UIScale", { Parent = frame })

	local header = UI.make("Frame", {
		Name = "Header",
		BackgroundColor3 = color,
		Size = UDim2.new(1, 0, 0, 52),
		ZIndex = 21,
		Parent = frame,
	})
	UI.corner(header, 16)
	UI.gradient(header, color, 0.25)
	-- square off the header's bottom corners
	local filler = UI.make("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.new(0, 0, 1, -16),
		ZIndex = 21,
		Parent = header,
	})
	UI.gradient(filler, darken(color, 0.12), 0)
	UI.make("Frame", {
		BackgroundColor3 = UI.Colors.Outline,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.new(0, 0, 1, 0),
		ZIndex = 22,
		Parent = header,
	})
	local title = UI.label({
		Text = (if opts.Icon then opts.Icon .. "  " else "") .. opts.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -90, 0, 34),
		Position = UDim2.fromOffset(16, 9),
		ZIndex = 23,
		Stroke = 3,
		Parent = header,
	})

	local body = UI.make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 1, -70),
		Position = UDim2.fromOffset(12, 62),
		ZIndex = 21,
		Parent = frame,
	})

	local panel: Panel
	local close = UI.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = UI.Colors.Red,
		Size = UDim2.fromOffset(38, 38),
		Position = UDim2.new(1, -46, 0, 7),
		ZIndex = 24,
		Parent = frame,
	})
	UI.corner(close, 9)
	UI.gradient(close, UI.Colors.Red)
	UI.stroke(close, 3, UI.Colors.Outline, true)
	UI.label({ Text = "X", Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 25, Stroke = 2.5, Parent = close })
	addPressFeedback(close)

	panel = {
		Frame = frame,
		Body = body,
		Header = header,
		Title = title,
		OnClose = {},
		Open = function(self: Panel)
			for _, other in openPanels do
				if other ~= self and other:IsOpen() then
					other:Close()
				end
			end
			if not table.find(openPanels, self) then
				table.insert(openPanels, self)
			end
			frame.Visible = true
			scale.Scale = 0.7
			UI.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		end,
		Close = function(self: Panel)
			if not frame.Visible then
				return
			end
			UI.tween(scale, 0.12, { Scale = 0.8 }).Completed:Once(function()
				frame.Visible = false
			end)
			for _, cb in self.OnClose do
				cb()
			end
		end,
		IsOpen = function(_self: Panel)
			return frame.Visible
		end,
	}
	close.Activated:Connect(function()
		panel:Close()
	end)
	return panel
end

function UI.closeAll()
	for _, p in openPanels do
		p:Close()
	end
end

-- Square rail tile: dark tile, big icon, label underneath.
function UI.tile(parent: Instance, icon: string, text: string, color: Color3?, onClick: () -> ()): TextButton
	local tile = UI.make("TextButton", {
		Name = text,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = UI.Colors.PanelDark,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(76, 76),
		Parent = parent,
	})
	UI.corner(tile, 14)
	UI.stroke(tile, 3, UI.Colors.Outline, true)
	local glow = UI.make("Frame", {
		BackgroundColor3 = color or UI.Colors.Blue,
		BackgroundTransparency = 0.55,
		Size = UDim2.new(1, -10, 0.55, 0),
		Position = UDim2.fromOffset(5, 5),
		Parent = tile,
	})
	UI.corner(glow, 10)
	UI.gradient(glow, color or UI.Colors.Blue, 0.3)
	UI.label({ Text = icon, Size = UDim2.new(0.8, 0, 0.6, 0), Position = UDim2.new(0.5, 0, 0.36, 0), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 0, Parent = tile })
	UI.label({ Text = text, Size = UDim2.new(0.94, 0, 0.26, 0), Position = UDim2.new(0.5, 0, 0.85, 0), AnchorPoint = Vector2.new(0.5, 0.5), Stroke = 2, Parent = tile })
	addPressFeedback(tile)
	tile.Activated:Connect(onClick)
	return tile
end

-- A ViewportFrame that frames a model (shop thumbnails).
function UI.viewport(parent: Instance, model: Model, props: { [string]: any }?): ViewportFrame
	local vp = UI.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 190, 200),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-1, -1.4, -0.8),
		Parent = parent,
	})
	if props then
		for k, v in props do
			(vp :: any)[k] = v
		end
	end
	local cf, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() * (cf:Inverse() * model:GetPivot()):Inverse())
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local radius = size.Magnitude * 0.5
	local dist = radius / math.tan(math.rad(cam.FieldOfView / 2)) * 1.05
	local centre = model:GetBoundingBox().Position
	cam.CFrame = CFrame.lookAt(centre + Vector3.new(dist * 0.55, dist * 0.35, -dist * 0.8), centre)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

-- A horizontal progress bar. Returns the outer frame and a setter.
function UI.progress(parent: Instance, color: Color3, size: UDim2, position: UDim2): (Frame, (number) -> ())
	local outer = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.PanelDark,
		Size = size,
		Position = position,
		Parent = parent,
	})
	UI.corner(outer, 8)
	UI.stroke(outer, 3, UI.Colors.Outline, true)
	local fill = UI.make("Frame", {
		BackgroundColor3 = color,
		Size = UDim2.fromScale(0, 1),
		Parent = outer,
	})
	UI.corner(fill, 8)
	UI.gradient(fill, color, 0.3)
	return outer, function(f: number)
		fill.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
	end
end

-- Root ScreenGui with a UIScale that fits the 1280x720 design to the screen.
function UI.root(name: string, displayOrder: number?): (ScreenGui, UIScale)
	local gui = UI.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder or 0,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local scale = UI.make("UIScale", { Parent = gui })
	local camera = workspace.CurrentCamera
	local function fit()
		local v = camera.ViewportSize
		scale.Scale = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.5, 1.25)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return gui, scale
end

return UI
