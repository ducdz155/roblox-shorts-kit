<#
.SYNOPSIS
    Cài đặt nhanh skill `roblox-story-shorts` vào Antigravity Global Skills trên Windows.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install-to-antigravity.ps1
#>

$ErrorActionPreference = "Stop"

$SourceDir = Join-Path $PSScriptRoot "skills\roblox-story-shorts"
$TargetRoot = Join-Path $env:USERPROFILE ".gemini\config\skills"
$TargetDir = Join-Path $TargetRoot "roblox-story-shorts"

if (-not (Test-Path $SourceDir)) {
    Write-Error "Không tìm thấy thư mục nguồn: $SourceDir"
    exit 1
}

New-Item -ItemType Directory -Force -Path $TargetRoot | Out-Null

if (Test-Path $TargetDir) {
    Write-Host "Đang cập nhật bản cũ tại: $TargetDir" -ForegroundColor Yellow
    Remove-Item -Recurse -Force $TargetDir
}

Copy-Item -Recurse -Force $SourceDir $TargetDir

Write-Host ""
Write-Host "Đã cài thành công skill 'roblox-story-shorts' vào:" -ForegroundColor Green
Write-Host "  $TargetDir" -ForegroundColor Cyan
Write-Host ""
Write-Host "Bước tiếp theo:" -ForegroundColor White
Write-Host "  1. Khởi động lại Antigravity (hoặc mở cuộc trò chuyện mới)."
Write-Host "  2. Kiểm tra môi trường: python `"$TargetDir\scripts\audio_timing.py`" check"
Write-Host "  3. Mở Roblox Studio (bật MCP server, tắt Data access) và gọi /roblox-story-shorts!"
