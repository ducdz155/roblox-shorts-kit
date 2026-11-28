--!strict
--[[
	ShotRunner.client.luau
	Đặt tại: StarterPlayer/StarterPlayerScripts/ShotRunner (LocalScript)
	Tự động ẩn toàn bộ giao diện Roblox (CoreGui) và avatar người chơi để khung quay 9:16 sạch hoàn toàn.

	Phím tắt khi đang Play trong Roblox Studio:
	  R       : Quay trọn bộ từ Shot 1 -> hết (tự ẩn HUD, dừng sẵn 1s trước khi chạy để OBS bắt trọn khung đầu)
	  T       : Bật/tắt bảng thông tin nhỏ (số Shot + caption duyệt thử)
	  N / P   : Xem thử Shot kế tiếp / Shot trước đó
	  1 .. 9  : Nhảy thẳng tới và chạy đúng Shot 1..9
	  Space   : Dừng / Reset
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local HIDE_LOCAL_PLAYER = true
local AUTO_PLAY_ON_START = false -- Đổi thành true nếu muốn bấm Play là tự quay luôn sau 1.5s

-- 1. Ẩn toàn bộ CoreGui của Roblox (Chat, Leaderboard, Backpack, Health...)
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		if ok then
			break
		end
		task.wait(0.25)
	end
end)

-- 2. Ẩn nhân vật LocalPlayer để không lọt vào khung hình
if HIDE_LOCAL_PLAYER then
	local localPlayer = Players.LocalPlayer
	local function hideCharacter(char: Model)
		for _, desc in ipairs(char:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Transparency = 1
				desc.CanCollide = false
			elseif desc:IsA("Decal") then
				desc.Transparency = 1
			end
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.Anchored = true
			hrp.CFrame = CFrame.new(0, -500, 0)
		end
	end
	if localPlayer.Character then
		hideCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(hideCharacter)
end

-- 3. Nạp DirectorModule và ShotData
local storyKitFolder = ReplicatedStorage:WaitForChild("StoryKit", 10)
if not storyKitFolder then
	warn("[ShotRunner] Chưa có thư mục ReplicatedStorage/StoryKit.")
	return
end

local Director = require(storyKitFolder:WaitForChild("DirectorModule"))
local shotDataInst = storyKitFolder:FindFirstChild("ShotData")
if not shotDataInst or not shotDataInst:IsA("ModuleScript") then
	warn("[ShotRunner] Chưa có ModuleScript ReplicatedStorage/StoryKit/ShotData. Hãy để AI tạo ShotData trước.")
	return
end

local shots = require(shotDataInst)

-- 4. Tạo HUD xem trước nhỏ gọn (mặc định ẨN khi bấm R để quay sạch)
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hud = Instance.new("ScreenGui")
hud.Name = "StoryKitPreviewHud"
hud.IgnoreGuiInset = true
hud.ResetOnSpawn = false
hud.Enabled = false
hud.Parent = playerGui

local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0.04, 0)
banner.Size = UDim2.new(0.88, 0, 0, 56)
banner.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
banner.BackgroundTransparency = 0.25
banner.TextColor3 = Color3.new(1, 1, 1)
banner.Font = Enum.Font.GothamBold
banner.TextSize = 16
banner.TextWrapped = true
banner.Text = "StoryKit sẵn sàng | [R] Quay hết  [N/P] Đổi shot  [T] Ẩn/Hiện HUD"
banner.Parent = hud

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = banner

local currentIndex = 1

local function updateHud(shot: any, index: number, total: number)
	currentIndex = index
	local cap = shot.caption or ""
	banner.Text = string.format("Shot %d/%d (%.2fs)  %s", index, total, shot.duration or 0, cap)
end

local function startFullClean()
	hud.Enabled = false
	print("[ShotRunner] Bắt đầu quay trọn bộ sau 1.0 giây (HUD đã tắt)...")
	Director.PlayAll(shots, {
		countdownSeconds = 1.0,
		onShotStart = function(shot, idx, total)
			updateHud(shot, idx, total)
			print(string.format("[ShotRunner] -> Shot %d/%d (%.2fs)", idx, total, shot.duration))
		end,
		onComplete = function()
			print("[ShotRunner] Hoàn tất toàn bộ các shot!")
		end,
	})
end

local function playOne(index: number)
	local clamped = math.clamp(index, 1, #shots)
	currentIndex = clamped
	Director.PlayShot(shots, clamped, {
		countdownSeconds = 0.2,
		onShotStart = updateHud,
	})
end

local numberKeys: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7,
	[Enum.KeyCode.Eight] = 8,
	[Enum.KeyCode.Nine] = 9,
}

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		startFullClean()
	elseif input.KeyCode == Enum.KeyCode.T then
		hud.Enabled = not hud.Enabled
	elseif input.KeyCode == Enum.KeyCode.N then
		playOne(currentIndex + 1)
	elseif input.KeyCode == Enum.KeyCode.P then
		playOne(currentIndex - 1)
	elseif input.KeyCode == Enum.KeyCode.Space then
		Director.Stop()
		print("[ShotRunner] Đã dừng.")
	elseif numberKeys[input.KeyCode] then
		playOne(numberKeys[input.KeyCode])
	end
end)

print(string.format("[ShotRunner] Đã nạp %d shot. Bấm [R] để quay sạch, [T] để xem HUD.", #shots))

if AUTO_PLAY_ON_START then
	task.delay(0.5, startFullClean)
end
