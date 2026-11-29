--!nocheck
--[[
	Puff the Cup — Phase 1 map builder ("Party Park"), v2

	Classic stud look: every block part is Plastic with Studs on top and
	Inlets underneath (Roblox's defaults for parts made from code). Round
	parts (cylinders, balls) stay smooth. Soft, hazy daylight.

	Runs with Lune 0.10 (https://github.com/lune-org/lune), not inside Studio:

		lune run build_map.luau <out.rbxl> [preview.json]

	Conventions
	  * 1 unit = 1 stud. The plaza centre is world origin (0, 0, 0).
	  * North is -Z, east is +X. Compass degrees: 0 = north, 90 = east.
	  * Phase 1 rule: no gameplay, UI or shop logic. The only script is a
	    cosmetic one that adds Roblox's soft sky clouds at runtime.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Instance = roblox.Instance
local Enum = roblox.Enum
local Vector3 = roblox.Vector3
local Vector2 = roblox.Vector2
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
local ORIGIN = Vector3.new(0, 0, 0)

-- Deterministic pseudo-random numbers so every build comes out identical
local seed = 1129
local function rand()
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end
local function randRange(a, b)
	return a + (b - a) * rand()
end
local function pick(list)
	return list[math.floor(rand() * #list) + 1]
end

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
-- Palette (doc section 1.1, softened a touch, plus supporting shades)
------------------------------------------------------------------------
local hex = Color3.fromHex
local C = {
	grass = { hex("#5CD94A"), hex("#57D145"), hex("#61DC50") },
	pave = { hex("#A2B0D3"), hex("#9CABD0"), hex("#96A5CB") },
	paveLight = { hex("#BCC7E2"), hex("#B5C1DE") },
	paveEdge = hex("#7C8AB0"),
	wood = hex("#D97A2B"),
	woodDark = hex("#A85A1E"),
	cup = hex("#E53935"),
	cupDark = hex("#B71C1C"),
	balloon = hex("#1E6FE8"),
	cream = hex("#FFF3D6"),
	yellow = hex("#FFD23F"),
	white = hex("#F3F5FA"),
	pureWhite = hex("#FFFFFF"),
	black = hex("#1B1B1B"),
	navy = hex("#1B2A55"),
	stone = hex("#DDE3EF"),
	dirt = hex("#9A6440"),
	dirtDark = hex("#7C4F33"),
	rock = hex("#86766A"),
	rockDark = hex("#6D5F56"),
	water = hex("#4FC3F7"),
	gold = hex("#FFC83D"),
	purple = hex("#9B5DE5"),
	pink = hex("#FF7EB6"),
	orange = hex("#FF9A1F"),
	green = hex("#43C94B"),
	silver = hex("#C9D1DB"),
	trunk = hex("#8A5530"),
	trunkDark = hex("#6B4022"),
	leaf = { hex("#3DB43A"), hex("#4AC243"), hex("#58CF4B") },
	leafDark = hex("#2E9430"),
	curtain = hex("#C62828"),
	cloud = hex("#FFFFFF"),
}

-- Rarity colours (doc section 4.1)
local RARITY = {
	Common = hex("#B0B7C0"),
	Uncommon = hex("#43C94B"),
	Rare = hex("#2F8BFF"),
	Epic = hex("#A45CFF"),
	Legendary = hex("#FF9A1F"),
	Exclusive = hex("#FF4FD8"), -- rainbow shimmer is a Phase 4 effect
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

-- Anchored part. Blocks get the classic stud look: Plastic, studs on top and
-- inlets underneath. opt: class, shape, material, transparency, reflectance,
-- collide (bool), shadow (bool), smooth (bool)
local function part(parent, name, size, cf, color, opt)
	opt = opt or {}
	local p = Instance.new(opt.class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	local studded = not (opt.smooth or opt.shape or opt.material or opt.transparency or opt.class == "WedgePart")
	if studded then
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
	else
		p.Material = opt.material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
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

-- Thin straight piece between two points (strings, rails, angled legs)
local function beam(parent, name, a, b, thickness, color, opt)
	return part(parent, name, Vector3.new(thickness, thickness, (b - a).Magnitude), lookAt((a + b) / 2, b), color, opt)
end

-- Compass position on the ground: 0 deg = north (-Z), 90 deg = east (+X)
local function polar(r, deg, y)
	local a = rad(deg)
	return Vector3.new(r * math.sin(a), y or 0, -r * math.cos(a))
end

local function compassOf(x, z)
	local d = math.deg(math.atan2(x, -z))
	return d < 0 and d + 360 or d
end

local function angleDiff(a, b)
	local d = math.abs(a - b) % 360
	return d > 180 and 360 - d or d
end

-- Frame at `pos` whose LookVector points horizontally at `target`
local function facing(pos, target)
	return lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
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
		TextColor3 = color or C.pureWhite,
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

-- Big floating text that always faces the camera (shop titles)
local function floatingText(parent, name, pos, w, h, title, subtitle, titleColor)
	local anchor = marker(parent, name, CFrame.new(pos))
	local bb = billboard(anchor, "Label", w, h, 0, 320)
	label(bb, "Title", title, UDim2.new(1, 0, subtitle and 0.6 or 1, 0), nil, titleColor, 4)
	if subtitle then
		label(bb, "Subtitle", subtitle, UDim2.new(0.8, 0, 0.38, 0), UDim2.new(0.1, 0, 0.62, 0), C.pureWhite, 3)
	end
	return anchor
end

------------------------------------------------------------------------
-- DataModel
------------------------------------------------------------------------
local game = Instance.new("DataModel")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local SoundService = game:GetService("SoundService")
game:GetService("StarterPlayer")
game:GetService("StarterGui")
game:GetService("Players")

Workspace.StreamingEnabled = true -- doc 1.5

local Map = folder(Workspace, "Map")
Map:SetAttribute("BuildPhase", 1)
Map:SetAttribute("Style", "Classic studs v2")

------------------------------------------------------------------------
-- Lighting: soft, hazy daylight that is easy on the eyes
------------------------------------------------------------------------
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.ExposureCompensation = -0.1
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.6
Lighting.Technology = Enum.Technology.ShadowMap
Lighting.Ambient = Color3.fromRGB(105, 110, 125)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 158, 178)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 0.3
Lighting.FogStart = 0
Lighting.FogEnd = 100000
new("Sky", { Name = "Sky", SunAngularSize = 12, StarCount = 0 }, Lighting)
local atmosphere = new("Atmosphere", {
	Name = "Atmosphere",
	Density = 0.27,
	Offset = 0.2,
	Color = Color3.fromRGB(214, 228, 255),
	Decay = Color3.fromRGB(150, 175, 220),
	Glare = 0,
	Haze = 0.8,
}, Lighting)
local bloom = new("BloomEffect", { Name = "Bloom", Intensity = 0.15, Size = 24, Threshold = 2 }, Lighting)
local cc = new("ColorCorrectionEffect", {
	Name = "ColorCorrection",
	Saturation = 0.08,
	Contrast = -0.02,
	Brightness = 0,
	TintColor = Color3.fromRGB(255, 251, 245),
}, Lighting)

-- "Lighting presets in ServerStorage" (doc 1.6)
local presets = folder(ServerStorage, "LightingPresets")
local soft = new("Configuration", { Name = "SoftDay" }, presets)
soft:SetAttribute("ClockTime", 14)
soft:SetAttribute("Brightness", 2)
soft:SetAttribute("ExposureCompensation", -0.1)
soft:SetAttribute("ShadowSoftness", 0.6)
soft:SetAttribute("OutdoorAmbient", Color3.fromRGB(150, 158, 178))
for _, fx in { atmosphere, bloom, cc } do
	fx:Clone().Parent = soft
end

-- Soft volumetric clouds live on Terrain, so a tiny cosmetic script adds them
local skySetup = new("Script", { Name = "SkySetup" }, ServerScriptService)
skySetup.Source = [[
-- Cosmetic only (Phase 1): Roblox's soft volumetric clouds, like the thumbnails.
local terrain = workspace:WaitForChild("Terrain")
if not terrain:FindFirstChildOfClass("Clouds") then
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.5
	clouds.Density = 0.5
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = terrain
end
]]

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
-- Ground: studded grass tiles, a dirt cliff and a stepped floating rock
------------------------------------------------------------------------
local Scenery = folder(Map, "Scenery")
local Island = folder(Scenery, "Island")
local GrassTiles = folder(Island, "Grass")
local Cliff = folder(Island, "Cliff")
local Underside = folder(Island, "Underside")

local GRASS_CELL = 12
local ISLAND_R = 191 -- grass tile centres sit within this radius (192 leaves lone nubs on the axes)
local PAVE_TOP = 0.6 -- walking height on the paved plaza

-- The paved plaza is an octagon: |x|, |z| <= 104 and |x| + |z| <= 152.
-- This test is conservative, so a grass tile it says is covered really is.
local function underPaving(x, z)
	local ax, az = math.abs(x), math.abs(z)
	return ax <= 100 and az <= 100 and ax + az <= 140
end

local grassCells = {}
local function cellKey(i, j)
	return i .. "," .. j
end
local GN = math.ceil(ISLAND_R / GRASS_CELL) + 1
for i = -GN, GN do
	for j = -GN, GN do
		local x, z = i * GRASS_CELL, j * GRASS_CELL
		if math.sqrt(x * x + z * z) <= ISLAND_R then
			grassCells[cellKey(i, j)] = true
		end
	end
end
for i = -GN, GN do
	for j = -GN, GN do
		if grassCells[cellKey(i, j)] then
			local x, z = i * GRASS_CELL, j * GRASS_CELL
			local h = GRASS_CELL / 2
			local col = pick(C.grass)
			local covered = underPaving(x - h, z - h) and underPaving(x + h, z - h) and underPaving(x - h, z + h) and underPaving(x + h, z + h)
			if not covered then
				part(GrassTiles, "Grass", Vector3.new(GRASS_CELL, 2, GRASS_CELL), CFrame.new(x, -1, z), col)
			end
			local edge = not (grassCells[cellKey(i + 1, j)] and grassCells[cellKey(i - 1, j)] and grassCells[cellKey(i, j + 1)] and grassCells[cellKey(i, j - 1)])
			if edge then
				part(Cliff, "Dirt", Vector3.new(GRASS_CELL, 7, GRASS_CELL), CFrame.new(x, -5.5, z), (i + j) % 2 == 0 and C.dirt or C.dirtDark)
			end
		end
	end
end

-- Stepped rock underneath: rings of blocks that shrink toward the bottom
local UNDERSIDE = {
	{ cell = 16, R = 180, inner = 118, top = -2, h = 9, cols = { C.dirt, C.dirtDark } },
	{ cell = 20, R = 152, inner = 92, top = -11, h = 9, cols = { C.dirtDark, C.rock } },
	{ cell = 20, R = 122, inner = 60, top = -20, h = 10, cols = { C.rock, C.rockDark } },
	{ cell = 20, R = 88, inner = 28, top = -30, h = 10, cols = { C.rockDark, C.rock } },
	{ cell = 24, R = 54, inner = 0, top = -40, h = 9, cols = { C.rock, C.dirtDark } },
	{ cell = 24, R = 26, inner = 0, top = -49, h = 8, cols = { C.rockDark } },
}
for _, layer in UNDERSIDE do
	local n = math.ceil(layer.R / layer.cell) + 1
	for i = -n, n do
		for j = -n, n do
			local x, z = i * layer.cell, j * layer.cell
			local r = math.sqrt(x * x + z * z)
			if r <= layer.R and r >= layer.inner then
				-- a little height jitter makes the rock look chiselled
				local extra = math.floor(rand() * 3)
				local h = layer.h + extra
				part(Underside, "Rock", Vector3.new(layer.cell, h, layer.cell), CFrame.new(x, layer.top - h / 2, z), pick(layer.cols))
			end
		end
	end
end

------------------------------------------------------------------------
-- The paved plaza: one big studded octagon holding the spawn, the fountain
-- and the ring of match tables
------------------------------------------------------------------------
local Plaza = folder(Map, "Plaza")
local PlazaFloor = folder(Plaza, "Floor")
local PAVE_CELL = 8
for i = -13, 12 do
	for j = -13, 12 do
		local x = (i + 0.5) * PAVE_CELL
		local z = (j + 0.5) * PAVE_CELL
		local ax, az = math.abs(x), math.abs(z)
		if ax <= 100 and az <= 100 and ax + az <= 148 then
			local r = math.sqrt(x * x + z * z)
			local col
			if ax >= 96 or az >= 96 or ax + az >= 140 then
				col = C.paveEdge
			elseif r > 36 and r <= 44 then
				col = C.yellow
			elseif r <= 36 then
				col = pick(C.paveLight)
			else
				col = pick(C.pave)
			end
			part(PlazaFloor, "Tile", Vector3.new(PAVE_CELL, 0.8, PAVE_CELL), CFrame.new(x, PAVE_TOP - 0.4, z), col)
		end
	end
end

-- Short paved paths from the plaza's corners out to the four corner zones
local Paths = folder(Scenery, "Paths")
for _, deg in { 45, 135, 225, 315 } do
	local cf = lookAt(polar(118, deg, 0), ORIGIN) -- local -Z points at the plaza
	for row = 0, 7 do
		for col = 0, 1 do
			local x = -2.5 + col * 5
			local z = -17.5 + row * 5
			part(Paths, "PathTile", Vector3.new(5, 0.75, 5), cf * CFrame.new(x, PAVE_TOP - 0.05 - 0.375, z), pick(C.pave))
		end
	end
end

------------------------------------------------------------------------
-- Spawn area: fountain, spawn pads, Daily Reward altar, Mystery Gift
------------------------------------------------------------------------
-- Fountain with a giant upside-down party cup in the middle
do
	local F = model(Plaza, "Fountain")
	local fy = PAVE_TOP
	local basin = cyl(F, "Basin", 20, 1.8, Vector3.new(0, fy + 0.9, 0), C.stone)
	F.PrimaryPart = basin
	cyl(F, "Water", 18, 0.1, Vector3.new(0, fy + 1.85, 0), C.water, { collide = false, transparency = 0.1, reflectance = 0.1 })
	part(F, "Pedestal", Vector3.new(4, 3, 4), CFrame.new(0, fy + 3.3, 0), C.stone)
	-- thin bands of slowly shrinking width give a smooth party-cup taper
	local layers = {
		{ "CupRim", 6.7, 0.5, C.white },
		{ "CupBand1", 6.3, 0.9, C.cup },
		{ "CupRib1", 6.4, 0.22, C.cupDark },
		{ "CupBand2", 6.15, 0.9, C.cup },
		{ "CupRib2", 6.25, 0.22, C.cupDark },
		{ "CupBand3", 6.0, 1.1, C.cup },
		{ "CupBand4", 5.75, 1.1, C.cup },
		{ "CupBand5", 5.5, 1.1, C.cup },
		{ "CupBand6", 5.25, 1.1, C.cup },
		{ "CupBase", 5.0, 0.35, C.cupDark },
	}
	local y = fy + 4.8
	for _, l in layers do
		cyl(F, l[1], l[2], l[3], Vector3.new(0, y + l[3] / 2, 0), l[4])
		y += l[3]
	end
	local spout = ball(F, "Spout", 1.6, Vector3.new(0, y + 0.4, 0), C.water, { collide = false })
	local spray = new("ParticleEmitter", {
		Name = "Spray",
		Rate = 45,
		Lifetime = NumberRange.new(0.9, 1.3),
		Speed = NumberRange.new(10, 13),
		Acceleration = Vector3.new(0, -30, 0),
		Size = NumberSequence.new(0.5, 0.15),
		Transparency = NumberSequence.new(0.1, 0.8),
		Color = ColorSequence.new(hex("#E1F5FE"), C.water),
		LightInfluence = 0.4,
	}, spout)
	spray.SpreadAngle = Vector2.new(30, 30)
	-- balloons tied to the cup
	local tie = Vector3.new(0, y, 0)
	for _, b in { { -2.4, 15.5, 0.8, C.balloon }, { 2, 16.8, -1.2, C.cup }, { 0.3, 18.2, 1.8, C.yellow } } do
		local bp = Vector3.new(b[1], fy + b[2], b[3])
		ball(F, "Balloon", 2.6, bp, b[4], { collide = false })
		beam(F, "String", tie, bp - Vector3.new(0, 1.3, 0), 0.08, C.pureWhite, { collide = false, shadow = false, smooth = true })
	end
end

-- 8 spawn pads around the fountain, facing out toward the tables
local SpawnPads = folder(Plaza, "SpawnPads")
for i = 1, 8 do
	local deg = 22.5 + (i - 1) * 45
	local pos = polar(24, deg, PAVE_TOP + 0.3)
	local cf = lookAt(pos, pos + (pos - Vector3.new(0, pos.Y, 0)).Unit)
	local pad = part(SpawnPads, "SpawnPad_" .. i, Vector3.new(6, 0.6, 6), cf, C.yellow, { class = "SpawnLocation" })
	pad.Neutral = true
	pad.Duration = 0
	part(pad, "Trim", Vector3.new(4, 0.7, 4), cf, C.white, { collide = false })
end

-- Daily Reward altar (east side of the spawn)
do
	local m = model(Plaza, "DailyRewardAltar")
	local pos = polar(31, 90, PAVE_TOP)
	local cf = facing(pos, ORIGIN)
	local base = part(m, "Step1", Vector3.new(7, 0.8, 7), cf * CFrame.new(0, 0.4, 0), C.stone)
	m.PrimaryPart = base
	part(m, "Step2", Vector3.new(5.2, 1.2, 5.2), cf * CFrame.new(0, 1.4, 0), C.white)
	part(m, "Top", Vector3.new(3.8, 0.4, 3.8), cf * CFrame.new(0, 2.2, 0), C.gold)
	local boxCF = cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, rad(20), 0)
	part(m, "GiftBox", Vector3.new(2.4, 2.4, 2.4), boxCF, C.cup)
	part(m, "RibbonA", Vector3.new(2.5, 2.5, 0.5), boxCF, C.yellow, { collide = false })
	part(m, "RibbonB", Vector3.new(0.5, 2.5, 2.5), boxCF, C.yellow, { collide = false })
	ball(m, "BowL", 0.9, (boxCF * CFrame.new(-0.45, 1.55, 0)).Position, C.yellow, { collide = false })
	ball(m, "BowR", 0.9, (boxCF * CFrame.new(0.45, 1.55, 0)).Position, C.yellow, { collide = false })
	local anchor = marker(m, "LabelAnchor", cf * CFrame.new(0, 6.6, 0))
	local bb = billboard(anchor, "Label", 9, 2.6, 0, 90)
	label(bb, "Title", "Daily Reward", UDim2.new(1, 0, 0.62, 0), nil, C.yellow, 3)
	label(bb, "Status", "Day 1 of 7", UDim2.new(1, 0, 0.38, 0), UDim2.new(0, 0, 0.62, 0), C.pureWhite, 2)
end

-- Mystery Gift pedestal (west side of the spawn)
do
	local m = model(Plaza, "GiftPedestal")
	local pos = polar(31, 270, PAVE_TOP)
	local cf = facing(pos, ORIGIN)
	local base = part(m, "Pedestal", Vector3.new(4.4, 2.4, 4.4), cf * CFrame.new(0, 1.2, 0), C.white)
	m.PrimaryPart = base
	part(m, "Glow", Vector3.new(4.7, 0.35, 4.7), cf * CFrame.new(0, 2.15, 0), C.purple, { material = Enum.Material.Neon, collide = false })
	local boxCF = cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, rad(-15), 0)
	local box = part(m, "GiftBox", Vector3.new(2.4, 2.4, 2.4), boxCF, C.purple)
	part(m, "RibbonA", Vector3.new(2.5, 2.5, 0.5), boxCF, C.gold, { collide = false })
	part(m, "RibbonB", Vector3.new(0.5, 2.5, 2.5), boxCF, C.gold, { collide = false })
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
	label(bb, "Title", "Mystery Gift", UDim2.new(1, 0, 0.62, 0), nil, hex("#D7B8FF"), 3)
	label(bb, "Timer", "Opens in 20:00", UDim2.new(1, 0, 0.38, 0), UDim2.new(0, 0, 0.62, 0), C.pureWhite, 2)
end

-- Blocky lamp posts on the plaza's eight corners
do
	local Lamps = folder(Plaza, "Lamps")
	for _, p in { { 98, 44 }, { 44, 98 }, { -44, 98 }, { -98, 44 }, { -98, -44 }, { -44, -98 }, { 44, -98 }, { 98, -44 } } do
		local base = Vector3.new(p[1], PAVE_TOP, p[2])
		local m = model(Lamps, "Lamp")
		local post = part(m, "Post", Vector3.new(1, 10, 1), CFrame.new(base + Vector3.new(0, 5, 0)), C.navy)
		m.PrimaryPart = post
		part(m, "Foot", Vector3.new(2.2, 1, 2.2), CFrame.new(base + Vector3.new(0, 0.5, 0)), C.navy)
		part(m, "Cage", Vector3.new(2, 2.2, 2), CFrame.new(base + Vector3.new(0, 11.1, 0)), C.navy)
		local glow = part(m, "Glow", Vector3.new(2.1, 1.6, 1.4), CFrame.new(base + Vector3.new(0, 11.1, 0)), hex("#FFF2C2"), { material = Enum.Material.Neon, collide = false })
		part(m, "GlowX", Vector3.new(1.4, 1.6, 2.1), CFrame.new(base + Vector3.new(0, 11.1, 0)), hex("#FFF2C2"), { material = Enum.Material.Neon, collide = false })
		part(m, "Cap", Vector3.new(2.6, 0.6, 2.6), CFrame.new(base + Vector3.new(0, 12.5, 0)), C.navy)
		new("PointLight", { Range = 16, Brightness = 0.5, Color = hex("#FFE7A8") }, glow)
	end
end

------------------------------------------------------------------------
-- Leaderboards (north edge of the spawn): three boards on posts
------------------------------------------------------------------------
do
	local Wall = model(Map, "LeaderboardWall")
	local origin = Vector3.new(0, PAVE_TOP, -50)
	local cf = lookAt(origin, origin + Vector3.new(0, 0, 1)) -- faces the spawn (south)
	local base = part(Wall, "Base", Vector3.new(66, 1, 6), cf * CFrame.new(0, 0.5, 0.8), C.stone)
	Wall.PrimaryPart = base

	local function board(name, title, subtitle, x, w, h, accent)
		local m = model(Wall, name)
		local bottom = 4.4
		local y = bottom + h / 2
		for side = -1, 1, 2 do
			part(m, "Post", Vector3.new(1.4, bottom + h, 1.4), cf * CFrame.new(x + side * (w / 2 - 1.2), (bottom + h) / 2, 1.3), accent)
		end
		local frame = part(m, "Frame", Vector3.new(w + 1.6, h + 1.6, 1), cf * CFrame.new(x, y, 0.6), accent)
		m.PrimaryPart = frame
		local b = part(m, "Board", Vector3.new(w, h, 0.4), cf * CFrame.new(x, y, 0), C.white)
		local g = surfaceGui(b, "BoardGui", Enum.NormalId.Front, 20)
		local panel = new("Frame", { Name = "Panel", Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8), BackgroundColor3 = C.navy }, g)
		corner(panel, 18)
		label(panel, "Title", title, UDim2.new(0.92, 0, 0.13, 0), UDim2.new(0.04, 0, 0.02, 0), accent, 4)
		label(panel, "Subtitle", subtitle, UDim2.new(0.6, 0, 0.06, 0), UDim2.new(0.2, 0, 0.15, 0), C.pureWhite, 0)
		local list = new("Frame", { Name = "List", Size = UDim2.new(0.92, 0, 0.75, 0), Position = UDim2.new(0.04, 0, 0.23, 0), BackgroundTransparency = 1 }, panel)
		new("UIListLayout", { Padding = UDim.new(0.01, 0), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local medal = { C.gold, C.silver, hex("#E0915A") }
		for r = 1, 10 do
			local row = new("Frame", {
				Name = string.format("Row%02d", r),
				LayoutOrder = r,
				Size = UDim2.new(1, 0, 0.09, 0),
				BackgroundColor3 = r <= 3 and medal[r] or hex("#2C3E73"),
				BackgroundTransparency = r <= 3 and 0.2 or 0,
			}, list)
			corner(row, 8)
			label(row, "Rank", "#" .. r, UDim2.new(0.16, 0, 0.8, 0), UDim2.new(0.02, 0, 0.1, 0), C.pureWhite, 2)
			label(row, "PlayerName", "—", UDim2.new(0.56, 0, 0.7, 0), UDim2.new(0.2, 0, 0.15, 0), C.pureWhite, 0)
			label(row, "Value", "0", UDim2.new(0.2, 0, 0.7, 0), UDim2.new(0.78, 0, 0.15, 0), C.yellow, 2)
		end
		return m
	end

	board("WeeklyWins", "WEEKLY WINS", "Resets Monday", -21.5, 16, 17, hex("#4FC3F7"))
	board("MostWins", "MOST WINS", "All-time", 0, 22, 20, C.gold)
	board("Streaks", "WIN STREAK", "Best current streak", 21.5, 16, 17, C.orange)

	-- trophy on top of the middle board
	local t0 = cf * CFrame.new(0, 4.4 + 20 + 0.8, 0.6)
	part(Wall, "TrophyBase", Vector3.new(3.4, 0.8, 3.4), t0 * CFrame.new(0, 0.4, 0), C.gold)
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
local TOP_Y = 3.5 -- tabletop surface height above world zero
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
	-- Default chair skin: a chunky wooden stool. The Seat itself is the top.
	local seat = part(parent, name, Vector3.new(2.4, 0.6, 2.4), cf, C.wood, { class = "Seat" })
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(seat, "Leg", Vector3.new(0.45, 1.5, 0.45), cf * CFrame.new(sx * 0.8, -1.0, sz * 0.8), C.woodDark)
		end
	end
	return seat
end

local function buildTable(index, deg)
	local centre = polar(TABLE_R, deg, 0)
	local a = rad(deg)
	local tangent = Vector3.new(math.cos(a), 0, math.sin(a))
	-- Local frame: X = long axis (A at -X, B at +X), Y = up, +Z = toward the spawn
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
			part(decor, "Leg", Vector3.new(0.8, TOP_Y - 0.6, 0.8), T * CFrame.new(sx * 5.1, (TOP_Y - 0.6) / 2, sz * 1.45), C.woodDark)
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
		-- Soft grass mat where the cup lands
		part(decor, "FallZone" .. string.sub(e[1], -1), Vector3.new(2.3, 0.1, 4.6), T * CFrame.new(sx * (HALF + 1.15), PAVE_TOP + 0.05, 0), C.grass[1], { collide = false, shadow = false })
	end

	buildCup(m, T * CFrame.new(0, TOP_Y, 0))

	-- Seats face each other along the track
	local seatY = 1.75
	buildStool(m, "Seat_A", lookAt(T * Vector3.new(-SEAT_X, seatY, 0), T * Vector3.new(0, seatY, 0)))
	buildStool(m, "Seat_B", lookAt(T * Vector3.new(SEAT_X, seatY, 0), T * Vector3.new(0, seatY, 0)))

	-- Match camera: table side, 14 studs out (spawn side), 6 studs above the top
	local camPos = T * Vector3.new(0, TOP_Y + 6, 14)
	marker(m, "CameraAnchor", lookAt(camPos, T * Vector3.new(0, TOP_Y + 0.6, 0)))

	-- Floating "0/2 Players / Win $300" label
	local bbPart = marker(m, "Billboard", T * CFrame.new(0, TOP_Y + 7, 0))
	local bb = billboard(bbPart, "Label", 9, 3.4, 0, 110)
	label(bb, "Players", "0/2 Players", UDim2.new(1, 0, 0.55, 0), nil, C.pureWhite, 3)
	label(bb, "Prize", "Win $300", UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), hex("#7CFF6B"), 3)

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
			local cf = facing(pos, ORIGIN)
			part(stand, "Riser", Vector3.new(21.5, h, 4), cf, C.white)
			part(stand, "Bench", Vector3.new(21.5, 0.4, 3.4), cf * CFrame.new(0, h / 2 + 0.2, -0.2), TIER_COLORS[k + 1])
		end
		local railPos = polar(126.2, deg, 6.4)
		part(stand, "Rail", Vector3.new(21.5, 0.4, 0.4), facing(railPos, ORIGIN), C.white)
		for side = -1, 1, 2 do
			part(stand, "RailPost", Vector3.new(0.4, 1.9, 0.4), facing(railPos, ORIGIN) * CFrame.new(side * 10.4, -0.95, 0), C.white)
		end
	end
	-- pennant flags at both ends
	for _, side in { -1, 1 } do
		local base = polar(128, mid + side * 27, 0)
		part(stand, "FlagPole", Vector3.new(0.6, 12, 0.6), CFrame.new(base + Vector3.new(0, 6, 0)), C.white)
		local fcf = facing(base + Vector3.new(0, 10.5, 0), ORIGIN) * CFrame.new(1.8, 0, 0)
		part(stand, "Flag", Vector3.new(3.2, 2.2, 0.2), fcf, side < 0 and C.cup or C.balloon)
		part(stand, "FlagTip", Vector3.new(0.8, 0.8, 0.8), CFrame.new(base + Vector3.new(0, 12.3, 0)), C.gold)
	end
end

------------------------------------------------------------------------
-- Shop corners at radius 150 on the diagonals
------------------------------------------------------------------------
local Shops = folder(Map, "Shops")

local function cornerFrame(deg)
	return lookAt(polar(150, deg, 0), ORIGIN) -- LookVector toward the plaza
end

-- 42 x 24 tiled floor with a candy-stripe border
local function shopFloor(parent, cf, accent, inner)
	local f = folder(parent, "Floor")
	for i = 0, 6 do
		for j = 0, 3 do
			local x = -18 + i * 6
			local z = -9 + j * 6
			local border = i == 0 or i == 6 or j == 0 or j == 3
			local col = border and ((i + j) % 2 == 0 and accent or C.white) or pick(inner)
			part(f, "Tile", Vector3.new(6, 0.8, 6), cf * CFrame.new(x, PAVE_TOP - 0.4, z), col)
		end
	end
end

-- Striped awning over the back of a shop
local function awning(parent, cf, accent)
	local m = model(parent, "Awning")
	for side = -1, 1, 2 do
		part(m, "Post", Vector3.new(1, 10, 1), cf * CFrame.new(side * 19.5, PAVE_TOP + 5, 11), C.white)
	end
	local roof = cf * CFrame.new(0, PAVE_TOP + 10.4, 9) * CFrame.Angles(rad(-18), 0, 0)
	for i = 0, 6 do
		part(m, "Stripe", Vector3.new(6, 0.5, 7), roof * CFrame.new(-18 + i * 6, 0, 0), i % 2 == 0 and accent or C.white)
	end
	for i = 0, 13 do
		part(m, "Scallop", Vector3.new(3, 1, 0.4), roof * CFrame.new(-19.5 + i * 3, -0.6, -3.4), i % 2 == 0 and accent or C.white)
	end
end

-- Square pedestal with a glowing rarity band. Returns the frame on its top.
local function pedestal(parent, name, cf, height, rarity)
	local m = model(parent, name)
	local base = part(m, "Pedestal", Vector3.new(4, height, 4), cf * CFrame.new(0, height / 2, 0), C.white)
	m.PrimaryPart = base
	part(m, "Glow", Vector3.new(4.3, 0.35, 4.3), cf * CFrame.new(0, height - 0.3, 0), RARITY[rarity], { material = Enum.Material.Neon, collide = false })
	part(m, "GlowBase", Vector3.new(4.6, 0.35, 4.6), cf * CFrame.new(0, 0.35, 0), RARITY[rarity], { material = Enum.Material.Neon, collide = false })
	m:SetAttribute("Rarity", rarity)
	return m, cf * CFrame.new(0, height, 0)
end

local function itemLabel(parent, cf, title, sub, rarity, y)
	local anchor = marker(parent, "LabelAnchor", cf * CFrame.new(0, y, 0))
	local bb = billboard(anchor, "Label", 5.6, 1.8, 0, 45)
	label(bb, "Name", title, UDim2.new(1, 0, 0.55, 0), nil, C.pureWhite, 2.5)
	label(bb, "Info", sub, UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), RARITY[rarity], 2.5)
end

-- Two rows of six display spots, back row higher. Item 1 is on the left as
-- seen from the plaza. Each spot: { frame, pedestal height, row }.
local function displayGrid(cf)
	local spots = {}
	for row = 0, 1 do
		for col = 0, 5 do
			local x = 16.5 - col * 6.6
			local z = row == 0 and -3 or 5
			table.insert(spots, { cf * CFrame.new(x, PAVE_TOP, z), row == 0 and 1.8 or 3.2, row })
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
	local opt = { transparency = o.transparency, reflectance = o.reflectance, smooth = o.smooth }
	local seat
	if o.round then
		seat = cylCF(m, "Seat", seatSize.X, seatSize.Y, cf * CFrame.new(0, seatH, 0), o.seat, { reflectance = o.reflectance })
	else
		seat = part(m, "Seat", seatSize, cf * CFrame.new(0, seatH, 0), o.seat, opt)
	end
	local lx, lz = seatSize.X / 2 - 0.3, seatSize.Z / 2 - 0.3
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(m, "Leg", Vector3.new(0.3, seatH - 0.2, 0.3), cf * CFrame.new(sx * lx, (seatH - 0.2) / 2, sz * lz), o.legs or o.seat, opt)
		end
	end
	if o.backH then
		part(m, "Back", Vector3.new(seatSize.X, o.backH, 0.3), cf * CFrame.new(0, seatH + 0.2 + o.backH / 2, seatSize.Z / 2 - 0.15), o.back or o.seat, opt)
	end
	return seat
end

local CHAIR_BUILDERS = {
	stool = function(m, cf)
		basicChair(m, cf, { seat = C.wood, legs = C.woodDark, seatSize = Vector3.new(2.4, 0.6, 2.4) })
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
		basicChair(m, cf, { seat = hex("#4BE08A"), backH = 2, transparency = 0.35 })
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
		basicChair(m, cf, { seat = hex("#7B2CBF"), legs = C.gold, backH = 3.2 })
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
			part(m, "Rope", Vector3.new(0.1, 3, 0.1), cf * CFrame.new(side * 1, 3, 0), C.white, { smooth = true })
		end
		part(m, "TopBar", Vector3.new(3.5, 0.3, 0.3), cf * CFrame.new(0, 4.6, 0), C.white)
		part(m, "Seat", Vector3.new(2.4, 0.35, 1.4), cf * CFrame.new(0, 1.5, 0), C.pink)
	end,
	goldstool = function(m, cf)
		local s = basicChair(m, cf, { seat = C.gold, legs = C.gold, seatSize = Vector3.new(2.4, 0.6, 2.4), reflectance = 0.3 })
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
		basicChair(m, cf, { seat = C.yellow, legs = C.woodDark, backH = 2.6, back = hex("#E0A050") })
		for _, p in { { -0.55, 3.2 }, { 0.5, 2.6 }, { 0.2, 3.9 } } do
			local c = cf * CFrame.new(p[1], p[2], 0.75) * CFrame.Angles(0, rad(90), 0)
			cylCF(m, "Pepperoni", 0.7, 0.1, c * CFrame.Angles(0, 0, rad(90)), C.cupDark)
		end
	end,
}

do
	local cf = cornerFrame(45)
	local shop = model(Shops, "ChairRow")
	shopFloor(shop, cf, C.cup, { hex("#FFF1DC"), hex("#FBE9CF") })
	awning(shop, cf, C.cup)
	local spots = displayGrid(cf)
	for i, chair in CHAIRS do
		local spot = spots[i]
		local ped, topCF = pedestal(shop, "Display_" .. string.format("%02d", i), spot[1], spot[2], chair[2])
		ped:SetAttribute("SkinName", chair[1])
		local item = model(ped, "Item")
		CHAIR_BUILDERS[chair[4]](item, topCF)
		itemLabel(ped, topCF, chair[1], chair[3], chair[2], spot[3] == 0 and 4.8 or 6.2)
	end
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 17, 12)).Position, 26, 5, "Chair Shop!", "Restock in 4:59", C.yellow)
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
	local color = hex(spec[3])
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
		band(0, hex("#1E7A2B"), true, 0)
		band(0, hex("#1E7A2B"), true, 90)
	elseif style == "lava" then
		for _, p in { { -0.6, 0.5 }, { 0.5, 0.8 }, { 0.8, -0.3 }, { -0.1, 0 }, { -0.8, -0.6 }, { 0.3, -0.9 } } do
			ball(m, "Crack", 0.4, surface(bcf, p[1], p[2], 0.05), C.orange, { material = Enum.Material.Neon, collide = false })
		end
		new("ParticleEmitter", { Name = "Sparks", Rate = 8, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 3), Size = NumberSequence.new(0.2, 0), Color = ColorSequence.new(C.orange), LightEmission = 1 }, b)
	elseif style == "rainbow" then
		local cols = { "#FF3B3B", "#FF9A1F", "#FFE03B", "#43C94B", "#2F8BFF" }
		for i, h in cols do
			band(-1.1 + (i - 1) * 0.55, hex(h))
		end
	elseif style == "gold" then
		new("ParticleEmitter", { Name = "Sparkles", Rate = 6, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(1), Size = NumberSequence.new(0.3, 0), Color = ColorSequence.new(C.white), LightEmission = 1 }, b)
	end
