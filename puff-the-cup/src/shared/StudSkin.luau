--!strict
-- Swaps Roblox's round studs for the square-stud texture
-- (upload textures/square_stud.png, then set Config.SquareStudTexture).
-- Returns how many parts changed.

return function(root: Instance, textureId: string): number
	if textureId == "" then
		return 0
	end
	local count = 0
	local function skin(part: BasePart)
		if part.TopSurface ~= Enum.SurfaceType.Studs or part:FindFirstChild("SquareStuds") then
			return
		end
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Material = Enum.Material.SmoothPlastic
		local t = Instance.new("Texture")
		t.Name = "SquareStuds"
		t.Face = Enum.NormalId.Top
		t.Texture = textureId
		t.StudsPerTileU = 1
		t.StudsPerTileV = 1
		t.Parent = part
		count += 1
	end
	if root:IsA("BasePart") then
		skin(root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			skin(d)
		end
	end
	return count
end
