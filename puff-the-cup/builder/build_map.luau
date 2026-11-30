--!nocheck
--[[
	Puff the Cup — place builder (v3)

	Builds the whole place: the Party Park lobby in the classic stud style,
	24 match tables (16 on the ring, 4 Pro, 4 VIP), the shops, standing
	leaderboards, the Lucky Wheel and Like Goal board, and embeds every
	script from ../src. Runs with Lune 0.10 from the puff-the-cup folder:

		lune run builder/build_map.luau PuffTheCup.rbxl [preview.json]

	Conventions
	  * 1 unit = 1 stud. The plaza centre is world origin (0, 0, 0).
	  * North is -Z, east is +X. Compass degrees: 0 = north, 90 = east.
	  * Blocks are Plastic with studs on top (or the square-stud texture when
	    Config.SquareStudTexture is set). Round parts stay smooth.
	  * Surfaces never share a plane with another visible surface: the build
	    ends with an automatic check for flickering (z-fighting) faces.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Models = require("../src/shared/Models")(roblox)
local Config = require("../src/shared/Config")
local Cosmetics = require("../src/shared/Cosmetics")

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

-- Lune 0.10's CFrame.lookAt mirrors the Z component; build it by hand.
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
-- Palette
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
	navyDark = hex("#141E40"),
	stone = hex("#DDE3EF"),
	dirt = hex("#9A6440"),
	dirtDark = hex("#7C4F33"),
	rock = hex("#86766A"),
	rockDark = hex("#6D5F56"),
	water = hex("#4FC3F7"),
	gold = hex("#FFC83D"),
	goldDark = hex("#D9A21C"),
	purple = hex("#9B5DE5"),
	pink = hex("#FF5CA8"),
	orange = hex("#FF9A1F"),
	green = hex("#43C94B"),
	silver = hex("#C9D1DB"),
	cyan = hex("#66E0FF"),
	slate = hex("#3A4A6B"),
	trunk = hex("#8A5530"),
	trunkDark = hex("#6B4022"),
	leaf = { hex("#3DB43A"), hex("#4AC243"), hex("#58CF4B") },
	leafDark = hex("#2E9430"),
	curtain = hex("#C62828"),
	cloud = hex("#FFFFFF"),
	pedestal = hex("#262A40"),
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

local function marker(parent, name, cf, size)
	local p = part(parent, name, size or Vector3.new(1, 1, 1), cf, C.white, { collide = false, shadow = false, transparency = 1 })
	p.CanQuery = false
	return p
end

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

local function beam(parent, name, a, b, thickness, color, opt)
	return part(parent, name, Vector3.new(thickness, thickness, (b - a).Magnitude), lookAt((a + b) / 2, b), color, opt)
end

local function money(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return "$" .. out
end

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

local function facing(pos, target)
	return lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
end

local function frameYZ(pos, yAxis, zAxis)
	return CFrame.fromMatrix(pos, yAxis:Cross(zAxis), yAxis, zAxis)
end

local function stroke(parent, thickness, color)
	return new("UIStroke", { Thickness = thickness or 2, Color = color or C.black, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

local function corner(parent, px)
	return new("UICorner", { CornerRadius = UDim.new(0, px or 12) }, parent)
end

local function label(parent, name, text, size, pos, color, strokeThickness, props)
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
	if props then
		for k, v in props do
			l[k] = v
		end
	end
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

local function floatingText(parent, name, pos, w, h, title, subtitle, titleColor)
	local anchor = marker(parent, name, CFrame.new(pos))
	local bb = billboard(anchor, "Label", w, h, 0, 320)
	label(bb, "Title", title, UDim2.new(1, 0, subtitle and 0.6 or 1, 0), nil, titleColor, 4)
	if subtitle then
		label(bb, "Subtitle", subtitle, UDim2.new(0.8, 0, 0.38, 0), UDim2.new(0.1, 0, 0.62, 0), C.pureWhite, 3)
	end
	return anchor
end

local function prompt(parent, actionText, objectText, opts)
	local p = new("ProximityPrompt", {
		Name = (opts and opts.Name) or "Prompt",
		ActionText = actionText,
		ObjectText = objectText,
		HoldDuration = (opts and opts.Hold) or 0,
		MaxActivationDistance = (opts and opts.Distance) or 8,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
	}, parent)
	return p
end

------------------------------------------------------------------------
-- DataModel and services
------------------------------------------------------------------------
local game = Instance.new("DataModel")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local SoundService = game:GetService("SoundService")
game:GetService("StarterGui")
game:GetService("Players")

Workspace.StreamingEnabled = true

local Map = folder(Workspace, "Map")
Map:SetAttribute("BuildPhase", 2)
Map:SetAttribute("Style", "Classic studs v3")

------------------------------------------------------------------------
-- Scripts: everything in ../src goes into the place
------------------------------------------------------------------------
local function embed(dir, parent, kindFor)
	local names = fs.readDir(dir)
	table.sort(names)
	local count = 0
	for _, file in names do
		if string.sub(file, -5) == ".luau" then
			local base = string.sub(file, 1, -6)
			local class = "ModuleScript"
			if string.sub(base, -7) == ".server" then
				class, base = "Script", string.sub(base, 1, -8)
			elseif string.sub(base, -7) == ".client" then
				class, base = "LocalScript", string.sub(base, 1, -8)
			end
			local s = new(class, { Name = base }, parent)
			s.Source = fs.readFile(dir .. "/" .. file)
			count += 1
		end
	end
	return count
end

local Shared = folder(ReplicatedStorage, "Shared")
local nShared = embed("src/shared", Shared)
local ServerFolder = folder(ServerScriptService, "Server")
local nServer = embed("src/server", ServerFolder)
local StarterPlayerScripts = StarterPlayer:FindFirstChild("StarterPlayerScripts") or new("StarterPlayerScripts", { Name = "StarterPlayerScripts" }, StarterPlayer)
local ClientFolder = folder(StarterPlayerScripts, "Client")
local nClient = embed("src/client", ClientFolder)

local Remotes = folder(ReplicatedStorage, "Remotes")
for _, name in { "MatchInput", "TableAction", "MatchEvent", "Notify", "DataSync", "ShopAction", "RewardAction" } do
	new("RemoteEvent", { Name = name }, Remotes)
end
new("RemoteFunction", { Name = "SpinWheel" }, Remotes)

local Tools = folder(ServerStorage, "Tools")
local applyTool = new("ModuleScript", { Name = "ApplySquareStuds" }, Tools)
applyTool.Source = [[
-- Square studs in Studio, without waiting for a rebuild:
--   1. Upload textures/square_stud.png (Asset Manager > Import) and copy its id.
--   2. Paste in the command bar:
--        require(game.ServerStorage.Tools.ApplySquareStuds)("rbxassetid://YOUR_ID")
--   3. Also set Config.SquareStudTexture to the same id so new chairs match.
local StudSkin = require(game:GetService("ReplicatedStorage").Shared.StudSkin)
return function(textureId: string)
	local n = StudSkin(workspace:WaitForChild("Map"), textureId)
	print("Square studs applied to " .. n .. " parts")
end
]]

------------------------------------------------------------------------
-- Lighting: soft, hazy daylight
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
local atmosphere = new("Atmosphere", { Name = "Atmosphere", Density = 0.27, Offset = 0.2, Color = Color3.fromRGB(214, 228, 255), Decay = Color3.fromRGB(150, 175, 220), Glare = 0, Haze = 0.8 }, Lighting)
local bloom = new("BloomEffect", { Name = "Bloom", Intensity = 0.15, Size = 24, Threshold = 2 }, Lighting)
local cc = new("ColorCorrectionEffect", { Name = "ColorCorrection", Saturation = 0.08, Contrast = -0.02, Brightness = 0, TintColor = Color3.fromRGB(255, 251, 245) }, Lighting)
local presets = folder(ServerStorage, "LightingPresets")
local soft = new("Configuration", { Name = "SoftDay" }, presets)
soft:SetAttribute("ClockTime", 14)
soft:SetAttribute("Brightness", 2)
for _, fx in { atmosphere, bloom, cc } do
	fx:Clone().Parent = soft
end

local ambient = folder(SoundService, "Ambient")
for _, s in { { "LobbyMusic", 0.35 }, { "Birds", 0.25 }, { "Wind", 0.15 } } do
	local snd = new("Sound", { Name = s[1], Looped = true, Volume = s[2] }, ambient)
	snd:SetAttribute("Todo", "Set SoundId to a licensed track from the Creator Store")
end

------------------------------------------------------------------------
-- Ground: studded grass tiles, dirt cliff, stepped rock underneath
------------------------------------------------------------------------
local Scenery = folder(Map, "Scenery")
local Island = folder(Scenery, "Island")
local GrassTiles = folder(Island, "Grass")
local Cliff = folder(Island, "Cliff")
local Underside = folder(Island, "Underside")

local GRASS_CELL = 12
local ISLAND_R = 191
local PAVE_TOP = 0.6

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

local UNDERSIDE = {
	{ cell = 16, R = 180, inner = 118, top = -2.2, h = 8.8, cols = { C.dirt, C.dirtDark } },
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
				-- layers stack exactly (no overlap), so their side faces never fight
				part(Underside, "Rock", Vector3.new(layer.cell, layer.h, layer.cell), CFrame.new(x, layer.top - layer.h / 2, z), pick(layer.cols))
			end
		end
	end
end

------------------------------------------------------------------------
-- The paved plaza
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

-- Paths sit 0.2 lower than the plaza and shop floors they run into, so
-- the overlapping bits are hidden rather than flickering.
local Paths = folder(Scenery, "Paths")
local PATH_TOP = 0.4
local function pathStrip(fromR, toR, deg, width, shift)
	shift = shift or 0
	local mid = (fromR + toR) / 2
	local len = toR - fromR
	local cf = lookAt(polar(mid, deg, 0), ORIGIN)
	local rows = math.floor(len / 5 + 0.5)
	local cols = math.floor(width / 5 + 0.5)
	for row = 0, rows - 1 do
		for col = 0, cols - 1 do
			local x = -(cols * 5) / 2 + 2.5 + col * 5 + shift
			local z = -(rows * 5) / 2 + 2.5 + row * 5
			part(Paths, "PathTile", Vector3.new(5, 0.75, 5), cf * CFrame.new(x, PATH_TOP - 0.375, z), pick(C.pave))
		end
	end
end
for _, deg in { 45, 135, 225, 315 } do
	pathStrip(98, 138, deg, 10)
end
pathStrip(100.4, 132.4, 90, 10, 0.35) -- through the east stand to the Pro tables

------------------------------------------------------------------------
-- Spawn: fountain, spawn pads, Daily Reward, lamps
------------------------------------------------------------------------
do
	local F = model(Plaza, "Fountain")
	local fy = PAVE_TOP
	local basin = cyl(F, "Basin", 20, 1.8, Vector3.new(0, fy + 0.9, 0), C.stone)
	F.PrimaryPart = basin
	cyl(F, "Water", 18, 0.1, Vector3.new(0, fy + 1.85, 0), C.water, { collide = false, transparency = 0.1, reflectance = 0.1 })
	part(F, "Pedestal", Vector3.new(4, 3, 4), CFrame.new(0, fy + 3.3, 0), C.stone)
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
	local tie = Vector3.new(0, y, 0)
	for _, b in { { -2.4, 15.5, 0.8, C.balloon }, { 2, 16.8, -1.2, C.cup }, { 0.3, 18.2, 1.8, C.yellow } } do
		local bp = Vector3.new(b[1], fy + b[2], b[3])
		ball(F, "Balloon", 2.6, bp, b[4], { collide = false })
		beam(F, "String", tie, bp - Vector3.new(0, 1.3, 0), 0.08, C.pureWhite, { collide = false, shadow = false, smooth = true })
	end
end

local SpawnPads = folder(Plaza, "SpawnPads")
for i = 1, 8 do
	local deg = 22.5 + (i - 1) * 45
	local pos = polar(24, deg, PAVE_TOP + 0.3)
	local cf = lookAt(pos, pos + (pos - Vector3.new(0, pos.Y, 0)).Unit)
	local pad = part(SpawnPads, "SpawnPad_" .. i, Vector3.new(6, 0.6, 6), cf, C.yellow, { class = "SpawnLocation" })
	pad.Neutral = true
	pad.Duration = 0
	part(pad, "Trim", Vector3.new(4, 0.8, 4), cf, C.white, { collide = false })
end

do
	local m = model(Plaza, "DailyRewardAltar")
	local pos = polar(31, 90, PAVE_TOP)
	local cf = facing(pos, ORIGIN)
	local base = part(m, "Step1", Vector3.new(7, 0.8, 7), cf * CFrame.new(0, 0.4, 0), C.stone)
	m.PrimaryPart = base
	part(m, "Step2", Vector3.new(5.2, 1.2, 5.2), cf * CFrame.new(0, 1.4, 0), C.white)
	part(m, "Top", Vector3.new(3.8, 0.4, 3.8), cf * CFrame.new(0, 2.2, 0), C.gold)
	Models.Gift.build("Daily", m, cf * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, rad(20), 0), 2.4)
	local anchor = marker(m, "LabelAnchor", cf * CFrame.new(0, 7, 0))
	local bb = billboard(anchor, "Label", 9, 2.6, 0, 90)
	label(bb, "Title", "Daily Reward", UDim2.new(1, 0, 0.62, 0), nil, C.yellow, 3)
	label(bb, "Status", "Open the 📅 Daily menu!", UDim2.new(1, 0, 0.38, 0), UDim2.new(0, 0, 0.62, 0), C.pureWhite, 2)
end

do
	local Lamps = folder(Plaza, "Lamps")
	for _, p in { { 98, 44 }, { 44, 98 }, { -44, 98 }, { -98, 44 }, { -98, -44 }, { -44, -98 }, { 44, -98 }, { 98, -44 } } do
		local base = Vector3.new(p[1], PAVE_TOP, p[2])
		local m = model(Lamps, "Lamp")
		local post = part(m, "Post", Vector3.new(1, 10, 1), CFrame.new(base + Vector3.new(0, 5.5, 0)), C.navy)
		m.PrimaryPart = post
		part(m, "Foot", Vector3.new(2.2, 1, 2.2), CFrame.new(base + Vector3.new(0, 0.5, 0)), C.navy)
		-- lantern: a glowing core inside four corner bars, with a base and a cap
		local lc = base + Vector3.new(0, 11.6, 0)
		part(m, "LanternBase", Vector3.new(2.4, 0.4, 2.4), CFrame.new(lc - Vector3.new(0, 1.2, 0)), C.navy)
		local glow = part(m, "Glow", Vector3.new(1.6, 2, 1.6), CFrame.new(lc), hex("#FFF2C2"), { material = Enum.Material.Neon, collide = false })
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				part(m, "Bar", Vector3.new(0.35, 2, 0.35), CFrame.new(lc + Vector3.new(sx * 0.95, 0, sz * 0.95)), C.navy)
			end
		end
		part(m, "Cap", Vector3.new(2.6, 0.5, 2.6), CFrame.new(lc + Vector3.new(0, 1.25, 0)), C.navy)
		part(m, "CapTop", Vector3.new(1.4, 0.4, 1.4), CFrame.new(lc + Vector3.new(0, 1.7, 0)), C.navy)
		new("PointLight", { Range = 16, Brightness = 0.5, Color = hex("#FFE7A8") }, glow)
	end
end

------------------------------------------------------------------------
-- Standing leaderboards (north of the spawn): avatar, medal, name, value
------------------------------------------------------------------------
local Leaderboards = folder(Map, "Leaderboards")

local TOPPERS = {
	trophy = function(m, cf)
		part(m, "TrophyBase", Vector3.new(3, 0.8, 2), cf * CFrame.new(0, 0.4, 0), C.goldDark)
		cylCF(m, "TrophyStem", 0.8, 1.4, cf * CFrame.new(0, 1.5, 0), C.gold, { reflectance = 0.25 })
		cylCF(m, "TrophyCup", 3, 2.2, cf * CFrame.new(0, 3.3, 0), C.gold, { reflectance = 0.25 })
		for side = -1, 1, 2 do
			ball(m, "TrophyHandle", 1.1, (cf * CFrame.new(side * 1.75, 3.5, 0)).Position, C.gold, { reflectance = 0.25 })
		end
	end,
	calendar = function(m, cf)
		part(m, "Page", Vector3.new(3.4, 3.2, 0.6), cf * CFrame.new(0, 1.8, 0), C.pureWhite)
		part(m, "Band", Vector3.new(3.6, 1, 0.8), cf * CFrame.new(0, 3.6, 0), C.cup)
		for side = -1, 1, 2 do
			cylCF(m, "Ring", 0.35, 0.9, cf * CFrame.new(side * 0.9, 4.35, 0), C.silver)
		end
		local g = surfaceGui(m:FindFirstChild("Page"), "Day", Enum.NormalId.Front, 40)
		label(g, "Num", "7", UDim2.new(0.8, 0, 0.8, 0), UDim2.new(0.1, 0, 0.1, 0), C.black, 0)
	end,
	flame = function(m, cf)
		local function blob(name, size, y, col)
			local p = part(m, name, size, cf * CFrame.new(0, y, 0), col, { material = Enum.Material.Neon })
			new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
		end
		blob("FlameOuter", Vector3.new(3, 4.4, 2), 2.3, C.orange)
		blob("FlameInner", Vector3.new(1.8, 2.8, 2.2), 1.8, C.yellow)
	end,
	money = function(m, cf)
		for i = 0, 3 do
			local p = part(m, "Bills", Vector3.new(3.4, 0.6, 1.8), cf * CFrame.new(0, 0.3 + i * 0.6, 0) * CFrame.Angles(0, rad(i * 7 - 10), 0), hex("#58C46B"))
			part(p, "Strap", Vector3.new(0.6, 0.84, 2), cf * CFrame.new(0, 0.3 + i * 0.6, 0) * CFrame.Angles(0, rad(i * 7 - 10), 0), C.cream)
		end
	end,
}

local function leaderboard(name, title, accent, topper, cf)
	local m = model(Leaderboards, name)
	local dark = accent:Lerp(Color3.new(0, 0, 0), 0.35)
	for side = -1, 1, 2 do
		part(m, "Foot", Vector3.new(2.6, 1, 2.6), cf * CFrame.new(side * 6.4, 0.5, 0.8), dark)
		part(m, "Post", Vector3.new(1.2, 20, 1.2), cf * CFrame.new(side * 6.4, 11, 0.8), dark)
	end
	local b = cf * CFrame.new(0, 12.5, 0) * CFrame.Angles(rad(7), 0, 0)
	local frame = part(m, "Frame", Vector3.new(13.4, 18, 1), b, accent)
	m.PrimaryPart = frame
	local screen = part(m, "Screen", Vector3.new(12.4, 15, 0.3), b * CFrame.new(0, -0.7, -0.6), C.navyDark)
	local plate = part(m, "TitlePlate", Vector3.new(15, 2.8, 1.3), b * CFrame.new(0, 9.4, -0.3), accent)
	local pg = surfaceGui(plate, "TitleGui", Enum.NormalId.Front, 30)
	label(pg, "Title", title, UDim2.new(0.94, 0, 0.84, 0), UDim2.new(0.03, 0, 0.08, 0), C.pureWhite, 4)
	TOPPERS[topper](m, b * CFrame.new(0, 10.8, -0.3))

	local g = surfaceGui(screen, "BoardGui", Enum.NormalId.Front, 32)
	local panel = new("Frame", { Name = "Panel", Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5), BackgroundColor3 = C.navyDark, BorderSizePixel = 0 }, g)
	local list = new("Frame", { Name = "List", Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1 }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local medal = { C.gold, C.silver, hex("#E0915A") }
	for r = 1, 10 do
		local row = new("Frame", {
			Name = string.format("Row%02d", r),
			LayoutOrder = r,
			Size = UDim2.new(1, 0, 0.096, 0),
			BackgroundColor3 = if r % 2 == 1 then hex("#22306A") else hex("#1B2758"),
		}, list)
		corner(row, 8)
		if r <= 3 then
			stroke(row, 2, medal[r]).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end
		local badge = new("Frame", {
			Name = "Medal",
			Size = UDim2.new(0, 34, 0, 34),
			Position = UDim2.new(0, 4, 0.5, -17),
			BackgroundColor3 = if r <= 3 then medal[r] else hex("#3A4A80"),
		}, row)
		corner(badge, 17)
		label(badge, "Rank", tostring(r), UDim2.new(0.8, 0, 0.8, 0), UDim2.new(0.1, 0, 0.1, 0), C.pureWhite, 2)
		local avatar = new("ImageLabel", {
			Name = "Avatar",
			Size = UDim2.new(0, 34, 0, 34),
			Position = UDim2.new(0, 44, 0.5, -17),
			BackgroundColor3 = hex("#33407A"),
			ImageTransparency = 1,
		}, row)
		corner(avatar, 17)
		label(row, "PlayerName", "—", UDim2.new(0.52, 0, 0.62, 0), UDim2.new(0, 86, 0.19, 0), C.pureWhite, 1.5, { TextXAlignment = Enum.TextXAlignment.Left })
		label(row, "Value", "", UDim2.new(0.25, 0, 0.62, 0), UDim2.new(0.73, 0, 0.19, 0), C.yellow, 1.5, { TextXAlignment = Enum.TextXAlignment.Right })
	end
	return m
end

do
	local boards = {
		{ "TopWins", "TOP WINS", hex("#E6A700"), "trophy" },
		{ "WeeklyWins", "WEEKLY WINS", hex("#2F6FE0"), "calendar" },
		{ "BestStreak", "WIN STREAK", hex("#E2572B"), "flame" },
		{ "MostCash", "MOST CASH", hex("#2FA84F"), "money" },
	}
	for i, b in boards do
		local deg = -28.5 + (i - 1) * 19
		local pos = polar(49, deg, PAVE_TOP)
		leaderboard(b[1], b[2], b[3], b[4], facing(pos, ORIGIN))
	end
end

------------------------------------------------------------------------
-- Lucky Wheel (west of the spawn) and the Like Goal board
------------------------------------------------------------------------
do
	local W = model(Map, "LuckyWheel")
	local floorPos = polar(37, 270, PAVE_TOP)
	local F = (Vector3.new(0, floorPos.Y, 0) - floorPos).Unit -- the wheel faces the spawn
	local base = facing(floorPos, ORIGIN) -- LookVector = F
	local R = 6
	local centre = floorPos + Vector3.new(0, 10, 0)
	local axle = CFrame.fromMatrix(centre, (-F):Cross(UP), UP) -- X = viewer's right, Y = up, Z = toward the viewer

	local stand = model(W, "Stand")
	local baseBlock = part(stand, "Base", Vector3.new(12, 1, 6), base * CFrame.new(0, 0.5, 0), hex("#6A3FB5"))
	cylCF(stand, "Glow", 13.5, 0.25, base * CFrame.new(0, 0.125, 0), C.pink, { material = Enum.Material.Neon, collide = false })
	for side = -1, 1, 2 do
		part(stand, "Post", Vector3.new(1.2, 15.6, 1.2), base * CFrame.new(side * 7.4, 8.8, 0), C.pink)
		part(stand, "PostCap", Vector3.new(1.8, 0.8, 1.8), base * CFrame.new(side * 7.4, 17, 0), hex("#C2185B"))
		beam(stand, "Brace", (base * CFrame.new(side * 7.4, 9.5, 0)).Position, (base * CFrame.new(side * 1.2, 10, 0.9)).Position, 0.6, C.pink)
	end
	prompt(baseBlock, "Spin", "Lucky Wheel", { Name = "SpinPrompt", Distance = 14 })
	marker(W, "Axle", axle)
	marker(W, "CameraPoint", lookAt((axle * CFrame.new(0, 0, 22)).Position, centre))

	local rotor = model(W, "Rotor")
	local disc = cylCF(rotor, "RimDisc", 2 * (R + 0.9), 0.5, axle * CFrame.Angles(rad(90), 0, 0) * CFrame.new(0, -0.35, 0), C.gold)
	rotor.PrimaryPart = disc
	local prizes = Config.Wheel.Prizes
	local total = 0
	for _, p in prizes do
		total += p.Weight
	end
	local half = rad(22.5)
	for i, prize in prizes do
		local a = rad((i - 1) * 45)
		local dir = Vector3.new(math.sin(a), math.cos(a), 0)
		local t = Vector3.new(math.cos(a), -math.sin(a), 0)
		local ys, zs = R * math.sin(half), R * math.cos(half)
		for _, s in { -1, 1 } do
			local yAxis = t * s
			local centreL = dir * (zs / 2) + yAxis * (ys / 2)
			local cfL = CFrame.fromMatrix(centreL, yAxis:Cross(dir), yAxis, dir)
			part(rotor, "Sector" .. i, Vector3.new(0.4, ys, zs), axle * cfL, hex(prize.Color), { class = "WedgePart" })
		end
		-- the label plate reads along the radius, like a real prize wheel
		local plate = marker(rotor, "Label" .. i, axle * CFrame.fromMatrix(dir * 3.7 + Vector3.new(0, 0, 0.3), t, dir), Vector3.new(2.9, 3.6, 0.1))
		local g = surfaceGui(plate, "Prize", Enum.NormalId.Back, 50)
		label(g, "Icon", prize.Icon, UDim2.new(0.7, 0, 0.36, 0), UDim2.new(0.15, 0, 0.3, 0), C.pureWhite, 0)
		label(g, "Text", prize.Label, UDim2.new(0.96, 0, 0.22, 0), UDim2.new(0.02, 0, 0.04, 0), C.pureWhite, 3)
		label(g, "Odds", string.format("%d%%", math.floor(prize.Weight / total * 100 + 0.5)), UDim2.new(0.5, 0, 0.16, 0), UDim2.new(0.25, 0, 0.7, 0), C.pureWhite, 2.5)
	end
	for k = 0, 15 do
		local a = rad(k * 22.5 + 11.25)
		ball(rotor, "Dot", 0.5, (axle * CFrame.new(math.sin(a) * (R + 0.45), math.cos(a) * (R + 0.45), 0.05)).Position, C.pureWhite, { collide = false })
	end
	cylCF(rotor, "Hub", 2.2, 0.7, axle * CFrame.Angles(rad(90), 0, 0) * CFrame.new(0, 0.15, 0), C.gold)
	ball(rotor, "HubCap", 1.3, (axle * CFrame.new(0, 0, 0.45)).Position, C.pureWhite, { collide = false })

	-- the pointer at the top stays still
	local tip = axle * CFrame.new(0, R + 0.4, 0.55)
	for _, s in { -1, 1 } do
		-- two wedges make a triangle pointing down at the wheel
		part(W, "Pointer", Vector3.new(0.3, 1.6, 0.7), tip * frameYZ(Vector3.new(s * 0.35, 0.8, 0), Vector3.new(0, -1, 0), Vector3.new(-s, 0, 0)), C.cup, { class = "WedgePart" })
	end
	ball(W, "PointerKnob", 1, (tip * CFrame.new(0, 1.9, 0)).Position, C.cup)

	local signAnchor = marker(W, "Sign", axle * CFrame.new(0, R + 4.2, 0))
	local bb = billboard(signAnchor, "SignGui", 16, 4.6, 0, 200)
	label(bb, "Title", "LUCKY WHEEL", UDim2.new(1, 0, 0.58, 0), nil, C.yellow, 4)
	label(bb, "SignTimer", "FREE SPIN READY!", UDim2.new(0.9, 0, 0.38, 0), UDim2.new(0.05, 0, 0.62, 0), C.pureWhite, 3)
end

do
	local L = model(Map, "LikeGoal")
	local pos = polar(39, 245, PAVE_TOP)
	local cf = facing(pos, ORIGIN)
	local blue, blueDark = hex("#2F7DE1"), hex("#1C5BB5")
	for side = -1, 1, 2 do
		part(L, "Foot", Vector3.new(2.2, 1, 2.2), cf * CFrame.new(side * 5.6, 0.5, 0.6), blueDark)
		part(L, "Post", Vector3.new(1.1, 13, 1.1), cf * CFrame.new(side * 5.6, 7.5, 0.6), blueDark)
	end
	local frame = part(L, "Frame", Vector3.new(12.6, 8.6, 1), cf * CFrame.new(0, 9.6, 0), blue)
	L.PrimaryPart = frame
	local screen = part(L, "Screen", Vector3.new(11.4, 7.4, 0.3), cf * CFrame.new(0, 9.6, -0.6), C.navyDark)
	local g = surfaceGui(screen, "BoardGui", Enum.NormalId.Front, 36)
	local header = new("Frame", { Name = "Header", Size = UDim2.new(0.94, 0, 0.2, 0), Position = UDim2.new(0.03, 0, 0.04, 0), BackgroundColor3 = hex("#3FA9F5") }, g)
	corner(header, 10)
	label(header, "Goal", "LIKE GOAL: " .. Config.LikeGoal.Goal, UDim2.new(0.94, 0, 0.8, 0), UDim2.new(0.03, 0, 0.1, 0), C.pureWhite, 3)
	label(g, "More", "LIKE THE GAME!", UDim2.new(0.9, 0, 0.17, 0), UDim2.new(0.05, 0, 0.27, 0), C.yellow, 3)
	local bar = new("Frame", { Name = "Bar", Size = UDim2.new(0.9, 0, 0.16, 0), Position = UDim2.new(0.05, 0, 0.47, 0), BackgroundColor3 = hex("#0E1430") }, g)
	corner(bar, 10)
	stroke(bar, 3, C.black)
	local fill = new("Frame", { Name = "BarFill", Size = UDim2.new(0.02, 0, 1, 0), BackgroundColor3 = hex("#43C94B") }, bar)
	corner(fill, 10)
	label(bar, "Count", "0 / " .. Config.LikeGoal.Goal .. " LIKES", UDim2.new(0.9, 0, 0.8, 0), UDim2.new(0.05, 0, 0.1, 0), C.pureWhite, 2.5)
	local reward = new("Frame", { Name = "Reward", Size = UDim2.new(0.9, 0, 0.24, 0), Position = UDim2.new(0.05, 0, 0.7, 0), BackgroundColor3 = hex("#7B2CBF") }, g)
	corner(reward, 10)
	label(reward, "RewardText", "🍀 FREE LUCKY SPIN FOR EVERYONE!", UDim2.new(0.92, 0, 0.7, 0), UDim2.new(0.04, 0, 0.15, 0), C.pureWhite, 2.5)
	-- a big blocky thumbs-up on top
	local yellow, yellowDark = C.yellow, hex("#E0B020")
	local top = cf * CFrame.new(0, 13.9, 0)
	part(L, "Cuff", Vector3.new(3.8, 1.2, 2.4), top * CFrame.new(0, 0.6, 0), blue)
	part(L, "Fist", Vector3.new(3.4, 3, 2.2), top * CFrame.new(0, 2.7, 0), yellow)
	for k = 0, 2 do
		part(L, "Finger", Vector3.new(0.4, 0.7, 2.4), top * CFrame.new(1.4, 1.8 + k * 0.85, 0), yellowDark)
	end
	part(L, "Thumb", Vector3.new(1.3, 3.2, 1.6), top * CFrame.new(-0.9, 5.6, 0), yellow)
	part(L, "ThumbTip", Vector3.new(1.1, 0.5, 1.4), top * CFrame.new(-0.9, 7.45, 0), yellowDark)
end

------------------------------------------------------------------------
-- Match tables
------------------------------------------------------------------------
local TABLE_TOP = 2.9 -- tabletop height above the floor the table stands on
local HALF = 6
local TABLE_W = 6 -- 12 x 6: a standard 2:1 table
local SEAT_X = 9.4
local Tables = folder(Map, "Tables")

local function buildCup(parent, cf)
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

local TIER_TRIM = { Normal = C.woodDark, Pro = C.cyan, VIP = C.gold }
local TIER_OBJECT = { Normal = "Puff the Cup", Pro = "PRO Table", VIP = "VIP Table" }

-- T: frame on the floor at the table centre. X = long axis (player A at -X),
-- Y = up, +Z = the side the match camera looks from.
local function buildTable(parent, name, T, tier, tableId)
	local m = model(parent, name)
	m:SetAttribute("TableId", tableId)
	m:SetAttribute("Tier", tier)
	m:SetAttribute("Prize", Config.Tiers[tier].Prize)
	m:AddTag("PuffTable")
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local trim = TIER_TRIM[tier]

	local track = part(m, "Track", Vector3.new(HALF * 2, 0.6, TABLE_W), T * CFrame.new(0, TABLE_TOP - 0.3, 0), C.wood)
	m.PrimaryPart = track
	local decor = model(m, "Decor")
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(decor, "Leg", Vector3.new(0.8, TABLE_TOP - 0.6, 0.8), T * CFrame.new(sx * 5.1, (TABLE_TOP - 0.6) / 2, sz * (TABLE_W / 2 - 0.55)), C.woodDark)
		end
	end
	for sz = -1, 1, 2 do
		part(decor, "Lip", Vector3.new(HALF * 2, 0.3, 0.25), T * CFrame.new(0, TABLE_TOP + 0.15, sz * (TABLE_W / 2 - 0.125)), trim)
	end
	-- red-and-white danger stripes: five bands side by side, none overlapping
	for _, e in { { "EdgeA", -1 }, { "EdgeB", 1 } } do
		local sx = e[2]
		local function band(k, col, parentPart)
			return part(parentPart, "Stripe", Vector3.new(0.3, 0.08, TABLE_W - 0.5), T * CFrame.new(sx * (HALF - 0.15 - k * 0.3), TABLE_TOP + 0.04, 0), col, { collide = false })
		end
		local edge = band(0, C.cup, m)
		edge.Name = e[1]
		for k = 1, 4 do
			band(k, if k % 2 == 1 then C.white else C.cup, edge)
		end
		part(decor, "FallZone" .. string.sub(e[1], -1), Vector3.new(1.9, 0.15, TABLE_W + 0.6), T * CFrame.new(sx * (HALF + 0.95), 0.075, 0), C.grass[1], { collide = false, shadow = false })
	end
	buildCup(m, T * CFrame.new(0, TABLE_TOP, 0))

	-- seats: invisible Seat parts wearing a chair skin; join with the prompt
	for _, s in { { "Seat_A", -1 }, { "Seat_B", 1 } } do
		local seatCF = lookAt((T * CFrame.new(s[2] * SEAT_X, 1.15, 0)).Position, (T * CFrame.new(0, 1.15, 0)).Position)
		local seat = part(m, s[1], Vector3.new(2.4, 0.6, 2.4), seatCF, C.wood, { class = "Seat", transparency = 1 })
		seat.Disabled = true
		local skin = Models.Chair.build("ComfyChair", seatCF * CFrame.new(0, 0.3 - Models.Chair.SeatHeight, 0), nil)
		skin.Name = "Skin"
		skin.Parent = seat
		prompt(seat, "Play", TIER_OBJECT[tier], { Name = "PlayPrompt", Distance = 8 })
	end

	local camPos = (T * CFrame.new(0, TABLE_TOP + 6.5, 15)).Position
	marker(m, "CameraAnchor", lookAt(camPos, (T * CFrame.new(0, TABLE_TOP + 0.6, 0)).Position))
	local bbPart = marker(m, "Billboard", T * CFrame.new(0, TABLE_TOP + 7, 0))
	local bb = billboard(bbPart, "Label", 10, 3.4, 0, 110)
	label(bb, "Players", "0/2 Players", UDim2.new(1, 0, 0.55, 0), nil, C.pureWhite, 3)
	label(bb, "Prize", "Win " .. money(Config.Tiers[tier].Prize), UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), hex(Config.Tiers[tier].Color), 3)
	marker(m, "QuickPlayAnchor", T * CFrame.new(0, 3, TABLE_W / 2 + 3))
	return m
end

for i = 1, 16 do
	local deg = 11.25 + (i - 1) * 22.5
	local a = rad(deg)
	local T = CFrame.fromMatrix(polar(90, deg, PAVE_TOP), Vector3.new(math.cos(a), 0, math.sin(a)), UP)
	buildTable(Tables, string.format("Table_%02d", i), T, "Normal", i)
end

------------------------------------------------------------------------
-- Spectator stands (the east one has an aisle to the Pro tables)
------------------------------------------------------------------------
local Spectators = folder(Map, "Spectators")
local TIER_COLORS = { C.cup, C.yellow, C.balloon }
for _, mid in { 0, 90, 180, 270 } do
	local stand = model(Spectators, "Stand_" .. ({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[mid])
	for s = -2, 2 do
		if not (mid == 90 and s == 0) then
			local deg = mid + s * 10
			for k = 0, 2 do
				local h = 1.5 * (k + 1)
				local r = 116 + k * 4
				local w = 2 * math.pi * (r - 2) / 36 - 0.05
				local cf = facing(polar(r, deg, h / 2), ORIGIN)
				part(stand, "Riser", Vector3.new(w, h, 4), cf, C.white)
				part(stand, "Bench", Vector3.new(w, 0.4, 3.4), cf * CFrame.new(0, h / 2 + 0.2, -0.2), TIER_COLORS[k + 1])
			end
			local railCF = facing(polar(126.2, deg, 6.4), ORIGIN)
			part(stand, "Rail", Vector3.new(21.5, 0.4, 0.4), railCF, C.white)
			for side = -1, 1, 2 do
				part(stand, "RailPost", Vector3.new(0.4, 1.9, 0.4), railCF * CFrame.new(side * 10.4, -0.95, 0), C.white)
			end
		end
	end
	for _, side in { -1, 1 } do
		local base = polar(128, mid + side * 27, 0)
		part(stand, "FlagPole", Vector3.new(0.6, 12, 0.6), CFrame.new(base + Vector3.new(0, 6, 0)), C.white)
		part(stand, "Flag", Vector3.new(3.2, 2.2, 0.2), facing(base + Vector3.new(0, 10.5, 0), ORIGIN) * CFrame.new(1.8, 0, 0), side < 0 and C.cup or C.balloon)
		part(stand, "FlagTip", Vector3.new(0.8, 0.8, 0.8), CFrame.new(base + Vector3.new(0, 12.4, 0)), C.gold)
	end
end

------------------------------------------------------------------------
-- Shops: glowing disc pedestals, items, labels and Buy prompts
------------------------------------------------------------------------
local Shops = folder(Map, "Shops")

local function cornerFrame(deg, r)
	return lookAt(polar(r or 150, deg, 0), ORIGIN)
end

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
		part(m, "Scallop", Vector3.new(3, 1, 0.4), roof * CFrame.new(-19.5 + i * 3, -0.75, -3.4), i % 2 == 0 and accent or C.white)
	end
end

-- Dark disc with a glowing rim in the rarity colour (the rim sits just below
-- the disc top so the two never share a surface). Returns the top frame.
local function pedestal(parent, name, cf, height, rarity)
	local m = model(parent, name)
	local rc = hex(Cosmetics.RarityColors[rarity])
	local disc = cylCF(m, "Disc", 4.6, height, cf * CFrame.new(0, height / 2, 0), C.pedestal)
	m.PrimaryPart = disc
	cylCF(m, "Rim", 4.95, 0.3, cf * CFrame.new(0, height - 0.25, 0), rc, { material = Enum.Material.Neon, collide = false })
	cylCF(m, "Glow", 5.6, 0.12, cf * CFrame.new(0, 0.06, 0), rc, { material = Enum.Material.Neon, collide = false })
	m:SetAttribute("Rarity", rarity)
	return m, cf * CFrame.new(0, height, 0), disc
end

local function itemLabel(parent, cf, title, sub, rarity, y)
	local anchor = marker(parent, "LabelAnchor", cf * CFrame.new(0, y, 0))
	local bb = billboard(anchor, "Label", 5.6, 1.8, 0, 45)
	label(bb, "Name", title, UDim2.new(1, 0, 0.55, 0), nil, C.pureWhite, 2.5)
	label(bb, "Info", sub, UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0), hex(Cosmetics.RarityColors[rarity]), 2.5)
end

local function displayGrid(cf)
	local spots = {}
	for row = 0, 1 do
		for col = 0, 5 do
			table.insert(spots, { cf * CFrame.new(16.5 - col * 6.6, PAVE_TOP, row == 0 and -3 or 5), row == 0 and 0.9 or 1.8, row })
		end
	end
	return spots
end

local function shopItems(category)
	local out = {}
	for _, item in Cosmetics.list(category) do
		if item.InShop then
			table.insert(out, item)
		end
	end
	return out
end

local function buyPrompt(disc, category, item)
	local p = prompt(disc, "Buy " .. Cosmetics.priceText(item), item.Name, { Name = "BuyPrompt", Hold = 0.25, Distance = 7 })
	p:SetAttribute("Category", category)
	p:SetAttribute("ItemId", item.Id)
	p:AddTag("ShopItem")
end

do
	local cf = cornerFrame(45)
	local shop = model(Shops, "ChairRow")
	shopFloor(shop, cf, C.cup, { hex("#FFF1DC"), hex("#FBE9CF") })
	awning(shop, cf, C.cup)
	local spots = displayGrid(cf)
	for i, item in shopItems("Chairs") do
		local spot = spots[i]
		local ped, topCF, disc = pedestal(shop, string.format("Display_%02d", i), spot[1], spot[2], item.Rarity)
		ped:SetAttribute("SkinName", item.Name)
		local holder = model(ped, "Item")
		Models.Chair.build(item.Id, topCF, holder)
		itemLabel(ped, topCF, item.Name, Cosmetics.priceText(item), item.Rarity, 6.4)
		buyPrompt(disc, "Chairs", item)
	end
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 17, 12)).Position, 26, 5, "Chair Shop!", "New chairs every day", C.yellow)
end

do
	local cf = cornerFrame(135)
	local shop = model(Shops, "BalloonBoutique")
	shopFloor(shop, cf, C.balloon, { hex("#E6F0FF"), hex("#DCE8FC") })
	awning(shop, cf, C.balloon)
	local spots = displayGrid(cf)
	for i, item in shopItems("Balloons") do
		local spot = spots[i]
		local ped, topCF, disc = pedestal(shop, string.format("Display_%02d", i), spot[1], spot[2], item.Rarity)
		ped:SetAttribute("SkinName", item.Name)
		local holder = model(ped, "Item")
		cylCF(holder, "Stick", 0.2, 1.4, topCF * CFrame.new(0, 0.7, 0), C.pureWhite)
		Models.Balloon.build(item.Id, holder, topCF * CFrame.new(0, 1.35, 0))
		itemLabel(ped, topCF, item.Name, Cosmetics.priceText(item), item.Rarity, 6.8)
		buyPrompt(disc, "Balloons", item)
	end
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 18, 12)).Position, 30, 5, "Balloon Shop!", "New balloons every day", hex("#7FC4FF"))
end

