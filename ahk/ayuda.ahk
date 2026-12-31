#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; Chuleta de atajos (el "OpenApps --KeyHelp" de Arch). El texto está en ayuda.txt:
;   "# título" abre sección, "tecla | qué hace" es una fila y "---" salta de columna.

Titulo := 'Atajos dotfiles'
if WinExist(Titulo ' ahk_class AutoHotkeyGui') {   ; ya abierta: la misma tecla la cierra
    WinClose()
    ExitApp()
}

v := Gui('-Caption +ToolWindow +AlwaysOnTop', Titulo)
v.BackColor := '1a1b26'
x := 28, y := 24, alto := 0
for linea in StrSplit(FileRead(A_ScriptDir '\ayuda.txt', 'UTF-8'), '`n', '`r') {
    if linea = '---' {
        x += 480, y := 24
    } else if SubStr(linea, 1, 2) = '# ' {
        v.SetFont('s12 w700 c7aa2f7', 'JetBrainsMono NFP')
        v.AddText('x' x ' y' y ' w450', SubStr(linea, 3))
        y += 30
    } else if p := InStr(linea, '|') {
        v.SetFont('s10 w600 ce0af68', 'JetBrainsMono NFP')
        v.AddText('x' x ' y' y ' w185', Trim(SubStr(linea, 1, p - 1)))
        v.SetFont('s10 w400 cc0caf5', 'JetBrainsMono NFP')
        v.AddText('x' x + 190 ' y' y ' w270', Trim(SubStr(linea, p + 1)))
        y += 25
    } else
        y += 14
    alto := Max(alto, y)
}
v.SetFont('s9 w400 c9aa5ce', 'JetBrainsMono NFP')
v.AddText('x28 y' alto + 12 ' w900', 'Esc o clic fuera para cerrar. Se edita en ahk\ayuda.txt')
v.OnEvent('Escape', (*) => ExitApp())
v.OnEvent('Close', (*) => ExitApp())
v.Show('h' alto + 50)
DllCall('dwmapi\DwmSetWindowAttribute', 'Ptr', v.Hwnd, 'UInt', 33, 'Int*', 2, 'UInt', 4)   ; esquinas redondeadas
OnMessage(0x0006, AlCambiarFoco)
AlCambiarFoco(w, *) {          ; WM_ACTIVATE con 0: ha perdido el foco
    if !(w & 0xFFFF)
        SetTimer(ExitApp, -300)   ; con margen: cerrarse a mitad del cambio le quitaba el foco a la galería
}
