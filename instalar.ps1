# Instala el entorno completo. Se puede repetir: se salta lo que ya está.
#   .\instalar.ps1 -Simular   enseña lo que haría, sin tocar nada
#   .\instalar.ps1            instala
#   .\instalar.ps1 -Quitar    deshace la configuración (no desinstala programas)
# Lo que tenías antes se guarda una sola vez en la carpeta .antes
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
function Save-Antes($origen, $nombre) {   # solo la primera vez: así la copia es siempre la tuya
    $copia = "$dot\.antes\$nombre"
    if ((Test-Path $copia) -or -not (Test-Path $origen)) { return }
    New-Item -ItemType Directory -Force "$dot\.antes" | Out-Null
    Copy-Item $origen $copia
}

# El perfil se lee y se escribe con la codificación que ya tuviera, para no romper las tildes
function Read-Texto($ruta) {
    [byte[]]$b = if (Test-Path $ruta) { [IO.File]::ReadAllBytes($ruta) } else { @() }
    if ($null -eq $b) { $b = New-Object byte[] 0 }
    $cod = New-Object Text.UTF8Encoding $false
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $cod = New-Object Text.UTF8Encoding $true }
    elseif ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $cod = New-Object Text.UnicodeEncoding $false, $true }
    else {
        try { [void](New-Object Text.UTF8Encoding $false, $true).GetString($b) }   # estricto: falla si no es UTF-8
        catch { $cod = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.ANSICodePage) }
    }
    $inicio = if ($b.Length) { $cod.GetPreamble().Length } else { 0 }
    [pscustomobject]@{ Texto = $cod.GetString($b, $inicio, $b.Length - $inicio); Cod = $cod }
}
function Test-Linea($ruta, $linea) { ((Read-Texto $ruta).Texto -split '\r?\n') -ccontains $linea }
function Add-Linea($ruta, $linea) {
    $t = Read-Texto $ruta
    $sep = if ($t.Texto -and -not $t.Texto.EndsWith("`n")) { "`r`n" } else { '' }
    [IO.File]::WriteAllText($ruta, $t.Texto + $sep + $linea + "`r`n", $t.Cod)
}
function Remove-Linea($ruta, $linea) {
    $t = Read-Texto $ruta
    $quedan = @($t.Texto -split '(?<=\n)' | Where-Object { $_.TrimEnd("`r", "`n") -cne $linea })
    [IO.File]::WriteAllText($ruta, -join $quedan, $t.Cod)
}

$variables = @{ KOMOREBI_CONFIG_HOME = "$dot\komorebi"; YASB_CONFIG_HOME = "$dot\yasb" }
$perfil    = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1'
$linea     = '. "$HOME\dotfiles-windows\powershell\profile.ps1"'
$terminal  = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"

if ($Quitar) {
    Invoke-Paso 'Quitar el arranque automático' { & "$dot\arranque\arranque.ps1" -Quitar }
    foreach ($v in $variables.Keys) {
        if ([Environment]::GetEnvironmentVariable($v, 'User') -ne $variables[$v]) { continue }   # no es la nuestra
        $antes = if (Test-Path "$dot\.antes\$v.txt") { [IO.File]::ReadAllText("$dot\.antes\$v.txt") }
        $texto = if ($antes) { "Devolver $v a $antes" } else { "Borrar la variable $v" }
        Invoke-Paso $texto { [Environment]::SetEnvironmentVariable($v, $antes, 'User') }
    }
    if (Test-Linea $perfil $linea) {
        Invoke-Paso "Quitar la línea de $perfil" { Backup-Archivo $perfil; Remove-Linea $perfil $linea }
    }
    if (Test-Path "$dot\.antes\terminal.json") {
        Invoke-Paso 'Devolver tu configuración de Windows Terminal' {
            Backup-Archivo $terminal
            Copy-Item "$dot\.antes\terminal.json" $terminal
        }
    } else { Write-Host "Windows Terminal se queda como está. Si hay copias tuyas, están en $(Split-Path $terminal)" }
    if (Test-Path "$dot\.antes\fondo.jpg") { Write-Host "Tu fondo de antes: $dot\.antes\fondo.jpg" }
    Write-Host 'Los programas se quedan (la lista está en el README). Cierra sesión y vuelve a entrar para que se pare todo.'
    return
}

if (-not (Get-Command winget -ErrorAction Ignore)) {
    throw 'Falta winget. Instala "Instalador de aplicación" desde Microsoft Store y repite.'
}

