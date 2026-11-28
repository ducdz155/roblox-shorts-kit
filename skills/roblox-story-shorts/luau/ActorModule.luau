--!strict
--[[
	ActorModule.luau
	Đặt tại: ReplicatedStorage/StoryKit/ActorModule (ModuleScript)
	Điều khiển vị trí, hướng nhìn, di chuyển và diễn xuất cho nhân vật R15 / R6:
	- Nếu bạn điền Animation ID (export từ Blender/Rojo) vào ANIMATION_IDS -> tự động phát AnimationTrack.
	- Nếu để trống -> tự động dùng chuyển động procedural (idle thở, talk vung tay, shock giật mình,
	  nod gật đầu, shake lắc đầu, point chỉ tay, sleep gục ngủ, cheer giơ tay) bằng Motor6D.C0
	  và luôn phục hồi khớp chính xác về trạng thái gốc.
]]

local RunService = game:GetService("RunService")

type JointCache = { [Motor6D]: CFrame }

type ActorRuntime = {
	actor: Model,
	action: string,
	token: number,
	conn: RBXScriptConnection?,
	track: AnimationTrack?,
	baseC0: JointCache,
}

local ActorModule = {}

-- Dán rbxassetid://... vào đây nếu bạn có bộ animation riêng (ví dụ export từ Blender).
ActorModule.ANIMATION_IDS = {
	idle = "",
	walk = "",
	run = "",
	talk = "",
	point = "",
	shock = "",
	sit = "",
	sleep = "",
	cheer = "",
	nod = "",
	shake = "",
} :: { [string]: string }

local runtimes: { [Model]: ActorRuntime } = {}

local function getRootPart(actor: Model): BasePart?
	local hrp = actor:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	if actor.PrimaryPart then
		return actor.PrimaryPart
	end
	return nil
end

local function collectMotors(actor: Model): { [string]: Motor6D }
	local map: { [string]: Motor6D } = {}
	for _, desc in ipairs(actor:GetDescendants()) do
		if desc:IsA("Motor6D") then
			map[desc.Name] = desc
		end
	end
	return map
end

local function getOrCreateRuntime(actor: Model): ActorRuntime
	local rt = runtimes[actor]
	if rt then
		return rt
	end
	local baseC0: JointCache = {}
	for _, desc in ipairs(actor:GetDescendants()) do
		if desc:IsA("Motor6D") then
			baseC0[desc] = desc.C0
		end
	end
	rt = {
		actor = actor,
		action = "idle",
		token = 0,
		conn = nil,
		track = nil,
		baseC0 = baseC0,
	}
	runtimes[actor] = rt
	return rt
end

local function restoreJoints(rt: ActorRuntime)
	for motor, c0 in pairs(rt.baseC0) do
		if motor.Parent then
			motor.C0 = c0
		end
	end
end

local function stopRuntime(rt: ActorRuntime)
	rt.token += 1
	if rt.conn then
		rt.conn:Disconnect()
		rt.conn = nil
	end
	if rt.track then
		pcall(function()
			rt.track:Stop(0.15)
		end)
		rt.track = nil
	end
	restoreJoints(rt)
end

-- Đặt nhân vật tại tọa độ (tự giữ thẳng đứng theo trục Y) và hướng mặt về lookAtPos nếu có.
function ActorModule.Place(actor: Model, targetPos: Vector3, lookAtPos: Vector3?)
	local hrp = getRootPart(actor)
	local cf: CFrame
	if lookAtPos then
		local flatTarget = Vector3.new(lookAtPos.X, targetPos.Y, lookAtPos.Z)
		if (flatTarget - targetPos).Magnitude > 0.01 then
			cf = CFrame.lookAt(targetPos, flatTarget)
		else
			cf = CFrame.new(targetPos)
		end
	else
		cf = CFrame.new(targetPos)
	end

	if hrp then
		local wasAnchored = hrp.Anchored
		hrp.Anchored = true
		actor:PivotTo(cf)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.Anchored = wasAnchored
	else
		actor:PivotTo(cf)
	end