do
	local cf = cornerFrame(225)
	local shop = model(Shops, "EffectsStage")
	shopFloor(shop, cf, C.purple, { hex("#F0E8FF"), hex("#E8DEFC") })
	local stageH = 2.4
	local stage = part(shop, "Stage", Vector3.new(26, stageH, 13), cf * CFrame.new(0, PAVE_TOP + stageH / 2, 3.5), hex("#6A3FB5"))
	shop.PrimaryPart = stage
	part(shop, "StageTop", Vector3.new(26.4, 0.3, 13.4), cf * CFrame.new(0, PAVE_TOP + stageH + 0.15, 3.5), C.cream)
	for i = 1, 3 do
		local h = (stageH + 0.3) * i / 4
		part(shop, "Step", Vector3.new(10, h, 1.4), cf * CFrame.new(0, PAVE_TOP + h / 2, -3.2 - (3.5 - i) * 1.4), C.cream)
	end
	local backdrop = part(shop, "Backdrop", Vector3.new(26, 12, 1), cf * CFrame.new(0, PAVE_TOP + stageH + 6, 9.5), C.navy)
	local bgui = surfaceGui(backdrop, "BackdropGui", Enum.NormalId.Front, 20)
	label(bgui, "Title", "WIN EFFECTS", UDim2.new(0.7, 0, 0.24, 0), UDim2.new(0.15, 0, 0.36, 0), C.yellow, 5)
	label(bgui, "Hint", "Step on the pad to preview", UDim2.new(0.6, 0, 0.1, 0), UDim2.new(0.2, 0, 0.64, 0), C.pureWhite, 2)
	for side = -1, 1, 2 do
		part(shop, "Curtain", Vector3.new(3.4, 12.4, 1.2), cf * CFrame.new(side * 11.6, PAVE_TOP + stageH + 6, 8.6), C.curtain)
		local rig = cf * CFrame.new(side * 12, PAVE_TOP, -5)
		part(shop, "LightPole", Vector3.new(0.6, 11, 0.6), rig * CFrame.new(0, 5.5, 0), C.navy)
		local head = part(shop, "LightHead", Vector3.new(1.4, 1.4, 1.4), rig * CFrame.new(0, 11.7, 0), C.yellow, { material = Enum.Material.Neon, collide = false })
		new("SpotLight", { Brightness = 1.5, Range = 24, Angle = 50, Face = Enum.NormalId.Back, Color = hex("#FFF0C0") }, head)
	end
	for i, col in { C.yellow, C.pink, C.water, C.gold, C.white } do
		part(shop, "Star", Vector3.new(1, 1, 0.3), cf * CFrame.new(-8 + i * 2.7, PAVE_TOP + stageH + 9 + (i % 2), 8.85) * CFrame.Angles(0, 0, rad(45)), col, { material = Enum.Material.Neon, collide = false })
	end
	local pad = cylCF(shop, "PreviewPad", 6, 0.2, cf * CFrame.new(0, PAVE_TOP + stageH + 0.4, 3), C.yellow, { material = Enum.Material.Neon })
	local fx = new("ParticleEmitter", { Name = "PreviewEffect", Enabled = false, Rate = 40, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(10, 16), Acceleration = Vector3.new(0, -18, 0), Size = NumberSequence.new(0.35), Color = ColorSequence.new(C.cup, C.balloon) }, pad)
	fx.SpreadAngle = Vector2.new(35, 35)
	floatingText(shop, "ShopSign", (cf * CFrame.new(0, PAVE_TOP + 21, 10)).Position, 26, 5, "Win Effects!", "New effects every day", hex("#D7B8FF"))
