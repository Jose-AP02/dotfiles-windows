; Llevar una ventana al otro escritorio sin irte tú (super + mayús + número en bspwm):
;   - Win + Mayús + 1 / 2
;   - arrastrarla hasta "normal" o "desarrollo" en la barra y soltarla
; Dónde están esos botones lo sabe clicbarra.ahk.

NombresEscritorio := Map('0', 'normal', '1', 'desarrollo')

; Windows avisa cuando se empieza (0xA) y se termina (0xB) de mover una ventana
AvisoArrastre := CallbackCreate(AlArrastrar, , 7)
DllCall('SetWinEventHook', 'UInt', 0xA, 'UInt', 0xB, 'Ptr', 0, 'Ptr', AvisoArrastre, 'UInt', 0, 'UInt', 0, 'UInt', 0, 'Ptr')

AlArrastrar(gancho, evento, id, objeto, hijo, hilo, hora) {
    global Arrastrada
    if evento = 0xA {
        Arrastrada := id
        SetTimer(AvisarDestino, 10)
        SetTimer(Comprobar.Bind(id), -1)     ; se pregunta ya, para no esperar al soltar
        return
    }
    SetTimer(AvisarDestino, 0), ToolTip()
    Frenar(false)
    Arrastrada := 0
}

; Arriba del todo, Windows maximiza. Por eso, debajo de los dos botones el ratón se
; frena un poco antes de ese borde, y basta con llegar ahí. En el resto del borde, todo sigue igual.
Freno := 24   ; píxeles por debajo de la barra

BotonAlArrastrar(margen := Freno + 2) {
    if MonitorGetCount() > 1
        return ''
    DllCall('GetCursorPos', 'Int64*', &punto := 0)
    x := punto << 32 >> 32, y := punto >> 32
    MonitorGetWorkArea(MonitorGetPrimary(), , &arriba)
    for i, b in BotonesBarra
        if x >= b.izq && x < b.der && y <= arriba + margen
            return String(i - 1)
    return ''
}

; Limita por arriba la zona del ratón (ClipCursor) y la devuelve a como estaba
Frenar(si) {
    static antes := 0
    if si = !!antes
        return
    if si {
        antes := Buffer(16), DllCall('GetClipCursor', 'Ptr', antes)
        zona := Buffer(16), DllCall('GetClipCursor', 'Ptr', zona)
        MonitorGetWorkArea(MonitorGetPrimary(), , &arriba)
        NumPut('Int', arriba + Freno, zona, 4)
        DllCall('ClipCursor', 'Ptr', zona)
    } else {
        DllCall('ClipCursor', 'Ptr', Arrastrada ? antes : 0), antes := 0
    }
}
OnExit((*) => Frenar(false))

Comprobar(id) {
    global Comprobada
    Comprobada := {id: id, gestionada: LaGestionaKomorebi(id)}
}

; Escritorio al que iría la ventana si la soltaras ahora, o '' si a ninguno
DestinoAlSoltar() {
    if !Arrastrada || Comprobada.id != Arrastrada || !Comprobada.gestionada
        return ''
    destino := BotonAlArrastrar()
    return destino = Escritorio ? '' : destino
}

; Mientras arrastras, dice qué pasará al soltar
AvisarDestino() {
    Frenar(BotonAlArrastrar(250) != '')
    destino := DestinoAlSoltar()
    ToolTip(destino = '' ? '' : 'Soltar: llevar a ' NombresEscritorio[destino])
}

; Al soltar sobre el botón se cancela el arrastre con Esc: así Windows no la acopla ni la
; maximiza, y la ventana vuelve a donde estaba antes de irse al otro escritorio.
#HotIf DestinoAlSoltar() != ''
*LButton Up:: {
    id := Arrastrada, destino := DestinoAlSoltar()
    absorber := destino = '' ? 0 : Absorcion(id, destino)
    if absorber && Arrastrada {        ; si ya ha terminado, el Esc le caería a la aplicación
        Send('{Blind}{Esc}')
        loop 30
            if Arrastrada
                Sleep(10)
    }
    Send('{Blind}{LButton Up}')
    if absorber
        Enviar(id, destino, absorber)
}
#HotIf

Llevar(id, destino) {
    if destino != Escritorio && WinExist(id) && LaGestionaKomorebi(id)
        Enviar(id, destino, Absorcion(id, destino))
}

; absorber: la foto que tapa la ventana mientras se va (absorber.ahk)
Enviar(id, destino, absorber) {
    SetWinDelay(-1)                  ; sin esto, AutoHotkey espera 0,1 s tras cada orden
    if !WinActive(id) {              ; la orden actúa sobre la ventana que tiene el foco
        try WinActivate(id)
        if !WinWaitActive(id, , 1)
            return absorber(false)
    }
    Run('komorebic.exe send-to-workspace ' destino, , 'Hide')
    limite := Reloj() + 500
    while !Oculta(id) && Reloj() < limite
        Sleep(1)
    absorber(true)
}

; Komorebi la esconde de verdad o la "tapa" (14 = DWMWA_CLOAKED)
Oculta(id) {
    DllCall('dwmapi\DwmGetWindowAttribute', 'Ptr', id, 'UInt', 14, 'UInt*', &tapada := 0, 'UInt', 4)
    return tapada || !DllCall('IsWindowVisible', 'Ptr', id)
}

; Si no la gestiona (la terminal desplegable, por ejemplo), la orden movería otra ventana
LaGestionaKomorebi(id) {
    tmp := A_Temp '\komorebi-estado-' A_TickCount '.txt'
    RunWait(A_ComSpec ' /c komorebic.exe state > "' tmp '"', , 'Hide')
    texto := FileRead(tmp, 'UTF-8'), FileDelete(tmp)   ; lleva títulos de ventanas: no se deja guardado
    return RegExMatch(texto, '"hwnd":\s*' id '\b') > 0
}