# 1. Programas. Komorebi y YASB se instalan para todo el equipo: Windows pedirá permiso.
$programas = @(
    'LGUG2Z.komorebi', 'AutoHotkey.AutoHotkey', 'AmN.yasb', 'Microsoft.WindowsTerminal', 'Microsoft.PowerShell'
    'JanDeDobbeleer.OhMyPosh', 'junegunn.fzf', 'eza-community.eza', 'sharkdp.bat', 'ajeetdsouza.zoxide'
    'sxyazi.yazi', 'JesseDuffield.lazygit', 'Fastfetch-cli.Fastfetch'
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
$actual = "$env:APPDATA\Microsoft\Windows\Themes\TranscodedWallpaper"
$iniciales = [ordered]@{ normal = 'minimal_landscape.jpg'; desarrollo = 'wide_tokyonight_lines.png' }
foreach ($e in $iniciales.Keys) {
    $destino = "$dot\komorebi\fondos\$e.jpg"
    if (Test-Path $destino) { Write-Host "ya está: fondo de $e" -ForegroundColor DarkGreen; continue }
    Invoke-Paso "Poner $($iniciales[$e]) en $e (guarda copia de tu fondo)" {
        Save-Antes $actual 'fondo.jpg'
        New-Item -ItemType Directory -Force (Split-Path $destino) | Out-Null
        $origen = "$dot\wallpapers\$($iniciales[$e])"
        if (-not (Test-Path $origen)) { $origen = $actual }   # sin red: el que tengas
        Copy-Item $origen $destino
    }
}

# 4. Variables de usuario
foreach ($v in $variables.Keys) {
    $antes = [Environment]::GetEnvironmentVariable($v, 'User')
    if ($antes -eq $variables[$v]) { Write-Host "ya está: $v" -ForegroundColor DarkGreen; continue }
    $nota = if ($antes) { " (tenías $antes; -Quitar lo devuelve)" }
    Invoke-Paso "Crear $v = $($variables[$v])$nota" {
        if ($antes -and -not (Test-Path "$dot\.antes\$v.txt")) {
            New-Item -ItemType Directory -Force "$dot\.antes" | Out-Null
            [IO.File]::WriteAllText("$dot\.antes\$v.txt", $antes)
        }
        [Environment]::SetEnvironmentVariable($v, $variables[$v], 'User')
        Set-Item "Env:$v" $variables[$v]
    }
}

# 5. Perfil de PowerShell 7: se añade una línea, no se pisa el tuyo
if (Test-Linea $perfil $linea) { Write-Host 'ya está: perfil de PowerShell' -ForegroundColor DarkGreen }
else {
    Invoke-Paso "Añadir una línea a $perfil (copia al lado: .bak-FECHA)" {
        New-Item -ItemType Directory -Force (Split-Path $perfil) | Out-Null
        Backup-Archivo $perfil
        Add-Linea $perfil $linea
    }
}

# 6. Windows Terminal: se sustituye, con copia del anterior
if ((Test-Path $terminal) -and (Get-FileHash $terminal).Hash -eq (Get-FileHash "$dot\windows-terminal\settings.json").Hash) {
    Write-Host 'ya está: Windows Terminal' -ForegroundColor DarkGreen
} else {
    Invoke-Paso "Sustituir $terminal (tu copia: .antes\terminal.json)" {
        New-Item -ItemType Directory -Force (Split-Path $terminal) | Out-Null
        Save-Antes $terminal 'terminal.json'
        Backup-Archivo $terminal
        Copy-Item "$dot\windows-terminal\settings.json" $terminal
    }
}

# 7. Barra: con una sola gráfica, el índice es 0
$graficas = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'NVIDIA|AMD|Radeon|Intel' })
$barra = "$dot\yasb\config.yaml"
if ($graficas.Count -lt 2 -and [IO.File]::ReadAllText($barra) -match 'gpu_index: 1') {
    Invoke-Paso 'Poner gpu_index: 0 en la barra (solo tienes una gráfica)' {
        [IO.File]::WriteAllText($barra, [IO.File]::ReadAllText($barra).Replace('gpu_index: 1', 'gpu_index: 0'))
    }
}

if (-not (Test-Path "$env:USERPROFILE\.claude\.credentials.json") -and [IO.File]::ReadAllText($barra) -match ', "claude"\]') {
    Invoke-Paso 'Quitar de la barra el uso de Claude (no tienes sesión de Claude Code)' {
        [IO.File]::WriteAllText($barra, [IO.File]::ReadAllText($barra).Replace(', "claude"]', ']'))
    }
}

# 8. Arranque automático
Invoke-Paso 'Crear los accesos directos de Inicio' { & "$dot\arranque\arranque.ps1" }

if ($Simular) { Write-Host "`nEsto es lo que haría. No he cambiado nada." -ForegroundColor Green; return }
$faltan = @(& "$dot\arranque\arranque.ps1" -Comprobar)
if ($faltan) {
    Write-Warning "Instalación incompleta. No encuentro: $($faltan -join ', '). Mira 'Si algo falla' en el README."
    exit 1
}
Write-Host "`nListo. Cierra sesión y vuelve a entrar para que arranque todo." -ForegroundColor Green
