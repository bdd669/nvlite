@echo off
rem 禁用延迟展开，防止路径中的感叹号被吞掉
setlocal DisableDelayedExpansion
set "TOOLV=1.0"
title NVLITE v%TOOLV%

set "P=%~1"
if not defined P goto :nopkg
for %%A in ("%P%") do set "P=%%~fA"
if /i not "%P:~-4%"==".exe" goto :badext
if not exist "%P%" goto :badfile
if exist "%P%\" goto :badext

rem 支持手动指定，按安装目录、脚本目录、PATH 顺序查找避免下载目录同名文件劫持
set "ZMANUAL="
set "ZCAND=NanaZipC.exe 7z.exe 7za.exe 7zz.exe 7zr.exe bz.exe WinRAR.exe"
set "Z=%ZMANUAL%"
if defined Z if not exist "%Z%" goto :badz
if defined Z if exist "%Z%\" goto :badz
if not defined Z for %%X in (
    "C:\Program Files\NanaZip\NanaZipC.exe"
    "%LOCALAPPDATA%\Microsoft\WindowsApps\NanaZipC.exe"
    "C:\Program Files\7-Zip\7z.exe"
    "C:\Program Files (x86)\7-Zip\7z.exe"
    "%LOCALAPPDATA%\Programs\7-Zip\7z.exe"
    "C:\Program Files\Bandizip\bz.exe"
    "%LOCALAPPDATA%\Programs\Bandizip\bz.exe"
    "C:\Program Files\WinRAR\WinRAR.exe"
    "C:\Program Files (x86)\WinRAR\WinRAR.exe"
) do if not defined Z if exist %%X set "Z=%%~X"
if not defined Z for %%N in (%ZCAND%) do if not defined Z if exist "%~dp0%%N" set "Z=%~dp0%%N"
if not defined Z for %%N in (%ZCAND%) do if not defined Z for /f "delims=" %%A in ('where %%N 2^>nul') do if not defined Z set "Z=%%A"
if not defined Z goto :nozip

set "ZM=7z"
for %%A in ("%Z%") do set "ZN=%%~nxA"
if /i "%ZN%"=="bz.exe" set "ZM=bz"
if /i "%ZN%"=="WinRAR.exe" set "ZM=rar"

rem 环境变量替代原脚本 PowerShell 调用，避免原 tokens=2 取到空值
set "TH=%NUMBER_OF_PROCESSORS%"
if not defined TH set "TH=4"
if %TH% LSS 1 set "TH=4"
if %TH% GTR 8 set "TH=8"

for %%A in ("%P%") do set "FN=%%~nA"
for %%A in ("%P%") do set "OUTP=%%~dpA"
set "VER=%FN%"
for /f "delims=-" %%A in ("%FN%") do set "VER=%%A"
set "SUF=-Desktop-Win11"
echo "%FN%" | find /i "Notebook" >nul && set "SUF=-Laptops-Win11"
set "OUT=%OUTP%%VER%%SUF%"

rem 不设 DROP/DROPDIR，删 Display.Driver 内部文件会导致安装失败
set "REQ=Display.Driver NVI2 setup.exe setup.cfg ListDevices.txt"
set "EXTRA=PhysX HDAudio EULA.txt"

rem 仅删除含 nvlite_log.txt 标记的同名目录，避免误删用户文件
if not exist "%OUT%" goto :mkout
if not exist "%OUT%\nvlite_log.txt" goto :notmine
rd /q /s "%OUT%" >nul 2>&1
if exist "%OUT%" goto :badrm

:mkout
mkdir "%OUT%" >nul 2>&1
if not exist "%OUT%" goto :badmk
set "LOG=%OUT%\nvlite_log.txt"
>"%LOG%" echo [NVLITE v%TOOLV%] %date% %time%
>>"%LOG%" echo [ZIP] "%Z%" (%ZM%)
echo [+] [%VER%] 正在处理...

rem 分别取 errorlevel，避免 goto 干扰返回值
if "%ZM%"=="bz" goto :x_bz
if "%ZM%"=="rar" goto :x_rar
rem 7z 系（7-Zip 未真机验证），直接调用以捕获退出码和日志
"%Z%" x "%P%" -o"%OUT%" %REQ% %EXTRA% -aoa -mmt=%TH% >>"%LOG%" 2>&1
set "RC=%errorlevel%"
goto :x_done

