# Lo llama YASB al elegir un fondo: lo guarda para el escritorio en el que estás.
# Komorebi pone siempre fondos\<escritorio>.jpg, así que basta con cambiar ese archivo.
param([Parameter(Mandatory)][string]$Imagen)
$ErrorActionPreference = 'Stop'
$n = "$(& "$env:ProgramFiles\komorebi\bin\komorebic.exe" query focused-workspace-index)".Trim()
$nombre = @{ '0' = 'normal'; '1' = 'desarrollo' }[$n]
if (-not $nombre) { throw "Escritorio desconocido: '$n'" }
$destino = "$PSScriptRoot\fondos\$nombre.jpg"       # Windows mira el contenido: sirve también para PNG
New-Item -ItemType Directory -Force "$PSScriptRoot\fondos" | Out-Null
Copy-Item -LiteralPath $Imagen "$destino.tmp" -Force
Move-Item "$destino.tmp" $destino -Force
