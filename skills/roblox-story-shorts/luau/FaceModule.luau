--!strict
--[[
	FaceModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/FaceModule (ModuleScript)
	Hệ thống biểu cảm khuôn mặt cho nhân vật Roblox R15/R6 chạy NGAY KHÔNG CẦN UPLOAD DECAL:
	- Dựng bằng SurfaceGui vector sắc nét ở mọi khoảng cách cận mặt (Close-Up).
	- 12 cảm xúc: neutral, happy, excited, sad, crying, angry, shocked, scared, sleepy, sweat, smug, confused.
	- Tự động chớp mắt (auto-blink), liếc mắt (LookOffset), và nhép miệng theo nhịp nói (SetTalking).
	- Tùy chọn: điền CUSTOM_DECALS nếu muốn dùng bộ ảnh mặt PNG upload riêng.
]]

local TweenService = game:GetService("TweenService")

export type MoodName =
	"neutral"
	| "happy"
	| "excited"
	| "sad"
	| "crying"
	| "angry"
	| "shocked"
	| "scared"
	| "sleepy"
	| "sweat"
	| "smug"
	| "confused"

type MoodSpec = {
	eyeScaleY: number,
	eyeScaleX: number,
	eyelidTop: number,
	leftBrowRot: number,
	rightBrowRot: number,
	leftBrowY: number,
	rightBrowY: number,
	mouthW: number,
	mouthH: number,
	mouthY: number,
	mouthRadius: number,
	showTeeth: boolean,
	showBlush: boolean,
	showSweat: boolean,
	showTears: boolean,
}

type FaceState = {
	character: Model,
	head: BasePart,
	gui: SurfaceGui,
	root: Frame,
	leftEye: Frame,
	rightEye: Frame,
	leftLid: Frame,
	rightLid: Frame,
	leftBrow: Frame,
	rightBrow: Frame,
	mouth: Frame,
	mouthCorner: UICorner,
	teeth: Frame,
	leftBlush: Frame,
	rightBlush: Frame,
	sweat: Frame,
	leftTear: Frame,
	rightTear: Frame,
	mood: string,
	talking: boolean,
	talkToken: number,
	blinkToken: number,
	lookX: number,
	lookY: number,
	originalDecal: Decal?,
	originalDecalTransparency: number?,
}

local FaceModule = {}

-- Tùy chọn: nếu bạn tự upload bộ Decal PNG lên Roblox, điền rbxassetid://... vào đây.
-- Nếu để trống (mặc định), module dùng khuôn mặt SurfaceGui vector sắc nét.
FaceModule.CUSTOM_DECALS = {} :: { [string]: string }

local INK_COLOR = Color3.fromRGB(24, 24, 30)
local BLUSH_COLOR = Color3.fromRGB(255, 130, 145)
local TEAR_COLOR = Color3.fromRGB(110, 200, 255)
local SWEAT_COLOR = Color3.fromRGB(95, 195, 255)