end

do
	local cf = cornerFrame(135)
	local shop = model(Shops, "BalloonBoutique")
	shopFloor(shop, cf, C.balloon, { hex("#E6F0FF"), hex("#DCE8FC") })
	awning(shop, cf, C.balloon)
	local spots = displayGrid(cf)
	for i, spec in BALLOONS do
		local spot = spots[i]
		local ped, topCF = pedestal(shop, "Display_" .. string.format("%02d", i), spot[1], spot[2], spec[2])
		ped:SetAttribute("SkinName", spec[1])
		local item = model(ped, "Item")
		balloonOnHand(item, topCF, spec)
		itemLabel(ped, topCF, spec[1], spec[2], spec[2], spot[3] == 0 and 7.9 or 9.8)
	end
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 18, 12)).Position, 30, 5, "Balloon Shop!", "Restock in 4:59", hex("#7FC4FF"))
end

-- Effects Stage (south-west): previews Win Effects when you step on the pad
do
	local cf = cornerFrame(225)
	local shop = model(Shops, "EffectsStage")
	shopFloor(shop, cf, C.purple, { hex("#F0E8FF"), hex("#E8DEFC") })
	local stageH = 2.4
	local stage = part(shop, "Stage", Vector3.new(26, stageH, 13), cf * CFrame.new(0, PAVE_TOP + stageH / 2, 3.5), hex("#6A3FB5"))
	shop.PrimaryPart = stage
	part(shop, "StageTop", Vector3.new(26.4, 0.3, 13.4), cf * CFrame.new(0, PAVE_TOP + stageH + 0.15, 3.5), C.cream)
	for i = 1, 3 do
		local h = stageH * i / 3
		part(shop, "Step", Vector3.new(10, h, 1.4), cf * CFrame.new(0, PAVE_TOP + h / 2, -3 - (4 - i) * 1.4 + 1.4), C.cream)
	end
	local backdrop = part(shop, "Backdrop", Vector3.new(26, 12, 1), cf * CFrame.new(0, PAVE_TOP + stageH + 6, 9.5), C.navy)
	local bgui = surfaceGui(backdrop, "BackdropGui", Enum.NormalId.Front, 20)
	label(bgui, "Title", "WIN EFFECTS", UDim2.new(0.7, 0, 0.24, 0), UDim2.new(0.15, 0, 0.36, 0), C.yellow, 5)
	label(bgui, "Hint", "Step on the pad to preview", UDim2.new(0.6, 0, 0.1, 0), UDim2.new(0.2, 0, 0.64, 0), C.pureWhite, 2)
	for side = -1, 1, 2 do
		part(shop, "Curtain", Vector3.new(3.4, 12, 1.2), cf * CFrame.new(side * 11.6, PAVE_TOP + stageH + 6, 8.6), C.curtain)
		local rig = cf * CFrame.new(side * 12, PAVE_TOP, -5)
		part(shop, "LightPole", Vector3.new(0.6, 11, 0.6), rig * CFrame.new(0, 5.5, 0), C.navy)
		local head = part(shop, "LightHead", Vector3.new(1.4, 1.4, 1.4), rig * CFrame.new(0, 11.2, 0), C.yellow, { material = Enum.Material.Neon, collide = false })
		new("SpotLight", { Brightness = 1.5, Range = 24, Angle = 50, Face = Enum.NormalId.Back, Color = hex("#FFF0C0") }, head)
	end
	for i, col in { C.yellow, C.pink, C.water, C.gold, C.white } do
		part(shop, "Star", Vector3.new(1, 1, 0.3), cf * CFrame.new(-8 + i * 2.7, PAVE_TOP + stageH + 9 + (i % 2), 8.9) * CFrame.Angles(0, 0, rad(45)), col, { material = Enum.Material.Neon, collide = false })
	end
	local pad = cylCF(shop, "PreviewPad", 6, 0.2, cf * CFrame.new(0, PAVE_TOP + stageH + 0.4, 3), C.yellow, { material = Enum.Material.Neon })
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
	fx.SpreadAngle = Vector2.new(35, 35)
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 21, 10)).Position, 26, 5, "Win Effects!", "New effects in 4:59", hex("#D7B8FF"))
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
	part(vip, "DeckTop", Vector3.new(34.2, 0.3, 26.2), cf * CFrame.new(0, deckH + 0.15, 2), C.wood)
	for _, t in { { 0, -11 }, { 0, 15 } } do
		part(vip, "Trim", Vector3.new(34.6, 0.6, 0.6), cf * CFrame.new(t[1], deckH + 0.1, t[2]), C.gold)
	end
	for side = -1, 1, 2 do
		part(vip, "Trim", Vector3.new(0.6, 0.6, 26.6), cf * CFrame.new(side * 17, deckH + 0.1, 2), C.gold)
	end
	-- railings, with a gap at the front for the stairs
	local function rail(x0, z0, x1, z1)
		local a = cf * Vector3.new(x0, deckH + 2.6, z0)
		local b = cf * Vector3.new(x1, deckH + 2.6, z1)
		part(vip, "Rail", Vector3.new(0.4, 0.4, (b - a).Magnitude), lookAt((a + b) / 2, b), C.gold)
		local n = math.floor((b - a).Magnitude / 4)
		for i = 0, n do
			local p = a:Lerp(b, i / n) - Vector3.new(0, 1.3, 0)
			part(vip, "Baluster", Vector3.new(0.4, 2.6, 0.4), CFrame.new(p), C.gold)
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
		part(vip, "Stair", Vector3.new(8, h, 1.4), cf * CFrame.new(0, h / 2, z), C.white)
		part(vip, "Carpet", Vector3.new(4, 0.08, 1.4), cf * CFrame.new(0, h + 0.04, z), C.curtain, { collide = false })
	end
	part(vip, "Carpet", Vector3.new(4, 0.08, 10), cf * CFrame.new(0, deckH + 0.34, -5.5), C.curtain, { collide = false })
	-- the VIP pass gate at the top of the stairs (Phase 6 opens it for VIPs)
	local gateCF = cf * CFrame.new(0, deckH, -10.4)
	for side = -1, 1, 2 do
		part(vip, "GatePost", Vector3.new(1, 8, 1), gateCF * CFrame.new(side * 4.6, 4, 0), C.gold)
		part(vip, "GateCap", Vector3.new(1.6, 1, 1.6), gateCF * CFrame.new(side * 4.6, 8.5, 0), C.gold)
	end
	local beamPart = part(vip, "GateBeam", Vector3.new(10.2, 1.4, 1), gateCF * CFrame.new(0, 7.6, 0), C.gold)
	local gate = part(vip, "VIPGate", Vector3.new(8.2, 6.4, 0.3), gateCF * CFrame.new(0, 3.2, 0), C.gold, { transparency = 0.5, material = Enum.Material.Neon })
	gate:SetAttribute("Note", "Blocks non-VIP players; Phase 6 makes it passable for VIP pass owners")
	local g = surfaceGui(beamPart, "GateGui", Enum.NormalId.Front, 30)
	label(g, "Text", "VIP ONLY", UDim2.new(0.9, 0, 0.9, 0), UDim2.new(0.05, 0, 0.05, 0), C.pureWhite, 3)
	-- lounge furniture
	local loungeCF = cf * CFrame.new(0, deckH + 0.3, 0)
	for _, s in { { -10, 8 }, { 10, 8 }, { 0, 11 } } do
		local sCF = loungeCF * CFrame.new(s[1], 0, s[2])
		part(vip, "SofaBase", Vector3.new(7, 1.4, 3), sCF * CFrame.new(0, 0.7, 0), C.purple)
		part(vip, "SofaBack", Vector3.new(7, 2, 0.8), sCF * CFrame.new(0, 1.8, 1.1), C.purple)
		for side = -1, 1, 2 do
			part(vip, "SofaArm", Vector3.new(0.8, 1.9, 3), sCF * CFrame.new(side * 3.5, 0.95, 0), C.purple)
		end
	end
	for _, x in { -6, 6 } do
		local uCF = loungeCF * CFrame.new(x, 0, 3)
		part(vip, "UmbrellaPole", Vector3.new(0.4, 7, 0.4), uCF * CFrame.new(0, 3.5, 0), C.white)
		part(vip, "Umbrella", Vector3.new(6.4, 0.5, 6.4), uCF * CFrame.new(0, 7, 0), C.gold)
		part(vip, "UmbrellaTop", Vector3.new(4.2, 0.5, 4.2), uCF * CFrame.new(0, 7.5, 0), C.white)
		part(vip, "SideTable", Vector3.new(2.2, 0.3, 2.2), uCF * CFrame.new(0, 2.4, 0), C.white)
	end
	-- VIP Gold Chair on show
	local _, topCF = pedestal(vip, "VIPChairDisplay", loungeCF * CFrame.new(0, 0, 3), 1.5, "Exclusive")
	local chairModel = model(vip, "VIPGoldChair")
	basicChair(chairModel, topCF, { seat = C.gold, backH = 2.8, reflectance = 0.3 })
	floatingText(vip, "VIPSign", (cf * CFrame.new(0, 21, 14)).Position, 20, 4.4, "VIP Deck", "VIP members only", C.gold)
