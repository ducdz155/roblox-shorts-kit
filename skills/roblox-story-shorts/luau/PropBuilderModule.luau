--!strict
--[[
	PropBuilderModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/PropBuilderModule (ModuleScript)
	Thư viện xe cộ & đạo cụ tỷ lệ chuẩn nhân vật Roblox R15 (chiều cao R15 ~ 5.2 studs):
	- Xe cộ góc cạnh chuẩn (kính vát WedgePart, bánh xe trụ Cylinder đúng trục, mâm bạc, đèn Neon):
	  * BuildSupercar(parent, cf, bodyColor)   — Siêu xe thể thao (15.5 x 7.2 x 4.2 studs)
	  * BuildSedan(parent, cf, bodyColor)      — Xe hơi 4 chỗ (14.4 x 6.8 x 4.9 studs)
	  * BuildMotorbike(parent, cf, bodyColor)  — Xe máy kiểu Việt Nam (7.4 x 2.2 x 3.8 studs)
	- Đạo cụ kể chuyện Shorts đắt giá:
	  * BuildMoneyStack(parent, pos, scale)
	  * BuildGoldBarPile(parent, pos)
	  * BuildSmartphone(parent, cf, screenTitle, screenValue)  — Hiện số dư / tin nhắn bằng SurfaceGui
	  * BuildSignboard(parent, cf, text, bgColor, textColor)   — Bảng hiệu tiếng Việt 3D sắc nét
	  * BuildBench(parent, cf)                                 — Ghế băng công viên chuẩn ngồi R15
	  * BuildLaptop(parent, cf, screenText)                    — Laptop mở góc 110°
	- Tiện ích tỷ lệ & căn mặt đất:
	  * SnapToFloor(model, floorY)             — Đặt đáy model chạm chuẩn sàn floorY (không bay/không lún)
	  * FitHeight(model, targetHeightStuds)    — Tự scale model từ Creator Store khớp chiều cao chuẩn R15
]]

local PropBuilderModule = {}

