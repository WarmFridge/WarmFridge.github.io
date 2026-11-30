--!nocheck
local roblox = require("@lune/roblox")
local Enum, Vector3 = roblox.Enum, roblox.Vector3
-- Flicker check: same-facing faces of two parts within 0.06 studs of each
-- other that overlap would z-fight. Returns one line per pair.
return function(root)
	local items = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and d.ClassName ~= "WedgePart" and d.Shape == Enum.PartType.Block and not d:FindFirstChildOfClass("SpecialMesh") then
			local cf = d.CFrame
			table.insert(items, {
				p = d,
				c = cf.Position,
				ax = { cf.XVector, cf.YVector, cf.ZVector },
				h = { d.Size.X / 2, d.Size.Y / 2, d.Size.Z / 2 },
				smooth = d.TopSurface ~= Enum.SurfaceType.Studs,
			})
		end
	end
	-- spatial hash on 16-stud cells using each part's bounding box
	local cell = 16
	local grid = {}
	for idx, it in items do
		local ext = Vector3.new(0, 0, 0)
		for k = 1, 3 do
			local a = it.ax[k] * it.h[k]
			ext += Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
		end
		it.lo, it.hi = it.c - ext, it.c + ext
		for gx = math.floor(it.lo.X / cell), math.floor(it.hi.X / cell) do
			for gz = math.floor(it.lo.Z / cell), math.floor(it.hi.Z / cell) do
				local key = gx .. "," .. gz
				grid[key] = grid[key] or {}
				table.insert(grid[key], idx)
			end
		end
	end
	local issues, seen = {}, {}
	local function check(A, B)
		if A.hi.X < B.lo.X or B.hi.X < A.lo.X or A.hi.Y < B.lo.Y - 0.1 or B.hi.Y < A.lo.Y - 0.1 or A.hi.Z < B.lo.Z or B.hi.Z < A.lo.Z then
			return
		end
		for ka = 1, 3 do
			for kb = 1, 3 do
				local dot = A.ax[ka]:Dot(B.ax[kb])
				if math.abs(dot) > 0.9999 then
					for _, sa in { -1, 1 } do
						local n = A.ax[ka] * sa
						local sb = if dot * sa > 0 then 1 else -1
						local pa = A.c + n * A.h[ka]
						local pb = B.c + B.ax[kb] * sb * B.h[kb]
						local gap = math.abs(n:Dot(pb - pa))
						if gap < 0.06 then
							-- overlap of the two face rectangles in A's face plane
							local area = 1
							for k = 1, 3 do
								if k ~= ka then
									local u = A.ax[k]
									local ca, ra = u:Dot(A.c), A.h[k]
									local cb = u:Dot(B.c)
									local rb = 0
									for kk = 1, 3 do
										if kk ~= kb then
											rb += math.abs(u:Dot(B.ax[kk])) * B.h[kk]
										end
									end
									local ov = math.min(ca + ra, cb + rb) - math.max(ca - ra, cb - rb)
									if ov <= 0 then
										area = 0
										break
									end
									area *= ov
								end
							end
							local identical = A.p.Color == B.p.Color and A.p.Material == B.p.Material and A.p.Transparency == B.p.Transparency
							local isTop = n.Y > 0.7
							local sameLook = identical and (not isTop or (A.smooth and B.smooth))
							if area > 0.02 and not sameLook and n.Y > -0.7 then
								table.insert(issues, string.format("%s  <->  %s  (gap %.3f, area %.2f)", A.p:GetFullName(), B.p:GetFullName(), gap, area))
								return
							end
						end
					end
				end
			end
		end
	end
	for _, bucket in grid do
		for i = 1, #bucket do
			for j = i + 1, #bucket do
				local a, b = bucket[i], bucket[j]
				local key = if a < b then a .. ":" .. b else b .. ":" .. a
				if not seen[key] then
					seen[key] = true
					check(items[a], items[b])
				end
			end
		end
	end
	return issues
end