end

------------------------------------------------------------------------
-- Island edge: studded fence and an invisible safety wall
------------------------------------------------------------------------
local Edge = folder(Scenery, "IslandEdge")
local FENCE_R = 182
local SEGMENTS = 64
for i = 0, SEGMENTS - 1 do
	local a0 = 360 * i / SEGMENTS
	local a1 = 360 * (i + 1) / SEGMENTS
	local p0 = polar(FENCE_R, a0, 0)
	local p1 = polar(FENCE_R, a1, 0)
	part(Edge, "FencePost", Vector3.new(0.8, 3.6, 0.8), facing(p0 + Vector3.new(0, 1.8, 0), Vector3.new(0, 1.8, 0)), C.woodDark)
	for _, y in { 1.2, 2.6 } do
		beam(Edge, "FenceRail", p0 + Vector3.new(0, y, 0), p1 + Vector3.new(0, y, 0), 0.4, C.white)
	end
	-- invisible wall so nobody can jump the low fence
	local bp0 = polar(FENCE_R + 1.5, a0, 30)
	local bp1 = polar(FENCE_R + 1.5, a1, 30)
	local barrier = part(Edge, "EdgeBarrier", Vector3.new(1, 60, (bp1 - bp0).Magnitude + 1), lookAt((bp0 + bp1) / 2, bp1), C.white, { transparency = 1, shadow = false })
	barrier.CanQuery = false
