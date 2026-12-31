@echo off
rem Ejecuta temperatura.ahk con AutoHotkey, este en tu carpeta o en Archivos de programa
for %%p in ("%LOCALAPPDATA%\Programs\AutoHotkey\v2\AutoHotkey64.exe" "%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe") do (
  if exist %%p (
    %%p "%~dp0temperatura.ahk"
    exit /b
  )
)
