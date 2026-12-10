import qs.modules.common
import qs.services
import QtQuick

/**
 * Personalizado (fork VichoMatus): superficie que "sale" del centro de la barra,
 * como el notch: crece desde un botón angosto pegado a la barra hasta el tamaño
 * del contenido, con esquinas cóncavas arriba que la funden con la barra y
 * esquinas redondeadas abajo.
 *
 * Tiene su propia animación (no depende de performance.reduceAnimations) porque
 * existe justamente para animar; se apaga en modo juego.
 *
 * Uso: anclar arriba y centrado; poner el contenido encima con opacity: contentOpacity.
 */
Item {
    id: root

    property bool open: false
    property real contentWidth: 0
    property real contentHeight: 0
    property real padding: 8
    property real earRadius: 14
    property real bottomRadius: 24
    property real collapsedWidth: 72
    property int openDuration: 320
    property int closeDuration: 220
    property color color: Appearance.inirEverywhere ? Appearance.inir.colLayer0 : Appearance.colors.colLayer0

    readonly property real fullWidth: contentWidth + padding * 2
    readonly property real fullHeight: contentHeight + padding * 2
    readonly property bool animate: !(GameMode?.active ?? false)

    // 0 = escondida en la barra, 1 = abierta
    property real progress: open ? 1 : 0
    Behavior on progress {
        enabled: root.animate
        NumberAnimation {
            duration: root.open ? root.openDuration : root.closeDuration
            easing.type: root.open ? Easing.OutCubic : Easing.InCubic
        }
    }
    // El ancho termina antes que el alto: primero se ensancha, luego baja.
    readonly property real widthProgress: Math.min(1, progress * 1.35)
    readonly property real shapeWidth: collapsedWidth + (Math.max(collapsedWidth, fullWidth) - collapsedWidth) * widthProgress
    readonly property real shapeHeight: fullHeight * progress
    // El contenido aparece en la segunda mitad de la apertura.
    readonly property real contentOpacity: Math.max(0, Math.min(1, (progress - 0.55) / 0.45))

    implicitWidth: Math.max(collapsedWidth, fullWidth) + earRadius * 2
    implicitHeight: fullHeight
    visible: progress > 0.001

    Canvas {
        id: shape
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.shapeWidth + root.earRadius * 2
        height: Math.max(1, root.shapeHeight)
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: root
            function onColorChanged() { shape.requestPaint() }
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const h = height
            if (h < 0.5) return
            const ear = Math.min(root.earRadius, h / 2)
            const r = Math.min(root.bottomRadius, h - ear, root.shapeWidth / 2)
            const x0 = root.earRadius          // borde izquierdo del cuerpo
            const x1 = x0 + root.shapeWidth    // borde derecho del cuerpo
            ctx.fillStyle = root.color
            ctx.beginPath()
            ctx.moveTo(x0 - ear, 0)
            ctx.arcTo(x0, 0, x0, ear, ear)                 // oreja cóncava izquierda
            ctx.lineTo(x0, h - r)
            ctx.arcTo(x0, h, x0 + r, h, Math.max(0, r))    // esquina inferior izquierda
            ctx.lineTo(x1 - r, h)
            ctx.arcTo(x1, h, x1, h - r, Math.max(0, r))    // esquina inferior derecha
            ctx.lineTo(x1, ear)
            ctx.arcTo(x1, 0, x1 + ear, 0, ear)             // oreja cóncava derecha
            ctx.closePath()
            ctx.fill()
        }
    }
}