end

------------------------------------------------------------------------
-- Park dressing: voxel trees, bushes, flowers and two playgrounds
------------------------------------------------------------------------
local Trees = folder(Scenery, "Trees")
local Bushes = folder(Scenery, "Bushes")
local Flowers = folder(Scenery, "Flowers")

local function voxelTree(pos, s)
	local m = model(Trees, "Tree")
	local trunkH = randRange(6, 8) * s
	part(m, "Roots", Vector3.new(3.2, 1, 3.2) * s, CFrame.new(pos + Vector3.new(0, 0.5 * s, 0)), C.trunkDark)
	local trunk = part(m, "Trunk", Vector3.new(1.8, trunkH, 1.8) * s, CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)), C.trunk)
	m.PrimaryPart = trunk
	local side = pick({ -1, 1 })
	part(m, "Branch", Vector3.new(2.6, 1, 1) * s, CFrame.new(pos + Vector3.new(side * 1.6 * s, trunkH * 0.62, 0)), C.trunk)
	-- canopy of overlapping blocks, darker underneath
	local blocks = {
		{ 0, 1.6, 0, 8, C.leafDark },
		{ randRange(-2, 2), 3.6, randRange(-2, 2), 6.5, pick(C.leaf) },
		{ randRange(-3.2, -1.6), 2.6, randRange(-1, 1.5), 5, pick(C.leaf) },
		{ randRange(1.6, 3.2), 2.9, randRange(-1.5, 1), 5, pick(C.leaf) },
		{ randRange(-1, 1), 5.8, randRange(-1, 1), 4.2, C.leaf[3] },
	}
	for _, b in blocks do
		local size = b[4] * s
		part(m, "Leaves", Vector3.new(size, size * 0.8, size), CFrame.new(pos + Vector3.new(b[1] * s, trunkH + b[2] * s, b[3] * s)), b[5])
	end
	return m
