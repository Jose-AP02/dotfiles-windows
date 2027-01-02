; Fundido entre escritorios. Komorebi cambia por partes (ventanas, iconos, fondo) y se
; ven los cortes. Aquí se tapa con dos capas mientras trabaja:
;   - encima de todo, una foto de la pantalla, que se desvanece
;   - debajo de las ventanas, el fondo nuevo, porque Windows tarda unos 0,4 s en ponerlo

DuracionFundido := 220   ; en milisegundos. 0 = sin transición
AltoCapas := A_ScreenHeight
Cambio := 0              ; número del último cambio: lo que quede de uno anterior se descarta

Transicion(destino, cambiar) {
    global Cambio, AltoCapas
    static foto := 0, capaFoto := 0, capaFondo := 0
    ; con varios monitores, o con las animaciones de Windows desactivadas, cambio directo
    DllCall('SystemParametersInfo', 'UInt', 0x1042, 'UInt', 0, 'Int*', &animaciones := 1, 'UInt', 0)
    fondo := FondoDe(destino)
    if !DuracionFundido || !animaciones || !fondo || MonitorGetCount() > 1
        return cambiar()
    if !foto
        foto := Lienzo(), capaFoto := Capa(), capaFondo := Capa()
    Cambio += 1
    AltoCapas := AltoSinBarra()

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
    SetTimer(QuitarFondo.Bind(Cambio, capaFondo, fondo, foto, A_TickCount, 0), -200)
}

; Quita la capa de abajo cuando Windows ya ha puesto el fondo de verdad.
; Pide verlo dos veces seguidas: si has cambiado varias veces, pueden llegar fondos atrasados.
QuitarFondo(cambio_, capa, fondo, lienzo, desde, vistas) {
    if cambio_ != Cambio
        return
    vistas := FondoPuesto(fondo, lienzo) ? vistas + 1 : 0
    if vistas < 2 && A_TickCount - desde < 3000
        return SetTimer(QuitarFondo.Bind(cambio_, capa, fondo, lienzo, desde, vistas), -80)
    if Fundir(capa, fondo, 120, () => cambio_ = Cambio)      ; al volver a "normal", así aparecen los iconos
        DllCall('ShowWindow', 'Ptr', capa, 'Int', 0)
}

; Compara 40 puntos del escritorio real, aunque esté tapado, con el fondo esperado.
; Con que coincida más de la mitad basta: los iconos tapan algunos.
FondoPuesto(fondo, lienzo) {
    DllCall('PrintWindow', 'Ptr', WinExist('ahk_class Progman'), 'Ptr', lienzo, 'UInt', 2)
    iguales := 0
    loop 40 {
        x := Round((Mod(A_Index - 1, 8) + 0.5) * A_ScreenWidth / 8), y := Round(((A_Index - 1) // 8 + 0.5) * A_ScreenHeight / 5)
        a := DllCall('GetPixel', 'Ptr', lienzo, 'Int', x, 'Int', y, 'UInt'), b := DllCall('GetPixel', 'Ptr', fondo, 'Int', x, 'Int', y, 'UInt')
        iguales += Abs((a & 255) - (b & 255)) + Abs((a >> 8 & 255) - (b >> 8 & 255)) + Abs((a >> 16 & 255) - (b >> 16 & 255)) < 40
    }
    return iguales > 20
}

Fundir(capa, imagen, ms, sigue := () => true) {
    inicio := Reloj()
    while (t := (Reloj() - inicio) / ms) < 1 {
        if !sigue()                                       ; ha empezado otro cambio
            return false
        Pintar(capa, imagen, Round(255 * (1 - t) ** 2))   ; rápido al principio y suave al final
        DllCall('dwmapi\DwmFlush')                        ; espera al siguiente fotograma
    }
    if !sigue()
        return false
    Pintar(capa, imagen, 0)
    return true
}

; Milisegundos con decimales. A_TickCount avanza de 16 en 16 y el movimiento iría a saltitos.
Reloj() {
    static porMs := (DllCall('QueryPerformanceFrequency', 'Int64*', &f := 0), f / 1000)
    DllCall('QueryPerformanceCounter', 'Int64*', &ahora := 0)
    return ahora / porMs
}

; Ventana sin marco que no recibe clics ni foco
Capa() {
    static vivas := []   ; sin guardarla, AutoHotkey la destruiría
    vivas.Push(Gui('-Caption +ToolWindow +E0x08080020'))
    return vivas[-1].Hwnd
}

Colocar(capa, orden) => DllCall('SetWindowPos', 'Ptr', capa, 'Ptr', orden, 'Int', 0, 'Int', 0, 'Int', 0, 'Int', 0, 'UInt', 0x53)

; Las capas no tapan la barra de Windows. Si ocuparan toda la pantalla, Windows creería que
; hay una app a pantalla completa: pone "No molestar" (la campana) y la barra parpadea.
AltoSinBarra() {
    if WinExist('ahk_class Shell_TrayWnd') {
        WinGetPos(, &y)
        if y > A_ScreenHeight / 2
            return Min(y, A_ScreenHeight - 2)
    }
    return A_ScreenHeight - 2
}

Pintar(capa, imagen, opacidad) {
    tam := Buffer(8), NumPut('Int', A_ScreenWidth, 'Int', AltoCapas, tam)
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
    if !imagen := CargarImagen(archivo)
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

; Como LoadPicture, pero respetando el perfil de color de la imagen, igual que Windows
CargarImagen(archivo) {
    static gdi := 0
    if !gdi
        DllCall('LoadLibrary', 'Str', 'gdiplus'), datos := Buffer(24, 0), NumPut('UInt', 1, datos)
        , DllCall('gdiplus\GdiplusStartup', 'Ptr*', &gdi, 'Ptr', datos, 'Ptr', 0)
    DllCall('gdiplus\GdipCreateBitmapFromFileICM', 'WStr', archivo, 'Ptr*', &mapa := 0)
    if !mapa
        return 0
    DllCall('gdiplus\GdipCreateHBITMAPFromBitmap', 'Ptr', mapa, 'Ptr*', &imagen := 0, 'UInt', 0xFF000000)
    DllCall('gdiplus\GdipDisposeImage', 'Ptr', mapa)
    return imagen
}
FondoDe('0'), FondoDe('1')   ; leídos ya al arrancar: el primer cambio también va fino
