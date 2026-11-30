--!strict
-- Client-side state: the latest data snapshot from the server, the table the
-- player sits at, and simple signals the UI modules listen to.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

export type Signal = {
	Connect: (self: Signal, fn: (...any) -> ()) -> (),
	Fire: (self: Signal, ...any) -> (),
}

local function newSignal(): Signal
	local handlers: { (...any) -> () } = {}
	local signal = {}
	function signal.Connect(_self: Signal, fn: (...any) -> ())
		table.insert(handlers, fn)
	end
	function signal.Fire(_self: Signal, ...: any)
		for _, fn in handlers do
			task.spawn(fn, ...)
		end
	end
	return (signal :: any) :: Signal
end

local State = {}
State.newSignal = newSignal
State.Data = {} :: { [string]: any }
State.DataChanged = newSignal() -- (data)
State.MatchEvent = newSignal() -- (name, payload)
State.Notify = newSignal() -- (text, kind)
State.InMatchChanged = newSignal() -- (boolean)
State.ServerTimeOffset = 0 -- os.time() on the server minus os.time() here

local player = Players.LocalPlayer

function State.setData(snapshot: { [string]: any })
	State.Data = snapshot
	if typeof(snapshot.ServerTime) == "number" then
		State.ServerTimeOffset = snapshot.ServerTime - os.time()
	end
	State.DataChanged:Fire(snapshot)
end

-- Server's unix time, for countdowns to server timestamps.
function State.now(): number
	return os.time() + State.ServerTimeOffset
end

function State.tableId(): string?
	local id = player:GetAttribute("TableId")
	return if typeof(id) == "string" then id else nil
end

function State.side(): string?
	local s = player:GetAttribute("Side")
	return if s == "A" or s == "B" then s else nil
end

function State.tableModel(): Model?
	local id = State.tableId()
	if not id then
		return nil
	end
	for _, m in CollectionService:GetTagged("PuffTable") do
		if m.Name == id and m:IsA("Model") then
			return m
		end
	end
	return nil
end

-- True while the local player is in a live match state at a table.
function State.inMatch(): boolean
	local m = State.tableModel()
	if not m then
		return false
	end
	local s = m:GetAttribute("State")
	return s == "Countdown" or s == "RoundIntro" or s == "Playing" or s == "RoundOver" or s == "Results"
end

return State
