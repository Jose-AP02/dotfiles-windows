# Datos del disco C: para la barra, en JSON
$d = [IO.DriveInfo]::new('C')
$gb = [math]::Round($d.AvailableFreeSpace / 1GB)
$pc = [math]::Round(100 * (1 - $d.AvailableFreeSpace / $d.TotalSize))
"{`"libre`": $gb, `"usado`": $pc}"