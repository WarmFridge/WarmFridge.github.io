--!strict
-- Cosmetics catalogue (doc section 4). Pure data: every skin is one entry and
-- adding a skin never needs new code. Cosmetics never change gameplay.
--
-- Currency: "Free" (everyone owns it), "Cash", "Robux" (developer product,
-- set ProductId once it exists on the Creator Dashboard) or "VIP" (VIP pass).

export type Item = {
	Id: string,
	Name: string,
	Rarity: string,
	Price: number,
	Currency: string,
	ProductId: number?,
	InShop: boolean?, -- shown on a pedestal in the world shop
}

local Cosmetics = {}

Cosmetics.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Exclusive" }
Cosmetics.RarityColors = {
	Common = "#B0B7C0",
	Uncommon = "#43C94B",
	Rare = "#2F8BFF",
	Epic = "#A45CFF",
	Legendary = "#FF9A1F",
	Exclusive = "#FF4FD8",
}

Cosmetics.Chairs = {
	{ Id = "ComfyChair", Name = "Comfy Chair", Rarity = "Common", Price = 0, Currency = "Free" },
	{ Id = "WoodenStool", Name = "Wooden Stool", Rarity = "Common", Price = 0, Currency = "Free", InShop = true },
	{ Id = "PicnicBench", Name = "Picnic Bench Seat", Rarity = "Common", Price = 500, Currency = "Cash", InShop = true },
	{ Id = "Beanbag", Name = "Beanbag", Rarity = "Uncommon", Price = 1500, Currency = "Cash", InShop = true },
	{ Id = "GummySeat", Name = "Gummy Seat", Rarity = "Uncommon", Price = 2500, Currency = "Cash", InShop = true },
	{ Id = "CloudPuff", Name = "Cloud Puff", Rarity = "Rare", Price = 8000, Currency = "Cash", InShop = true },
	{ Id = "LawnChair", Name = "Lawn Chair", Rarity = "Rare", Price = 8000, Currency = "Cash", InShop = true },
	{ Id = "MiniThrone", Name = "Mini Throne", Rarity = "Epic", Price = 25000, Currency = "Cash", InShop = true },
	{ Id = "RacingSeat", Name = "Racing Seat", Rarity = "Epic", Price = 25000, Currency = "Cash", InShop = true },
	{ Id = "CandySwing", Name = "Candy Swing", Rarity = "Epic", Price = 30000, Currency = "Cash", InShop = true },
	{ Id = "GoldStool", Name = "Gold Stool", Rarity = "Legendary", Price = 99, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "RocketSeat", Name = "Rocket Seat", Rarity = "Legendary", Price = 149, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "PizzaSeat", Name = "Pizza Slice Seat", Rarity = "Legendary", Price = 149, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "DiscoChair", Name = "Disco Chair", Rarity = "Legendary", Price = 199, Currency = "Robux", ProductId = 0 },
	{ Id = "RainbowThrone", Name = "Rainbow Throne", Rarity = "Exclusive", Price = 399, Currency = "Robux", ProductId = 0 },
	{ Id = "ToiletThrone", Name = "Royal Toilet Throne", Rarity = "Exclusive", Price = 399, Currency = "Robux", ProductId = 0 },
	{ Id = "VIPGoldChair", Name = "VIP Gold Chair", Rarity = "Exclusive", Price = 0, Currency = "VIP" },
} :: { Item }

Cosmetics.Balloons = {
	{ Id = "ClassicBlue", Name = "Classic Blue", Rarity = "Common", Price = 0, Currency = "Free", InShop = true },
	{ Id = "PartyRed", Name = "Party Red", Rarity = "Common", Price = 500, Currency = "Cash", InShop = true },
	{ Id = "PolkaDot", Name = "Polka Dot", Rarity = "Uncommon", Price = 2000, Currency = "Cash", InShop = true },
	{ Id = "StripeCandy", Name = "Stripe Candy", Rarity = "Uncommon", Price = 2500, Currency = "Cash", InShop = true },
	{ Id = "Smiley", Name = "Smiley", Rarity = "Rare", Price = 6000, Currency = "Cash", InShop = true },
	{ Id = "Galaxy", Name = "Galaxy", Rarity = "Rare", Price = 8000, Currency = "Cash", InShop = true },
	{ Id = "ShinyChrome", Name = "Shiny Chrome", Rarity = "Epic", Price = 15000, Currency = "Cash", InShop = true },
	{ Id = "GummyBear", Name = "Gummy Bear", Rarity = "Epic", Price = 18000, Currency = "Cash", InShop = true },
	{ Id = "Watermelon", Name = "Watermelon", Rarity = "Epic", Price = 20000, Currency = "Cash", InShop = true },
	{ Id = "Lava", Name = "Lava", Rarity = "Legendary", Price = 99, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "RainbowSwirl", Name = "Rainbow Swirl", Rarity = "Legendary", Price = 149, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "Golden", Name = "Golden", Rarity = "Exclusive", Price = 299, Currency = "Robux", ProductId = 0, InShop = true },
	{ Id = "Dragon", Name = "Dragon", Rarity = "Exclusive", Price = 399, Currency = "Robux", ProductId = 0 },
} :: { Item }

Cosmetics.DefaultChair = "ComfyChair"
Cosmetics.DefaultBalloon = "ClassicBlue"

local byId: { [string]: { [string]: Item } } = { Chairs = {}, Balloons = {} }
for _, item in Cosmetics.Chairs do
	byId.Chairs[item.Id] = item
end
for _, item in Cosmetics.Balloons do
	byId.Balloons[item.Id] = item
end

-- category is "Chairs" or "Balloons"
function Cosmetics.get(category: string, id: string): Item?
	local list = byId[category]
	return if list then list[id] else nil
end

function Cosmetics.list(category: string): { Item }
	return if category == "Chairs" then Cosmetics.Chairs else Cosmetics.Balloons
end

function Cosmetics.priceText(item: Item): string
	if item.Currency == "Free" then
		return "Free"
	elseif item.Currency == "VIP" then
		return "VIP"
	elseif item.Currency == "Robux" then
		return "R$ " .. item.Price
	end
	local s = tostring(item.Price)
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return "$" .. formatted
end

return Cosmetics
