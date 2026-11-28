--!strict
--[[
	DirectorModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/DirectorModule (ModuleScript)
	Bộ điều phối quay phim shot-by-shot 60fps cho Roblox Shorts 9:16:
	- Hỗ trợ căn khung tự động (FrameActor: WS/MS/MCU/CU/Low/High và FrameOTS).
	- Chuyển động camera mượt (TweenService + dolly + FOV tween + shake nhẹ).
	- PlayAll(shots) để quay liền mạch; PlayShot(shots, N) để quay lại ĐÚNG 1 shot bị lỗi.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LightingPresets = require(script.Parent:WaitForChild("LightingPresets"))
local FaceModule = require(script.Parent:WaitForChild("FaceModule"))
local ActorModule = require(script.Parent:WaitForChild("ActorModule"))

export type ShotType = "WS" | "MS" | "MCU" | "CU" | "Low" | "High"

export type ActorDirective = {
	actor: string,
	position: Vector3?,
	faceToward: (Vector3 | string)?,
	mood: string?,
	talking: boolean?,
	mouthTrack: string?, -- Chuỗi khẩu hình tiếng Việt ("CCAAOOEE...") từ audio_timing.py
	mouthStep: number?,
	lookOffset: Vector2?,
	anim: string?,
	moveTo: Vector3?,
}

export type CameraDirective = {
	-- Cách 1: Tự căn khung theo nhân vật (khuyên dùng, chuẩn 9:16)
	actor: string?,
	shotType: ShotType?,
	yawDeg: number?,
	heightOffset: number?,
	dolly: number?, -- > 0 tiến lại gần, < 0 lùi ra xa

	-- Cách 2: Góc qua vai (Over-the-shoulder)
	otsBehind: string?,
	otsTarget: string?,
	otsSide: number?, -- 1 = vai phải, -1 = vai trái

	-- Cách 3: Tọa độ CFrame thủ công
	startCFrame: CFrame?,
	endCFrame: CFrame?,

	-- Tùy chỉnh chung
	fovStart: number?,
	fovEnd: number?,
	easingStyle: Enum.EasingStyle?,
	easingDirection: Enum.EasingDirection?,
	shakeIntensity: number?,
	shakeDuration: number?,
}

export type ShotEntry = {
	id: number,
	duration: number,
	lighting: string?,
	lightingTween: number?,
	caption: string?,
	camera: CameraDirective,
	actions: { ActorDirective }?,
}

export type PlayOptions = {
	actorsFolder: Instance?,
	countdownSeconds: number?,
	onShotStart: ((shot: ShotEntry, index: number, total: number) -> ())?,
	onComplete: (() -> ())?,
}

local DirectorModule = {}

local runToken = 0
local activeTweens: { Tween } = {}
local shakeConn: RBXScriptConnection? = nil

local SHOT_DEFAULTS: { [string]: { dist: number, fov: number, yFocus: number, yCam: number } } = {
	WS = { dist = 14.5, fov = 58, yFocus = 0.8, yCam = 2.0 },
	MS = { dist = 8.2, fov = 50, yFocus = 0.4, yCam = 0.7 },
	MCU = { dist = 5.2, fov = 46, yFocus = 1.2, yCam = 1.3 },
	CU = { dist = 3.3, fov = 42, yFocus = 1.55, yCam = 1.55 },
	Low = { dist = 4.8, fov = 48, yFocus = 1.4, yCam = -0.3 },
	High = { dist = 6.0, fov = 50, yFocus = 0.8, yCam = 3.2 },
}

local function findActorsFolder(custom: Instance?): Instance?
	if custom then
		return custom
	end
	local scene = workspace:FindFirstChild("StoryScene")
	if scene then
		local actors = scene:FindFirstChild("Actors")
		if actors then
			return actors
		end
	end
	return workspace
end

local function findActor(name: string, folder: Instance?): Model?
	local root = findActorsFolder(folder)
	if root then
		local direct = root:FindFirstChild(name)
		if direct and direct:IsA("Model") then
			return direct
		end
	end
	local fallback = workspace:FindFirstChild(name, true)
	if fallback and fallback:IsA("Model") then
		return fallback
	end
	warn("[DirectorModule] Không tìm thấy nhân vật:", name)
	return nil
end

local function getActorAnchor(actor: Model): (Vector3, Vector3)
	local hrp = actor:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position, hrp.CFrame.LookVector
	end
	local pivot = actor:GetPivot()
	return pivot.Position, pivot.LookVector
end

-- Helper căn khung 9:16 chuẩn quanh nhân vật
function DirectorModule.FrameActor(
	actor: Model,
	shotType: ShotType?,
	yawDeg: number?,
	heightOffset: number?
): (CFrame, number)
	local preset = SHOT_DEFAULTS[shotType or "MCU"] or SHOT_DEFAULTS.MCU
	local pos, forward = getActorAnchor(actor)

	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if flatForward.Magnitude < 0.01 then
		flatForward = Vector3.new(0, 0, -1)
	else
		flatForward = flatForward.Unit
	end

	local rotated = (CFrame.Angles(0, math.rad(yawDeg or 0), 0) * flatForward).Unit
	local extraY = heightOffset or 0
	local focusPos = pos + Vector3.new(0, preset.yFocus + extraY, 0)
	local camPos = pos + rotated * preset.dist + Vector3.new(0, preset.yCam + extraY, 0)

	return CFrame.lookAt(camPos, focusPos), preset.fov
end

-- Helper góc qua vai (Over-the-Shoulder)
function DirectorModule.FrameOTS(behindActor: Model, targetActor: Model, side: number?): (CFrame, number)
	local pA = getActorAnchor(behindActor)
	local pB = getActorAnchor(targetActor)
	local dir = Vector3.new(pB.X - pA.X, 0, pB.Z - pA.Z)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, -1)
	else
		dir = dir.Unit
	end
	local right = dir:Cross(Vector3.yAxis).Unit
	local s = side or 1
	local camPos = pA - dir * 2.6 + right * (1.45 * s) + Vector3.new(0, 1.85, 0)
	local focusPos = pB + Vector3.new(0, 1.45, 0)
	return CFrame.lookAt(camPos, focusPos), 46
end

-- Dịch chuyển camera dọc theo trục nhìn (dolly > 0 là tiến lại gần)
function DirectorModule.WithDolly(cf: CFrame, deltaForward: number): CFrame
	return cf * CFrame.new(0, 0, -deltaForward)
end

local function clearCameraEffects()
	for _, tw in ipairs(activeTweens) do
		pcall(function()
			tw:Cancel()
		end)
	end
	table.clear(activeTweens)
	if shakeConn then
		shakeConn:Disconnect()
		shakeConn = nil
	end
end

function DirectorModule.Stop()
	runToken += 1
	clearCameraEffects()
	FaceModule.StopAll()
	ActorModule.StopAll()
end

local function applyActions(actions: { ActorDirective }?, duration: number, actorsFolder: Instance?)
	if not actions then
		return
	end
	for _, act in ipairs(actions) do
		local model = findActor(act.actor, actorsFolder)
		if model then
			if act.position then
				local lookPos: Vector3? = nil
				if typeof(act.faceToward) == "Vector3" then
					lookPos = act.faceToward :: Vector3
				elseif typeof(act.faceToward) == "string" then
					local other = findActor(act.faceToward :: string, actorsFolder)
					if other then
						local p = getActorAnchor(other)
						lookPos = p
					end
				end
				ActorModule.Place(model, act.position, lookPos)
			elseif act.faceToward then
				if typeof(act.faceToward) == "Vector3" then
					ActorModule.FaceTarget(model, act.faceToward :: Vector3)
				elseif typeof(act.faceToward) == "string" then
					local other = findActor(act.faceToward :: string, actorsFolder)
					if other then
						ActorModule.FaceTarget(model, other)
					end
				end
			end

			if act.mood then
				FaceModule.SetMood(model, act.mood)
			end
			if act.lookOffset then
				FaceModule.LookOffset(model, act.lookOffset.X, act.lookOffset.Y)
			end
			if act.mouthTrack and act.mouthTrack ~= "" then
				FaceModule.PlayMouthTrack(model, act.mouthTrack, act.mouthStep)
			elseif act.talking ~= nil then
				FaceModule.SetTalking(model, act.talking)
			end
			if act.anim then
				ActorModule.Play(model, act.anim)
			end
			if act.moveTo then
				ActorModule.MoveTo(model, act.moveTo, duration)
			end
		end
	end
end

local function resolveCamera(camDir: CameraDirective, actorsFolder: Instance?): (CFrame, CFrame, number, number)
	local startCf: CFrame
	local defaultFov = 48

	if camDir.startCFrame then
		startCf = camDir.startCFrame
	elseif camDir.otsBehind and camDir.otsTarget then
		local a = findActor(camDir.otsBehind, actorsFolder)
		local b = findActor(camDir.otsTarget, actorsFolder)
		if a and b then
			startCf, defaultFov = DirectorModule.FrameOTS(a, b, camDir.otsSide)
		else
			startCf = CFrame.new(0, 5, 12)
		end
	elseif camDir.actor then
		local a = findActor(camDir.actor, actorsFolder)
		if a then
			startCf, defaultFov = DirectorModule.FrameActor(a, camDir.shotType, camDir.yawDeg, camDir.heightOffset)
		else
			startCf = CFrame.new(0, 5, 12)
		end
	else
		startCf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new(0, 5, 12)
	end

	local endCf = camDir.endCFrame
	if not endCf then
		local dolly = camDir.dolly
		if dolly == nil then
			dolly = 0.45 -- Mặc định luôn trượt nhẹ để khung hình sống động
		end
		endCf = DirectorModule.WithDolly(startCf, dolly)
	end

	local fovStart = camDir.fovStart or defaultFov
	local fovEnd = camDir.fovEnd or fovStart
	return startCf, endCf, fovStart, fovEnd
end

local function runSingleShot(shot: ShotEntry, token: number, actorsFolder: Instance?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable

	if shot.lighting then
		LightingPresets.Apply(shot.lighting, shot.lightingTween or 0)
	end

	-- Tắt talking cũ trước khi bật action shot mới
	FaceModule.StopAll()
	applyActions(shot.actions, shot.duration, actorsFolder)

	clearCameraEffects()
	local startCf, endCf, fovStart, fovEnd = resolveCamera(shot.camera, actorsFolder)
	camera.CFrame = startCf
	camera.FieldOfView = fovStart

	local dur = math.max(0.1, shot.duration)
	local info = TweenInfo.new(
		dur,
		shot.camera.easingStyle or Enum.EasingStyle.Sine,
		shot.camera.easingDirection or Enum.EasingDirection.InOut
	)

	-- Nếu có shake, nội suy thủ công qua RenderStepped để cộng rung mà không xung đột Tween
	local shakeAmp = shot.camera.shakeIntensity or 0
	local shakeDur = shot.camera.shakeDuration or math.min(0.45, dur)

	if shakeAmp > 0 then
		local t0 = os.clock()
		shakeConn = RunService.RenderStepped:Connect(function()
			if runToken ~= token then
				clearCameraEffects()
				return
			end
			local elapsed = os.clock() - t0
			local alpha = math.clamp(elapsed / dur, 0, 1)
			local eased = TweenService:GetValue(alpha, info.EasingStyle, info.EasingDirection)
			local baseCf = startCf:Lerp(endCf, eased)
			camera.FieldOfView = fovStart + (fovEnd - fovStart) * eased

			if elapsed < shakeDur then
				local decay = 1 - (elapsed / shakeDur)
				local rx = (math.random() - 0.5) * 2 * shakeAmp * decay
				local ry = (math.random() - 0.5) * 2 * shakeAmp * decay
				camera.CFrame = baseCf * CFrame.new(rx, ry, 0)
			else
				camera.CFrame = baseCf
			end
		end)
	else
		local tw = TweenService:Create(camera, info, {
			CFrame = endCf,
			FieldOfView = fovEnd,
		})
		table.insert(activeTweens, tw)
		tw:Play()
	end

	local tStart = os.clock()
	while os.clock() - tStart < dur do
		if runToken ~= token then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

-- Phát riêng 1 shot bất kỳ (cực tiện để quay lại ĐÚNG 1 shot bị lỗi)
function DirectorModule.PlayShot(shots: { ShotEntry }, shotIndex: number, options: PlayOptions?)
	if shotIndex < 1 or shotIndex > #shots then
		warn("[DirectorModule] Số shot không hợp lệ:", shotIndex)
		return
	end
	DirectorModule.Stop()
	runToken += 1
	local token = runToken

	local opts: PlayOptions = options or {}
	local shot = shots[shotIndex]

	task.spawn(function()
		if opts.countdownSeconds and opts.countdownSeconds > 0 then
			task.wait(opts.countdownSeconds)
			if runToken ~= token then
				return
			end
		end
		if opts.onShotStart then
			opts.onShotStart(shot, shotIndex, #shots)
		end
		runSingleShot(shot, token, opts.actorsFolder)
		if runToken == token then
			FaceModule.StopAll()
			if opts.onComplete then
				opts.onComplete()
			end
		end
	end)
end

-- Phát trọn bộ timeline từ Shot 1 đến hết
function DirectorModule.PlayAll(shots: { ShotEntry }, options: PlayOptions?)
	DirectorModule.Stop()
	runToken += 1
	local token = runToken
	local opts: PlayOptions = options or {}

	task.spawn(function()
		if opts.countdownSeconds and opts.countdownSeconds > 0 then
			task.wait(opts.countdownSeconds)
			if runToken ~= token then
				return
			end
		end

		for i, shot in ipairs(shots) do
			if runToken ~= token then
				return
			end
			if opts.onShotStart then
				opts.onShotStart(shot, i, #shots)
			end
			runSingleShot(shot, token, opts.actorsFolder)
		end

		if runToken == token then
			FaceModule.StopAll()
			clearCameraEffects()
			if opts.onComplete then
				opts.onComplete()
			end
		end
	end)
end

return DirectorModule
