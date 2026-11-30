--!nocheck
--[[
	Chair, balloon and gift models.

	Shared by the Lune map builder (shop displays, default seats) and the game
	(equipped chairs at tables, balloons in matches, the Mystery Gift), so the
	two always look the same. Roblox types are passed in, which lets the same
	file run in both places:

		local Models = require(Shared.Models)({
			Instance = Instance, CFrame = CFrame, Vector3 = Vector3, Color3 = Color3,
			Enum = Enum, UDim2 = UDim2, Font = Font, NumberRange = NumberRange,
			NumberSequence = NumberSequence, ColorSequence = ColorSequence,
		})

	Rules that keep surfaces from flickering (z-fighting): pieces either sit
	exactly on each other (hidden faces) or stand at least 0.1 studs proud.
	Blocks are Plastic with studs on top; round pieces are smooth.
]]

return function(env)
	local Instance, CFrame, Vector3, Color3, Enum = env.Instance, env.CFrame, env.Vector3, env.Color3, env.Enum
	local UDim2, Font = env.UDim2, env.Font
	local NumberRange, NumberSequence, ColorSequence = env.NumberRange, env.NumberSequence, env.ColorSequence
	local V = Vector3.new
	local rad = math.rad
	local hex = Color3.fromHex
	local UP = V(0, 1, 0)

	-- CFrame.lookAt without relying on the host's implementation
	local function lookAt(pos, target)
		local look = (target - pos).Unit
		local right = look:Cross(UP)
		if right.Magnitude < 1e-6 then
			right = V(1, 0, 0)
		end
		right = right.Unit
		return CFrame.fromMatrix(pos, right, right:Cross(look).Unit)
	end

	local function finish(p, o)
		p.Anchored = true
		p.CanCollide = o.collide == true
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = o.shadow ~= false
	end

	local function block(m, name, size, cf, color, o)
		o = o or {}
		local p = Instance.new(o.class or "Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		if o.material or o.transparency or o.smooth or o.class == "WedgePart" then
			p.Material = o.material or Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
		else
			p.Material = Enum.Material.Plastic
			p.TopSurface = Enum.SurfaceType.Studs
			p.BottomSurface = Enum.SurfaceType.Inlet
		end
		if o.transparency then
			p.Transparency = o.transparency
		end
		if o.reflectance then
			p.Reflectance = o.reflectance
		end
		finish(p, o)
		p.Parent = m
		return p
	end

	local function ellipsoid(m, name, size, cf, color, o)
		o = o or {}
		o.smooth = true
		local p = block(m, name, size, cf, color, o)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	-- upright cylinder: cf's Y axis is the cylinder axis
	local function cylinder(m, name, d, h, cf, color, o)
		o = o or {}
		o.smooth = true
		local p = block(m, name, V(h, d, d), cf * CFrame.Angles(0, 0, rad(90)), color, o)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local function stick(m, name, a, b, thickness, color, o)
		return block(m, name, V(thickness, thickness, (b - a).Magnitude), lookAt((a + b) / 2, b), color, o)
	end

	local function sparkles(parent, color)
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparkles"
		e.Rate = 5
		e.Lifetime = NumberRange.new(1, 1.5)
		e.Speed = NumberRange.new(0.5, 1.2)
		e.Size = NumberSequence.new(0.3, 0)
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Parent = parent
		return e
	end

	local function newModel(parent, name)
		local m = Instance.new("Model")
		m.Name = name
		if parent then
			m.Parent = parent
		end
		return m
	end

	------------------------------------------------------------------
	-- Chairs. f(x, y, z) is a point in the chair's frame: y = 0 on the
	-- floor, the sitter faces -Z, the backrest is at +Z. The seat surface
	-- is SEAT studs above the floor on every chair.
	------------------------------------------------------------------
	local SEAT = 1.45
	local C = {}

	C.ComfyChair = function(m, f, fp)
		local fabric, light, leg = hex("#D93A3A"), hex("#EF5350"), hex("#5D3A1A")
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				block(m, "Foot", V(0.5, 0.25, 0.5), f(sx * 1.2, 0.125, sz * 1.1), leg)
			end
		end
		block(m, "Base", V(3, 0.9, 2.8), f(0, 0.7, 0), fabric)
		block(m, "Cushion", V(1.86, 0.3, 2.1), f(0, SEAT - 0.15, -0.3), light)
		block(m, "Back", V(2.7, 2.4, 0.6), f(0, 2.35, 1.1), fabric)
		block(m, "BackPad", V(2, 1.6, 0.3), f(0, SEAT + 0.95, 0.65), light)
		for sx = -1, 1, 2 do
			block(m, "Arm", V(0.55, 0.8, 2.7), f(sx * 1.225, 1.55, -0.05), fabric)
			block(m, "ArmPad", V(0.65, 0.2, 2.5), f(sx * 1.225, 2.05, -0.1), light)
		end
	end

	local function stool(m, f, fp, top, legColor, o)
		cylinder(m, "Top", 2.5, 0.45, f(0, SEAT - 0.225, 0), top, o)
		cylinder(m, "Rim", 2.62, 0.16, f(0, SEAT - 0.5, 0), legColor, o)
		for i = 0, 3 do
			local a = rad(45 + i * 90)
			local c, s = math.cos(a), math.sin(a)
			stick(m, "Leg", fp(c * 1.15, 0, s * 1.15), fp(c * 0.75, SEAT - 0.55, s * 0.75), 0.32, legColor, o)
		end
		for i = 0, 3 do
			local a0, a1 = rad(45 + i * 90), rad(45 + (i + 1) * 90)
			stick(m, "Brace", fp(math.cos(a0) * 1.0, 0.45, math.sin(a0) * 1.0), fp(math.cos(a1) * 1.0, 0.45, math.sin(a1) * 1.0), 0.2, legColor, o)
		end
	end

	C.WoodenStool = function(m, f, fp)
		stool(m, f, fp, hex("#C98A4B"), hex("#8A5530"), {})
	end

	C.GoldStool = function(m, f, fp)
		stool(m, f, fp, hex("#FFC83D"), hex("#E0A800"), { reflectance = 0.3 })
		sparkles(m:FindFirstChild("Top"), hex("#FFE58A"))
	end

	C.PicnicBench = function(m, f, fp)
		local wood, red, white = hex("#B8742F"), hex("#E53935"), hex("#F4F6FA")
		block(m, "Bench", V(3.2, 0.35, 1.9), f(0, 1.025, 0), wood)
		for i = 0, 3 do
			for j = 0, 1 do
				block(m, "Check", V(0.75, 0.25, 0.85), f(-1.125 + i * 0.75, 1.325, -0.425 + j * 0.85), (i + j) % 2 == 0 and red or white)
			end
		end
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				stick(m, "Leg", fp(sx * 1.3, 0, sz * 0.95), fp(sx * 1.3, 0.85, sz * 0.4), 0.3, wood)
			end
		end
	end

	C.Beanbag = function(m, f)
		local c = hex("#8E44D9")
		ellipsoid(m, "Bag", V(3.1, 1.7, 3.1), f(0, 0.85, 0), c)
		ellipsoid(m, "Back", V(2.8, 2.6, 1.6), f(0, 1.75, 0.85), c)
		ellipsoid(m, "Tag", V(0.5, 0.3, 0.12), f(0.9, 0.9, -1.52), hex("#FFD23F"))
	end

	C.GummySeat = function(m, f)
		local o = { transparency = 0.25 }
		local g = hex("#5BE08F")
		ellipsoid(m, "Base", V(3, 1.5, 2.8), f(0, 0.75, 0), g, o)
		ellipsoid(m, "Back", V(2.8, 2.6, 0.9), f(0, 2.1, 1.05), g, { transparency = 0.25 })
		for sx = -1, 1, 2 do
			ellipsoid(m, "Arm", V(0.7, 1.1, 2.4), f(sx * 1.25, 1.5, 0), g, { transparency = 0.25 })
		end
		-- a gummy bear sitting on the arm
		local bear = hex("#FF4D6D")
		ellipsoid(m, "BearBody", V(0.6, 0.7, 0.5), f(1.25, 2.3, -0.6), bear, { transparency = 0.2 })
		ellipsoid(m, "BearHead", V(0.5, 0.45, 0.45), f(1.25, 2.85, -0.6), bear, { transparency = 0.2 })
		for sx = -1, 1, 2 do
			ellipsoid(m, "BearEar", V(0.18, 0.18, 0.14), f(1.25 + sx * 0.18, 3.08, -0.6), bear, { transparency = 0.2 })
		end
	end

	C.CloudPuff = function(m, f)
		local white, shade = hex("#FFFFFF"), hex("#DCE6F5")
		ellipsoid(m, "Under", V(3, 0.9, 2.8), f(0, 0.55, 0), shade)
		for _, p in { { -0.8, 1.0, -0.5, 1.6 }, { 0.8, 1.0, -0.5, 1.6 }, { -0.8, 1.0, 0.5, 1.6 }, { 0.8, 1.0, 0.5, 1.6 }, { 0, 1.15, 0, 1.8 } } do
			ellipsoid(m, "Puff", V(p[4], p[4] * 0.6, p[4]), f(p[1], p[2], p[3]), white)
		end
		for _, p in { { -0.75, 2.3, 1.0 }, { 0.75, 2.3, 1.0 }, { 0, 3.0, 1.1 }, { -1.15, 1.75, 0.3 }, { 1.15, 1.75, 0.3 } } do
			ellipsoid(m, "BackPuff", V(1.5, 1.3, 1.1), f(p[1], p[2], p[3]), white)
		end
	end

	C.LawnChair = function(m, f, fp)
		local metal, blue, white = hex("#C9D1DB"), hex("#2F7DE1"), hex("#F4F6FA")
		for sx = -1, 1, 2 do
			stick(m, "Leg", fp(sx * 1.25, 0, -1.0), fp(sx * 1.25, 1.3, 0.9), 0.18, metal)
			stick(m, "Leg", fp(sx * 1.25, 0, 1.0), fp(sx * 1.25, 1.3, -0.9), 0.18, metal)
			stick(m, "ArmPost", fp(sx * 1.25, 1.3, -0.95), fp(sx * 1.25, 2.1, -0.95), 0.18, metal)
			stick(m, "ArmRest", fp(sx * 1.25, 2.1, -1.05), fp(sx * 1.25, 2.1, 1.1), 0.22, metal)
		end
		for i = 0, 4 do
			block(m, "SeatStrap", V(0.46, 0.12, 2), f(-1 + i * 0.5, SEAT - 0.06, 0), i % 2 == 0 and blue or white)
		end
		local back = f(0, SEAT, 1.05) * CFrame.Angles(rad(15), 0, 0)
		for sx = -1, 1, 2 do
			block(m, "BackTube", V(0.18, 2.8, 0.18), back * CFrame.new(sx * 1.2, 1.4, 0), metal, { smooth = true })
		end
		for k = 0, 5 do
			block(m, "BackStrap", V(2.2, 0.42, 0.12), back * CFrame.new(0, 0.3 + k * 0.45, 0), k % 2 == 0 and blue or white)
		end
	end

	local function throneBase(m, f, cushion, body, trim)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				ellipsoid(m, "Foot", V(0.55, 0.45, 0.55), f(sx * 1.15, 0.22, sz * 1.0), trim, { reflectance = 0.2 })
			end
		end
		block(m, "Base", V(2.7, 0.75, 2.5), f(0, 0.8, 0), body)
		block(m, "Cushion", V(2.2, 0.28, 2.05), f(0, SEAT - 0.14, -0.1), cushion)
		for sx = -1, 1, 2 do
			block(m, "Arm", V(0.4, 0.55, 2.4), f(sx * 1.35, 1.45, -0.05), trim)
			ellipsoid(m, "ArmKnob", V(0.6, 0.6, 0.6), f(sx * 1.35, 1.8, -1.25), trim, { reflectance = 0.2 })
		end
	end

	C.MiniThrone = function(m, f)
		local gold, purple, velvet = hex("#FFC83D"), hex("#5E2A9C"), hex("#8E4FD6")
		throneBase(m, f, velvet, purple, gold)
		block(m, "Back", V(2.5, 3.3, 0.5), f(0, 2.825, 1.0), velvet)
		block(m, "Frame", V(2.9, 3.7, 0.3), f(0, 2.95, 1.35), gold)
		for sx = -1, 1, 2 do
			block(m, "Spire", V(0.5, 0.9, 0.5), f(sx * 1.2, 5.2, 1.35), gold)
		end
		block(m, "Crest", V(1.0, 0.9, 0.5), f(0, 5.25, 1.35), gold)
		ellipsoid(m, "Jewel", V(0.55, 0.55, 0.3), f(0, 4.2, 0.65), hex("#E53935"))
	end

	C.RacingSeat = function(m, f)
		local black, red, white, metal = hex("#222428"), hex("#E53935"), hex("#F4F6FA"), hex("#9AA3AE")
		block(m, "Plate", V(2.2, 0.2, 2.2), f(0, 0.1, 0), metal)
		block(m, "Post", V(0.6, 0.8, 0.6), f(0, 0.6, 0), black)
		block(m, "Seat", V(2.3, 0.45, 2.3), f(0, SEAT - 0.225, 0), black)
		for sx = -1, 1, 2 do
			block(m, "Bolster", V(0.42, 0.75, 2.3), f(sx * 1.36, SEAT + 0.15, 0), red)
		end
		local back = f(0, SEAT - 0.2, 1.05) * CFrame.Angles(rad(10), 0, 0)
		block(m, "Back", V(2.3, 3.2, 0.5), back * CFrame.new(0, 1.6, 0), black)
		for sx = -1, 1, 2 do
			block(m, "BackBolster", V(0.42, 2.2, 0.7), back * CFrame.new(sx * 1.36, 1.3, -0.1), red)
		end
		block(m, "Stripe", V(0.45, 3.0, 0.1), back * CFrame.new(0, 1.6, -0.3), white)
		block(m, "Headrest", V(1.4, 0.7, 0.6), back * CFrame.new(0, 3.55, 0), black)
	end

	C.CandySwing = function(m, f)
		local pink, white = hex("#FF7EB6"), hex("#F4F6FA")
		for sx = -1, 1, 2 do
			for k = 0, 7 do
				block(m, "Post", V(0.45, 0.6, 0.45), f(sx * 1.75, 0.3 + k * 0.6, 0), k % 2 == 0 and pink or white)
			end
			block(m, "Rope", V(0.1, 3.35, 0.1), f(sx * 1.05, SEAT + 1.675, 0), white, { smooth = true })
			cylinder(m, "LollyStick", 0.12, 0.8, f(sx * 1.75, 5.2, 0), white)
			cylinder(m, "Lolly", 0.9, 0.18, f(sx * 1.75, 5.8, 0) * CFrame.Angles(rad(90), 0, 0), sx < 0 and hex("#FF4D6D") or hex("#7FC4FF"))
		end
		block(m, "TopBar", V(4, 0.4, 0.5), f(0, 5.0, 0), pink)
		block(m, "Seat", V(2.4, 0.3, 1.5), f(0, SEAT - 0.15, 0), pink)
	end

	C.RocketSeat = function(m, f)
		local white, red, metal = hex("#F4F6FA"), hex("#E53935"), hex("#9AA3AE")
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				block(m, "Leg", V(0.3, 0.8, 0.3), f(sx * 0.95, 0.4, sz * 0.95), metal)
			end
		end
		block(m, "Seat", V(2.4, 0.65, 2.3), f(0, SEAT - 0.325, 0), white)
		block(m, "Back", V(2.4, 3.0, 0.55), f(0, SEAT + 1.5, 1.05), white)
		ellipsoid(m, "Nose", V(2.2, 1.8, 1.0), f(0, SEAT + 3.4, 1.05), red)
		cylinder(m, "Window", 1.0, 0.12, f(0, SEAT + 1.8, 0.71) * CFrame.Angles(rad(90), 0, 0), hex("#4FC3F7"))
		cylinder(m, "WindowRim", 1.25, 0.1, f(0, SEAT + 1.8, 0.76) * CFrame.Angles(rad(90), 0, 0), metal)
		for sx = -1, 1, 2 do
			block(m, "Fin", V(0.2, 1.4, 1.4), f(sx * 1.32, SEAT + 0.4, 1.0), red)
		end
		ellipsoid(m, "Flame", V(1.4, 1.0, 1.4), f(0, 0.5, 0), hex("#FF9A1F"), { material = Enum.Material.Neon, shadow = false })
		ellipsoid(m, "FlameCore", V(0.8, 0.75, 0.8), f(0, 0.42, 0), hex("#FFE066"), { material = Enum.Material.Neon, shadow = false })
	end

	C.PizzaSeat = function(m, f, fp, frame)
		local cheese, crust, pepperoni, wood = hex("#FFD23F"), hex("#D9893A"), hex("#C62828"), hex("#8A5530")
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				block(m, "Leg", V(0.3, 1.1, 0.3), f(sx * 0.8, 0.55, sz * 0.7), wood)
			end
		end
		-- the slice: two wedges laid flat make a triangle pointing forward
		local L, W, T = 2.8, 2.8, 0.35
		local function flatWedge(side)
			local centre = fp(side * W / 4, SEAT - T / 2, 0)
			local yAxis = frame.RightVector * side
			local xAxis = yAxis:Cross(frame.LookVector * -1)
			local cf = CFrame.fromMatrix(centre, xAxis, yAxis)
			block(m, "Slice", V(T, W / 2, L), cf, cheese, { class = "WedgePart" })
		end
		flatWedge(1)
		flatWedge(-1)
		block(m, "Crust", V(3.0, 0.6, 0.6), f(0, SEAT, L / 2), crust)
		block(m, "CrustBack", V(2.8, 2.2, 0.6), f(0, SEAT + 1.3, L / 2 + 0.05), crust)
		for _, p in { { -0.7, SEAT + 1.6 }, { 0.65, SEAT + 1.0 }, { 0.2, SEAT + 2.05 } } do
			cylinder(m, "Pepperoni", 0.75, 0.12, f(p[1], p[2], L / 2 - 0.31) * CFrame.Angles(rad(90), 0, 0), pepperoni)
		end
		for _, p in { { -0.4, -0.2 }, { 0.3, 0.4 } } do
			cylinder(m, "Topping", 0.6, 0.12, f(p[1], SEAT + 0.06, p[2]), pepperoni)
		end
	end

	C.DiscoChair = function(m, f)
		local black = hex("#1E1E28")
		local colors = { hex("#FF3B6B"), hex("#FFD23F"), hex("#3CE07A"), hex("#3CA0FF"), hex("#B05CFF") }
		block(m, "Base", V(2.6, 1.2, 2.5), f(0, 0.6, 0), black)
		block(m, "Seat", V(2.6, 0.12, 2.5), f(0, 1.26, 0), black)
		local n = 0
		for i = 0, 3 do
			for j = 0, 3 do
				n += 1
				block(m, "Tile", V(0.55, 0.12, 0.52), f(-0.93 + i * 0.62, SEAT - 0.06, -0.93 + j * 0.62), colors[n % #colors + 1], { material = Enum.Material.Neon })
			end
		end
		block(m, "Back", V(2.6, 3.0, 0.5), f(0, SEAT + 1.5, 1.0), black)
		for i = 0, 3 do
			for j = 0, 4 do
				n += 1
				block(m, "BackTile", V(0.55, 0.5, 0.12), f(-0.93 + i * 0.62, SEAT + 0.35 + j * 0.58, 0.69), colors[n % #colors + 1], { material = Enum.Material.Neon })
			end
		end
	end

	C.RainbowThrone = function(m, f)
		local gold = hex("#FFC83D")
		throneBase(m, f, hex("#FFFFFF"), hex("#F4F6FA"), gold)
		local rainbow = { "#FF3B3B", "#FF9A1F", "#FFE03B", "#43C94B", "#2F8BFF", "#5B4BDB", "#B05CFF" }
		for i, h in rainbow do
			block(m, "Stripe", V(0.36, 3.3, 0.5), f(-1.08 + (i - 1) * 0.36, 2.825, 1.0), hex(h))
		end
		block(m, "Frame", V(2.9, 3.7, 0.3), f(0, 2.95, 1.35), gold)
		block(m, "CrownBand", V(1.6, 0.45, 0.4), f(0, 5.05, 1.35), gold)
		for i = -1, 1 do
			block(m, "CrownPoint", V(0.35, 0.55, 0.3), f(i * 0.6, 5.55, 1.35), gold)
		end
	end

	C.ToiletThrone = function(m, f)
		local porcelain, gold, red = hex("#F4F6FA"), hex("#FFC83D"), hex("#C62828")
		block(m, "Carpet", V(3.2, 0.2, 3.4), f(0, 0.1, 0.1), red)
		block(m, "Pedestal", V(1.4, 0.8, 1.6), f(0, 0.6, 0.1), porcelain)
		ellipsoid(m, "Bowl", V(2.3, 0.9, 2.7), f(0, 1.05, -0.05), porcelain)
		cylinder(m, "SeatRing", 2.2, 0.16, f(0, SEAT - 0.08, -0.1), gold, { reflectance = 0.2 })
		block(m, "Tank", V(2.4, 2.2, 0.9), f(0, 2.1, 1.15), porcelain)
		block(m, "TankLid", V(2.6, 0.3, 1.1), f(0, 3.35, 1.15), gold)
		block(m, "Handle", V(0.5, 0.15, 0.3), f(-0.85, 2.9, 0.62), gold)
		block(m, "CrownBand", V(1.3, 0.35, 0.8), f(0, 3.675, 1.15), gold)
		for i = -1, 1 do
			block(m, "CrownPoint", V(0.3, 0.45, 0.3), f(i * 0.45, 4.075, 1.15), gold)
		end
		ellipsoid(m, "Jewel", V(0.3, 0.3, 0.15), f(0, 3.68, 0.7), hex("#3CA0FF"))
	end

	C.VIPGoldChair = function(m, f)
		local gold, purple, leg = hex("#FFC83D"), hex("#7B2CBF"), hex("#B8860B")
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				block(m, "Foot", V(0.5, 0.25, 0.5), f(sx * 1.2, 0.125, sz * 1.1), leg)
			end
		end
		block(m, "Base", V(3, 0.9, 2.8), f(0, 0.7, 0), gold, { reflectance = 0.2 })
		block(m, "Cushion", V(1.86, 0.3, 2.1), f(0, SEAT - 0.15, -0.3), purple)
		block(m, "Back", V(2.7, 2.6, 0.6), f(0, 2.45, 1.1), gold, { reflectance = 0.2 })
		block(m, "BackPad", V(2, 1.7, 0.3), f(0, SEAT + 1.0, 0.65), purple)
		for sx = -1, 1, 2 do
			block(m, "Arm", V(0.55, 0.8, 2.7), f(sx * 1.225, 1.55, -0.05), gold, { reflectance = 0.2 })
			block(m, "ArmPad", V(0.65, 0.2, 2.5), f(sx * 1.225, 2.05, -0.1), purple)
		end
		block(m, "CrownBand", V(1.3, 0.35, 0.4), f(0, 3.925, 1.1), gold)
		for i = -1, 1 do
			block(m, "CrownPoint", V(0.3, 0.45, 0.3), f(i * 0.45, 4.325, 1.1), gold)
		end
	end

	local Chair = {}
	Chair.SeatHeight = SEAT

	-- Builds chair `id` standing on `floorCF` (LookVector = way the sitter faces).
	function Chair.build(id, floorCF, parent)
		local builder = C[id] or C.ComfyChair
		local m = newModel(nil, id)
		local function f(x, y, z)
			return floorCF * CFrame.new(x, y, z)
		end
		local function fp(x, y, z)
			return (floorCF * CFrame.new(x, y, z)).Position
		end
		builder(m, f, fp, floorCF)
		local first = m:FindFirstChildWhichIsA("BasePart")
		if first then
			m.PrimaryPart = first
		end
		m.Parent = parent
		return m
	end

	function Chair.has(id)
		return C[id] ~= nil
	end

	------------------------------------------------------------------
	-- Balloons. Origin at the knot; the balloon body grows along +Y.
	-- The game scales the whole model with Model:ScaleTo as it fills.
	------------------------------------------------------------------
	local B = {
		ClassicBlue = { color = "#1E6FE8" },
		PartyRed = { color = "#E53935" },
		PolkaDot = { color = "#FF6F91", decor = "dots" },
		StripeCandy = { color = "#FFB3DE", decor = "stripes" },
		Smiley = { color = "#FFD23F", decor = "smiley" },
		Galaxy = { color = "#1B1446", decor = "stars" },
		ShinyChrome = { color = "#D9DEE6", reflectance = 0.55 },
		GummyBear = { color = "#FF9F1C", transparency = 0.3 },
		Watermelon = { color = "#3DBE4A", decor = "melon" },
		Lava = { color = "#3A0D06", decor = "lava" },
		RainbowSwirl = { color = "#B06CFF", decor = "rainbow" },
		Golden = { color = "#FFC83D", reflectance = 0.35, decor = "sparkle" },
		Dragon = { color = "#2E7D32", decor = "dragon" },
	}
	local RX, RY = 1.0, 1.18 -- body semi-axes (x/z and y)
	local BODY_Y = 1.45 -- body centre above the knot

	local Balloon = {}
	Balloon.BodyHeight = BODY_Y + RY

	local function surfacePoint(bcf, azimuth, elevation, out)
		local ce = math.cos(elevation)
		local local3 = V(math.sin(azimuth) * ce * RX * out, math.sin(elevation) * RY * out, -math.cos(azimuth) * ce * RX * out)
		return bcf * CFrame.new(local3)
	end

	function Balloon.build(id, parent, knotCF)
		local spec = B[id] or B.ClassicBlue
		local m = newModel(nil, "Balloon")
		local color = hex(spec.color)
		local knot = ellipsoid(m, "Knot", V(0.42, 0.3, 0.42), knotCF * CFrame.new(0, 0.12, 0), color)
		cylinder(m, "Neck", 0.32, 0.4, knotCF * CFrame.new(0, 0.42, 0), color)
		local bcf = knotCF * CFrame.new(0, BODY_Y, 0)
		local body = ellipsoid(m, "Body", V(RX * 2, RY * 2, RX * 2), bcf, color, {
			reflectance = spec.reflectance,
			transparency = spec.transparency,
		})
		ellipsoid(m, "Shine", V(0.45, 0.6, 0.2), surfacePoint(bcf, rad(-35), rad(35), 1.0), hex("#FFFFFF"), { transparency = 0.35, shadow = false })

		local decor = spec.decor
		local function band(y, col)
			local r = RX * math.sqrt(math.max(0, 1 - (y / RY) ^ 2))
			cylinder(m, "Band", 2 * r + 0.12, 0.2, bcf * CFrame.new(0, y, 0), col)
		end
		local function meridian(yaw, col)
			-- a vertical stripe: an upright ellipse slab through the body
			return ellipsoid(m, "Stripe", V(0.18, RY * 2 + 0.12, RX * 2 + 0.12), bcf * CFrame.Angles(0, rad(yaw), 0), col)
		end
		if decor == "dots" then
			for i = 0, 9 do
				local az = rad(i * 72 + (i >= 5 and 36 or 0))
				local el = rad(i >= 5 and -25 or 25)
				ellipsoid(m, "Dot", V(0.4, 0.4, 0.16), surfacePoint(bcf, az, el, 1.0) * CFrame.Angles(el, 0, 0), hex("#FFFFFF"))
			end
		elseif decor == "stripes" then
			for _, y in { -0.65, 0, 0.65 } do
				band(y, hex("#FFFFFF"))
			end
		elseif decor == "smiley" then
			for _, az in { 0, 180 } do
				for sx = -1, 1, 2 do
					ellipsoid(m, "Eye", V(0.18, 0.3, 0.12), surfacePoint(bcf, rad(az + sx * 18), rad(18), 1.0), hex("#1B1B1B"))
				end
				for k = -2, 2 do
					ellipsoid(m, "Smile", V(0.16, 0.16, 0.1), surfacePoint(bcf, rad(az + k * 11), rad(-14 - (2 - math.abs(k)) * 5), 1.0), hex("#1B1B1B"))
				end
			end
		elseif decor == "stars" then
			for i = 0, 13 do
				ellipsoid(m, "Star", V(0.14, 0.14, 0.14), surfacePoint(bcf, rad(i * 53), rad(((i * 37) % 120) - 60), 1.01), hex("#FFFFFF"), { material = Enum.Material.Neon, shadow = false })
			end
		elseif decor == "melon" then
			for _, yaw in { 0, 60, 120 } do
				meridian(yaw, hex("#1E7A2B"))
			end
		elseif decor == "lava" then
			for i = 0, 9 do
				ellipsoid(m, "Crack", V(0.32, 0.22, 0.12), surfacePoint(bcf, rad(i * 61), rad(((i * 41) % 100) - 50), 1.0), hex("#FF9A1F"), { material = Enum.Material.Neon, shadow = false })
			end
			local e = sparkles(body, hex("#FF9A1F"))
			e.Rate = 8
		elseif decor == "rainbow" then
			local cols = { "#FF3B3B", "#FF9A1F", "#FFE03B", "#43C94B", "#2F8BFF" }
			for i, h in cols do
				band(-0.84 + (i - 1) * 0.42, hex(h))
			end
		elseif decor == "sparkle" then
			sparkles(body, hex("#FFFFFF"))
		elseif decor == "dragon" then
			for i = 0, 11 do
				ellipsoid(m, "Scale", V(0.36, 0.26, 0.12), surfacePoint(bcf, rad(i * 47), rad(((i * 29) % 90) - 30), 1.0), hex("#7CB342"))
			end
			for sx = -1, 1, 2 do
				local hornBase = surfacePoint(bcf, rad(90 * sx), rad(55), 0.95)
				block(m, "Horn", V(0.22, 0.7, 0.22), hornBase * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, rad(-20 * sx)), hex("#FFF3D6"), { smooth = true })
			end
		end
		m.PrimaryPart = knot
		m.Parent = parent
		return m
	end

	function Balloon.has(id)
		return B[id] ~= nil
	end

	------------------------------------------------------------------
	-- Gift boxes: the Mystery Gift that follows you and the Daily Reward
	------------------------------------------------------------------
	local GIFT_STYLES = {
		Mystery = { box = "#2B1F4A", ribbon = "#A45CFF", bow = "#FFC83D", mark = "?" },
		Daily = { box = "#E53935", ribbon = "#FFD23F", bow = "#FFD23F" },
	}

	local Gift = {}

	-- cf: frame at the bottom centre of the box. s: edge length of the box.
	function Gift.build(style, parent, cf, s)
		s = s or 2.4
		local st = GIFT_STYLES[style] or GIFT_STYLES.Mystery
		local m = newModel(nil, style .. "Gift")
		local boxCol, ribCol, bowCol = hex(st.box), hex(st.ribbon), hex(st.bow)
		local h = s * 0.82
		local body = block(m, "Box", V(s, h, s), cf * CFrame.new(0, h / 2, 0), boxCol)
		local lidH = s * 0.24
		local lidW = s * 1.08 + 0.16
		block(m, "Lid", V(lidW, lidH, lidW), cf * CFrame.new(0, h + lidH / 2, 0), boxCol)
		local rw = s * 0.2
		block(m, "RibbonX", V(s + 0.2, h + 0.2, rw), cf * CFrame.new(0, h / 2, 0), ribCol, { smooth = true })
		block(m, "RibbonZ", V(rw + 0.02, h + 0.2, s + 0.22), cf * CFrame.new(0, h / 2, 0), ribCol, { smooth = true })
		block(m, "LidRibbonX", V(lidW + 0.2, lidH + 0.1, rw), cf * CFrame.new(0, h + lidH / 2 + 0.05, 0), ribCol, { smooth = true })
		block(m, "LidRibbonZ", V(rw, lidH + 0.1, lidW + 0.2), cf * CFrame.new(0, h + lidH / 2 + 0.05, 0), ribCol, { smooth = true })
		local top = h + lidH + 0.1
		for sx = -1, 1, 2 do
			ellipsoid(m, "BowLoop", V(s * 0.42, s * 0.28, s * 0.2), cf * CFrame.new(sx * s * 0.2, top + s * 0.12, 0) * CFrame.Angles(0, 0, rad(25 * sx)), bowCol)
			ellipsoid(m, "BowTail", V(s * 0.12, s * 0.06, s * 0.3), cf * CFrame.new(sx * s * 0.12, top + 0.02, s * 0.12 * sx), bowCol)
		end
		ellipsoid(m, "BowKnot", V(s * 0.17, s * 0.15, s * 0.17), cf * CFrame.new(0, top + s * 0.07, 0), bowCol)
		if st.mark then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
				local g = Instance.new("SurfaceGui")
				g.Name = "Mark"
				g.Face = face
				g.LightInfluence = 0
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = 50
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.Size = UDim2.new(0.34, 0, 0.5, 0)
				t.Position = UDim2.new(0.05, 0, 0.08, 0)
				t.Text = st.mark
				t.TextScaled = true
				t.TextColor3 = hex("#FFD23F")
				t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
				t.Parent = g
				g.Parent = body
			end
		end
		m.PrimaryPart = body
		m.Parent = parent
		return m
	end

	return { Chair = Chair, Balloon = Balloon, Gift = Gift }
end
