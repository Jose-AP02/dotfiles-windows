# Equivalente a los lanzamientos de bspwmrc: crea accesos directos en la carpeta de Inicio.
# -Quitar los borra. -Comprobar solo dice qué programas faltan. Sin admin ni registro.
param([switch]$Quitar, [switch]$Comprobar)
$inicio = [Environment]::GetFolderPath('Startup')
$dot = Split-Path $PSScriptRoot
$rutasAhk = "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe", "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe"
$ahk = $rutasAhk | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $ahk) { $ahk = $rutasAhk[0] }
$lista = @(
    @{ N = 'dotfiles - Komorebi';   T = "$env:ProgramFiles\komorebi\bin\komorebic-no-console.exe"; A = 'start' }
    @{ N = 'dotfiles - AutoHotkey'; T = $ahk; A = "`"$dot\ahk\komorebi.ahk`"" }
    @{ N = 'dotfiles - YASB';       T = "$env:ProgramFiles\YASB\yasb.exe"; A = '' }
)
if ($Comprobar) { $lista | Where-Object { -not (Test-Path $_.T) } | ForEach-Object { $_.N -replace '^dotfiles - ' }; return }
$sh = New-Object -ComObject WScript.Shell
foreach ($x in $lista) {
    $ruta = Join-Path $inicio "$($x.N).lnk"
    if ($Quitar) {
        if (Test-Path $ruta) { Remove-Item $ruta; "quitado: $($x.N)" }
        continue
    }
    if (-not (Test-Path $x.T)) { "FALTA: $($x.T)"; continue }
    # Si otro acceso directo ya lanza lo mismo, no se duplica
    $igual = Get-ChildItem $inicio -Filter *.lnk | Where-Object {
        $e = $sh.CreateShortcut($_.FullName); $e.TargetPath -eq $x.T -and $e.Arguments -eq $x.A } | Select-Object -First 1
    if ($igual) { "ya estaba: $($igual.Name)"; continue }
    $l = $sh.CreateShortcut($ruta)
    $l.TargetPath = $x.T; $l.Arguments = $x.A; $l.WorkingDirectory = $dot; $l.WindowStyle = 7
    $l.Save()
    $c = $sh.CreateShortcut($ruta)
    "creado: $($x.N) -> $($c.TargetPath) $($c.Arguments)"
}
if ($Quitar) {   # los que no puse yo no se tocan, pero se avisa
    Get-ChildItem $inicio -Filter *.lnk | Where-Object { $sh.CreateShortcut($_.FullName).TargetPath -in $lista.T } |
        ForEach-Object { "se queda, porque no lo creó este script: $($_.FullName)" }
}
