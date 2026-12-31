# Equivalente a los lanzamientos de bspwmrc: crea accesos directos en la carpeta de Inicio.
# -Quitar los borra. Sin admin ni registro.
param([switch]$Quitar)
$inicio = [Environment]::GetFolderPath('Startup')
$dot = Split-Path $PSScriptRoot
$lista = @(
    @{ N = 'dotfiles - Komorebi';   T = "$env:ProgramFiles\komorebi\bin\komorebic-no-console.exe"; A = 'start' }
    @{ N = 'dotfiles - AutoHotkey'; T = "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe"; A = "`"$dot\ahk\komorebi.ahk`"" }
    @{ N = 'dotfiles - YASB';       T = "$env:ProgramFiles\YASB\yasb.exe"; A = '' }
)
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