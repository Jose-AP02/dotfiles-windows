@echo off
rem Abre un script con AutoHotkey, este en tu carpeta o en Archivos de programa
for %%p in ("%LOCALAPPDATA%\Programs\AutoHotkey\v2\AutoHotkey64.exe" "%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe") do (
  if exist %%p (
    start "" %%p "%~dp0..\%~1"
    exit /b
  )
)
