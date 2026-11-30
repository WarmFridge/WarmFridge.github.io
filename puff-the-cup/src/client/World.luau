--!strict
--[[
	Client-only touches in the world:
	  * floor chevrons that lead you to a table when you join (doc 1.4)
	  * the Mystery Gift box that follows you around with its timer
	  * VIP / Pro gates that open for players allowed through
	  * shop buy prompts that say "Equip" for things you already own
	  * [VIP] and [PRO] chat tags
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent:WaitForChild("State"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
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
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RewardAction = Remotes:WaitForChild("RewardAction") :: RemoteEvent

local player = Players.LocalPlayer
local World = {}
local folder: Folder

local function allowedTier(tier: any): boolean
	if tier == "VIP" then
		return player:GetAttribute("IsVIP") == true
	elseif tier == "Pro" then
		return player:GetAttribute("IsPro") == true
	end
	return true
end

------------------------------------------------------------------------
-- chevrons
------------------------------------------------------------------------
local function showChevrons()
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	task.wait(2) -- let the map stream in around the spawn
	if State.tableId() then
		return
	end
	local target: BasePart? = nil
	local bestScore = math.huge
	for _, m in CollectionService:GetTagged("PuffTable") do
		local state = m:GetAttribute("State")
		if m:IsA("Model") and (state == "Waiting" or state == "Idle") and allowedTier(m:GetAttribute("Tier")) then
			local anchor = m:FindFirstChild("QuickPlayAnchor") :: BasePart?
			if anchor then
				local score = (anchor.Position - root.Position).Magnitude
				if state == "Waiting" then
					score -= 10000 -- someone is waiting for an opponent
				elseif m:GetAttribute("Tier") ~= "Normal" then
					score += 1000
				end
				if score < bestScore then
					bestScore = score
					target = anchor
				end
			end
		end
	end
	local template = ReplicatedStorage:FindFirstChild("Assets") and ReplicatedStorage.Assets:FindFirstChild("FloorChevron")
	if not target or not template then
		return
	end
	local from = root.Position
	local flat = Vector3.new(target.Position.X - from.X, 0, target.Position.Z - from.Z)
	local length = flat.Magnitude
	if length < 12 then
		return
	end
	local dir = flat.Unit
	local count = math.clamp(math.floor((length - 9) / 4.5), 1, 18)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, folder }
	local chevrons: { Model } = {}
	for i = 1, count do
		local pos = from + dir * (4 + i * 4.5)
		local hit = Workspace:Raycast(pos + Vector3.new(0, 15, 0), Vector3.new(0, -60, 0), params)
		local y = if hit then hit.Position.Y + 0.08 else pos.Y - 2.9
		local c = (template :: Model):Clone()
		local at = Vector3.new(pos.X, y, pos.Z)
		c:PivotTo(CFrame.lookAt(at, at + dir))
		for _, part in c:GetDescendants() do
			if part:IsA("BasePart") then
				part.Transparency = 1
				part.Material = Enum.Material.Neon
			end
		end
		c.Parent = folder
		table.insert(chevrons, c)
	end
	-- ripple toward the table, then fade after 8 seconds
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local fade = math.clamp((t - 7) / 1, 0, 1)
		for i, c in chevrons do
			local wave = 0.5 + 0.5 * math.sin(t * 7 - i * 0.7)
			local appear = math.clamp((t - i * 0.06) / 0.3, 0, 1)
			local alpha = 1 - appear * (0.35 + 0.55 * wave) * (1 - fade)
			for _, part in c:GetDescendants() do
				if part:IsA("BasePart") then
					part.Transparency = alpha
				end
			end
		end
		if t > 8 or State.tableId() then
			conn:Disconnect()
			for _, c in chevrons do
				c:Destroy()
			end
		end
	end)
end

------------------------------------------------------------------------
-- the Mystery Gift that follows you
------------------------------------------------------------------------
local function setupGift()
	local gift = Models.Gift.build("Mystery", folder, CFrame.new(0, -100, 0), 1.7)
	local body = gift.PrimaryPart :: BasePart
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 52)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 60
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0.45, 0)
	title.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	title.TextScaled = true
	title.Text = "MYSTERY GIFT"
	title.TextColor3 = Color3.fromRGB(120, 255, 160)
	title.Parent = bb
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 2
	s1.Parent = title
	local timer = title:Clone()
	timer.Position = UDim2.fromScale(0, 0.45)
	timer.Size = UDim2.new(1, 0, 0.55, 0)
	timer.TextColor3 = Color3.new(1, 1, 1)
	timer.Parent = bb
	bb.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Mystery Gift"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = body
	prompt.Triggered:Connect(function()
		RewardAction:FireServer("ClaimGift")
	end)

	local pos = Vector3.zero
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	RunService.RenderStepped:Connect(function(dt: number)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hidden = root == nil or State.tableId() ~= nil
		if hidden or not root then
			gift:PivotTo(CFrame.new(0, -100, 0))
			prompt.Enabled = false
			return
		end
		local want = (root.CFrame * CFrame.new(2.8, 0, 2.6)).Position
		params.FilterDescendantsInstances = { character :: Model, folder }
		local hit = Workspace:Raycast(want + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
		local ground = if hit then hit.Position.Y else root.Position.Y - 3
		want = Vector3.new(want.X, ground + 0.25 + math.sin(os.clock() * 3) * 0.2, want.Z)
		if (pos - want).Magnitude > 30 then
			pos = want
		end
		pos = pos:Lerp(want, math.clamp(dt * 6, 0, 1))
		gift:PivotTo(CFrame.new(pos) * CFrame.Angles(0, os.clock() * 0.8, 0))
		local readyAt = player:GetAttribute("GiftReadyAt")
		if typeof(readyAt) == "number" then
			local left = readyAt - State.now()
			if left <= 0 then
				timer.Text = "READY! Open me!"
				timer.TextColor3 = Color3.fromRGB(255, 214, 60)
				prompt.Enabled = true
			else
				timer.Text = Format.clock(left)
				timer.TextColor3 = Color3.new(1, 1, 1)
				prompt.Enabled = false
			end
		end
	end)
end

------------------------------------------------------------------------
-- gates, shop prompts, chat tags
------------------------------------------------------------------------
local function refreshGates()
	for _, gate in CollectionService:GetTagged("TierGate") do
		if gate:IsA("BasePart") then
			local open = allowedTier(gate:GetAttribute("Tier"))
			gate.CanCollide = not open
			gate.LocalTransparencyModifier = if open then 0.6 else 0
		end
	end
	local wins = (player:GetAttribute("Wins") :: number?) or 0
	for _, label in CollectionService:GetTagged("ProProgress") do
		if label:IsA("TextLabel") then
			label.Text = if player:GetAttribute("IsPro") == true
				then "You're in! Good luck!"
				else string.format("You: %s / %d wins", Format.number(wins), Config.ProWinsRequired)
		end
	end
end

local function refreshShopPrompts()
	for _, prompt in CollectionService:GetTagged("ShopItem") do
		if prompt:IsA("ProximityPrompt") then
			local category = prompt:GetAttribute("Category")
			local id = prompt:GetAttribute("ItemId")
			if typeof(category) == "string" and typeof(id) == "string" then
				local item = Cosmetics.get(category, id)
				if item then
					local list = if category == "Chairs" then State.Data.OwnedChairs else State.Data.OwnedBalloons
					local owned = item.Currency == "Free" or (list ~= nil and list[id] == true)
					local equipped = (if category == "Chairs" then State.Data.Chair else State.Data.Balloon) == id
					prompt.ActionText = if equipped then "Equipped" elseif owned then "Equip" else "Buy " .. Cosmetics.priceText(item)
				end
			end
		end
	end
end

local function chatTags()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		if source then
			local p = Players:GetPlayerByUserId(source.UserId)
			if p and p:GetAttribute("IsVIP") == true then
				props.PrefixText = '<font color="#FFD23F">[VIP]</font> ' .. message.PrefixText
			elseif p and p:GetAttribute("IsPro") == true then
				props.PrefixText = '<font color="#66E0FF">[PRO]</font> ' .. message.PrefixText
			end
		end
		return props
	end
end

function World.init()
	folder = Instance.new("Folder")
	folder.Name = "LocalWorld"
	folder.Parent = Workspace

	task.spawn(showChevrons)
	player.CharacterAdded:Connect(function()
		task.spawn(showChevrons)
	end)
	task.spawn(setupGift)

	refreshGates()
	player:GetAttributeChangedSignal("IsVIP"):Connect(refreshGates)
	player:GetAttributeChangedSignal("IsPro"):Connect(refreshGates)
	player:GetAttributeChangedSignal("Wins"):Connect(refreshGates)
	CollectionService:GetInstanceAddedSignal("TierGate"):Connect(refreshGates)
	CollectionService:GetInstanceAddedSignal("ProProgress"):Connect(refreshGates)
	State.DataChanged:Connect(refreshShopPrompts)
	CollectionService:GetInstanceAddedSignal("ShopItem"):Connect(refreshShopPrompts)
	pcall(chatTags)
end

return World