end

function ActorModule.FaceTarget(actor: Model, target: Vector3 | Model)
	local hrp = getRootPart(actor)
	if not hrp then
		return
	end
	local targetPos: Vector3
	if typeof(target) == "Instance" and target:IsA("Model") then
		local otherHrp = getRootPart(target)
		if not otherHrp then
			return
		end
		targetPos = otherHrp.Position
	else
		targetPos = target :: Vector3
	end
	ActorModule.Place(actor, hrp.Position, targetPos)
end

function ActorModule.SetAnchored(actor: Model, anchored: boolean)
	local hrp = getRootPart(actor)
	if hrp then
		hrp.Anchored = anchored
	end
end

function ActorModule.Play(actor: Model, actionName: string)
	local rt = getOrCreateRuntime(actor)
	stopRuntime(rt)
	rt.action = actionName

	-- 1. Thử phát AnimationTrack thật nếu người dùng đã điền Animation ID
	local animId = ActorModule.ANIMATION_IDS[actionName]
	if animId and animId ~= "" then
		local hum = actor:FindFirstChildOfClass("Humanoid")
		if hum then
			local animator = hum:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = hum
			end
			local anim = Instance.new("Animation")
			anim.AnimationId = animId
			local ok, track = pcall(function()
				return (animator :: Animator):LoadAnimation(anim)
			end)
			anim:Destroy()
			if ok and track then
				track.Looped = (actionName ~= "shock")
				track:Play(0.15)
				rt.track = track
				return
			end
		end
	end

	-- 2. Procedural Fallback cho cả R15 và R6 (chạy ngay không cần asset)
	local motors = collectMotors(actor)
	local neck = motors["Neck"]
	local waist = motors["Waist"]
	local rShoulder = motors["RightShoulder"] or motors["Right Shoulder"]
	local lShoulder = motors["LeftShoulder"] or motors["Left Shoulder"]
	local rElbow = motors["RightElbow"]
	local lElbow = motors["LeftElbow"]

	local startTime = os.clock()
	local token = rt.token

	rt.conn = RunService.RenderStepped:Connect(function()
		if rt.token ~= token or actor.Parent == nil then
			if rt.conn then
				rt.conn:Disconnect()
				rt.conn = nil
			end
			return
		end

		local t = os.clock() - startTime
		local function offsetMotor(m: Motor6D?, delta: CFrame)
			if m and rt.baseC0[m] then
				m.C0 = rt.baseC0[m] * delta
			end
		end

		if actionName == "idle" then
			local breath = math.sin(t * 2.2)
			offsetMotor(waist, CFrame.Angles(math.rad(breath * 1.5), 0, 0))
			offsetMotor(neck, CFrame.Angles(math.rad(breath * 1.2), math.rad(math.sin(t * 0.9) * 3), 0))
			offsetMotor(rShoulder, CFrame.Angles(0, 0, math.rad(-2 - breath * 1.5)))
			offsetMotor(lShoulder, CFrame.Angles(0, 0, math.rad(2 + breath * 1.5)))
		elseif actionName == "talk" then
			local g1 = math.sin(t * 5.2)
			local g2 = math.cos(t * 3.7)
			offsetMotor(neck, CFrame.Angles(math.rad(g1 * 5), math.rad(g2 * 6), 0))
			offsetMotor(waist, CFrame.Angles(math.rad(3 + g2 * 2), math.rad(g2 * 4), 0))
			offsetMotor(rShoulder, CFrame.Angles(math.rad(35 + g1 * 18), 0, math.rad(-10)))
			offsetMotor(lShoulder, CFrame.Angles(math.rad(22 - g2 * 14), 0, math.rad(10)))
			offsetMotor(rElbow, CFrame.Angles(math.rad(35 + g2 * 12), 0, 0))
			offsetMotor(lElbow, CFrame.Angles(math.rad(28 + g1 * 10), 0, 0))
		elseif actionName == "point" then
			local bob = math.sin(t * 3.0) * 3
			offsetMotor(rShoulder, CFrame.Angles(math.rad(88 + bob), 0, math.rad(-8)))
			offsetMotor(rElbow, CFrame.Angles(math.rad(8), 0, 0))
			offsetMotor(waist, CFrame.Angles(math.rad(4), math.rad(-10), 0))
			offsetMotor(neck, CFrame.Angles(0, math.rad(8), 0))
		elseif actionName == "shock" then
			local damp = math.exp(-t * 3.2)
			local jolt = math.sin(t * 16) * damp
			offsetMotor(waist, CFrame.Angles(math.rad(-14 * damp - 6), 0, 0))
			offsetMotor(neck, CFrame.Angles(math.rad(10 * damp), math.rad(jolt * 8), 0))
			offsetMotor(rShoulder, CFrame.Angles(math.rad(110), 0, math.rad(-28)))
			offsetMotor(lShoulder, CFrame.Angles(math.rad(110), 0, math.rad(28)))
			offsetMotor(rElbow, CFrame.Angles(math.rad(45), 0, 0))
			offsetMotor(lElbow, CFrame.Angles(math.rad(45), 0, 0))
		elseif actionName == "nod" then
			offsetMotor(neck, CFrame.Angles(math.rad(-14 + math.sin(t * 7.5) * 14), 0, 0))
		elseif actionName == "shake" then
			offsetMotor(neck, CFrame.Angles(0, math.rad(math.sin(t * 9.0) * 20), 0))
		elseif actionName == "sleep" then
			local breath = math.sin(t * 1.4)
			offsetMotor(waist, CFrame.Angles(math.rad(14 + breath * 2.5), 0, 0))
			offsetMotor(neck, CFrame.Angles(math.rad(-24 + breath * 2), 0, math.rad(8)))
			offsetMotor(rShoulder, CFrame.Angles(math.rad(12), 0, math.rad(-4)))
			offsetMotor(lShoulder, CFrame.Angles(math.rad(12), 0, math.rad(4)))
		elseif actionName == "cheer" then
			local wave = math.sin(t * 7.0)
			offsetMotor(rShoulder, CFrame.Angles(math.rad(155), 0, math.rad(-18 + wave * 12)))
			offsetMotor(lShoulder, CFrame.Angles(math.rad(155), 0, math.rad(18 - wave * 12)))
			offsetMotor(waist, CFrame.Angles(math.rad(-5 + wave * 3), 0, 0))
		end
	end)
