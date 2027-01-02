#Requires AutoHotkey v2.0
#SingleInstance Force
Critical()             ; mientras carga, los atajos esperan su turno
Escritorio := '0'      ; último escritorio conocido
BotonesBarra := []
Arrastrada := 0        ; ventana que se está arrastrando (llevar.ahk)
Comprobada := {id: 0, gestionada: false}

#Include transicion.ahk
#Include temperatura.ahk
#Include desplegable.ahk
#Include clicbarra.ahk
#Include absorber.ahk
#Include llevar.ahk

; Equivalente a sxhkdrc: cada línea es un atajo y la orden que lanza.
; # = Win, ^ = Ctrl, ! = Alt

Komorebic(args) {
    RunWait('komorebic.exe ' args, , 'Hide')
}

; Pregunta a Komorebi en qué escritorio está y ajusta los iconos.
SincronizarIconos() {
    global Escritorio
    tmp := A_Temp '\komorebi-ws.txt'
    RunWait(A_ComSpec ' /c komorebic.exe query focused-workspace-index > "' tmp '"', , 'Hide')
    Escritorio := Trim(FileRead(tmp), ' `t`r`n')
    MostrarIconos(Escritorio != '1')   ; 1 = "desarrollo"
}

; Los iconos son una ventana (SysListView32) dentro del Explorador:
; se oculta esa ventana, los archivos no se tocan.
MostrarIconos(mostrar) {
    DetectHiddenWindows(true)
    for clase in ['Progman', 'WorkerW'] {
        for padre in WinGetList('ahk_class ' clase) {
            vista := DllCall('FindWindowEx', 'Ptr', padre, 'Ptr', 0, 'Str', 'SHELLDLL_DefView', 'Ptr', 0, 'Ptr')
            if !vista
                continue
            lista := DllCall('FindWindowEx', 'Ptr', vista, 'Ptr', 0, 'Str', 'SysListView32', 'Ptr', 0, 'Ptr')
            DllCall('ShowWindow', 'Ptr', lista, 'Int', mostrar ? 5 : 0)   ; 5 = mostrar, 0 = ocultar
        }
    }
}

IrA(args) {
    Critical()                 ; si pulsas muy rápido, los cambios van en orden
    destino := RegExMatch(args, 'focus-workspace (\d)', &m) ? m[1] : Escritorio = '0' ? '1' : '0'
    if destino = Escritorio
        return
    Transicion(destino, () => Komorebic(args))
    if Conectada
        Escuchar()
    if !Conectada              ; sin avisos de Komorebi, se pregunta a mano
        SincronizarIconos()
}

; Escucha los avisos de Komorebi (como "bspc subscribe") por una tubería con nombre.
; Así los iconos se ajustan cambies como cambies: atajo, clic en la barra o Alt+Tab.
NombreTuberia := 'ahk-iconos-' DllCall('GetCurrentProcessId')
Tuberia := 0, Conectada := false, Acumulado := '', UltimoIntento := 0

IniciarEscucha() {
    global Tuberia
    ; 1 = solo entrada, 1 = sin bloqueo: el script nunca se queda esperando
    Tuberia := DllCall('CreateNamedPipe', 'Str', '\\.\pipe\' NombreTuberia, 'UInt', 1, 'UInt', 1
        , 'UInt', 1, 'UInt', 65536, 'UInt', 1048576, 'UInt', 0, 'Ptr', 0, 'Ptr')
    if Tuberia = -1
        return
    DllCall('ConnectNamedPipe', 'Ptr', Tuberia, 'Ptr', 0)
    SetTimer(Escuchar, 100)
}

