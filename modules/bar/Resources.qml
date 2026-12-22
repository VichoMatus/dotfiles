import qs.modules.common.widgets
import qs.modules.common
import qs.services
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Versión simplificada (personalizada): RAM en GB, CPU en %, temperatura en °C y consumo en W.
// Original respaldado en ~/.config/inir/backups/Resources.qml.orig
MouseArea {
    id: root
    property bool borderless: Config.options?.bar?.borderless ?? false
    property bool alwaysShowAllResources: false
    property bool compact: false   // modo turbo: solo un icono; el detalle queda en el popup
    implicitWidth: compact ? compactIcon.implicitWidth + 24 : rowLayout.implicitWidth + rowLayout.anchors.leftMargin + rowLayout.anchors.rightMargin
    implicitHeight: Appearance.sizes.barHeight
    hoverEnabled: true

    property QtObject resourceMonitor: ResourceUsageMonitor { target: root }

    // k10temp no soporta este Ryzen (Krackan) en el kernel actual: se usa el sensor
    // del mismo chip (amdgpu "edge"), detectado por iNiR, si no hay temperatura de CPU.
    property int chipTemp: 0
    property string chipTempPath: ""
    readonly property int shownTemp: ResourceUsage.cpuTemp > 0 ? ResourceUsage.cpuTemp : chipTemp
    Process {   // busca el sensor del chip (k10temp si existe; si no, amdgpu)
        running: true
        command: ["/usr/bin/bash", "-c", "for n in k10temp zenpower amdgpu; do for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name)\" = $n ] && [ -r $h/temp1_input ] && { echo $h/temp1_input; exit; }; done; done"]
        stdout: StdioCollector { onStreamFinished: root.chipTempPath = text.trim() }
    }
    Process {
        id: chipTempRead
        command: ["/usr/bin/cat", root.chipTempPath]
        stdout: StdioCollector { onStreamFinished: { const v = Number(text.trim()); root.chipTemp = isFinite(v) ? Math.round(v / 1000) : 0 } }
    }
    Timer {
        interval: Config.options?.resources?.updateInterval ?? 3000
        running: root.chipTempPath.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: chipTempRead.running = true
    }

    readonly property color textColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
    readonly property color iconColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnSurfaceVariant
    readonly property color warnColor: Appearance.inirEverywhere ? Appearance.inir.colError : Appearance.colors.colError

    readonly property bool memoryWarn: ResourceUsage.memoryUsedPercentage * 100 >= (Config.options?.bar?.resources?.memoryWarningThreshold ?? 90)
    readonly property bool cpuWarn: ResourceUsage.cpuUsage * 100 >= (Config.options?.bar?.resources?.cpuWarningThreshold ?? 90)
    readonly property bool tempWarn: shownTemp >= (Config.options?.bar?.resources?.tempWarningThreshold ?? 80)

    MaterialSymbol {   // se pone rojo si RAM, CPU o temperatura pasan su umbral
        id: compactIcon
        visible: root.compact
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: 6
        text: "speed"
        fill: 1
        iconSize: Appearance.font.pixelSize.larger
        color: root.memoryWarn || root.cpuWarn || root.tempWarn ? root.warnColor : root.iconColor
    }

    component Stat: RowLayout {
        property string icon
        property string value
        property bool warn: false
        spacing: 2
        Layout.alignment: Qt.AlignVCenter
        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            fill: 1
            text: parent.icon
            iconSize: Appearance.font.pixelSize.normal
            color: parent.warn ? root.warnColor : root.iconColor
        }
        BarText {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            color: parent.warn ? root.warnColor : root.textColor
            text: parent.value
        }
    }

    RowLayout {
        id: rowLayout
        visible: !root.compact
        spacing: 10
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 36

        Stat {   // RAM usada en GB
            icon: "memory"
            value: `${(ResourceUsage.memoryUsed / (1024 * 1024)).toFixed(1)} GB`
            warn: root.memoryWarn
        }
        Stat {   // CPU en %
            icon: "planner_review"
            value: `${Math.round(ResourceUsage.cpuUsage * 100)}%`
            warn: root.cpuWarn
        }
        Stat {   // Temperatura en °C
            icon: "thermostat"
            visible: root.shownTemp > 0
            value: `${root.shownTemp}°C`
            warn: root.tempWarn
        }
        Stat {   // Consumo en W (UPower)
            icon: Battery.isCharging ? "power" : "bolt"
            visible: Battery.available
            value: `${Math.abs(Battery.energyRate).toFixed(1)} W`
        }
        Stat {   // Tiempo restante: hasta vaciarse (con batería) o hasta cargarse (enchufado)
            readonly property real secs: Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty
            icon: Battery.isCharging ? "battery_charging_full" : "schedule"
            visible: Battery.available && secs > 0
            value: `${Math.floor(secs / 3600)}h ${String(Math.floor((secs % 3600) / 60)).padStart(2, "0")}m`
        }
    }

    ResourcesPopup {
        hoverTarget: root
        cpuTemp: root.shownTemp
        showPower: root.compact
    }
}
