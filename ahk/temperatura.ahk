; Deja la temperatura del procesador en un archivo cada 5 segundos, para la barra. Sin admin.
; Lee la zona térmica de la placa (el contador "Thermal Zone Information" de Windows).
; Si el equipo no la tiene no hay archivo, y la barra esconde la pastilla.
; Va aquí, y no en un programa aparte, porque Komorebi lo tomaba por una ventana.

ArchivoTemperatura := A_Temp '\dotfiles-temperatura.txt'
DllCall('LoadLibrary', 'Str', 'pdh')
DllCall('pdh\PdhOpenQueryW', 'Ptr', 0, 'Ptr', 0, 'Ptr*', &ConsultaTermica := 0)
; "English": el nombre del contador vale en cualquier idioma de Windows
DllCall('pdh\PdhAddEnglishCounterW', 'Ptr', ConsultaTermica, 'Str', '\Thermal Zone Information(*)\High Precision Temperature', 'Ptr', 0, 'Ptr*', &ContadorTermico := 0)
AnotarTemperatura()
SetTimer(AnotarTemperatura, 5000)
OnExit((*) => BorrarTemperatura())

AnotarTemperatura() {
    DllCall('pdh\PdhCollectQueryData', 'Ptr', ConsultaTermica)
    tam := 0, n := 0, mayor := 0
    DllCall('pdh\PdhGetFormattedCounterArrayW', 'Ptr', ContadorTermico, 'UInt', 0x200, 'UInt*', &tam, 'UInt*', &n, 'Ptr', 0)   ; 0x200 = double
    if tam {
        datos := Buffer(tam)
        if !DllCall('pdh\PdhGetFormattedCounterArrayW', 'Ptr', ContadorTermico, 'UInt', 0x200, 'UInt*', &tam, 'UInt*', &n, 'Ptr', datos, 'UInt')
            loop n   ; cada zona ocupa 24 bytes: nombre, estado y valor. Interesa la más caliente
                mayor := Max(mayor, NumGet(datos, (A_Index - 1) * 24 + 16, 'Double') / 10 - 273.15)
    }
    if mayor > 30 && mayor < 125 {   ; algunas placas dan siempre 27,8: no es una medida
        try {
            f := FileOpen(ArchivoTemperatura, 'w')
            f.Write(Round(mayor)), f.Close()
        }
    } else
        BorrarTemperatura()
}

BorrarTemperatura() {
    try FileDelete(ArchivoTemperatura)
}