end

------------------------------------------------------------------------
-- VIP and Pro table areas: raised decks, a gate, 4 tables each
------------------------------------------------------------------------
local function tableDeck(name, cf, tier, deckH, mainCol, topCol, trimCol, idBase, signTitle, signSub, signCol)
	local area = model(Map, name)
	local W, D = 64, (if tier == "Pro" then 44 else 48)
	local deck = part(area, "Deck", Vector3.new(W, deckH, D), cf * CFrame.new(0, deckH / 2, 0), mainCol)
	area.PrimaryPart = deck
	part(area, "DeckTop", Vector3.new(W + 0.2, 0.3, D + 0.2), cf * CFrame.new(0, deckH + 0.15, 0), topCol)
	local floorY = deckH + 0.3
	-- trim around the edge
	for _, t in { { 0, -D / 2, W + 0.6, 0.6 }, { 0, D / 2, W + 0.6, 0.6 } } do
		part(area, "Trim", Vector3.new(t[3], 0.6, t[4]), cf * CFrame.new(t[1], floorY + 0.1, t[2]), trimCol)
	end
	for side = -1, 1, 2 do
		part(area, "Trim", Vector3.new(0.6, 0.6, D - 0.6), cf * CFrame.new(side * W / 2, floorY + 0.1, 0), trimCol)
	end
	-- railings with a gap at the front for the stairs
	local function rail(x0, z0, x1, z1, ext, skipEnds)
		local a = cf * Vector3.new(x0, floorY + 2.4, z0)
		local b = cf * Vector3.new(x1, floorY + 2.4, z1)
		local dir = (b - a).Unit
		beam(area, "Rail", a - dir * ext, b + dir * ext, 0.4, trimCol)
		local n = math.max(1, math.floor((b - a).Magnitude / 4))
		for i = (if skipEnds then 1 else 0), (if skipEnds then n - 1 else n) do
			local p = a:Lerp(b, i / n) - Vector3.new(0, 1.2, 0)
			part(area, "Baluster", Vector3.new(0.4, 2.4, 0.4), CFrame.new(p), trimCol)
		end
	end
	rail(-W / 2 + 0.6, -D / 2 + 0.6, -5, -D / 2 + 0.6, 0.2)
	rail(5, -D / 2 + 0.6, W / 2 - 0.6, -D / 2 + 0.6, 0.2)
	rail(-W / 2 + 0.6, -D / 2 + 0.6, -W / 2 + 0.6, D / 2 - 0.6, -0.2, true)
	rail(W / 2 - 0.6, -D / 2 + 0.6, W / 2 - 0.6, D / 2 - 0.6, -0.2, true)
	rail(-W / 2 + 0.6, D / 2 - 0.6, W / 2 - 0.6, D / 2 - 0.6, 0.2)
	-- stairs down to the path
	local steps = math.max(2, math.floor(deckH / 0.8 + 0.5))
	for i = 1, steps do
		local h = floorY * i / steps
		local z = -D / 2 - 0.1 - (steps - i + 0.5) * 1.4
		part(area, "Stair", Vector3.new(8, h, 1.4), cf * CFrame.new(0, h / 2, z), C.white)
		part(area, "Carpet", Vector3.new(4, 0.1, 1.4), cf * CFrame.new(0, h + 0.05, z), tier == "VIP" and C.curtain or C.slate, { collide = false })
	end
	-- gate: posts, a beam with the title, and the barrier only allowed players pass
	local gateCF = cf * CFrame.new(0, floorY, -D / 2 + 0.6)
	for side = -1, 1, 2 do
		part(area, "GatePost", Vector3.new(1, 8, 1), gateCF * CFrame.new(side * 4.6, 4, 0), trimCol)
		part(area, "GateCap", Vector3.new(1.6, 1, 1.6), gateCF * CFrame.new(side * 4.6, 8.5, 0), trimCol)
	end
	local beamPart = part(area, "GateBeam", Vector3.new(10.2, 1.6, 1), gateCF * CFrame.new(0, 7.7, 0), trimCol)
	local gg = surfaceGui(beamPart, "GateGui", Enum.NormalId.Front, 30)
	label(gg, "Text", tier == "VIP" and "VIP ONLY" or "PRO · " .. Config.ProWinsRequired .. "+ WINS", UDim2.new(0.94, 0, 0.84, 0), UDim2.new(0.03, 0, 0.08, 0), C.pureWhite, 3)
	local gate = part(area, tier .. "Gate", Vector3.new(8.2, 6.6, 0.3), gateCF * CFrame.new(0, 3.3, 0), trimCol, { transparency = 0.5, material = Enum.Material.Neon })
	gate:SetAttribute("Tier", tier)
	gate:AddTag("TierGate")

	-- four tables: the front row faces the plaza, the back row faces away
	local tables = folder(area, "Tables")
	local id = 0
	for _, row in { { -10, -1 }, { 12, 1 } } do
		for _, x in { -16, 16 } do
			id += 1
			local pos = cf * Vector3.new(x, floorY, row[1])
			local axis = cf.RightVector * (if row[2] < 0 then -1 else 1)
			buildTable(tables, string.format("%s_%d", tier, id), CFrame.fromMatrix(pos, axis, UP), tier, idBase + id)
		end
	end
	-- potted plants in the corners
	for _, p in { { -28, -(D / 2 - 4) }, { 28, -(D / 2 - 4) }, { -28, D / 2 - 4 }, { 28, D / 2 - 4 } } do
		local pc = cf * CFrame.new(p[1], floorY, p[2])
		part(area, "Pot", Vector3.new(2.4, 1.6, 2.4), pc * CFrame.new(0, 0.8, 0), trimCol)
		part(area, "Plant", Vector3.new(2.2, 2.2, 2.2), pc * CFrame.new(0, 2.7, 0), C.leaf[2])
		part(area, "PlantTop", Vector3.new(1.4, 1.4, 1.4), pc * CFrame.new(0.3, 4.4, -0.2), C.leaf[3])
	end
	floatingText(area, "AreaSign", (cf * CFrame.new(0, floorY + 16, 0)).Position, 30, 7, signTitle, signSub, signCol)
	return area, gateCF