local function part(props: {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame,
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
	p.CFrame = props.CFrame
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

local function wedge(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, trans: number, parent: Instance): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat
	w.Transparency = trans
	w.Anchored = true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

-- Bánh xe hình trụ Cylinder (trong Roblox trục Cylinder là trục X, nên X = bề dày lốp, Y = Z = đường kính)
local function addWheel(parent: Instance, baseCf: CFrame, offset: Vector3, diameter: number, thickness: number, rimColor: Color3)
	local wheelCf = baseCf * CFrame.new(offset)
	part({
		Name = "Tire",
		Size = Vector3.new(thickness, diameter, diameter),
		CFrame = wheelCf,
		Color = Color3.fromRGB(28, 30, 34),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Cylinder,
		Parent = parent,
	})
	part({
		Name = "Rim",
		Size = Vector3.new(thickness + 0.08, diameter * 0.58, diameter * 0.58),
		CFrame = wheelCf,
		Color = rimColor,
		Material = Enum.Material.Metal,
		Reflectance = 0.25,
		Shape = Enum.PartType.Cylinder,
		Parent = parent,
	})
end

-- Đặt đáy model khớp chính xác mặt sàn floorY (chống bay lơ lửng hoặc lún bánh)
function PropBuilderModule.SnapToFloor(model: Model, floorY: number)
	local boxCf, boxSize = model:GetBoundingBox()
	local minY = boxCf.Position.Y - (boxSize.Y * 0.5)
	local dy = floorY - minY
	if math.abs(dy) > 0.001 then
		model:PivotTo(model:GetPivot() + Vector3.new(0, dy, 0))
	end
end

-- Tự scale model (ví dụ đồ nhặt từ Creator Store) về đúng chiều cao mong muốn theo đơn vị stud
function PropBuilderModule.FitHeight(model: Model, targetHeightStuds: number)
	local _, boxSize = model:GetBoundingBox()
	if boxSize.Y > 0.05 and targetHeightStuds > 0.05 then
		local ratio = targetHeightStuds / boxSize.Y
		model:ScaleTo(model:GetScale() * ratio)
	end
end

-- =========================================================================
-- 1. SIÊU XE THỂ THAO (Tỷ lệ chuẩn R15: 15.5 dài x 7.2 rộng x 4.2 cao)
-- Mặt trước hướng theo -Z của cf (chuẩn CFrame.lookAt của Roblox)
-- =========================================================================
function PropBuilderModule.BuildSupercar(parent: Instance, cf: CFrame, bodyColor: Color3?): Model
	local col = bodyColor or Color3.fromRGB(238, 186, 36) -- Vàng siêu xe
	local glassCol = Color3.fromRGB(42, 54, 68)
	local darkTrim = Color3.fromRGB(26, 28, 34)

	local m = Instance.new("Model")
	m.Name = "Supercar"
	m.Parent = parent

	-- Khung gầm & thân dưới (gầm cao 0.9 stud, chuẩn tỷ lệ siêu xe)
	local chassis = part({
		Name = "Chassis",
		Size = Vector3.new(6.8, 0.55, 14.8),
		CFrame = cf * CFrame.new(0, 1.05, 0),
		Color = darkTrim,
		Material = Enum.Material.Metal,
		Parent = m,
	})
	m.PrimaryPart = chassis

	-- Thân chính sắc nét
	part({
		Name = "MainBody",
		Size = Vector3.new(7.0, 1.45, 14.4),
		CFrame = cf * CFrame.new(0, 1.95, 0.1),
		Color = col,
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.22,
		Parent = m,
	})
	-- Mũi xe vát khí động học về phía trước (-Z)
	wedge(
		"FrontHoodSlope",
		Vector3.new(6.7, 0.85, 3.8),
		cf * CFrame.new(0, 2.95, -4.9),
		col,
		Enum.Material.SmoothPlastic,
		0,
		m
	)
	-- Kính chắn gió vát góc chuẩn
	wedge(
		"Windshield",
		Vector3.new(5.6, 1.45, 3.2),
		cf * CFrame.new(0, 3.35, -1.7),
		glassCol,
		Enum.Material.Glass,
		0.15,
		m
	)
	-- Nóc cabin & kính hông
	part({
		Name = "CabinRoof",
		Size = Vector3.new(5.6, 1.42, 4.4),
		CFrame = cf * CFrame.new(0, 3.35, 2.05),
		Color = col,
		Reflectance = 0.18,
		Parent = m,
	})
	part({
		Name = "SideGlass",
		Size = Vector3.new(5.72, 1.05, 4.1),
		CFrame = cf * CFrame.new(0, 3.30, 1.95),
		Color = glassCol,
		Material = Enum.Material.Glass,
		Transparency = 0.2,
		Parent = m,
	})
	-- Kính đuôi nghiêng về sau (+Z)
	wedge(
		"RearSlope",
		Vector3.new(5.5, 1.38, 2.8),
		cf * CFrame.new(0, 3.33, 5.6) * CFrame.Angles(0, math.rad(180), 0),
		darkTrim,
		Enum.Material.Glass,
		0.2,
		m
	)
	-- Cánh gió thể thao (Spoiler)
	part({ Name = "SpoilerL", Size = Vector3.new(0.28, 0.85, 0.65), CFrame = cf * CFrame.new(-2.4, 3.05, 6.7), Color = darkTrim, Parent = m })
	part({ Name = "SpoilerR", Size = Vector3.new(0.28, 0.85, 0.65), CFrame = cf * CFrame.new(2.4, 3.05, 6.7), Color = darkTrim, Parent = m })
	part({ Name = "SpoilerWing", Size = Vector3.new(6.8, 0.22, 1.35), CFrame = cf * CFrame.new(0, 3.55, 6.85) * CFrame.Angles(math.rad(-8), 0, 0), Color = darkTrim, Parent = m })

	-- Đèn pha trước LED + đèn hậu đỏ Neon + lưới tản nhiệt
	for _, sx in ipairs({ -2.4, 2.4 }) do
		local hl = part({
			Name = "Headlight",
			Size = Vector3.new(1.35, 0.45, 0.25),
			CFrame = cf * CFrame.new(sx, 2.25, -7.12),
			Color = Color3.fromRGB(235, 246, 255),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Brightness = 2.0
		sl.Range = 28
		sl.Angle = 55
		sl.Parent = hl

		part({
			Name = "Taillight",
			Size = Vector3.new(1.65, 0.42, 0.25),
			CFrame = cf * CFrame.new(sx, 2.25, 7.32),
			Color = Color3.fromRGB(255, 42, 42),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		-- Gương chiếu hậu
		part({
			Name = "Mirror",
			Size = Vector3.new(0.65, 0.36, 0.42),
			CFrame = cf * CFrame.new(sx * 1.48, 2.85, -1.5),
			Color = col,
			Parent = m,
		})
	end
	part({ Name = "FrontGrille", Size = Vector3.new(3.6, 0.62, 0.25), CFrame = cf * CFrame.new(0, 1.65, -7.15), Color = darkTrim, Material = Enum.Material.Metal, Parent = m })

	-- 4 bánh xe chuẩn đường kính 2.45 studs
	local rimCol = Color3.fromRGB(230, 200, 95)
	addWheel(m, cf, Vector3.new(-3.45, 1.225, -4.4), 2.45, 1.05, rimCol)
	addWheel(m, cf, Vector3.new(3.45, 1.225, -4.4), 2.45, 1.05, rimCol)
	addWheel(m, cf, Vector3.new(-3.45, 1.225, 4.4), 2.45, 1.15, rimCol)
	addWheel(m, cf, Vector3.new(3.45, 1.225, 4.4), 2.45, 1.15, rimCol)

	PropBuilderModule.SnapToFloor(m, cf.Position.Y)
	return m
end

-- =========================================================================
-- 2. XE HƠI SEDAN 4 CHỖ (Tỷ lệ chuẩn R15: 14.4 x 6.8 x 4.9 studs)
-- =========================================================================
function PropBuilderModule.BuildSedan(parent: Instance, cf: CFrame, bodyColor: Color3?): Model
	local col = bodyColor or Color3.fromRGB(56, 118, 198)
	local glassCol = Color3.fromRGB(145, 185, 215)
	local darkTrim = Color3.fromRGB(36, 38, 44)

	local m = Instance.new("Model")
	m.Name = "SedanCar"
	m.Parent = parent

	local body = part({
		Name = "LowerBody",
		Size = Vector3.new(6.6, 1.85, 14.0),
		CFrame = cf * CFrame.new(0, 2.15, 0),
		Color = col,
		Reflectance = 0.12,
		Parent = m,
	})
	m.PrimaryPart = body

	part({ Name = "FrontBumper", Size = Vector3.new(6.75, 0.72, 0.65), CFrame = cf * CFrame.new(0, 1.48, -7.05), Color = darkTrim, Parent = m })
	part({ Name = "RearBumper", Size = Vector3.new(6.75, 0.72, 0.65), CFrame = cf * CFrame.new(0, 1.48, 7.05), Color = darkTrim, Parent = m })

	-- Khoang hành khách + kính nghiêng trước/sau
	part({ Name = "Cabin", Size = Vector3.new(5.8, 1.95, 6.2), CFrame = cf * CFrame.new(0, 3.95, 0.5), Color = col, Parent = m })
	part({ Name = "SideWindows", Size = Vector3.new(5.92, 1.35, 5.4), CFrame = cf * CFrame.new(0, 3.92, 0.5), Color = glassCol, Material = Enum.Material.Glass, Transparency = 0.25, Parent = m })
	wedge("Windshield", Vector3.new(5.6, 1.85, 2.0), cf * CFrame.new(0, 3.95, -3.55), glassCol, Enum.Material.Glass, 0.2, m)
	wedge("RearWindow", Vector3.new(5.6, 1.80, 1.7), cf * CFrame.new(0, 3.92, 4.4) * CFrame.Angles(0, math.rad(180), 0), glassCol, Enum.Material.Glass, 0.2, m)

	for _, sx in ipairs({ -2.25, 2.25 }) do
		part({ Name = "Headlight", Size = Vector3.new(1.25, 0.55, 0.22), CFrame = cf * CFrame.new(sx, 2.45, -7.05), Color = Color3.fromRGB(255, 250, 224), Material = Enum.Material.Neon, Parent = m })
		part({ Name = "Taillight", Size = Vector3.new(1.25, 0.55, 0.22), CFrame = cf * CFrame.new(sx, 2.45, 7.05), Color = Color3.fromRGB(235, 42, 42), Material = Enum.Material.Neon, Parent = m })
	end

	local rimCol = Color3.fromRGB(210, 215, 222)
	addWheel(m, cf, Vector3.new(-3.25, 1.25, -4.3), 2.5, 0.95, rimCol)
	addWheel(m, cf, Vector3.new(3.25, 1.25, -4.3), 2.5, 0.95, rimCol)
	addWheel(m, cf, Vector3.new(-3.25, 1.25, 4.3), 2.5, 0.95, rimCol)
	addWheel(m, cf, Vector3.new(3.25, 1.25, 4.3), 2.5, 0.95, rimCol)

	PropBuilderModule.SnapToFloor(m, cf.Position.Y)
	return m
end

-- =========================================================================
-- 3. XE MÁY KIỂU VIỆT NAM (Tỷ lệ chuẩn R15: 7.4 dài x 2.2 rộng x 3.8 cao)
-- =========================================================================
function PropBuilderModule.BuildMotorbike(parent: Instance, cf: CFrame, bodyColor: Color3?): Model
	local col = bodyColor or Color3.fromRGB(192, 46, 46)
	local dark = Color3.fromRGB(34, 36, 40)
	local silver = Color3.fromRGB(196, 202, 210)

	local m = Instance.new("Model")
	m.Name = "Motorbike"
	m.Parent = parent

	-- 2 bánh trước/sau (đường kính 2.05 studs)
	addWheel(m, cf, Vector3.new(0, 1.025, -2.55), 2.05, 0.45, silver)
	addWheel(m, cf, Vector3.new(0, 1.025, 2.45), 2.05, 0.50, silver)

	-- Thân khung giữa + sàn để chân
	local frame = part({
		Name = "BodyFrame",
		Size = Vector3.new(1.35, 1.05, 4.4),
		CFrame = cf * CFrame.new(0, 1.55, 0.15),
		Color = col,
		Parent = m,
	})
	m.PrimaryPart = frame

	-- Yên da đen chuẩn chiều cao ngồi R15
	part({ Name = "Seat", Size = Vector3.new(1.25, 0.48, 3.0), CFrame = cf * CFrame.new(0, 2.30, 0.95), Color = dark, Material = Enum.Material.Fabric, Parent = m })
	-- Yếm trước + cột lái nghiêng nhẹ 16°
	part({ Name = "FrontShield", Size = Vector3.new(1.75, 2.25, 0.45), CFrame = cf * CFrame.new(0, 2.35, -1.85) * CFrame.Angles(math.rad(-16), 0, 0), Color = Color3.fromRGB(238, 240, 244), Parent = m })
	part({ Name = "Fork", Size = Vector3.new(0.45, 2.6, 0.35), CFrame = cf * CFrame.new(0, 2.25, -2.2) * CFrame.Angles(math.rad(-16), 0, 0), Color = silver, Material = Enum.Material.Metal, Parent = m })
	-- Đầu đèn & tay lái
	part({ Name = "Handlebar", Size = Vector3.new(2.45, 0.22, 0.25), CFrame = cf * CFrame.new(0, 3.52, -1.78), Color = dark, Material = Enum.Material.Metal, Parent = m })
	part({ Name = "HeadlightUnit", Size = Vector3.new(1.05, 0.62, 0.65), CFrame = cf * CFrame.new(0, 3.55, -2.02), Color = col, Parent = m })
	part({ Name = "HeadlightBulb", Size = Vector3.new(0.82, 0.44, 0.12), CFrame = cf * CFrame.new(0, 3.55, -2.36), Color = Color3.fromRGB(255, 248, 210), Material = Enum.Material.Neon, Parent = m })
	-- Ống xả bên phải
	part({ Name = "Exhaust", Size = Vector3.new(0.32, 0.36, 2.5), CFrame = cf * CFrame.new(0.68, 1.15, 1.55) * CFrame.Angles(math.rad(6), 0, 0), Color = silver, Material = Enum.Material.Metal, Reflectance = 0.25, Parent = m })

	PropBuilderModule.SnapToFloor(m, cf.Position.Y)
	return m
end

-- =========================================================================
-- 4. ĐẠO CỤ BIỂU TƯỢNG VIRAL (Tiền, Vàng, Điện thoại số dư, Bảng hiệu 3D, Ghế, Laptop)
-- =========================================================================
function PropBuilderModule.BuildMoneyStack(parent: Instance, pos: Vector3, scale: number?): Model
	local s = scale or 1.0
	local m = Instance.new("Model")
	m.Name = "MoneyStack"
	m.Parent = parent

	local bill = part({
		Name = "Bills",
		Size = Vector3.new(1.3, 0.42, 0.65) * s,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.21 * s, 0)),
		Color = Color3.fromRGB(84, 178, 92),
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	m.PrimaryPart = bill
	part({
		Name = "Band",
		Size = Vector3.new(0.28, 0.45, 0.68) * s,
		CFrame = bill.CFrame,
		Color = Color3.fromRGB(246, 244, 232),
		Parent = m,
	})
	return m
end

function PropBuilderModule.BuildGoldBarPile(parent: Instance, pos: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "GoldBarPile"
	m.Parent = parent
	local gold = Color3.fromRGB(246, 198, 48)
	local offsets = {
		Vector3.new(-0.7, 0.25, 0),
		Vector3.new(0, 0.25, 0),
		Vector3.new(0.7, 0.25, 0),
		Vector3.new(-0.35, 0.72, 0),
		Vector3.new(0.35, 0.72, 0),
		Vector3.new(0, 1.19, 0),
	}
	for i, off in ipairs(offsets) do
		local p = part({
			Name = "GoldBar_" .. tostring(i),
			Size = Vector3.new(0.62, 0.45, 1.35),
			CFrame = CFrame.new(pos + off),
			Color = gold,
			Material = Enum.Material.Metal,
			Reflectance = 0.35,
			Parent = m,
		})
		if i == 1 then
			m.PrimaryPart = p
		end
	end
	return m
end

-- Điện thoại hiện màn hình số dư / thông báo (cực hợp quay Close-Up!)
function PropBuilderModule.BuildSmartphone(parent: Instance, cf: CFrame, screenTitle: string?, screenValue: string?): Model
	local m = Instance.new("Model")
	m.Name = "Smartphone"
	m.Parent = parent

	local body = part({
		Name = "PhoneBody",
		Size = Vector3.new(1.1, 2.1, 0.14),
		CFrame = cf,
		Color = Color3.fromRGB(24, 26, 32),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	m.PrimaryPart = body

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(260, 480)
	gui.LightInfluence = 0.05
	gui.Parent = body

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.9, 0, 0.24, 0)
	title.Position = UDim2.new(0.05, 0, 0.14, 0)
	title.BackgroundTransparency = 1
	title.Text = screenTitle or "SỐ DƯ TÀI KHOẢN"
	title.TextColor3 = Color3.fromRGB(165, 200, 235)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.Parent = bg

	local val = Instance.new("TextLabel")
	val.Size = UDim2.new(0.92, 0, 0.32, 0)
	val.Position = UDim2.new(0.04, 0, 0.42, 0)
	val.BackgroundTransparency = 1
	val.Text = screenValue or "+990.000.000đ"
	val.TextColor3 = Color3.fromRGB(80, 245, 130)
	val.Font = Enum.Font.GothamBlack
	val.TextScaled = true
	val.Parent = bg

	return m
end

-- Bảng hiệu 3D tiếng Việt sắc nét (gắn trước tiệm, nhà, cổng trường...)
function PropBuilderModule.BuildSignboard(
	parent: Instance,
	cf: CFrame,
	text: string,
	size: Vector2?,
	bgColor: Color3?,
	textColor: Color3?
): Model
	local sz = size or Vector2.new(9.0, 2.4)
	local m = Instance.new("Model")
	m.Name = "Signboard"
	m.Parent = parent

	local board = part({
		Name = "Board",
		Size = Vector3.new(sz.X, sz.Y, 0.35),
		CFrame = cf,
		Color = bgColor or Color3.fromRGB(28, 34, 52),
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	m.PrimaryPart = board

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(800, math.max(180, math.floor(800 * (sz.Y / sz.X))))
	gui.LightInfluence = 0.15
	gui.Parent = board

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.94, 0.86)
	lbl.Position = UDim2.fromScale(0.03, 0.07)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = textColor or Color3.fromRGB(255, 224, 68)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = gui

	return m
end

function PropBuilderModule.BuildBench(parent: Instance, cf: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "ParkBench"
	m.Parent = parent
	local wood = Color3.fromRGB(148, 98, 58)
	local iron = Color3.fromRGB(46, 50, 56)

	local seat = part({ Name = "Seat", Size = Vector3.new(6.2, 0.3, 1.8), CFrame = cf * CFrame.new(0, 1.65, 0), Color = wood, Material = Enum.Material.WoodPlanks, Parent = m })
	m.PrimaryPart = seat
	part({ Name = "Backrest", Size = Vector3.new(6.2, 1.35, 0.28), CFrame = cf * CFrame.new(0, 2.55, 0.78) * CFrame.Angles(math.rad(-12), 0, 0), Color = wood, Material = Enum.Material.WoodPlanks, Parent = m })
	for _, lx in ipairs({ -2.5, 2.5 }) do
		part({ Name = "Leg", Size = Vector3.new(0.35, 1.65, 1.65), CFrame = cf * CFrame.new(lx, 0.825, 0), Color = iron, Material = Enum.Material.Metal, Parent = m })
	end
	PropBuilderModule.SnapToFloor(m, cf.Position.Y)
	return m
end

function PropBuilderModule.BuildLaptop(parent: Instance, cf: CFrame, screenText: string?): Model
	local m = Instance.new("Model")
	m.Name = "Laptop"
	m.Parent = parent
	local silver = Color3.fromRGB(192, 198, 206)

	local base = part({ Name = "Base", Size = Vector3.new(2.1, 0.12, 1.5), CFrame = cf * CFrame.new(0, 0.06, 0), Color = silver, Material = Enum.Material.Metal, Parent = m })
	m.PrimaryPart = base
	local screen = part({ Name = "Screen", Size = Vector3.new(2.1, 1.38, 0.1), CFrame = cf * CFrame.new(0, 0.72, -0.78) * CFrame.Angles(math.rad(-16), 0, 0), Color = Color3.fromRGB(28, 32, 42), Material = Enum.Material.Metal, Parent = m })

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(420, 260)
	gui.LightInfluence = 0.05
	gui.Parent = screen

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(22, 34, 58)
	lbl.Text = screenText or "HỆ THỐNG ĐANG HOẠT ĐỘNG..."
	lbl.TextColor3 = Color3.fromRGB(110, 240, 175)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = gui

	return m
end

return PropBuilderModule