end

local function bush(pos, s)
	local m = model(Bushes, "Bush")
	part(m, "Leaves", Vector3.new(3.4, 2.4, 3.4) * s, CFrame.new(pos + Vector3.new(0, 1.2 * s, 0)), C.leafDark)
	part(m, "Leaves", Vector3.new(2.6, 2, 2.6) * s, CFrame.new(pos + Vector3.new(0.9 * s, 2 * s, 0.4 * s)), pick(C.leaf))
	part(m, "Leaves", Vector3.new(2.2, 1.8, 2.2) * s, CFrame.new(pos + Vector3.new(-0.8 * s, 1.9 * s, -0.6 * s)), pick(C.leaf))
	return m
end

local FLOWER_COLORS = { hex("#FF5A5F"), hex("#FFD23F"), hex("#FF7EB6"), hex("#FFFFFF"), hex("#B07CFF"), hex("#FF9A1F") }
local function flowerPatch(centre)
	local m = model(Flowers, "FlowerPatch")
	local col = pick(FLOWER_COLORS)
	for i = 1, 5 do
		local p = centre + Vector3.new(randRange(-3, 3), 0, randRange(-3, 3))
		part(m, "Stem", Vector3.new(0.3, 1.2, 0.3), CFrame.new(p + Vector3.new(0, 0.6, 0)), C.leafDark, { collide = false })
		part(m, "Bloom", Vector3.new(1, 0.8, 1), CFrame.new(p + Vector3.new(0, 1.5, 0)), i == 3 and pick(FLOWER_COLORS) or col, { collide = false })
	end
	return m
