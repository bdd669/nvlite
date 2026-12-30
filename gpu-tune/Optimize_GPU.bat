@echo off
rem 禁用延迟展开，防止路径中的感叹号被吞掉
setlocal DisableDelayedExpansion
title NVLITE GPU 全局优化

set "NPI=%~dp0nvidiaProfileInspector.exe"
set "NIP=%~dp0NVLITE_Global_Perf.nip"
set "BAK=%~dp0backup_before_opt.nip"

if not exist "%NPI%" goto :nonpi
if not exist "%NIP%" goto :nonip
net session >nul 2>&1
if errorlevel 1 goto :noadmin

rem 已有备份时保留原备份，避免二次运行覆盖掉优化前的状态
if exist "%BAK%" goto :apply
for %%A in ("%NPI%") do set "NPIDIR=%%~dpA"
pushd "%NPIDIR%" >nul 2>&1
if errorlevel 1 goto :bakfail
dir /b /a-d *.nip >_nvlite_bak_1.tmp 2>nul
"%NPI%" -exportCustomized
if errorlevel 1 goto :bakfail_pop
dir /b /a-d *.nip >_nvlite_bak_2.tmp 2>nul

set "BZ=0"
for %%A in (_nvlite_bak_1.tmp) do set "BZ=%%~zA"
set "NEWBAK="
if "%BZ%"=="0" for /f "delims=" %%F in ('type _nvlite_bak_2.tmp 2^>nul') do set "NEWBAK=%%F"
if not "%BZ%"=="0" for /f "delims=" %%F in ('findstr /v /x /g:_nvlite_bak_1.tmp _nvlite_bak_2.tmp 2^>nul') do set "NEWBAK=%%F"
del /q _nvlite_bak_1.tmp _nvlite_bak_2.tmp >nul 2>&1
if not defined NEWBAK goto :baknone
copy /y "%NPIDIR%%NEWBAK%" "%BAK%" >nul 2>&1
popd >nul 2>&1
if not exist "%BAK%" goto :bakfail
goto :apply

:apply
rem 没有备份就不允许改驱动配置
if not exist "%BAK%" goto :bakfail
"%NPI%" -silentImport "%NIP%"
if errorlevel 1 goto :impfail
echo [OK] 已导入全局优化配置（未真机实测），备份位于: "%BAK%"
echo      如需撤销，双击同目录 Restore_GPU.bat。
pause & exit /b 0

:nonpi
echo [错误] 缺少 nvidiaProfileInspector.exe，请从官方 Releases 下载并放到本目录:
echo        https://github.com/Orbmu2k/nvidiaProfileInspector/releases
pause & exit /b 1

:nonip
echo [错误] 找不到配置文件: "%NIP%"
pause & exit /b 1

:noadmin
echo [错误] 请右键以管理员身份运行本脚本（写入驱动配置需要管理员权限）。
pause & exit /b 1

:bakfail_pop
del /q _nvlite_bak_1.tmp _nvlite_bak_2.tmp >nul 2>&1
popd >nul 2>&1
:bakfail
echo [错误] 导出备份失败，未做任何修改。
pause & exit /b 1

:baknone
popd >nul 2>&1
echo [错误] 未检测到新生成的备份 .nip 文件，已停止且未做任何修改。
pause & exit /b 1

:impfail
echo [错误] 导入配置失败，备份仍保留在: "%BAK%"
pause & exit /b 1
