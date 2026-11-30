--!strict
-- Buying and equipping cosmetics (doc 4.6, 6.2 - 6.3). Cash items are bought
-- here; Robux items, cash packs and the Starter Pack go through
-- MarketplaceService once their ids are set in Config / Cosmetics.

local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction") :: RemoteEvent
local Notify = Remotes:WaitForChild("Notify") :: RemoteEvent

local DataService = require(script.Parent:WaitForChild("DataService"))
local GateService = require(script.Parent:WaitForChild("GateService"))
local TableService = require(script.Parent:WaitForChild("TableService"))

local ShopService = {}

local function notify(player: Player, text: string, kind: string?)
	Notify:FireClient(player, text, kind or "info")
end

local function owned(player: Player, category: string, id: string): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	local item = Cosmetics.get(category, id)
	if item and item.Currency == "Free" then
		return true
	end
	if item and item.Currency == "VIP" then
		return GateService.isVip(player)
	end
	local list = if category == "Chairs" then data.OwnedChairs else data.OwnedBalloons
	return list[id] == true
end

local function grant(player: Player, category: string, id: string)
	DataService.update(player, function(d)
		if category == "Chairs" then
			d.OwnedChairs[id] = true
		else
			d.OwnedBalloons[id] = true
		end
	end)
end

function ShopService.equip(player: Player, category: string, id: string)
	if not owned(player, category, id) then
		notify(player, "You don't own that yet!", "error")
		return
	end
	DataService.update(player, function(d)
		if category == "Chairs" then
			d.Chair = id
		else
			d.Balloon = id
		end
	end)
	TableService.refreshPlayer(player)
end

function ShopService.buy(player: Player, category: string, id: string)
	local item = Cosmetics.get(category, id)
	if not item then
		return
	end
	if owned(player, category, id) then
		ShopService.equip(player, category, id)
		notify(player, item.Name .. " equipped!", "success")
		return
	end
	if item.Currency == "Cash" then
		local data = DataService.get(player)
		if not data then
			return
		end
		if data.Cash < item.Price then
			notify(player, "Not enough cash! You need " .. Format.cash(item.Price - data.Cash) .. " more", "error")
			return
		end
		if DataService.trySpend(player, item.Price) then
			grant(player, category, id)
			ShopService.equip(player, category, id)
			notify(player, "You bought " .. item.Name .. "!", "success")
		end
	elseif item.Currency == "Robux" then
		local productId = item.ProductId or 0
		if productId ~= 0 then
			MarketplaceService:PromptProductPurchase(player, productId)
		else
			notify(player, item.Name .. " is coming soon!", "info")
		end
	elseif item.Currency == "VIP" then
		if not GateService.promptPass(player, "VIP") then
			notify(player, "Get VIP to unlock " .. item.Name .. "!", "info")
		end
	end
end

-- Developer products: cash packs, the Starter Pack and Robux skins.
local productHandlers: { [number]: (Player) -> () } = {}

local function registerProducts()
	for _, pack in Config.CashPacks do
		local id = (Config.Products :: any)[pack.Id] :: number
		if id and id ~= 0 then
			productHandlers[id] = function(player)
				DataService.addCash(player, pack.Cash)
				notify(player, "+" .. Format.cash(pack.Cash) .. " added!", "success")
			end
		end
	end
	if Config.Products.StarterPack ~= 0 then
		productHandlers[Config.Products.StarterPack] = function(player)
			DataService.update(player, function(d)
				d.Cash += Config.StarterPack.Cash
				d.OwnedChairs[Config.StarterPack.Chair] = true
				d.OwnedBalloons[Config.StarterPack.Balloon] = true
				d.StarterPack = true
			end)
			notify(player, "Starter Pack unlocked!", "success")
		end
	end
	if Config.Products.Spins5 ~= 0 then
		productHandlers[Config.Products.Spins5] = function(player)
			DataService.update(player, function(d)
				d.Spins += 5
			end)
			notify(player, "+5 Lucky Spins!", "success")
		end
	end
	for _, category in { "Chairs", "Balloons" } do
		for _, item in Cosmetics.list(category) do
			local pid = item.ProductId
			if item.Currency == "Robux" and pid and pid ~= 0 then
				productHandlers[pid] = function(player)
					grant(player, category, item.Id)
					ShopService.equip(player, category, item.Id)
					notify(player, "You got " .. item.Name .. "!", "success")
				end
			end
		end
	end
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = game:GetService("Players"):GetPlayerByUserId(receipt.PlayerId)
	if not player or not DataService.get(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local handler = productHandlers[receipt.ProductId]
	if not handler then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local granted = xpcall(handler, function(err)
		warn("[ShopService] receipt failed: " .. tostring(err))
	end, player)
	return if granted then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function ShopService.start()
	registerProducts()
	MarketplaceService.ProcessReceipt = processReceipt

	ShopAction.OnServerEvent:Connect(function(player, action, a, b)
		if action == "Buy" and typeof(a) == "string" and typeof(b) == "string" then
			ShopService.buy(player, a, b)
		elseif action == "Equip" and typeof(a) == "string" and typeof(b) == "string" then
			ShopService.equip(player, a, b)
			local item = Cosmetics.get(a, b)
			if item then
				notify(player, item.Name .. " equipped!", "success")
			end
		elseif action == "BuyPass" and typeof(a) == "string" then
			if not GateService.promptPass(player, a) then
				notify(player, "Coming soon!", "info")
			end
		elseif action == "BuyProduct" and typeof(a) == "string" then
			local id = (Config.Products :: any)[a] :: number?
			if id and id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, id)
			else
				notify(player, "Coming soon!", "info")
			end
		end
	end)

	-- Buy prompts on the shop pedestals in the world
	local function hook(prompt: Instance)
		if not prompt:IsA("ProximityPrompt") then
			return
		end
		prompt.Triggered:Connect(function(player)
			local category = prompt:GetAttribute("Category")
			local id = prompt:GetAttribute("ItemId")
			if typeof(category) == "string" and typeof(id) == "string" then
				ShopService.buy(player, category, id)
			end
		end)
	end
	for _, p in CollectionService:GetTagged("ShopItem") do
		hook(p)
	end
	CollectionService:GetInstanceAddedSignal("ShopItem"):Connect(hook)
end

return ShopService