end

tableDeck("VIPArea", cornerFrame(315), "VIP", 4, C.woodDark, C.wood, C.gold, 100, "VIP TABLES", "Win " .. money(Config.Tiers.VIP.Prize) .. " a match!", C.gold)
do
	local proArea, gateCF = tableDeck("ProArea", lookAt(polar(154, 90, 0), ORIGIN), "Pro", 2.5, C.slate, hex("#4A5C82"), C.cyan, 200, "PRO TABLES", Config.ProWinsRequired .. " WINS TO ENTER · Win " .. money(Config.Tiers.Pro.Prize), C.cyan)
	-- a sign next to the gate shows your own progress (the client fills it in)
	local sign = part(proArea, "ProgressSign", Vector3.new(6, 2.4, 0.4), gateCF * CFrame.new(-8.5, 1.4, -0.6), C.navyDark)
	local sg = surfaceGui(sign, "ProgressGui", Enum.NormalId.Front, 40)
	local l = label(sg, "Progress", "You: 0 / " .. Config.ProWinsRequired .. " wins", UDim2.new(0.92, 0, 0.7, 0), UDim2.new(0.04, 0, 0.15, 0), C.cyan, 2)
	l:AddTag("ProProgress")
end

------------------------------------------------------------------------
-- Island edge: studded fence and an invisible safety wall
------------------------------------------------------------------------
local Edge = folder(Scenery, "IslandEdge")
local FENCE_R = 182
for i = 0, 63 do
	local a0, a1 = 360 * i / 64, 360 * (i + 1) / 64
	local p0, p1 = polar(FENCE_R, a0, 0), polar(FENCE_R, a1, 0)
	part(Edge, "FencePost", Vector3.new(0.8, 3.6, 0.8), facing(p0 + Vector3.new(0, 1.8, 0), Vector3.new(0, 1.8, 0)), C.woodDark)
	for _, y in { 1.2, 2.6 } do
		beam(Edge, "FenceRail", p0 + Vector3.new(0, y, 0), p1 + Vector3.new(0, y, 0), 0.4, C.white, { smooth = true })
	end
	local bp0, bp1 = polar(FENCE_R + 1.5, a0, 30), polar(FENCE_R + 1.5, a1, 30)
	local barrier = part(Edge, "EdgeBarrier", Vector3.new(1, 60, (bp1 - bp0).Magnitude + 1), lookAt((bp0 + bp1) / 2, bp1), C.white, { transparency = 1, shadow = false })
	barrier.CanQuery = false
