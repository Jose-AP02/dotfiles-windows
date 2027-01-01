; Terminal desplegable, como el "scratchpad" de bspwm: la misma tecla la saca y la esconde,
; encima de lo que haya y en cualquier escritorio.
; Komorebi la ignora por su título (ignore_rules en komorebi.json). Si la gestionara,
; la ataría a un escritorio y te llevaría a él.

AnchoDesplegable := 0.7    ; parte de la pantalla que ocupa
AltoDesplegable := 0.55

VentanaDesplegable() {
    DetectHiddenWindows(true)
    SetTitleMatchMode(3)   ; título exacto
    return WinExist('Desplegable ahk_exe WindowsTerminal.exe')
}

Desplegable() {
    static anterior := 0
    activa := WinExist('A')
    if !(id := VentanaDesplegable()) {
        Run('wt.exe -w desplegable --focus new-tab --title Desplegable --suppressApplicationTitle')
        limite := A_TickCount + 8000
        while !(id := VentanaDesplegable()) && A_TickCount < limite
            Sleep(20)
        if !id
            return
    } else if WinActive(id) && DllCall('IsWindowVisible', 'Ptr', id) {
        WinHide(id)
        ; 14 = oculta por Komorebi: está en otro escritorio y activarla te llevaría allí
        oculta := 0
        DllCall('dwmapi\DwmGetWindowAttribute', 'Ptr', anterior, 'UInt', 14, 'UInt*', &oculta, 'UInt', 4)
        if !oculta && DllCall('IsWindowVisible', 'Ptr', anterior)
            WinActivate(anterior)   ; el foco vuelve a donde estabas
        return
    }
    MonitorGetWorkArea(MonitorGetPrimary(), &izq, &arriba, &der, &abajo)
    ancho := Round((der - izq) * AnchoDesplegable), alto := Round((abajo - arriba) * AltoDesplegable)
    if activa != id
        anterior := activa
    WinShow(id)
    WinMove(izq + (der - izq - ancho) // 2, arriba + 8, ancho, alto, id)
    WinSetAlwaysOnTop(true, id)
    WinActivate(id)
}

; Si se cierran los atajos, no dejar una terminal escondida
OnExit((motivo, *) => motivo ~= 'Reload|Single' || !(id := VentanaDesplegable()) ? 0 : WinShow(id))
