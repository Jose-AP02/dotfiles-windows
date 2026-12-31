# Baja los fondos de coleccion.txt que falten. Se puede repetir.
#   .\descargar.ps1                     a esta carpeta
#   .\descargar.ps1 -Carpeta D:\Fondos  a otra
param([string]$Carpeta = $PSScriptRoot)
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $Carpeta | Out-Null
$Carpeta = (Resolve-Path $Carpeta).ProviderPath

$faltan = Get-Content "$PSScriptRoot\coleccion.txt" -Encoding UTF8 | Where-Object { $_ -match '^[^#].*\|' } | ForEach-Object {
    $nombre, $url = $_ -split '\|', 2 | ForEach-Object { $_.Trim() }
    if (-not (Test-Path "$Carpeta\$nombre")) { [pscustomobject]@{ Nombre = $nombre; Url = $url; Web = $null; Tarea = $null } }
}
# Todas a la vez, primero como .parte: si algo se corta no queda una imagen a medias
foreach ($f in $faltan) {
    $f.Web = New-Object Net.WebClient
    $f.Web.Headers.Add('User-Agent', 'curl')
    $f.Tarea = $f.Web.DownloadFileTaskAsync($f.Url, "$Carpeta\$($f.Nombre).parte")
}
$limite = (Get-Date).AddMinutes(5); $bien = 0
foreach ($f in $faltan) {
    $parte = "$Carpeta\$($f.Nombre).parte"
    try {
        $espera = [int][Math]::Max(0, ($limite - (Get-Date)).TotalMilliseconds)
        if (-not $f.Tarea.Wait($espera)) { $f.Web.CancelAsync(); throw 'tarda demasiado' }
        $imagen = [Drawing.Image]::FromFile($parte); $imagen.Dispose()   # falla si no es una imagen
        Move-Item $parte "$Carpeta\$($f.Nombre)"; $bien++
    } catch {
        Write-Warning "$($f.Nombre): $($_.Exception.GetBaseException().Message)"
        Remove-Item $parte -ErrorAction SilentlyContinue
    }
}
"$bien fondos nuevos en $Carpeta"