end

------------------------------------------------------------------------
-- Park dressing
------------------------------------------------------------------------
local Trees = folder(Scenery, "Trees")
local Bushes = folder(Scenery, "Bushes")
local Flowers = folder(Scenery, "Flowers")

-- Nudges a block so none of its faces lines up with an earlier block in
-- the same cluster (lined-up faces flicker).
local function axisOf(v, k)
	return if k == 1 then v.X elseif k == 2 then v.Y else v.Z
end
local AXES = { Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1) }
local function unaligned(boxes, centre, size)
	local c = centre
	for _ = 1, 10 do
		local moved = false
		for _, b in boxes do
			for k = 1, 3 do
				local lo, hi = axisOf(c, k) - axisOf(size, k) / 2, axisOf(c, k) + axisOf(size, k) / 2
				if math.abs(lo - axisOf(b.lo, k)) < 0.12 or math.abs(hi - axisOf(b.hi, k)) < 0.12 then
					c += AXES[k] * 0.3
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end
	table.insert(boxes, { lo = c - size / 2, hi = c + size / 2 })
	return c
end

local function voxelTree(pos, s)
	local m = model(Trees, "Tree")
	local trunkH = randRange(6, 8) * s
	part(m, "Roots", Vector3.new(3.2, 1, 3.2) * s, CFrame.new(pos + Vector3.new(0, 0.5 * s, 0)), C.trunkDark)
	local trunk = part(m, "Trunk", Vector3.new(1.8, trunkH, 1.8) * s, CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)), C.trunk)
	m.PrimaryPart = trunk
	part(m, "Branch", Vector3.new(2.6, 1, 1) * s, CFrame.new(pos + Vector3.new(pick({ -1, 1 }) * 1.6 * s, trunkH * 0.62, 0)), C.trunk)
	local blocks = {
		{ 0, 1.6, 0, 8, C.leafDark },
		{ randRange(-2, 2), 3.6, randRange(-2, 2), 6.5, pick(C.leaf) },
		{ randRange(-3.2, -1.6), 2.6, randRange(-1, 1.5), 5, pick(C.leaf) },
		{ randRange(1.6, 3.2), 2.9, randRange(-1.5, 1), 5, pick(C.leaf) },
		{ randRange(-1, 1), 5.8, randRange(-1, 1), 4.2, C.leaf[3] },
	}
	local boxes = {}
	for _, b in blocks do
		local size = Vector3.new(b[4], b[4] * 0.8, b[4]) * s
		local c = unaligned(boxes, pos + Vector3.new(b[1] * s, trunkH + b[2] * s, b[3] * s), size)
		part(m, "Leaves", size, CFrame.new(c), b[5])
	end
