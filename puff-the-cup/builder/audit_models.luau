--!nocheck
-- Builds every chair, balloon and gift model on its own and runs the
-- flicker check on each, so skins that never appear in the map are covered.
--   lune run builder/audit_models.luau
local roblox = require("@lune/roblox")
local Models = require("../src/shared/Models")(roblox)
local Cosmetics = require("../src/shared/Cosmetics")
local audit = require("./audit")
local Instance, CFrame = roblox.Instance, roblox.CFrame

local total, bad, partsSeen = 0, 0, 0
local function check(label, build)
	local root = Instance.new("Model")
	build(root)
	local issues = audit(root)
	local parts = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	assert(parts > 0, label .. " built no parts")
	total += 1
	partsSeen += parts
	if #issues > 0 then
		bad += 1
		print(string.format("%-24s %d pair(s)", label, #issues))
		for i = 1, math.min(#issues, 6) do
			print("    " .. (string.gsub(issues[i], "Model%.", "")))
		end
	end
	root:Destroy()
end

for _, item in Cosmetics.list("Chairs") do
	check("Chair " .. item.Id, function(root)
		Models.Chair.build(item.Id, CFrame.new(0, 0, 0), root)
	end)
end
for _, item in Cosmetics.list("Balloons") do
	check("Balloon " .. item.Id, function(root)
		Models.Balloon.build(item.Id, root, CFrame.new(0, 0, 0))
	end)
end
for _, style in { "Mystery", "Daily" } do
	check("Gift " .. style, function(root)
		Models.Gift.build(style, root, CFrame.new(0, 0, 0), 2.4)
	end)
end
print(string.format("Model flicker check: %d of %d models (%d parts) have overlapping faces", bad, total, partsSeen))
