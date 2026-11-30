--!strict
--[[
	Draws every table locally from its replicated attributes: the cup sliding
	and tipping off the end, both balloons growing in the players' hands, the
	air stream (bent by each player's aim), the table label and the overtime
	tilt. Nothing here changes game state.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local State = require(script.Parent:WaitForChild("State"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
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


type SideVisual = {
	balloon: Model?,
	skin: string,
	stream: ParticleEmitter?,
	puff: ParticleEmitter?,
	lastFill: number,
	pop: number,
}

type Visual = {
	model: Model,
	track: BasePart,
	cup: Model?,
	cupOffset: CFrame,
	tilt: { { part: BasePart, cf0: CFrame } },
	trackCF0: CFrame,
	shownP: number,
	fallStart: number?,
	fallDir: number,
	sides: { [string]: SideVisual },
}

local TableVisuals = {}
local visuals: { [Model]: Visual } = {}
local container: Folder

local function seatOf(model: Model, side: string): Seat?
	return model:FindFirstChild("Seat_" .. side) :: Seat?
end

local function occupantModel(model: Model, side: string): Model?
	local seat = seatOf(model, side)
	local hum = seat and seat.Occupant
	return if hum and hum.Parent and hum.Parent:IsA("Model") then hum.Parent else nil
end

local function register(model: Model)
	if visuals[model] then
		return
	end
	local track = model:WaitForChild("Track", 10) :: BasePart?
	if not track then
		return
	end
	local cup = model:FindFirstChild("Cup") :: Model?
	local tiltParts = {}
	for _, name in { "Track", "EdgeA", "EdgeB" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			table.insert(tiltParts, { part = p, cf0 = p.CFrame })
			for _, child in p:GetChildren() do
				if child:IsA("BasePart") then
					table.insert(tiltParts, { part = child, cf0 = child.CFrame })
				end
			end
		end
	end
	local decor = model:FindFirstChild("Decor")
	if decor then
		for _, d in decor:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Lip" then
				table.insert(tiltParts, { part = d, cf0 = d.CFrame })
			end
		end
	end
	visuals[model] = {
		model = model,
		track = track,
		cup = cup,
		cupOffset = if cup then track.CFrame:ToObjectSpace(cup:GetPivot()) else CFrame.new(),
		tilt = tiltParts,
		trackCF0 = track.CFrame,
		shownP = 0,
		fallStart = nil,
		fallDir = 0,
		sides = {
			A = { balloon = nil, skin = "", stream = nil, puff = nil, lastFill = 0, pop = 0 },
			B = { balloon = nil, skin = "", stream = nil, puff = nil, lastFill = 0, pop = 0 },
		},
	}
end

local function unregister(model: Model)
	local v = visuals[model]
	if not v then
		return
	end
	for _, s in v.sides do
		if s.balloon then
			s.balloon:Destroy()
		end
	end
	visuals[model] = nil
end

local function makeBalloon(v: Visual, side: string, skin: string): SideVisual
	local s = v.sides[side]
	if s.balloon then
		s.balloon:Destroy()
	end
	local b = Models.Balloon.build(skin, container, CFrame.new())
	for _, d in b:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	local knot = b.PrimaryPart :: BasePart
	local stream = Instance.new("ParticleEmitter")
	stream.Name = "Stream"
	stream.EmissionDirection = Enum.NormalId.Bottom
	stream.Rate = 70
	stream.Lifetime = NumberRange.new(0.35, 0.55)
	stream.Speed = NumberRange.new(16, 20)
	stream.SpreadAngle = Vector2.new(7, 7)
	stream.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.4) })
	stream.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	stream.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
	stream.LightEmission = 0.3
	stream.Enabled = false
	stream.Parent = knot
	local puff = Instance.new("ParticleEmitter")
	puff.Name = "Puff"
	puff.EmissionDirection = Enum.NormalId.Top
	puff.Rate = 0
	puff.Lifetime = NumberRange.new(0.25, 0.4)
	puff.Speed = NumberRange.new(4, 7)
	puff.SpreadAngle = Vector2.new(50, 50)
	puff.Size = NumberSequence.new(0.35, 0)
	puff.Color = ColorSequence.new(Color3.new(1, 1, 1))
	puff.Parent = knot
	s.balloon = b
	s.skin = skin
	s.stream = stream
	s.puff = puff
	return s
end

local function tiltTable(v: Visual, angle: number)
	local centre = v.trackCF0
	local rot = centre * CFrame.Angles(0, 0, angle) * centre:Inverse()
	for _, t in v.tilt do
		t.part.CFrame = rot * t.cf0
	end
end

local function updateLabel(v: Visual)
	local m = v.model
	local billboard = m:FindFirstChild("Billboard")
	local gui = billboard and billboard:FindFirstChild("Label")
	local top = gui and gui:FindFirstChild("Players") :: TextLabel?
	local bottom = gui and gui:FindFirstChild("Prize") :: TextLabel?
	if not top or not bottom then
		return
	end
	local state = m:GetAttribute("State")
	local tier = (m:GetAttribute("Tier") :: string?) or "Normal"
	local tierInfo = (Config.Tiers :: any)[tier] or Config.Tiers.Normal
	local tierColor = Color3.fromHex(tierInfo.Color)
	local prize = (m:GetAttribute("ShownPrize") :: number?) or (m:GetAttribute("Prize") :: number?) or 0
	local prefix = if tierInfo.Label ~= "" then tierInfo.Label .. " · " else ""
	local count = (m:GetAttribute("Count") :: number?) or 0
	local seatedHere = State.tableId() == m.Name
	if state == "Idle" then
		top.Text = prefix .. "0/2 Players"
		top.TextColor3 = Color3.new(1, 1, 1)
		bottom.Text = "Win " .. Format.cash(prize)
		bottom.TextColor3 = tierColor
	elseif state == "Waiting" then
		top.Text = "Waiting for players (" .. count .. "/2)"
		top.TextColor3 = Color3.new(1, 1, 1)
		if seatedHere then
			bottom.Text = prefix .. "Win " .. Format.cash(prize)
			bottom.TextColor3 = tierColor
		else
			bottom.Text = "▼ PLAY HERE! ▼"
			bottom.TextColor3 = Color3.fromRGB(255, 210, 46)
		end
	elseif state == "FindingBot" or state == "Countdown" then
		top.Text = "PLAYING FOR " .. Format.cash(prize)
		top.TextColor3 = tierColor
		bottom.Text = "Get ready!"
		bottom.TextColor3 = Color3.new(1, 1, 1)
	elseif state == "Results" then
		local w = m:GetAttribute("Winner")
		local name = if w == "A" or w == "B" then (m:GetAttribute("Name" .. w) :: string?) or "" else ""
		top.Text = name .. " WINS!"
		top.TextColor3 = Color3.fromRGB(255, 210, 46)
		local streak = (m:GetAttribute("WinStreak") :: number?) or 0
		bottom.Text = if streak > 1 then "🔥 " .. streak .. " Win Streak" else Format.cash(prize)
		bottom.TextColor3 = if streak > 1 then Color3.fromRGB(255, 148, 36) else tierColor
	else
		local a = (m:GetAttribute("ScoreA") :: number?) or 0
		local b = (m:GetAttribute("ScoreB") :: number?) or 0
		top.Text = string.format("%d - %d", a, b)
		top.TextColor3 = Color3.new(1, 1, 1)
		bottom.Text = prefix .. Format.cash(prize)
		bottom.TextColor3 = tierColor
	end
end

local function updateVisual(v: Visual, dt: number)
	local m = v.model
	local state = m:GetAttribute("State")
	local active = state == "Countdown" or state == "RoundIntro" or state == "Playing" or state == "RoundOver" or state == "Results"

	-- overtime tilt
	local p = (m:GetAttribute("CupP") :: number?) or 0
	local tilt = if state == "Playing" then (m:GetAttribute("Tilt") :: number?) or 0 else 0
	local angle = -math.sign(p) * tilt * math.rad(4)
	tiltTable(v, angle)

	-- cup
	if v.cup then
		local fall = (m:GetAttribute("Fall") :: number?) or 0
		if fall ~= 0 and active then
			if not v.fallStart then
				v.fallStart = os.clock()
				v.fallDir = fall
			end
		else
			v.fallStart = nil
		end
		local track = v.track
		if v.fallStart then
			local t = math.min((os.clock() - v.fallStart) / 0.9, 1)
			local x = v.fallDir * (5.4 + 1.6 * math.min(t * 2.2, 1))
			local drop = if t > 0.35 then ((t - 0.35) / 0.65) ^ 2 * 2.6 else 0
			local spin = math.min(t * 1.6, 1) * math.rad(100) * -v.fallDir
			v.cup:PivotTo(track.CFrame * CFrame.new(x, -drop, 0) * v.cupOffset * CFrame.Angles(0, 0, spin))
		else
			local target = if active then p else 0
			v.shownP += (target - v.shownP) * math.clamp(dt * 14, 0, 1)
			local edge = math.max(0, math.abs(v.shownP) - 0.6) / 0.3
			local rock = math.sin(os.clock() * 28) * math.rad(5) * edge
			v.cup:PivotTo(track.CFrame * CFrame.new(v.shownP * 6, 0, 0) * v.cupOffset * CFrame.Angles(rock * 0.5, 0, rock))
		end
	end

	-- balloons
	for side, s in v.sides do
		local occ = occupantModel(m, side)
		local seat = seatOf(m, side)
		if not active or not occ or not seat then
			if s.balloon then
				s.balloon:Destroy()
				s.balloon = nil
			end
			continue
		end
		local skin = (m:GetAttribute("Skin" .. side) :: string?) or "ClassicBlue"
		if not s.balloon or s.skin ~= skin then
			makeBalloon(v, side, skin)
		end
		local balloon = s.balloon :: Model
		local fill = (m:GetAttribute("Fill" .. side) :: number?) or 0
		if fill > s.lastFill + 0.02 then
			s.pop = 1
			if s.puff then
				s.puff:Emit(6)
			end
		end
		s.lastFill = fill
		s.pop = math.max(0, s.pop - dt * 6)
		local blowing = m:GetAttribute("Blow" .. side) == true and state == "Playing"
		local scale = (0.35 + fill * 0.85) * (1 + 0.08 * s.pop)
		if fill > 0.8 then
			scale *= 1 + 0.025 * math.sin(os.clock() * 18)
		end
		if math.abs(balloon:GetScale() - scale) > 0.003 then
			balloon:ScaleTo(math.max(scale, 0.05))
		end
		local look = seat.CFrame.LookVector
		local aimErr = if blowing then (m:GetAttribute("AimErr" .. side) :: number?) or 0 else 0
		local wobble = if blowing then math.sin(os.clock() * 25) * 0.08 * fill else 0
		local yaw = CFrame.Angles(0, -(aimErr + wobble) * math.rad(35), 0)
		local dir = (yaw * CFrame.new(Vector3.zero, look)).LookVector
		local knotPos = seat.Position + Vector3.new(0, 1.85, 0) + look * (0.8 + 2.4 * scale)
		local up = -dir
		local right = up:Cross(seat.CFrame.UpVector)
		if right.Magnitude < 1e-3 then
			right = seat.CFrame.RightVector
		end
		balloon:PivotTo(CFrame.fromMatrix(knotPos, right.Unit, up))
		if s.stream then
			s.stream.Enabled = blowing and fill > 0.02
		end
		-- the balloon vanishes for a moment when the owner passes out
		local out = m:GetAttribute("Out" .. side) == true
		local body = balloon:FindFirstChild("Body") :: BasePart?
		if body then
			body.LocalTransparencyModifier = if out then 0.5 else 0
		end
	end

	updateLabel(v)
end

function TableVisuals.init()
	container = Instance.new("Folder")
	container.Name = "LocalBalloons"
	container.Parent = workspace
	for _, m in CollectionService:GetTagged("PuffTable") do
		if m:IsA("Model") then
			task.spawn(register, m)
		end
	end
	CollectionService:GetInstanceAddedSignal("PuffTable"):Connect(function(m)
		if m:IsA("Model") then
			register(m)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("PuffTable"):Connect(function(m)
		if m:IsA("Model") then
			unregister(m)
		end
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		for model, v in visuals do
			if model.Parent then
				local ok = xpcall(updateVisual, function(err)
					warn("[TableVisuals] " .. tostring(err))
				end, v, dt)
				if not ok then
					unregister(model)
				end
			else
				unregister(model)
			end
		end
	end)
	-- keep this player's own puff feeling instant
	State.MatchEvent:Connect(function(name)
		if name == "Puff" then
			local m = State.tableModel()
			local side = State.side()
			local v = m and visuals[m]
			if v and side then
				v.sides[side].pop = 1
			end
		end
	end)
end

return TableVisuals
