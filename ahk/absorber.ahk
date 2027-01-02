; Animación al llevar una ventana al otro escritorio. Se elige en los ajustes de la barra:
;   - normal: la ventana se encoge un poco y se desvanece
;   - agujero: el botón se la traga como un agujero negro. Se estira hacia él en diagonal, desde
;     donde esté: lo más cercano entra primero y el resto va detrás, cada vez más estrecho
;   - ninguna
; La dibuja la gráfica (Direct2D, que viene con Windows). Si no se puede, se va sin animación.

DuracionAnimacion := Map('normal', 200, 'agujero', 480)   ; en milisegundos

; Tapa la ventana con su foto y devuelve la función que la anima (true) o la quita (false)
Absorcion(id, destino) {
    static foto := 0
    estilo := IniRead(A_ScriptDir '\ajustes.ini', 'llevar', 'animacion', 'normal')
    DllCall('SystemParametersInfo', 'UInt', 0x1042, 'UInt', 0, 'Int*', &animaciones := 1, 'UInt', 0)
    boton := BotonesBarra.Length > destino ? BotonesBarra[destino + 1] : 0
    if !DuracionAnimacion.Has(estilo) || !animaciones || !boton || MonitorGetCount() > 1 || !LienzoGrafica.Preparar()
        return (*) => 0
    if !foto
        foto := FotoEnMemoria()
    WinGetPos(&vx, &vy, , , id)
    marco := Buffer(16)   ; 9 = el borde que se ve, sin la sombra
    DllCall('dwmapi\DwmGetWindowAttribute', 'Ptr', id, 'UInt', 9, 'Ptr', marco, 'UInt', 16)
    x := NumGet(marco, 0, 'Int'), y := NumGet(marco, 4, 'Int')
    w := Min(NumGet(marco, 8, 'Int') - x, A_ScreenWidth - (x - vx)), h := Min(NumGet(marco, 12, 'Int') - y, A_ScreenHeight - (y - vy))
    DllCall('PrintWindow', 'Ptr', id, 'Ptr', foto.dc, 'UInt', 2), DllCall('GdiFlush')
    if w < 1 || h < 1 || !imagen := LienzoGrafica.Imagen(foto.puntos + ((y - vy) * A_ScreenWidth + x - vx) * 4, w, h)
        return (*) => 0

    hx := (boton.izq + boton.der) / 2, hy := (boton.arriba + boton.abajo) / 2
    ; el eje del embudo: del botón al centro de la ventana
    largo := Max(1, Sqrt((x + w / 2 - hx) ** 2 + (y + h / 2 - hy) ** 2)), ex := (x + w / 2 - hx) / largo, ey := (y + h / 2 - hy) / largo
    cerca := Sqrt((Max(x, Min(hx, x + w)) - hx) ** 2 + (Max(y, Min(hy, y + h)) - hy) ** 2)   ; el punto más cercano al botón
    lejos := Sqrt(Max(Abs(x - hx), Abs(x + w - hx)) ** 2 + Max(Abs(y - hy), Abs(y + h - hy)) ** 2)   ; y el más lejano
    Dibujar := estilo = 'agujero' ? Agujero : Normal
    LienzoGrafica.Mostrar(() => Dibujar(0))
    return Terminar

    Terminar(animar) {
        ProcessSetPriority('High')   ; Komorebi recoloca las demás ventanas a la vez
        inicio := Reloj()
        while animar && (t := (Reloj() - inicio) / DuracionAnimacion[estilo]) < 1
            if !Dibujar(t)           ; cada dibujo espera al siguiente fotograma de la pantalla
                break
        LienzoGrafica.Esconder(), ObjRelease(imagen)
        ProcessSetPriority('Normal')
    }

    Normal(t) {
        a := 1 - (1 - t) ** 2, escala := 1 - 0.12 * a   ; rápido al principio y suave al final
        LienzoGrafica.Empezar()
        LienzoGrafica.Trozo(imagen, 0, 0, w, h, escala, 0, 0, escala, x + w * (1 - escala) / 2, y + h * (1 - escala) / 2, 1 - a)
        return LienzoGrafica.Acabar()
    }

    ; La foto se parte en una cuadrícula y cada cruce se mueve por su cuenta
    Agujero(t) {
        static columnas := 18, filas := 18
        px := [], py := []
        loop filas + 1 {
            b := y + h * (A_Index - 1) / filas - hy
            loop columnas + 1 {
                a := x + w * (A_Index - 1) / columnas - hx
                ; cuánto ha caído ya ese punto: los cercanos salen antes y todos van cada vez más deprisa
                cae := Min(1, Max(0, t * 1.6 - 0.6 * (Sqrt(a * a + b * b) - cerca) / (lejos - cerca))) ** 2
                ; avanza a lo largo del eje y se estrecha hacia él
                eje := (a * ex + b * ey) * (1 - cae), lado := (b * ex - a * ey) * (1 - cae) ** 2
                px.Push(hx + eje * ex - lado * ey), py.Push(hy + eje * ey + lado * ex)
            }
        }
        cw := w / columnas, ch := h / filas
        LienzoGrafica.Empezar()
        loop filas {
            f := A_Index
            loop columnas {
                n := (f - 1) * (columnas + 1) + A_Index, debajo := n + columnas + 1
                ; cada trozo pisa un poco al siguiente, para que no queden rendijas
                LienzoGrafica.Trozo(imagen, (A_Index - 1) * cw, (f - 1) * ch, cw * (A_Index < columnas ? 1.3 : 1), ch * (f < filas ? 1.3 : 1)
                    , (px[n + 1] - px[n]) / cw, (py[n + 1] - py[n]) / cw, (px[debajo] - px[n]) / ch, (py[debajo] - py[n]) / ch, px[n], py[n])
            }
        }
        return LienzoGrafica.Acabar()
    }
}