end

local function bush(pos, s)
	local m = model(Bushes, "Bush")
	local boxes = {}
	for _, b in {
		{ Vector3.new(3.4, 2.4, 3.4), Vector3.new(0, 1.2, 0), C.leafDark },
		{ Vector3.new(2.6, 2, 2.6), Vector3.new(0.9, 2, 0.3), pick(C.leaf) },
		{ Vector3.new(2.2, 1.8, 2.2), Vector3.new(-0.8, 1.85, -0.5), pick(C.leaf) },
	} do
		local size = b[1] * s
		part(m, "Leaves", size, CFrame.new(unaligned(boxes, pos + b[2] * s, size)), b[3])
	end
end

local FLOWER_COLORS = { hex("#FF5A5F"), hex("#FFD23F"), hex("#FF7EB6"), hex("#FFFFFF"), hex("#B07CFF"), hex("#FF9A1F") }
-- flat pixel flowers made of little studded squares, like the reference
local function flower(parent, p, col)
	local centre = hex("#FFF3D6")
	part(parent, "Petal", Vector3.new(1, 0.25, 1), CFrame.new(p + Vector3.new(0, 0.125, -1)), col, { collide = false })
	part(parent, "Petal", Vector3.new(1, 0.25, 1), CFrame.new(p + Vector3.new(0, 0.125, 1)), col, { collide = false })
	part(parent, "Petal", Vector3.new(1, 0.25, 1), CFrame.new(p + Vector3.new(-1, 0.125, 0)), col, { collide = false })
	part(parent, "Petal", Vector3.new(1, 0.25, 1), CFrame.new(p + Vector3.new(1, 0.125, 0)), col, { collide = false })
	part(parent, "Middle", Vector3.new(1, 0.35, 1), CFrame.new(p + Vector3.new(0, 0.175, 0)), centre, { collide = false })
