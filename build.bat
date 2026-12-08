@echo off
setlocal

rem Builds the test project for Win32 and Win64 and runs the tests.
rem Defaults to Delphi 13; set RSVARS to the rsvars.bat of another Delphi version.
if not defined RSVARS set "RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
if not exist "%RSVARS%" (
    echo rsvars.bat not found at "%RSVARS%". Set RSVARS to the rsvars.bat of your Delphi.
    exit /b 1
)
call "%RSVARS%"

set "TESTS=%~dp0Delphi.Source\tests"
set FAILED=0

for %%P in (Win32 Win64) do (
    msbuild "%TESTS%\Hypothesis4D.UnitTests.dproj" /t:Build /p:Config=Debug /p:Platform=%%P /v:m
    if errorlevel 1 exit /b 1

    "%TESTS%\%%P\Debug\Hypothesis4D.UnitTests.exe" --exitbehavior:Continue --consolemode:Quiet --xmlfile:"%TESTS%\%%P\Debug\dunitx-results.xml"
    if errorlevel 1 set FAILED=1
)

exit /b %FAILED%