local MOODS: { [string]: MoodSpec } = {
	neutral = {
		eyeScaleY = 1.0, eyeScaleX = 1.0, eyelidTop = 0.0,
		leftBrowRot = 0, rightBrowRot = 0, leftBrowY = 0.25, rightBrowY = 0.25,
		mouthW = 0.20, mouthH = 0.035, mouthY = 0.72, mouthRadius = 0.5,
		showTeeth = false, showBlush = false, showSweat = false, showTears = false,
	},
	happy = {
		eyeScaleY = 0.85, eyeScaleX = 1.05, eyelidTop = 0.0,
		leftBrowRot = -6, rightBrowRot = 6, leftBrowY = 0.21, rightBrowY = 0.21,
		mouthW = 0.30, mouthH = 0.11, mouthY = 0.71, mouthRadius = 0.45,
		showTeeth = true, showBlush = true, showSweat = false, showTears = false,
	},
	excited = {
		eyeScaleY = 1.2, eyeScaleX = 1.15, eyelidTop = 0.0,
		leftBrowRot = -10, rightBrowRot = 10, leftBrowY = 0.17, rightBrowY = 0.17,
		mouthW = 0.34, mouthH = 0.16, mouthY = 0.72, mouthRadius = 0.4,
		showTeeth = true, showBlush = true, showSweat = false, showTears = false,
	},
	sad = {
		eyeScaleY = 0.9, eyeScaleX = 1.0, eyelidTop = 0.18,
		leftBrowRot = -16, rightBrowRot = 16, leftBrowY = 0.26, rightBrowY = 0.26,
		mouthW = 0.18, mouthH = 0.032, mouthY = 0.76, mouthRadius = 0.5,
		showTeeth = false, showBlush = false, showSweat = false, showTears = true,
	},
	crying = {
		eyeScaleY = 0.55, eyeScaleX = 1.1, eyelidTop = 0.28,
		leftBrowRot = -22, rightBrowRot = 22, leftBrowY = 0.25, rightBrowY = 0.25,
		mouthW = 0.24, mouthH = 0.13, mouthY = 0.75, mouthRadius = 0.38,
		showTeeth = false, showBlush = false, showSweat = false, showTears = true,
	},
	angry = {
		eyeScaleY = 0.85, eyeScaleX = 1.0, eyelidTop = 0.25,
		leftBrowRot = 22, rightBrowRot = -22, leftBrowY = 0.28, rightBrowY = 0.28,
		mouthW = 0.26, mouthH = 0.08, mouthY = 0.74, mouthRadius = 0.25,
		showTeeth = true, showBlush = false, showSweat = false, showTears = false,
	},
	shocked = {
		eyeScaleY = 1.32, eyeScaleX = 1.22, eyelidTop = 0.0,
		leftBrowRot = -12, rightBrowRot = 12, leftBrowY = 0.14, rightBrowY = 0.14,
		mouthW = 0.18, mouthH = 0.18, mouthY = 0.73, mouthRadius = 0.5,
		showTeeth = false, showBlush = false, showSweat = true, showTears = false,
	},
	scared = {
		eyeScaleY = 1.25, eyeScaleX = 1.15, eyelidTop = 0.0,
		leftBrowRot = -18, rightBrowRot = 18, leftBrowY = 0.17, rightBrowY = 0.17,
		mouthW = 0.24, mouthH = 0.13, mouthY = 0.75, mouthRadius = 0.35,
		showTeeth = true, showBlush = false, showSweat = true, showTears = false,
	},
	sleepy = {
		eyeScaleY = 0.35, eyeScaleX = 1.05, eyelidTop = 0.62,
		leftBrowRot = -5, rightBrowRot = 5, leftBrowY = 0.30, rightBrowY = 0.30,
		mouthW = 0.12, mouthH = 0.09, mouthY = 0.73, mouthRadius = 0.5,
		showTeeth = false, showBlush = false, showSweat = false, showTears = false,
	},
	sweat = {
		eyeScaleY = 0.92, eyeScaleX = 1.0, eyelidTop = 0.1,
		leftBrowRot = -10, rightBrowRot = 10, leftBrowY = 0.23, rightBrowY = 0.23,
		mouthW = 0.22, mouthH = 0.04, mouthY = 0.73, mouthRadius = 0.5,
		showTeeth = false, showBlush = true, showSweat = true, showTears = false,
	},
	smug = {
		eyeScaleY = 0.72, eyeScaleX = 1.05, eyelidTop = 0.35,
		leftBrowRot = 10, rightBrowRot = -14, leftBrowY = 0.27, rightBrowY = 0.20,
		mouthW = 0.24, mouthH = 0.06, mouthY = 0.72, mouthRadius = 0.4,
		showTeeth = true, showBlush = false, showSweat = false, showTears = false,
	},
	confused = {
		eyeScaleY = 1.0, eyeScaleX = 1.0, eyelidTop = 0.08,
		leftBrowRot = -14, rightBrowRot = 12, leftBrowY = 0.19, rightBrowY = 0.29,
		mouthW = 0.15, mouthH = 0.045, mouthY = 0.74, mouthRadius = 0.5,
		showTeeth = false, showBlush = false, showSweat = true, showTears = false,
	},
}

