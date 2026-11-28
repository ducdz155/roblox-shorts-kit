--!strict
--[[
	ShotData.example.luau
	Mẫu đặt tại: ReplicatedStorage/StoryKit/ShotData (ModuleScript)
	AI sẽ sinh nội dung giống file này khớp đúng duration từ timing.json.
	Yêu cầu trong Workspace/StoryScene/Actors có 2 nhân vật R15/R6 tên: MainChar và RichNeighbor.
]]

return {
	{
		id = 1,
		duration = 3.4,
		lighting = "Noon",
		caption = "Ở thị trấn này, cứ ngủ thêm một tiếng là giàu thêm mười triệu.",
		camera = {
			actor = "MainChar",
			shotType = "WS",
			yawDeg = -15,
			dolly = 1.0,
		},
		actions = {
			{
				actor = "MainChar",
				position = Vector3.new(-8, 3, 0),
				faceToward = Vector3.new(-8, 3, 12),
				mood = "sad",
				talking = true,
				anim = "idle",
			},
			{
				actor = "RichNeighbor",
				position = Vector3.new(8, 3, -2),
				faceToward = Vector3.new(8, 3, 12),
				mood = "sleepy",
				talking = false,
				anim = "sleep",
			},
		},
	},
	{
		id = 2,
		duration = 3.1,
		caption = "Còn nhà tôi thì nghèo rớt mồng tơi vì ba bị mất ngủ kinh niên.",
		camera = {
			actor = "MainChar",
			shotType = "MCU",
			yawDeg = 14,
			dolly = 0.55,
		},
		actions = {
			{
				actor = "MainChar",
				mood = "sweat",
				talking = true,
				anim = "talk",
			},
		},
	},
	{
		id = 3,
		duration = 3.2,
		lighting = "Sunset",
		lightingTween = 0.6,
		caption = "Bên kia đường, ông hàng xóm ngáy khò khò trên giường vàng.",
		camera = {
			actor = "RichNeighbor",
			shotType = "Low",
			yawDeg = -22,
			dolly = 0.7,
		},
		actions = {
			{
				actor = "RichNeighbor",
				mood = "smug",
				talking = false,
				anim = "sleep",
			},
		},
	},
	{
		id = 4,
		duration = 2.9,
		lighting = "Dramatic",
		lightingTween = 0.3,
		caption = "Nhưng tối hôm đó, tôi phát hiện ra bí mật khiến cả phố chết lặng.",
		camera = {
			actor = "MainChar",
			shotType = "CU",
			yawDeg = 0,
			dolly = 0.85,
			shakeIntensity = 0.10,
			shakeDuration = 0.35,
		},
		actions = {
			{
				actor = "MainChar",
				mood = "shocked",
				talking = true,
				anim = "shock",
			},
		},
	},
}