Escuchar() {
    global Conectada, Acumulado, UltimoIntento
    disponibles := 0
    if !DllCall('PeekNamedPipe', 'Ptr', Tuberia, 'Ptr', 0, 'UInt', 0, 'Ptr', 0, 'UInt*', &disponibles, 'Ptr', 0) {
        if Conectada {         ; Komorebi se ha cerrado: volver a esperar
            Conectada := false, Acumulado := ''
            DllCall('DisconnectNamedPipe', 'Ptr', Tuberia)
            DllCall('ConnectNamedPipe', 'Ptr', Tuberia, 'Ptr', 0)
        }
        if A_TickCount - UltimoIntento > 5000 && ProcessExist('komorebi.exe') {
            UltimoIntento := A_TickCount
            Run('komorebic.exe subscribe-pipe ' NombreTuberia, , 'Hide')
        }
        return
    }
    Conectada := true
    if !disponibles
        return
    datos := Buffer(disponibles), leidos := 0
    DllCall('ReadFile', 'Ptr', Tuberia, 'Ptr', datos, 'UInt', disponibles, 'UInt*', &leidos, 'Ptr', 0)
    Acumulado .= StrGet(datos, leidos, 'UTF-8')
    fin := 0
    actual := EscritorioEnUso(Acumulado, &fin)
    if actual != '' {
        Acumulado := SubStr(Acumulado, fin)
        AplicarEscritorio(actual)
    } else if StrLen(Acumulado) > 1000000
        Acumulado := ''
}

; Cada aviso trae el estado completo. Interesa el último: qué monitor tiene el foco
; y, dentro de él, qué escritorio.
EscritorioEnUso(texto, &fin) {
    static lista := '":\s*\{\s*"elements":\s*(\[(?:[^\[\]"]++|"(?:[^"\\]++|\\.)*+"|(?1))*+\]),\s*"focused":\s*(\d+)'
    pos := 1, monitores := '', enFoco := 0
    while pos := RegExMatch(texto, '"monitors' lista, &m, pos)
        monitores := m[1], enFoco := Integer(m[2]), pos += m.Len, fin := pos
    pos := 1, escritorio := ''
    loop monitores = '' ? 0 : enFoco + 1 {
        if !(pos := RegExMatch(monitores, '"workspaces' lista, &m, pos))
            return ''
        escritorio := m[2], pos += m.Len
    }
    return escritorio
}

AplicarEscritorio(n) {
    global Escritorio
    if n = Escritorio
        return
    Escritorio := n
    MostrarIconos(n != '1')
}

OnExit((*) => MostrarIconos(true))   ; si cierras el script, los iconos vuelven
SincronizarIconos()                  ; estado correcto al arrancar
IniciarEscucha()
Critical('Off')

#1::IrA('focus-workspace 0')                  ; escritorio "normal"
#2::IrA('focus-workspace 1')                  ; escritorio "desarrollo"
#+1::Llevar(WinExist('A'), '0')                ; llevar la ventana a "normal"
#+2::Llevar(WinExist('A'), '1')                ; llevar la ventana a "desarrollo"
^!PgDn::IrA('cycle-workspace next')           ; gesto de 4 dedos
^!PgUp::IrA('cycle-workspace previous')       ; gesto de 4 dedos
#^Right::IrA('cycle-workspace next')          ; super + ctrl + flechas, como en Arch
#^Left::IrA('cycle-workspace previous')       ; (tapa el cambio de escritorio virtual de Windows)
#Enter::Run('wt.exe')                         ; terminal (super + Return en sxhkd)
#SC027::Desplegable()                         ; Win + ñ: terminal desplegable (SC027 = la tecla a la derecha de la L)
!F1::Run('"' A_AhkPath '" "' A_ScriptDir '\ayuda.ahk"')   ; chuleta de atajos (alt + F1 en sxhkd)

; Win + flechas mueve el foco, pero solo en "desarrollo".
; En "normal" siguen acoplando ventanas, como en Windows.
#HotIf Escritorio = '1'
#Left::Komorebic('focus left')
#Right::Komorebic('focus right')
#Up::Komorebic('focus up')
#Down::Komorebic('focus down')
#HotIf

; Cierra lo mínimo: pestaña si la app tiene pestañas, si no la ventana (super + w en bspwm).
CerrarActual() {
    if !WinExist('A')
        return
    clase := WinGetClass()
    if clase ~= '^(Progman|WorkerW|Shell_TrayWnd)$'   ; escritorio y barra: no cerrar
        return
    exe := WinGetProcessName()
    if exe = 'WindowsTerminal.exe'
        Send('^+w')
    else if exe ~= 'i)^(opera|chrome|msedge|firefox|brave|Code)\.exe$' || clase = 'CabinetWClass'
        Send('^w')
    else
        WinClose()
}
$#w::CerrarActual()                           ; $ = gancho de teclado, se adelanta a Windows