end

-- Is a grass spot free of stands, shops, the VIP deck, paths and playgrounds?
local function freeSpot(pos, margin)
	margin = margin or 0
	local r = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
	local deg = compassOf(pos.X, pos.Z)
	if r < 108 + margin or r > 176 - margin then
		return false
	end
	for _, mid in { 0, 90, 180, 270 } do
		if angleDiff(deg, mid) < 30 + margin / 2 and r < 132 + margin then
			return false -- stands and their flags
		end
	end
	for _, d in { 45, 135, 225, 315 } do
		if angleDiff(deg, d) < 14 + margin / 2 and r > 120 - margin then
			return false -- shops and the VIP deck
		end
		if angleDiff(deg, d) < 5 and r < 140 then
			return false -- paths
		end
	end
	for _, mid in { 90, 270 } do
		if angleDiff(deg, mid) < 13 + margin / 2 and r > 136 - margin then
			return false -- playgrounds
		end
	end
	return true
end

-- Trees: clusters behind the north and south stands, a few by the playgrounds
-- and near the edge, small ones in the gaps by the plaza
local treeSpots = {}
for _, mid in { 0, 180 } do
	for _, o in { { -24, 146 }, { -14, 166 }, { -4, 150 }, { 6, 168 }, { 15, 146 }, { 24, 164 } } do
		table.insert(treeSpots, { polar(o[2], mid + o[1], 0), randRange(0.95, 1.2) })
	end