local states: { [Model]: FaceState } = {}

local function addCorner(parent: GuiObject, scale: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
	return c
end

local function makeEye(parent: Instance, name: string, posX: number, headColor: Color3): (Frame, Frame)
	local eye = Instance.new("Frame")
	eye.Name = name
	eye.AnchorPoint = Vector2.new(0.5, 0.5)
	eye.Position = UDim2.fromScale(posX, 0.46)
	eye.Size = UDim2.fromScale(0.14, 0.20)
	eye.BackgroundColor3 = INK_COLOR
	eye.BorderSizePixel = 0
	eye.ClipsDescendants = true
	eye.Parent = parent
	addCorner(eye, 0.5)

	-- Điểm sáng mắt giúp nhân vật có thần hơn khi quay Close-Up
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.Position = UDim2.fromScale(0.22, 0.16)
	shine.Size = UDim2.fromScale(0.32, 0.28)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.Parent = eye
	addCorner(shine, 0.5)

	local lid = Instance.new("Frame")
	lid.Name = "Eyelid"
	lid.Position = UDim2.fromScale(0, 0)
	lid.Size = UDim2.fromScale(1, 0)
	lid.BackgroundColor3 = headColor
	lid.BorderSizePixel = 0
	lid.ZIndex = 3
	lid.Parent = eye

	return eye, lid
end

local function makeBrow(parent: Instance, name: string, posX: number): Frame
	local brow = Instance.new("Frame")
	brow.Name = name
	brow.AnchorPoint = Vector2.new(0.5, 0.5)
	brow.Position = UDim2.fromScale(posX, 0.25)
	brow.Size = UDim2.fromScale(0.20, 0.048)
	brow.BackgroundColor3 = INK_COLOR
	brow.BorderSizePixel = 0
	brow.ZIndex = 4
	brow.Parent = parent
	addCorner(brow, 0.5)
	return brow
end

local function makeBlush(parent: Instance, name: string, posX: number): Frame
	local b = Instance.new("Frame")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(posX, 0.61)
	b.Size = UDim2.fromScale(0.15, 0.07)
	b.BackgroundColor3 = BLUSH_COLOR
	b.BackgroundTransparency = 0.45
	b.BorderSizePixel = 0
	b.Visible = false
	b.Parent = parent
	addCorner(b, 0.5)
	return b
end

local function makeTear(parent: Instance, name: string, posX: number): Frame
	local t = Instance.new("Frame")
	t.Name = name
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.fromScale(posX, 0.54)
	t.Size = UDim2.fromScale(0.065, 0.22)
	t.BackgroundColor3 = TEAR_COLOR
	t.BackgroundTransparency = 0.2
	t.BorderSizePixel = 0
	t.Visible = false
	t.ZIndex = 2
	t.Parent = parent
	addCorner(t, 0.5)
	return t
end

local function applyEyePositions(st: FaceState)
	local dx = math.clamp(st.lookX, -1, 1) * 0.045
	local dy = math.clamp(st.lookY, -1, 1) * 0.035
	st.leftEye.Position = UDim2.fromScale(0.32 + dx, 0.46 + dy)
	st.rightEye.Position = UDim2.fromScale(0.68 + dx, 0.46 + dy)
end

local function startBlinkLoop(st: FaceState)
	st.blinkToken += 1
	local token = st.blinkToken

	task.spawn(function()
		while states[st.character] == st and st.blinkToken == token and st.gui.Parent ~= nil do
			task.wait(2.2 + math.random() * 2.4)
			if states[st.character] ~= st or st.blinkToken ~= token or st.gui.Parent == nil then
				break
			end
			local spec = MOODS[st.mood] or MOODS.neutral
			local baseLid = spec.eyelidTop
			if baseLid < 0.85 then
				st.leftLid.Size = UDim2.fromScale(1, 1)
				st.rightLid.Size = UDim2.fromScale(1, 1)
				task.wait(0.11)
				if states[st.character] ~= st or st.blinkToken ~= token or st.gui.Parent == nil then
					break
				end
				st.leftLid.Size = UDim2.fromScale(1, baseLid)
				st.rightLid.Size = UDim2.fromScale(1, baseLid)
			end
		end
	end)
end

function FaceModule.Attach(character: Model): FaceState?
	if states[character] and states[character].gui.Parent ~= nil then
		return states[character]
	end

	local headInst = character:FindFirstChild("Head")
	if not headInst or not headInst:IsA("BasePart") then
		warn("[FaceModule] Không tìm thấy Head trên nhân vật:", character.Name)
		return nil
	end
	local head = headInst :: BasePart

	-- Xóa SurfaceGui cũ nếu từng gắn
	local oldGui = head:FindFirstChild("StoryKitFaceGui")
	if oldGui then
		oldGui:Destroy()
	end

	-- Ẩn decal 'face' mặc định để không bị đè 2 mặt
	local origDecal: Decal? = nil
	local origTrans: number? = nil
	local maybeDecal = head:FindFirstChild("face")
	if maybeDecal and maybeDecal:IsA("Decal") then
		origDecal = maybeDecal
		origTrans = maybeDecal.Transparency
		maybeDecal.Transparency = 1
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "StoryKitFaceGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 256)
	gui.LightInfluence = 0.25
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	gui.Parent = head

	local root = Instance.new("Frame")
	root.Name = "FaceRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = gui

	local headColor = head.Color
	local leftEye, leftLid = makeEye(root, "LeftEye", 0.32, headColor)
	local rightEye, rightLid = makeEye(root, "RightEye", 0.68, headColor)
	local leftBrow = makeBrow(root, "LeftBrow", 0.32)
	local rightBrow = makeBrow(root, "RightBrow", 0.68)
	local leftBlush = makeBlush(root, "LeftBlush", 0.20)
	local rightBlush = makeBlush(root, "RightBlush", 0.80)
	local leftTear = makeTear(root, "LeftTear", 0.32)
	local rightTear = makeTear(root, "RightTear", 0.68)

	local sweat = Instance.new("Frame")
	sweat.Name = "SweatDrop"
	sweat.AnchorPoint = Vector2.new(0.5, 0.5)
	sweat.Position = UDim2.fromScale(0.84, 0.24)
	sweat.Size = UDim2.fromScale(0.08, 0.13)
	sweat.BackgroundColor3 = SWEAT_COLOR
	sweat.BorderSizePixel = 0
	sweat.Visible = false
	sweat.ZIndex = 5
	sweat.Parent = root
	addCorner(sweat, 0.5)

	local mouth = Instance.new("Frame")
	mouth.Name = "Mouth"
	mouth.AnchorPoint = Vector2.new(0.5, 0.5)
	mouth.Position = UDim2.fromScale(0.5, 0.72)
	mouth.Size = UDim2.fromScale(0.20, 0.035)
	mouth.BackgroundColor3 = INK_COLOR
	mouth.BorderSizePixel = 0
	mouth.ClipsDescendants = true
	mouth.ZIndex = 4
	mouth.Parent = root
	local mouthCorner = addCorner(mouth, 0.5)

	local teeth = Instance.new("Frame")
	teeth.Name = "Teeth"
	teeth.Position = UDim2.fromScale(0.10, 0)
	teeth.Size = UDim2.fromScale(0.80, 0.36)
	teeth.BackgroundColor3 = Color3.new(1, 1, 1)
	teeth.BorderSizePixel = 0
	teeth.Visible = false
	teeth.Parent = mouth
	addCorner(teeth, 0.3)

	local st: FaceState = {
		character = character,
		head = head,
		gui = gui,
		root = root,
		leftEye = leftEye,
		rightEye = rightEye,
		leftLid = leftLid,
		rightLid = rightLid,
		leftBrow = leftBrow,
		rightBrow = rightBrow,
		mouth = mouth,
		mouthCorner = mouthCorner,
		teeth = teeth,
		leftBlush = leftBlush,
		rightBlush = rightBlush,
		sweat = sweat,
		leftTear = leftTear,
		rightTear = rightTear,
		mood = "neutral",
		talking = false,
		talkToken = 0,
		blinkToken = 0,
		lookX = 0,
		lookY = 0,
		originalDecal = origDecal,
		originalDecalTransparency = origTrans,
	}

	states[character] = st
	FaceModule.SetMood(character, "neutral")
	startBlinkLoop(st)
	return st
end

function FaceModule.SetMood(character: Model, mood: string)
	-- Ưu tiên Custom Decal nếu người dùng đã điền Asset ID
	local customId = FaceModule.CUSTOM_DECALS[mood]
	if customId and customId ~= "" then
		local headInst = character:FindFirstChild("Head")
		if headInst and headInst:IsA("BasePart") then
			local existingGui = headInst:FindFirstChild("StoryKitFaceGui")
			if existingGui and existingGui:IsA("SurfaceGui") then
				existingGui.Enabled = false
			end
			local decal = headInst:FindFirstChild("face")
			if not decal or not decal:IsA("Decal") then
				local newDecal = Instance.new("Decal")
				newDecal.Name = "face"
				newDecal.Face = Enum.NormalId.Front
				newDecal.Parent = headInst
				decal = newDecal
			end
			local d = decal :: Decal
			d.Transparency = 0
			d.Texture = customId
		end
		return
	end

	local st = FaceModule.Attach(character)
	if not st then
		return
	end
	st.gui.Enabled = true

	local spec = MOODS[mood]
	if not spec then
		warn("[FaceModule] Không biết mood:", mood, "- Dùng 'neutral'.")
		mood = "neutral"
		spec = MOODS.neutral
	end
	st.mood = mood

	local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local eyeSize = UDim2.fromScale(0.14 * spec.eyeScaleX, 0.20 * spec.eyeScaleY)

	TweenService:Create(st.leftEye, info, { Size = eyeSize }):Play()
	TweenService:Create(st.rightEye, info, { Size = eyeSize }):Play()
	TweenService:Create(st.leftLid, info, { Size = UDim2.fromScale(1, spec.eyelidTop) }):Play()
	TweenService:Create(st.rightLid, info, { Size = UDim2.fromScale(1, spec.eyelidTop) }):Play()

	TweenService:Create(st.leftBrow, info, {
		Rotation = spec.leftBrowRot,
		Position = UDim2.fromScale(0.32, spec.leftBrowY),
	}):Play()
	TweenService:Create(st.rightBrow, info, {
		Rotation = spec.rightBrowRot,
		Position = UDim2.fromScale(0.68, spec.rightBrowY),
	}):Play()

	if not st.talking then
		TweenService:Create(st.mouth, info, {
			Size = UDim2.fromScale(spec.mouthW, spec.mouthH),
			Position = UDim2.fromScale(0.5, spec.mouthY),
		}):Play()
		st.mouthCorner.CornerRadius = UDim.new(spec.mouthRadius, 0)
	end

	st.teeth.Visible = spec.showTeeth
	st.leftBlush.Visible = spec.showBlush
	st.rightBlush.Visible = spec.showBlush
	st.sweat.Visible = spec.showSweat
	st.leftTear.Visible = spec.showTears
	st.rightTear.Visible = spec.showTears
	applyEyePositions(st)
end

function FaceModule.LookOffset(character: Model, offsetX: number, offsetY: number)
	local st = FaceModule.Attach(character)
	if not st then
		return
	end
	st.lookX = offsetX
	st.lookY = offsetY
	applyEyePositions(st)
end

function FaceModule.SetTalking(character: Model, isTalking: boolean)
	local st = FaceModule.Attach(character)
	if not st then
		return
	end

	st.talking = isTalking
	st.talkToken += 1
	local token = st.talkToken

	if not isTalking then
		local spec = MOODS[st.mood] or MOODS.neutral
		st.mouth.Size = UDim2.fromScale(spec.mouthW, spec.mouthH)
		st.mouth.Position = UDim2.fromScale(0.5, spec.mouthY)
		st.mouthCorner.CornerRadius = UDim.new(spec.mouthRadius, 0)
		return
	end

	-- Các khẩu hình nói cơ bản (đóng, mở chữ A, tròn chữ O, ngang chữ E/I)
	local shapes = {
		{ w = 0.24, h = 0.13, r = 0.40 },
		{ w = 0.18, h = 0.04, r = 0.50 },
		{ w = 0.17, h = 0.15, r = 0.50 },
		{ w = 0.27, h = 0.09, r = 0.38 },
		{ w = 0.20, h = 0.045, r = 0.50 },
	}

	task.spawn(function()
		local idx = 1
		while states[character] == st and st.talking and st.talkToken == token and st.gui.Parent ~= nil do
			local s = shapes[idx]
			local spec = MOODS[st.mood] or MOODS.neutral
			st.mouth.Size = UDim2.fromScale(s.w, s.h)
			st.mouth.Position = UDim2.fromScale(0.5, spec.mouthY)
			st.mouthCorner.CornerRadius = UDim.new(s.r, 0)
			idx = (idx % #shapes) + 1
			task.wait(0.075 + math.random() * 0.055)
		end
	end)
end

-- Khẩu hình khớp âm tiếng Việt theo track sinh ra từ audio_timing.py (stepSec ~ 0.06s)
-- Mã khẩu hình: "C" (đóng/im lặng/m-b-p), "A" (mở rộng a/ă/â), "O" (tròn o/ô/ơ/u/ư), "E" (ngang e/ê/i)
function FaceModule.PlayMouthTrack(character: Model, track: string, stepSec: number?)
	local st = FaceModule.Attach(character)
	if not st then
		return
	end

	st.talking = true
	st.talkToken += 1
	local token = st.talkToken
	local dt = stepSec or 0.06

	local visemes: { [string]: { w: number, h: number, r: number, teeth: boolean } } = {
		C = { w = 0.19, h = 0.036, r = 0.50, teeth = false },
		A = { w = 0.26, h = 0.165, r = 0.38, teeth = true },
		O = { w = 0.17, h = 0.155, r = 0.50, teeth = false },
		E = { w = 0.29, h = 0.085, r = 0.34, teeth = true },
	}

	task.spawn(function()
		local t0 = os.clock()
		local len = #track
		for i = 1, len do
			if states[character] ~= st or not st.talking or st.talkToken ~= token or st.gui.Parent == nil then
				return
			end
			local code = string.sub(track, i, i)
			local v = visemes[code] or visemes.C
			local spec = MOODS[st.mood] or MOODS.neutral
			st.mouth.Size = UDim2.fromScale(v.w, v.h)
			st.mouth.Position = UDim2.fromScale(0.5, spec.mouthY)
			st.mouthCorner.CornerRadius = UDim.new(v.r, 0)
			st.teeth.Visible = v.teeth or spec.showTeeth

			local targetElapsed = i * dt
			local remain = targetElapsed - (os.clock() - t0)
			if remain > 0 then
				task.wait(remain)
			end
		end
		if states[character] == st and st.talkToken == token then
			FaceModule.SetTalking(character, false)
		end
	end)
end

function FaceModule.Detach(character: Model)
	local st = states[character]
	if not st then
		return
	end
	st.talking = false
	st.talkToken += 1
	st.blinkToken += 1
	if st.gui then
		st.gui:Destroy()
	end
	if st.originalDecal and st.originalDecal.Parent then
		st.originalDecal.Transparency = st.originalDecalTransparency or 0
	end
	states[character] = nil
end

function FaceModule.StopAll()
	for char, st in pairs(states) do
		st.talking = false
		st.talkToken += 1
	end
end

return FaceModule
