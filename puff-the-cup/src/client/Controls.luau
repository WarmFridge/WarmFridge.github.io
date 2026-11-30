--!strict
--[[
	Match input and camera.
	  PUFF  : Space, left click, gamepad A, or the PUFF button
	  BLOW  : hold Q, right mouse, gamepad R2, or hold the BLOW button
	  STEER : while blowing - A/D, mouse left/right, left stick, or drag the
	          BLOW button sideways
	The server grades and simulates everything; this only sends inputs.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent:WaitForChild("State"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MatchInput = Remotes:WaitForChild("MatchInput") :: RemoteEvent

local player = Players.LocalPlayer

local Controls = {}
Controls.Puffed = State.newSignal()

local blowing = false
local aim = 0
local keyAim = 0
local stickAim: number? = nil
local dragAim: number? = nil
local lastSentAim = 0
local lastAimSend = 0
local bound = false
local cameraActive = false
local shakeUntil = 0
local lastFall = 0

local function playing(): boolean
	local m = State.tableModel()
	return m ~= nil and m:GetAttribute("State") == "Playing" and State.side() ~= nil
end

function Controls.puff()
	if not playing() then
		return
	end
	MatchInput:FireServer("Puff", Workspace:GetServerTimeNow())
	Controls.Puffed:Fire()
end

function Controls.setBlow(down: boolean)
	if down and not playing() then
		return
	end
	if down == blowing then
		return
	end
	blowing = down
	if down then
		aim = 0
		dragAim = nil
		keyAim = 0
	end
	MatchInput:FireServer("Blow", down)
end

function Controls.dragAim(v: number)
	dragAim = v
end

function Controls.getAim(): number
	return aim
end

local function onPuffAction(_name: string, inputState: Enum.UserInputState): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		Controls.puff()
	end
	return Enum.ContextActionResult.Sink
end

local function onBlowAction(_name: string, inputState: Enum.UserInputState): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		Controls.setBlow(true)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		Controls.setBlow(false)
	end
	return Enum.ContextActionResult.Sink
end

local function onSteerAction(name: string, inputState: Enum.UserInputState): Enum.ContextActionResult
	local dir = if name == "PuffSteerLeft" then -1 else 1
	if inputState == Enum.UserInputState.Begin then
		keyAim = dir
	elseif keyAim == dir then
		keyAim = 0
	end
	return Enum.ContextActionResult.Sink
end

local function bindMatchKeys(on: boolean)
	if on == bound then
		return
	end
	bound = on
	local priority = Enum.ContextActionPriority.High.Value
	if on then
		ContextActionService:BindActionAtPriority("PuffPuff", onPuffAction, false, priority, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
		ContextActionService:BindActionAtPriority("PuffBlow", onBlowAction, false, priority, Enum.KeyCode.Q, Enum.KeyCode.ButtonR2, Enum.KeyCode.E)
		ContextActionService:BindActionAtPriority("PuffSteerLeft", onSteerAction, false, priority, Enum.KeyCode.A, Enum.KeyCode.Left)
		ContextActionService:BindActionAtPriority("PuffSteerRight", onSteerAction, false, priority, Enum.KeyCode.D, Enum.KeyCode.Right)
	else
		for _, name in { "PuffPuff", "PuffBlow", "PuffSteerLeft", "PuffSteerRight" } do
			ContextActionService:UnbindAction(name)
		end
		Controls.setBlow(false)
	end
end

local function setJumpLocked(locked: boolean)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, not locked)
	end
end

local function updateCamera(dt: number)
	local camera = Workspace.CurrentCamera
	local m = State.tableModel()
	local inMatch = State.inMatch()
	if inMatch and m then
		local anchor = m:FindFirstChild("CameraAnchor") :: BasePart?
		if anchor then
			if not cameraActive then
				cameraActive = true
				camera.CameraType = Enum.CameraType.Scriptable
			end
			local side = State.side()
			local p = (m:GetAttribute("CupP") :: number?) or 0
			local mine = if side == "A" then -p else p
			-- lean in when the cup nears your edge
			local push = math.clamp((mine - 0.4) / 0.5, 0, 1) * 2.5
			local target = anchor.CFrame * CFrame.new(0, -push * 0.3, -push)
			local fall = (m:GetAttribute("Fall") :: number?) or 0
			if fall ~= 0 and lastFall == 0 then
				shakeUntil = os.clock() + 0.45
			end
			lastFall = fall
			if os.clock() < shakeUntil then
				local s = (shakeUntil - os.clock()) * 0.5
				target *= CFrame.Angles((math.random() - 0.5) * s * 0.2, (math.random() - 0.5) * s * 0.2, 0)
			end
			camera.CFrame = camera.CFrame:Lerp(target, math.clamp(dt * 6, 0, 1))
			camera.FieldOfView = 55
		end
	elseif cameraActive then
		cameraActive = false
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
end

function Controls.init()
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not bound then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			Controls.puff()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			Controls.setBlow(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			Controls.setBlow(false)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not blowing then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			aim = math.clamp(aim + input.Delta.X / 220, -1, 1)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stickAim = if math.abs(input.Position.X) > 0.15 then input.Position.X else nil
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local inMatch = State.inMatch()
		bindMatchKeys(inMatch)
		setJumpLocked(inMatch)
		updateCamera(dt)
		if blowing and not playing() then
			Controls.setBlow(false)
		end
		if blowing then
			if dragAim then
				aim = dragAim
			elseif stickAim then
				aim = stickAim
			elseif keyAim ~= 0 then
				aim = math.clamp(aim + keyAim * 2.4 * dt, -1, 1)
			end
			local now = os.clock()
			if now - lastAimSend >= 0.05 and math.abs(aim - lastSentAim) > 0.01 then
				lastAimSend = now
				lastSentAim = aim
				MatchInput:FireServer("Aim", aim)
			end
		end
	end)
end

return Controls