end
for _, mid in { 90, 270 } do
	for _, o in { { -24, 160 }, { 22, 158 }, { -30, 140 }, { 30, 142 } } do
		table.insert(treeSpots, { polar(o[2], mid + o[1], 0), randRange(0.9, 1.1) })
	end
end
for _, d in { 45, 135, 225, 315 } do
	for _, o in { { -26, 168 }, { 26, 168 } } do
		table.insert(treeSpots, { polar(o[2], d + o[1], 0), randRange(0.85, 1.05) })
	end
	for _, o in { { -10, 113 }, { 10, 113 } } do
		table.insert(treeSpots, { polar(o[2], d + o[1], 0), 0.65 })
	end
end
for _, t in treeSpots do
	voxelTree(t[1], t[2])
end

-- Bushes hugging the plaza edge between stands and shops
for _, d in { 45, 135, 225, 315 } do
	for _, o in { -19, -15, 15, 19 } do
		bush(polar(109, d + o, 0), randRange(0.8, 1.1))
	end
end
for _, mid in { 0, 90, 180, 270 } do
	for _, o in { -34, 34 } do
		bush(polar(150, mid + o, 0), randRange(0.9, 1.2))
	end
end

-- Flower patches scattered over open grass
local placed = 0
local tries = 0
while placed < 26 and tries < 2000 do
	tries += 1
	local p = polar(randRange(110, 174), randRange(0, 360), 0)
	if freeSpot(p, 4) then
		local clear = true
		for _, t in treeSpots do
			if (Vector3.new(t[1].X, 0, t[1].Z) - p).Magnitude < 8 then
				clear = false
				break
			end
		end
		if clear then
			flowerPatch(p)
			placed += 1
		end
	end
