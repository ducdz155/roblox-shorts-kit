--!strict
--[[
	SetBuilderModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/SetBuilderModule (ModuleScript)
	Tự động dựng 5 bối cảnh Stylized Low-Poly tỷ lệ chuẩn R15 (tích hợp xe cộ, bảng hiệu, đạo cụ từ PropBuilderModule):
	- BuildStreetSet(parent)           : Phố tương phản (Nhà gỗ + xe máy vs Biệt thự vàng + siêu xe, đường, vạch qua đường, bó vỉa, đèn, cây).
	- BuildRoomSet(parent, style)      : Phòng nội thất 3 tường mở mặt trước 9:16 + giường, bàn, laptop, tiền/vàng ("poor"|"rich"|"normal").
	- BuildClassroomSet(parent)        : Lớp học (bảng xanh, bàn giáo viên, dãy bàn học sinh, cửa sổ).
	- BuildParkSet(parent)             : Công viên (lối đi lát đá, đài phun nước, ghế băng, đèn đường, cây xanh).
	- BuildShopSet(parent, shopTitle)  : Cửa hàng / Siêu thị mini 3 tường mở mặt trước + kệ hàng, quầy thu ngân, bảng hiệu tiếng Việt 3D.
	- SanitizeModel(model)             : Gỡ bỏ mọi Script/LocalScript lạ nếu AI chèn thêm model từ Creator Store.
]]

local PropBuilder = require(script.Parent:WaitForChild("PropBuilderModule"))

local SetBuilderModule = {}

export type SetAnchors = {
	SetModel: Model,
	SpawnPoints: { [string]: Vector3 },
}