; Una capa transparente encima de todo en la que dibuja la gráfica.
; Los números de ComCall son la posición de cada función en la interfaz de Direct2D.
class LienzoGrafica {
    static fabrica := 0, destino := 0, capa := 0, alto := 0

    static Preparar() {
        alto := AltoSinBarra()
        if this.destino && this.alto = alto
            return true
        try {
            this.Soltar()
            if !this.capa {
                this.capa := Capa(), GuiFromHwnd(this.capa).BackColor := '000000'
                margenes := Buffer(16, 0xFF)   ; -1: toda la ventana admite transparencia
                DllCall('dwmapi\DwmExtendFrameIntoClientArea', 'Ptr', this.capa, 'Ptr', margenes)
            }
            if !this.fabrica {
                DllCall('LoadLibrary', 'Str', 'd2d1')
                iid := Buffer(16), DllCall('ole32\CLSIDFromString', 'Str', '{06152247-6f50-465a-9245-118bfd3b6007}', 'Ptr', iid)
                DllCall('d2d1\D2D1CreateFactory', 'Int', 0, 'Ptr', iid, 'Ptr', 0, 'Ptr*', &fabrica := 0, 'HRESULT'), this.fabrica := fabrica
            }
            DllCall('SetWindowPos', 'Ptr', this.capa, 'Ptr', -1, 'Int', 0, 'Int', 0, 'Int', A_ScreenWidth, 'Int', alto, 'UInt', 0x10)
            formato := Buffer(28, 0), NumPut('UInt', 87, 'UInt', 1, 'Float', 96, 'Float', 96, formato, 4)
            ventana := Buffer(24, 0), NumPut('Ptr', this.capa, 'UInt', A_ScreenWidth, 'UInt', alto, ventana)
            ComCall(14, this.fabrica, 'Ptr', formato, 'Ptr', ventana, 'Ptr*', &destino := 0)   ; CreateHwndRenderTarget
            this.destino := destino, this.alto := alto
            return true
        }
        return false
    }

    static Soltar() {
        if this.destino
            ObjRelease(this.destino), this.destino := 0
    }

    static Imagen(puntos, w, h) {
        formato := Buffer(16), NumPut('UInt', 87, 'UInt', 3, 'Float', 96, 'Float', 96, formato)
        try {
            ComCall(4, this.destino, 'Int64', w | h << 32, 'Ptr', puntos, 'UInt', A_ScreenWidth * 4, 'Ptr', formato, 'Ptr*', &imagen := 0)   ; CreateBitmap
            return imagen
        }
        this.Soltar()
        return 0
    }

    static Mostrar(dibujar) {   ; invisible hasta que el primer dibujo está puesto
        DllCall('SetLayeredWindowAttributes', 'Ptr', this.capa, 'UInt', 0, 'UChar', 0, 'UInt', 2)
        Colocar(this.capa, -1), dibujar(), DllCall('dwmapi\DwmFlush')
        DllCall('SetLayeredWindowAttributes', 'Ptr', this.capa, 'UInt', 0, 'UChar', 255, 'UInt', 2), DllCall('dwmapi\DwmFlush')
    }

    static Esconder() => DllCall('ShowWindow', 'Ptr', this.capa, 'Int', 0)

    static Empezar() {
        static transparente := Buffer(16, 0)
        ComCall(48, this.destino, 'Int')                            ; BeginDraw
        ComCall(47, this.destino, 'Ptr', transparente, 'Int')       ; Clear
    }

    ; Un trozo de la imagen, girado y estirado: (ax, ay) y (bx, by) son sus dos lados
    static Trozo(imagen, x, y, w, h, ax, ay, bx, by, a, b, opacidad := 1) {
        static matriz := Buffer(24), de := Buffer(16), en := Buffer(16, 0)
        NumPut('Float', ax, 'Float', ay, 'Float', bx, 'Float', by, 'Float', a, 'Float', b, matriz)
        NumPut('Float', x, 'Float', y, 'Float', x + w, 'Float', y + h, de), NumPut('Float', w, 'Float', h, en, 8)
        ComCall(30, this.destino, 'Ptr', matriz, 'Int')             ; SetTransform
        ComCall(26, this.destino, 'Ptr', imagen, 'Ptr', en, 'Float', opacidad, 'Int', 1, 'Ptr', de, 'Int')   ; DrawBitmap
    }

    static Acabar() {   ; falla si la gráfica se ha reiniciado: la próxima vez se prepara de nuevo
        if ComCall(49, this.destino, 'Ptr', 0, 'Ptr', 0, 'Int') = 0   ; EndDraw
            return true
        this.Soltar()
        return false
    }
}

; Como Lienzo, pero con acceso directo a los píxeles
FotoEnMemoria() {
    info := Buffer(40, 0), NumPut('UInt', 40, 'Int', A_ScreenWidth, 'Int', -A_ScreenHeight, 'UShort', 1, 'UShort', 32, info)
    dc := DllCall('CreateCompatibleDC', 'Ptr', 0, 'Ptr')
    DllCall('SelectObject', 'Ptr', dc, 'Ptr', DllCall('CreateDIBSection', 'Ptr', dc, 'Ptr', info, 'UInt', 0, 'Ptr*', &puntos := 0, 'Ptr', 0, 'UInt', 0, 'Ptr'))
    return {dc: dc, puntos: puntos}
}
LienzoGrafica.Preparar()   ; lista ya al arrancar: la primera ventana también va fina