end

-- Playgrounds east and west, behind the stands
local function playground(name, cf)
	local m = model(Scenery, name)
	-- tower with a stepped roof
	local tower = cf * CFrame.new(-6, 0, 0)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(m, "Post", Vector3.new(0.8, 9.6, 0.8), tower * CFrame.new(sx * 2.8, 4.8, sz * 2.8), C.balloon)
		end
	end
	local platform = part(m, "Platform", Vector3.new(6.4, 0.6, 6.4), tower * CFrame.new(0, 5, 0), C.yellow)
	m.PrimaryPart = platform
	for k, s in { 7.6, 5.8, 4, 2.2 } do
		part(m, "Roof", Vector3.new(s, 0.9, s), tower * CFrame.new(0, 10 + (k - 1) * 0.9, 0), C.cup)
	end
	part(m, "Rail", Vector3.new(6.4, 0.5, 0.5), tower * CFrame.new(0, 7, 3), C.white)
	part(m, "Rail", Vector3.new(6.4, 0.5, 0.5), tower * CFrame.new(0, 7, -3), C.white)
	-- slide off the +X side
	local top = tower * Vector3.new(3.2, 5.3, 0)
	local bottom = tower * Vector3.new(11, 0.4, 0)
	local slideCF = lookAt((top + bottom) / 2, bottom)
	local len = (bottom - top).Magnitude
	part(m, "Slide", Vector3.new(2.6, 0.4, len), slideCF, C.yellow)
	for side = -1, 1, 2 do
		part(m, "SlideRail", Vector3.new(0.3, 0.9, len), slideCF * CFrame.new(side * 1.3, 0.45, 0), C.orange)
	end
	-- ladder on the -X side
	for side = -1, 1, 2 do
		part(m, "LadderRail", Vector3.new(0.4, 5.4, 0.4), tower * CFrame.new(-3.6, 2.7, side), C.white)
	end
	for k = 1, 4 do
		part(m, "Rung", Vector3.new(0.3, 0.3, 2), tower * CFrame.new(-3.6, k * 1.1, 0), C.white)
	end
	-- swing set behind the tower
	local sw = cf * CFrame.new(2, 0, 11)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			beam(m, "SwingLeg", sw * Vector3.new(sx * 6, 0, sz * 2.4), sw * Vector3.new(sx * 6, 7.2, 0), 0.6, C.cup)
		end
	end
	part(m, "SwingBar", Vector3.new(12.8, 0.6, 0.6), sw * CFrame.new(0, 7.2, 0), C.cup)
	for _, x in { -2.6, 2.6 } do
		for side = -1, 1, 2 do
			part(m, "Rope", Vector3.new(0.12, 5, 0.12), sw * CFrame.new(x + side * 0.9, 4.6, 0), C.white, { smooth = true, collide = false })
		end
		part(m, "SwingSeat", Vector3.new(2.2, 0.3, 1), sw * CFrame.new(x, 2.1, 0), C.balloon)
	end
	-- seesaw in front
	local ss = cf * CFrame.new(4, 0, -6)
	part(m, "SeesawBase", Vector3.new(1, 1.2, 1.6), ss * CFrame.new(0, 0.6, 0), C.navy)
	part(m, "SeesawPlank", Vector3.new(9, 0.4, 1.2), ss * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, rad(10)), C.green)
	return m
end
playground("PlaygroundEast", lookAt(polar(156, 90, 0), ORIGIN))
playground("PlaygroundWest", lookAt(polar(156, 270, 0), ORIGIN))

-- Clouds: a puffy skirt around the rim and a few drifting in the sky
local Clouds = folder(Scenery, "Clouds")
for i = 0, 23 do
	local deg = i * 15 + 4
	local r = 190 + (i % 3) * 6
	local y = -8 - (i % 4) * 3
	for j, o in { { 0, 0, 14 }, { 6, 2, 10 }, { -6, 1.5, 11 } } do
		local p = polar(r, deg + o[1] * 0.3, y + o[2]) + (polar(1, deg, 0) * (j * 2))
		ball(Clouds, "Puff", o[3], p, C.cloud, { collide = false, shadow = false })
	end
end
for i = 0, 9 do
	local deg = i * 36 + 10
	local r = 280 + (i % 3) * 40
	local y = 25 + (i % 4) * 12
	local base = polar(r, deg, y)
	local side = UP:Cross(base.Unit).Unit
	for _, o in { { 0, 0, 22 }, { 12, -2, 16 }, { -12, -3, 15 }, { 5, 6, 14 } } do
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
		local arm = part(m, "Arm", Vector3.new(0.7, 0.08, L), cf * CFrame.new(centre) * CFrame.Angles(0, s * alpha, 0), C.pureWhite, { collide = false, shadow = false, smooth = true })
		arm.CanQuery = false
		root = root or arm
	end
	m.PrimaryPart = root
	return m
end

-- Template the client will clone and fade in Phase 2+
chevron(Assets, CFrame.new(0, 0, 0))

-- Static preview from the spawn toward Table_09; remove once the client spawns them
local Guidance = folder(Map, "Guidance")
local preview = folder(Guidance, "ChevronPreview")
local startP = polar(46, 191.25, PAVE_TOP + 0.05)
local endP = polar(74, 191.25, PAVE_TOP + 0.05)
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
	local function hx(c)
		return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	local function udim2(u)
		return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
	end
	local function guiTree(o)
		local n = { c = o.ClassName, n = o.Name, k = {} }
		if o:IsA("GuiObject") then
			n.size = udim2(o.Size)
			n.pos = udim2(o.Position)
			n.bg = hx(o.BackgroundColor3)
			n.bgt = o.BackgroundTransparency
			n.order = o.LayoutOrder
			if o:IsA("TextLabel") then
				n.text = o.Text
				n.tc = hx(o.TextColor3)
			end
		end
		for _, ch in o:GetChildren() do
			if ch:IsA("UIStroke") then
				n.stroke = { ch.Thickness, hx(ch.Color) }
			elseif ch:IsA("UICorner") then
				n.corner = { ch.CornerRadius.Scale, ch.CornerRadius.Offset }
			elseif ch:IsA("UIListLayout") then
				n.list = { ch.Padding.Scale, ch.Padding.Offset }
			elseif ch:IsA("GuiObject") then
				table.insert(n.k, guiTree(ch))
			end
		end
		return n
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
				m = d.Parent and d.Parent.Name or "",
				s = shape,
				size = vec(d.Size),
				p = vec(d.CFrame.Position),
				x = vec(d.CFrame.XVector),
				y = vec(d.CFrame.YVector),
				z = vec(d.CFrame.ZVector),
				c = hx(d.Color),
				t = d.Transparency,
				r = d.Reflectance,
				mat = d.Material.Name,
				st = d.TopSurface == Enum.SurfaceType.Studs,
				sb = d.BottomSurface == Enum.SurfaceType.Inlet,
			})
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			local host = d.Parent
			local g = {
				kind = d.ClassName,
				size = vec(host.Size),
				p = vec(host.CFrame.Position),
				x = vec(host.CFrame.XVector),
				y = vec(host.CFrame.YVector),
				z = vec(host.CFrame.ZVector),
				hostColor = hx(host.Color),
				hostT = host.Transparency,
				tree = guiTree(d),
			}
			if d:IsA("SurfaceGui") then
				g.face = d.Face.Name
				g.pps = d.PixelsPerStud
			else
				g.bw = d.Size.X.Scale
				g.bh = d.Size.Y.Scale
				g.off = d.StudsOffset.Y
				g.maxd = d.MaxDistance
			end
			table.insert(out.guis, g)
		end
	end
	fs.writeFile(PREVIEW_PATH, serde.encode("json", out))
	print("Wrote preview data to " .. PREVIEW_PATH)
end
