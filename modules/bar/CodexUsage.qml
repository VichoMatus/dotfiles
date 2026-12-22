import qs.modules.common
import qs.modules.common.widgets
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Personalizado: uso del plan de Codex vía ~/.local/bin/codex-usage (lee ~/.codex/sessions).
// Se oculta solo si Codex no está instalado o nunca se usó.
Item {
    id: root
    property int primary: -1
    property int primaryWindow: 0
    property real primaryReset: 0
    property int secondary: -1
    property int secondaryWindow: 0
    property real secondaryReset: 0
    property real updatedAt: 0
    property bool available: false
    property bool failed: false
    property real now: Date.now() / 1000
    // Si la ventana ya se reinició, el porcentaje guardado ya no vale.
    readonly property int shownPrimary: primaryReset > 0 && primaryReset < now ? 0 : primary
    readonly property int shownSecondary: secondaryReset > 0 && secondaryReset < now ? 0 : secondary
    readonly property bool warn: shownPrimary >= 80 || shownSecondary >= 80
    property bool bars: false   // modo turbo: logo + barras en vez de porcentajes
    implicitWidth: bars ? meters.implicitWidth + 14 : row.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight
    visible: available || failed

    readonly property color textColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
    readonly property color warnColor: Appearance.inirEverywhere ? Appearance.inir.colError : Appearance.colors.colError

    function windowLabel(min) {
        if (min <= 0) return ""
        if (min % 1440 === 0) return `${min / 1440} d`
        if (min % 60 === 0) return `${min / 60} h`
        return `${min} min`
    }

    Process {
        id: fetch
        command: [Quickshell.env("HOME") + "/.local/bin/codex-usage"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                if (p[0] === "none") { root.available = false; root.failed = false; return; }
                if (p[0] === "err" || p.length < 7) { root.failed = true; return; }
                root.failed = false; root.available = true; root.now = Date.now() / 1000;
                root.primary = parseInt(p[0]); root.primaryWindow = parseInt(p[1]); root.primaryReset = Number(p[2]);
                root.secondary = parseInt(p[3]); root.secondaryWindow = parseInt(p[4]); root.secondaryReset = Number(p[5]);
                root.updatedAt = Number(p[6]);
            }
        }
    }
    Timer { interval: 120000; running: true; repeat: true; triggeredOnStart: true; onTriggered: fetch.running = true }

    RowLayout {
        id: row
        visible: !root.bars
        anchors.centerIn: parent
        spacing: 3
        BarText {
            Layout.alignment: Qt.AlignVCenter
            text: "◎"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: root.warn ? root.warnColor : root.textColor
        }
        BarText {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.warn ? root.warnColor : root.textColor
            text: root.failed ? "—"
                : root.shownSecondary >= 0 ? `${root.shownPrimary}% · ${root.shownSecondary}%`
                : `${root.shownPrimary}%`
        }
    }

    UsageBars {
        id: meters
        visible: root.bars
        anchors.centerIn: parent
        icon: "openai-symbolic.svg"
        accent: root.textColor
        textColor: root.textColor
        warnColor: root.warnColor
        first: root.shownPrimary
        second: root.shownSecondary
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
        text: root.failed ? "Codex: no se pudo leer el uso"
            : `Codex · ${root.windowLabel(root.primaryWindow)}: ${root.shownPrimary}% (se reinicia ${Qt.formatDateTime(new Date(root.primaryReset * 1000), "dd/MM HH:mm")})`
              + (root.shownSecondary >= 0 ? `\n${root.windowLabel(root.secondaryWindow)}: ${root.shownSecondary}% (se reinicia ${Qt.formatDateTime(new Date(root.secondaryReset * 1000), "dd/MM HH:mm")})` : "")
              + `\nDato de tu última sesión de Codex (${Qt.formatDateTime(new Date(root.updatedAt * 1000), "dd/MM HH:mm")}). Clic para actualizar`
    }
}
