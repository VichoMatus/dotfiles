import qs.modules.common
import qs.modules.common.widgets
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Personalizado: uso de la app de Gemini (5 h · semana). Lo escribe la extensión de Zen
// (~/.local/share/gemini-usage-ext) en ~/.cache/gemini-usage/app.json.
Item {
    id: root
    property int session: -1
    property int week: -1
    property real updatedAt: 0
    property bool stale: true
    readonly property bool hasData: session >= 0
    readonly property bool warn: session >= 80 || week >= 80
    readonly property color textColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
    readonly property color warnColor: Appearance.inirEverywhere ? Appearance.inir.colError : Appearance.colors.colError
    // Se oculta hasta que la extensión haya enviado datos alguna vez.
    visible: hasData
    implicitWidth: row.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight

    Process {
        id: readCache
        command: ["/usr/bin/cat", Quickshell.env("HOME") + "/.cache/gemini-usage/app.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.session = d.session; root.week = d.week; root.updatedAt = d.at;
                } catch (e) {}   // sin datos todavía: se mantiene el último valor
                root.stale = Date.now() / 1000 - root.updatedAt > 900;
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: readCache.running = true }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 3
        opacity: root.stale ? 0.5 : 1
        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: "✦"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: root.warn ? root.warnColor : "#4285F4"
        }
        StyledText {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.warn ? root.warnColor : root.textColor
            text: root.hasData ? `${root.session}% · ${root.week}%` : "—"
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
    StyledToolTip {
        extraVisibleCondition: hover.containsMouse
        text: !root.hasData ? "Gemini (app): sin datos. Abre gemini.google.com/usage en Zen"
            : `Gemini (app) · 5 h: ${root.session}% · semana: ${root.week}%\nDato del ${Qt.formatDateTime(new Date(root.updatedAt * 1000), "dd/MM HH:mm")}${root.stale ? " (antiguo: abre gemini.google.com/usage en Zen)" : ""}`
    }
}
