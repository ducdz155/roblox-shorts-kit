--!strict
--[[
	CharacterBuilderModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/CharacterBuilderModule (ModuleScript)
	Tạo nhanh nhân vật Roblox chuẩn R15 (khớp Motor6D đầy đủ cho ActorModule + FaceModule)
	với quần áo, tóc 3D và phụ kiện (kính, cà vạt, vương miện, mũ) — KHÔNG dính áo mặc định logo Roblox,
	chạy 100% offline/không cần đợi duyệt asset!
	Các preset sẵn có: "boy_poor", "boy_casual", "girl_casual", "rich_boss", "dad_tired", "teacher".
]]

local FaceModule = require(script.Parent:WaitForChild("FaceModule"))

export type CharacterStyle = {
	skin: Color3,
	shirt: Color3,
	pants: Color3,
	shoes: Color3,
	hair: Color3,
	hairStyle: "short" | "spiky" | "long" | "slick",
	scale: number?,
	accessory: ("none" | "glasses" | "tie" | "crown" | "cap")?,
}

local CharacterBuilderModule = {}

local PRESETS: { [string]: CharacterStyle } = {
	boy_poor = {
		skin = Color3.fromRGB(244, 206, 174),
		shirt = Color3.fromRGB(132, 146, 164),
		pants = Color3.fromRGB(74, 80, 92),
		shoes = Color3.fromRGB(62, 54, 48),
		hair = Color3.fromRGB(36, 30, 28),
		hairStyle = "spiky",
		scale = 0.88,
		accessory = "none",
	},
	boy_casual = {
		skin = Color3.fromRGB(246, 208, 178),
		shirt = Color3.fromRGB(58, 134, 232),
		pants = Color3.fromRGB(48, 56, 74),
		shoes = Color3.fromRGB(238, 240, 244),
		hair = Color3.fromRGB(44, 34, 28),
		hairStyle = "short",
		scale = 0.92,
		accessory = "cap",
	},
	girl_casual = {
		skin = Color3.fromRGB(248, 214, 188),
		shirt = Color3.fromRGB(240, 112, 146),
		pants = Color3.fromRGB(64, 72, 98),
		shoes = Color3.fromRGB(248, 244, 246),
		hair = Color3.fromRGB(46, 30, 26),
		hairStyle = "long",
		scale = 0.90,
		accessory = "none",
	},
	rich_boss = {
		skin = Color3.fromRGB(242, 202, 170),
		shirt = Color3.fromRGB(36, 38, 48),
		pants = Color3.fromRGB(28, 30, 38),
		shoes = Color3.fromRGB(22, 22, 26),
		hair = Color3.fromRGB(58, 50, 44),
		hairStyle = "slick",
		scale = 1.05,
		accessory = "crown",
	},
	dad_tired = {
		skin = Color3.fromRGB(235, 194, 162),
		shirt = Color3.fromRGB(198, 204, 212),
		pants = Color3.fromRGB(66, 72, 82),
		shoes = Color3.fromRGB(54, 42, 36),
		hair = Color3.fromRGB(52, 48, 46),
		hairStyle = "short",
		scale = 1.02,
		accessory = "tie",
	},
	teacher = {
		skin = Color3.fromRGB(244, 206, 176),
		shirt = Color3.fromRGB(236, 242, 248),
		pants = Color3.fromRGB(46, 54, 68),
		shoes = Color3.fromRGB(42, 34, 30),
		hair = Color3.fromRGB(40, 32, 30),
		hairStyle = "slick",
		scale = 1.0,
		accessory = "glasses",
	},
}

local function ensureActorsFolder(customParent: Instance?): Folder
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
	local actors = (scene :: Instance):FindFirstChild("Actors")
	if not actors then
		local af = Instance.new("Folder")
		af.Name = "Actors"
		af.Parent = scene
		actors = af
	end
	return actors :: Folder
end

