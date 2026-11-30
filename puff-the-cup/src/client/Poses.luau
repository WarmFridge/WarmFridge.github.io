--!strict
--[[
	Character animations at the tables, done in code by bending R15 joints
	(no uploaded animation assets needed). Every client animates every
	seated player and bot from the table attributes:
	  hold      - balloon held up in front
	  puff      - lean in, cheeks puff (head swells), on every puff
	  blow      - arms pushed forward, body turns with the aim
	  passedOut - head lolls back, arms drop, dizzy stars
	  danger    - head shakes, sweat drop when the cup nears your edge
	  scored / conceded - fist pump / slump between rounds
	  victory   - arms up, bouncing, confetti
	  defeat    - head down on the table
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local rad = math.rad

type Angles = { number } -- x, y, z in degrees
type Pose = { [string]: Angles }

local JOINTS: { [string]: { string } } = {
	Waist = { "UpperTorso", "Waist" },
	Neck = { "Head", "Neck" },
	RShoulder = { "RightUpperArm", "RightShoulder" },
	LShoulder = { "LeftUpperArm", "LeftShoulder" },
	RElbow = { "RightLowerArm", "RightElbow" },
	LElbow = { "LeftLowerArm", "LeftElbow" },
}

local POSES: { [string]: Pose } = {
	hold = { Waist = { -8, 0, 0 }, Neck = { -6, 0, 0 }, RShoulder = { 70, 0, -12 }, LShoulder = { 70, 0, 12 }, RElbow = { 35, 0, 0 }, LElbow = { 35, 0, 0 } },
	puff = { Waist = { -18, 0, 0 }, Neck = { -14, 0, 0 }, RShoulder = { 82, 0, -18 }, LShoulder = { 82, 0, 18 }, RElbow = { 60, 0, 0 }, LElbow = { 60, 0, 0 } },
	blow = { Waist = { 6, 0, 0 }, Neck = { -4, 0, 0 }, RShoulder = { 96, 0, -8 }, LShoulder = { 96, 0, 8 }, RElbow = { 8, 0, 0 }, LElbow = { 8, 0, 0 } },
	passedOut = { Waist = { 22, 0, 6 }, Neck = { 30, 0, 16 }, RShoulder = { -6, 0, 10 }, LShoulder = { -6, 0, -10 }, RElbow = { 0, 0, 0 }, LElbow = { 0, 0, 0 } },
	scored = { Waist = { 4, 0, 0 }, Neck = { 6, 0, 0 }, RShoulder = { 165, 0, 10 }, LShoulder = { 60, 0, 12 }, RElbow = { 20, 0, 0 }, LElbow = { 35, 0, 0 } },
	conceded = { Waist = { -22, 0, 0 }, Neck = { -22, 0, 0 }, RShoulder = { 30, 0, 0 }, LShoulder = { 30, 0, 0 }, RElbow = { 20, 0, 0 }, LElbow = { 20, 0, 0 } },
	victory = { Waist = { 6, 0, 0 }, Neck = { 10, 0, 0 }, RShoulder = { 170, 0, 22 }, LShoulder = { 170, 0, -22 }, RElbow = { 12, 0, 0 }, LElbow = { 12, 0, 0 } },
	defeat = { Waist = { -40, 0, 0 }, Neck = { -32, 0, 0 }, RShoulder = { 45, 0, -10 }, LShoulder = { 45, 0, 10 }, RElbow = { 85, 0, 0 }, LElbow = { 85, 0, 0 } },
}

type Rig = {
	model: Model,
	joints: { [string]: { motor: Motor6D, c0: CFrame } },
	current: { [string]: Vector3 },
	head: BasePart?,
	headSize: Vector3?,
	puffT: number,
	lastFill: number,
	fx: BillboardGui?,
	fxLabel: TextLabel?,
	confetti: ParticleEmitter?,
	cheered: boolean,
}

local Poses = {}
local rigs: { [Model]: Rig } = {}

local function rigFor(model: Model): Rig?
	local existing = rigs[model]
	if existing then
		return existing
	end
	local joints: { [string]: { motor: Motor6D, c0: CFrame } } = {}
	for key, path in JOINTS do
		local part = model:FindFirstChild(path[1])
		local motor = part and part:FindFirstChild(path[2])
		if motor and motor:IsA("Motor6D") then
			joints[key] = { motor = motor, c0 = motor.C0 }
		end
	end
	if not joints.Waist then
		return nil -- not an R15 rig; leave it alone
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	local rig: Rig = {
		model = model,
		joints = joints,
		current = {},
		head = head,
		headSize = if head then head.Size else nil,
		puffT = 0,
		lastFill = 0,
		fx = nil,
		fxLabel = nil,
		confetti = nil,
		cheered = false,
	}
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "PoseFx"
		bb.Size = UDim2.fromOffset(60, 60)
		bb.StudsOffset = Vector3.new(0, 2.2, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Enabled = false
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.TextScaled = true
		l.Text = ""
		l.Parent = bb
		bb.Parent = head
		rig.fx = bb
		rig.fxLabel = l
		local c = Instance.new("ParticleEmitter")
		c.Name = "Confetti"
		c.Rate = 0
		c.Lifetime = NumberRange.new(1.2, 1.8)
		c.Speed = NumberRange.new(10, 16)
		c.SpreadAngle = Vector2.new(60, 60)
		c.Acceleration = Vector3.new(0, -20, 0)
		c.RotSpeed = NumberRange.new(-200, 200)
		c.Size = NumberSequence.new(0.3)
		c.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 214, 60)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(70, 200, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 230, 90)),
		})
		c.Parent = head
		rig.confetti = c
	end
	rigs[model] = rig
	return rig
