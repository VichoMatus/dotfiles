import qs.modules.common
import qs.modules.common.widgets
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Personalizado: uso del plan de Claude (sesión 5 h · semana) vía ~/.local/bin/claude-usage.
Item {
    id: root
    property int session: -1
    property int week: -1
    property real resetAt: 0
    property bool failed: false
    property string failReason: ""
    property real updatedAt: 0   // si la consulta falla, el script entrega el último dato bueno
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
        command: [Quickshell.env("HOME") + "/.local/bin/claude-usage"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                root.available = p[0] !== "none";
                if (!root.available) return;
                if (p[0] === "err" || p.length < 3) { root.failed = true; root.failReason = p[1] ?? ""; return; }
                root.failed = false;
                root.session = parseInt(p[0]); root.week = parseInt(p[1]); root.resetAt = Number(p[2]); root.updatedAt = Number(p[3] ?? 0);
            }
        }
    }
    Timer { interval: 300000; running: true; repeat: true; triggeredOnStart: true; onTriggered: fetch.running = true }

    RowLayout {
        id: row
        visible: !root.bars
        anchors.centerIn: parent
        spacing: 3
        BarText {   // destello estilo Claude
            Layout.alignment: Qt.AlignVCenter
            text: "✻"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: root.session >= 80 ? root.warnColor : "#D97757"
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
        icon: "claude-symbolic.svg"
        accent: "#D97757"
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
        text: root.failed ? `Claude: no se pudo leer el uso (${root.failReason})`
            : `Claude · sesión 5 h: ${root.session}%${root.resetAt > 0 ? ` (se reinicia ${Qt.formatTime(new Date(root.resetAt * 1000), "HH:mm")})` : ""} · semana: ${root.week}%`
              + (root.updatedAt > 0 ? `\nDato del ${Qt.formatDateTime(new Date(root.updatedAt * 1000), "dd/MM HH:mm")}.` : "") + "\nClic para actualizar"
    }
}