:x_bz
rem Bandizip 未真机验证，参数顺序与 7z 不同
"%Z%" x -y -o:"%OUT%" "%P%" %REQ% %EXTRA% >>"%LOG%" 2>&1
set "RC=%errorlevel%"
goto :x_done

:x_rar
rem WinRAR 未真机验证，目标目录放末尾且双反斜杠避免转义闭合引号
"%Z%" x -y -ibck "%P%" %REQ% %EXTRA% "%OUT%\\" >>"%LOG%" 2>&1
set "RC=%errorlevel%"

:x_done
>>"%LOG%" echo [RC] %RC%
if "%ZM%"=="7z" if "%RC%"=="1" echo [警告] 解压器返回警告码 1，详见日志: "%LOG%"
if "%ZM%"=="7z" if not "%RC%"=="0" if not "%RC%"=="1" goto :x_fail
if not "%ZM%"=="7z" if not "%RC%"=="0" goto :x_fail

rem for 的 DO 子句只解析一次，必须逐行追加校验
set "MISS="
if not exist "%OUT%\setup.exe" set "MISS=%MISS% setup.exe"
if not exist "%OUT%\setup.cfg" set "MISS=%MISS% setup.cfg"
if not exist "%OUT%\ListDevices.txt" set "MISS=%MISS% ListDevices.txt"
if not exist "%OUT%\Display.Driver\" set "MISS=%MISS% Display.Driver\"
if not exist "%OUT%\NVI2\" set "MISS=%MISS% NVI2\"
if defined MISS goto :x_miss

rem 这些键指向未提取的 NvApp 协议页，findstr 异常时不覆盖原文件
set "CFG=%OUT%\setup.cfg"
findstr /v "EulaHtmlFile FunctionalConsentFile PrivacyPolicyFile" "%CFG%" > "%CFG%.tmp" 2>>"%LOG%"
if errorlevel 1 goto :cfgfail
move /y "%CFG%.tmp" "%CFG%" >nul 2>&1
if exist "%CFG%.tmp" echo [警告] setup.cfg 覆盖失败，详见日志: "%LOG%"
goto :rensetup

:cfgfail
del /q "%CFG%.tmp" >nul 2>&1
echo [警告] setup.cfg 过滤失败，已保留原文件，日志: "%LOG%"

:rensetup
if exist "%OUT%\setup.exe" ren "%OUT%\setup.exe" "Setup.exe" >nul 2>&1
if exist "%OUT%\setup.cfg" ren "%OUT%\setup.cfg" "Setup.cfg" >nul 2>&1

echo.
echo ======================================================
echo   处理完成        NVLITE v%TOOLV%
echo   保存路径: "%OUT%"
echo   日志路径: "%LOG%"
echo ======================================================
echo.
echo 按任意键退出...
pause >nul
exit /b 0

:nopkg
echo [错误] 请将 NVIDIA 驱动包 .exe 拖到本脚本上。
pause & exit /b 1

:badext
echo [错误] 只接受 .exe 驱动包: "%P%"
pause & exit /b 1

:badfile
echo [错误] 找不到驱动包文件: "%P%"
pause & exit /b 1

:badz
echo [错误] ZMANUAL 指定的解压器无效: "%Z%"
pause & exit /b 1

:nozip
echo [错误] 未找到解压器（NanaZipC / 7z / bz / WinRAR），可在顶部 ZMANUAL 指定路径。
pause & exit /b 1

:notmine
echo [错误] 同名目录已存在且非本工具生成: "%OUT%"
pause & exit /b 1

:badrm
echo [错误] 旧目录删除失败，可能被占用: "%OUT%"
pause & exit /b 1

:badmk
echo [错误] 创建输出目录失败: "%OUT%"
pause & exit /b 1

:x_fail
echo [错误] 解压失败，退出码 %RC%，日志: "%LOG%"
pause & exit /b 1

:x_miss
echo [错误] 解压不完整，缺少:%MISS%，日志: "%LOG%"
pause & exit /b 1
