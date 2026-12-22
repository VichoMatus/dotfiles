pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick

// Personalizado (modo turbo): letra en vivo a la derecha de la canción, estilo karaoke.
// Cada verso entra desde abajo mientras el anterior sale por arriba, y se ilumina de izquierda a
// derecha. Las letras traen tiempo por verso, no por palabra: el avance dentro del verso es estimado.
// Se anima aunque performance.reduceAnimations esté activo: es la gracia del modo turbo.
// TurboMedia mantiene la suscripción a LyricsService.
Item {
    id: root
    readonly property color litColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer0
    readonly property color dimColor: ColorUtils.applyAlpha(litColor, 0.38)
    readonly property bool playing: MprisController.activePlayer?.isPlaying ?? false
    readonly property real minimumWidth: 120
    implicitWidth: 160   // mínimo cómodo; el Loader lo estira hasta el icono de rendimiento
    implicitHeight: Appearance.sizes.barHeight
    clip: true

    property bool useA: true
    property real shift: 1       // 0 = empieza el cambio de verso, 1 = terminado
    property real progress: 0    // parte del verso ya iluminada
    property real lineStart: 0
    property real lineSpan: 1

    function showLine(): void {
        const lines = LyricsService.lyricsLines
        const i = LyricsService.activeIndex
        const words = lines[i]?.text ?? ""
        const start = i >= 0 ? (lines[i]?.time ?? 0) : 0
        const gap = Math.max(0.4, (lines[i + 1]?.time ?? start + 6) - start)
        // Un verso se canta en ~0,1 s por letra; si después hay una pausa larga, no se arrastra.
        // Los puntos de una parte instrumental sí se llenan durante toda la espera.
        const span = words ? Math.min(gap * 0.92, Math.max(1.2, words.length * 0.11)) : gap
        const next = root.useA ? lineB : lineA

        next.words = words || "●  ●  ●"
        root.useA = !root.useA
        root.lineStart = start
        root.lineSpan = span
        // Los puntos avanzan muy lento: basta un paso por píxel.
        sweep.interval = words ? 33 : Math.max(33, span * 1000 / 60)
        root.updateProgress()
        slide.restart()
    }
    function updateProgress(): void {
        root.progress = Math.max(0, Math.min(1, (LyricsService._estimatedPosition() - root.lineStart) / root.lineSpan))
    }
    Component.onCompleted: showLine()
    Connections {
        target: LyricsService
        function onActiveIndexChanged() { Qt.callLater(root.showLine) }
        function onLyricsLinesChanged() { Qt.callLater(root.showLine) }
    }

    NumberAnimation { id: slide; target: root; property: "shift"; from: 0; to: 1; duration: 380; easing.type: Easing.OutCubic }
    // Timer y no NumberAnimation: una animación activa redibuja la barra a los Hz del monitor
    // aunque nada cambie (10 % de un núcleo durante una intro).
    Timer {
        id: sweep
        interval: 33
        repeat: true
        running: root.playing && root.progress < 1 && LyricsService.status === "ok"
        onTriggered: root.updateProgress()
    }

    component Words: BarText {
        renderType: Text.QtRendering
        elide: Text.ElideRight
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 11
        font.pixelSize: Appearance.font.pixelSize.normal
        font.weight: Font.DemiBold
    }

    component Line: Item {
        id: line
        property string words
        required property bool current
        property real lit: 1
        x: 14
        width: root.width - x - 8
        height: root.height
        y: (current ? 1 - root.shift : -root.shift) * 16
        opacity: current ? root.shift : 1 - root.shift
        visible: opacity > 0

        // La que sale queda iluminada como estaba.
        Binding on lit { when: line.current; value: root.progress; restoreMode: Binding.RestoreNone }

        Words { id: base; width: line.width; height: line.height; text: line.words; color: root.dimColor }
        Item {
            width: Math.round(base.paintedWidth * line.lit)
            height: line.height
            clip: true
            Words { width: line.width; height: line.height; text: line.words; color: root.litColor }
        }
    }
    Line { id: lineA; current: root.useA }
    Line { id: lineB; current: !root.useA }

    Rectangle {   // separador canción | letra
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: Appearance.sizes.baseBarHeight / 3
        color: Appearance.colors.colOutlineVariant
    }
}