local function part(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Parent = parent
	return p
end

local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p1
	return m
end

local function weldProp(name: string, parentPart: BasePart, size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material?, model: Instance): Part
	local p = part(name, size, color, model)
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CFrame = parentPart.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = parentPart
	w.Part1 = p
	w.Parent = p
	return p
end

local function addHairAndAccessories(model: Model, head: BasePart, upperTorso: BasePart, style: CharacterStyle, s: number)
	-- Tóc 3D gọn gàng
	weldProp("HairTop", head, Vector3.new(1.32, 0.34, 1.32) * s, CFrame.new(0, 0.56 * s, 0), style.hair, nil, model)
	weldProp("HairBack", head, Vector3.new(1.30, 0.95, 0.28) * s, CFrame.new(0, 0.10 * s, 0.54 * s), style.hair, nil, model)
	weldProp("HairLeft", head, Vector3.new(0.18, 0.65, 1.15) * s, CFrame.new(-0.62 * s, 0.24 * s, 0.05 * s), style.hair, nil, model)
	weldProp("HairRight", head, Vector3.new(0.18, 0.65, 1.15) * s, CFrame.new(0.62 * s, 0.24 * s, 0.05 * s), style.hair, nil, model)

	if style.hairStyle == "spiky" then
		weldProp("HairSpike1", head, Vector3.new(0.35, 0.42, 0.35) * s, CFrame.new(-0.22 * s, 0.78 * s, -0.25 * s) * CFrame.Angles(math.rad(-20), 0, math.rad(15)), style.hair, nil, model)
		weldProp("HairSpike2", head, Vector3.new(0.35, 0.46, 0.35) * s, CFrame.new(0.22 * s, 0.80 * s, -0.20 * s) * CFrame.Angles(math.rad(-18), 0, math.rad(-15)), style.hair, nil, model)
	elseif style.hairStyle == "long" then
		weldProp("HairLongBack", head, Vector3.new(1.34, 1.45, 0.30) * s, CFrame.new(0, -0.58 * s, 0.56 * s), style.hair, nil, model)
	elseif style.hairStyle == "slick" then
		weldProp("HairFrontWave", head, Vector3.new(1.22, 0.24, 0.36) * s, CFrame.new(0, 0.54 * s, -0.52 * s) * CFrame.Angles(math.rad(-12), 0, 0), style.hair, nil, model)
	else
		weldProp("HairBangs", head, Vector3.new(1.16, 0.22, 0.22) * s, CFrame.new(0, 0.44 * s, -0.58 * s), style.hair, nil, model)
	end

	local acc = style.accessory or "none"
	if acc == "glasses" then
		local frameCol = Color3.fromRGB(32, 34, 42)
		weldProp("GlassL", head, Vector3.new(0.42, 0.28, 0.08) * s, CFrame.new(-0.26 * s, 0.04 * s, -0.63 * s), frameCol, Enum.Material.Metal, model)
		weldProp("GlassR", head, Vector3.new(0.42, 0.28, 0.08) * s, CFrame.new(0.26 * s, 0.04 * s, -0.63 * s), frameCol, Enum.Material.Metal, model)
		weldProp("GlassBridge", head, Vector3.new(0.16, 0.07, 0.08) * s, CFrame.new(0, 0.06 * s, -0.63 * s), frameCol, Enum.Material.Metal, model)
	elseif acc == "tie" then
		weldProp("TieKnot", upperTorso, Vector3.new(0.28, 0.22, 0.12) * s, CFrame.new(0, 0.55 * s, -0.54 * s), Color3.fromRGB(184, 38, 48), Enum.Material.Fabric, model)
		weldProp("TieBody", upperTorso, Vector3.new(0.22, 0.95, 0.10) * s, CFrame.new(0, 0.02 * s, -0.54 * s), Color3.fromRGB(184, 38, 48), Enum.Material.Fabric, model)
	elseif acc == "crown" then
		local gold = Color3.fromRGB(246, 198, 52)
		weldProp("CrownBand", head, Vector3.new(1.15, 0.26, 1.15) * s, CFrame.new(0, 0.80 * s, 0), gold, Enum.Material.Metal, model)
		for _, cx in ipairs({ -0.36, 0, 0.36 }) do
			weldProp("CrownTip", head, Vector3.new(0.24, 0.30, 0.24) * s, CFrame.new(cx * s, 1.02 * s, -0.44 * s), gold, Enum.Material.Metal, model)
		end
	elseif acc == "cap" then
		local capCol = Color3.fromRGB(224, 64, 58)
		weldProp("CapDome", head, Vector3.new(1.36, 0.42, 1.36) * s, CFrame.new(0, 0.62 * s, 0), capCol, Enum.Material.Fabric, model)
		weldProp("CapBrim", head, Vector3.new(1.26, 0.12, 0.66) * s, CFrame.new(0, 0.44 * s, -0.86 * s), capCol, Enum.Material.Fabric, model)
	end
end

function CharacterBuilderModule.Build(
	name: string,
	presetOrStyle: (string | CharacterStyle)?,
	spawnPos: Vector3?,
	customParent: Instance?
): Model
	local actorsFolder = ensureActorsFolder(customParent)
	local old = actorsFolder:FindFirstChild(name)
	if old then
		old:Destroy()
	end

	local style: CharacterStyle
	if typeof(presetOrStyle) == "table" then
		style = presetOrStyle :: CharacterStyle
	else
		local key = if typeof(presetOrStyle) == "string" then presetOrStyle else "boy_casual"
		style = PRESETS[key] or PRESETS.boy_casual
	end

	local s = style.scale or 1.0
	local pos = spawnPos or Vector3.new(0, 3.2, 0)

	local model = Instance.new("Model")
	model.Name = name
	model.Parent = actorsFolder

	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1) * s, Color3.new(1, 1, 1), model)
	hrp.Transparency = 1
	hrp.Anchored = true
	hrp.CFrame = CFrame.new(pos)

	local lowerTorso = part("LowerTorso", Vector3.new(1.9, 0.55, 1.0) * s, style.pants, model)
	local upperTorso = part("UpperTorso", Vector3.new(2.0, 1.5, 1.05) * s, style.shirt, model)
	local head = part("Head", Vector3.new(1.22, 1.22, 1.22) * s, style.skin, model)

	local lUpperArm = part("LeftUpperArm", Vector3.new(0.85, 1.05, 0.85) * s, style.shirt, model)
	local lLowerArm = part("LeftLowerArm", Vector3.new(0.82, 0.95, 0.82) * s, style.skin, model)
	local rUpperArm = part("RightUpperArm", Vector3.new(0.85, 1.05, 0.85) * s, style.shirt, model)
	local rLowerArm = part("RightLowerArm", Vector3.new(0.82, 0.95, 0.82) * s, style.skin, model)

	local lUpperLeg = part("LeftUpperLeg", Vector3.new(0.9, 1.05, 0.9) * s, style.pants, model)
	local lLowerLeg = part("LeftLowerLeg", Vector3.new(0.88, 1.0, 0.88) * s, style.shoes, model)
	local rUpperLeg = part("RightUpperLeg", Vector3.new(0.9, 1.05, 0.9) * s, style.pants, model)
	local rLowerLeg = part("RightLowerLeg", Vector3.new(0.88, 1.0, 0.88) * s, style.shoes, model)

	-- Khớp Motor6D chuẩn tên R15 để ActorModule nhận diện tự động
	motor("Root", hrp, lowerTorso, CFrame.new(0, -0.25 * s, 0), CFrame.new(0, 0, 0))
	motor("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.28 * s, 0), CFrame.new(0, -0.75 * s, 0))
	motor("Neck", upperTorso, head, CFrame.new(0, 0.78 * s, 0), CFrame.new(0, -0.60 * s, 0))

	motor("LeftShoulder", upperTorso, lUpperArm, CFrame.new(-1.44 * s, 0.52 * s, 0), CFrame.new(0, 0.36 * s, 0))
	motor("LeftElbow", lUpperArm, lLowerArm, CFrame.new(0, -0.52 * s, 0), CFrame.new(0, 0.45 * s, 0))
	motor("RightShoulder", upperTorso, rUpperArm, CFrame.new(1.44 * s, 0.52 * s, 0), CFrame.new(0, 0.36 * s, 0))
	motor("RightElbow", rUpperArm, rLowerArm, CFrame.new(0, -0.52 * s, 0), CFrame.new(0, 0.45 * s, 0))

	motor("LeftHip", lowerTorso, lUpperLeg, CFrame.new(-0.48 * s, -0.28 * s, 0), CFrame.new(0, 0.52 * s, 0))
	motor("LeftKnee", lUpperLeg, lLowerLeg, CFrame.new(0, -0.52 * s, 0), CFrame.new(0, 0.50 * s, 0))
	motor("RightHip", lowerTorso, rUpperLeg, CFrame.new(0.48 * s, -0.28 * s, 0), CFrame.new(0, 0.52 * s, 0))
	motor("RightKnee", rUpperLeg, rLowerLeg, CFrame.new(0, -0.52 * s, 0), CFrame.new(0, 0.50 * s, 0))

	local hum = Instance.new("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2.0 * s
	hum.Parent = model

	model.PrimaryPart = hrp
	addHairAndAccessories(model, head, upperTorso, style, s)
	FaceModule.Attach(model)

	return model
end

return CharacterBuilderModule
