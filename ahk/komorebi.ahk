#Requires AutoHotkey v2.0
#SingleInstance Force

; Equivalente a sxhkdrc: cada línea es un atajo y la orden que lanza.
; # = Win, ^ = Ctrl, ! = Alt

Escritorio := '0'   ; último escritorio conocido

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
    Komorebic(args)
    SincronizarIconos()
}

OnExit((*) => MostrarIconos(true))   ; si cierras el script, los iconos vuelven
SincronizarIconos()                  ; estado correcto al arrancar

#1::IrA('focus-workspace 0')                  ; escritorio "normal"
#2::IrA('focus-workspace 1')                  ; escritorio "desarrollo"
^!PgDn::IrA('cycle-workspace next')           ; gesto de 4 dedos
^!PgUp::IrA('cycle-workspace previous')       ; gesto de 4 dedos
#^Right::IrA('cycle-workspace next')          ; super + ctrl + flechas, como en Arch
#^Left::IrA('cycle-workspace previous')       ; (tapa el cambio de escritorio virtual de Windows)
#Enter::Run('wt.exe')                         ; terminal (super + Return en sxhkd)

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
