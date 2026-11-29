--!nocheck
--[[
	Puff the Cup — Phase 1 map builder ("Party Park")

	Builds the lobby map from the design doc as a Roblox place file.
	Runs with Lune (https://lune-org.github.io/docs), not inside Studio:

		lune run build_map.luau <out.rbxl> [preview.json]

	Conventions
	  * 1 unit = 1 stud. The plaza centre is world origin (0, 0, 0).
	  * North is -Z, east is +X. Angles are compass degrees: 0 = north, 90 = east.
	  * No gameplay, UI or shop logic lives here (Phase 1 rule). Text on signs
	    and billboards is static placeholder art for later phases to drive.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Instance = roblox.Instance
local Enum = roblox.Enum
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local UDim2 = roblox.UDim2
local UDim = roblox.UDim
local Font = roblox.Font
local NumberRange = roblox.NumberRange
local NumberSequence = roblox.NumberSequence
local ColorSequence = roblox.ColorSequence

local OUT_PATH = process.args[1] or "PuffTheCup.rbxl"
local PREVIEW_PATH = process.args[2]

local rad = math.rad
local UP = Vector3.new(0, 1, 0)

-- Lune 0.10's CFrame.lookAt mirrors the Z component of the look direction,
-- so build the frame by hand. Same result as Roblox's CFrame.lookAt.
local function lookAt(pos, target)
	local look = (target - pos).Unit
	local right = look:Cross(UP)
	if right.Magnitude < 1e-6 then
		right = Vector3.new(1, 0, 0)
	end
	right = right.Unit
	return CFrame.fromMatrix(pos, right, right:Cross(look).Unit)
end

------------------------------------------------------------------------
-- Palette (doc section 1.1, plus a few supporting shades)
------------------------------------------------------------------------
local C = {
	sky = Color3.fromHex("#29B6F6"),
	grass = Color3.fromHex("#5CD94A"),
	grassDark = Color3.fromHex("#45B83A"),
	grassLight = Color3.fromHex("#86E676"),
	wood = Color3.fromHex("#D97A2B"),
	woodDark = Color3.fromHex("#A85A1E"),
	cup = Color3.fromHex("#E53935"),
	cupDark = Color3.fromHex("#B71C1C"),
	balloon = Color3.fromHex("#1E6FE8"),
	cream = Color3.fromHex("#FFF3D6"),
	yellow = Color3.fromHex("#FFD23F"),
	white = Color3.fromHex("#FFFFFF"),
	black = Color3.fromHex("#1B1B1B"),
	navy = Color3.fromHex("#1B2A55"),
	sand = Color3.fromHex("#F6E3B4"),
	path = Color3.fromHex("#EFD9A7"),
	plaza = Color3.fromHex("#F7E9CB"),
	stone = Color3.fromHex("#E8D5B0"),
	dirt = Color3.fromHex("#8D5A3B"),
	dirtDark = Color3.fromHex("#6E4530"),
	rock = Color3.fromHex("#7A6A5E"),
	water = Color3.fromHex("#4FC3F7"),
	gold = Color3.fromHex("#FFC83D"),
	purple = Color3.fromHex("#9B5DE5"),
	pink = Color3.fromHex("#FF7EB6"),
	orange = Color3.fromHex("#FF9A1F"),
	green = Color3.fromHex("#43C94B"),
	silver = Color3.fromHex("#C9D1DB"),
	cloud = Color3.fromHex("#FFFFFF"),
	trunk = Color3.fromHex("#8A5530"),
	leaf = Color3.fromHex("#3FBF3F"),
	leafLight = Color3.fromHex("#6BD64F"),
	curtain = Color3.fromHex("#C62828"),
}

-- Rarity colours (doc section 4.1)
local RARITY = {
	Common = Color3.fromHex("#B0B7C0"),
	Uncommon = Color3.fromHex("#43C94B"),
	Rare = Color3.fromHex("#2F8BFF"),
	Epic = Color3.fromHex("#A45CFF"),
	Legendary = Color3.fromHex("#FF9A1F"),
	Exclusive = Color3.fromHex("#FF4FD8"), -- rainbow shimmer is a Phase 4 effect
}

local FONT = Font.fromEnum(Enum.Font.FredokaOne)

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function new(className, props, parent)
	local o = Instance.new(className)
	if props then
		if props.Name then
			o.Name = props.Name
		end
		for k, v in props do
			if k ~= "Name" then
				o[k] = v
			end
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function folder(parent, name)
	return new("Folder", { Name = name }, parent)
end

local function model(parent, name)
	return new("Model", { Name = name }, parent)
end

-- Anchored, smooth, low-poly part. opt: class, shape, material, transparency,
-- reflectance, collide (bool), shadow (bool)
local function part(parent, name, size, cf, color, opt)
	opt = opt or {}
	local p = Instance.new(opt.class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = opt.material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opt.shape then
		p.Shape = opt.shape
	end
	if opt.transparency then
		p.Transparency = opt.transparency
	end
	if opt.reflectance then
		p.Reflectance = opt.reflectance
	end
	if opt.collide == false then
		p.CanCollide = false
		p.CanTouch = false
	end
	if opt.shadow == false then
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

-- Invisible helper part (anchors, billboards, barriers)
local function marker(parent, name, cf, size)
	local p = part(parent, name, size or Vector3.new(1, 1, 1), cf, C.white, { collide = false, shadow = false, transparency = 1 })
	p.CanQuery = false
	return p
end

-- Upright cylinder whose base frame is `cf` (cf's Y axis = cylinder axis)
local function cylCF(parent, name, diameter, height, cf, color, opt)
	opt = opt or {}
	opt.shape = Enum.PartType.Cylinder
	return part(parent, name, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, rad(90)), color, opt)
end

local function cyl(parent, name, diameter, height, pos, color, opt)
	return cylCF(parent, name, diameter, height, CFrame.new(pos), color, opt)
end

local function ball(parent, name, diameter, pos, color, opt)
	opt = opt or {}
	opt.shape = Enum.PartType.Ball
	return part(parent, name, Vector3.new(diameter, diameter, diameter), CFrame.new(pos), color, opt)
end

-- Compass position on the ground: 0 deg = north (-Z), 90 deg = east (+X)
local function polar(r, deg, y)
	local a = rad(deg)
	return Vector3.new(r * math.sin(a), y or 0, -r * math.cos(a))
end

-- Frame at `pos` whose LookVector points horizontally at `target`
local function facing(pos, target)
	return lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
end

-- Frame from an explicit Y and Z axis (X = Y x Z)
local function frameYZ(pos, yAxis, zAxis)
	return CFrame.fromMatrix(pos, yAxis:Cross(zAxis), yAxis, zAxis)
end

local function stroke(parent, thickness, color)
	return new("UIStroke", { Thickness = thickness or 2, Color = color or C.black, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

local function corner(parent, px)
	return new("UICorner", { CornerRadius = UDim.new(0, px or 12) }, parent)
end

local function label(parent, name, text, size, pos, color, strokeThickness)
	local l = new("TextLabel", {
		Name = name,
		Text = text,
		Size = size,
		Position = pos or UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
		TextScaled = true,
		FontFace = FONT,
		TextColor3 = color or C.white,
	}, parent)
	if strokeThickness and strokeThickness > 0 then
		stroke(l, strokeThickness, C.black)
	end
	return l
end

local function billboard(adornee, name, studsW, studsH, offsetY, maxDistance)
	return new("BillboardGui", {
		Name = name,
		Size = UDim2.new(studsW, 0, studsH, 0),
		StudsOffset = Vector3.new(0, offsetY or 0, 0),
		MaxDistance = maxDistance or 120,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, adornee)
end

local function surfaceGui(adornee, name, face, pixelsPerStud)
	return new("SurfaceGui", {
		Name = name,
		Face = face or Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = pixelsPerStud or 20,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, adornee)
end

-- A big floating sign: thick white outline board + coloured face with text.
-- `cf` LookVector points at the viewer.
local function floatingSign(parent, name, cf, w, h, title, subtitle, accent)
	local m = model(parent, name)
	local board = part(m, "Board", Vector3.new(w, h, 0.8), cf, C.white)
	local face = part(m, "Face", Vector3.new(w - 1, h - 1, 0.3), cf * CFrame.new(0, 0, -0.4), accent, { collide = false })
	local gui = surfaceGui(face, "SignGui", Enum.NormalId.Front, 25)
	label(gui, "Title", title, UDim2.new(0.94, 0, 0.56, 0), UDim2.new(0.03, 0, 0.06, 0), C.white, 4)
	if subtitle then
		label(gui, "Subtitle", subtitle, UDim2.new(0.8, 0, 0.28, 0), UDim2.new(0.1, 0, 0.64, 0), C.yellow, 3)
	end
	-- Small balloons tied to the top corners
	local colors = { C.cup, C.balloon, C.yellow }
	for side = -1, 1, 2 do
		for i = 1, 3 do
			local p = cf * Vector3.new(side * (w / 2 - 0.4) + side * (i - 2) * 1.1, h / 2 + 2.2 + (i % 2) * 0.9, 0.2)
			ball(m, "Balloon", 1.8, p, colors[i], { collide = false })
		end
	end
	m.PrimaryPart = board
	return m
end

------------------------------------------------------------------------
-- DataModel
------------------------------------------------------------------------
local game = Instance.new("DataModel")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local SoundService = game:GetService("SoundService")
-- Create the services Studio expects so the place opens cleanly
game:GetService("ServerScriptService")
game:GetService("StarterPlayer")
game:GetService("StarterGui")
game:GetService("Players")

Workspace.StreamingEnabled = true -- doc 1.5

local Map = folder(Workspace, "Map")
Map:SetAttribute("BuildPhase", 1)

------------------------------------------------------------------------
-- Lighting (doc 1.1): ClockTime 14, bright sun, soft shadows, light bloom,
-- saturation +0.15, no fog
------------------------------------------------------------------------
Lighting.ClockTime = 14
Lighting.Brightness = 3
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.35
Lighting.Technology = Enum.Technology.ShadowMap
Lighting.Ambient = Color3.fromRGB(110, 110, 120)
Lighting.OutdoorAmbient = Color3.fromRGB(165, 170, 185)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.4
Lighting.FogStart = 0
Lighting.FogEnd = 100000
new("Sky", { Name = "Sky", SunAngularSize = 14, StarCount = 0 }, Lighting)
local bloom = new("BloomEffect", { Name = "Bloom", Intensity = 0.35, Size = 20, Threshold = 1.6 }, Lighting)
local cc = new("ColorCorrectionEffect", { Name = "ColorCorrection", Saturation = 0.15, Contrast = 0.05, Brightness = 0.02 }, Lighting)

-- "Lighting presets in ServerStorage" (doc 1.6)
local presets = folder(ServerStorage, "LightingPresets")
local sunny = new("Configuration", { Name = "SunnyParty" }, presets)
sunny:SetAttribute("ClockTime", 14)
sunny:SetAttribute("Brightness", 3)
sunny:SetAttribute("ShadowSoftness", 0.35)
sunny:SetAttribute("OutdoorAmbient", Color3.fromRGB(165, 170, 185))
local b2 = bloom:Clone()
b2.Parent = sunny
local c2 = cc:Clone()
c2.Parent = sunny

------------------------------------------------------------------------
-- Audio placeholders (doc 1.1). SoundIds are left empty on purpose: pick
-- licensed tracks from the Creator Store and paste the ids in.
------------------------------------------------------------------------
local ambient = folder(SoundService, "Ambient")
for _, s in { { "LobbyMusic", 0.35 }, { "Birds", 0.25 }, { "Wind", 0.15 } } do
	local snd = new("Sound", { Name = s[1], Looped = true, Volume = s[2] }, ambient)
	snd:SetAttribute("Todo", "Set SoundId to a licensed track from the Creator Store")
end

------------------------------------------------------------------------
-- Scenery: floating island, ground layers, paths
------------------------------------------------------------------------
local Scenery = folder(Map, "Scenery")
local Island = model(Scenery, "Island")

-- Island top (radius 190) and a stepped, low-poly underside
local top = cyl(Island, "Top", 380, 6, Vector3.new(0, -3, 0), C.grass)
Island.PrimaryPart = top
cyl(Island, "Rim", 374, 5, Vector3.new(0, -8.4, 0), C.dirt)
local underside = {
	{ 340, 8, -14, C.dirt },
	{ 285, 9, -22, C.dirtDark },
	{ 215, 10, -31, C.rock },
	{ 140, 10, -40, C.dirtDark },
	{ 70, 10, -49, C.rock },
}
for i, u in underside do
	cyl(Island, "Underside" .. i, u[1], u[2], Vector3.new(0, u[3], 0), u[4], { shadow = false })
end

local Ground = model(Scenery, "Ground")
-- Match ring floor (sand), radius 104
cyl(Ground, "RingFloor", 208, 0.4, Vector3.new(0, 0, 0), C.sand) -- top 0.2
-- Inner lawn between the plaza and the ring, radius 76
cyl(Ground, "InnerLawn", 152, 0.4, Vector3.new(0, 0.2, 0), C.grass) -- top 0.4

-- Paths from the plaza to the four shop corners (diagonals)
for _, deg in { 45, 135, 225, 315 } do
	local mid = polar(84, deg, 0.45)
	local cf = facing(mid, Vector3.new(0, 0, 0))
	part(Ground, "Path_" .. deg, Vector3.new(8, 0.3, 88), cf, C.path) -- top 0.6
	-- yellow edging so the routes read from above
	for side = -1, 1, 2 do
		part(Ground, "PathEdge", Vector3.new(0.6, 0.4, 88), cf * CFrame.new(side * 4.3, 0, 0), C.yellow, { collide = false })
	end
end

------------------------------------------------------------------------
-- Spawn Plaza (centre, radius 40)
------------------------------------------------------------------------
local Plaza = folder(Map, "Plaza")
local plazaFloor = model(Plaza, "Floor")
cyl(plazaFloor, "Border", 84, 0.75, Vector3.new(0, 0.375, 0), C.yellow) -- top 0.75
cyl(plazaFloor, "Paving", 80, 0.9, Vector3.new(0, 0.45, 0), C.plaza) -- top 0.9
cyl(plazaFloor, "InnerRing", 40, 1.05, Vector3.new(0, 0.525, 0), C.yellow) -- top 1.05
cyl(plazaFloor, "InnerPaving", 37, 1.2, Vector3.new(0, 0.6, 0), C.plaza) -- top 1.2
local PLAZA_Y = 0.9 -- walking height on the plaza
local INNER_Y = 1.2 -- walking height inside the inner ring (fountain)

-- Fountain
local Fountain = model(Plaza, "Fountain")
local basin = cyl(Fountain, "Basin", 18, 1.6, Vector3.new(0, INNER_Y + 0.8, 0), C.stone)
Fountain.PrimaryPart = basin
cyl(Fountain, "Water", 16, 0.1, Vector3.new(0, INNER_Y + 1.62, 0), C.water, { collide = false, transparency = 0.1, reflectance = 0.15 })
cyl(Fountain, "Column", 2, 5, Vector3.new(0, INNER_Y + 4.1, 0), C.stone)
cyl(Fountain, "Bowl", 8, 0.8, Vector3.new(0, INNER_Y + 6.9, 0), C.stone)
cyl(Fountain, "BowlWater", 7, 0.1, Vector3.new(0, INNER_Y + 7.33, 0), C.water, { collide = false, transparency = 0.1 })
local spout = ball(Fountain, "Spout", 1.4, Vector3.new(0, INNER_Y + 7.9, 0), C.water, { collide = false })
new("ParticleEmitter", {
	Name = "Spray",
	Rate = 45,
	Lifetime = NumberRange.new(0.8, 1.2),
	Speed = NumberRange.new(9, 12),
	Acceleration = Vector3.new(0, -30, 0),
	Size = NumberSequence.new(0.45, 0.1),
	Transparency = NumberSequence.new(0.1, 0.8),
	Color = ColorSequence.new(Color3.fromHex("#E1F5FE"), C.water),
	LightInfluence = 0.4,
}, spout)
spout.Spray.SpreadAngle = roblox.Vector2.new(28, 28)

-- 8 spawn pads around the fountain, facing out toward the tables
local SpawnPads = folder(Plaza, "SpawnPads")
for i = 1, 8 do
	local deg = 22.5 + (i - 1) * 45
	local pos = polar(24, deg, PLAZA_Y + 0.3)
	local cf = lookAt(pos, pos + (pos - Vector3.new(0, pos.Y, 0)).Unit)
	local pad = part(SpawnPads, "SpawnPad_" .. i, Vector3.new(6, 0.6, 6), cf, C.yellow, { class = "SpawnLocation" })
	pad.Neutral = true
	pad.Duration = 0
	part(pad, "Trim", Vector3.new(4.4, 0.7, 4.4), cf, C.white, { collide = false })
end

-- Daily Reward altar (east side of the plaza)
do
	local m = model(Plaza, "DailyRewardAltar")
	local pos = polar(31, 90, PLAZA_Y)
	local cf = facing(pos, Vector3.new(0, 0, 0))
	local base = part(m, "Step1", Vector3.new(7, 0.8, 7), cf * CFrame.new(0, 0.4, 0), C.stone)
	m.PrimaryPart = base
	part(m, "Step2", Vector3.new(5.2, 1.2, 5.2), cf * CFrame.new(0, 1.4, 0), C.cream)
	part(m, "Top", Vector3.new(3.8, 0.4, 3.8), cf * CFrame.new(0, 2.2, 0), C.gold)
	local boxCF = cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, rad(20), 0)
	part(m, "GiftBox", Vector3.new(2.4, 2.4, 2.4), boxCF, C.cup)
	part(m, "RibbonA", Vector3.new(2.46, 2.46, 0.5), boxCF, C.yellow, { collide = false })
	part(m, "RibbonB", Vector3.new(0.5, 2.46, 2.46), boxCF, C.yellow, { collide = false })
	ball(m, "BowL", 0.9, (boxCF * CFrame.new(-0.45, 1.5, 0)).Position, C.yellow, { collide = false })
	ball(m, "BowR", 0.9, (boxCF * CFrame.new(0.45, 1.5, 0)).Position, C.yellow, { collide = false })
	local anchor = marker(m, "LabelAnchor", cf * CFrame.new(0, 6.4, 0))
	local bb = billboard(anchor, "Label", 9, 2.6, 0, 90)
	label(bb, "Title", "DAILY REWARD", UDim2.new(1, 0, 0.62, 0), nil, C.yellow, 3)
	label(bb, "Status", "Day 1 of 7", UDim2.new(1, 0, 0.38, 0), UDim2.new(0, 0, 0.62, 0), C.white, 2)
end

-- Mystery Gift pedestal (west side of the plaza)
do
	local m = model(Plaza, "GiftPedestal")
	local pos = polar(31, 270, PLAZA_Y)
	local cf = facing(pos, Vector3.new(0, 0, 0))
	local base = cylCF(m, "Pedestal", 4.4, 2.6, cf * CFrame.new(0, 1.3, 0), C.cream)
	m.PrimaryPart = base
	cylCF(m, "GlowRing", 4.8, 0.3, cf * CFrame.new(0, 2.5, 0), C.purple, { material = Enum.Material.Neon, collide = false })
	local boxCF = cf * CFrame.new(0, 3.9, 0) * CFrame.Angles(0, rad(-15), 0)
	local box = part(m, "GiftBox", Vector3.new(2.4, 2.4, 2.4), boxCF, C.purple)
	part(m, "RibbonA", Vector3.new(2.46, 2.46, 0.5), boxCF, C.gold, { collide = false })
	part(m, "RibbonB", Vector3.new(0.5, 2.46, 2.46), boxCF, C.gold, { collide = false })
	new("ParticleEmitter", {
		Name = "Sparkles",
		Rate = 6,
		Lifetime = NumberRange.new(1, 1.6),
		Speed = NumberRange.new(1, 2),
		Size = NumberSequence.new(0.35, 0),
		Color = ColorSequence.new(C.gold),
		LightEmission = 0.8,
	}, box)
	local anchor = marker(m, "LabelAnchor", cf * CFrame.new(0, 6.6, 0))
	local bb = billboard(anchor, "Label", 9, 2.6, 0, 90)
	label(bb, "Title", "MYSTERY GIFT", UDim2.new(1, 0, 0.62, 0), nil, Color3.fromHex("#D7B8FF"), 3)
	label(bb, "Timer", "Opens in 20:00", UDim2.new(1, 0, 0.38, 0), UDim2.new(0, 0, 0.62, 0), C.white, 2)
end

-- Welcome sign (south edge of the plaza, readable from both sides)
do
	local m = model(Plaza, "WelcomeSign")
	local pos = polar(35, 180, PLAZA_Y)
	local cf = facing(pos, Vector3.new(0, 0, 0))
	for side = -1, 1, 2 do
		part(m, "Post", Vector3.new(0.8, 7.6, 0.8), cf * CFrame.new(side * 7, 3.8, 0), C.woodDark)
	end
	local board = part(m, "Board", Vector3.new(16, 4.8, 0.6), cf * CFrame.new(0, 5.4, 0), C.white)
	m.PrimaryPart = board
	local faceF = part(m, "FaceFront", Vector3.new(15.2, 4, 0.1), cf * CFrame.new(0, 5.4, -0.33), C.balloon, { collide = false })
	local faceB = part(m, "FaceBack", Vector3.new(15.2, 4, 0.1), cf * CFrame.new(0, 5.4, 0.33) * CFrame.Angles(0, rad(180), 0), C.cup, { collide = false })
	for _, f in { faceF, faceB } do
		local g = surfaceGui(f, "SignGui", Enum.NormalId.Front, 30)
		label(g, "Small", "WELCOME TO PARTY PARK", UDim2.new(0.9, 0, 0.26, 0), UDim2.new(0.05, 0, 0.06, 0), C.white, 3)
		label(g, "Big", "PUFF THE CUP", UDim2.new(0.94, 0, 0.5, 0), UDim2.new(0.03, 0, 0.34, 0), C.yellow, 5)
	end
	for side = -1, 1, 2 do
		for i, col in { C.cup, C.yellow, C.balloon } do
			local p = cf * Vector3.new(side * (7 + (i - 2) * 0.9), 9.1 + (i % 2) * 0.8, 0)
			ball(m, "Balloon", 1.6, p, col, { collide = false })
		end
	end
end

------------------------------------------------------------------------
-- Lamp posts with bunting, and balloon arches over the plaza exits
------------------------------------------------------------------------
local Decor = model(Scenery, "PlazaDecor")
local BUNTING_COLORS = { C.cup, C.yellow, C.balloon, C.green, C.orange, C.pink, C.white }
local LAMP_R = 42.5
local LAMP_TOP = 8.6
local postAngles = {}
for k = 0, 15 do
	local deg = 11.25 + k * 22.5
	-- leave the north side clear so the leaderboard wall is unobstructed
	if deg ~= 11.25 and deg ~= 348.75 then
		table.insert(postAngles, deg)
	end
end
local postSet = {}
for _, deg in postAngles do
	postSet[deg] = true
	local pos = polar(LAMP_R, deg, 0)
	cyl(Decor, "LampPost", 0.5, 9, pos + Vector3.new(0, 4.5, 0), C.navy)
	cyl(Decor, "LampBase", 1.2, 0.8, pos + Vector3.new(0, 0.4, 0), C.navy)
	local lamp = ball(Decor, "Lamp", 1.4, pos + Vector3.new(0, 9.3, 0), Color3.fromHex("#FFF6D0"), { material = Enum.Material.Neon, collide = false })
	new("PointLight", { Range = 14, Brightness = 0.6, Color = Color3.fromHex("#FFE7A8") }, lamp)
end

local function crossesDiagonal(a, b)
	for _, d in { 45, 135, 225, 315 } do
		if a < d and d < b then
			return true
		end
	end
	return false
end

local flagN = 0
for _, a in postAngles do
	local b = a + 22.5
	if postSet[b] and not crossesDiagonal(a, b) then
		local pa = polar(LAMP_R, a, LAMP_TOP)
		local pb = polar(LAMP_R, b, LAMP_TOP)
		local dir = (pb - pa).Unit
		local sag = 1.1
		local mid = (pa + pb) / 2 - Vector3.new(0, sag, 0)
		-- string in two sagging segments
		for _, seg in { { pa, mid }, { mid, pb } } do
			local s, e = seg[1], seg[2]
			part(Decor, "BuntingString", Vector3.new(0.08, 0.08, (e - s).Magnitude), lookAt((s + e) / 2, e), C.white, { collide = false, shadow = false })
		end
		local count = 7
		for i = 1, count do
			local t = i / (count + 1)
			local p = pa:Lerp(pb, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
			flagN += 1
			local col = BUNTING_COLORS[(flagN - 1) % #BUNTING_COLORS + 1]
			local w, h = 1.2, 1.3
			-- Two mirrored wedges make a downward-pointing pennant
			for side = -1, 1, 2 do
				local centre = p + dir * (side * w / 4) - Vector3.new(0, h / 2, 0)
				local zAxis = dir * -side -- wedge "back" (full-height edge) toward the pennant's centre line
				part(Decor, "Flag", Vector3.new(0.05, h, w / 2), frameYZ(centre, -UP, zAxis), col, { class = "WedgePart", collide = false, shadow = false })
			end
		end
	end
end

-- Balloon arches where the shop paths leave the plaza
local ARCH_COLORS = { C.cup, C.white, C.balloon, C.yellow }
for _, deg in { 45, 135, 225, 315 } do
	local arch = model(Decor, "BalloonArch_" .. deg)
	local base = polar(45, deg, 0)
	local radial = (base - Vector3.new(0, 0, 0)).Unit
	local across = UP:Cross(radial).Unit
	local R = 6.6
	local n = 17
	for i = 0, n - 1 do
		local a = math.pi * i / (n - 1)
		local p = base + across * (R * math.cos(a)) + UP * (R * math.sin(a) + 0.9)
		ball(arch, "Balloon", 1.8, p, ARCH_COLORS[i % #ARCH_COLORS + 1], { collide = false })
	end
	-- weighted feet
	for side = -1, 1, 2 do
		local foot = base + across * (side * R)
		cyl(arch, "Weight", 1.4, 0.8, foot + Vector3.new(0, 0.4, 0), C.navy)
	end
end

------------------------------------------------------------------------
-- Leaderboard wall (north edge of the plaza), static placeholder boards
------------------------------------------------------------------------
do
	local Wall = model(Map, "LeaderboardWall")
	local origin = Vector3.new(0, 0, -47)
	local cf = lookAt(origin, origin + Vector3.new(0, 0, 1)) -- faces the plaza (south)
	local base = part(Wall, "Base", Vector3.new(66, 1.2, 6), cf * CFrame.new(0, 0.6, 0.5), C.stone)
	Wall.PrimaryPart = base
	part(Wall, "Backing", Vector3.new(64, 24, 1.4), cf * CFrame.new(0, 13, 1.6), C.navy)

	local function board(name, title, subtitle, x, w, h, accent)
		local m = model(Wall, name)
		local y = 1.2 + 2.2 + h / 2
		local frame = part(m, "Frame", Vector3.new(w + 1.2, h + 1.2, 0.8), cf * CFrame.new(x, y, 0.6), accent)
		m.PrimaryPart = frame
		local b = part(m, "Board", Vector3.new(w, h, 0.4), cf * CFrame.new(x, y, 0.1), C.white)
		local g = surfaceGui(b, "BoardGui", Enum.NormalId.Front, 20)
		local panel = new("Frame", { Name = "Panel", Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8), BackgroundColor3 = C.navy }, g)
		corner(panel, 18)
		label(panel, "Title", title, UDim2.new(0.92, 0, 0.13, 0), UDim2.new(0.04, 0, 0.02, 0), accent, 4)
		label(panel, "Subtitle", subtitle, UDim2.new(0.6, 0, 0.06, 0), UDim2.new(0.2, 0, 0.15, 0), C.white, 0)
		local list = new("Frame", { Name = "List", Size = UDim2.new(0.92, 0, 0.75, 0), Position = UDim2.new(0.04, 0, 0.23, 0), BackgroundTransparency = 1 }, panel)
		new("UIListLayout", { Padding = UDim.new(0.01, 0), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local medal = { C.gold, C.silver, Color3.fromHex("#E0915A") }
		for r = 1, 10 do
			local row = new("Frame", {
				Name = string.format("Row%02d", r),
				LayoutOrder = r,
				Size = UDim2.new(1, 0, 0.09, 0),
				BackgroundColor3 = r <= 3 and medal[r] or Color3.fromHex("#2C3E73"),
				BackgroundTransparency = r <= 3 and 0.2 or 0,
			}, list)
			corner(row, 8)
			label(row, "Rank", "#" .. r, UDim2.new(0.16, 0, 0.8, 0), UDim2.new(0.02, 0, 0.1, 0), C.white, 2)
			label(row, "PlayerName", "—", UDim2.new(0.56, 0, 0.7, 0), UDim2.new(0.2, 0, 0.15, 0), C.white, 0)
			label(row, "Value", "0", UDim2.new(0.2, 0, 0.7, 0), UDim2.new(0.78, 0, 0.15, 0), C.yellow, 2)
		end
		return m
	end

	board("WeeklyWins", "WEEKLY WINS", "Resets Monday", -21.5, 16, 17, Color3.fromHex("#4FC3F7"))
	board("MostWins", "MOST WINS", "All-time", 0, 22, 20, C.gold)
	board("Streaks", "WIN STREAK", "Best current streak", 21.5, 16, 17, C.orange)

	-- Topper sign and trophy
	local topper = part(Wall, "Topper", Vector3.new(26, 4, 0.8), cf * CFrame.new(0, 28.2, 0.6), C.cup)
	local tg = surfaceGui(topper, "TopperGui", Enum.NormalId.Front, 20)
	label(tg, "Title", "LEADERBOARDS", UDim2.new(0.94, 0, 0.84, 0), UDim2.new(0.03, 0, 0.08, 0), C.white, 4)
	local t0 = cf * CFrame.new(0, 30.2, 0.6)
	cylCF(Wall, "TrophyBase", 3.4, 0.8, t0 * CFrame.new(0, 0.4, 0), C.gold, { reflectance = 0.25 })
	cylCF(Wall, "TrophyStem", 0.9, 1.6, t0 * CFrame.new(0, 1.6, 0), C.gold, { reflectance = 0.25 })
	cylCF(Wall, "TrophyCup", 3.2, 2.4, t0 * CFrame.new(0, 3.6, 0), C.gold, { reflectance = 0.25 })
	for side = -1, 1, 2 do
		ball(Wall, "TrophyHandle", 1.2, (t0 * CFrame.new(side * 1.9, 3.8, 0)).Position, C.gold, { reflectance = 0.25 })
	end
end

------------------------------------------------------------------------
-- Match tables (doc 1.3): 16 identical tables every 22.5 deg at radius 90
------------------------------------------------------------------------
local Tables = folder(Map, "Tables")
local TABLE_R = 90
local TOP_Y = 3.5 -- tabletop surface height
local HALF = 6 -- track is 12 studs long
local SEAT_X = 9.4 -- stool centre distance from the table centre

local function buildCup(parent, cf)
	-- Upside-down party cup: white rim on the table, ribbed red body, narrow base up
	local cup = model(parent, "Cup")
	local layers = {
		{ "Rim", 1.76, 0.14, C.white },
		{ "Body", 1.6, 0.6, C.cup },
		{ "Rib1", 1.64, 0.08, C.cupDark },
		{ "Mid", 1.48, 0.55, C.cup },
		{ "Rib2", 1.52, 0.08, C.cupDark },
		{ "Upper", 1.36, 0.5, C.cup },
		{ "Base", 1.26, 0.08, C.cupDark },
	}
	local y = 0
	for _, l in layers do
		local p = cylCF(cup, l[1], l[2], l[3], cf * CFrame.new(0, y + l[3] / 2, 0), l[4], { collide = false })
		if l[1] == "Body" then
			cup.PrimaryPart = p
		end
		y += l[3]
	end
	cup.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return cup
end

local function buildStool(parent, name, cf)
	-- Default chair skin: plain wooden stool. The Seat itself is the cushion.
	local seat = part(parent, name, Vector3.new(2.2, 0.5, 2.2), cf, C.wood, { class = "Seat" })
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(seat, "Leg", Vector3.new(0.3, 1.5, 0.3), cf * CFrame.new(sx * 0.75, -1.0, sz * 0.75), C.woodDark)
		end
	end
	return seat
end

local function buildTable(index, deg)
	local centre = polar(TABLE_R, deg, 0)
	local a = rad(deg)
	local tangent = Vector3.new(math.cos(a), 0, math.sin(a))
	-- Local frame: X = long axis (A at -X, B at +X), Y = up, +Z = toward the plaza
	local T = CFrame.fromMatrix(centre, tangent, UP)

	local m = model(Tables, string.format("Table_%02d", index))
	m:SetAttribute("TableId", index)
	m:SetAttribute("Prize", 300)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local track = part(m, "Track", Vector3.new(12, 0.6, 4), T * CFrame.new(0, TOP_Y - 0.3, 0), C.wood)
	m.PrimaryPart = track

	local decor = model(m, "Decor")
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(decor, "Leg", Vector3.new(0.6, TOP_Y - 0.6, 0.6), T * CFrame.new(sx * 5.2, (TOP_Y - 0.6) / 2, sz * 1.5), C.woodDark)
		end
	end
	for sz = -1, 1, 2 do
		part(decor, "Lip", Vector3.new(12, 0.3, 0.25), T * CFrame.new(0, TOP_Y + 0.15, sz * 1.875), C.woodDark)
	end

	-- Red-and-white danger strips across the last 1.5 studs at each end
	for _, e in { { "EdgeA", -1 }, { "EdgeB", 1 } } do
		local sx = e[2]
		local strip = part(m, e[1], Vector3.new(1.5, 0.05, 3.5), T * CFrame.new(sx * (HALF - 0.75), TOP_Y + 0.025, 0), C.cup, { collide = false })
		for _, off in { 0.45, -0.15 } do
			part(strip, "Stripe", Vector3.new(0.3, 0.1, 3.5), T * CFrame.new(sx * (HALF - 0.75 + off), TOP_Y + 0.05, 0), C.white, { collide = false })
		end
		-- Soft grass landing patch where the cup falls
		part(decor, "FallZone" .. string.sub(e[1], -1), Vector3.new(2.3, 0.1, 4.6), T * CFrame.new(sx * (HALF + 1.15), 0.25, 0), C.grassLight, { collide = false, shadow = false })
	end

	buildCup(m, T * CFrame.new(0, TOP_Y, 0))

	-- Seats face each other along the track
	local seatY = 1.75
	buildStool(m, "Seat_A", lookAt(T * Vector3.new(-SEAT_X, seatY, 0), T * Vector3.new(0, seatY, 0)))
	buildStool(m, "Seat_B", lookAt(T * Vector3.new(SEAT_X, seatY, 0), T * Vector3.new(0, seatY, 0)))

	-- Match camera: table side, 14 studs out (plaza side), 6 studs above the top
	local camPos = T * Vector3.new(0, TOP_Y + 6, 14)
	marker(m, "CameraAnchor", lookAt(camPos, T * Vector3.new(0, TOP_Y + 0.6, 0)))

	-- Floating "0/2 Players / Win $300" label (Bomb Chip style)
	local bbPart = marker(m, "Billboard", T * CFrame.new(0, TOP_Y + 7, 0))
	local bb = billboard(bbPart, "Label", 9, 3.4, 0, 110)
	label(bb, "Players", "0/2 Players", UDim2.new(1, 0, 0.55, 0), nil, C.white, 3)
	label(bb, "Prize", "Win $300", UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), Color3.fromHex("#7CFF6B"), 3)

	-- Where Quick Play drops a player before seating them
	marker(m, "QuickPlayAnchor", T * CFrame.new(0, 3, 5))
	return m
end

for i = 1, 16 do
	buildTable(i, 11.25 + (i - 1) * 22.5)
end

------------------------------------------------------------------------
-- Spectator stands (radius ~120), four arcs facing the tables
------------------------------------------------------------------------
local Spectators = folder(Map, "Spectators")
local TIER_COLORS = { C.cup, C.yellow, C.balloon }
for _, mid in { 0, 90, 180, 270 } do
	local stand = model(Spectators, "Stand_" .. ({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[mid])
	for s = -2, 2 do
		local deg = mid + s * 10
		for k = 0, 2 do
			local h = 1.5 * (k + 1)
			local r = 116 + k * 4
			local pos = polar(r, deg, h / 2)
			local cf = facing(pos, Vector3.new(0, 0, 0))
			part(stand, "Riser", Vector3.new(21.5, h, 4), cf, C.cream)
			part(stand, "Bench", Vector3.new(21.5, 0.3, 3.4), cf * CFrame.new(0, h / 2 + 0.15, -0.2), TIER_COLORS[k + 1])
		end
		local railPos = polar(126.2, deg, 6.4)
		part(stand, "Rail", Vector3.new(21.5, 0.3, 0.3), facing(railPos, Vector3.new(0, 0, 0)), C.white)
		for side = -1, 1, 2 do
			part(stand, "RailPost", Vector3.new(0.3, 1.9, 0.3), facing(railPos, Vector3.new(0, 0, 0)) * CFrame.new(side * 10.4, -0.95, 0), C.white)
		end
	end
end

------------------------------------------------------------------------
-- Shop corners at radius 150 on the diagonals
------------------------------------------------------------------------
local Shops = folder(Map, "Shops")

local function cornerFrame(deg)
	local c = polar(150, deg, 0)
	return lookAt(c, Vector3.new(0, 0, 0)) -- LookVector toward the plaza
end

local function cornerFloor(parent, cf, accent)
	cylCF(parent, "FloorBorder", 50, 0.45, cf * CFrame.new(0, 0.225, 0), accent) -- top 0.45
	cylCF(parent, "Floor", 47, 0.6, cf * CFrame.new(0, 0.3, 0), C.cream) -- top 0.6
end

-- Pedestal with a rarity glow ring. Returns the frame at the top surface.
local function pedestal(parent, name, cf, height, rarity)
	local m = model(parent, name)
	local base = cylCF(m, "Pedestal", 4.4, height, cf * CFrame.new(0, height / 2, 0), C.white)
	m.PrimaryPart = base
	cylCF(m, "Glow", 4.9, 0.3, cf * CFrame.new(0, height - 0.1, 0), RARITY[rarity], { material = Enum.Material.Neon, collide = false })
	cylCF(m, "GlowBase", 5.0, 0.3, cf * CFrame.new(0, 0.3, 0), RARITY[rarity], { material = Enum.Material.Neon, collide = false })
	m:SetAttribute("Rarity", rarity)
	return m, cf * CFrame.new(0, height + 0.05, 0)
end

local function itemLabel(parent, cf, title, sub, rarity, y)
	local anchor = marker(parent, "LabelAnchor", cf * CFrame.new(0, y, 0))
	local bb = billboard(anchor, "Label", 7, 2.2, 0, 55)
	label(bb, "Name", title, UDim2.new(1, 0, 0.55, 0), nil, C.white, 2.5)
	label(bb, "Info", sub, UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), RARITY[rarity], 2.5)
end

-- Two rows of six display spots, front row lower. Yields (index, frame, height).
local function displayGrid(cf)
	local spots = {}
	for row = 0, 1 do
		for col = 0, 5 do
			local x = 15 - col * 6 -- item 1 on the left as seen from the plaza
			local z = row == 0 and -3 or 5
			table.insert(spots, { cf * CFrame.new(x, 0.6, z), row == 0 and 2 or 3.4 })
		end
	end
	return spots
end

-- Chair Row (north-east): first 12 chair skins from doc 4.2
local CHAIRS = {
	{ "Wooden Stool", "Common", "Free", "stool" },
	{ "Picnic Bench Seat", "Common", "500 Cash", "picnic" },
	{ "Beanbag", "Uncommon", "1,500 Cash", "beanbag" },
	{ "Gummy Seat", "Uncommon", "2,500 Cash", "gummy" },
	{ "Cloud Puff", "Rare", "8,000 Cash", "cloud" },
	{ "Lawn Chair", "Rare", "8,000 Cash", "lawn" },
	{ "Mini Throne", "Epic", "25,000 Cash", "throne" },
	{ "Racing Seat", "Epic", "25,000 Cash", "racing" },
	{ "Candy Swing", "Epic", "30,000 Cash", "swing" },
	{ "Gold Stool", "Legendary", "99 Robux", "goldstool" },
	{ "Rocket Seat", "Legendary", "149 Robux", "rocket" },
	{ "Pizza Slice Seat", "Legendary", "149 Robux", "pizza" },
}

-- Simple chair: seat, four legs and an optional back. cf = floor frame,
-- LookVector = the way a sitter would face.
local function basicChair(m, cf, o)
	local seatH = o.seatH or 1.6
	local seatSize = o.seatSize or Vector3.new(2.2, 0.4, 2.2)
	local opt = { material = o.material, transparency = o.transparency, reflectance = o.reflectance }
	local seat
	if o.round then
		seat = cylCF(m, "Seat", seatSize.X, seatSize.Y, cf * CFrame.new(0, seatH, 0), o.seat, opt)
	else
		seat = part(m, "Seat", seatSize, cf * CFrame.new(0, seatH, 0), o.seat, opt)
	end
	local lx, lz = seatSize.X / 2 - 0.3, seatSize.Z / 2 - 0.3
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(m, "Leg", Vector3.new(0.28, seatH - 0.2, 0.28), cf * CFrame.new(sx * lx, (seatH - 0.2) / 2, sz * lz), o.legs or o.seat, opt)
		end
	end
	if o.backH then
		part(m, "Back", Vector3.new(seatSize.X, o.backH, 0.3), cf * CFrame.new(0, seatH + 0.2 + o.backH / 2, seatSize.Z / 2 - 0.15), o.back or o.seat, opt)
	end
	return seat
end

local CHAIR_BUILDERS = {
	stool = function(m, cf)
		basicChair(m, cf, { seat = C.wood, legs = C.woodDark, round = true })
	end,
	picnic = function(m, cf)
		basicChair(m, cf, { seat = C.cup, legs = C.wood, seatSize = Vector3.new(3, 0.4, 1.8) })
		for _, q in { { -0.75, -0.45 }, { 0.75, 0.45 } } do
			part(m, "Check", Vector3.new(1.5, 0.42, 0.9), cf * CFrame.new(q[1], 1.6, q[2]), C.white)
		end
	end,
	beanbag = function(m, cf)
		ball(m, "Bag", 2.8, (cf * CFrame.new(0, 1.2, 0)).Position, C.purple)
		ball(m, "BagBack", 2.2, (cf * CFrame.new(0, 2.2, 0.8)).Position, C.purple)
	end,
	gummy = function(m, cf)
		basicChair(m, cf, { seat = Color3.fromHex("#4BE08A"), backH = 2, transparency = 0.35 })
	end,
	cloud = function(m, cf)
		for _, p in { { -0.6, 1.2, 0 }, { 0.6, 1.2, 0 }, { 0, 1.3, -0.4 }, { 0, 2.5, 0.8 }, { -0.8, 2.2, 0.7 }, { 0.8, 2.2, 0.7 } } do
			ball(m, "Puff", 1.9, (cf * CFrame.new(p[1], p[2], p[3])).Position, C.cloud)
		end
	end,
	lawn = function(m, cf)
		basicChair(m, cf, { seat = C.balloon, legs = C.silver })
		for i = 0, 3 do
			part(m, "Slat", Vector3.new(2.2, 0.55, 0.3), cf * CFrame.new(0, 2.1 + i * 0.55, 0.95), i % 2 == 0 and C.balloon or C.white)
		end
	end,
	throne = function(m, cf)
		basicChair(m, cf, { seat = Color3.fromHex("#7B2CBF"), legs = C.gold, backH = 3.2 })
		part(m, "Frame", Vector3.new(2.6, 3.6, 0.2), cf * CFrame.new(0, 3.6, 1.12), C.gold, { reflectance = 0.2 })
		for side = -1, 1, 2 do
			part(m, "Arm", Vector3.new(0.3, 0.5, 2), cf * CFrame.new(side * 1.15, 2.2, 0), C.gold, { reflectance = 0.2 })
		end
		ball(m, "Jewel", 0.7, (cf * CFrame.new(0, 5.5, 1.1)).Position, C.cup)
	end,
	racing = function(m, cf)
		basicChair(m, cf, { seat = C.cup, legs = C.black, backH = 3, back = C.black })
		part(m, "Stripe", Vector3.new(0.5, 3, 0.32), cf * CFrame.new(0, 3.3, 0.94), C.white)
		for side = -1, 1, 2 do
			part(m, "Bolster", Vector3.new(0.4, 0.6, 2), cf * CFrame.new(side * 1.1, 2, 0), C.cup)
		end
	end,
	swing = function(m, cf)
		for side = -1, 1, 2 do
			part(m, "Post", Vector3.new(0.3, 4.6, 0.3), cf * CFrame.new(side * 1.6, 2.3, 0), C.pink)
			part(m, "Rope", Vector3.new(0.1, 3, 0.1), cf * CFrame.new(side * 1, 3, 0), C.white)
		end
		part(m, "TopBar", Vector3.new(3.5, 0.3, 0.3), cf * CFrame.new(0, 4.6, 0), C.white)
		part(m, "Seat", Vector3.new(2.4, 0.35, 1.4), cf * CFrame.new(0, 1.5, 0), C.pink)
	end,
	goldstool = function(m, cf)
		local s = basicChair(m, cf, { seat = C.gold, round = true, reflectance = 0.35 })
		new("ParticleEmitter", { Name = "Sparkles", Rate = 5, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(1), Size = NumberSequence.new(0.3, 0), Color = ColorSequence.new(C.gold), LightEmission = 1 }, s)
	end,
	rocket = function(m, cf)
		basicChair(m, cf, { seat = C.white, legs = C.silver, backH = 2.6, back = C.white })
		ball(m, "Nose", 1.6, (cf * CFrame.new(0, 4.9, 0.95)).Position, C.cup)
		for side = -1, 1, 2 do
			part(m, "Fin", Vector3.new(0.2, 1.4, 1.4), cf * CFrame.new(side * 1.25, 2.5, 0.9), C.cup)
		end
		ball(m, "Flame", 1.1, (cf * CFrame.new(0, 0.55, 0)).Position, C.orange, { material = Enum.Material.Neon, collide = false })
	end,
	pizza = function(m, cf)
		basicChair(m, cf, { seat = C.yellow, legs = C.woodDark, backH = 2.6, back = Color3.fromHex("#E0A050") })
		for _, p in { { -0.55, 3.2 }, { 0.5, 2.6 }, { 0.2, 3.9 } } do
			local c = cf * CFrame.new(p[1], p[2], 0.75) * CFrame.Angles(0, rad(90), 0)
			cylCF(m, "Pepperoni", 0.7, 0.1, c * CFrame.Angles(0, 0, rad(90)), C.cupDark)
		end
	end,
}

do
	local cf = cornerFrame(45)
	local shop = model(Shops, "ChairRow")
	cornerFloor(shop, cf, C.cup)
	local spots = displayGrid(cf)
	for i, chair in CHAIRS do
		local spot = spots[i]
		local ped, topCF = pedestal(shop, "Display_" .. string.format("%02d", i), spot[1], spot[2], chair[2])
		ped:SetAttribute("SkinName", chair[1])
		local item = model(ped, "Item")
		CHAIR_BUILDERS[chair[4]](item, topCF)
		itemLabel(ped, topCF, chair[1], chair[3], chair[2], 6.2)
	end
	floatingSign(shop, "ShopSign", cf * CFrame.new(0, 17, 14), 26, 8, "CHAIR SHOP", "Restock in 4:59", C.cup)
end

-- Balloon Boutique (south-east): balloon skins on mannequin hands (doc 4.3)
local BALLOONS = {
	{ "Classic Blue", "Common", "#1E6FE8" },
	{ "Party Red", "Common", "#E53935" },
	{ "Polka Dot", "Uncommon", "#FF6F91", "dots" },
	{ "Stripe Candy", "Uncommon", "#FFB3DE", "stripes" },
	{ "Smiley", "Rare", "#FFD23F", "smiley" },
	{ "Galaxy", "Rare", "#1B1446", "stars" },
	{ "Shiny Chrome", "Epic", "#D9DEE6", "chrome" },
	{ "Gummy Bear", "Epic", "#FF9F1C", "gummy" },
	{ "Watermelon", "Epic", "#3DBE4A", "melon" },
	{ "Lava", "Legendary", "#3A0D06", "lava" },
	{ "Rainbow Swirl", "Legendary", "#B06CFF", "rainbow" },
	{ "Golden", "Exclusive", "#FFC83D", "gold" },
}

local BR = 1.6 -- balloon radius on display

-- Point on the balloon surface: x, y across the front face (local -Z faces the viewer)
local function surface(bcf, x, y, out)
	local z = math.sqrt(math.max(BR * BR - x * x - y * y, 0))
	return (bcf * CFrame.new(x, y, -z + (out or 0))).Position
end

local function balloonOnHand(m, cf, spec)
	local color = Color3.fromHex(spec[3])
	cylCF(m, "Arm", 0.8, 2.2, cf * CFrame.new(0, 1.1, 0), C.white)
	part(m, "Fist", Vector3.new(1.2, 1, 1.1), cf * CFrame.new(0, 2.6, 0), C.white)
	ball(m, "Knot", 0.5, (cf * CFrame.new(0, 3.2, 0)).Position, color)
	cylCF(m, "Neck", 0.35, 0.7, cf * CFrame.new(0, 3.5, 0), color)
	local bcf = cf * CFrame.new(0, 3.8 + BR, 0)
	local style = spec[4]
	local opt = {}
	if style == "chrome" then
		opt.reflectance = 0.55
	elseif style == "gummy" then
		opt.transparency = 0.3
	elseif style == "gold" then
		opt.reflectance = 0.35
	end
	local b = ball(m, "Balloon", BR * 2, bcf.Position, color, opt)

	local function band(y, col, vertical, yaw)
		local d = 2 * math.sqrt(math.max(BR * BR - y * y, 0)) + 0.06
		local frame = bcf * CFrame.new(0, y, 0)
		if vertical then
			frame = bcf * CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(90), 0, 0)
		end
		cylCF(m, "Band", d, 0.26, frame, col, { collide = false })
	end

	if style == "dots" then
		for _, p in { { -0.8, 0.6 }, { 0.5, 0.9 }, { 0.9, -0.2 }, { -0.2, -0.1 }, { -0.9, -0.7 }, { 0.3, -0.9 }, { 0, 1.35 } } do
			ball(m, "Dot", 0.5, surface(bcf, p[1], p[2], 0.08), C.white, { collide = false })
		end
	elseif style == "stripes" then
		for _, y in { -0.8, 0, 0.8 } do
			band(y, C.white)
		end
	elseif style == "smiley" then
		for side = -1, 1, 2 do
			ball(m, "Eye", 0.36, surface(bcf, side * 0.45, 0.4, 0.05), C.black, { collide = false })
		end
		for i = -2, 2 do
			local x = i * 0.28
			ball(m, "Smile", 0.22, surface(bcf, x, -0.35 - 0.12 * (2 - math.abs(i)) * 0.9, 0.05), C.black, { collide = false })
		end
	elseif style == "stars" then
		for _, p in { { -0.7, 0.7 }, { 0.6, 0.9 }, { 0.9, 0 }, { -0.1, 0.2 }, { -1, -0.4 }, { 0.4, -0.7 }, { -0.4, -1 }, { 0.1, 1.3 } } do
			ball(m, "Star", 0.2, surface(bcf, p[1], p[2], 0.04), C.white, { material = Enum.Material.Neon, collide = false })
		end
	elseif style == "melon" then
		band(0, Color3.fromHex("#1E7A2B"), true, 0)
		band(0, Color3.fromHex("#1E7A2B"), true, 90)
	elseif style == "lava" then
		for _, p in { { -0.6, 0.5 }, { 0.5, 0.8 }, { 0.8, -0.3 }, { -0.1, 0 }, { -0.8, -0.6 }, { 0.3, -0.9 } } do
			ball(m, "Crack", 0.4, surface(bcf, p[1], p[2], 0.05), C.orange, { material = Enum.Material.Neon, collide = false })
		end
		new("ParticleEmitter", { Name = "Sparks", Rate = 8, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 3), Size = NumberSequence.new(0.2, 0), Color = ColorSequence.new(C.orange), LightEmission = 1 }, b)
	elseif style == "rainbow" then
		local cols = { "#FF3B3B", "#FF9A1F", "#FFE03B", "#43C94B", "#2F8BFF" }
		for i, hex in cols do
			band(-1.1 + (i - 1) * 0.55, Color3.fromHex(hex))
		end
	elseif style == "gold" then
		new("ParticleEmitter", { Name = "Sparkles", Rate = 6, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(1), Size = NumberSequence.new(0.3, 0), Color = ColorSequence.new(C.white), LightEmission = 1 }, b)
	end
end

do
	local cf = cornerFrame(135)
	local shop = model(Shops, "BalloonBoutique")
	cornerFloor(shop, cf, C.balloon)
	local spots = displayGrid(cf)
	for i, spec in BALLOONS do
		local spot = spots[i]
		local ped, topCF = pedestal(shop, "Display_" .. string.format("%02d", i), spot[1], spot[2], spec[2])
		ped:SetAttribute("SkinName", spec[1])
		local item = model(ped, "Item")
		balloonOnHand(item, topCF, spec)
		itemLabel(ped, topCF, spec[1], spec[2], spec[2], 8.2)
	end
	floatingSign(shop, "ShopSign", cf * CFrame.new(0, 18, 14), 30, 8, "BALLOON BOUTIQUE", "Restock in 4:59", C.balloon)
end

-- Effects Stage (south-west): previews Win Effects when you step on the pad
do
	local cf = cornerFrame(225)
	local shop = model(Shops, "EffectsStage")
	cornerFloor(shop, cf, C.purple)
	local stageH = 2.4
	local stage = part(shop, "Stage", Vector3.new(26, stageH, 13), cf * CFrame.new(0, stageH / 2, 3.5), Color3.fromHex("#6A3FB5"))
	shop.PrimaryPart = stage
	part(shop, "StageTop", Vector3.new(26.4, 0.2, 13.4), cf * CFrame.new(0, stageH + 0.1, 3.5), C.cream)
	-- three steps up the front
	for i = 1, 3 do
		local h = stageH * i / 3
		part(shop, "Step", Vector3.new(10, h, 1.4), cf * CFrame.new(0, h / 2, -3 - (4 - i) * 1.4 + 1.4), C.cream)
	end
	part(shop, "Backdrop", Vector3.new(26, 12, 1), cf * CFrame.new(0, stageH + 6, 9.5), C.navy)
	for side = -1, 1, 2 do
		part(shop, "Curtain", Vector3.new(3.4, 12, 1.2), cf * CFrame.new(side * 11.6, stageH + 6, 8.6), C.curtain)
		-- spotlight rigs at the front corners
		local rig = cf * CFrame.new(side * 12, 0, -5)
		part(shop, "LightPole", Vector3.new(0.5, 11, 0.5), rig * CFrame.new(0, 5.5, 0), C.navy)
		local head = part(shop, "LightHead", Vector3.new(1.4, 1.4, 1.4), rig * CFrame.new(0, 11.2, 0), C.yellow, { material = Enum.Material.Neon, collide = false })
		new("SpotLight", { Brightness = 2, Range = 24, Angle = 50, Face = Enum.NormalId.Back, Color = Color3.fromHex("#FFF0C0") }, head)
	end
	for i, col in { C.yellow, C.pink, C.water, C.gold, C.white } do
		ball(shop, "Star", 0.9, (cf * CFrame.new(-8 + i * 2.7, stageH + 9 + (i % 2), 8.9)).Position, col, { material = Enum.Material.Neon, collide = false })
	end
	local pad = cylCF(shop, "PreviewPad", 6, 0.2, cf * CFrame.new(0, stageH + 0.25, 3), C.yellow, { material = Enum.Material.Neon })
	local fx = new("ParticleEmitter", {
		Name = "PreviewEffect",
		Enabled = false, -- Phase 5 drives this
		Rate = 40,
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(10, 16),
		Acceleration = Vector3.new(0, -18, 0),
		Size = NumberSequence.new(0.35),
		Color = ColorSequence.new(C.cup, C.balloon),
	}, pad)
	fx.SpreadAngle = roblox.Vector2.new(35, 35)
	floatingSign(shop, "ShopSign", cf * CFrame.new(0, 22, 14), 26, 8, "WIN EFFECTS", "New effects in 4:59", C.purple)
end

------------------------------------------------------------------------
-- VIP Deck (north-west): raised gold-trim deck with a view of the ring
------------------------------------------------------------------------
do
	local cf = cornerFrame(315)
	local vip = model(Map, "VIPDeck")
	local deckH = 5
	local deck = part(vip, "Deck", Vector3.new(34, deckH, 26), cf * CFrame.new(0, deckH / 2, 2), C.woodDark)
	vip.PrimaryPart = deck
	part(vip, "DeckTop", Vector3.new(34.2, 0.2, 26.2), cf * CFrame.new(0, deckH + 0.1, 2), C.wood)
	-- gold trim around the top edge
	for _, t in { { 0, -11, 34.6, 0.6 }, { 0, 15, 34.6, 0.6 } } do
		part(vip, "Trim", Vector3.new(t[3], 0.5, t[4]), cf * CFrame.new(t[1], deckH + 0.1, t[2]), C.gold, { reflectance = 0.2 })
	end
	for side = -1, 1, 2 do
		part(vip, "Trim", Vector3.new(0.6, 0.5, 26.6), cf * CFrame.new(side * 17, deckH + 0.1, 2), C.gold, { reflectance = 0.2 })
	end
	-- railings, with a gap at the front for the stairs
	local function rail(x0, z0, x1, z1)
		local a = cf * Vector3.new(x0, deckH + 2.6, z0)
		local b = cf * Vector3.new(x1, deckH + 2.6, z1)
		part(vip, "Rail", Vector3.new(0.3, 0.3, (b - a).Magnitude), lookAt((a + b) / 2, b), C.gold, { reflectance = 0.2 })
		local n = math.floor((b - a).Magnitude / 4)
		for i = 0, n do
			local p = a:Lerp(b, i / n) - Vector3.new(0, 1.3, 0)
			part(vip, "Baluster", Vector3.new(0.3, 2.6, 0.3), CFrame.new(p), C.gold, { reflectance = 0.2 })
		end
	end
	rail(-16.6, -10.6, -4.6, -10.6)
	rail(4.6, -10.6, 16.6, -10.6)
	rail(-16.6, -10.6, -16.6, 14.6)
	rail(16.6, -10.6, 16.6, 14.6)
	rail(-16.6, 14.6, 16.6, 14.6)
	-- stairs down toward the plaza with a red carpet
	local steps = 6
	for i = 1, steps do
		local h = deckH * i / steps
		local z = -11 - (steps - i + 0.5) * 1.4
		part(vip, "Stair", Vector3.new(8, h, 1.4), cf * CFrame.new(0, h / 2, z), C.cream)
		part(vip, "Carpet", Vector3.new(4, 0.06, 1.4), cf * CFrame.new(0, h + 0.03, z), C.curtain, { collide = false })
	end
	part(vip, "Carpet", Vector3.new(4, 0.06, 10), cf * CFrame.new(0, deckH + 0.23, -5.5), C.curtain, { collide = false })
	-- the VIP pass gate at the top of the stairs (Phase 6 opens it for VIPs)
	local gateCF = cf * CFrame.new(0, deckH, -10.4)
	for side = -1, 1, 2 do
		part(vip, "GatePost", Vector3.new(1, 8, 1), gateCF * CFrame.new(side * 4.6, 4, 0), C.gold, { reflectance = 0.25 })
		ball(vip, "GateBall", 1.4, (gateCF * CFrame.new(side * 4.6, 8.6, 0)).Position, C.gold, { reflectance = 0.25 })
	end
	part(vip, "GateBeam", Vector3.new(10.2, 1.2, 1), gateCF * CFrame.new(0, 7.6, 0), C.gold, { reflectance = 0.25 })
	local gate = part(vip, "VIPGate", Vector3.new(8.2, 6.4, 0.3), gateCF * CFrame.new(0, 3.2, 0), C.gold, { transparency = 0.45, material = Enum.Material.Neon })
	gate:SetAttribute("Note", "Blocks non-VIP players; Phase 6 makes it passable for VIP pass owners")
	local beam = vip:FindFirstChild("GateBeam")
	local g = surfaceGui(beam, "GateGui", Enum.NormalId.Front, 30)
	label(g, "Text", "VIP ONLY", UDim2.new(0.9, 0, 0.9, 0), UDim2.new(0.05, 0, 0.05, 0), C.white, 3)
	-- lounge furniture
	local loungeCF = cf * CFrame.new(0, deckH + 0.2, 0)
	for _, s in { { -10, 8, 0 }, { 10, 8, 0 }, { 0, 11, 0 } } do
		local sCF = loungeCF * CFrame.new(s[1], 0, s[2])
		part(vip, "SofaBase", Vector3.new(7, 1.4, 3), sCF * CFrame.new(0, 0.7, 0), C.purple)
		part(vip, "SofaBack", Vector3.new(7, 2, 0.8), sCF * CFrame.new(0, 1.8, 1.1), C.purple)
		for side = -1, 1, 2 do
			part(vip, "SofaArm", Vector3.new(0.8, 1.9, 3), sCF * CFrame.new(side * 3.5, 0.95, 0), C.purple)
		end
	end
	for _, x in { -6, 6 } do
		local uCF = loungeCF * CFrame.new(x, 0, 3)
		cylCF(vip, "UmbrellaPole", 0.3, 7, uCF * CFrame.new(0, 3.5, 0), C.white)
		cylCF(vip, "Umbrella", 7, 0.4, uCF * CFrame.new(0, 7, 0), C.gold)
		cylCF(vip, "UmbrellaTop", 4.5, 0.4, uCF * CFrame.new(0, 7.4, 0), C.white)
		cylCF(vip, "SideTable", 2.2, 0.2, uCF * CFrame.new(0, 2.4, 0), C.white)
		cylCF(vip, "SideTableLeg", 0.4, 2.3, uCF * CFrame.new(0, 1.15, 0), C.white)
	end
	-- VIP Gold Chair on show
	local _, topCF = pedestal(vip, "VIPChairDisplay", loungeCF * CFrame.new(0, 0, 3), 1.5, "Exclusive")
	local chairModel = model(vip, "VIPGoldChair")
	basicChair(chairModel, topCF, { seat = C.gold, backH = 2.8, reflectance = 0.35 })
	floatingSign(vip, "VIPSign", cf * CFrame.new(0, 21, 16), 22, 7, "VIP DECK", "VIP members only", C.gold)
end

------------------------------------------------------------------------
-- Island edge: fence, invisible safety wall, trees, clouds
------------------------------------------------------------------------
local Edge = model(Scenery, "IslandEdge")
local FENCE_R = 185
local SEGMENTS = 64
for i = 0, SEGMENTS - 1 do
	local a0 = 360 * i / SEGMENTS
	local a1 = 360 * (i + 1) / SEGMENTS
	local p0 = polar(FENCE_R, a0, 0)
	local p1 = polar(FENCE_R, a1, 0)
	local len = (p1 - p0).Magnitude
	part(Edge, "FencePost", Vector3.new(0.7, 3.4, 0.7), facing(p0 + Vector3.new(0, 1.7, 0), Vector3.new(0, 1.7, 0)), C.woodDark)
	for _, y in { 1.2, 2.6 } do
		local a = p0 + Vector3.new(0, y, 0)
		local b = p1 + Vector3.new(0, y, 0)
		part(Edge, "FenceRail", Vector3.new(0.25, 0.4, len), lookAt((a + b) / 2, b), C.cream)
	end
	-- invisible wall so nobody can jump the low fence
	local bp0 = polar(FENCE_R + 1.5, a0, 0)
	local bp1 = polar(FENCE_R + 1.5, a1, 0)
	local barrier = part(Edge, "EdgeBarrier", Vector3.new(1, 60, (bp1 - bp0).Magnitude + 1), lookAt((bp0 + bp1) / 2 + Vector3.new(0, 30, 0), bp1 + Vector3.new(0, 30, 0)), C.white, { transparency = 1, shadow = false })
	barrier.CanQuery = false
end

local Trees = model(Scenery, "Trees")
local function tree(pos, scale)
	local s = scale or 1
	cyl(Trees, "Trunk", 1.2 * s, 5 * s, pos + Vector3.new(0, 2.5 * s, 0), C.trunk)
	part(Trees, "Leaves", Vector3.new(5.5, 5.5, 5.5) * s, CFrame.new(pos + Vector3.new(0, 6.6 * s, 0)) * CFrame.Angles(rad(25), rad(40), rad(15)), C.leaf)
	part(Trees, "LeavesTop", Vector3.new(3.8, 3.8, 3.8) * s, CFrame.new(pos + Vector3.new(0.4 * s, 9.2 * s, -0.3 * s)) * CFrame.Angles(rad(-20), rad(10), rad(30)), C.leafLight)
end
-- Clusters behind each stand, near the island edge
for _, mid in { 0, 90, 180, 270 } do
	for i, o in { { -16, 142 }, { -6, 168 }, { 5, 150 }, { 15, 170 }, { 22, 140 } } do
		tree(polar(o[2], mid + o[1], 0), 0.9 + (i % 3) * 0.15)
	end
end
-- A few small trees on the inner lawn (doc allows trees in the sightline)
for _, deg in { 90, 180, 270 } do
	tree(polar(60, deg, 0.4), 0.8)
end

local Clouds = model(Scenery, "Clouds")
-- Cloud skirt around and below the island rim
for i = 0, 23 do
	local deg = i * 15 + 4
	local r = 186 + (i % 3) * 6
	local y = -7 - (i % 4) * 2.5
	for j, o in { { 0, 0, 14 }, { 6, 2, 10 }, { -6, 1.5, 11 } } do
		local p = polar(r, deg + o[1] * 0.3, y + o[2]) + (polar(1, deg, 0) * (j * 2))
		ball(Clouds, "Puff", o[3], p, C.cloud, { collide = false, shadow = false })
	end
end
-- Floating clouds in the sky around the island
for i = 0, 9 do
	local deg = i * 36 + 10
	local r = 280 + (i % 3) * 40
	local y = 25 + (i % 4) * 12
	local base = polar(r, deg, y)
	local side = UP:Cross(base.Unit).Unit
	for j, o in { { 0, 0, 22 }, { 12, -2, 16 }, { -12, -3, 15 }, { 5, 6, 14 } } do
		ball(Clouds, "SkyPuff", o[3], base + side * o[1] + Vector3.new(0, o[2], 0), C.cloud, { collide = false, shadow = false })
	end
end

------------------------------------------------------------------------
-- Guidance (doc 1.4): chevron template + a static preview trail
------------------------------------------------------------------------
local Assets = folder(ReplicatedStorage, "Assets")

local function chevron(parent, cf)
	local m = model(parent, "FloorChevron")
	local L, alpha = 2.6, rad(40)
	local apexZ = -L * math.cos(alpha) / 2
	local root
	for _, s in { -1, 1 } do
		local dir = Vector3.new(math.sin(s * alpha), 0, math.cos(s * alpha))
		local centre = Vector3.new(0, 0, apexZ) + dir * (L / 2)
		local arm = part(m, "Arm", Vector3.new(0.7, 0.08, L), cf * CFrame.new(centre) * CFrame.Angles(0, s * alpha, 0), C.white, { collide = false, shadow = false })
		arm.CanQuery = false
		root = root or arm
	end
	m.PrimaryPart = root
	return m
end

-- Template the client will clone and fade in Phase 2+
chevron(Assets, CFrame.new(0, 0, 0))

-- Static preview from the plaza toward Table_09 (south-south-east); remove once the client spawns them
local Guidance = folder(Map, "Guidance")
local preview = folder(Guidance, "ChevronPreview")
local startP = polar(46, 191.25, 0.45)
local endP = polar(74, 191.25, 0.45)
for i = 0, 6 do
	local p = startP:Lerp(endP, i / 6)
	chevron(preview, lookAt(p, endP + (endP - startP).Unit * 10))
end

------------------------------------------------------------------------
-- Write the place and (optionally) a preview dump
------------------------------------------------------------------------
local parts, byFolder = 0, {}
for _, d in Workspace:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	end
end
for _, f in Map:GetChildren() do
	local n = 0
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	byFolder[f.Name] = n
end

fs.writeFile(OUT_PATH, roblox.serializePlace(game))
print(string.format("Wrote %s with %d parts", OUT_PATH, parts))
for k, v in byFolder do
	print(string.format("  %-16s %5d parts", k, v))
end

if PREVIEW_PATH then
	local out = { parts = {}, guis = {} }
	local function vec(v)
		return { v.X, v.Y, v.Z }
	end
	local function hex(c)
		return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") then
			local shape = "Block"
			if d.ClassName == "WedgePart" then
				shape = "Wedge"
			elseif d.Shape == Enum.PartType.Ball then
				shape = "Ball"
			elseif d.Shape == Enum.PartType.Cylinder then
				shape = "Cylinder"
			end
			table.insert(out.parts, {
				n = d.Name,
				s = shape,
				size = vec(d.Size),
				p = vec(d.CFrame.Position),
				x = vec(d.CFrame.XVector),
				y = vec(d.CFrame.YVector),
				z = vec(d.CFrame.ZVector),
				c = hex(d.Color),
				t = d.Transparency,
				neon = d.Material == Enum.Material.Neon,
			})
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			local texts = {}
			for _, t in d:GetDescendants() do
				if t:IsA("TextLabel") then
					table.insert(texts, { t.Text, hex(t.TextColor3) })
				end
			end
			local host = d.Parent
			local bg
			local panel = d:FindFirstChild("Panel")
			if panel then
				bg = hex(panel.BackgroundColor3)
			end
			table.insert(out.guis, {
				kind = d.ClassName,
				face = d:IsA("SurfaceGui") and d.Face.Name or nil,
				size = vec(host.Size),
				p = vec(host.CFrame.Position),
				x = vec(host.CFrame.XVector),
				y = vec(host.CFrame.YVector),
				z = vec(host.CFrame.ZVector),
				bw = d:IsA("BillboardGui") and d.Size.X.Scale or nil,
				bh = d:IsA("BillboardGui") and d.Size.Y.Scale or nil,
				off = d:IsA("BillboardGui") and d.StudsOffset.Y or nil,
				hostColor = hex(host.Color),
				bg = bg,
				texts = texts,
			})
		end
	end
	fs.writeFile(PREVIEW_PATH, serde.encode("json", out))
	print("Wrote preview data to " .. PREVIEW_PATH)
end
