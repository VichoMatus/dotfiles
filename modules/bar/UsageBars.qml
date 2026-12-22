import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts

// Personalizado (modo turbo): logo + dos barras apiladas (arriba ventana corta, abajo ventana larga).
// Un valor < 0 significa que el proveedor no informa esa ventana, y su barra no se dibuja.
RowLayout {
    id: root
    property string icon
    property color accent
    property color textColor: Appearance.colors.colOnLayer1
    property color warnColor: Appearance.colors.colError
    property int first: -1
    property int second: -1
    property bool failed: false
    spacing: 6
    opacity: failed ? 0.45 : 1

    component Meter: Rectangle {
        id: meter
        required property int value
        visible: root.failed || value >= 0
        implicitWidth: 46
        implicitHeight: 5
        radius: height / 2
        color: ColorUtils.applyAlpha(root.textColor, 0.2)
        Rectangle {
            readonly property real fraction: root.failed ? 0 : Math.max(0, Math.min(1, meter.value / 100))
            // Con algo de uso siempre se ve al menos un punto.
            width: fraction > 0 ? Math.max(height, parent.width * fraction) : 0
            height: parent.height
            radius: parent.radius
            color: meter.value >= 80 ? root.warnColor : root.accent
            Behavior on width {
                enabled: Appearance.animationsEnabled
                NumberAnimation { duration: Appearance.animation.elementMove.duration; easing.type: Easing.OutCubic }
            }
        }
    }

    CustomIcon {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 16
        Layout.preferredHeight: 16
        width: 16
        height: 16
        source: root.icon
        colorize: true
        color: root.first >= 80 || root.second >= 80 ? root.warnColor : root.accent
    }
    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 3
        Meter { value: root.first }
        Meter { value: root.second }
    }
}
