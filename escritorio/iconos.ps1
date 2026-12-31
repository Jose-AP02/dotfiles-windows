# Coloca los iconos del escritorio según orden.txt (columna|icono;icono...).
# La primera vez guarda cómo estaban y -Restaurar los devuelve ahí. Solo cambia posiciones, no toca archivos.
param([switch]$Restaurar)
if ($PSVersionTable.PSEdition -eq 'Core') {   # la API COM se compila con PowerShell 5.1
    $extra = if ($Restaurar) { '-Restaurar' }
    powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $PSCommandPath $extra; return
}
Add-Type -Path "$PSScriptRoot\Desk.cs" -ReferencedAssemblies Microsoft.CSharp, System.Core
$iconos = [Desk]::Get()
$copia = "$PSScriptRoot\iconos-antes.json"
if ($Restaurar -and -not (Test-Path $copia)) { throw 'No hay copia de las posiciones: iconos.ps1 no se ha usado antes.' }
if (-not $Restaurar -and -not (Test-Path $copia)) {
    ConvertTo-Json @($iconos | Select-Object Name, Path, X, Y) | Set-Content $copia -Encoding utf8 -ErrorAction Stop
}
$destino = New-Object 'Collections.Generic.Dictionary[string,int[]]'
if ($Restaurar) {
    Get-Content $copia -Raw -Encoding utf8 | ConvertFrom-Json | ForEach-Object { $_ } |
        ForEach-Object { $destino[$_.Path] = [int[]]($_.X, $_.Y) }
} else {
    foreach ($linea in Get-Content "$PSScriptRoot\orden.txt" -Encoding utf8 | Where-Object { $_ }) {
        $col, $nombres = $linea -split '\|', 2
        $fila = 0
        foreach ($n in $nombres -split ';') {
            $i = $iconos | Where-Object {
                if ($n.EndsWith('/')) { $_.Name -eq $n.TrimEnd('/') -and (Test-Path -LiteralPath $_.Path -PathType Container) }
                elseif ($n.EndsWith('.lnk')) { $_.Name -eq $n.Substring(0, $n.Length - 4) -and $_.Path -like '*.lnk' }
                else { $_.Name -eq $n }
            }
            if (@($i).Count -ne 1) { "aviso: '$n' coincide con $(@($i).Count) iconos" }
            else { $destino[$i.Path] = [int[]]((24 + 96 * [int]$col), (40 + 119 * $fila)) }
            $fila++
        }
    }
    $iconos | Where-Object { -not $destino.ContainsKey($_.Path) } | ForEach-Object { "sin sitio: $($_.Name)" }
}
"colocados: $([Desk]::Set($destino)) de $($iconos.Count)"
Start-Sleep 1
$mal = [Desk]::Get() | Where-Object { $destino.ContainsKey($_.Path) -and ($_.X -ne $destino[$_.Path][0] -or $_.Y -ne $destino[$_.Path][1]) }
"fuera de su sitio: $(@($mal).Count)"; $mal | ForEach-Object { "  $($_.Name) en $($_.X),$($_.Y)" }