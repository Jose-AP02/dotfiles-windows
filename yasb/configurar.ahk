#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
; Ajustes: qué pastillas salen en la barra y cómo se va una ventana al otro escritorio.
; La animación se guarda en ahk\ajustes.ini. De la barra solo cambia las líneas
; "left:" y "right:" de config.yaml, y respeta las que no conoce y tu orden.
; Deja copia en config.yaml.bak. YASB se recarga solo al guardar.

Archivo := A_ScriptDir '\config.yaml'
Lados := Map(
    'left',  [['cpu', 'Procesador'], ['temperatura', 'Temperatura'], ['memory', 'Memoria'], ['gpu', 'Uso de la gráfica'], ['disk', 'Espacio en disco'], ['claude', 'Uso de Claude']],
    'right', [['fondos', 'Elegir fondo'], ['ayuda', 'Ayuda (fija)'], ['wifi', 'Wifi'], ['volume', 'Volumen'], ['battery', 'Batería'], ['clock', 'Hora']])

texto := FileRead(Archivo, 'UTF-8')
uxtheme := DllCall('GetModuleHandle', 'Str', 'uxtheme', 'Ptr')
if modo := DllCall('GetProcAddress', 'Ptr', uxtheme, 'Ptr', 135, 'Ptr')   ; SetPreferredAppMode: controles oscuros
    DllCall(modo, 'Int', 2)
v := Gui('+AlwaysOnTop -MinimizeBox -MaximizeBox', 'Ajustes')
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
        DllCall('uxtheme\SetWindowTheme', 'Ptr', casillas[w[1]].Hwnd, 'Str', 'DarkMode_Explorer', 'Ptr', 0)
        etiqueta := v.AddText('x' columna[3] + 24 ' y' y + 2 ' w230', w[2])
        etiqueta.OnEvent('Click', Alternar.Bind(w[1]))
        if w[1] = 'ayuda'
            etiqueta.SetFont('c7f88ad')
    }
}
casillas['ayuda'].Value := 1, casillas['ayuda'].Enabled := false   ; sin ella no se podría volver a abrir esto
v.SetFont('s9 w400 c9aa5ce', 'JetBrainsMono NFP')
v.AddText('x24 y250 w330', 'Wifi, volumen, batería y hora ya salen en la barra de Windows.')

v.SetFont('s12 w700 c7aa2f7', 'JetBrainsMono NFP')
v.AddText('x24 y306 w500', 'Al llevar una ventana al otro escritorio')
v.SetFont('s10 w400 cc0caf5', 'JetBrainsMono NFP')
Ajustes := A_ScriptDir '\..\ahk\ajustes.ini'
elegida := IniRead(Ajustes, 'llevar', 'animacion', 'normal')
animaciones := Map()
for a in [['normal', 'Normal', 24], ['agujero', 'Agujero negro', 140], ['ninguna', 'Ninguna', 310]] {
    animaciones[a[1]] := v.AddRadio('x' a[3] ' y338 w20 h22' (A_Index = 1 ? ' Group' : '') (a[1] = elegida ? ' Checked' : ''))
    DllCall('uxtheme\SetWindowTheme', 'Ptr', animaciones[a[1]].Hwnd, 'Str', 'DarkMode_Explorer', 'Ptr', 0)
}
for a in [['normal', 'Normal', 24, 80], ['agujero', 'Agujero negro', 140, 130], ['ninguna', 'Ninguna', 310, 80]]   ; aparte, para no romper el grupo
    v.AddText('x' a[3] + 24 ' y340 w' a[4], a[2]).OnEvent('Click', ((n, *) => animaciones[n].Value := 1).Bind(a[1]))
v.SetFont('s10 w400', 'JetBrainsMono NFP')
boton := v.AddButton('x410 y386 w130 h32 Default', 'Aplicar')
boton.OnEvent('Click', Aplicar)
DllCall('uxtheme\SetWindowTheme', 'Ptr', boton.Hwnd, 'Str', 'DarkMode_Explorer', 'Ptr', 0)
v.OnEvent('Escape', (*) => ExitApp())
v.OnEvent('Close', (*) => ExitApp())
v.Show('w564 h440')

Lista(lado) => RegExMatch(texto, 'm)^      ' lado ': \[(.*?)\]', &m) ? m[1] : ''

Alternar(nombre, *) {
    if casillas[nombre].Enabled
        casillas[nombre].Value := !casillas[nombre].Value
}

Aplicar(*) {
    nuevo := FileRead(Archivo, 'UTF-8')
    for lado, widgets in Lados {
        conocidas := Map(), elegidos := '', vistos := ','
        for w in widgets
            conocidas[w[1]] := casillas[w[1]].Value
        actual := RegExMatch(nuevo, 'm)^      ' lado ': \[(.*?)\]', &m) ? m[1] : ''
        for parte in StrSplit(actual, ',', ' "' "'") {   ; las que ya estaban, en su orden
            if parte != '' && conocidas.Get(parte, 1)
                elegidos .= ', "' parte '"'
            vistos .= parte ','
        }
        for w in widgets                                 ; y al final las recién marcadas
            if conocidas[w[1]] && !InStr(vistos, ',' w[1] ',')
                elegidos .= ', "' w[1] '"'
        elegidos := SubStr(elegidos, 3)
        nuevo := RegExReplace(nuevo, 'm)^(      ' lado ': )\[.*?\]', '$1[' elegidos ']', &cambios, 1)
        if !cambios {
            MsgBox('No encuentro la línea "' lado ':" en config.yaml. No he cambiado nada.', 'Ajustes', 'Icon!')
            return
        }
    }
    for nombre, opcion in animaciones
        if opcion.Value
            IniWrite(nombre, Ajustes, 'llevar', 'animacion')
    FileCopy(Archivo, Archivo '.bak', 1)
    f := FileOpen(Archivo, 'w', 'UTF-8-RAW')
    f.Write(nuevo)
    f.Close()
    ExitApp()
}
