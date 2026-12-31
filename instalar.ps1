# Instala el entorno completo. Se puede repetir: se salta lo que ya está.
#   .\instalar.ps1 -Simular   enseña lo que haría, sin tocar nada
#   .\instalar.ps1            instala
#   .\instalar.ps1 -Quitar    deshace la configuración (no desinstala programas)
param([switch]$Simular, [switch]$Quitar)

$ErrorActionPreference = 'Stop'
$dot = $PSScriptRoot
$esperada = Join-Path $env:USERPROFILE 'dotfiles-windows'
if ($dot -ne $esperada) { throw "Clona el repo en $esperada (las configs usan esa ruta)." }

function Invoke-Paso($texto, [scriptblock]$accion) {
    if ($Simular) { Write-Host "[simular] $texto" -ForegroundColor DarkGray; return }
    Write-Host "-> $texto" -ForegroundColor Cyan
    & $accion
}
function Update-Ruta {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}
function Backup-Archivo($ruta) {
    if (Test-Path $ruta) { Copy-Item $ruta "$ruta.bak-$(Get-Date -Format yyyyMMdd-HHmmss)" }
}

$variables = @{ KOMOREBI_CONFIG_HOME = "$dot\komorebi"; YASB_CONFIG_HOME = "$dot\yasb" }
$perfil    = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1'
$linea     = '. "$HOME\dotfiles-windows\powershell\profile.ps1"'
$terminal  = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"

if ($Quitar) {
    Invoke-Paso 'Quitar el arranque automático' { & "$dot\arranque\arranque.ps1" -Quitar }
    foreach ($v in $variables.Keys) {
        Invoke-Paso "Borrar la variable $v" { [Environment]::SetEnvironmentVariable($v, $null, 'User') }
    }
    if ((Test-Path $perfil) -and (Get-Content $perfil -Raw).Contains($linea)) {
        Invoke-Paso 'Quitar la línea del perfil de PowerShell' {
            Backup-Archivo $perfil
            Get-Content $perfil | Where-Object { $_ -ne $linea } | Set-Content "$perfil.tmp" -Encoding utf8
            Move-Item "$perfil.tmp" $perfil -Force
        }
    }
    Write-Host 'Windows Terminal: recupera el settings.json.bak-... que quieras. Programas: winget uninstall <id>.'
    return
}

# 1. Programas. Komorebi y YASB se instalan para todo el equipo: Windows pedirá permiso.
$programas = @(
    'LGUG2Z.komorebi', 'AutoHotkey.AutoHotkey', 'AmN.yasb', 'Microsoft.WindowsTerminal', 'Microsoft.PowerShell'
    'JanDeDobbeleer.OhMyPosh', 'junegunn.fzf', 'eza-community.eza', 'sharkdp.bat', 'ajeetdsouza.zoxide'
    'sxyazi.yazi', 'JesseDuffield.lazygit', 'dandavison.delta', 'Fastfetch-cli.Fastfetch'
)
foreach ($id in $programas) {
    winget list --id $id -e --accept-source-agreements --disable-interactivity | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Host "ya está: $id" -ForegroundColor DarkGreen; continue }
    Invoke-Paso "Instalar $id" {
        winget install --id $id -e --source winget --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { Write-Warning "$id no se instaló (código $LASTEXITCODE)" }
    }
}
Update-Ruta

# 2. Fuente con iconos y módulo de fzf
$fuentes = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' -ErrorAction SilentlyContinue
if ($fuentes | ForEach-Object { $_.PSObject.Properties.Name } | Where-Object { $_ -match 'JetBrains.*(NF|Nerd)' }) {
    Write-Host 'ya está: JetBrainsMono Nerd Font' -ForegroundColor DarkGreen
} else { Invoke-Paso 'Instalar JetBrainsMono Nerd Font' { oh-my-posh font install JetBrainsMono } }

$modulo = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Modules\PSFzf'
if (Test-Path $modulo) { Write-Host 'ya está: PSFzf' -ForegroundColor DarkGreen }
else { Invoke-Paso 'Instalar el módulo PSFzf' { pwsh -NoProfile -Command 'Install-PSResource PSFzf -Repository PSGallery -Scope CurrentUser -TrustRepository' } }

# 3. Fondos: no van en el repo, se descargan. El que ve cada escritorio está en komorebi\fondos.
Invoke-Paso 'Descargar los fondos de wallpapers\coleccion.txt que falten' { & "$dot\wallpapers\descargar.ps1" }
$iniciales = [ordered]@{ normal = 'minimal_landscape.jpg'; desarrollo = 'wide_tokyonight_lines.png' }
foreach ($e in $iniciales.Keys) {
    $destino = "$dot\komorebi\fondos\$e.jpg"
    if (Test-Path $destino) { Write-Host "ya está: fondo de $e" -ForegroundColor DarkGreen; continue }
    Invoke-Paso "Poner $($iniciales[$e]) en $e" {
        New-Item -ItemType Directory -Force (Split-Path $destino) | Out-Null
        $origen = "$dot\wallpapers\$($iniciales[$e])"
        if (-not (Test-Path $origen)) { $origen = "$env:APPDATA\Microsoft\Windows\Themes\TranscodedWallpaper" }   # sin red: el que tengas
        Copy-Item $origen $destino
    }
}

# 4. Variables de usuario
foreach ($v in $variables.GetEnumerator()) {
    if ([Environment]::GetEnvironmentVariable($v.Key, 'User') -eq $v.Value) { Write-Host "ya está: $($v.Key)" -ForegroundColor DarkGreen; continue }
    Invoke-Paso "Crear $($v.Key) = $($v.Value)" {
        [Environment]::SetEnvironmentVariable($v.Key, $v.Value, 'User')
        Set-Item "Env:$($v.Key)" $v.Value
    }
}

# 5. Perfil de PowerShell 7: se añade una línea, no se pisa el tuyo
if ((Test-Path $perfil) -and (Get-Content $perfil -Raw).Contains($linea)) { Write-Host 'ya está: perfil de PowerShell' -ForegroundColor DarkGreen }
else {
    Invoke-Paso "Añadir una línea a $perfil" {
        New-Item -ItemType Directory -Force (Split-Path $perfil) | Out-Null
        Backup-Archivo $perfil
        Add-Content $perfil $linea -Encoding utf8
    }
}

# 6. Windows Terminal: se sustituye, con copia del anterior
if ((Test-Path $terminal) -and (Get-FileHash $terminal).Hash -eq (Get-FileHash "$dot\windows-terminal\settings.json").Hash) {
    Write-Host 'ya está: Windows Terminal' -ForegroundColor DarkGreen
} else {
    Invoke-Paso 'Copiar la configuración de Windows Terminal (guarda copia de la tuya)' {
        New-Item -ItemType Directory -Force (Split-Path $terminal) | Out-Null
        Backup-Archivo $terminal
        Copy-Item "$dot\windows-terminal\settings.json" $terminal
    }
}

# 7. Arranque automático
Invoke-Paso 'Crear los accesos directos de Inicio' { & "$dot\arranque\arranque.ps1" }
Write-Host "`nListo. Cierra sesión y vuelve a entrar para que arranque todo." -ForegroundColor Green
