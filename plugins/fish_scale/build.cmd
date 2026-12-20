@echo off
rem Builds Patasnijak_FishScale.asi with Visual Studio (x64, Release).
rem Needs Visual Studio with "Desktop development with C++" (includes CMake).
rem The result lands in the "out" folder next to this file.

setlocal
cd /d "%~dp0"

where cmake >nul 2>nul
if errorlevel 1 (
    rem Not on PATH: look for the CMake that ships with Visual Studio.
    for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -find Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe`) do set "CMAKE=%%i"
) else (
    set "CMAKE=cmake"
)
if not defined CMAKE (
    echo CMake not found. Install "Desktop development with C++" in the Visual Studio Installer.
    pause
    exit /b 1
)

"%CMAKE%" -S . -B build -A x64 || goto :fail
"%CMAKE%" --build build --config Release || goto :fail

echo.
echo Done: %~dp0out\Patasnijak_FishScale.asi
echo Copy it into the "plugins" folder next to your runner's .exe.
pause
exit /b 0

:fail
echo.
echo Build failed - see the messages above.
pause
exit /b 1