end

-- Di chuyển mượt nhân vật sang tọa độ mới trong khoảng duration giây (hoạt động ổn định kể cả khi Anchored).
function ActorModule.MoveTo(actor: Model, destination: Vector3, duration: number)
	local hrp = getRootPart(actor)
	if not hrp then
		return
	end
	local startPos = hrp.Position
	local flatDest = Vector3.new(destination.X, startPos.Y, destination.Z)
	local dist = (flatDest - startPos).Magnitude
	if dist < 0.05 or duration <= 0 then
		ActorModule.Place(actor, flatDest)
		return
	end

	local facingCf = CFrame.lookAt(startPos, flatDest)
	local startTime = os.clock()
	task.spawn(function()
		while true do
			local alpha = math.clamp((os.clock() - startTime) / duration, 0, 1)
			local pos = startPos:Lerp(flatDest, alpha)
			-- Nhấp nhô nhẹ bước chân
			local bob = math.abs(math.sin(alpha * math.max(2, dist) * math.pi)) * 0.14
			local cf = CFrame.new(pos + Vector3.new(0, bob, 0)) * facingCf.Rotation
			actor:PivotTo(cf)
			if alpha >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

function ActorModule.Stop(actor: Model)
	local rt = runtimes[actor]
	if rt then
		stopRuntime(rt)
	end
end

function ActorModule.StopAll()
	for _, rt in pairs(runtimes) do
		stopRuntime(rt)
	end
end

return ActorModule
