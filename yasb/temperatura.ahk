#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; Escribe la temperatura del procesador en grados, para la barra. Sin admin.
; Lee la zona térmica de la placa (el contador "Thermal Zone Information" de Windows).
; Si el equipo no la tiene no escribe nada, y la barra esconde la pastilla.

DllCall('LoadLibrary', 'Str', 'pdh')
DllCall('pdh\PdhOpenQueryW', 'Ptr', 0, 'Ptr', 0, 'Ptr*', &consulta := 0)
; "English": el nombre del contador vale en cualquier idioma de Windows
DllCall('pdh\PdhAddEnglishCounterW', 'Ptr', consulta, 'Str', '\Thermal Zone Information(*)\High Precision Temperature', 'Ptr', 0, 'Ptr*', &contador := 0)
DllCall('pdh\PdhCollectQueryData', 'Ptr', consulta)
tam := 0, n := 0, mayor := 0
DllCall('pdh\PdhGetFormattedCounterArrayW', 'Ptr', contador, 'UInt', 0x200, 'UInt*', &tam, 'UInt*', &n, 'Ptr', 0)   ; 0x200 = double
if !tam
    ExitApp()
datos := Buffer(tam)
if DllCall('pdh\PdhGetFormattedCounterArrayW', 'Ptr', contador, 'UInt', 0x200, 'UInt*', &tam, 'UInt*', &n, 'Ptr', datos, 'UInt')
    ExitApp()
loop n   ; cada zona ocupa 24 bytes: nombre, estado y valor. Interesa la más caliente
    mayor := Max(mayor, NumGet(datos, (A_Index - 1) * 24 + 16, 'Double') / 10 - 273.15)
if mayor > 30 && mayor < 125   ; algunas placas dan siempre 27,8: no es una medida
    FileAppend(Round(mayor), '*')