local function makePart(props: {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Anchored = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function makeWedge(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, parent: Instance): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat
	w.Anchored = true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

local function ensureSetContainer(customParent: Instance?): Folder
	if customParent and customParent:IsA("Folder") then
		return customParent
	end
	local scene = workspace:FindFirstChild("StoryScene")
	if not scene then
		local f = Instance.new("Folder")
		f.Name = "StoryScene"
		f.Parent = workspace
		scene = f
	end
	local setFolder = (scene :: Instance):FindFirstChild("Set")
	if not setFolder then
		local sf = Instance.new("Folder")
		sf.Name = "Set"
		sf.Parent = scene
		setFolder = sf
	end
	return setFolder :: Folder
end

-- An toàn: xóa mọi Script độc hại nếu chèn model miễn phí từ Creator Store
function SetBuilderModule.SanitizeModel(model: Instance): number
	local removed = 0
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") then
			desc:Destroy()
			removed += 1
		end
	end
	return removed
end

function SetBuilderModule.ClearSet(customParent: Instance?)
	local container = ensureSetContainer(customParent)
	container:ClearAllChildren()
end

local function buildTree(parent: Instance, basePos: Vector3, scale: number)
	local m = Instance.new("Model")
	m.Name = "StylizedTree"
	m.Parent = parent

	makePart({
		Name = "Trunk",
		Size = Vector3.new(1.3 * scale, 5.5 * scale, 1.3 * scale),
		Position = basePos + Vector3.new(0, 2.75 * scale, 0),
		Color = Color3.fromRGB(110, 74, 48),
		Material = Enum.Material.Wood,
		Parent = m,
	})

	local leafColors = {
		Color3.fromRGB(68, 152, 76),
		Color3.fromRGB(82, 172, 86),
		Color3.fromRGB(98, 190, 96),
	}
	local offsets = {
		{ pos = Vector3.new(0, 6.4, 0), size = Vector3.new(5.6, 3.6, 5.6) },
		{ pos = Vector3.new(1.4, 7.8, 0.8), size = Vector3.new(3.8, 3.0, 3.8) },
		{ pos = Vector3.new(-1.2, 8.2, -0.7), size = Vector3.new(3.4, 2.8, 3.4) },
	}
	for i, o in ipairs(offsets) do
		makePart({
			Name = "Canopy_" .. tostring(i),
			Size = o.size * scale,
			Position = basePos + o.pos * scale,
			Color = leafColors[i],
			Material = Enum.Material.SmoothPlastic,
			Parent = m,
		})
	end
end

local function buildStreetLamp(parent: Instance, basePos: Vector3, faceZ: number)
	local m = Instance.new("Model")
	m.Name = "StreetLamp"
	m.Parent = parent

	makePart({
		Name = "Base",
		Size = Vector3.new(1.1, 0.7, 1.1),
		Position = basePos + Vector3.new(0, 0.35, 0),
		Color = Color3.fromRGB(52, 56, 64),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	makePart({
		Name = "Pole",
		Size = Vector3.new(0.45, 11, 0.45),
		Position = basePos + Vector3.new(0, 5.8, 0),
		Color = Color3.fromRGB(62, 68, 78),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	makePart({
		Name = "Arm",
		Size = Vector3.new(0.35, 0.35, 2.6),
		Position = basePos + Vector3.new(0, 11.1, faceZ * 1.15),
		Color = Color3.fromRGB(62, 68, 78),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	local bulb = makePart({
		Name = "Bulb",
		Size = Vector3.new(0.95, 0.5, 0.95),
		Position = basePos + Vector3.new(0, 10.75, faceZ * 2.2),
		Color = Color3.fromRGB(255, 238, 185),
		Material = Enum.Material.Neon,
		Parent = m,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 224, 160)
	light.Brightness = 1.6
	light.Range = 24
	light.Shadows = true
	light.Parent = bulb
end

local function buildWindow(parent: Instance, center: Vector3, size: Vector2, frameColor: Color3, glow: boolean)
	makePart({
		Name = "WindowFrame",
		Size = Vector3.new(size.X + 0.45, size.Y + 0.45, 0.35),
		Position = center,
		Color = frameColor,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	makePart({
		Name = "WindowGlass",
		Size = Vector3.new(size.X, size.Y, 0.42),
		Position = center,
		Color = if glow then Color3.fromRGB(255, 236, 175) else Color3.fromRGB(165, 215, 245),
		Material = if glow then Enum.Material.Neon else Enum.Material.Glass,
		Transparency = if glow then 0.1 else 0.25,
		Parent = parent,
	})
	-- Khung chữ thập giữa cửa sổ
	makePart({
		Name = "MullionV",
		Size = Vector3.new(0.16, size.Y, 0.48),
		Position = center,
		Color = frameColor,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	makePart({
		Name = "MullionH",
		Size = Vector3.new(size.X, 0.16, 0.48),
		Position = center,
		Color = frameColor,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
end

-- =========================================================================
-- 1. PHỐ TƯƠNG PHẢN: Nhà gỗ cũ (trái) vs Biệt thự vàng (phải)
-- =========================================================================
function SetBuilderModule.BuildStreetSet(customParent: Instance?, origin: Vector3?): SetAnchors
	local container = ensureSetContainer(customParent)
	local o = origin or Vector3.new(0, 0, 0)

	local setModel = Instance.new("Model")
	setModel.Name = "StreetContrastSet"
	setModel.Parent = container

	-- Nền cỏ rộng để không bao giờ lộ khoảng không phía sau
	makePart({
		Name = "GrassGround",
		Size = Vector3.new(180, 1, 140),
		Position = o + Vector3.new(0, -0.5, -20),
		Color = Color3.fromRGB(102, 166, 86),
		Material = Enum.Material.Grass,
		Parent = setModel,
	})

	-- Mặt đường nhựa & vạch kẻ vàng
	makePart({
		Name = "Road",
		Size = Vector3.new(160, 0.25, 18),
		Position = o + Vector3.new(0, 0.125, 12),
		Color = Color3.fromRGB(54, 58, 66),
		Material = Enum.Material.Asphalt,
		Parent = setModel,
	})
	for x = -64, 64, 10 do
		makePart({
			Name = "LaneDash",
			Size = Vector3.new(5.2, 0.06, 0.55),
			Position = o + Vector3.new(x, 0.27, 12),
			Color = Color3.fromRGB(245, 205, 70),
			Material = Enum.Material.SmoothPlastic,
			Parent = setModel,
		})
	end

	-- Vỉa hè & bó vỉa sắc nét trước 2 ngôi nhà + vạch qua đường zebra
	makePart({
		Name = "Sidewalk",
		Size = Vector3.new(160, 0.5, 8),
		Position = o + Vector3.new(0, 0.25, -1),
		Color = Color3.fromRGB(196, 198, 202),
		Material = Enum.Material.Concrete,
		Parent = setModel,
	})
	makePart({
		Name = "Curb",
		Size = Vector3.new(160, 0.56, 0.55),
		Position = o + Vector3.new(0, 0.28, 3.05),
		Color = Color3.fromRGB(224, 226, 230),
		Material = Enum.Material.Concrete,
		Parent = setModel,
	})
	for z = 5, 19, 2.8 do
		makePart({
			Name = "CrosswalkStripe",
			Size = Vector3.new(6.0, 0.06, 1.35),
			Position = o + Vector3.new(0, 0.27, z),
			Color = Color3.fromRGB(246, 246, 248),
			Parent = setModel,
		})
	end

	-- --- BÊN TRÁI: NHÀ GỖ NGHÈO ---
	local poorOrigin = o + Vector3.new(-15, 0, -14)
	local poorHouse = Instance.new("Model")
	poorHouse.Name = "PoorWoodenHouse"
	poorHouse.Parent = setModel

	makePart({
		Name = "PorchFloor",
		Size = Vector3.new(15, 0.7, 15),
		Position = poorOrigin + Vector3.new(0, 0.35, 1),
		Color = Color3.fromRGB(122, 92, 68),
		Material = Enum.Material.WoodPlanks,
		Parent = poorHouse,
	})
	makePart({
		Name = "Walls",
		Size = Vector3.new(13.5, 9.5, 12),
		Position = poorOrigin + Vector3.new(0, 5.45, -0.5),
		Color = Color3.fromRGB(150, 118, 86),
		Material = Enum.Material.WoodPlanks,
		Parent = poorHouse,
	})
	-- Mái nghiêng 2 bên bằng WedgePart
	makeWedge(
		"RoofLeft",
		Vector3.new(13.8, 4.2, 8.2),
		CFrame.new(poorOrigin + Vector3.new(-4.1, 12.2, -0.5)) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(115, 62, 54),
		Enum.Material.Slate,
		poorHouse
	)
	makeWedge(
		"RoofRight",
		Vector3.new(13.8, 4.2, 8.2),
		CFrame.new(poorOrigin + Vector3.new(4.1, 12.2, -0.5)) * CFrame.Angles(0, math.rad(-90), 0),
		Color3.fromRGB(115, 62, 54),
		Enum.Material.Slate,
		poorHouse
	)
	-- Cửa chính + tay nắm
	makePart({
		Name = "Door",
		Size = Vector3.new(3.2, 6.2, 0.35),
		Position = poorOrigin + Vector3.new(-2.4, 3.8, 5.6),
		Color = Color3.fromRGB(96, 62, 42),
		Material = Enum.Material.Wood,
		Parent = poorHouse,
	})
	makePart({
		Name = "Knob",
		Size = Vector3.new(0.28, 0.28, 0.35),
		Position = poorOrigin + Vector3.new(-1.3, 3.6, 5.85),
		Color = Color3.fromRGB(220, 185, 95),
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Ball,
		Parent = poorHouse,
	})
	buildWindow(poorHouse, poorOrigin + Vector3.new(3.2, 5.6, 5.55), Vector2.new(3.2, 3.0), Color3.fromRGB(92, 66, 48), false)

	-- Hàng rào gỗ hơi xiêu vẹo đặc trưng
	for i = -3, 3 do
		if i ~= -1 then
			makePart({
				Name = "FencePost",
				Size = Vector3.new(0.55, 2.5, 0.22),
				CFrame = CFrame.new(poorOrigin + Vector3.new(i * 2.1, 1.35, 8.2)) * CFrame.Angles(0, 0, math.rad((i % 2 == 0) and 4 or -3)),
				Color = Color3.fromRGB(145, 118, 92),
				Material = Enum.Material.Wood,
				Parent = poorHouse,
			})
		end
	end

	-- --- BÊN PHẢI: BIỆT THỰ VÀNG SANG TRỌNG ---
	local richOrigin = o + Vector3.new(16, 0, -16)
	local richHouse = Instance.new("Model")
	richHouse.Name = "LuxuryGoldMansion"
	richHouse.Parent = setModel

	makePart({
		Name = "MarbleBase",
		Size = Vector3.new(26, 1.0, 20),
		Position = richOrigin + Vector3.new(0, 0.5, 0),
		Color = Color3.fromRGB(244, 240, 232),
		Material = Enum.Material.Marble,
		Parent = richHouse,
	})
	-- Thảm đỏ đón khách
	makePart({
		Name = "RedCarpet",
		Size = Vector3.new(4.8, 0.12, 11),
		Position = richOrigin + Vector3.new(0, 0.62, 10.5),
		Color = Color3.fromRGB(190, 34, 46),
		Material = Enum.Material.Fabric,
		Parent = richHouse,
	})
	-- Tầng 1 & Tầng 2
	makePart({
		Name = "FirstFloor",
		Size = Vector3.new(24, 10.5, 16),
		Position = richOrigin + Vector3.new(0, 6.25, -1),
		Color = Color3.fromRGB(252, 246, 234),
		Material = Enum.Material.SmoothPlastic,
		Parent = richHouse,
	})
	makePart({
		Name = "GoldTrimMid",
		Size = Vector3.new(24.8, 0.85, 16.8),
		Position = richOrigin + Vector3.new(0, 11.7, -1),
		Color = Color3.fromRGB(242, 196, 62),
		Material = Enum.Material.Metal,
		Reflectance = 0.25,
		Parent = richHouse,
	})
	makePart({
		Name = "SecondFloor",
		Size = Vector3.new(20, 8.5, 14),
		Position = richOrigin + Vector3.new(0, 16.3, -1.5),
		Color = Color3.fromRGB(252, 246, 234),
		Material = Enum.Material.SmoothPlastic,
		Parent = richHouse,
	})
	makePart({
		Name = "GoldRoofCrown",
		Size = Vector3.new(21.4, 1.2, 15.4),
		Position = richOrigin + Vector3.new(0, 21.1, -1.5),
		Color = Color3.fromRGB(242, 196, 62),
		Material = Enum.Material.Metal,
		Reflectance = 0.3,
		Parent = richHouse,
	})
	-- 4 cột Hy Lạp mặt tiền
	for _, cx in ipairs({ -7.5, -3.5, 3.5, 7.5 }) do
		makePart({
			Name = "Column",
			Size = Vector3.new(1.3, 10.5, 1.3),
			Position = richOrigin + Vector3.new(cx, 6.25, 7.5),
			Color = Color3.fromRGB(255, 250, 240),
			Material = Enum.Material.Marble,
			Parent = richHouse,
		})
	end
	-- Cửa đôi vàng sang trọng
	makePart({
		Name = "GrandDoor",
		Size = Vector3.new(4.6, 7.4, 0.45),
		Position = richOrigin + Vector3.new(0, 4.7, 7.1),
		Color = Color3.fromRGB(224, 174, 48),
		Material = Enum.Material.Metal,
		Reflectance = 0.2,
		Parent = richHouse,
	})
	-- Cửa sổ phát sáng ấm
	buildWindow(richHouse, richOrigin + Vector3.new(-8.2, 6.2, 7.1), Vector2.new(3.0, 4.0), Color3.fromRGB(235, 190, 60), true)
	buildWindow(richHouse, richOrigin + Vector3.new(8.2, 6.2, 7.1), Vector2.new(3.0, 4.0), Color3.fromRGB(235, 190, 60), true)
	buildWindow(richHouse, richOrigin + Vector3.new(0, 16.0, 5.6), Vector2.new(5.2, 4.2), Color3.fromRGB(235, 190, 60), true)

	-- Cây xanh & Đèn đường tạo chiều sâu hậu cảnh
	buildTree(setModel, o + Vector3.new(-30, 0, -10), 1.15)
	buildTree(setModel, o + Vector3.new(0, 0, -18), 1.0)
	buildTree(setModel, o + Vector3.new(34, 0, -12), 1.25)
	buildTree(setModel, o + Vector3.new(-22, 0, -32), 1.35)
	buildTree(setModel, o + Vector3.new(12, 0, -34), 1.3)

	buildStreetLamp(setModel, o + Vector3.new(-8, 0.5, 2.2), 1)
	buildStreetLamp(setModel, o + Vector3.new(10, 0.5, 2.2), 1)

	-- Xe cộ tỷ lệ chuẩn R15 tăng mạnh độ tương phản giàu - nghèo!
	PropBuilder.BuildMotorbike(setModel, CFrame.new(o + Vector3.new(-19, 0.5, 1.4)) * CFrame.Angles(0, math.rad(-68), 0), Color3.fromRGB(156, 62, 54))
	PropBuilder.BuildSupercar(setModel, CFrame.new(o + Vector3.new(17, 0.25, 7.6)) * CFrame.Angles(0, math.rad(82), 0), Color3.fromRGB(244, 192, 42))
	PropBuilder.BuildSedan(setModel, CFrame.new(o + Vector3.new(-24, 0.25, 16.5)) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(68, 128, 196))
	PropBuilder.BuildBench(setModel, CFrame.new(o + Vector3.new(-2, 0.5, -2.5)) * CFrame.Angles(0, math.rad(180), 0))

	return {
		SetModel = setModel,
		SpawnPoints = {
			MainLeft = o + Vector3.new(-13, 3.2, -1),
			MainCenter = o + Vector3.new(0, 3.2, -1),
			MainRight = o + Vector3.new(14, 3.2, -1),
			RoadCenter = o + Vector3.new(0, 3.2, 10),
		},
	}
end

-- =========================================================================
-- 2. PHÒNG NỘI THẤT 3 TƯỜNG (Mở mặt trước Z+ cho camera 9:16)
-- =========================================================================
function SetBuilderModule.BuildRoomSet(customParent: Instance?, style: ("poor" | "rich" | "normal")?, origin: Vector3?): SetAnchors
	local container = ensureSetContainer(customParent)
	local s = style or "normal"
	local o = origin or Vector3.new(0, 0, 0)

	local setModel = Instance.new("Model")
	setModel.Name = "RoomSet_" .. s
	setModel.Parent = container

	local wallColor = if s == "rich"
		then Color3.fromRGB(246, 238, 224)
		elseif s == "poor" then Color3.fromRGB(186, 178, 162)
		else Color3.fromRGB(234, 238, 244)

	local floorColor = if s == "rich"
		then Color3.fromRGB(238, 230, 215)
		elseif s == "poor" then Color3.fromRGB(125, 96, 70)
		else Color3.fromRGB(168, 126, 86)

	local floorMat = if s == "rich" then Enum.Material.Marble else Enum.Material.WoodPlanks

	-- Sàn + 3 tường + trần
	makePart({ Name = "Floor", Size = Vector3.new(24, 0.6, 20), Position = o + Vector3.new(0, 0.3, 0), Color = floorColor, Material = floorMat, Parent = setModel })
	makePart({ Name = "BackWall", Size = Vector3.new(24, 13, 0.8), Position = o + Vector3.new(0, 6.8, -10), Color = wallColor, Parent = setModel })
	makePart({ Name = "LeftWall", Size = Vector3.new(0.8, 13, 20), Position = o + Vector3.new(-12, 6.8, 0), Color = wallColor, Parent = setModel })
	makePart({ Name = "RightWall", Size = Vector3.new(0.8, 13, 20), Position = o + Vector3.new(12, 6.8, 0), Color = wallColor, Parent = setModel })
	makePart({ Name = "Ceiling", Size = Vector3.new(24, 0.6, 20), Position = o + Vector3.new(0, 13.5, 0), Color = Color3.fromRGB(248, 248, 250), Parent = setModel })

	-- Đèn trần ấm
	local lamp = makePart({
		Name = "CeilingLight",
		Size = Vector3.new(3.2, 0.35, 3.2),
		Position = o + Vector3.new(0, 13.0, -1),
		Color = Color3.fromRGB(255, 245, 218),
		Material = Enum.Material.Neon,
		Parent = setModel,
	})
	local pt = Instance.new("PointLight")
	pt.Brightness = if s == "poor" then 0.9 else 1.5
	pt.Range = 28
	pt.Color = Color3.fromRGB(255, 242, 215)
	pt.Parent = lamp

	-- Thảm giữa phòng
	makePart({
		Name = "Rug",
		Size = Vector3.new(10, 0.1, 7),
		Position = o + Vector3.new(0, 0.65, 1),
		Color = if s == "rich" then Color3.fromRGB(178, 42, 54) elseif s == "poor" then Color3.fromRGB(128, 122, 114) else Color3.fromRGB(82, 136, 178),
		Material = Enum.Material.Fabric,
		Parent = setModel,
	})

	-- Cửa sổ tường sau
	buildWindow(setModel, o + Vector3.new(0, 7.6, -9.55), Vector2.new(5.6, 4.2), Color3.fromRGB(245, 245, 248), true)

	-- Giường bên trái
	local bedColor = if s == "rich" then Color3.fromRGB(235, 186, 56) elseif s == "poor" then Color3.fromRGB(115, 92, 74) else Color3.fromRGB(92, 146, 210)
	makePart({ Name = "BedFrame", Size = Vector3.new(6.2, 1.4, 9.2), Position = o + Vector3.new(-7.6, 1.3, -4.6), Color = Color3.fromRGB(112, 76, 50), Material = Enum.Material.Wood, Parent = setModel })
	makePart({ Name = "Mattress", Size = Vector3.new(5.7, 0.9, 8.6), Position = o + Vector3.new(-7.6, 2.35, -4.6), Color = Color3.fromRGB(246, 246, 248), Material = Enum.Material.Fabric, Parent = setModel })
	makePart({ Name = "Blanket", Size = Vector3.new(5.85, 0.96, 5.4), Position = o + Vector3.new(-7.6, 2.4, -3.0), Color = bedColor, Material = Enum.Material.Fabric, Parent = setModel })
	makePart({ Name = "Pillow", Size = Vector3.new(3.6, 0.65, 1.8), Position = o + Vector3.new(-7.6, 3.05, -7.6), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Fabric, Parent = setModel })

	-- Bàn học bên phải + laptop + đạo cụ theo style
	makePart({ Name = "DeskTop", Size = Vector3.new(5.6, 0.35, 3.0), Position = o + Vector3.new(7.8, 3.6, -7.8), Color = Color3.fromRGB(132, 92, 62), Material = Enum.Material.Wood, Parent = setModel })
	makePart({ Name = "DeskLegL", Size = Vector3.new(0.4, 3.0, 2.6), Position = o + Vector3.new(5.3, 2.1, -7.8), Color = Color3.fromRGB(92, 64, 44), Material = Enum.Material.Wood, Parent = setModel })
	makePart({ Name = "DeskLegR", Size = Vector3.new(0.4, 3.0, 2.6), Position = o + Vector3.new(10.3, 2.1, -7.8), Color = Color3.fromRGB(92, 64, 44), Material = Enum.Material.Wood, Parent = setModel })
	PropBuilder.BuildLaptop(setModel, CFrame.new(o + Vector3.new(7.8, 3.78, -7.8)), if s == "rich" then "+100.000.000đ" else "SỐ DƯ: 15.000đ")
	if s == "rich" then
		PropBuilder.BuildGoldBarPile(setModel, o + Vector3.new(5.8, 3.78, -7.6))
		PropBuilder.BuildMoneyStack(setModel, o + Vector3.new(9.6, 3.78, -7.4), 1.0)
	end

	return {
		SetModel = setModel,
		SpawnPoints = {
			Center = o + Vector3.new(0, 3.6, 0),
			NearBed = o + Vector3.new(-3.2, 3.6, -2.5),
			NearDesk = o + Vector3.new(5.5, 3.6, -3.5),
		},
	}
end

-- =========================================================================
-- 3. LỚP HỌC (Bảng xanh, bàn giáo viên, dãy bàn học sinh)
-- =========================================================================
function SetBuilderModule.BuildClassroomSet(customParent: Instance?, origin: Vector3?): SetAnchors
	local container = ensureSetContainer(customParent)
	local o = origin or Vector3.new(0, 0, 0)

	local setModel = Instance.new("Model")
	setModel.Name = "ClassroomSet"
	setModel.Parent = container

	makePart({ Name = "Floor", Size = Vector3.new(30, 0.6, 26), Position = o + Vector3.new(0, 0.3, 0), Color = Color3.fromRGB(196, 178, 146), Material = Enum.Material.WoodPlanks, Parent = setModel })
	makePart({ Name = "FrontWall", Size = Vector3.new(30, 14, 0.8), Position = o + Vector3.new(0, 7.3, -13), Color = Color3.fromRGB(242, 238, 224), Parent = setModel })
	makePart({ Name = "LeftWall", Size = Vector3.new(0.8, 14, 26), Position = o + Vector3.new(-15, 7.3, 0), Color = Color3.fromRGB(242, 238, 224), Parent = setModel })
	makePart({ Name = "RightWall", Size = Vector3.new(0.8, 14, 26), Position = o + Vector3.new(15, 7.3, 0), Color = Color3.fromRGB(242, 238, 224), Parent = setModel })

	-- Bảng xanh + khung gỗ
	makePart({ Name = "BoardFrame", Size = Vector3.new(15.2, 5.4, 0.35), Position = o + Vector3.new(0, 7.4, -12.45), Color = Color3.fromRGB(122, 82, 48), Material = Enum.Material.Wood, Parent = setModel })
	makePart({ Name = "Chalkboard", Size = Vector3.new(14.4, 4.6, 0.42), Position = o + Vector3.new(0, 7.4, -12.42), Color = Color3.fromRGB(38, 84, 56), Material = Enum.Material.Slate, Parent = setModel })

	-- Bàn giáo viên
	makePart({ Name = "TeacherDesk", Size = Vector3.new(6.4, 3.2, 2.8), Position = o + Vector3.new(-5.5, 2.2, -8.5), Color = Color3.fromRGB(136, 94, 58), Material = Enum.Material.Wood, Parent = setModel })

	-- 2 hàng x 3 bàn học sinh
	for row = 0, 1 do
		for col = -1, 1 do
			local bx = col * 7.5
			local bz = -1.5 + row * 6.5
			makePart({ Name = "StudentDesk", Size = Vector3.new(4.8, 0.3, 2.4), Position = o + Vector3.new(bx, 3.2, bz), Color = Color3.fromRGB(178, 134, 88), Material = Enum.Material.Wood, Parent = setModel })
			makePart({ Name = "StudentChair", Size = Vector3.new(2.0, 1.8, 2.0), Position = o + Vector3.new(bx, 1.5, bz + 2.0), Color = Color3.fromRGB(82, 118, 168), Parent = setModel })
		end
	end

	return {
		SetModel = setModel,
		SpawnPoints = {
			Teacher = o + Vector3.new(0, 3.6, -9.2),
			StudentFront = o + Vector3.new(0, 3.6, 1.0),
			StudentSide = o + Vector3.new(7.5, 3.6, 1.0),
		},
	}
end

-- =========================================================================
-- 4. CÔNG VIÊN (Lối đi lát đá, đài phun nước, ghế băng, cây xanh, đèn đường)
-- =========================================================================
function SetBuilderModule.BuildParkSet(customParent: Instance?, origin: Vector3?): SetAnchors
	local container = ensureSetContainer(customParent)
	local o = origin or Vector3.new(0, 0, 0)

	local setModel = Instance.new("Model")
	setModel.Name = "ParkSet"
	setModel.Parent = container

	makePart({ Name = "ParkGrass", Size = Vector3.new(150, 1, 130), Position = o + Vector3.new(0, -0.5, -10), Color = Color3.fromRGB(92, 168, 82), Material = Enum.Material.Grass, Parent = setModel })
	makePart({ Name = "MainPath", Size = Vector3.new(12, 0.22, 90), Position = o + Vector3.new(0, 0.11, -10), Color = Color3.fromRGB(212, 206, 192), Material = Enum.Material.Cobblestone, Parent = setModel })
	makePart({ Name = "Plaza", Size = Vector3.new(26, 0.26, 26), Position = o + Vector3.new(0, 0.13, -12), Color = Color3.fromRGB(220, 214, 200), Material = Enum.Material.Cobblestone, Parent = setModel })

	-- Đài phun nước giữa công viên
	makePart({ Name = "FountainBasin", Size = Vector3.new(9.5, 1.4, 9.5), Position = o + Vector3.new(0, 0.9, -14), Color = Color3.fromRGB(232, 230, 224), Material = Enum.Material.Marble, Parent = setModel })
	makePart({ Name = "FountainWater", Size = Vector3.new(8.2, 0.9, 8.2), Position = o + Vector3.new(0, 1.25, -14), Color = Color3.fromRGB(72, 182, 236), Material = Enum.Material.Glass, Transparency = 0.25, Parent = setModel })
	makePart({ Name = "FountainPillar", Size = Vector3.new(1.8, 4.2, 1.8), Position = o + Vector3.new(0, 2.8, -14), Color = Color3.fromRGB(236, 234, 228), Material = Enum.Material.Marble, Parent = setModel })
	makePart({ Name = "FountainTopJet", Size = Vector3.new(0.8, 1.8, 0.8), Position = o + Vector3.new(0, 5.4, -14), Color = Color3.fromRGB(165, 228, 255), Material = Enum.Material.Neon, Transparency = 0.25, Parent = setModel })

	-- Ghế băng, đèn đường & cây xanh 2 bên
	PropBuilder.BuildBench(setModel, CFrame.new(o + Vector3.new(-8.5, 0.26, -3)) * CFrame.Angles(0, math.rad(155), 0))
	PropBuilder.BuildBench(setModel, CFrame.new(o + Vector3.new(8.5, 0.26, -3)) * CFrame.Angles(0, math.rad(-155), 0))
	buildStreetLamp(setModel, o + Vector3.new(-7.5, 0.11, 4), 1)
	buildStreetLamp(setModel, o + Vector3.new(7.5, 0.11, 4), 1)

	buildTree(setModel, o + Vector3.new(-19, 0, -8), 1.2)
	buildTree(setModel, o + Vector3.new(19, 0, -8), 1.25)
	buildTree(setModel, o + Vector3.new(-15, 0, -25), 1.35)
	buildTree(setModel, o + Vector3.new(15, 0, -25), 1.3)

	return {
		SetModel = setModel,
		SpawnPoints = {
			Center = o + Vector3.new(0, 3.2, 0),
			LeftBench = o + Vector3.new(-6, 3.2, -1),
			RightBench = o + Vector3.new(6, 3.2, -1),
		},
	}
end

-- =========================================================================
-- 5. CỬA HÀNG / SIÊU THỊ MINI (Mở mặt trước 9:16 + quầy thu ngân + kệ hàng + bảng hiệu)
-- =========================================================================
function SetBuilderModule.BuildShopSet(customParent: Instance?, shopTitle: string?, origin: Vector3?): SetAnchors
	local container = ensureSetContainer(customParent)
	local o = origin or Vector3.new(0, 0, 0)

	local setModel = Instance.new("Model")
	setModel.Name = "ShopSet"
	setModel.Parent = container

	makePart({ Name = "TileFloor", Size = Vector3.new(28, 0.6, 22), Position = o + Vector3.new(0, 0.3, 0), Color = Color3.fromRGB(240, 242, 246), Material = Enum.Material.SmoothPlastic, Parent = setModel })
	makePart({ Name = "BackWall", Size = Vector3.new(28, 13, 0.8), Position = o + Vector3.new(0, 6.8, -11), Color = Color3.fromRGB(246, 248, 252), Parent = setModel })
	makePart({ Name = "LeftWall", Size = Vector3.new(0.8, 13, 22), Position = o + Vector3.new(-14, 6.8, 0), Color = Color3.fromRGB(242, 245, 250), Parent = setModel })
	makePart({ Name = "RightWall", Size = Vector3.new(0.8, 13, 22), Position = o + Vector3.new(14, 6.8, 0), Color = Color3.fromRGB(242, 245, 250), Parent = setModel })
	makePart({ Name = "HeaderBanner", Size = Vector3.new(28, 2.2, 0.85), Position = o + Vector3.new(0, 12.2, -10.6), Color = Color3.fromRGB(32, 112, 212), Parent = setModel })

	-- Bảng hiệu tiếng Việt sắc nét phía sau quầy
	PropBuilder.BuildSignboard(
		setModel,
		CFrame.new(o + Vector3.new(0, 9.5, -10.35)) * CFrame.Angles(0, math.rad(180), 0),
		shopTitle or "SIÊU THỊ 24H — NƯỚC LÃ 50 TRIỆU",
		Vector2.new(13.5, 2.6),
		Color3.fromRGB(24, 34, 62),
		Color3.fromRGB(255, 226, 66)
	)

	-- Quầy thu ngân giữa cửa hàng
	makePart({ Name = "Counter", Size = Vector3.new(9.5, 3.2, 2.6), Position = o + Vector3.new(0, 2.2, -5.2), Color = Color3.fromRGB(236, 238, 244), Parent = setModel })
	makePart({ Name = "CounterTop", Size = Vector3.new(9.8, 0.25, 2.9), Position = o + Vector3.new(0, 3.9, -5.2), Color = Color3.fromRGB(48, 126, 224), Parent = setModel })
	PropBuilder.BuildLaptop(setModel, CFrame.new(o + Vector3.new(-2.4, 4.02, -5.2)), "TỔNG: 50.000.000đ")
	PropBuilder.BuildMoneyStack(setModel, o + Vector3.new(2.2, 4.02, -5.0), 1.0)

	-- Kệ hàng đầy màu sắc 2 bên
	local itemColors = {
		Color3.fromRGB(238, 86, 82),
		Color3.fromRGB(72, 178, 238),
		Color3.fromRGB(248, 202, 58),
		Color3.fromRGB(88, 198, 108),
	}
	for _, sideX in ipairs({ -10.5, 10.5 }) do
		makePart({ Name = "ShelfBack", Size = Vector3.new(2.2, 7.6, 12.5), Position = o + Vector3.new(sideX, 4.4, -2.0), Color = Color3.fromRGB(218, 222, 230), Material = Enum.Material.Metal, Parent = setModel })
		for row = 1, 3 do
			for col = -2, 2 do
				makePart({
					Name = "ProductBox",
					Size = Vector3.new(1.1, 1.15, 1.4),
					Position = o + Vector3.new(sideX + (if sideX < 0 then 0.85 else -0.85), 1.8 + (row - 1) * 2.1, -2.0 + col * 2.1),
					Color = itemColors[((row + col) % #itemColors) + 1],
					Parent = setModel,
				})
			end
		end
	end

	return {
		SetModel = setModel,
		SpawnPoints = {
			Cashier = o + Vector3.new(0, 3.6, -7.8),
			Customer = o + Vector3.new(0, 3.6, -1.8),
			CustomerSide = o + Vector3.new(4.5, 3.6, 1.5),
		},
	}
end

return SetBuilderModule