end
local function flowerPatch(centre)
	local m = model(Flowers, "FlowerPatch")
	local col = pick(FLOWER_COLORS)
	local turns = math.floor(randRange(0, 3.99))
	local function slot(x, z)
		for _ = 1, turns do
			x, z = -z, x
		end
		return centre + Vector3.new(x, 0, z)
	end
	for i, s in { { -3, -1 }, { 0, 2 }, { 3, -2 } } do
		flower(m, slot(s[1], s[2]), i == 2 and pick(FLOWER_COLORS) or col)
	end
	for _, s in { { 3, 2 }, { -2, 3 } } do
		part(m, "Tuft", Vector3.new(1, 0.8, 1), CFrame.new(slot(s[1], s[2]) + Vector3.new(0, 0.4, 0)), C.leafDark, { collide = false })
	end
end

local function freeSpot(pos, margin)
	margin = margin or 0
	local r = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
	local deg = compassOf(pos.X, pos.Z)
	if r < 108 + margin or r > 176 - margin then
		return false
	end
	for _, mid in { 0, 90, 180, 270 } do
		if angleDiff(deg, mid) < 30 + margin / 2 and r < 132 + margin then
			return false
		end
	end
	for _, d in { 45, 135, 225, 315 } do
		if angleDiff(deg, d) < 14 + margin / 2 and r > 120 - margin then
			return false
		end
		if angleDiff(deg, d) < 5 and r < 140 then
			return false
		end
	end
	if angleDiff(deg, 90) < 15 + margin / 2 and r > 126 - margin then
		return false -- the Pro tables
	end
	if angleDiff(deg, 315) < 16 + margin / 2 and r > 118 - margin then
		return false -- the VIP tables
	end
	if angleDiff(deg, 270) < 13 + margin / 2 and r > 136 - margin then
		return false -- the playground
	end
	return true
