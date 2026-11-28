--!strict
--[[
	LightingPresets.luau
	Đặt tại: ReplicatedStorage/StoryKit/LightingPresets (ModuleScript)
	Áp dụng nhanh 5 preset ánh sáng đẹp mắt cho video Shorts 9:16 trong Roblox Studio:
	"Noon", "Morning", "Sunset", "Night", "Dramatic".
]]

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

export type PresetConfig = {
	ClockTime: number,
	GeographicLatitude: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShift_Top: Color3,
	ColorShift_Bottom: Color3,
	EnvironmentDiffuseScale: number,
	EnvironmentSpecularScale: number,
	ExposureCompensation: number,
	Atmosphere: {
		Density: number,
		Offset: number,
		Color: Color3,
		Decay: Color3,
		Glare: number,
		Haze: number,
	},
	Bloom: {
		Enabled: boolean,
		Intensity: number,
		Size: number,
		Threshold: number,
	},
	SunRays: {
		Enabled: boolean,
		Intensity: number,
		Spread: number,
	},
	ColorCorrection: {
		Brightness: number,
		Contrast: number,
		Saturation: number,
		TintColor: Color3,
	},
}

local LightingPresets = {}

local PRESETS: { [string]: PresetConfig } = {
	Noon = {
		ClockTime = 13.5,
		GeographicLatitude = 22,
		Brightness = 2.6,
		Ambient = Color3.fromRGB(70, 78, 92),
		OutdoorAmbient = Color3.fromRGB(128, 142, 165),
		ColorShift_Top = Color3.fromRGB(255, 248, 232),
		ColorShift_Bottom = Color3.fromRGB(160, 178, 200),
		EnvironmentDiffuseScale = 0.65,
		EnvironmentSpecularScale = 0.5,
		ExposureCompensation = 0.1,
		Atmosphere = {
			Density = 0.24,
			Offset = 0.25,
			Color = Color3.fromRGB(198, 224, 255),
			Decay = Color3.fromRGB(115, 145, 185),
			Glare = 0.15,
			Haze = 0.8,
		},
		Bloom = { Enabled = true, Intensity = 0.28, Size = 18, Threshold = 1.6 },
		SunRays = { Enabled = true, Intensity = 0.08, Spread = 0.6 },
		ColorCorrection = {
			Brightness = 0.02,
			Contrast = 0.08,
			Saturation = 0.12,
			TintColor = Color3.fromRGB(255, 252, 246),
		},
	},

	Morning = {
		ClockTime = 7.2,
		GeographicLatitude = 18,
		Brightness = 2.1,
		Ambient = Color3.fromRGB(85, 80, 95),
		OutdoorAmbient = Color3.fromRGB(155, 140, 145),
		ColorShift_Top = Color3.fromRGB(255, 220, 185),
		ColorShift_Bottom = Color3.fromRGB(145, 150, 185),
		EnvironmentDiffuseScale = 0.6,
		EnvironmentSpecularScale = 0.45,
		ExposureCompensation = 0.05,
		Atmosphere = {
			Density = 0.30,
			Offset = 0.18,
			Color = Color3.fromRGB(255, 215, 185),
			Decay = Color3.fromRGB(150, 130, 155),
			Glare = 0.35,
			Haze = 1.4,
		},
		Bloom = { Enabled = true, Intensity = 0.35, Size = 22, Threshold = 1.4 },
		SunRays = { Enabled = true, Intensity = 0.16, Spread = 0.75 },
		ColorCorrection = {
			Brightness = 0.01,
			Contrast = 0.06,
			Saturation = 0.10,
			TintColor = Color3.fromRGB(255, 244, 232),
		},
	},

	Sunset = {
		ClockTime = 17.6,
		GeographicLatitude = 15,
		Brightness = 2.2,
		Ambient = Color3.fromRGB(82, 58, 72),
		OutdoorAmbient = Color3.fromRGB(165, 112, 95),
		ColorShift_Top = Color3.fromRGB(255, 165, 105),
		ColorShift_Bottom = Color3.fromRGB(115, 78, 125),
		EnvironmentDiffuseScale = 0.55,
		EnvironmentSpecularScale = 0.55,
		ExposureCompensation = 0.05,
		Atmosphere = {
			Density = 0.34,
			Offset = 0.15,
			Color = Color3.fromRGB(255, 168, 115),
			Decay = Color3.fromRGB(145, 78, 95),
			Glare = 0.5,
			Haze = 1.8,
		},
		Bloom = { Enabled = true, Intensity = 0.42, Size = 24, Threshold = 1.3 },
		SunRays = { Enabled = true, Intensity = 0.22, Spread = 0.85 },
		ColorCorrection = {
			Brightness = 0.0,
			Contrast = 0.12,
			Saturation = 0.16,
			TintColor = Color3.fromRGB(255, 235, 218),
		},
	},

	Night = {
		ClockTime = 22.5,
		GeographicLatitude = 25,
		Brightness = 0.9,
		Ambient = Color3.fromRGB(36, 46, 74),
		OutdoorAmbient = Color3.fromRGB(58, 74, 118),
		ColorShift_Top = Color3.fromRGB(110, 145, 215),
		ColorShift_Bottom = Color3.fromRGB(28, 34, 58),
		EnvironmentDiffuseScale = 0.4,
		EnvironmentSpecularScale = 0.45,
		ExposureCompensation = 0.15,
		Atmosphere = {
			Density = 0.36,
			Offset = 0.1,
			Color = Color3.fromRGB(62, 85, 138),
			Decay = Color3.fromRGB(24, 30, 52),
			Glare = 0.0,
			Haze = 1.6,
		},
		Bloom = { Enabled = true, Intensity = 0.45, Size = 20, Threshold = 1.1 },
		SunRays = { Enabled = false, Intensity = 0.0, Spread = 0.5 },
		ColorCorrection = {
			Brightness = -0.02,
			Contrast = 0.12,
			Saturation = 0.06,
			TintColor = Color3.fromRGB(220, 234, 255),
		},
	},

	Dramatic = {
		ClockTime = 18.2,
		GeographicLatitude = 30,
		Brightness = 1.4,
		Ambient = Color3.fromRGB(48, 42, 56),
		OutdoorAmbient = Color3.fromRGB(84, 78, 96),
		ColorShift_Top = Color3.fromRGB(200, 175, 170),
		ColorShift_Bottom = Color3.fromRGB(40, 36, 54),
		EnvironmentDiffuseScale = 0.45,
		EnvironmentSpecularScale = 0.6,
		ExposureCompensation = -0.05,
		Atmosphere = {
			Density = 0.42,
			Offset = 0.12,
			Color = Color3.fromRGB(130, 118, 142),
			Decay = Color3.fromRGB(48, 40, 58),
			Glare = 0.1,
			Haze = 2.2,
		},
		Bloom = { Enabled = true, Intensity = 0.38, Size = 22, Threshold = 1.2 },
		SunRays = { Enabled = true, Intensity = 0.12, Spread = 0.7 },
		ColorCorrection = {
			Brightness = -0.04,
			Contrast = 0.22,
			Saturation = -0.10,
			TintColor = Color3.fromRGB(240, 235, 245),
		},
	},
}