end

local function restore(rig: Rig)
	for _, j in rig.joints do
		if j.motor.Parent then
			j.motor.C0 = j.c0
		end
	end
	if rig.head and rig.headSize then
		rig.head.Size = rig.headSize
	end
	if rig.fx then
		rig.fx:Destroy()
	end
	if rig.confetti then
		rig.confetti:Destroy()
	end
	rigs[rig.model] = nil
end

local function apply(rig: Rig, pose: Pose, extra: { [string]: Angles }?, dt: number)
	local k = math.clamp(dt * 12, 0, 1)
	for key, j in rig.joints do
		local a = pose[key] or { 0, 0, 0 }
		local e = extra and extra[key]
		local target = Vector3.new(a[1] + (if e then e[1] else 0), a[2] + (if e then e[2] else 0), a[3] + (if e then e[3] else 0))
		local cur = rig.current[key] or Vector3.zero
		cur = cur:Lerp(target, k)
		rig.current[key] = cur
		j.motor.C0 = j.c0 * CFrame.Angles(rad(cur.X), rad(cur.Y), rad(cur.Z))
	end
end

local function blend(a: Pose, b: Pose, t: number): Pose
	local out: Pose = {}
	for key in JOINTS do
		local x, y = a[key] or { 0, 0, 0 }, b[key] or { 0, 0, 0 }
		out[key] = { x[1] + (y[1] - x[1]) * t, x[2] + (y[2] - x[2]) * t, x[3] + (y[3] - x[3]) * t }
	end
	return out
end

local function setFx(rig: Rig, text: string?)
	if rig.fx and rig.fxLabel then
		rig.fx.Enabled = text ~= nil
		rig.fxLabel.Text = text or ""
		rig.fxLabel.Rotation = if text == "💫" then (os.clock() * 220) % 360 else math.sin(os.clock() * 6) * 10
	end
end

local function poseFor(table_: Model, side: string, rig: Rig, dt: number)
	local state = table_:GetAttribute("State")
	local now = os.clock()
	local fill = (table_:GetAttribute("Fill" .. side) :: number?) or 0
	if fill > rig.lastFill + 0.02 then
		rig.puffT = 1
	end
	rig.lastFill = fill
	rig.puffT = math.max(0, rig.puffT - dt * 5.5)

	local p = (table_:GetAttribute("CupP") :: number?) or 0
	local mine = if side == "A" then -p else p -- +1 = the cup is at my edge
	local pose = POSES.hold
	local extra: { [string]: Angles } = {}
	local fx: string? = nil

	if state == "Results" then
		local won = table_:GetAttribute("Winner") == side
		pose = if won then POSES.victory else POSES.defeat
		if won then
			extra.Waist = { math.sin(now * 9) * 6, 0, 0 }
			extra.RShoulder = { math.sin(now * 9) * 12, 0, 0 }
			extra.LShoulder = { -math.sin(now * 9) * 12, 0, 0 }
			if not rig.cheered and rig.confetti then
				rig.cheered = true
				rig.confetti:Emit(60)
			end
		else
			fx = "💧"
		end
	else
		rig.cheered = false
		if state == "RoundOver" then
			local fall = (table_:GetAttribute("Fall") :: number?) or 0
			local scoredSide = if fall > 0 then "A" elseif fall < 0 then "B" else nil
			if scoredSide == side then
				pose = POSES.scored
				extra.RShoulder = { math.sin(now * 14) * 15, 0, 0 }
			elseif scoredSide then
				pose = POSES.conceded
			end
		elseif table_:GetAttribute("Out" .. side) == true then
			pose = POSES.passedOut
			extra.Neck = { math.sin(now * 3) * 6, math.sin(now * 2) * 18, 0 }
			fx = "💫"
		elseif table_:GetAttribute("Blow" .. side) == true then
			pose = POSES.blow
			local aimErr = (table_:GetAttribute("AimErr" .. side) :: number?) or 0
			extra.Waist = { 0, -aimErr * 18, 0 }
			extra.Neck = { 0, -aimErr * 12, 0 }
		else
			pose = blend(POSES.hold, POSES.puff, rig.puffT)
			if state == "Playing" and mine > 0.6 then
				extra.Neck = { 0, math.sin(now * 22) * 9, 0 }
				fx = "💦"
			end
		end
	end
	apply(rig, pose, extra, dt)
	setFx(rig, fx)
	-- puffed cheeks: the head swells a touch on each puff
	if rig.head and rig.headSize then
		rig.head.Size = rig.headSize * (1 + 0.1 * rig.puffT)
	end
end

function Poses.init()
	RunService.Stepped:Connect(function(_t: number, dt: number)
		local seen: { [Model]: boolean } = {}
		for _, t in CollectionService:GetTagged("PuffTable") do
			if not t:IsA("Model") then
				continue
			end
			local state = t:GetAttribute("State")
			local active = state == "Countdown" or state == "RoundIntro" or state == "Playing" or state == "RoundOver" or state == "Results"
			if not active then
				continue
			end
			for _, side in { "A", "B" } do
				local seat = t:FindFirstChild("Seat_" .. side) :: Seat?
				local hum = seat and seat.Occupant
				local model = hum and hum.Parent
				if model and model:IsA("Model") then
					local rig = rigFor(model)
					if rig then
						seen[model] = true
						poseFor(t, side, rig, dt)
					end
				end
			end
		end
		for model, rig in rigs do
			if not seen[model] then
				restore(rig)
			end
		end
	end)
end

return Poses