end

local treeSpots = {}
for _, mid in { 0, 180 } do
	for _, o in { { -24, 146 }, { -14, 166 }, { -4, 150 }, { 6, 168 }, { 15, 146 }, { 24, 164 } } do
		table.insert(treeSpots, { polar(o[2], mid + o[1], 0), randRange(0.95, 1.2) })
	end
end
for _, o in { { 246, 160 }, { 292, 158 }, { 240, 140 }, { 300, 142 }, { 66, 162 }, { 114, 162 } } do
	table.insert(treeSpots, { polar(o[2], o[1], 0), randRange(0.9, 1.1) })
end
for _, d in { 45, 135, 225 } do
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
for _, d in { 45, 135, 225 } do
	for _, o in { -19, -15, 15, 19 } do
		bush(polar(112, d + o, 0), randRange(0.8, 1.1))
	end
end
for _, deg in { 34, 146, 214, 236 } do
	bush(polar(150, deg, 0), randRange(0.9, 1.2))
end
local placed, tries = 0, 0
local flowerSpots = {}
while placed < 30 and tries < 3000 do
	tries += 1
	local p = polar(randRange(110, 174), randRange(0, 360), 0)
	p = Vector3.new(math.floor(p.X), 0, math.floor(p.Z))
	if freeSpot(p, 4) then
		local clear = true
		for _, t in treeSpots do
			if (Vector3.new(t[1].X, 0, t[1].Z) - p).Magnitude < 8 then
				clear = false
				break
			end
		end
		for _, q in flowerSpots do
			if (q - p).Magnitude < 12 then
				clear = false
				break
			end
		end
		if clear then
			flowerPatch(p)
			table.insert(flowerSpots, p)
			placed += 1
		end
	end
end

local function playground(name, cf)
	local m = model(Scenery, name)
	local tower = cf * CFrame.new(-6, 0, 0)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(m, "Post", Vector3.new(0.8, 9.6, 0.8), tower * CFrame.new(sx * 2.8, 4.8, sz * 2.8), C.balloon)
		end
	end
	local platform = part(m, "Platform", Vector3.new(6, 0.6, 6), tower * CFrame.new(0, 5, 0), C.yellow)
	m.PrimaryPart = platform
	for k, s in { 7.6, 5.8, 4, 2.2 } do
		part(m, "Roof", Vector3.new(s, 0.9, s), tower * CFrame.new(0, 10 + (k - 1) * 0.9, 0), C.cup)
	end
	part(m, "Rail", Vector3.new(5.6, 0.5, 0.4), tower * CFrame.new(0, 7, 2.8), C.white)
	part(m, "Rail", Vector3.new(5.6, 0.5, 0.4), tower * CFrame.new(0, 7, -2.8), C.white)
	local top = tower * Vector3.new(3.2, 5.3, 0)
	local bottom = tower * Vector3.new(11, 0.4, 0)
	local slideCF = lookAt((top + bottom) / 2, bottom)
	local len = (bottom - top).Magnitude
	part(m, "Slide", Vector3.new(2.6, 0.4, len), slideCF, C.yellow)
	for side = -1, 1, 2 do
		part(m, "SlideRail", Vector3.new(0.3, 0.9, len - 0.2), slideCF * CFrame.new(side * 1.3, 0.45, 0), C.orange)
	end
	for side = -1, 1, 2 do
		part(m, "LadderRail", Vector3.new(0.4, 5.4, 0.4), tower * CFrame.new(-3.6, 2.7, side), C.white)
	end
	for k = 1, 4 do
		part(m, "Rung", Vector3.new(0.3, 0.3, 2), tower * CFrame.new(-3.6, k * 1.1, 0), C.white)
	end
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
	local ss = cf * CFrame.new(4, 0, -6)
	part(m, "SeesawBase", Vector3.new(1, 1.2, 1.6), ss * CFrame.new(0, 0.6, 0), C.navy)
	part(m, "SeesawPlank", Vector3.new(9, 0.4, 1.2), ss * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, rad(10)), C.green)
end
playground("Playground", lookAt(polar(156, 270, 0), ORIGIN))

local Clouds = folder(Scenery, "Clouds")
for i = 0, 23 do
	local deg = i * 15 + 4
	local r = 190 + (i % 3) * 6
	local y = -8 - (i % 4) * 3
	for j, o in { { 0, 0, 14 }, { 6, 2, 10 }, { -6, 1.5, 11 } } do
		ball(Clouds, "Puff", o[3], polar(r, deg + o[1] * 0.3, y + o[2]) + (polar(1, deg, 0) * (j * 2)), C.cloud, { collide = false, shadow = false })
	end
end
for i = 0, 9 do
	local base = polar(280 + (i % 3) * 40, i * 36 + 10, 25 + (i % 4) * 12)
	local side = UP:Cross(base.Unit).Unit
	for _, o in { { 0, 0, 22 }, { 12, -2, 16 }, { -12, -3, 15 }, { 5, 6, 14 } } do
		ball(Clouds, "SkyPuff", o[3], base + side * o[1] + Vector3.new(0, o[2], 0), C.cloud, { collide = false, shadow = false })
	end
end

------------------------------------------------------------------------
-- Floor chevron template (the client spawns them when you join)
------------------------------------------------------------------------
local Assets = folder(ReplicatedStorage, "Assets")
do
	local m = model(Assets, "FloorChevron")
	local L, alpha = 2.6, rad(40)
	local apexZ = -L * math.cos(alpha) / 2
	for k, s in { -1, 1 } do
		local dir = Vector3.new(math.sin(s * alpha), 0, math.cos(s * alpha))
		local centre = Vector3.new(0, k * 0.01, apexZ) + dir * (L / 2)
		local arm = part(m, "Arm", Vector3.new(0.7, 0.08, L), CFrame.new(centre) * CFrame.Angles(0, s * alpha, 0), C.pureWhite, { collide = false, shadow = false, smooth = true })
		arm.CanQuery = false
		if k == 1 then
			m.PrimaryPart = arm
		end
	end
end

------------------------------------------------------------------------
-- Square studs (when the texture id is set in Config)
------------------------------------------------------------------------
local squareStuds = 0
if Config.SquareStudTexture ~= "" then
	for _, d in Map:GetDescendants() do
		if d:IsA("BasePart") and d.TopSurface == Enum.SurfaceType.Studs then
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
			d.Material = Enum.Material.SmoothPlastic
			new("Texture", { Name = "SquareStuds", Face = Enum.NormalId.Top, Texture = Config.SquareStudTexture, StudsPerTileU = 1, StudsPerTileV = 1 }, d)
			squareStuds += 1
		end
	end
end

------------------------------------------------------------------------
-- Flicker check: same-facing faces of two parts within 0.06 studs of each
-- other, overlapping, would z-fight. List them so they can be fixed.
------------------------------------------------------------------------
local auditZFighting = require("./audit")

local issues = auditZFighting(Workspace)
print(string.format("Flicker check: %d overlapping same-plane face pairs", #issues))
do
	-- group by the kind of pair so every cause shows up once
	local groups, order = {}, {}
	for _, line in issues do
		local a, b = string.match(line, "^(%S+)  <%->  (%S+)")
		local function short(path: string): string
			local parts = string.split(path, ".")
			local n = #parts
			local tail = (parts[n - 2] or "") .. "." .. (parts[n - 1] or "") .. "." .. parts[n]
			return (string.gsub(tail, "_?%d+", "#"))
		end
		local key = short(a) .. "  <->  " .. short(b)
		if not groups[key] then
			groups[key] = { n = 0, example = line }
			table.insert(order, key)
		end
		groups[key].n += 1
	end
	table.sort(order, function(x, y)
		return groups[x].n > groups[y].n
	end)
	for i = 1, math.min(#order, 40) do
		local g = groups[order[i]]
		print(string.format("  %4d  %s", g.n, order[i]))
		print("        e.g. " .. string.match(g.example, "%(.*%)$"))
	end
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
print(string.format("Wrote %s with %d parts; scripts: %d shared, %d server, %d client", OUT_PATH, parts, nShared, nServer, nClient))
if squareStuds > 0 then
	print("Square studs on " .. squareStuds .. " parts")
end
local names = {}
for k in byFolder do
	table.insert(names, k)
end
table.sort(names)
for _, k in names do
	print(string.format("  %-16s %5d parts", k, byFolder[k]))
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
				n.xa = o.TextXAlignment.Name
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
	local meshParts = {}
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpecialMesh") and d.Parent and d.Parent:IsA("BasePart") then
			meshParts[d.Parent] = true
		end
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") then
			local shape = "Block"
			if d.ClassName == "WedgePart" then
				shape = "Wedge"
			elseif meshParts[d] then
				shape = "Ellipsoid"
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