local function getOrCreateEffect<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing:IsA(className) then
		return (existing :: any) :: T
	end
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return (inst :: any) :: T
end

function LightingPresets.List(): { string }
	local names = {}
	for k in pairs(PRESETS) do
		table.insert(names, k)
	end
	table.sort(names)
	return names
end

function LightingPresets.Apply(presetName: string, tweenSeconds: number?): boolean
	local cfg = PRESETS[presetName]
	if not cfg then
		warn("[LightingPresets] Không tìm thấy preset:", presetName, "- Dùng mặc định 'Noon'.")
		cfg = PRESETS.Noon
	end

	Lighting.GlobalShadows = true

	local atmosphere = getOrCreateEffect("Atmosphere", "StoryKit_Atmosphere") :: Atmosphere
	local bloom = getOrCreateEffect("BloomEffect", "StoryKit_Bloom") :: BloomEffect
	local sunRays = getOrCreateEffect("SunRaysEffect", "StoryKit_SunRays") :: SunRaysEffect
	local cc = getOrCreateEffect("ColorCorrectionEffect", "StoryKit_ColorCorrection") :: ColorCorrectionEffect

	bloom.Enabled = cfg.Bloom.Enabled
	sunRays.Enabled = cfg.SunRays.Enabled

	local dur = tweenSeconds or 0
	if dur > 0 then
		local info = TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(Lighting, info, {
			ClockTime = cfg.ClockTime,
			GeographicLatitude = cfg.GeographicLatitude,
			Brightness = cfg.Brightness,
			Ambient = cfg.Ambient,
			OutdoorAmbient = cfg.OutdoorAmbient,
			ColorShift_Top = cfg.ColorShift_Top,
			ColorShift_Bottom = cfg.ColorShift_Bottom,
			EnvironmentDiffuseScale = cfg.EnvironmentDiffuseScale,
			EnvironmentSpecularScale = cfg.EnvironmentSpecularScale,
			ExposureCompensation = cfg.ExposureCompensation,
		}):Play()

		TweenService:Create(atmosphere, info, {
			Density = cfg.Atmosphere.Density,
			Offset = cfg.Atmosphere.Offset,
			Color = cfg.Atmosphere.Color,
			Decay = cfg.Atmosphere.Decay,
			Glare = cfg.Atmosphere.Glare,
			Haze = cfg.Atmosphere.Haze,
		}):Play()

		TweenService:Create(bloom, info, {
			Intensity = cfg.Bloom.Intensity,
			Size = cfg.Bloom.Size,
			Threshold = cfg.Bloom.Threshold,
		}):Play()

		TweenService:Create(sunRays, info, {
			Intensity = cfg.SunRays.Intensity,
			Spread = cfg.SunRays.Spread,
		}):Play()

		TweenService:Create(cc, info, {
			Brightness = cfg.ColorCorrection.Brightness,
			Contrast = cfg.ColorCorrection.Contrast,
			Saturation = cfg.ColorCorrection.Saturation,
			TintColor = cfg.ColorCorrection.TintColor,
		}):Play()
	else
		Lighting.ClockTime = cfg.ClockTime
		Lighting.GeographicLatitude = cfg.GeographicLatitude
		Lighting.Brightness = cfg.Brightness
		Lighting.Ambient = cfg.Ambient
		Lighting.OutdoorAmbient = cfg.OutdoorAmbient
		Lighting.ColorShift_Top = cfg.ColorShift_Top
		Lighting.ColorShift_Bottom = cfg.ColorShift_Bottom
		Lighting.EnvironmentDiffuseScale = cfg.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale = cfg.EnvironmentSpecularScale
		Lighting.ExposureCompensation = cfg.ExposureCompensation

		atmosphere.Density = cfg.Atmosphere.Density
		atmosphere.Offset = cfg.Atmosphere.Offset
		atmosphere.Color = cfg.Atmosphere.Color
		atmosphere.Decay = cfg.Atmosphere.Decay
		atmosphere.Glare = cfg.Atmosphere.Glare
		atmosphere.Haze = cfg.Atmosphere.Haze

		bloom.Intensity = cfg.Bloom.Intensity
		bloom.Size = cfg.Bloom.Size
		bloom.Threshold = cfg.Bloom.Threshold

		sunRays.Intensity = cfg.SunRays.Intensity
		sunRays.Spread = cfg.SunRays.Spread

		cc.Brightness = cfg.ColorCorrection.Brightness
		cc.Contrast = cfg.ColorCorrection.Contrast
		cc.Saturation = cfg.ColorCorrection.Saturation
		cc.TintColor = cfg.ColorCorrection.TintColor
	end

	return true
end

return LightingPresets
