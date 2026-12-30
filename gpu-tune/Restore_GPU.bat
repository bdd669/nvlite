@echo off
rem 禁用延迟展开，防止路径中的感叹号被吞掉
setlocal DisableDelayedExpansion
title NVLITE GPU 配置撤销

set "NPI=%~dp0nvidiaProfileInspector.exe"
set "BAK=%~dp0backup_before_opt.nip"

if not exist "%NPI%" goto :nonpi
if not exist "%BAK%" goto :nobak
net session >nul 2>&1
if errorlevel 1 goto :noadmin

"%NPI%" -silentImport "%BAK%"
if errorlevel 1 goto :impfail
echo [OK] 已导回备份: "%BAK%"
echo [提示] 若优化前这些项为驱动默认（备份里不含它们），请在 NPI 中选中 Base Profile 点 Restore defaults 彻底清回默认。
pause & exit /b 0

:nonpi
echo [错误] 缺少 nvidiaProfileInspector.exe，请从官方 Releases 下载并放到本目录:
echo        https://github.com/Orbmu2k/nvidiaProfileInspector/releases
pause & exit /b 1

:nobak
echo [错误] 找不到备份文件: "%BAK%"，无法还原。
pause & exit /b 1

:noadmin
echo [错误] 请右键以管理员身份运行本脚本（还原驱动配置需要管理员权限）。
pause & exit /b 1

:impfail
echo [错误] 还原失败，请手动用 nvidiaProfileInspector.exe 导入: "%BAK%"
pause & exit /b 1
