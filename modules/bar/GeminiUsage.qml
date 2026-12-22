import qs.modules.common
import qs.modules.common.widgets
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Personalizado: uso de Antigravity, grupo Gemini (5 h · semana) vía ~/.local/bin/gemini-usage (agy).
Item {
    id: root
    property int session: -1
    property int week: -1
    property real resetAt: 0
    property real weekResetAt: 0
    property bool failed: false
    property bool bars: false   // modo turbo: logo + barras en vez de porcentajes
    implicitWidth: bars ? meters.implicitWidth + 14 : row.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight
    property bool available: true
    // Se oculta solo si la cuenta no está conectada en este equipo.
    visible: available && (session >= 0 || failed)

    readonly property color textColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
    readonly property color warnColor: Appearance.inirEverywhere ? Appearance.inir.colError : Appearance.colors.colError

    Process {
        id: fetch
        command: [Quickshell.env("HOME") + "/.local/bin/gemini-usage"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                root.available = p[0] !== "none";
                if (!root.available) return;
                if (p[0] === "err" || p.length < 4) { root.failed = true; return; }
                root.failed = false;
                root.session = parseInt(p[0]); root.week = parseInt(p[1]); root.resetAt = Number(p[2]); root.weekResetAt = Number(p[3]);
            }
        }
    }
    // agy arranca el agente completo (~260 MB por unos segundos): cada 15 min basta; clic = ahora.
    Timer { interval: 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: fetch.running = true }

    RowLayout {
        id: row
        visible: !root.bars
        anchors.centerIn: parent
        spacing: 3
        BarText {   // símbolo de Gemini
            Layout.alignment: Qt.AlignVCenter
            text: "✦"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: root.session >= 80 ? root.warnColor : "#4285F4"
        }
        BarText {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.session >= 80 || root.week >= 80 ? root.warnColor : root.textColor
            text: root.failed ? "—" : `${root.session}% · ${root.week}%`
        }
    }

    UsageBars {
        id: meters
        visible: root.bars
        anchors.centerIn: parent
        icon: "google-gemini-symbolic.svg"
        accent: "#4285F4"
        textColor: root.textColor
        warnColor: root.warnColor
        first: root.session
        second: root.week
        failed: root.failed
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onClicked: fetch.running = true   // clic = actualizar ahora
    }
    StyledToolTip {
        extraVisibleCondition: hover.containsMouse
        text: root.failed ? "Gemini (Antigravity): no se pudo leer el uso"
            : `Gemini (Antigravity) · 5 h: ${root.session}% (se reinicia ${Qt.formatTime(new Date(root.resetAt * 1000), "HH:mm")}) · semana: ${root.week}% (se reinicia ${Qt.formatDateTime(new Date(root.weekResetAt * 1000), "dd/MM HH:mm")})\nClic para actualizar`
    }
}
