@echo off
rem converts assets\*.bmp with bmp2oac2
rem usage: tools\convert_images.bat [name ...]
setlocal
set "ROOT=%~dp0.."
cd /d "%ROOT%\assets" || exit /b 1
if "%~1"=="" (
    for %%F in (*.bmp) do call :convert "%%~nF"
) else (
    for %%N in (%*) do call :convert "%%~nN"
)
echo Done.
exit /b 0

:convert
if not exist "%~1.bmp" (
    echo assets\%~1.bmp not found
    exit /b 1
)
"%ROOT%\tools\bmp2oac2.exe" %~1
move /y "%~1.s" "%ROOT%\data\" >nul
move /y "%~1.mif" "%ROOT%\assets\converted\mif\" >nul
move /y "%~1.bin" "%ROOT%\assets\converted\bin\" >nul
echo %~1 converted
exit /b 0
