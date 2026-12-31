; Fundido entre escritorios. Komorebi cambia por partes (ventanas, iconos, fondo) y se
; ven los cortes. Aquí se tapa con dos capas mientras trabaja:
;   - encima de todo, una foto de la pantalla, que se desvanece
;   - debajo de las ventanas, el fondo nuevo, porque Windows tarda unos 0,4 s en ponerlo

DuracionFundido := 220   ; en milisegundos. 0 = sin transición

Transicion(destino, cambiar) {
    static foto := 0, capaFoto := 0, capaFondo := 0
    ; con varios monitores, o con las animaciones de Windows desactivadas, cambio directo
    DllCall('SystemParametersInfo', 'UInt', 0x1042, 'UInt', 0, 'Int*', &animaciones := 1, 'UInt', 0)
    fondo := FondoDe(destino)
    if !DuracionFundido || !animaciones || !fondo || MonitorGetCount() > 1
        return cambiar()
    if !foto
        foto := Lienzo(), capaFoto := Capa(), capaFondo := Capa()
    SetTimer(QuitarFondo, 0)

    pantalla := DllCall('GetDC', 'Ptr', 0, 'Ptr')
    DllCall('BitBlt', 'Ptr', foto, 'Int', 0, 'Int', 0, 'Int', A_ScreenWidth, 'Int', A_ScreenHeight, 'Ptr', pantalla, 'Int', 0, 'Int', 0, 'UInt', 0xCC0020)
    DllCall('ReleaseDC', 'Ptr', 0, 'Ptr', pantalla)
    Pintar(capaFoto, foto, 255), Colocar(capaFoto, -1)       ; -1 = encima de todo
    DllCall('dwmapi\DwmFlush')
    Pintar(capaFondo, fondo, 255), Colocar(capaFondo, 1)     ; 1 = debajo de las ventanas
    try {
        cambiar()
        DllCall('dwmapi\DwmFlush')
        Fundir(capaFoto, foto, DuracionFundido)
    } finally
        DllCall('ShowWindow', 'Ptr', capaFoto, 'Int', 0)
    SetTimer(QuitarFondo, -500)

    QuitarFondo() {
        Fundir(capaFondo, fondo, 120)      ; al volver a "normal", así aparecen los iconos
        DllCall('ShowWindow', 'Ptr', capaFondo, 'Int', 0)
    }
}

Fundir(capa, imagen, ms) {
    inicio := A_TickCount
    while (t := (A_TickCount - inicio) / ms) < 1 {
        Pintar(capa, imagen, Round(255 * (1 - t) ** 2))   ; rápido al principio y suave al final
        DllCall('dwmapi\DwmFlush')                        ; espera al siguiente fotograma
    }
    Pintar(capa, imagen, 0)
}

; Ventana sin marco que no recibe clics ni foco
Capa() {
    static vivas := []   ; sin guardarla, AutoHotkey la destruiría
    vivas.Push(Gui('-Caption +ToolWindow +E0x08080020'))
    return vivas[-1].Hwnd
}

Colocar(capa, orden) => DllCall('SetWindowPos', 'Ptr', capa, 'Ptr', orden, 'Int', 0, 'Int', 0, 'Int', 0, 'Int', 0, 'UInt', 0x53)

Pintar(capa, imagen, opacidad) {
    tam := Buffer(8), NumPut('Int', A_ScreenWidth, 'Int', A_ScreenHeight, tam)
    DllCall('UpdateLayeredWindow', 'Ptr', capa, 'Ptr', 0, 'Int64*', 0, 'Ptr', tam, 'Ptr', imagen, 'Int64*', 0, 'UInt', 0, 'UInt*', opacidad << 16, 'UInt', 2)
}

Lienzo() {   ; una imagen en memoria del tamaño de la pantalla
    pantalla := DllCall('GetDC', 'Ptr', 0, 'Ptr')
    dc := DllCall('CreateCompatibleDC', 'Ptr', pantalla, 'Ptr')
    DllCall('SelectObject', 'Ptr', dc, 'Ptr', DllCall('CreateCompatibleBitmap', 'Ptr', pantalla, 'Int', A_ScreenWidth, 'Int', A_ScreenHeight, 'Ptr'))
    DllCall('ReleaseDC', 'Ptr', 0, 'Ptr', pantalla)
    return dc
}

; El fondo de un escritorio, recortado como lo hace Windows ("Rellenar").
; Se guarda en memoria y solo se vuelve a leer si cambia el archivo.
FondoDe(n) {
    static nombres := Map('0', 'normal', '1', 'desarrollo'), guardados := Map()
    archivo := A_ScriptDir '\..\komorebi\fondos\' nombres[n] '.jpg'
    if !FileExist(archivo)
        return 0
    clave := FileGetTime(archivo) FileGetSize(archivo)
    if guardados.Has(n) && guardados[n].clave = clave
        return guardados[n].dc
    if !imagen := LoadPicture(archivo, 'GDI+')
        return 0
    datos := Buffer(32, 0), DllCall('GetObject', 'Ptr', imagen, 'Int', 32, 'Ptr', datos)
    ancho := NumGet(datos, 4, 'Int'), alto := NumGet(datos, 8, 'Int')
    escala := Max(A_ScreenWidth / ancho, A_ScreenHeight / alto)
    w := A_ScreenWidth / escala, h := A_ScreenHeight / escala
    dc := guardados.Has(n) ? guardados[n].dc : Lienzo()
    origen := DllCall('CreateCompatibleDC', 'Ptr', dc, 'Ptr')
    previo := DllCall('SelectObject', 'Ptr', origen, 'Ptr', imagen, 'Ptr')
    DllCall('SetStretchBltMode', 'Ptr', dc, 'Int', 4), DllCall('SetBrushOrgEx', 'Ptr', dc, 'Int', 0, 'Int', 0, 'Ptr', 0)
    DllCall('StretchBlt', 'Ptr', dc, 'Int', 0, 'Int', 0, 'Int', A_ScreenWidth, 'Int', A_ScreenHeight
        , 'Ptr', origen, 'Int', Round((ancho - w) / 2), 'Int', Round((alto - h) / 2), 'Int', Round(w), 'Int', Round(h), 'UInt', 0xCC0020)
    DllCall('SelectObject', 'Ptr', origen, 'Ptr', previo), DllCall('DeleteDC', 'Ptr', origen), DllCall('DeleteObject', 'Ptr', imagen)
    guardados[n] := {clave: clave, dc: dc}
    return dc
}
FondoDe('0'), FondoDe('1')   ; leídos ya al arrancar: el primer cambio también va fino
