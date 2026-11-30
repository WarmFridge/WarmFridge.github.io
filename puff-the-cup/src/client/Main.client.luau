--!strict
-- Client entry point: builds the UI and starts every client module.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent
local UI = require(Client:WaitForChild("UI"))
local State = require(Client:WaitForChild("State"))
local Hud = require(Client:WaitForChild("Hud"))
local Panels = require(Client:WaitForChild("Panels"))
local MatchHud = require(Client:WaitForChild("MatchHud"))
local Controls = require(Client:WaitForChild("Controls"))
local TableVisuals = require(Client:WaitForChild("TableVisuals"))
local Poses = require(Client:WaitForChild("Poses"))
local World = require(Client:WaitForChild("World"))
local Wheel = require(Client:WaitForChild("Wheel"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local DataSync = Remotes:WaitForChild("DataSync") :: RemoteEvent
local MatchEvent = Remotes:WaitForChild("MatchEvent") :: RemoteEvent
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent

local gui = UI.root("PuffUI", 5)
local fade = UI.make("Frame", {
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 100,
	Parent = gui,
})

Hud.init(gui)
Panels.init(gui)
Controls.init()
MatchHud.init(gui, {
	puff = Controls.puff,
	setBlow = Controls.setBlow,
	dragAim = Controls.dragAim,
	getAim = Controls.getAim,
})
TableVisuals.init()
Poses.init()
World.init()
Wheel.init(gui)

Hud.OpenRequested:Connect(function(name: string, tab: string?)
	if name == "Wheel" then
		Wheel.open()
	else
		Panels.open(name, tab)
	end
end)

DataSync.OnClientEvent:Connect(function(snapshot)
	State.setData(snapshot)
end)
Notify.OnClientEvent:Connect(function(text, kind)
	State.Notify:Fire(text, kind)
end)
MatchEvent.OnClientEvent:Connect(function(name, payload)
	if name == "QuickPlayFade" then
		UI.tween(fade, 0.25, { BackgroundTransparency = 0 })
		task.delay(0.6, function()
			UI.tween(fade, 0.4, { BackgroundTransparency = 1 })
		end)
	end
	State.MatchEvent:Fire(name, payload)
end)
