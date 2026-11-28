<#
.SYNOPSIS
    Cài đặt nhanh toàn bộ skills (`roblox-story-shorts` + `roblox-shorts-autopilot`) vào Antigravity Global Skills trên Windows.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install-to-antigravity.ps1
#>

$ErrorActionPreference = "Stop"

$SkillsSource = Join-Path $PSScriptRoot "skills"
$TargetRoot = Join-Path $env:USERPROFILE ".gemini\config\skills"
$SkillNames = @("roblox-story-shorts", "roblox-shorts-autopilot")

New-Item -ItemType Directory -Force -Path $TargetRoot | Out-Null

foreach ($name in $SkillNames) {
    $src = Join-Path $SkillsSource $name
    $dst = Join-Path $TargetRoot $name
    if (-not (Test-Path $src)) {
        Write-Error "Không tìm thấy thư mục nguồn: $src"
        exit 1
    }
    if (Test-Path $dst) {
        Write-Host "Đang cập nhật bản cũ: $dst" -ForegroundColor Yellow
        Remove-Item -Recurse -Force $dst
    }
    Copy-Item -Recurse -Force $src $dst
    Write-Host "Đã cài skill '$name' -> $dst" -ForegroundColor Green
}

Write-Host ""
Write-Host "Hoàn tất cài đặt 2 skill vào Antigravity!" -ForegroundColor Cyan
Write-Host "Bước tiếp theo:" -ForegroundColor White
Write-Host "  1. Khởi động lại Antigravity (hoặc mở cuộc trò chuyện mới)."
Write-Host "  2. Kiểm tra môi trường: python `"$TargetRoot\roblox-story-shorts\scripts\audio_timing.py`" check"
Write-Host "  3. Mở Roblox Studio (bật MCP server, tắt Data access) và gọi /roblox-shorts-autopilot!"
