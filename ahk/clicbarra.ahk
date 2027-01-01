; Clic en "normal" o "desarrollo" en la barra: lo mismo que Win+1 y Win+2, con su fundido.
; YASB se lo pide directamente a Komorebi, así que aquí se recoge el clic antes de que le llegue.
; Dónde está cada botón lo dice la propia barra (UI Automation, lo que usan los lectores de pantalla).
; Si algo de esto falla, el clic sigue su camino y el cambio sale sin fundido.

BarraLeida := 0, BotonesBarra := [], UltimaLectura := 0
SetTimer(VigilarBarra, 3000), VigilarBarra()

; Lee los botones si la barra es otra (YASB la rehace al recargar) y, por si la pilló
; a medio montar, otra vez cada 30 segundos
VigilarBarra() {
    global BarraLeida, BotonesBarra, UltimaLectura
    DetectHiddenWindows(false)
    barra := WinExist('YasbBar ahk_exe yasb.exe')
    if barra = BarraLeida && BotonesBarra.Length && A_TickCount - UltimaLectura < 30000
        return
    botones := []
    try botones := barra ? LeerBotones(barra) : []
    BarraLeida := barra, BotonesBarra := botones, UltimaLectura := A_TickCount
}

LeerBotones(barra) {
    static uia := ComObject('{ff48dba4-60ef-4201-aa87-54103eef594e}', '{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}')
    valor := Buffer(24, 0)
    texto := DllCall('oleaut32\SysAllocString', 'Str', 'WorkspaceButton', 'Ptr')
    NumPut('UShort', 8, valor), NumPut('Ptr', texto, valor, 8)
    botones := []
    ComCall(6, uia, 'Ptr', barra, 'Ptr*', &raiz := 0)                       ; ElementFromHandle
    ComCall(23, uia, 'Int', 30012, 'Ptr', valor, 'Ptr*', &condicion := 0)   ; ClassName = WorkspaceButton
    ComCall(6, raiz, 'Int', 4, 'Ptr', condicion, 'Ptr*', &lista := 0)       ; buscar en todo lo de dentro
    ComCall(3, lista, 'Int*', &cuantos := 0)
    loop cuantos {
        ComCall(4, lista, 'Int', A_Index - 1, 'Ptr*', &boton := 0)
        zona := Buffer(16, 0), ComCall(43, boton, 'Ptr', zona)
        botones.Push({izq: NumGet(zona, 0, 'Int'), arriba: NumGet(zona, 4, 'Int'), der: NumGet(zona, 8, 'Int'), abajo: NumGet(zona, 12, 'Int')})
        ObjRelease(boton)
    }
    ObjRelease(lista), ObjRelease(condicion), ObjRelease(raiz)
    DllCall('oleaut32\SysFreeString', 'Ptr', texto)
    return botones
}

; Número del escritorio cuyo botón está bajo el ratón, o '' si no hay ninguno
BotonBajoRaton() {
    if !BotonesBarra.Length || MonitorGetCount() > 1
        return ''
    DllCall('GetCursorPos', 'Int64*', &punto := 0)
    x := punto << 32 >> 32, y := punto >> 32
    for i, b in BotonesBarra
        if x >= b.izq && x < b.der && y >= b.arriba && y < b.abajo {
            ventana := DllCall('WindowFromPoint', 'Int64', punto, 'Ptr')    ; que no haya nada encima
            return DllCall('GetAncestor', 'Ptr', ventana, 'UInt', 2, 'Ptr') = BarraLeida ? String(i - 1) : ''
        }
    return ''
}

; Si el script está ocupado, el clic pasa de largo enseguida en vez de quedarse esperando
#HotIfTimeout 250
#HotIf BotonBajoRaton() != ''
LButton::IrA('focus-workspace ' BotonBajoRaton())
#HotIf
