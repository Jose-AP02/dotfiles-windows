#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
; Elige con casillas qué pastillas salen en la barra. Solo cambia las líneas
; "left:" y "right:" de config.yaml; YASB se recarga solo al guardar.

Archivo := A_ScriptDir '\config.yaml'
Lados := Map(
    'left',  [['cpu', 'Procesador'], ['memory', 'Memoria'], ['gpu', 'Temperatura de la gráfica'], ['disk', 'Espacio en disco']],
    'right', [['fondos', 'Elegir fondo'], ['ayuda', 'Ayuda (fija)'], ['wifi', 'Wifi'], ['volume', 'Volumen'], ['battery', 'Batería'], ['clock', 'Hora']])

texto := FileRead(Archivo, 'UTF-8')
v := Gui('+AlwaysOnTop -MinimizeBox -MaximizeBox', 'Configurar la barra')
v.BackColor := '1a1b26'
DllCall('dwmapi\DwmSetWindowAttribute', 'Ptr', v.Hwnd, 'UInt', 20, 'Int*', 1, 'UInt', 4)   ; título oscuro
casillas := Map()
for columna in [['left', 'Izquierda', 24], ['right', 'Derecha', 300]] {
    v.SetFont('s12 w700 c7aa2f7', 'JetBrainsMono NFP')
    v.AddText('x' columna[3] ' y20 w250', columna[2])
    v.SetFont('s10 w400 cc0caf5', 'JetBrainsMono NFP')
    puestas := Lista(columna[1])
    for i, w in Lados[columna[1]] {
        y := 24 + 30 * i
        casillas[w[1]] := v.AddCheckbox('x' columna[3] ' y' y ' w20 h22 Checked' (InStr(puestas, '"' w[1] '"') ? 1 : 0))
        v.AddText('x' columna[3] + 24 ' y' y + 2 ' w230', w[2]).OnEvent('Click', Alternar.Bind(w[1]))
    }
}
casillas['ayuda'].Value := 1, casillas['ayuda'].Enabled := false   ; sin ella no se podría volver a abrir esto
v.SetFont('s9 w400 c9aa5ce', 'JetBrainsMono NFP')
v.AddText('x24 y250 w330', 'Wifi, volumen, batería y hora ya salen en la barra de Windows.')
v.SetFont('s10 w400', 'JetBrainsMono NFP')
v.AddButton('x410 y250 w130 h32 Default', 'Aplicar').OnEvent('Click', Aplicar)
v.OnEvent('Escape', (*) => ExitApp())
v.OnEvent('Close', (*) => ExitApp())
v.Show('w564 h305')

Lista(lado) => RegExMatch(texto, 'm)^      ' lado ': \[(.*?)\]', &m) ? m[1] : ''

Alternar(nombre, *) {
    if casillas[nombre].Enabled
        casillas[nombre].Value := !casillas[nombre].Value
}

Aplicar(*) {
    nuevo := FileRead(Archivo, 'UTF-8')
    for lado, widgets in Lados {
        elegidos := ''
        for w in widgets
            if casillas[w[1]].Value
                elegidos .= (elegidos = '' ? '' : ', ') '"' w[1] '"'
        nuevo := RegExReplace(nuevo, 'm)^(      ' lado ': )\[.*?\]', '$1[' elegidos ']', &cambios, 1)
        if !cambios {
            MsgBox('No encuentro la línea "' lado ':" en config.yaml. No he cambiado nada.', 'Configurar la barra', 'Icon!')
            return
        }
    }
    f := FileOpen(Archivo, 'w', 'UTF-8-RAW')
    f.Write(nuevo)
    f.Close()
    ExitApp()
}
